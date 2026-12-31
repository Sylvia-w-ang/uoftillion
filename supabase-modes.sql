-- UofTillion daily dive and party mode. Run supabase.sql first, then all of this in the SQL Editor. Safe to run again.
-- Same rule as before: every table is closed, the page can only call the functions granted at the bottom, and no function returns a player's id.

-- ---- daily dive: one score per player per day, first try only
create table if not exists public.daily_scores (
  day date not null, id uuid not null, nick text not null check (char_length(nick) between 2 and 18),
  score int not null check (score between 0 and 700), created_at timestamptz not null default now(), primary key (day, id)
);
alter table public.daily_scores enable row level security;
revoke all on public.daily_scores from anon, authenticated;
create index if not exists daily_top on public.daily_scores (day, score desc);

-- Yesterday is accepted too, for a dive that started before midnight. Sending it again only updates the name.
create or replace function public.submit_daily(p_id uuid, p_nick text, p_day date, p_score int)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if p_day is null or p_day not between public.toronto_day() - 1 and public.toronto_day() then raise exception 'that daily is over' using errcode = '22023'; end if;
  insert into public.daily_scores as s (day, id, nick, score) values (p_day, p_id, btrim(p_nick), p_score)
  on conflict (day, id) do update set nick = excluded.nick;
end $$;

create or replace function public.top_daily(p_day date, p_id uuid)
returns table (rank bigint, nick text, score int, me boolean) language sql stable security definer set search_path = '' as $$
  with r as (select s.*, rank() over (order by s.score desc) as rk, row_number() over (order by s.score desc, s.created_at) as n from public.daily_scores s where s.day = p_day)
  select r.rk, r.nick, r.score, coalesce(r.id = p_id, false) from r where r.n <= 100 or r.id = p_id order by r.n $$;

create or replace function public.my_name(p_id uuid) returns text language sql stable security definer set search_path = '' as $$
  select coalesce((select nick from public.players where id = p_id), (select nick from public.daily_scores where id = p_id order by day desc limit 1)) $$;

create or replace function public.leave_board(p_id uuid) returns void language sql security definer set search_path = '' as $$
  delete from public.players where id = p_id; delete from public.daily_scores where id = p_id $$;

-- ---- party mode: 2 to 10 players pass one air tank. The server keeps the hidden timer; the page checks answers.
create table if not exists public.party_rooms (
  code text primary key, phase text not null default 'lobby', prompts text[] not null default '{}', pi int not null default 0,
  holder int, fuse_at timestamptz, used text[] not null default '{}', last jsonb, passes int not null default 0, turn int not null default 0,
  created_at timestamptz not null default now()
);
create table if not exists public.party_seats (
  code text not null references public.party_rooms (code) on delete cascade, seat int not null, id uuid not null,
  nick text not null check (char_length(nick) between 2 and 18), lives int not null default 3, score int not null default 0,
  seen_at timestamptz not null default now(), primary key (code, seat), unique (code, id)
);
alter table public.party_rooms enable row level security;
alter table public.party_seats enable row level security;
revoke all on public.party_rooms, public.party_seats from anon, authenticated;

create or replace function public.party_next(p_code text, p_seat int) returns int language sql stable set search_path = '' as $$
  select seat from public.party_seats where code = p_code and lives > 0 and seat <> p_seat order by seat < p_seat, seat limit 1 $$;

-- Applies whatever is due: divers who vanished, and a tank that ran out. The caller must hold the room's row lock.
create or replace function public.party_tick(p_code text) returns void language plpgsql set search_path = '' as $$
declare r public.party_rooms; h public.party_seats; alive int;
begin
  select * into r from public.party_rooms where code = p_code;
  if r.phase <> 'play' then return; end if;
  update public.party_seats set lives = 0 where code = p_code and lives > 0 and seen_at < now() - interval '25 seconds';
  select * into h from public.party_seats where code = p_code and seat = r.holder;
  if h.id is null or h.lives = 0 then
    r.last := jsonb_build_object('kind', 'left', 'nick', h.nick); r.holder := public.party_next(p_code, r.holder);
    r.fuse_at := greatest(r.fuse_at, now() + interval '8 seconds'); r.turn := r.turn + 1;
  elsif now() >= r.fuse_at then
    update public.party_seats set lives = lives - 1 where code = p_code and seat = h.seat;
    r.last := jsonb_build_object('kind', 'pop', 'nick', h.nick, 'out', h.lives = 1);
    r.pi := r.pi + 1; r.used := '{}'; r.turn := r.turn + 1; r.holder := public.party_next(p_code, h.seat);
    r.fuse_at := now() + make_interval(secs => 13 + random() * 20);
  end if;
  select count(*) into alive from public.party_seats where code = p_code and lives > 0;
  if alive <= 1 then
    r.phase := 'over'; select seat into r.holder from public.party_seats where code = p_code and lives > 0;
  end if;
  update public.party_rooms set phase = r.phase, pi = r.pi, holder = r.holder, fuse_at = r.fuse_at, used = r.used, last = r.last, turn = r.turn where code = p_code;
end $$;

-- The host is the first diver still around, so the room carries on when someone leaves or closes the page.
create or replace function public.party_host(p_code text) returns int language sql stable set search_path = '' as $$
  select seat from public.party_seats where code = p_code order by seen_at < now() - interval '25 seconds', seat limit 1 $$;

create or replace function public.party_view(p_code text, p_id uuid) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('code', r.code, 'phase', r.phase, 'turn', r.turn, 'passes', r.passes, 'last', r.last, 'used', to_jsonb(r.used[greatest(1, cardinality(r.used) - 11):]),
    'round', r.pi + 1, 'prompt', case when r.phase = 'play' then r.prompts[1 + r.pi % cardinality(r.prompts)] end,
    'players', (select jsonb_agg(jsonb_build_object('nick', s.nick, 'lives', s.lives, 'score', s.score, 'me', s.id = p_id, 'turn', r.phase <> 'lobby' and s.seat = r.holder,
      'host', s.seat = public.party_host(r.code)) order by s.seat) from public.party_seats s where s.code = r.code and (r.phase <> 'lobby' or s.seen_at >= now() - interval '25 seconds')))
  from public.party_rooms r where r.code = p_code $$;

create or replace function public.party_create(p_id uuid, p_nick text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare c text; abc constant text := 'BCDFGHJKMNPQRSTVWXYZ';
begin
  delete from public.party_rooms where created_at < now() - interval '6 hours';
  if (select count(*) from public.party_rooms) >= 3000 then return '{"err":"busy"}'; end if;
  loop
    select string_agg(substr(abc, 1 + floor(random() * 20)::int, 1), '') into c from generate_series(1, 4);
    insert into public.party_rooms (code) values (c) on conflict do nothing;
    exit when found;
  end loop;
  insert into public.party_seats (code, seat, id, nick) values (c, 1, p_id, btrim(p_nick));
  return public.party_view(c, p_id);
end $$;

create or replace function public.party_join(p_id uuid, p_code text, p_nick text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare r public.party_rooms; n int;
begin
  select * into r from public.party_rooms where code = p_code for update;
  if r.code is null then return '{"err":"none"}'; end if;
  update public.party_seats set seen_at = now(), nick = btrim(p_nick) where code = p_code and id = p_id;
  if not found then
    if r.phase = 'play' then return '{"err":"started"}'; end if;
    delete from public.party_seats where code = p_code and seen_at < now() - interval '40 seconds';
    select count(*) into n from public.party_seats where code = p_code;
    if n >= 10 then return '{"err":"full"}'; end if;
    insert into public.party_seats (code, seat, id, nick, lives) select p_code, coalesce(max(seat), 0) + 1, p_id, btrim(p_nick), 3 from public.party_seats where code = p_code;
  end if;
  return public.party_view(p_code, p_id);
end $$;

create or replace function public.party_state(p_id uuid, p_code text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare r public.party_rooms;
begin
  if not exists (select 1 from public.party_seats where code = p_code and id = p_id) then return '{"err":"none"}'; end if;
  select * into r from public.party_rooms where code = p_code;
  if r.phase = 'play' and (now() >= r.fuse_at or exists (select 1 from public.party_seats where code = p_code and lives > 0 and seen_at < now() - interval '25 seconds')) then
    -- always the room first and seats second, the same order as every other function, so two players can never block each other
    perform 1 from public.party_rooms where code = p_code for update;
    update public.party_seats set seen_at = now() where code = p_code and id = p_id;
    perform public.party_tick(p_code);
  else
    update public.party_seats set seen_at = now() where code = p_code and id = p_id and seen_at < now() - interval '3 seconds';
  end if;
  return public.party_view(p_code, p_id);
end $$;

create or replace function public.party_start(p_id uuid, p_code text, p_prompts text[]) returns jsonb language plpgsql security definer set search_path = '' as $$
declare r public.party_rooms; n int;
begin
  select * into r from public.party_rooms where code = p_code for update;
  if r.code is null then return '{"err":"none"}'; end if;
  if r.phase = 'play' then return public.party_view(p_code, p_id); end if;
  if p_id is distinct from (select id from public.party_seats where code = p_code and seat = public.party_host(p_code)) then return '{"err":"host"}'; end if;
  if coalesce(cardinality(p_prompts), 0) not between 3 and 60 or exists (select 1 from unnest(p_prompts) x where x is null or x !~ '^[a-z0-9]{1,20}$') then return '{"err":"prompts"}'; end if;
  delete from public.party_seats where code = p_code and id <> p_id and seen_at < now() - interval '25 seconds';
  select count(*) into n from public.party_seats where code = p_code;
  if n < 2 then return '{"err":"alone"}'; end if;
  update public.party_seats set lives = 3, score = 0 where code = p_code;
  update public.party_rooms set phase = 'play', prompts = p_prompts, pi = 0, used = '{}', last = null, passes = 0, turn = turn + 1,
    holder = (select seat from public.party_seats where code = p_code order by random() limit 1), fuse_at = now() + make_interval(secs => 13 + random() * 20) where code = p_code;
  return public.party_view(p_code, p_id);
end $$;

-- The hidden timer carries over to the next diver, who always gets at least 8 seconds.
create or replace function public.party_play(p_id uuid, p_code text, p_prompt text, p_answer text, p_pts int) returns jsonb language plpgsql security definer set search_path = '' as $$
declare r public.party_rooms; s public.party_seats;
begin
  perform 1 from public.party_rooms where code = p_code for update;
  perform public.party_tick(p_code);
  select * into r from public.party_rooms where code = p_code;
  select * into s from public.party_seats where code = p_code and id = p_id;
  if r.code is null or s.id is null then return '{"err":"none"}'; end if;
  if r.phase <> 'play' or s.seat is distinct from r.holder or p_prompt is distinct from r.prompts[1 + r.pi % cardinality(r.prompts)] then return public.party_view(p_code, p_id) || '{"note":"late"}'; end if;
  if p_answer is null or char_length(p_answer) not between 1 and 160 or p_pts is null or p_pts not in (10, 30, 55, 80, 100) then return '{"err":"answer"}'; end if;
  if p_answer = any (r.used) then return public.party_view(p_code, p_id) || '{"note":"used"}'; end if;
  update public.party_seats set score = score + p_pts where code = p_code and seat = s.seat;
  update public.party_rooms set used = used || p_answer, passes = passes + 1, turn = turn + 1, holder = public.party_next(p_code, s.seat),
    fuse_at = greatest(fuse_at, now() + interval '8 seconds'), last = jsonb_build_object('kind', 'pass', 'nick', s.nick, 'answer', p_answer, 'pts', p_pts) where code = p_code;
  return public.party_view(p_code, p_id);
end $$;

create or replace function public.party_leave(p_id uuid, p_code text) returns void language plpgsql security definer set search_path = '' as $$
declare r public.party_rooms;
begin
  select * into r from public.party_rooms where code = p_code for update;
  if r.phase = 'play' then
    update public.party_seats set lives = 0, seen_at = '-infinity' where code = p_code and id = p_id; perform public.party_tick(p_code);
  else
    delete from public.party_seats where code = p_code and id = p_id;
    delete from public.party_rooms where code = p_code and not exists (select 1 from public.party_seats where code = p_code);
  end if;
end $$;

revoke execute on function public.party_next(text, int), public.party_host(text), public.party_tick(text), public.party_view(text, uuid) from public, anon, authenticated;
revoke execute on function public.submit_daily(uuid, text, date, int), public.top_daily(date, uuid), public.party_create(uuid, text), public.party_join(uuid, text, text), public.party_state(uuid, text),
  public.party_start(uuid, text, text[]), public.party_play(uuid, text, text, text, int), public.party_leave(uuid, text) from public;
grant execute on function public.submit_daily(uuid, text, date, int), public.top_daily(date, uuid), public.party_create(uuid, text), public.party_join(uuid, text, text), public.party_state(uuid, text),
  public.party_start(uuid, text, text[]), public.party_play(uuid, text, text, text, int), public.party_leave(uuid, text) to anon, authenticated;

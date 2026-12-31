-- UofTillion leaderboard for a public site. Paste all of this into Supabase > SQL Editor > Run. Safe to run again.
-- Each device holds a random secret id. The table itself is closed to the public: the page can only call the four functions below,
-- and none of them ever returns another player's id.
create table if not exists public.players (
  id uuid primary key,
  nick text not null check (char_length(nick) between 2 and 18),
  best int not null check (best between 0 and 700),
  dives int not null check (dives between 1 and 100000),
  today int not null default 0 check (today between 0 and 700),
  today_on date not null,
  updated_at timestamptz not null default now()
);
alter table public.players enable row level security;
revoke all on public.players from anon, authenticated;
create index if not exists players_best on public.players (best desc);
create index if not exists players_today on public.players (today_on, today desc);

create or replace function public.toronto_day() returns date language sql stable set search_path = '' as
$$ select (now() at time zone 'America/Toronto')::date $$;

-- Saves a finished dive. Scores and dive counts only ever go up.
create or replace function public.submit_score(p_id uuid, p_nick text, p_best int, p_today int, p_day date, p_dives int)
returns void language plpgsql security definer set search_path = '' as $$
declare d date := public.toronto_day(); t int := case when p_day = d then p_today else 0 end;
begin
  if p_today > p_best then raise exception 'today cannot beat best' using errcode = '22023'; end if;
  insert into public.players as p (id, nick, best, dives, today, today_on)
  values (p_id, btrim(p_nick), p_best, p_dives, t, d)
  on conflict (id) do update set nick = excluded.nick, best = greatest(p.best, excluded.best), dives = greatest(p.dives, excluded.dives),
    today = case when p.today_on = d then greatest(p.today, excluded.today) else excluded.today end, today_on = d, updated_at = now();
end $$;

-- Top 100, plus the caller's own row when it is lower. Today's list leaves out anyone who has not scored today.
create or replace function public.top_scores(p_today boolean, p_id uuid)
returns table (rank bigint, nick text, score int, dives int, me boolean)
language sql stable security definer set search_path = '' as $$
  with s as (select p.id, p.nick, p.dives, p.updated_at, case when p_today then p.today else p.best end as score
             from public.players p where not p_today or (p.today_on = public.toronto_day() and p.today > 0)),
       r as (select s.*, rank() over (order by s.score desc) as rk, row_number() over (order by s.score desc, s.updated_at) as n from s)
  select r.rk, r.nick, r.score, r.dives, coalesce(r.id = p_id, false) from r where r.n <= 100 or r.id = p_id order by r.n $$;

create or replace function public.my_name(p_id uuid) returns text language sql stable security definer set search_path = '' as
$$ select nick from public.players where id = p_id $$;

create or replace function public.leave_board(p_id uuid) returns void language sql security definer set search_path = '' as
$$ delete from public.players where id = p_id $$;

revoke execute on function public.submit_score(uuid, text, int, int, date, int), public.top_scores(boolean, uuid), public.my_name(uuid), public.leave_board(uuid) from public;
grant execute on function public.submit_score(uuid, text, int, int, date, int), public.top_scores(boolean, uuid), public.my_name(uuid), public.leave_board(uuid) to anon, authenticated;

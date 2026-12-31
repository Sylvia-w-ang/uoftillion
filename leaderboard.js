// Shared leaderboard. One document per player at players/<their id>: {nick, best, dives, d<day>: deepest that day, q<day>: that day's daily dive}.
// Inside Claude it uses the artifact's own storage. On a public site it uses Supabase: run supabase.sql and supabase-modes.sql there, then fill in SUPABASE below.
// The publishable (or anon) key is meant to be public. Never put a secret or service_role key here.
const SUPABASE = { url: 'https://mbfxqgqcxtczpqipfcrb.supabase.co', key: 'sb_publishable_TZp29V_bLGth7p4iTZ8L5Q_H0Ms9_BT' };
const ClaudeBoard = (() => {
  let ready = null;
  const connect = () => ready ||= (async () => {
    if (!window.claude?.use) return null;
    const [db, user] = await Promise.all([claude.use('db'), claude.use('user')]);
    const id = db && user ? await user.id() : null;
    return db ? { db, id } : null;
  })().catch(() => null);
  const clean = s => String(s ?? '').replace(/[\u0000-\u001f\u007f\u200b-\u200f\u2028-\u202e\u2060-\u2069]/g, '').replace(/\s+/g, ' ').trim().slice(0, 18).replace(/\p{Cs}/gu, '').trim();   // the cut can split an emoji, so drop a half one
  const num = v => Number.isFinite(v) ? Math.max(0, Math.round(v)) : 0;
  let queue = Promise.resolve();
  const inTurn = fn => (queue = queue.catch(() => {}).then(fn));

  // Saves a player's deepest dive ever, deepest today and number of dives. Every value only goes up, so sending it twice is harmless.
  const write = (nick, day, { best = 0, today = 0, dives = 0 }) => inTurn(async () => {
    const c = await connect();
    if (!c || !c.id) throw { code: 'signed_out' };
    const ref = c.db.doc('players/' + c.id), snap = await ref.get();
    if (!snap.exists && snap.metadata?.fromCache) throw { code: 'unavailable' };
    const old = snap.exists ? snap.data() : {}, key = 'd' + day, next = { nick: clean(nick), best: Math.max(num(old.best), num(best)), dives: Math.max(num(old.dives), num(dives)) };
    for (const q of ['q' + (day - 1), 'q' + day]) if (Number.isFinite(old[q])) next[q] = old[q];
    if (today || num(old[key])) next[key] = Math.max(num(old[key]), num(today));
    if (JSON.stringify(next) !== JSON.stringify(old)) await ref.set(next);
  });
  // Saves a daily dive. The first score for a day stands.
  const daily = (nick, day, score) => inTurn(async () => {
    const c = await connect();
    if (!c || !c.id) throw { code: 'signed_out' };
    const ref = c.db.doc('players/' + c.id), snap = await ref.get();
    if (!snap.exists && snap.metadata?.fromCache) throw { code: 'unavailable' };
    const old = snap.exists ? snap.data() : {}, q = 'q' + day, next = { ...old, nick: clean(nick), best: num(old.best), dives: num(old.dives) };
    for (const k of Object.keys(next)) if (/^q\d+$/.test(k) && +k.slice(1) < day - 1) delete next[k];
    if (!Number.isFinite(old[q])) next[q] = num(score);
    if (JSON.stringify(next) !== JSON.stringify(old)) await ref.set(next);
  });
  const remove = () => inTurn(async () => { const c = await connect(); if (c?.id) await c.db.doc('players/' + c.id).delete(); });

  // The name this player already has on the board, or '' when there is none or the board can't be reached.
  const mine = async () => { try { const c = await connect(); if (!c?.id) return ''; const d = await c.db.doc('players/' + c.id).get(); return d.exists ? clean(d.data().nick) : ''; } catch { return ''; } };

  // Live top 100 by one field ('d12' or 'best'). Calls back with rows, or with an error code.
  const watch = (field, onRows, onError) => {
    let off = null, dead = false;
    const slow = setTimeout(() => onError('slow'), 10000);
    connect().then(c => {
      if (dead) return;
      if (!c) { clearTimeout(slow); return onError('signed_out'); }
      off = c.db.collection('players').orderBy(field, 'desc').limit(100).onSnapshot(s => {
        if (!s.metadata.fromCache) clearTimeout(slow);
        let rank = 0, prev = null;
        onRows(s.docs.map(d => ({ me: d.id === c.id, ...d.data() })).filter(d => Number.isFinite(d[field]) && (field !== 'best' || num(d.dives)))
          .map((d, i) => { const score = num(d[field]); if (score !== prev) { rank = i + 1; prev = score; } return { rank, score, me: d.me, dives: num(d.dives), nick: clean(d.nick) || 'Diver' }; }));
      }, e => { clearTimeout(slow); onError(e.code); });
    });
    return () => { dead = true; clearTimeout(slow); off?.(); };
  };
  return { write, daily, remove, mine, watch, clean };
})();

const SupabaseBoard = (() => {
  const { clean } = ClaudeBoard, KEY = 'uoftillion-id';
  let id = null;
  const me = () => {
    if (id) return id;
    try { id = localStorage.getItem(KEY); } catch {}
    if (!id) { id = crypto.randomUUID(); try { localStorage.setItem(KEY, id); } catch {} }
    return id;
  };
  const call = async (fn, body) => {
    const r = await fetch(`${SUPABASE.url.replace(/\/+$/, '')}/rest/v1/rpc/${fn}`, { method: 'POST', headers: { apikey: SUPABASE.key, 'Content-Type': 'application/json' }, body: JSON.stringify(body), signal: AbortSignal.timeout(10000) });
    if (!r.ok) throw { code: 'unavailable' };
    const t = await r.text();
    return t ? JSON.parse(t) : null;
  };
  let queue = Promise.resolve();
  const inTurn = fn => (queue = queue.catch(() => {}).then(fn));
  const today = () => { const p = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Toronto', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date()); return ['year', 'month', 'day'].map(t => p.find(x => x.type === t).value).join('-'); };
  const write = (nick, day, { best = 0, today: t = 0, dives = 0 }) => { const d = today(); return inTurn(() => call('submit_score', { p_id: me(), p_nick: clean(nick), p_best: best, p_today: t, p_day: d, p_dives: dives })); };
  const date = n => new Date(Date.UTC(2026, 11, 29) + n * 864e5).toISOString().slice(0, 10);   // the page counts days from 29 December 2026
  const daily = (nick, day, score) => inTurn(() => call('submit_daily', { p_id: me(), p_nick: clean(nick), p_day: date(day), p_score: score }));
  const remove = () => inTurn(() => call('leave_board', { p_id: me() }));
  const mine = async () => { try { return clean(await call('my_name', { p_id: me() })); } catch { return ''; } };
  // Refreshes every 20 seconds while the board is open and the tab is visible.
  const watch = (field, onRows, onError) => {
    let dead = false, shown = false;
    const load = async () => {
      if (dead || (shown && document.hidden)) return;
      try { const rows = await (field[0] === 'q' ? call('top_daily', { p_day: date(+field.slice(1)), p_id: me() }) : call('top_scores', { p_today: field !== 'best', p_id: me() })); if (dead) return; shown = true; onRows(rows.map(r => ({ ...r, nick: clean(r.nick) || 'Diver' }))); }
      catch { if (!dead && !shown) onError('unavailable'); }
    };
    load();
    const t = setInterval(load, 20000);
    return () => { dead = true; clearInterval(t); };
  };
  // Party rooms: create, join, state, start, play, leave.
  const party = (fn, args) => call('party_' + fn, { p_id: me(), ...args });
  return { write, daily, remove, mine, watch, clean, party };
})();

const Board = !window.claude?.use && SUPABASE.url ? SupabaseBoard : ClaudeBoard;

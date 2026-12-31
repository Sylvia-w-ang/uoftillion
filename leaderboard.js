// Shared leaderboard. One document per player at players/<their id>: {nick, best, dives, d<day>: deepest that day}.
// All storage lives in this file, so moving to another backend means replacing connect, watch, write and remove.
const Board = (() => {
  let ready = null;
  const connect = () => ready ||= (async () => {
    if (!window.claude?.use) return null;
    const [db, user] = await Promise.all([claude.use('db'), claude.use('user')]);
    const id = db && user ? await user.id() : null;
    return db ? { db, id } : null;
  })().catch(() => null);
  const clean = s => String(s ?? '').replace(/[\u0000-\u001f\u007f\u200b-\u200f\u2028-\u202e\u2060-\u2069]/g, '').replace(/\s+/g, ' ').trim().slice(0, 18);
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
    if (today || num(old[key])) next[key] = Math.max(num(old[key]), num(today));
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
        onRows(s.docs.map(d => ({ me: d.id === c.id, ...d.data() })).filter(d => Number.isFinite(d[field]))
          .map((d, i) => { const score = num(d[field]); if (score !== prev) { rank = i + 1; prev = score; } return { rank, score, me: d.me, dives: num(d.dives), nick: clean(d.nick) || 'Diver' }; }));
      }, e => { clearTimeout(slow); onError(e.code); });
    });
    return () => { dead = true; clearTimeout(slow); off?.(); };
  };
  return { write, remove, mine, watch, clean };
})();

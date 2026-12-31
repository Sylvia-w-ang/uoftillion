# UofTillion
Inverse-trivia dive for U of T. Static site, no build step: open `index.html` or host the folder anywhere.

- `questions.js`: prompts and answers, with the format and sources explained at the top. Only add a prompt when you have its full answer list. Every prompt is about being a U of T student, and broad enough that any student has an answer: no history, no general Toronto or Canada trivia. Each random dive draws one prompt about courses, three about programs, and three about campus life, and a prompt comes back only after the rest of its group has had a turn.
- `BG` and `PH` in `index.html`: the backgrounds (six photos each) and the photo list with credits.
- `SITE` in `index.html`: set it to your public address so shared results include the link.
- `leaderboard.js`: shared scores (deepest dive today and ever). Players enter a name before their first dive. Inside Claude it uses the artifact's storage. On a public site it uses Supabase through the project URL and publishable key in `SUPABASE` at the top of the file. Both are meant to be public; never add a secret or service_role key.
- `supabase.sql`, then `supabase-modes.sql`: create the score, daily and party tables and their rules. Run both once in the Supabase SQL Editor.
- Modes, all in `index.html`: random dives (they count on Today and All time), the daily dive (one try, own board), packs and past dailies (practice only), challenge links (`#c=` or `#d=`, which never contain answers), and party mode (needs Supabase).
- `DECKS` in `index.html` fixes which prompts the daily uses. Changing it reshuffles every past daily, so don't edit or remove entries without a cut-off day.
- `img/`: pixel art adapted from Wikimedia Commons photos. Keep the in-game photo credits: most are CC BY or CC BY-SA, and the adapted images keep those licences.

The pixel font is VT323 by Peter Hull (`img/vt323.woff2`), under the SIL Open Font License 1.1.

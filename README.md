# UofTillion
Inverse-trivia dive for U of T. Static site, no build step: open `index.html` or host the folder anywhere.

- `questions.js`: prompts and answers, with the format and sources explained at the top. Only add a prompt when you have its full answer list. Every prompt is about being a U of T student, and broad enough that any student has an answer: no history, no general Toronto or Canada trivia. Each dive draws one prompt about courses, three about programs, and three about campus life, and a prompt comes back only after the rest of its group has had a turn.
- `BG` and `PH` in `index.html`: the backgrounds (six photos each) and the photo list with credits.
- `SITE` in `index.html`: set it to your public address so shared results include the link.
- `leaderboard.js`: shared scores (deepest dive today and ever). Players enter a name before their first dive. Inside Claude it uses the artifact's storage. On a public site it uses Supabase through the project URL and publishable key in `SUPABASE` at the top of the file. Both are meant to be public; never add a secret or service_role key.
- `supabase.sql`: creates the score table and its rules. Run it once in the Supabase SQL Editor.
- `img/`: pixel art adapted from Wikimedia Commons photos. Keep the in-game photo credits: most are CC BY or CC BY-SA, and the adapted images keep those licences.

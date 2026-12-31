# UofTillion

**An inverse-trivia game for University of Toronto students. Name something nobody else would think of, and sink past campus.**

### [▶ Play it here](https://sylvia-w-ang.github.io/uoftillion/)

![The UofTillion home screen: Robarts Library in pixel art, with the Dive button](docs/home.png)

You get a prompt like *Name a U of T library* and 25 seconds of air. Any correct answer scores, but the obvious ones barely move you. The rarer your answer, the deeper you sink.

No account and no install. It works on phones and computers.

## How to play

1. Pick a name. It goes on the leaderboard, so don't use your full name or student number.
2. Answer seven prompts, 25 seconds each. Wrong guesses are free, small typos are fine, and your first correct answer is final.
3. One point is one metre. The bottom is at 700 m.

| Points | Tier | What it means |
| ---: | --- | --- |
| 10 | Common room | What everyone says first |
| 30 | Upper year | Most students would get there |
| 55 | Deep cut | You have to know campus |
| 80 | Closed stacks | Hardly anyone says it |
| 100 | One in a UofTillion | The single best answer to a prompt |

The game never shows you the answers you missed. Rarity is an editorial estimate, not survey data. For courses, it follows the course level.

| Answer a prompt | Watch yourself sink |
| --- | --- |
| ![A prompt asking for a U of T library](docs/prompt.png) | ![Sinking past the Gerstein Reading Room](docs/sinking.png) |

## Ways to play

| Mode | What it is | Leaderboard |
| --- | --- | --- |
| **Random dive** | Seven random prompts, as often as you like | Today and All time |
| **Daily dive** | The same seven prompts for everyone, one try a day, new at midnight Toronto time | Its own daily board |
| **Packs** | Only Courses, Programs or Campus life, plus past dailies you missed | Practice only |
| **Challenge a friend** | A link that gives a friend the prompts you just played and compares your depths. It never contains your answers | Practice only, unless it's today's daily |
| **Party** | Live, for 2 to 10 players. Answer to pass the air tank before a hidden timer runs out. Three lives each, last diver wins | None |

<p>
<img src="docs/party.png" width="300" alt="Party mode on a phone: three players, their lives, and the air tank">
<img src="docs/challenge.png" width="300" alt="A finished challenge on a phone, comparing two players' depths">
</p>

There are four backgrounds: libraries, recreation, residences and engineering. Each one sinks past six real St. George campus places, and no place appears twice.

## The prompts

There are 28 prompts with 18,659 answers between them, covering St. George, UTM and UTSC. They follow two rules:

- **Complete lists only.** A prompt goes in only if a source names every possible answer, so a correct answer shouldn't be rejected. That's why there are no prompts about restaurants or clubs in general.
- **Something for everyone.** Any student, in any faculty, should have an answer.

The lists were read in December 2026 from U of T's academic calendars and websites, and from Wikipedia for buildings and most residences. Sources are noted at the top of [`questions.js`](questions.js).

**Is a real answer missing?** Please [open an issue](https://github.com/Sylvia-w-ang/uoftillion/issues) with the prompt, the answer, and a link that shows it.

## Run it yourself

It's a static site with no build step and no dependencies.

```bash
git clone https://github.com/Sylvia-w-ang/uoftillion.git
cd uoftillion
python3 -m http.server 8000
```

Then open <http://localhost:8000>.

> **Note:** a local copy still talks to the real leaderboard. Set `url` to `''` in `SUPABASE` at the top of `leaderboard.js` while testing. Dives still work, but the leaderboard and party mode are off.

### Host your own copy

1. Put the folder on any static host. For GitHub Pages, go to **Settings → Pages** and deploy the `main` branch.
2. Set `SITE` in `index.html` to your address, so shared links point to your copy.
3. For the leaderboard and party mode, create a free [Supabase](https://supabase.com/) project. Run `supabase.sql`, then `supabase-modes.sql`, in its SQL Editor.
4. Put your project URL and **publishable** key in `SUPABASE` at the top of `leaderboard.js`. Both are meant to be public. Never put a secret or `service_role` key there.

## What's in the code

| File | What it does |
| --- | --- |
| `index.html` | The whole game: screens, scoring, answer matching, modes and the sinking scene |
| `questions.js` | Every prompt and answer, with the format explained at the top |
| `leaderboard.js` | Talks to the leaderboard and party rooms |
| `supabase.sql` | The leaderboard table and its rules |
| `supabase-modes.sql` | The daily and party tables and their rules |
| `img/` | Pixel-art campus photos and the game's font |
| `docs/` | Screenshots for this page |

### Before you change something

- **Adding a prompt:** give it five tiers, common to rare, with one answer in the last. It joins random dives and packs on its own.
- **The daily:** `DECKS` in `index.html` decides its prompts. Editing that list reshuffles every past daily, so only change it from a set day onward.
- **Prompt ids:** don't rename or remove one that's in use. Challenge links, past dailies and saved scores refer to them.

### Privacy and fairness

- Progress is saved in your browser. With the leaderboard on, your chosen name, scores and a random id for your device are stored in Supabase. There are no accounts, emails or trackers.
- **Leave the board** on the leaderboard screen deletes your name and scores.
- The database tables are closed to the public. The page can only call a fixed set of functions, and none of them returns another player's id.
- Scores are worked out in the browser, so a determined person could post a fake one. Treat the leaderboard as fun, not as proof.

## Credits

Inspired by [Krillion](https://krillion.io/) and [Berkrillion](https://www.berkrillion.com/). UofTillion is a fan project. It isn't affiliated with them or with the University of Toronto.

The font is [VT323](https://fonts.google.com/specimen/VT323) by Peter Hull, under the [SIL Open Font License 1.1](https://openfontlicense.org/).

Every scene is a real photo from Wikimedia Commons, cropped, recoloured and turned into pixel art. The adapted images keep the licence of the original. The screenshots above contain them too.

<details>
<summary><b>Photo credits</b> (24 campus photos and 3 ground textures)</summary>

| Image | Shows | Original photo | By | Licence |
| --- | --- | --- | --- | --- |
| `kelly.png` | John M. Kelly Library | [J. M. Kelly Library (24356801536)](https://commons.wikimedia.org/wiki/File:J._M._Kelly_Library_%2824356801536%29.jpg) | Jeff Hitchcock | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `backcampus.png` | Back Campus Fields | [Back Campus Field, University of Toronto, Toronto, Ontario (29920134051)](https://commons.wikimedia.org/wiki/File:Back_Campus_Field%2C_University_of_Toronto%2C_Toronto%2C_Ontario_%2829920134051%29.jpg) | Ken Lund | [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/) |
| `burwash.png` | Burwash Hall | [Burwash-hall toronto](https://commons.wikimedia.org/wiki/File:Burwash-hall_toronto.jpg) | L. W. Yang | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `wallberg.png` | Wallberg Building | [Wallberg Building](https://commons.wikimedia.org/wiki/File:Wallberg_Building.JPG) | SimonP | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `robarts.png` | Robarts Library | [Robarts Library with cherry blossoms, April 2024](https://commons.wikimedia.org/wiki/File:Robarts_Library_with_cherry_blossoms%2C_April_2024.jpg) | Jason Zhang | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `gerstein.png` | Gerstein Reading Room | [GersteinReadingRoom](https://commons.wikimedia.org/wiki/File:GersteinReadingRoom.jpg) | Raysonho | Public domain |
| `fisher.png` | Fisher Rare Book Library | [Thomas Fisher Rare Book Library](https://commons.wikimedia.org/wiki/File:Thomas_Fisher_Rare_Book_Library.jpg) | Padraic Ryan | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `pratt.png` | E.J. Pratt Library | [E.J. Pratt Library, Victoria University, University of Toronto, Canada](https://commons.wikimedia.org/wiki/File:E.J._Pratt_Library%2C_Victoria_University%2C_University_of_Toronto%2C_Canada.jpg) | Ken Eckert | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| `knoxlib.png` | Knox College Library | [Knox College library 20250403 155208](https://commons.wikimedia.org/wiki/File:Knox_College_library_20250403_155208.jpg) | R Prazeres | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| `varsity.png` | Varsity Stadium | [Varsity Stadium 2008](https://commons.wikimedia.org/wiki/File:Varsity_Stadium_2008.jpg) | Nayuki | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `goldring.png` | Goldring Centre | [Goldring-Centre-for-High-Performance-Sport-in-Toronto](https://commons.wikimedia.org/wiki/File:Goldring-Centre-for-High-Performance-Sport-in-Toronto.jpg) | JasonParis, modified by Gazebo | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `athletic.png` | Athletic Centre | [Athletics Centre (5770240604)](https://commons.wikimedia.org/wiki/File:Athletics_Centre_%285770240604%29.jpg) | B Sutherland | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `arena.png` | Varsity Arena | [Varsity Arena - Toronto, ON](https://commons.wikimedia.org/wiki/File:Varsity_Arena_-_Toronto%2C_ON.jpg) | JFVoll | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| `greathall.png` | Hart House Great Hall | [Great Hall of Hart House, University of Toronto (2)](https://commons.wikimedia.org/wiki/File:Great_Hall_of_Hart_House%2C_University_of_Toronto_%282%29.jpg) | Jphillips23 | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `gradhouse.png` | Graduate House | [U of T Graduate House](https://commons.wikimedia.org/wiki/File:U_of_T_Graduate_House.JPG) | SimonP | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `woodsworth.png` | Woodsworth College Residence | [Woodsworth College Residence, University of Toronto](https://commons.wikimedia.org/wiki/File:Woodsworth_College_Residence%2C_University_of_Toronto.jpg) | Manuel Menal | [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/) |
| `whitney.png` | Whitney Hall | [Whitney Hall, University College, University of Toronto](https://commons.wikimedia.org/wiki/File:Whitney_Hall%2C_University_College%2C_University_of_Toronto.jpg) | Manuel Menal | [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/) |
| `chestnut.png` | Chestnut Residence | [Chestnut Residence](https://commons.wikimedia.org/wiki/File:Chestnut_Residence.JPG) | SimonP | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `newcollege.png` | New College Residence | [New College, Toronto](https://commons.wikimedia.org/wiki/File:New_College%2C_Toronto.JPG) | SimonP | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `fleming.png` | Sandford Fleming Building | [Sandford Fleming Building 2011 Toronto](https://commons.wikimedia.org/wiki/File:Sandford_Fleming_Building_2011_Toronto.jpg) | alexander.s.farley | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `bahen.png` | Bahen Centre | [Bahen Front View](https://commons.wikimedia.org/wiki/File:Bahen_Front_View.jpg) | Sabrerider | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `mining.png` | Lassonde Mining Building | [Mining Building](https://commons.wikimedia.org/wiki/File:Mining_Building.JPG) | SimonP | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `galbraith.png` | Galbraith Building | [Galbraith Building (5769834751)](https://commons.wikimedia.org/wiki/File:Galbraith_Building_%285769834751%29.jpg) | B Sutherland | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `myhal.png` | Myhal Centre | [Myhal Centre south facade, October 2023](https://commons.wikimedia.org/wiki/File:Myhal_Centre_south_facade%2C_October_2023.jpg) | Jason Zhang | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `soil.png` | Ground: soil layers | [Erosion of the Scarborough bluffs](https://commons.wikimedia.org/wiki/File:Erosion_of_the_Scarborough_bluffs.jpg) | sookie | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `stone.png` | Ground: Hart House stone | [Hart House, University of Toronto - south entrance view (23430919533)](https://commons.wikimedia.org/wiki/File:Hart_House%2C_University_of_Toronto_-_south_entrance_view_%2823430919533%29.jpg) | Blok 70 | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) |
| `rock.png` | Ground: cliff rock | [Scarborough Bluffs - panoramio (10)](https://commons.wikimedia.org/wiki/File:Scarborough_Bluffs_-_panoramio_%2810%29.jpg) | Eric Marshall | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |

</details>

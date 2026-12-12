<p align="center"><img src="Media/LegacyPilot.png" width="128" alt="LegacyPilot"></p>

<h1 align="center">LegacyPilot</h1>

<p align="center"><b>Your Legacy progress in WoW Forever on one page</b><br>
Challenges, rewards, exploration, weekly plan and alts in one window.</p>

<p align="center">
<a href="https://www.curseforge.com/wow/addons/legacypilot">CurseForge</a> ·
<a href="README.md">Deutsch</a> ·
<a href="CHANGELOG.md">Changes</a> ·
<a href="DATA_SOURCES.md">Data sources</a> ·
<a href="https://github.com/Necrite82/LegacyPilot/issues">Report a bug</a>
</p>

---

**Version:** 1.0.0 · WoW Forever 1.60.x (Interface 16001) · English and German

> **Questions, ideas and bugs:** on [Discord](https://discord.gg/DpsBkHtQS) or as a [GitHub issue](https://github.com/Necrite82/LegacyPilot/issues).

## What LegacyPilot does

Blizzard's Legacy window shows one character at a time and hides the useful bits a few clicks deep. LegacyPilot puts it all on one page: how many Legacy points you have and what they mean, which challenge is worth doing next, where the unexplored areas of your zone are and what's still open this week, for all your characters.

The result is a clear answer to **what to do next**, right when you log in and from the minimap.

**LegacyPilot only sets waypoints or writes to guild chat when you want it to.**

## Features

**Window (2.0)**
- Blizzard frame with five tabs below the window: **Now** (next step, favorites, "Almost done" from 75 %), **Challenges** (Open, Done), **Explore** (every zone with open areas, a click opens the map), **Week** (This week, Raid IDs) and **Alts & guild**
- Settings behind the gear, all by click; the ink and brass window stays as "classic"
- Free Legacy points show "X free - spend" and open Blizzard's Legacy window
- `/lp now`, `open`, `done`, `explore`, `week`, `raids`, `alts`, `guild`, `settings` open a page directly

**Points and rewards**
- Legacy points with an explanation: collected for the whole account, spent per character
- **Reward track** with every reward as an icon, real item and mount tooltips, ctrl-click to preview
- Your portrait with one diamond per point: brass = spent, green = still free; a reminder when points are waiting

**Tracker**
- A small list on the screen edge like Blizzard's quest tracker: your **next step** and up to three favorites with progress
- Click opens the zone map, move it anywhere, hidden in combat

**Challenges**
- Sorted into Blizzard's categories, folded, in **your own order** (arrows on every category)
- **Favorites** with a star, pinned to the top
- **Next step**: in a zone with unexplored areas exactly that zone, otherwise the challenge you're closest to
- Click a challenge to fold out its steps: green tick = done, red cross = open
- Search by name, description and category

**Explore**
- **Small zone map** in the LegacyPilot look: explored parts drawn, the rest blank, one marker per open step
- Positions from the Forever client's game data: **547 of 551 exploration steps**, also for areas you've never been to
- "Explore" opens the map on your current zone, click the zone name to pick any other
- Mouse wheel zooms, drag moves, right-click resets
- **Waypoint only on request**, with Blizzard's waypoint or TomTom
- A short chat line on login and when you enter a zone with unexplored areas

**Week**
- Countdown to the weekly reset
- PvP rank and rank points left before the weekly cap
- The weeklies from Pix Xizzix in Booty Bay (unknown ones are learned when you turn them in)
- Raid IDs with bosses down

**Alts and guild**
- All your characters side by side, the alt with the most to gain is marked
- Weekly state of every alt: weeklies, raid IDs, PvP cap
- **Guild board** of everyone using LegacyPilot, ranked by Legacy points, over the hidden addon channel
- A small card when you finish a challenge, optionally a line in guild chat

## Install

**With the CurseForge app (recommended):** search for LegacyPilot and install it.

**By hand:**
1. Download [LegacyPilot.zip](https://github.com/Necrite82/LegacyPilot/releases/latest/download/LegacyPilot.zip) (not the GitHub source archive).
2. Unpack into `World of Warcraft\_forever_\Interface\AddOns`. `LegacyPilot\LegacyPilot.toc` has to sit directly in the `LegacyPilot` folder.

| Addon | |
| --- | --- |
| TomTom | optional: waypoints with an arrow instead of Blizzard's waypoint |

## First steps

1. Click the diamond on the minimap or type `/lp`.
2. At the top you see your points and the reward track, below it the **next step**.
3. Click a challenge to see its steps; for exploration, clicking a step opens the map.
4. Log in every alt once so it shows up in the "Alts" tab.

## Commands

| Command | |
| --- | --- |
| `/lp` | open or close the window |
| `/lp map` | exploration map of your current zone |
| `/lp announce` | guild message on/off |
| `/lp hints` | zone hints in chat on/off |
| `/lp toast` | challenge card on/off |
| `/lp test` | show a test card |
| `/lp minimap` | minimap button on/off |
| `/lp tracker` | tracker on the screen edge on/off (`/lp tracker reset` puts it back) |

## Good to know

- Everything is read out of combat through the same API Blizzard's own Legacy window uses. The in-combat addon restrictions don't affect LegacyPilot.
- Exploration positions are the centre of the map piece an area uncovers. For long, thin areas the waypoint isn't always at the entrance.
- The guild board only shows guild members who run LegacyPilot themselves. Nothing is sent inside instances.

## Contributing

Bugs and ideas are welcome on [Discord](https://discord.gg/DpsBkHtQS) (no GitHub account needed) or as an [issue](https://github.com/Necrite82/LegacyPilot/issues). BugSack error messages make problems much quicker to find.

## License and data

LegacyPilot is licensed under the **GNU GPL-3.0**, see [LICENSE](LICENSE).

- Exploration positions: built by LegacyPilot itself from the Forever client tables (via [wago.tools](https://wago.tools)), see `tools/build_explore_data.py`
- Quest IDs of the weeklies: [QuestieDB](https://github.com/Questie/QuestieDB) (GPL-3.0)

Details in [DATA_SOURCES.md](DATA_SOURCES.md). World of Warcraft is a trademark of Blizzard Entertainment; LegacyPilot is an independent community project.

# LegacyPilot

**Your Legacy progress on one page. Challenges, rewards, weekly plan, alts and an exploration map, built for WoW: Forever.**

Blizzard's Legacy window shows one character at a time and hides the useful bits a few clicks deep. LegacyPilot puts it all in one small window you open from the minimap or with `/lp`.

## What it does

**Points and rewards**

- Your Legacy points at a glance, and what they mean: collected for the whole account, spent per character
- A reward track with every reward on it. Hover for the real item or mount tooltip, ctrl-click to preview
- One diamond per point on your character: brass = spent, green = still free. You also get a reminder when points are waiting

**Challenges**

- Sorted into Blizzard's categories, folded by default, in the order *you* want (arrows on each category)
- Star a challenge to pin it in "Favorites" at the top
- "Next step": the zone you're in if it still has unexplored areas, otherwise the challenge you're closest to finishing
- Click a challenge and its steps fold out: green tick = done, red cross = still open
- Search by name, description or category

**Tracker**
- A small list on the screen edge, like the quest tracker: your next step and up to three starred challenges with their progress
- Click a line to open its zone map, drag it wherever you like, hidden in combat

**Exploration**

- Click an exploration step and a small zone map opens: explored parts drawn, the rest left blank, a marker on every open step
- Positions come from the Forever game data, so this works for areas you've never been to (547 of 551 steps)
- "Explore" opens the map on the zone you're standing in, click the zone name to pick any other zone
- Mouse wheel zooms, drag moves the map, right-click resets
- Set a waypoint only when you want one (Blizzard's waypoint, or TomTom if you use it)
- A short chat line when you log in or enter a zone that still has unexplored areas

**Weekly plan**

- Countdown to the weekly reset
- PvP rank and how many rank points are left before this week's cap
- The level 60 weeklies from Pix Xizzix in Booty Bay
- Your raid IDs with bosses down
- Every alt at a glance: weeklies, raid IDs, PvP cap

**Alts and guild**

- All your characters side by side, the one with the most to gain is marked
- Guild board: everyone in your guild using LegacyPilot, ranked by Legacy points. Runs over the hidden addon channel, nothing shows in chat
- A small card when you finish a challenge, and an optional line in guild chat

## Commands

- `/lp` - open or close the window
- `/lp map` - exploration map of your current zone
- `/lp announce` - guild message on/off
- `/lp hints` - zone hints in chat on/off
- `/lp toast` - challenge card on/off (`/lp test` shows one)
- `/lp minimap` - minimap button on/off
- `/lp tracker` - tracker on the screen edge on/off (`/lp tracker reset` puts it back)

## Good to know

- Everything is read out of combat through the same API Blizzard's own Legacy window uses, so the in-combat addon restrictions don't get in the way
- English and German
- Bugs and ideas: [Discord](https://discord.gg/DpsBkHtQS) or [GitHub issues](https://github.com/Necrite82/LegacyPilot/issues)
- Source code: [github.com/Necrite82/LegacyPilot](https://github.com/Necrite82/LegacyPilot) (GPL-3.0)

---

## Deutsch

**Dein Legacy-Fortschritt auf einer Seite: Herausforderungen, Belohnungen, Wochenplan, Twinks und eine Erkundungskarte, gebaut für WoW: Forever.**

- Legacy-Punkte mit Erklärung, Belohnungsleiste mit echten Item-Tooltips und Vorschau
- Herausforderungen nach Kategorien, einklappbar, eigene Reihenfolge, Favoriten, Suche
- Nächster Schritt: deine aktuelle Zone, wenn dort noch etwas unerkundet ist, sonst die Herausforderung, der du am nächsten bist
- Schritte mit grünem Haken und rotem Kreuz, Erkundungs-Schritte auf einer kleinen Zonenkarte mit Zoom, Wegpunkt auf Wunsch
- Erkunden öffnet die Karte deiner aktuellen Zone, jede andere Zone ist per Klick wählbar
- Tracker am Bildschirmrand: nächster Schritt und bis zu drei Favoriten mit Fortschritt
- Wochenplan: Reset-Countdown, PvP-Rang-Cap, Wochenquests bei Pix Xizzix, Raid-IDs, alle Twinks
- Gilden-Rangliste, Erfolgs-Karte und optionale Gildenmeldung

Befehle: `/lp`, `/lp map`, `/lp announce`, `/lp hints`, `/lp toast`, `/lp test`, `/lp minimap`, `/lp tracker`

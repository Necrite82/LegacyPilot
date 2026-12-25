# 2.0.3

- Eastern Plaguelands: all 22 markers and waypoints were 250 to 550 yards off, they sit on their areas now. Kharanos too
- Undercity and Timbermaw Hold have a place on the map, so Tirisfal and Azshara no longer count as explored while one of them is missing
- characters are saved with their surname: two characters with the same first name no longer overwrite each other, and you are listed once on the guild board
- guild board: a dungeon, a full chat channel or a new guild no longer swallow your points. Strangers can't whisper themselves onto the board
- the guild message is not sent when you enter a dungeon right after a challenge
- points you only planned in Blizzard's window count once you confirm them
- the "World map" button in the map window is gone: it could make WoW block its own world map in combat
- a star shows up in the tracker at once, moving a group keeps the order of the ones you don't see, another page starts at its top
- classic window: a note tells you how to get back to the settings, and it works without Legacy points
- a done exploration challenge opens its map, the zone list scrolls, a battleground gives no hint for the zone around it
- smaller things: toasts wait for each other, the window width of 560 is the real minimum, settings follow the slash commands

# 2.0.2

- map: the marker you click stays where it is, it used to jump away from the area
- map and tracker notice right away when you discover an area, also with the map open
- map: a challenge without known places says so instead of "everything here is explored"
- new accounts without Legacy points can use the window: explore, week, alts and settings work from the start
- the search on the first page finds every open challenge, and it works on the week and settings pages
- capital and small umlauts: "Nächster Schritt" is written correctly, "östliche" finds "Östliche Königreiche"
- classic window: `/lp settings` opens the settings there too, so you can get back to Blizzard's look, and `/lp week`, `raids`, `done`, `alts` open their page
- the toast waits until the fight is over
- clicking the tracker or the toast no longer closes an open window
- guild board: points earned in a dungeon or shortly after each other reach your guild now. Broken messages from others can't disturb the window any more
- empty pages say why they are empty, buttons for Blizzard's windows say that they don't work in combat

# 2.0.1

- settings page: its header no longer shows a "+" and cannot be folded away, the list is always open

# 2.0.0

- new window in Blizzard's look: rock background, metal frame, the round close button and five tabs below the window: Now, Challenges, Explore, Week, Alts & guild. Pages of a tab sit as red buttons in the header. The ink and brass window stays as "classic" in the settings.
- Now: your next step, starred challenges and everything at 75 % or more under "Almost done"
- Explore: every zone with its open areas, a click opens the zone map; "Map of this zone" in the header
- Week has its own pages for this week and raid IDs, Alts & guild for your alts and the guild board
- settings page behind the gear: guild message, zone hints, toast, tracker, minimap button and window layout per click, plus test toast and tracker reset
- free Legacy points show a "X free - spend" button that opens Blizzard's Legacy window
- `/lp now`, `open`, `done`, `explore`, `week`, `raids`, `alts`, `guild`, `settings` open the page directly (German words work too)
- the window can be moved by its title bar
- fix: turning in a quest could throw an error when the game hands out the quest giver as a secret value
- offline tests for the window, run on every release

# 1.1.1

- guild board: one line per account instead of one per character. Legacy points belong to the account, so your alts showed up as extra players with the same points. The line is named after the character seen last, the others are listed as alts. Players still on an older version show up once per character until they update.

# 1.1.0

- tracker: a small list on the screen edge with your next step and up to three starred challenges, with progress ("4 areas left", "6/9"). Click a line to open its zone map or the window, drag the header to move it, `/lp tracker` switches it off, `/lp tracker reset` puts it back. Hidden in combat.
- minimap tooltip: also shows the next step, how many areas are left in the zone you're in, and the time until the weekly reset

# 1.0.0

First stable release.

- own icon for the minimap button and the addon list: brass diamond with a green core
- releases are built once and published in two separate steps, GitHub and CurseForge

Everything from the 0.x versions: Legacy points and reward track, challenges with categories, favorites, steps and search, a zoomable exploration map with waypoints for 547 areas, weekly plan, alts, guild board, toast and zone hints.

# 0.9.0

- real buttons in the LegacyPilot look instead of plain text links
- zone map: mouse wheel zooms towards the cursor, drag to move, right-click resets
- the card on top of the Open tab now prefers the zone you're in ("Right here: Feralas") with a map button, and is a bit quieter
- one line in chat when you log in or enter a zone with unexplored areas (`/lp hints` to turn it off)

# 0.8.0

- "Explore" at the bottom of the window (or `/lp map`) opens the map on the zone you're in
- click the zone name in the map window to switch to any other zone, with how many steps are still open
- zones with something left to explore come first, the one you're in is marked

# 0.7.1

- fix: map window could get stuck half built (`MapView.lua:135: attempt to index field 'stepName'`)
- if building the map window ever fails, it is thrown away and tried again next time, the real error goes to BugSack

# 0.7.0

- clicking a step opens a small zone map in the LegacyPilot look: explored parts drawn, unexplored left blank, a marker on every open step
- the waypoint is only set when you press "Set waypoint" in the map window
- your own position shows on the map as a small diamond in your class colour
- the challenge tooltip no longer repeats the steps, they're in the list now

# 0.6.0

- waypoints for every exploration step, also for areas none of your characters has seen yet
- positions come from the Forever game data (the map pieces an area uncovers), 547 of 551 steps covered
- learning while you travel stays as a fallback
- `tools/build_explore_data.py` rebuilds the data after a patch

# 0.5.0

- click a challenge to fold out its steps: green tick = done, red cross = still open
- exploration steps get a waypoint (Blizzard waypoint, or TomTom if you have it)
- LegacyPilot learns where every area is while you travel, account-wide, so your main's trips become waypoints for your alts
- "Open map" jumps to the zone, the fog shows what's left; "Open in the Legacy window" is there too

# 0.4.0

- a small card drops in when you finish a challenge: points, and how far to the next reward (`/lp toast` to turn it off, `/lp test` to see it)
- guild board in the Alts tab: everyone in your guild running LegacyPilot, ranked by Legacy points (hidden addon channel, nothing in chat)
- "Next step" card on top of the Open tab: the challenge you're closest to finishing

# 0.3.1

- window can be resized: drag the little diamonds in the bottom right corner, size is saved
- search got its own line under the tabs
- the reward track stretches with the window

# 0.3.0

- new "Week" tab with the weekly reset countdown
- PvP rank and how many rank points are left before this week's cap
- the level 60 weeklies from Pix Xizzix in Booty Bay, done or open
- weeklies we don't know yet are picked up automatically when you turn them in at Pix
- raid IDs of this week with bosses down
- every alt at a glance: weeklies done, raid IDs, PvP cap
- "Characters" tab is now called "Alts"

# 0.2.1

- header explains itself: "4 of 65 - collected, shared by all characters"
- character block with your portrait and one diamond per point (brass = spent, green = free)
- tooltips explain account vs. character points and show the split over the three trees
- click the character block to open the Legacy window and spend points

# 0.2.0

- new header: big point count and a reward track with every reward as an icon
- hover a reward for the real item/mount tooltip, ctrl-click to preview it
- categories start folded
- move categories up and down with the little arrows, the order is saved
- star a challenge to pin it in "Favorites" at the top

# 0.1.5

- search field above the list (name, description, category; Esc clears it)
- characters tab marks the alt with the most open class challenges

# 0.1.4

- reminder in chat when the character has unspent Legacy points (on login and when a new one comes in)
- small green diamond on the minimap button while points are free

# 0.1.3

- challenges are grouped by category (professions, exploration, ...), click a header to fold it
- groups with the most open points come first
- tooltip lists the single steps of a challenge
- progress of 75% and more is highlighted as "almost"

# 0.1.2

- fix: window didn't open (broken line in the translations)
- characters are stored without the empty realm suffix

# 0.1.1

- minimap button (left-click opens, right-click toggles the guild message, drag to move)
- `/lp minimap` hides/shows it
- release zip is now just `LegacyPilot.zip`

# 0.1.0

- first version: summary, open/done challenges, character list, guild message

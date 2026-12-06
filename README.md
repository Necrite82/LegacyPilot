# LegacyPilot

A small window for the Legacy system in World of Warcraft: Forever.

Blizzard's Legacy window shows one character at a time and buries the useful
bits a few clicks deep. LegacyPilot puts the important numbers on one page:

- account points and a reward track with every reward (real item tooltips)
- points spent / free on the character you're playing
- open challenges by category, foldable and in your own order, with progress
- favorites pinned at the top
- steps of every challenge with ticks and crosses
- a small exploration map for any zone, opens on the one you're in, waypoints on request
- all your characters side by side (each one has to log in once)
- a weekly plan: reset timer, PvP rank cap, level 60 weeklies, raid IDs, per alt
- an optional line in guild chat when you finish a challenge
- a small toast when a challenge is done
- a guild board: who in your guild has the most Legacy points
- a "next step" hint: the challenge you're closest to

Click the book on the minimap or type `/lp`. `/lp announce` switches the guild
message off, `/lp minimap` hides the button.

## Install

Grab `LegacyPilot.zip` from the [Releases](https://github.com/Necrite82/LegacyPilot/releases)
page and unpack it into `World of Warcraft\_forever_\Interface\AddOns\`.

Don't use the green "Code > Download ZIP" button - that folder is called
`LegacyPilot-main` and WoW won't load it unless you rename it to `LegacyPilot`.

## Notes

Everything is read out of combat through the same API Blizzard's own Legacy
UI uses (achievements, `C_Traits`, `C_MajorFactions`), so the Midnight addon
restrictions don't get in the way.

Bugs and ideas: open an issue.

## License

GPL-3.0, see `LICENSE`.

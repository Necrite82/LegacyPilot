# LegacyPilot

A small window for the Legacy system in World of Warcraft: Forever.

Blizzard's Legacy window shows one character at a time and buries the useful
bits a few clicks deep. LegacyPilot puts the important numbers on one page:

- account points and how far you are from the next reward
- points spent / free on the character you're playing
- open challenges sorted by how many points they give, with progress
- all your characters side by side (each one has to log in once)
- an optional line in guild chat when you finish a challenge

Type `/lp` to open it, `/lp announce` to switch the guild message off.

## Install

Copy the `LegacyPilot` folder into `World of Warcraft\_forever_\Interface\AddOns\`.

## Notes

Everything is read out of combat through the same API Blizzard's own Legacy
UI uses (achievements, `C_Traits`, `C_MajorFactions`), so the Midnight addon
restrictions don't get in the way.

Bugs and ideas: open an issue.

## License

GPL-3.0, see `LICENSE`.

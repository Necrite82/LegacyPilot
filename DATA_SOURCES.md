# Datenherkunft / Data sources

**Stand:** 2026-12-06 · WoW Forever Client-Build 1.60.1.71309

## Was LegacyPilot zur Laufzeit liest

Punkte, Herausforderungen, Belohnungen, PvP-Rang, Raid-IDs und Wochenquests kommen zur Laufzeit aus der Spiel-API (Erfolge, `C_Traits`, `C_MajorFactions`, `C_QuestLog`, gespeicherte Instanzen). Die IDs dafür (Legacy-Währung, Bäume, Belohnungsleiste, PvP-Rang-Fraktion) stehen in Blizzards eigenem Interface-Code (`Constants.LegacyConsts`, `Blizzard_UIPanels_Game/Camelot/PVPRankFrame.lua`).

## Mitgelieferte Daten

| Datei | Quelle | Inhalt |
|---|---|---|
| `ExploreData.lua` | Tabellen des WoW-Forever-Clients über [wago.tools](https://wago.tools): `WorldMapOverlay`, `UiMapXMapArt`, `UiMapArt`, `UiMapArtStyleLayer`, `Criteria` | Position jedes Erkundungs-Schritts auf seiner Zonenkarte (Mitte des Kartenstücks, das er aufdeckt) und Positionen der Gebiete für den Namensabgleich |
| `Week.lua` | [QuestieDB](https://github.com/Questie/QuestieDB) (GPL-3.0), Forever-Korrekturen | Quest-IDs der Wochenquests bei Pix Xizzix und seine NPC-ID |

Übernommen werden nur Fakten (IDs, Zahlen), keine Dateien.

## Neu bauen

`python tools/build_explore_data.py [build]` lädt die Client-Tabellen für den angegebenen (oder neuesten) Forever-Build von wago.tools und schreibt `ExploreData.lua` neu. Nach einem Patch reicht das, um die Erkundungs-Positionen anzupassen.

## Selbst gelernt

Zwei Dinge lernt LegacyPilot im Spiel und speichert sie accountweit in `LegacyPilotDB`:

- Gebiete, an denen du vorbeikommst, als Ausweich-Position, falls ein Erkundungs-Schritt in den Spieldaten fehlt
- Wochenquests, die du bei Pix Xizzix abgibst und die LegacyPilot noch nicht kannte

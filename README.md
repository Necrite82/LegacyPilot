<p align="center"><img src="Media/LegacyPilot.png" width="128" alt="LegacyPilot"></p>

<h1 align="center">LegacyPilot</h1>

<p align="center"><b>Dein Legacy-Fortschritt in WoW Forever auf einer Seite</b><br>
Herausforderungen, Belohnungen, Erkundung, Wochenplan und Twinks in einem Fenster.</p>

<p align="center">
<a href="https://www.curseforge.com/wow/addons/legacypilot">CurseForge</a> ·
<a href="README.en.md">English</a> ·
<a href="CHANGELOG.md">Änderungen</a> ·
<a href="DATA_SOURCES.md">Datenquellen</a> ·
<a href="https://github.com/Necrite82/LegacyPilot/issues">Fehler melden</a>
</p>

---

**Stand:** 1.0.0 · WoW Forever 1.60.x (Interface 16001) · Deutsch und Englisch

> **Fragen, Ideen und Fehler:** im [Discord](https://discord.gg/DpsBkHtQS) oder als [GitHub-Issue](https://github.com/Necrite82/LegacyPilot/issues).

## Was LegacyPilot macht

Blizzards Legacy-Fenster zeigt immer nur einen Charakter und versteckt das Wichtige ein paar Klicks tief. LegacyPilot holt alles auf eine Seite: wie viele Legacy-Punkte du hast und was sie bedeuten, welche Herausforderung sich als Nächstes lohnt, wo die unerkundeten Gebiete deiner Zone liegen und was diese Woche noch offen ist, für alle deine Charaktere.

Daraus entsteht eine klare Antwort auf die Frage **was du als Nächstes tun solltest**, direkt beim Einloggen und an der Minimap.

**LegacyPilot setzt Wegpunkte und schreibt in den Gildenchat nur, wenn du es willst.**

## Funktionen

**Fenster (2.0)**
- Blizzard-Rahmen mit fünf Reitern unter dem Fenster: **Jetzt** (nächster Schritt, Favoriten, „Fast geschafft“ ab 75 %), **Herausforderungen** (Offen, Erledigt), **Erkunden** (alle Gebiete mit offenen Bereichen, Klick öffnet die Karte), **Woche** (Diese Woche, Raid-IDs) und **Twinks & Gilde**
- Einstellungen hinter dem Zahnrad, alles per Klick; das alte Tinte-und-Messing-Fenster bleibt als „Klassisch“ wählbar
- Freie Legacy-Punkte zeigen „X frei – ausgeben“ und öffnen Blizzards Legacy-Fenster

**Punkte und Belohnungen**
- Legacy-Punkte mit Erklärung: gesammelt für den ganzen Account, verteilt pro Charakter
- **Belohnungsleiste** mit jeder Belohnung als Icon, echter Item- und Mount-Tooltip, Strg-Klick für die Vorschau
- Dein Porträt mit einer Raute pro Punkt: Messing = verteilt, Grün = noch frei; Hinweis, wenn Punkte warten

**Tracker**
- Kleine Liste am Bildschirmrand wie Blizzards Quest-Tracker: dein **nächster Schritt** und bis zu drei Favoriten mit Fortschritt
- Klick öffnet die Zonenkarte, frei verschiebbar, im Kampf ausgeblendet

**Herausforderungen**
- Nach Blizzards Kategorien, zugeklappt, in **deiner eigenen Reihenfolge** (Pfeile an jeder Kategorie)
- **Favoriten** per Stern, oben angeheftet
- **Nächster Schritt**: in einer Zone mit offenen Gebieten genau diese Zone, sonst die Herausforderung, der du am nächsten bist
- Ein Klick klappt die Schritte auf: grüner Haken = erledigt, rotes Kreuz = offen
- Suche nach Name, Beschreibung und Kategorie

**Erkunden**
- **Kleine Zonenkarte** im LegacyPilot-Stil: Erforschtes gezeichnet, Unerforschtes leer, eine Markierung pro offenem Schritt
- Positionen aus den Spieldaten des Forever-Clients: **547 von 551 Erkundungs-Schritten**, auch für Gebiete, in denen du nie warst
- „Erkunden“ öffnet die Karte deiner aktuellen Zone, jede andere Zone ist per Klick auf den Namen wählbar
- Mausrad zoomt, Ziehen verschiebt, Rechtsklick setzt zurück
- **Wegpunkt nur auf Knopfdruck**, mit Blizzards Wegpunkt oder TomTom
- Kurze Chatzeile beim Login und beim Betreten einer Zone mit offenen Gebieten

**Woche**
- Countdown bis zum Wochen-Reset
- PvP-Rang und Rangpunkte bis zum Wochen-Cap
- Wochenquests bei Pix Xizzix in Beutebucht (unbekannte lernt LegacyPilot bei der Abgabe)
- Raid-IDs mit besiegten Bossen

**Twinks und Gilde**
- Alle Charaktere nebeneinander, der Twink mit dem meisten Potenzial ist markiert
- Wochenstand jedes Twinks: Weeklies, Raid-IDs, PvP-Cap
- **Gilden-Rangliste** aller LegacyPilot-Nutzer nach Legacy-Punkten, über den unsichtbaren Addon-Kanal
- Erfolgs-Karte bei geschafften Herausforderungen, optional eine Zeile im Gildenchat

## Installation

**Über die CurseForge-App (empfohlen):** LegacyPilot suchen und installieren.

**Von Hand:**
1. [LegacyPilot.zip](https://github.com/Necrite82/LegacyPilot/releases/latest/download/LegacyPilot.zip) herunterladen (nicht das GitHub-Quellcode-Archiv).
2. Nach `World of Warcraft\_forever_\Interface\AddOns` entpacken. `LegacyPilot\LegacyPilot.toc` muss direkt im Ordner `LegacyPilot` liegen.

| Addon | |
| --- | --- |
| TomTom | optional: Wegpunkte mit Pfeil statt Blizzards Wegpunkt |

## Erste Schritte

1. Auf die Raute an der Minimap klicken oder `/lp` eingeben.
2. Oben siehst du deine Punkte und die Belohnungsleiste, darunter den **nächsten Schritt**.
3. Eine Herausforderung anklicken, um ihre Schritte zu sehen; bei Erkundungen öffnet ein Klick auf einen Schritt die Karte.
4. Jeden Twink einmal einloggen, damit er im Reiter „Twinks“ erscheint.

## Befehle

| Befehl | |
| --- | --- |
| `/lp` | Fenster öffnen oder schließen |
| `/lp map` | Erkundungskarte deiner aktuellen Zone |
| `/lp announce` | Gildenmeldung an/aus |
| `/lp hints` | Zonen-Hinweise im Chat an/aus |
| `/lp toast` | Erfolgs-Karte an/aus |
| `/lp test` | Erfolgs-Karte zur Probe zeigen |
| `/lp minimap` | Minimap-Button an/aus |
| `/lp tracker` | Tracker am Bildschirmrand an/aus (`/lp tracker reset` setzt ihn zurück) |
| `/lp jetzt`, `offen`, `erledigt`, `erkunden`, `woche`, `raids`, `twinks`, `gilde`, `einstellungen` | Seite direkt öffnen (englische Wörter gehen auch) |

## Gut zu wissen

- Alles wird außerhalb des Kampfes über dieselben Schnittstellen gelesen, die Blizzards Legacy-Fenster nutzt. Die Addon-Einschränkungen im Kampf betreffen LegacyPilot nicht.
- Erkundungs-Positionen sind die Mitte des Kartenstücks, das ein Gebiet aufdeckt. Bei langgezogenen Gebieten liegt der Wegpunkt deshalb nicht immer am Eingang.
- Die Gilden-Rangliste zeigt nur Gildenmitglieder, die LegacyPilot selbst installiert haben. In Instanzen wird nichts gesendet.

## Mitmachen

Fehler und Ideen gern im [Discord](https://discord.gg/DpsBkHtQS) (auch ohne GitHub-Konto) oder als [Issue](https://github.com/Necrite82/LegacyPilot/issues). Mit Fehlermeldungen aus BugSack lässt sich ein Problem am schnellsten finden.

## Lizenz und Daten

LegacyPilot steht unter der **GNU GPL-3.0**, siehe [LICENSE](LICENSE).

- Erkundungs-Positionen: von LegacyPilot selbst gebaut aus den Tabellen des Forever-Clients (über [wago.tools](https://wago.tools)), siehe `tools/build_explore_data.py`
- Quest-IDs der Wochenquests: [QuestieDB](https://github.com/Questie/QuestieDB) (GPL-3.0)

Einzelheiten in [DATA_SOURCES.md](DATA_SOURCES.md). World of Warcraft ist eine Marke von Blizzard Entertainment; LegacyPilot ist ein unabhängiges Community-Projekt.

local _, ns = ...

local L = {
	ACCOUNT        = "Account",
	CHARACTER      = "This character",
	NEXT_REWARD    = "Next reward",
	AT_POINTS      = "at %d points",
	ALL_REWARDS    = "Everything unlocked",
	FREE           = "%d free",
	TAB_OPEN       = "Open",
	TAB_DONE       = "Done",
	TAB_CHARS      = "Characters",
	ELSEWHERE      = "done on another character",
	NOTHING_OPEN   = "Nothing left to do. Nice.",
	NOTHING_DONE   = "No challenges done yet.",
	LOCKED         = "Legacy isn't unlocked on this character yet.",
	CHAR_LINE      = "Level %d  ·  class %d/%d  ·  %s",
	YOU            = "(you)",
	ALMOST         = "almost",
	BEST_ALT       = "most to gain",
	SEARCH         = "Search...",
	NO_MATCH       = "Nothing found.",
	FREE_POINTS    = "%d Legacy point(s) free on this character - spend them in the Legacy window.",
	CLICK_HINT     = "Click: open in the Legacy window\nShift-click: link in chat",
	ANNOUNCE       = "Guild message",
	ON             = "on",
	OFF            = "off",
	ANNOUNCE_MSG   = "[LegacyPilot] %s done (+%d) - now %d/%d Legacy points",
	HELP           = "/lp - toggle window, /lp announce - guild message on/off, /lp minimap - minimap button on/off",
	MINIMAP_HINT   = "Left-click: open\nRight-click: guild message on/off\nDrag: move",
	DATE           = "%Y-%m-%d",
}

if GetLocale() == "deDE" then
	L.ACCOUNT      = "Account"
	L.CHARACTER    = "Dieser Charakter"
	L.NEXT_REWARD  = "Nächste Belohnung"
	L.AT_POINTS    = "bei %d Punkten"
	L.ALL_REWARDS  = "Alles freigeschaltet"
	L.FREE         = "%d frei"
	L.TAB_OPEN     = "Offen"
	L.TAB_DONE     = "Erledigt"
	L.TAB_CHARS    = "Charaktere"
	L.ELSEWHERE    = "auf anderem Charakter erledigt"
	L.NOTHING_OPEN = "Alles erledigt. Stark."
	L.NOTHING_DONE = "Noch nichts erledigt."
	L.LOCKED       = "Legacy ist auf diesem Charakter noch nicht freigeschaltet."
	L.CHAR_LINE    = "Stufe %d  ·  Klasse %d/%d  ·  %s"
	L.YOU          = "(du)"
	L.ALMOST       = "fast geschafft"
	L.BEST_ALT     = "lohnt sich am meisten"
	L.SEARCH       = "Suchen..."
	L.NO_MATCH     = "Nichts gefunden."
	L.FREE_POINTS  = "%d Legacy-Punkt(e) frei auf diesem Charakter - verteile sie im Legacy-Fenster."
	L.CLICK_HINT   = "Klick: im Legacy-Fenster öffnen\nShift-Klick: in den Chat verlinken"
	L.ANNOUNCE     = "Gildenmeldung"
	L.ON           = "an"
	L.OFF          = "aus"
	L.ANNOUNCE_MSG = "[LegacyPilot] %s geschafft (+%d) - jetzt %d/%d Legacy-Punkte"
	L.HELP         = "/lp - Fenster an/aus, /lp announce - Gildenmeldung an/aus, /lp minimap - Minimap-Button an/aus"
	L.MINIMAP_HINT = "Linksklick: öffnen\nRechtsklick: Gildenmeldung an/aus\nZiehen: verschieben"
	L.DATE         = "%d.%m.%Y"
end

ns.L = L

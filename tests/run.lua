-- Simulated client for the window: real Locale, Widgets and UI files, the
-- data modules replaced by small fixtures. Run from the addon folder.
local frames, methods = {}, {}
local function noop() end
local meta = { __index = function(_, key)
	return methods[key] or (type(key) == "string" and key:match("^[A-Z]") and noop or nil)
end }
function CreateFrame(kind, name, parent, template)
	local f = setmetatable({ kind = kind, parent = parent, scripts = {}, shown = true, template = template }, meta)
	frames[#frames + 1] = f
	if name then _G[name] = f end
	return f
end
function methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function methods:CreateMaskTexture() return CreateFrame("MaskTexture", nil, self) end
function methods:SetScript(event, fn) self.scripts[event] = fn end
function methods:HookScript(event, fn) self.scripts[event] = fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:SetText(text) self.text = text end
function methods:GetText() return self.text end
function methods:Show()
	local was = self.shown
	self.shown = true
	if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:SetShown(on) if on then self:Show() else self.shown = false end end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetWidth(w) self.width = w end
function methods:GetWidth() return self.width or 100 end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetStringWidth() return #(self.text or "") * 6 end
function methods:GetFrameLevel() return 1 end
function methods:SetPoint(...) self.anchor = { ... } end
function methods:GetParent() return self.parent end
function methods:SetDataProvider(provider, retain) self.provider, self.retained = provider, retain end

GetLocale = function() return "deDE" end
time, date = os.time, os.date
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
tinsert, UISpecialFrames = table.insert, {}
UnitName = function() return "Tester" end
UnitClass = function() return "Jäger", "HUNTER" end
UnitLevel = function() return 60 end
IsInGuild = function() return false end
IsModifiedClick = function() return false end
GetAchievementNumCriteria = function() return 0 end
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1 } end })
C_AddOns = { GetAddOnMetadata = function() return "test" end }
GameTooltip = CreateFrame("GameTooltip")
CreateDataProvider = function(rows) return { rows = rows } end
ScrollBoxConstants = { RetainScrollPosition = true }
local initRow
CreateScrollBoxListLinearView = function()
	return setmetatable({ SetElementInitializer = function(_, _, init) initRow = init end }, meta)
end
ScrollUtil = { InitScrollBoxListWithScrollBar = noop }
SetPortraitTexture = noop

local ns = {}
for _, file in ipairs({ "Locale.lua", "Widgets.lua", "UI.lua" }) do
	assert(loadfile(file))("LegacyPilot", ns)
end
local L = ns.L

-- fixtures
local challenges = {
	{ id = 1, name = "Erforscht Feralas", group = "Erkunden", category = "Kalimdor", points = 1, have = 14, need = 16 },
	{ id = 2, name = "Meister", group = "Dungeons", points = 1, have = 1, need = 17 },
	{ id = 3, name = "Novize", group = "Dungeons", points = 1, done = true },
}
local free = 0
ns.db = { chars = { ["Tester-Realm"] = { name = "Tester", class = "HUNTER", level = 60 } }, expanded = {}, groupOrder = {},
	favorites = {}, tracker = {}, minimap = {}, announce = true, toast = true }
ns.playerKey = "Tester-Realm"
ns.Data = {
	IsUnlocked = function() return true end,
	GetChallenges = function() return challenges end,
	GetAccountPoints = function() return 4, 65 end,
	GetCharacterPoints = function() return 4, free, 4 end,
	GetRewards = function() return {}, 4 end,
	GetTreeSpending = function() return {} end,
	NextStep = function() return nil end,
}
ns.Explore = {
	ZoneIndex = function() return { [10] = { map = 10, name = "Feralas", title = "Erforscht Feralas", open = 2, steps = {} },
		[11] = { map = 11, name = "Durotar", title = "Erforscht Durotar", open = 0, steps = {} } } end,
	CurrentZone = function() return 10 end,
	Spot = noop, ZoneFor = noop,
}
ns.Week = { GetPvP = noop, GetWeeklies = function() return {} end, GetRaids = function() return {} end,
	GetResetIn = function() return 3600 end }
ns.Guild = { GetBoard = function() return {} end }
local opened
ns.MapView = { OpenZone = function(_, map) opened = map end, OpenHere = noop, Open = noop }
ns.Tracker = { Toggle = function() ns.db.tracker.hide = not ns.db.tracker.hide end, Reset = noop }
ns.ToggleMinimapButton = function() ns.db.minimap.hide = not ns.db.minimap.hide end

local printed, tracked = nil, 0
ns.Print = function(text) printed = text end
ns.Tracker.Update = function() tracked = tracked + 1 end

local UI = ns.UI
local function rows() return LegacyPilotFrame.scrollBox.provider.rows end
local function names()
	local list = {}
	for _, row in ipairs(rows()) do list[#list + 1] = row.name end
	return table.concat(list, "|")
end
local function button(label)
	for _, f in ipairs(frames) do
		if f.label and f.label.text and f.label.text:find(label, 1, true) and f:IsVisible() then return f end
	end
end

UI:Toggle()
local frame = LegacyPilotFrame
assert(frame.wow and frame.rock and frame.width >= 560, "Blizzard layout by default")
assert(LegacyPilotAreaTab1 and LegacyPilotAreaTab5, "Five tabs below the window")
assert(frame.titleBar and frame.titleBar.scripts.OnDragStart, "The title bar moves the window")
assert(names():find("Erforscht Feralas", 1, true) and names():find(L.ALMOST_DONE, 1, true), "Jetzt lists what is almost done")
assert(names():find(L.NOW_EMPTY, 1, true), "Jetzt explains the star when nothing is starred")
assert(frame.search.anchor[3] == -132, "Without page buttons the list moves up")

ns.db.favorites[2] = true
UI:Update()
assert(names():find(L.FAVORITES, 1, true) and not names():find(L.NOW_EMPTY, 1, true), "Starred challenges show on Jetzt")

UI:OpenArea("challenges")
assert(button(L.TAB_OPEN) and button(L.TAB_DONE), "Challenges has open and done pages")
assert(button(L.TAB_OPEN).pressed, "The open page is pressed")
assert(frame.search.anchor[3] == -160, "With page buttons the list makes room")
ns.db.expanded.Dungeons = true
UI:OpenArea("challenges", "done")
assert(names():find("Novize", 1, true) and not names():find("Meister", 1, true), "Done page lists done challenges")

UI:OpenArea("explore")
assert(rows()[1].name:find("Feralas", 1, true) and rows()[2].name == "Durotar", "Zones with open areas first")
rows()[1].onClick()
assert(opened == 10, "A zone row opens its map")

UI:OpenArea("week", "raids")
assert(rows()[1].key == "week:raids" and #rows() == 2, "Raid IDs only on their page")
UI:OpenArea("people", "alts")
assert(rows()[1].key == "people:alts", "Alts page")

free = 2
UI:Update()
assert(frame.spend:IsShown() and frame.spend.label.text:find("2", 1, true), "Free points offer to spend them")
free = 0

-- settings behind the gear, toggled by clicking rows
frame.gear.scripts.OnClick(frame.gear)
assert(rows()[1].key == "settings", "The gear opens the settings")
assert(rows()[1].fixed, "The settings header cannot fold")
local toast
for _, row in ipairs(rows()) do if row.name == L.TOAST_OPTION then toast = row end end
toast.onClick()
assert(ns.db.toast == false, "Settings rows switch options")
for _, row in ipairs(rows()) do
	if row.name == L.LAYOUT then row.onClick() break end
end
assert(ns.db.layout == "classic" and not frame.wow and not frame.rock:IsShown(), "Back to the classic window")
assert(frame.tabs.open:IsShown() and not LegacyPilotAreaTab1:IsShown(), "Classic tabs return")
ns.db.layout = nil
UI:ApplyLayout()
assert(frame.wow, "And to Blizzard's frame again")

assert(UI.Pages.gilde[1] == "people" and UI.Pages.einstellungen == "settings", "Slash words for the pages")

-- 2.0.2: searching on the first page, an account without Legacy, the classic window and its settings, capitals
UI:OpenArea("now")
frame.search.text = "feralas"
UI:Update()
assert(names():find("Erforscht Feralas", 1, true) and not names():find(L.NOW_EMPTY, 1, true), "The search looks through all open challenges")
frame.search.text = "gibtesnicht"
UI:Update()
assert(#rows() == 0 and frame.empty.shown and frame.empty.text == L.NO_MATCH, "and says when there is nothing")
frame.search.text = ""
ns.Data.IsUnlocked = function() return false end
UI:OpenArea("now")
assert(#rows() == 0 and frame.empty.text == L.LOCKED and LegacyPilotAreaTab1:IsShown(), "Locked, but with its tabs")
UI:OpenArea("explore")
assert(names():find("Durotar", 1, true), "Exploring works without Legacy points")
ns.Data.IsUnlocked = function() return true end
ns.db.layout = "classic"
UI:ApplyLayout()
UI.settings = true
UI:Update()
assert(rows()[1].key == "settings", "The classic window shows the settings")
UI:OpenArea("week", "raids")
assert(rows()[1].key == "week:now", "and the page a command asks for")
ns.db.layout = nil
UI:ApplyLayout()
UI:Toggle()
UI:Open()
assert(frame:IsShown())
UI:Open()
assert(frame:IsShown(), "Open never closes")

-- 2.0.3: way back from the classic window, locked accounts there, scrolling, stars, group order
ns.db.layout = nil
UI:ApplyLayout()
UI.settings = true
UI:Update()
for _, row in ipairs(rows()) do
	if row.name == L.LAYOUT then row.onClick() break end
end
assert(printed == L.LAYOUT_BACK, "The classic window says how to get back")
ns.Data.IsUnlocked = function() return false end
UI:OpenArea("now")
assert(frame.empty.shown and frame.empty.text == L.LOCKED, "Classic and locked says why it is empty")
UI.settings = true
UI:Update()
assert(#rows() > 5 and not frame.empty.shown, "but shows its settings")
ns.Data.IsUnlocked = function() return true end
UI.settings, ns.db.layout = nil, nil
UI:ApplyLayout()
UI:OpenArea("explore")
assert(not frame.scrollBox.retained, "Another page starts at the top")
UI:Update()
assert(frame.scrollBox.retained, "The same page stays where it is")
local star = CreateFrame("Button")
initRow(star, challenges[1])
star.data = { id = 1 }
star.star.scripts.OnClick(star.star)
assert(tracked == 1 and ns.db.favorites[1], "A star reaches the tracker at once")
ns.db.favorites[1] = nil
star.data = { key = "C" }
UI.visibleOrder, ns.db.groupOrder = { "A", "C" }, { "B", "A", "C" }
star.up.scripts.OnClick(star.up)
assert(table.concat(ns.db.groupOrder) == "BCA", "Hidden groups keep their place")
ns.db.groupOrder = {}
assert(ns.Upper("Nächster Schritt") == "NÄCHSTER SCHRITT" and ns.Lower("Östliche") == "östliche")

-- guild: nothing that could not be sent gets lost, foreign data is cleaned
do
	local now, inside, sent, timers, earned, result = 1000, false, {}, {}, 4, 0
	local saved = { GetTime, time, IsInInstance, C_Timer, C_ChatInfo, IsInGuild, GetGuildInfo, UnitName, Ambiguate, strsplit, UnitClass }
	GetTime, time = function() return now end, function() return now end
	IsInInstance, IsInGuild, GetGuildInfo = function() return inside end, function() return true end, function() return "Gilde" end
	UnitName, UnitClass, Ambiguate = function() return "Ich" end, function() return "Magier", "MAGE" end, function(name) return name end
	strsplit = function(_, text)
		local parts = {}
		for part in (text .. ":"):gmatch("([^:]*):") do parts[#parts + 1] = part end
		return (unpack or table.unpack)(parts, 1, 7)
	end
	C_Timer = { After = function(wait, fn) timers[#timers + 1] = { now + wait, fn } end }
	C_ChatInfo = { SendAddonMessage = function(_, text)
		if result == 0 then sent[#sent + 1] = text end
		return result
	end }
	local myGuild = "Gilde"
	GetGuildInfo = function() return myGuild end
	local function run(seconds)
		for _ = 1, seconds do
			now = now + 1
			for i = #timers, 1, -1 do
				if timers[i][1] <= now then table.remove(timers, i)[2]() end
			end
		end
	end
	local data, guild = ns.Data.GetAccountPoints, ns.Guild
	ns.Data.GetAccountPoints = function() return earned, 65 end
	ns.Data.PlayerName = function() return "Ich Selbst", "Ich" end
	ns.db.guild, ns.db.chars = { Gilde = { Ich = { earned = 4, total = 65, seen = 1000, account = "abc" } } }, ns.db.chars or {}
	ns.db.account = "abc"
	assert(loadfile("Guild.lua"))("LegacyPilot", ns)
	ns.Guild:Init()
	run(13)
	assert(#sent == 1 and sent[1]:find("^H:1:4:"), "Hello after the login")
	earned = 5; ns.Guild:UpdateSelf(); run(10)
	earned = 6; ns.Guild:UpdateSelf()
	assert(#sent == 1); run(140)
	assert(sent[#sent]:find("^D:1:6:"), "Two gains in a minute: the last number arrives")
	inside = true; earned = 8; ns.Guild:UpdateSelf(); run(200)
	local before = #sent
	inside = false; run(70)
	assert(#sent == before + 1 and sent[#sent]:find("^D:1:8:"), "Points from the dungeon arrive after it")
	ns.UI = nil
	ns.Guild:OnMessage("LegacyPilot", "D:1:5:10", "GUILD", "Fremd")
	ns.Guild:OnMessage("LegacyPilot", "D:1:5:10:HACKER:|cffff0000x|r:abc", "GUILD", "Anders")
	local list = ns.db.guild.Gilde
	assert(list.Fremd.class == nil and list.Anders.class == nil and list.Anders.version == nil, "No colour codes and made-up classes")

	-- 2.0.3: surnames, whispers, numbers, throttled messages, a new guild
	assert(list["Ich Selbst"] and not list.Ich, "One line for yourself, with the surname")
	before = #sent
	ns.Guild:OnMessage("LegacyPilot", "H:1:5:10", "GUILD", "Ich Selbst")
	assert(#sent == before, "Your own hello is not a stranger")
	ns.Guild:OnMessage("LegacyPilot", "D:1:9999:9999", "WHISPER", "Fremder Fluesterer")
	ns.Guild:OnMessage("LegacyPilot", "D:1:5:1e999", "GUILD", "Riesen Zahl")
	assert(not list["Fremder Fluesterer"] and not list["Riesen Zahl"], "No uninvited whispers and no odd numbers")
	result, earned = 3, 9
	ns.Guild:UpdateSelf(); run(70)
	assert(#sent == before, "Throttled")
	result = 0; run(70)
	assert(sent[#sent]:find("^D:1:9:"), "and sent later")
	inside = true
	ns.Guild:OnMessage("LegacyPilot", "H:1:5:10", "GUILD", "Neuer Spieler"); run(5)
	before, inside = #sent, false
	run(140)
	assert(#sent == before + 1 and sent[#sent]:find("^D:1:9:"), "The answer owed from the dungeon goes out")
	myGuild = "Andere Gilde"
	ns.Guild:UpdateSelf(); run(20)
	assert(sent[#sent]:find("^H:1:9:"), "A new guild gets a hello")
	ns.Guild:OnMessage("LegacyPilot", "D:1:7:65:MAGE:2.0.2:xyz", "WHISPER", "Neue Freundin")
	assert(ns.db.guild["Andere Gilde"]["Neue Freundin"].earned == 7, "Its answers count")
	ns.Data.PlayerName = nil
	ns.UI, ns.Guild, ns.Data.GetAccountPoints = UI, guild, data
	GetTime, time, IsInInstance, C_Timer, C_ChatInfo, IsInGuild, GetGuildInfo, UnitName, Ambiguate, strsplit, UnitClass = (unpack or table.unpack)(saved, 1, 11)
end

-- map data: Forever's own coordinates, checked against flight masters and map points of the game
do
	local client = {}
	assert(loadfile("ExploreData.lua"))("LegacyPilot", client)
	local function near(id, map, x, y)
		local spot = client.ExploreData.overlays[id]
		return spot and spot[1] == map and math.abs(spot[2] - x) < 0.06 and math.abs(spot[3] - y) < 0.06
	end
	assert(near(884, 1423, 0.717, 0.496), "Light's Hope Chapel")
	assert(near(113, 1426, 0.464, 0.52), "Kharanos")
	assert(near(228, 1420, 0.619, 0.66), "Undercity")
	assert(client.ExploreData.overlays[850], "Timbermaw Hold")
	local saved = { IsInInstance, C_Map }
	local inside = true
	IsInInstance = function() return inside end
	C_Map = { GetBestMapForUnit = function() return 1413 end, GetMapInfo = function() return { mapType = 3 } end }
	Enum = { UIMapType = { Zone = 3 } }
	client.L = L
	assert(loadfile("Explore.lua"))("LegacyPilot", client)
	assert(client.Explore:CurrentZone() == nil, "A battleground is not the zone around it")
	inside = false
	assert(client.Explore:CurrentZone() == 1413)
	IsInInstance, C_Map = saved[1], saved[2]
end

-- characters: the surname belongs to the name, entries from before 2.0.3 move along
do
	local saved = { UnitName, GetNormalizedRealmName, C_Traits, C_MajorFactions, GetCategoryNumAchievements, UnitClass, C_ChatInfo, IsInInstance, IsInGuild, GetTime, C_Timer, GetAchievementLink }
	local surname, class, excluded = "Eisenfuss", "MAGE", nil
	UnitName, GetNormalizedRealmName = function() return "Thorin", surname end, function() return "" end
	UnitClass = function() return class, class end
	GetCategoryNumAchievements = function() return 0 end
	C_MajorFactions = { GetCurrentRenownLevel = function() return 4 end }
	C_Traits = { GetConfigIDByTreeID = function() return 1 end, GetMaxAvailableTraitCurrency = function() return 65 end,
		GetTraitCurrencyForAchievement = function() return 2 end,
		GetTreeCurrencyInfo = function(_, _, staged) excluded = staged; return { { spent = 1, quantity = 3, maxQuantity = 4 } } end }
	local client = { L = L, Week = { Snapshot = noop }, db = { chars = { Thorin = { name = "Thorin", class = "MAGE", level = 12 } }, announce = true } }
	assert(loadfile("Data.lua"))("LegacyPilot", client)
	client.Data:Snapshot()
	local chars = client.db.chars
	assert(not chars.Thorin and chars["Thorin Eisenfuss"].name == "Thorin Eisenfuss", "The old entry moves to the full name")
	assert(client.playerKey == "Thorin Eisenfuss" and excluded == true, "Only confirmed points count")
	surname, class = "Steinfaust", "WARRIOR"
	client.Data:Snapshot()
	assert(chars["Thorin Eisenfuss"].class == "MAGE" and chars["Thorin Steinfaust"].class == "WARRIOR", "Same first name, two characters")
	surname = nil
	assert(client.Data:PlayerName() == "Thorin", "Without a surname nothing changes")

	-- the guild message waits two seconds: a dungeon entered meanwhile stops it
	local said, later, inside = 0, nil, false
	GetTime, IsInGuild, IsInInstance = function() return 100 end, function() return true end, function() return inside end
	GetAchievementLink = function() return "[Test]" end
	C_Timer = { After = function(_, fn) later = fn end }
	C_ChatInfo = { SendChatMessage = function() said = said + 1 end }
	assert(loadfile("Announce.lua"))("LegacyPilot", client)
	client:Announce(1)
	inside = true; later()
	assert(said == 0, "Nothing is said in the dungeon")
	inside = false; later()
	assert(said == 1)
	UnitName, GetNormalizedRealmName, C_Traits, C_MajorFactions, GetCategoryNumAchievements, UnitClass, C_ChatInfo, IsInInstance, IsInGuild, GetTime, C_Timer, GetAchievementLink = (unpack or table.unpack)(saved, 1, 12)
end

-- using the game's world map from an addon taints it: no file of ours may touch it
do
	local files = 0
	for entry in io.lines("LegacyPilot.toc") do
		local file = entry:match("^([^#%s].-%.lua)%s*$")
		if file then
			file = "" .. file:gsub("\\", "/")
			files = files + 1
			for line in io.lines(file) do
				local code = line:gsub("%-%-.*", "")
				assert(not (code:find("WorldMapFrame", 1, true) or code:find("ToggleWorldMap", 1, true)
					or code:find("OpenWorldMap", 1, true)), file .. " uses the world map: " .. line)
			end
		end
	end
	assert(files > 5, "files read from the TOC")
end
print("PASS: LegacyPilot window")

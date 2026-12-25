local addonName, ns = ...
local L = ns.L

local events = CreateFrame("Frame")

local function listen(event)
	-- pcall because Forever doesn't ship every retail event and RegisterEvent errors on unknown ones
	pcall(events.RegisterEvent, events, event)
end

function ns.Print(msg)
	print("|cffb8975aLegacyPilot|r " .. msg)
end

local refreshQueued = false

function ns:QueueRefresh()
	if refreshQueued then return end
	refreshQueued = true
	-- CRITERIA_UPDATE likes to fire in bursts, so batch everything into one refresh
	C_Timer.After(0.5, function()
		refreshQueued = false
		ns:Refresh()
	end)
end

function ns:Refresh()
	self.Data:Snapshot()

	-- remind once per login, and again whenever a new point shows up
	local _, free = self.Data:GetCharacterPoints()
	free = free or 0
	if free > 0 and free > (self.lastFree or 0) then
		self.Print(L.FREE_POINTS:format(free))
	end
	self.lastFree = free
	self:UpdateMinimapBadge(free)
	self.Guild:UpdateSelf()

	if self.UI then
		self.UI:Update()
	end
	self.Tracker:Update()
	if self.MapView and self.MapView.Refresh then self.MapView:Refresh() end
end

events:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... ~= addonName then return end
		events:UnregisterEvent("ADDON_LOADED")

		LegacyPilotDB = LegacyPilotDB or {}
		local db = LegacyPilotDB
		db.chars = db.chars or {}
		db.expanded = db.expanded or {}
		db.groupOrder = db.groupOrder or {}
		db.favorites = db.favorites or {}
		db.learnedWeeklies = db.learnedWeeklies or {}
		db.guild = db.guild or {}
		db.places = db.places or {}
		db.tracker = db.tracker or {}
		if db.toast == nil then db.toast = true end
		db.collapsed = nil -- 0.1.3/0.1.4, replaced by db.expanded
		if db.announce == nil then db.announce = true end
		-- 0.1.1 saved characters as "Name-" (empty realm), drop those
		for key in pairs(db.chars) do
			if key:sub(-1) == "-" then db.chars[key] = nil end
		end
		ns.db = db

	elseif event == "PLAYER_LOGIN" then
		listen("ACHIEVEMENT_EARNED")
		listen("CRITERIA_UPDATE")
		listen("TRAIT_CONFIG_UPDATED")
		listen("MAJOR_FACTION_RENOWN_LEVEL_CHANGED")
		listen("PLAYER_LEVEL_UP")
		listen("QUEST_TURNED_IN")
		listen("UPDATE_INSTANCE_INFO")
		listen("UPDATE_FACTION")
		listen("CHAT_MSG_ADDON")
		listen("PLAYER_GUILD_UPDATE")
		listen("PLAYER_REGEN_ENABLED")
		listen("ZONE_CHANGED")
		listen("ZONE_CHANGED_INDOORS")
		listen("ZONE_CHANGED_NEW_AREA")
		ns.Explore:OnZoneChanged()
		C_Timer.After(6, function() ns.Explore:ZoneHint() end)
		ns.Guild:Init()
		RequestRaidInfo()
		ns:SetupMinimapButton()
		-- give the server a moment, trait data is sometimes empty right at login
		C_Timer.After(3, function() ns:Refresh() end)

	elseif event == "QUEST_TURNED_IN" then
		ns.Week:OnQuestTurnedIn(...)
		ns:QueueRefresh()

	elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" or event == "ZONE_CHANGED_NEW_AREA" then
		ns.Explore:OnZoneChanged()
		if event == "ZONE_CHANGED_NEW_AREA" then
			C_Timer.After(2, function() ns.Explore:ZoneHint() end)
			ns:QueueRefresh()
		end

	elseif event == "PLAYER_REGEN_ENABLED" then
		ns:ToastAfterCombat()

	elseif event == "CHAT_MSG_ADDON" then
		ns.Guild:OnMessage(...)

	elseif event == "ACHIEVEMENT_EARNED" then
		local id, alreadyEarned = ...
		ns:Announce(id, alreadyEarned)
		if not alreadyEarned then ns:OnChallengeEarned(id) end
		ns.Explore:Forget()
		ns:QueueRefresh()

	elseif event == "CRITERIA_UPDATE" then
		ns.Explore:Forget()
		ns:QueueRefresh()

	else
		ns:QueueRefresh()
	end
end)

listen("ADDON_LOADED")
listen("PLAYER_LOGIN")

SLASH_LEGACYPILOT1 = "/lp"
SLASH_LEGACYPILOT2 = "/legacypilot"
SlashCmdList.LEGACYPILOT = function(msg)
	msg = strtrim(msg or ""):lower()
	if msg == "" then
		ns.UI:Toggle()
	elseif msg == "hints" then
		ns.db.hints = ns.db.hints == false
		ns.Print(L.HINTS_OPTION .. ": " .. (ns.db.hints and L.ON or L.OFF))
		ns.UI:Update()
	elseif msg == "map" then
		ns.MapView:OpenHere()
	elseif msg == "toast" then
		ns.db.toast = not ns.db.toast
		ns.Print(L.TOAST_OPTION .. ": " .. (ns.db.toast and L.ON or L.OFF))
		ns.UI:Update()
	elseif msg == "test" then
		local saved = ns.db.toast
		ns.db.toast = true
		ns:ShowToast(L.TOAST_SAMPLE, 2)
		ns.db.toast = saved
	elseif msg == "tracker" then
		ns.Tracker:Toggle()
		ns.UI:Update()
	elseif msg == "tracker reset" then
		ns.Tracker:Reset()
	elseif msg == "minimap" then
		ns:ToggleMinimapButton()
		ns.UI:Update()
	elseif ns.UI.Pages[msg] then
		local page = ns.UI.Pages[msg]
		if page == "settings" then
			ns.UI:OpenArea(ns.UI.area or "now")
			ns.UI.settings = true
			ns.UI:Update()
		else
			ns.UI:OpenArea(page[1], page[2])
		end
	elseif msg == "announce" then
		ns.db.announce = not ns.db.announce
		ns.Print(L.ANNOUNCE .. ": " .. (ns.db.announce and L.ON or L.OFF))
		ns.UI:Update()
	else
		ns.Print(L.HELP)
	end
end

function LegacyPilot_OnCompartmentClick()
	ns.UI:Toggle()
end

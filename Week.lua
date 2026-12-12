local _, ns = ...

local Week = {}
ns.Week = Week

local PIX_XIZZIX = 227853       -- Undermine trader in Booty Bay, gives the level 60 weeklies
local SHOW_ME_THE_MONEY = 83934 -- his repeatable Undermine Real turn-in, not a weekly
local PVP_RANK_FACTION = 2800   -- same ID Blizzard's PvP rank pane uses

-- Known weeklies. Names are only a fallback until the client has the real
-- (localized) title cached. Anything else Pix hands out gets learned on turn-in.
local WEEKLIES = {
	{ id = 96076, name = "In Demand - Ancient Elven Curiosities" },
	{ id = 96075, name = "In Demand - Blackrock Legal Records" },
	{ id = 96088, name = "In Demand - Titan Relics" },
}

function Week:GetResetIn()
	return C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset() or 0
end

local function questTitle(id, fallback)
	local title = C_QuestLog.GetTitleForQuestID(id)
	if not title and C_QuestLog.RequestLoadQuestByID then
		C_QuestLog.RequestLoadQuestByID(id)
	end
	return title or fallback
end

function Week:GetWeeklies()
	local list, known = {}, {}
	for _, q in ipairs(WEEKLIES) do
		known[q.id] = true
		list[#list + 1] = { id = q.id, name = questTitle(q.id, q.name) }
	end
	for id in pairs(ns.db.learnedWeeklies) do
		if not known[id] then
			list[#list + 1] = { id = id, name = questTitle(id, "#" .. id) }
		end
	end
	for _, q in ipairs(list) do
		q.done = C_QuestLog.IsQuestFlaggedCompleted(q.id) or false
	end
	return list
end

function Week:GetRaids()
	local list = {}
	for i = 1, GetNumSavedInstances() or 0 do
		local name, _, reset, _, locked, extended, _, isRaid, _, _, total, killed = GetSavedInstanceInfo(i)
		if isRaid and (locked or extended) and reset and reset > 0 then
			list[#list + 1] = { name = name, killed = killed or 0, total = total or 0, reset = reset }
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

-- Rank points are capped per week. Same math as the character pane:
-- cap = total rep needed for this week's max rank, minus what you already have.
function Week:GetPvP()
	if not C_MajorFactions.GetMajorFactionProgressionInfo then return end
	local info = C_MajorFactions.GetMajorFactionProgressionInfo(PVP_RANK_FACTION)
	if not info then return end

	local rank = info.renownLevel or 0
	local mine = C_MajorFactions.GetTotalReputationForRenownLevel(PVP_RANK_FACTION, rank) + (info.renownReputationEarned or 0)
	local cap = 0
	if (info.currentWeekProgressiveMaxLevel or 0) > 0 then
		cap = C_MajorFactions.GetTotalReputationForRenownLevel(PVP_RANK_FACTION, info.currentWeekProgressiveMaxLevel)
	end

	return {
		rank = rank,
		left = cap > 0 and math.max(cap - mine, 0) or nil,
	}
end

-- what the alt list needs, stored with the character
function Week:Snapshot()
	local done, total = 0, 0
	if UnitLevel("player") >= 60 then
		for _, q in ipairs(self:GetWeeklies()) do
			total = total + 1
			if q.done then done = done + 1 end
		end
	end
	local pvp = self:GetPvP()
	return {
		resetAt = time() + self:GetResetIn(),
		done = done,
		total = total,
		raids = #self:GetRaids(),
		pvpLeft = pvp and pvp.left,
	}
end

-- Pix only talks to level 60s and everything he gives out besides the Real
-- turn-in is a weekly, so remember those. Covers quests we don't know the ID of.
function Week:OnQuestTurnedIn(questID)
	if questID == SHOW_ME_THE_MONEY then return end
	local ok, guid = pcall(UnitGUID, "npc")
	if not ok or type(guid) ~= "string" then return end
	-- the game can hand out the GUID as a secret value, which cannot be split
	if issecretvalue and issecretvalue(guid) then return end
	local split, _, _, _, _, _, id = pcall(strsplit, "-", guid)
	local npcID = split and tonumber(id)
	if npcID == PIX_XIZZIX then
		ns.db.learnedWeeklies[questID] = true
	end
end

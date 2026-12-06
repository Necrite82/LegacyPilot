local addonName, ns = ...

-- Guild leaderboard. Every LegacyPilot in the guild tells the others its
-- Legacy points over the hidden addon channel, nothing shows up in chat.
--
-- Messages (version 1), fields separated by ":":
--   H:1:earned:total:class:version   hello on login, others answer with D
--   D:1:earned:total:class:version   data, sent on change or as answer

local Guild = {}
ns.Guild = Guild

local PREFIX = "LegacyPilot"
local PROTOCOL = "1"
local FORGET_AFTER = 30 * 86400

local lastAnswer = {}
local lastBroadcast = 0
local lastEarned

local function version()
	local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
	return getMeta(addonName, "Version") or "?"
end

local function guildKey()
	local name = IsInGuild() and GetGuildInfo("player")
	return name
end

local function store()
	local key = guildKey()
	if not key then return end
	ns.db.guild[key] = ns.db.guild[key] or {}
	return ns.db.guild[key]
end

local function canSend()
	if not IsInGuild() or IsInInstance() then return false end
	if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
	return true
end

local function payload(kind)
	local earned, total = ns.Data:GetAccountPoints()
	local _, classFile = UnitClass("player")
	return table.concat({ kind, PROTOCOL, earned, total, classFile, version() }, ":")
end

local function send(kind, channel, target)
	if not canSend() then return end
	pcall(C_ChatInfo.SendAddonMessage, PREFIX, payload(kind), channel, target)
end

-- our own entry, so you see yourself in the list without any messages
local function remember(name, earned, total, classFile, ver)
	local list = store()
	if not list then return end
	list[name] = { earned = earned, total = total, class = classFile, version = ver, seen = time() }
end

function Guild:Init()
	if C_ChatInfo.RegisterAddonMessagePrefix then
		C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	end

	-- clean out people we haven't heard from in a month
	local now = time()
	for _, list in pairs(ns.db.guild) do
		for name, entry in pairs(list) do
			if now - (entry.seen or 0) > FORGET_AFTER then list[name] = nil end
		end
	end

	-- wait until the guild roster is there, then say hello
	C_Timer.After(12, function()
		self:UpdateSelf()
		send("H", "GUILD")
		lastBroadcast = GetTime()
	end)
end

function Guild:UpdateSelf()
	local earned, total = ns.Data:GetAccountPoints()
	local _, classFile = UnitClass("player")
	remember(UnitName("player"), earned, total, classFile, version())

	-- points went up: let the others know, but not more than once a minute
	if lastEarned and earned ~= lastEarned and GetTime() - lastBroadcast > 60 then
		send("D", "GUILD")
		lastBroadcast = GetTime()
	end
	lastEarned = earned
end

function Guild:OnMessage(prefix, message, _, sender)
	if prefix ~= PREFIX or not message then return end
	local name = Ambiguate(sender or "", "none")
	if name == "" or name == UnitName("player") then return end

	local kind, proto, earned, total, classFile, ver = strsplit(":", message)
	if proto ~= PROTOCOL or (kind ~= "H" and kind ~= "D") then return end
	earned, total = tonumber(earned), tonumber(total)
	if not earned or not total or earned < 0 or earned > 10000 then return end

	remember(name, earned, total, classFile, ver)

	-- answer a hello directly, once per person and minute
	if kind == "H" and GetTime() - (lastAnswer[name] or 0) > 60 then
		lastAnswer[name] = GetTime()
		send("D", "WHISPER", sender)
	end

	if ns.UI then ns.UI:Update() end
end

-- sorted list for the window
function Guild:GetBoard()
	local list = store() or {}
	local board = {}
	for name, entry in pairs(list) do
		board[#board + 1] = {
			name = name, earned = entry.earned or 0, total = entry.total or 0,
			class = entry.class, version = entry.version, seen = entry.seen or 0,
		}
	end
	table.sort(board, function(a, b)
		if a.earned ~= b.earned then return a.earned > b.earned end
		return a.name < b.name
	end)
	return board
end

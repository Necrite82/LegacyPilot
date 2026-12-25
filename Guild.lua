local addonName, ns = ...

-- Guild leaderboard. Every LegacyPilot in the guild tells the others its
-- Legacy points over the hidden addon channel, nothing shows up in chat.
--
-- Messages (version 1), fields separated by ":":
--   H:1:earned:total:class:version:account   hello on login, others answer with D
--   D:1:earned:total:class:version:account   data, sent on change or as answer
--
-- Legacy points belong to the account, so every alt would show up with the
-- same points. "account" is a random tag made once per account (since 1.1.1,
-- older versions leave it out); the board shows one line per account.

local Guild = {}
ns.Guild = Guild

local PREFIX = "LegacyPilot"
local PROTOCOL = "1"
local FORGET_AFTER = 30 * 86400

local lastAnswer = {}
local lastBroadcast = 0
local lastSent -- the points the guild knows about
local ready, retry
local greetedGuild -- the guild that got our hello
local askedAt -- when it went out, answers come as a whisper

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

local function accountTag()
	if not ns.db.account then
		local chars = "abcdefghijkmnpqrstuvwxyz23456789"
		local tag = {}
		for i = 1, 10 do
			local n = math.random(#chars)
			tag[i] = chars:sub(n, n)
		end
		ns.db.account = table.concat(tag)
	end
	return ns.db.account
end

local function payload(kind)
	local earned, total = ns.Data:GetAccountPoints()
	local _, classFile = UnitClass("player")
	return table.concat({ kind, PROTOCOL, earned, total, classFile, version(), accountTag() }, ":")
end

local function send(kind, channel, target)
	if not canSend() then return false end
	local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, payload(kind), channel, target)
	return ok and result == 0
end

-- What others send ends up in our window: only real class names, and no colour codes or pictures in the version.
local CLASSES = {
	WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true,
	SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true,
}
local function clean(classFile, ver)
	ver = type(ver) == "string" and ver:match("^[%w%.%-]+$") and ver:sub(1, 16) or nil
	return CLASSES[classFile or ""] and classFile or nil, ver
end

-- our own entry, so you see yourself in the list without any messages
local function remember(name, earned, total, classFile, ver, account)
	local list = store()
	if not list then return end
	list[name] = { earned = earned, total = total, class = classFile, version = ver, seen = time(), account = account }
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
			entry.class, entry.version = clean(entry.class, entry.version)
		end
	end

	-- up to 2.0.2 the own line was saved without the surname, next to the one with it
	local full, first = ns.Data:PlayerName()
	if full ~= first then
		for _, list in pairs(ns.db.guild) do
			if list[first] and list[first].account == accountTag() then list[first] = nil end
		end
	end

	-- wait until the guild roster is there, then say hello
	C_Timer.After(12, function()
		ready = true
		self:UpdateSelf()
	end)
end

function Guild:UpdateSelf()
	local earned, total = ns.Data:GetAccountPoints()
	local _, classFile = UnitClass("player")
	remember(ns.Data:PlayerName(), earned, total, classFile, version(), accountTag())

	-- points went up: let the others know, but not more than once a minute. In a dungeon nothing can be sent;
	-- whatever did not go out is tried again until it did.
	if not ready or not IsInGuild() then return end
	local guild = guildKey()
	-- a guild that doesn't know us yet gets a hello, only that makes the others answer
	local hello = guild ~= greetedGuild
	if earned == lastSent and not hello then return end
	if guild and (not greetedGuild or GetTime() - lastBroadcast > 60) and send(hello and "H" or "D", "GUILD") then
		lastSent, lastBroadcast, greetedGuild = earned, GetTime(), guild
		if hello then askedAt = GetTime() end
	elseif not retry then
		retry = true
		C_Timer.After(65, function()
			retry = nil
			Guild:UpdateSelf()
		end)
	end
end

-- plain digits only: tonumber also takes things like 1e999
local function points(text)
	return text and #text <= 5 and text:match("^%d+$") and tonumber(text)
end

function Guild:OnMessage(prefix, message, channel, sender)
	if prefix ~= PREFIX or not message then return end
	local name = Ambiguate(sender or "", "none")
	if name == "" or name == ns.Data:PlayerName() then return end

	local kind, proto, earned, total, classFile, ver, account = strsplit(":", message)
	if proto ~= PROTOCOL or (kind ~= "H" and kind ~= "D") then return end
	-- anybody can whisper: that only counts as an answer to our own hello
	if channel ~= "GUILD" then
		if channel ~= "WHISPER" or kind ~= "D" or not askedAt or GetTime() - askedAt > 60 then return end
	end
	earned, total = points(earned), points(total)
	if not earned or not total or earned > 10000 or total > 10000 then return end

	if account and not account:match("^%w+$") then account = nil end
	classFile, ver = clean(classFile, ver)
	remember(name, earned, total, classFile, ver, account)

	-- answer a hello directly, once per person and minute
	if kind == "H" and GetTime() - (lastAnswer[name] or 0) > 60 then
		lastAnswer[name] = GetTime()
		if not send("D", "WHISPER", sender) then
			-- in a dungeon right now: tell the guild afterwards
			lastSent = nil
			self:UpdateSelf()
		end
	end

	if ns.UI then ns.UI:Update() end
end

local function isMine(name)
	for _, char in pairs(ns.db.chars) do
		if char.name == name then return true end
	end
	return false
end

-- sorted list for the window, one line per account: named after the
-- character seen last, the others listed as alts
function Guild:GetBoard()
	local list = store() or {}
	local mine = accountTag()
	local byAccount = {}
	for name, entry in pairs(list) do
		-- your own characters from before 1.1.1 have no tag yet
		local account = entry.account or (isMine(name) and mine) or ("name:" .. name)
		local group = byAccount[account]
		if not group then
			group = { alts = {} }
			byAccount[account] = group
		end
		if not group.name or (entry.seen or 0) > group.seen then
			if group.name then group.alts[#group.alts + 1] = group.name end
			group.name, group.seen = name, entry.seen or 0
			group.earned, group.total = entry.earned or 0, entry.total or 0
			group.class, group.version = entry.class, entry.version
		else
			group.alts[#group.alts + 1] = name
		end
		group.mine = account == mine
	end

	local board = {}
	for _, group in pairs(byAccount) do
		table.sort(group.alts)
		board[#board + 1] = group
	end
	table.sort(board, function(a, b)
		if a.earned ~= b.earned then return a.earned > b.earned end
		return a.name < b.name
	end)
	return board
end

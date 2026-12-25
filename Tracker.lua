local _, ns = ...
local L = ns.L

-- A small list on the screen edge, like the quest tracker: the next step and
-- your starred challenges with their progress. Click a line to open it, drag
-- the header to move it, /lp tracker to switch it off. Hides in combat.

local Tracker = {}
ns.Tracker = Tracker

local BRASS  = { 0.722, 0.592, 0.353 }
local TEXT   = { 0.855, 0.831, 0.792 }
local MUTED  = { 0.525, 0.514, 0.494 }
local PATINA = { 0.435, 0.702, 0.635 }
local FONT = "Fonts\\ARIALN.TTF"
local WIDTH, ROW = 240, 20
local MAX_FAVORITES = 3

local frame
local rows = {}
local fighting = InCombatLockdown and InCombatLockdown() or false -- true after a /reload in a fight

local function text(parent, size, color)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(FONT, size, "")
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 0.9)
	fs:SetTextColor(color[1], color[2], color[3])
	return fs
end

local function save()
	local x, y = frame:GetLeft(), frame:GetTop()
	ns.db.tracker.x, ns.db.tracker.y = math.floor(x + 0.5), math.floor(y + 0.5)
end

local function place()
	frame:ClearAllPoints()
	local pos = ns.db.tracker
	if pos.x then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y)
	else
		-- under the minimap, where the quest tracker usually starts
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -260)
	end
end

local function onClick(row)
	local data = row.data
	if not data then return end
	if data.zone then
		ns.MapView:OpenZone(data.zone.map)
	else
		ns.UI:Open()
	end
end

local function onEnter(row)
	local data = row.data
	if not data then return end
	GameTooltip:SetOwner(row, "ANCHOR_LEFT")
	GameTooltip:AddLine(data.name, TEXT[1], TEXT[2], TEXT[3])
	if data.description and data.description ~= "" then
		GameTooltip:AddLine(data.description, MUTED[1], MUTED[2], MUTED[3], true)
	end
	if data.points and data.points > 0 then
		GameTooltip:AddLine(L.TRACK_POINTS:format(data.points), PATINA[1], PATINA[2], PATINA[3])
	end
	GameTooltip:AddLine(data.zone and L.TRACK_CLICK_MAP or L.TRACK_CLICK, MUTED[1], MUTED[2], MUTED[3])
	GameTooltip:Show()
end

local function row(i)
	if rows[i] then return rows[i] end
	local r = CreateFrame("Button", nil, frame)
	r:SetSize(WIDTH - 12, ROW)
	r:SetPoint("TOPLEFT", 6, -22 - (i - 1) * ROW)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(14, 14)
	r.icon:SetPoint("LEFT")
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.progress = text(r, 12, MUTED)
	r.progress:SetPoint("RIGHT")
	r.name = text(r, 12, TEXT)
	r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
	r.name:SetPoint("RIGHT", r.progress, "LEFT", -6, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)
	r.hover = r:CreateTexture(nil, "BACKGROUND")
	r.hover:SetAllPoints()
	r.hover:SetColorTexture(BRASS[1], BRASS[2], BRASS[3], 0.12)
	r.hover:Hide()
	r:SetScript("OnClick", onClick)
	r:SetScript("OnEnter", function(self) self.hover:Show() onEnter(self) end)
	r:SetScript("OnLeave", function(self) self.hover:Hide() GameTooltip:Hide() end)
	rows[i] = r
	return r
end

local function build()
	frame = CreateFrame("Frame", "LegacyPilotTracker", UIParent)
	frame:SetSize(WIDTH, 40)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:SetFrameStrata("LOW")

	frame.bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.bg:SetAllPoints()
	frame.bg:SetColorTexture(0.06, 0.065, 0.075, 0.55)

	-- header: the drag handle
	local header = CreateFrame("Frame", nil, frame)
	header:SetPoint("TOPLEFT")
	header:SetPoint("TOPRIGHT")
	header:SetHeight(20)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function() frame:StartMoving() end)
	header:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		save()
		place()
	end)
	header:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("LegacyPilot", BRASS[1], BRASS[2], BRASS[3])
		GameTooltip:AddLine(L.TRACK_HEADER_TIP, MUTED[1], MUTED[2], MUTED[3], true)
		GameTooltip:Show()
	end)
	header:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local mark = header:CreateTexture(nil, "ARTWORK")
	mark:SetColorTexture(BRASS[1], BRASS[2], BRASS[3], 1)
	mark:SetSize(6, 6)
	mark:SetRotation(math.rad(45))
	mark:SetPoint("LEFT", 9, -1)

	frame.title = text(header, 12, BRASS)
	frame.title:SetPoint("LEFT", mark, "RIGHT", 7, 0)
	frame.free = text(header, 12, PATINA)
	frame.free:SetPoint("RIGHT", -8, -1)

	local line = header:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(BRASS[1], BRASS[2], BRASS[3], 0.35)
	line:SetHeight(1)
	line:SetPoint("BOTTOMLEFT", 6, 0)
	line:SetPoint("BOTTOMRIGHT", -6, 0)

	place()
end

local function progressOf(c)
	if c.zone then return L.TRACK_AREAS:format(c.zone.open) end
	if c.need and c.need > 0 then return (c.have or 0) .. "/" .. c.need end
	return ""
end

local function entries()
	local list = {}
	local open = ns.Data:GetOpen()
	local next = ns.Data:NextStep(open)
	if next then list[1] = next end
	for _, c in ipairs(open) do
		if #list > MAX_FAVORITES then break end
		if ns.db.favorites[c.id] and not (next and next.id == c.id) then
			list[#list + 1] = c
		end
	end
	return list
end

function Tracker:Update()
	if ns.db.tracker.hide or fighting or not ns.Data:IsUnlocked() then
		if frame then frame:Hide() end
		return
	end
	if not frame then build() end

	local list = entries()
	if #list == 0 then
		frame:Hide()
		return
	end

	frame.title:SetText(L.NEXT_STEP)
	local _, free = ns.Data:GetCharacterPoints()
	frame.free:SetText((free or 0) > 0 and L.FREE:format(free) or "")

	for i, c in ipairs(list) do
		local r = row(i)
		r.data = c
		r.icon:SetTexture(c.icon)
		r.name:SetText(i > 1 and ("|cffb8975a*|r " .. c.name) or c.name)
		r.progress:SetText(progressOf(c))
		r:Show()
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	frame:SetHeight(26 + #list * ROW)
	frame:Show()
end

function Tracker:Toggle()
	ns.db.tracker.hide = not ns.db.tracker.hide
	ns.Print(L.TRACKER .. ": " .. (ns.db.tracker.hide and L.OFF or L.ON))
	self:Update()
end

function Tracker:Reset()
	ns.db.tracker.x, ns.db.tracker.y = nil, nil
	if frame then place() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
	fighting = event == "PLAYER_REGEN_DISABLED"
	if ns.db then Tracker:Update() end
end)

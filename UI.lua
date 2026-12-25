local addonName, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

-- Look: dark ink page, one brass hairline, verdigris for anything still to do.
-- Morpheus for the title and the big number, Arial Narrow for the rest.
local INK    = { 0.059, 0.067, 0.075, 0.95 }
local BRASS  = { 0.722, 0.592, 0.353 }
local TEXT   = { 0.855, 0.831, 0.792 }
local MUTED  = { 0.525, 0.514, 0.494 }
local PATINA = { 0.435, 0.702, 0.635 }

local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
local BODY_FONT  = "Fonts\\ARIALN.TTF"

local WIDTH, HEIGHT = 420, 620
local MIN_W, MIN_H, MAX_W, MAX_H = 400, 480, 760, 1200
local ROW_HEIGHT = 40
local HEADER_HEIGHT = 28
local FAVORITES = "__favorites"

local frame
local currentTab = "open"
local wowLayout -- defined further down
local searching = false

local function text(parent, size, color, font)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(font or BODY_FONT, size, "")
	fs:SetTextColor(color[1], color[2], color[3])
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	return fs
end

local function line(parent, alpha, height)
	local tex = parent:CreateTexture(nil, "ARTWORK")
	tex:SetColorTexture(BRASS[1], BRASS[2], BRASS[3], alpha or 0.5)
	tex:SetHeight(height or 1)
	return tex
end

-- the little rotated square is the addon's mark: title, list rows, everywhere
local function diamond(parent, size, layer)
	local tex = parent:CreateTexture(nil, layer or "OVERLAY")
	tex:SetColorTexture(1, 1, 1, 1)
	tex:SetSize(size, size)
	tex:SetRotation(math.rad(45))
	return tex
end

local function paint(tex, color, alpha)
	tex:SetVertexColor(color[1], color[2], color[3], alpha or 1)
end

local function classColor(classFile)
	if not classFile then return TEXT end
	local c = C_ClassColor and C_ClassColor.GetClassColor(classFile)
	if c then return { c.r, c.g, c.b } end
	c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
	return c and { c.r, c.g, c.b } or TEXT
end

local function savePosition()
	local point, _, relPoint, x, y = frame:GetPoint()
	ns.db.window = { point, relPoint, x, y, w = frame:GetWidth(), h = frame:GetHeight() }
end

local function restorePosition()
	frame:ClearAllPoints()
	local pos = ns.db.window
	if pos and pos.w then
		frame:SetSize(math.max(MIN_W, math.min(pos.w, MAX_W)), math.max(MIN_H, math.min(pos.h, MAX_H)))
	end
	if pos then
		frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 260, 40)
	end
end

-- groups start folded, favorites start open
local function isOpen(key)
	if searching then return true end
	local value = ns.db.expanded[key]
	if value == nil then
		return key == FAVORITES or key:sub(1, 5) == "week:" or key:sub(1, 7) == "people:" or key:sub(1, 4) == "now:"
	end
	return value
end

local function moveGroup(name, step)
	local order = UI.visibleOrder or {}
	for i, value in ipairs(order) do
		if value == name then
			local j = i + step
			if order[j] then
				order[i], order[j] = order[j], order[i]
			end
			break
		end
	end

	-- keep groups that aren't on screen right now (other tab, search) where they were
	local seen = {}
	for _, value in ipairs(order) do seen[value] = true end
	local merged, n = {}, 0
	for _, value in ipairs(ns.db.groupOrder) do
		if seen[value] then
			n = n + 1
			value = order[n]
		end
		merged[#merged + 1] = value
	end
	for i = n + 1, #order do merged[#merged + 1] = order[i] end
	ns.db.groupOrder = merged
	UI:Update()
end

----------------------------------------------------------------------
-- header: big point count, character points, reward track
----------------------------------------------------------------------

local function rewardTooltip(button)
	local r = button.reward
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")

	local shown = false
	if r.itemID then
		GameTooltip:SetItemByID(r.itemID)
		shown = true
	elseif r.mountID and C_MountJournal then
		local _, spellID = C_MountJournal.GetMountInfoByID(r.mountID)
		if spellID then
			GameTooltip:SetMountBySpellID(spellID)
			shown = true
		end
	elseif r.spellID then
		GameTooltip:SetSpellByID(r.spellID)
		shown = true
	end
	if not shown then
		GameTooltip:AddLine(r.name, TEXT[1], TEXT[2], TEXT[3])
		if r.description and r.description ~= "" then
			GameTooltip:AddLine(r.description, MUTED[1], MUTED[2], MUTED[3], true)
		end
	end

	GameTooltip:AddLine(" ")
	if r.reached then
		GameTooltip:AddLine(L.REWARD_DONE, BRASS[1], BRASS[2], BRASS[3])
	else
		GameTooltip:AddLine(L.AT_POINTS:format(r.level), PATINA[1], PATINA[2], PATINA[3])
	end
	if r.itemID or r.mountID then
		GameTooltip:AddLine(L.PREVIEW_HINT, MUTED[1], MUTED[2], MUTED[3])
	end
	GameTooltip:Show()
end

local function previewReward(button)
	local r = button.reward
	if not IsModifiedClick("DRESSUP") or ns.Blocked() then return end
	if r.itemID and DressUpItemLink then
		DressUpItemLink("item:" .. r.itemID)
	elseif r.mountID and DressUpMount then
		DressUpMount(r.mountID)
	end
end

local function milestone(i)
	frame.milestones = frame.milestones or {}
	local m = frame.milestones[i]
	if m then return m end

	m = CreateFrame("Button", nil, frame.track)
	m:SetSize(24, 24)

	m.frameTex = m:CreateTexture(nil, "BACKGROUND")
	m.frameTex:SetAllPoints()
	m.frameTex:SetColorTexture(1, 1, 1, 1)

	m.icon = m:CreateTexture(nil, "ARTWORK")
	m.icon:SetPoint("TOPLEFT", 1, -1)
	m.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	m.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	m.tick = diamond(frame.track, 7)

	m:SetScript("OnEnter", rewardTooltip)
	m:SetScript("OnLeave", function() GameTooltip:Hide() end)
	m:SetScript("OnClick", previewReward)

	frame.milestones[i] = m
	return m
end

local function updateTrack()
	local rewards, current = ns.Data:GetRewards()
	local _, total = ns.Data:GetAccountPoints()

	local scale = total
	for _, r in ipairs(rewards) do scale = math.max(scale, r.level) end
	if scale <= 0 then scale = 1 end

	-- the track stretches with the window, so measure it every time
	local width = frame:GetWidth() - 52
	local fill = math.min(current / scale, 1) * width
	frame.fill:SetWidth(math.max(fill, 0.01))
	frame.head:ClearAllPoints()
	frame.head:SetPoint("CENTER", frame.track, "BOTTOMLEFT", fill, 7)

	local nextReward
	for i, r in ipairs(rewards) do
		local m = milestone(i)
		local x = r.level / scale * width
		m.reward = r
		m:ClearAllPoints()
		m:SetPoint("BOTTOM", frame.track, "BOTTOMLEFT", x, 16)
		m.icon:SetTexture(r.icon or 134400)
		m.icon:SetDesaturated(not r.reached)
		m.icon:SetAlpha(r.reached and 1 or 0.6)
		paint(m.frameTex, r.reached and BRASS or MUTED, r.reached and 1 or 0.5)
		m.tick:ClearAllPoints()
		m.tick:SetPoint("CENTER", frame.track, "BOTTOMLEFT", x, 7)
		paint(m.tick, r.reached and BRASS or MUTED)
		m:Show()
		m.tick:Show()
		if not r.reached and not nextReward then nextReward = r end
	end
	for i = #rewards + 1, #(frame.milestones or {}) do
		frame.milestones[i]:Hide()
		frame.milestones[i].tick:Hide()
	end

	if nextReward then
		frame.nextReward:SetText(L.NEXT_LINE:format(nextReward.name, nextReward.level - current))
	elseif #rewards > 0 then
		frame.nextReward:SetText(L.ALL_REWARDS)
	else
		frame.nextReward:SetText("")
	end
end

local MAX_PIPS = 18

local function pip(i)
	local p = frame.pips[i]
	if not p then
		p = diamond(frame.char, 6)
		p:SetPoint("CENTER", frame.charName, "BOTTOMLEFT", 4 + (i - 1) * 8, -9)
		frame.pips[i] = p
	end
	return p
end

local function updateSummary()
	local earned, total = ns.Data:GetAccountPoints()
	frame.points:SetText(earned)
	frame.pointsOf:SetText(L.OF:format(total))

	SetPortraitTexture(frame.portrait, "player")
	local color = classColor(select(2, UnitClass("player")))
	frame.charName:SetText(UnitName("player"))
	frame.charName:SetTextColor(color[1], color[2], color[3])

	-- brass = spent, green = waiting to be spent
	local spent, free, max = ns.Data:GetCharacterPoints()
	spent, free, max = spent or 0, free or 0, max or 0
	local count = math.min(max, MAX_PIPS)
	for i = 1, count do
		local p = pip(i)
		paint(p, i <= spent and BRASS or PATINA)
		p:Show()
	end
	for i = count + 1, #frame.pips do frame.pips[i]:Hide() end

	if free > 0 then
		frame.charSub:SetText(L.FREE_SPEND:format(free))
		frame.charSub:SetTextColor(PATINA[1], PATINA[2], PATINA[3])
	elseif max == 0 then
		frame.charSub:SetText(L.NO_POINTS)
		frame.charSub:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	else
		frame.charSub:SetText(L.ALL_SPENT:format(spent))
		frame.charSub:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	end

	updateTrack()
end

----------------------------------------------------------------------
-- list rows
----------------------------------------------------------------------

local function stepTooltip(row)
	local data = row.data
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(data.name, TEXT[1], TEXT[2], TEXT[3])
	if data.done then
		GameTooltip:AddLine(L.STEP_DONE, MUTED[1], MUTED[2], MUTED[3])
	elseif data.map then
		GameTooltip:AddLine(L.STEP_WAYPOINT, PATINA[1], PATINA[2], PATINA[3])
	else
		GameTooltip:AddLine(L.STEP_UNKNOWN, MUTED[1], MUTED[2], MUTED[3], true)
	end
	GameTooltip:Show()
end

local function showTooltip(row)
	local data = row.data
	if data and data.kind == "step" then return stepTooltip(row) end
	if not data or (data.kind ~= "challenge" and data.kind ~= "next") then return end

	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(data.name, TEXT[1], TEXT[2], TEXT[3])
	if data.description and data.description ~= "" then
		GameTooltip:AddLine(data.description, MUTED[1], MUTED[2], MUTED[3], true)
	end
	if data.elsewhere then
		GameTooltip:AddLine(L.ELSEWHERE, BRASS[1], BRASS[2], BRASS[3])
	end

	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.CLICK_HINT, MUTED[1], MUTED[2], MUTED[3])
	GameTooltip:Show()
end

local function onRowClick(row)
	local data = row.data
	if not data then return end
	if data.onClick then
		data.onClick()
		return
	end

	if data.kind == "header" then
		if not searching and not data.fixed then
			ns.db.expanded[data.key] = not isOpen(data.key)
			UI:Update()
		end
		return
	end
	if data.kind == "step" then
		if data.map and not data.done then ns.MapView:Open(data.map, data.steps, data, data.title) end
		return
	end
	if data.kind ~= "challenge" and data.kind ~= "next" then return end

	if IsModifiedClick("CHATLINK") then
		local insertLink = ChatEdit_InsertLink or (ChatFrameUtil and ChatFrameUtil.InsertLink)
		local link = GetAchievementLink(data.id)
		if insertLink and link then insertLink(link) end
	else
		UI.openChallenge = UI.openChallenge ~= data.id and data.id or nil
		UI:Update()
	end
end

local function smallButton(row, atlas, onClick)
	local b = CreateFrame("Button", nil, row)
	b:SetSize(14, 14)
	b.tex = b:CreateTexture(nil, "ARTWORK")
	b.tex:SetAllPoints()
	b.tex:SetAtlas(atlas)
	b:SetScript("OnClick", onClick)
	b:SetScript("OnEnter", function(self) self:SetAlpha(1) end)
	b:SetScript("OnLeave", function(self) self:SetAlpha(self.restAlpha or 0.35) end)
	return b
end

local function createRow(row)
	row.hl = row:CreateTexture(nil, "BACKGROUND")
	row.hl:SetAllPoints()
	row.hl:SetColorTexture(1, 1, 1, 0.04)
	row.hl:Hide()

	row.mark = diamond(row, 6)
	row.mark:SetPoint("LEFT", 6, 0)

	row.title = text(row, 13, TEXT)
	row.sub = text(row, 10.5, MUTED)

	row.right = text(row, 14, PATINA)
	row.right:SetPoint("RIGHT", -10, 0)
	row.right:SetJustifyH("RIGHT")

	-- only used by the "next step" card
	row.accent = row:CreateTexture(nil, "ARTWORK")
	row.accent:SetColorTexture(PATINA[1], PATINA[2], PATINA[3], 1)
	row.accent:SetWidth(2)
	row.accent:SetPoint("TOPLEFT", 0, -4)
	row.accent:SetPoint("BOTTOMLEFT", 0, 4)
	row.tag = text(row, 9.5, PATINA)
	row.tag:SetPoint("TOPLEFT", 22, -7)
	row.tag:SetText(ns.Upper(L.NEXT_STEP))
	row.cardMap = ns.CreateButton(row, L.OPEN_MAP, function(self)
		local zone = self:GetParent().data.zone
		if zone then ns.MapView:OpenZone(zone.map) end
	end, { small = true, primary = true })
	row.cardMap:SetPoint("RIGHT", -12, 0)

	-- step rows: green tick / red cross and a waypoint pin
	row.check = row:CreateTexture(nil, "OVERLAY")
	row.check:SetSize(14, 14)
	row.check:SetPoint("LEFT", 24, 0)
	row.pin = row:CreateTexture(nil, "OVERLAY")
	row.pin:SetSize(14, 16)
	row.pin:SetPoint("RIGHT", -12, 0)
	row.pin:SetAtlas("Waypoint-MapPin-Untracked")

	-- action row under an open challenge
	row.mapLink = ns.CreateButton(row, L.OPEN_MAP, function(self)
		local d = self:GetParent().data
		ns.MapView:Open(d.map, d.steps, nil, d.title)
	end, { small = true, primary = true })
	row.mapLink:SetPoint("LEFT", 42, 0)
	row.legacyLink = ns.CreateButton(row, L.OPEN_LEGACY, function(self)
		if ShowLegacyChallenge and not ns.Blocked() then ShowLegacyChallenge(self:GetParent().data.id) end
	end, { small = true })

	row.sep = line(row, 0.12)
	row.sep:SetPoint("BOTTOMLEFT", 4, 0)
	row.sep:SetPoint("BOTTOMRIGHT", -4, 0)

	row.star = smallButton(row, "auctionhouse-icon-favorite-off", function(self)
		local id = self:GetParent().data.id
		ns.db.favorites[id] = not ns.db.favorites[id] or nil
		UI:Update()
		ns.Tracker:Update()
	end)
	row.star:SetPoint("RIGHT", -40, 0)

	row.up = smallButton(row, "minimal-scrollbar-arrow-top", function(self)
		moveGroup(self:GetParent().data.key, -1)
	end)
	row.down = smallButton(row, "minimal-scrollbar-arrow-bottom", function(self)
		moveGroup(self:GetParent().data.key, 1)
	end)
	row.down:SetPoint("RIGHT", -42, 0)
	row.up:SetPoint("RIGHT", row.down, "LEFT", -4, 0)

	row:SetScript("OnEnter", function(self)
		self.hl:Show()
		showTooltip(self)
	end)
	row:SetScript("OnLeave", function(self)
		self.hl:Hide()
		GameTooltip:Hide()
	end)
	row:SetScript("OnClick", onRowClick)
end

local function initHeader(row, data)
	-- fixed headers (settings) cannot fold, so they show no +/-
	local open = data.fixed or isOpen(data.key)

	row.title:SetFont(BODY_FONT, 11, "")
	row.title:ClearAllPoints()
	row.title:SetPoint("LEFT", 22, -2)
	row.title:SetPoint("RIGHT", -80, 0)
	local count = data.count and ("   |cff86837e" .. data.count .. "|r") or ""
	local sign = data.fixed and "" or (open and "-  " or "+  ")
	row.title:SetText(sign .. ns.Upper(data.name) .. count)
	local c = data.key == FAVORITES and PATINA or BRASS
	row.title:SetTextColor(c[1], c[2], c[3])

	row.right:SetFont(BODY_FONT, 11, "")
	row.right:SetText(data.rightText or ((data.points or 0) > 0 and ("+" .. data.points) or ""))
	row.right:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	paint(row.mark, c, open and 1 or 0.4)

	row.up:SetShown(data.movable and not data.first)
	row.down:SetShown(data.movable and not data.last)
end

local function initChallenge(row, data)
	local parts = {}
	if data.category then parts[#parts + 1] = data.category end
	if not data.done and data.need then
		local progress = data.have .. "/" .. data.need
		if data.have / data.need >= 0.75 then
			progress = "|cff6fb3a2" .. progress .. "  " .. L.ALMOST .. "|r"
		end
		parts[#parts + 1] = progress
	end
	if data.elsewhere then parts[#parts + 1] = L.ELSEWHERE end

	row.title:SetText(data.name)
	row.sub:SetText(table.concat(parts, "  ·  "))
	row.right:SetText("+" .. data.points)

	if data.done then
		row.title:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
		row.right:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
		paint(row.mark, BRASS)
	else
		row.title:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
		row.right:SetTextColor(PATINA[1], PATINA[2], PATINA[3])
		paint(row.mark, PATINA, data.elsewhere and 0.45 or 1)
	end

	local fav = ns.db.favorites[data.id]
	row.star.tex:SetAtlas(fav and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off")
	row.star.restAlpha = fav and 1 or 0.25
	row.star:SetAlpha(row.star.restAlpha)
	row.star:Show()
end

local function initTask(row, data)
	row.title:SetText(data.name)
	local c = data.color or (data.done and MUTED or TEXT)
	row.title:SetTextColor(c[1], c[2], c[3])
	row.sub:SetText(data.sub or "")
	row.right:SetText(data.right or "")
	local r = data.done and MUTED or PATINA
	row.right:SetTextColor(r[1], r[2], r[3])
	paint(row.mark, data.markColor or (data.done and BRASS or PATINA), data.dim and 0.4 or 1)
end

local function initChar(row, data)
	local c = data.char
	local color = classColor(c.class)

	local name = c.name
	if data.key == ns.playerKey then name = name .. "  |cff86837e" .. L.YOU .. "|r" end
	if data.best then name = name .. "  |cff6fb3a2" .. L.BEST_ALT .. "|r" end
	row.title:SetText(name)
	row.title:SetTextColor(color[1], color[2], color[3])
	row.sub:SetText(L.CHAR_LINE:format(c.level or 0, c.classDone or 0, c.classTotal or 0, date(L.DATE, c.seen or 0)))
	row.right:SetText((c.spent or 0) .. "/" .. (c.max or 0))
	row.right:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
	paint(row.mark, color)
end

local function initRow(row, data)
	if not row.title then createRow(row) end
	row.data = data

	local header = data.kind == "header"
	row.sub:SetShown(not header)
	row.sep:SetAlpha(header and 0.45 or 0.12)
	row.star:Hide()
	row.up:Hide()
	row.down:Hide()
	row.accent:Hide()
	row.tag:Hide()
	row.cardMap:Hide()
	row.check:Hide()
	row.pin:Hide()
	row.mapLink:Hide()
	row.legacyLink:Hide()
	row.mark:Show()
	row.right:Show()
	row.hl:SetColorTexture(1, 1, 1, 0.04)

	if data.kind == "step" then
		row.mark:Hide()
		row.sub:Hide()
		row.sep:SetAlpha(0)
		row.check:Show()
		row.check:SetTexture(data.done and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady")
		row.title:SetFont(BODY_FONT, 12, "")
		row.title:ClearAllPoints()
		row.title:SetPoint("LEFT", 44, 0)
		row.title:SetPoint("RIGHT", -34, 0)
		local label = data.name
		if data.need and data.need > 1 then label = label .. "  " .. (data.have or 0) .. "/" .. data.need end
		row.title:SetText(label)
		local c = data.done and MUTED or TEXT
		row.title:SetTextColor(c[1], c[2], c[3])
		row.right:Hide()
		row.pin:SetShown(not data.done and data.map ~= nil)
		return
	end

	if data.kind == "actions" then
		row.mark:Hide()
		row.sub:Hide()
		row.right:Hide()
		row.title:SetText("")
		row.sep:SetAlpha(0.12)
		row.mapLink:SetShown(data.map ~= nil)
		row.legacyLink:ClearAllPoints()
		if data.map then
			row.legacyLink:SetPoint("LEFT", row.mapLink, "RIGHT", 8, 0)
		else
			row.legacyLink:SetPoint("LEFT", 42, 0)
		end
		row.legacyLink:Show()
		return
	end

	if header then
		initHeader(row, data)
		return
	end

	row.title:SetFont(BODY_FONT, 13, "")
	row.title:ClearAllPoints()
	row.title:SetPoint("TOPLEFT", 22, -6)
	row.title:SetPoint("RIGHT", -60, 0)
	row.sub:ClearAllPoints()
	row.sub:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
	row.sub:SetPoint("RIGHT", -60, 0)
	row.right:SetFont(BODY_FONT, 14, "")

	if data.kind == "next" then
		initChallenge(row, data)
		row.star:Hide()
		row.accent:Show()
		row.tag:Show()
		row.title:ClearAllPoints()
		row.title:SetPoint("TOPLEFT", 22, -19)
		row.title:SetPoint("RIGHT", -110, 0)
		row.title:SetFont(BODY_FONT, 13, "")
		row.right:SetFont(BODY_FONT, 13, "")
		paint(row.mark, PATINA)
		if data.zone then
			row.tag:SetText(ns.Upper(L.HERE_TAG:format(data.zone.name)))
			row.sub:SetText(L.HERE_SUB:format(data.zone.open))
			row.cardMap:Show()
			row.right:Hide()
		else
			row.tag:SetText(ns.Upper(L.NEXT_STEP))
			row.sub:SetText(data.need and L.NEXT_SUB:format(data.need - data.have) or (data.category or data.group or ""))
		end
	elseif data.kind == "challenge" then
		initChallenge(row, data)
	elseif data.kind == "task" then
		initTask(row, data)
	else
		initChar(row, data)
	end
end

----------------------------------------------------------------------
-- window
----------------------------------------------------------------------

local function buildTabs()
	frame.tabs = {}
	local prev
	for _, key in ipairs({ "open", "done", "week", "chars" }) do
		local tab = CreateFrame("Button", nil, frame)
		tab:SetHeight(20)
		tab.label = text(tab, 13, MUTED)
		tab.label:SetPoint("LEFT")
		tab.underline = line(tab, 1, 2)
		tab.underline:SetPoint("BOTTOMLEFT", 0, -4)
		tab.underline:SetPoint("BOTTOMRIGHT", 0, -4)
		paint(tab.underline, PATINA)
		tab:SetScript("OnClick", function()
			currentTab = key
			UI.settings = nil
			UI:Update()
		end)

		if prev then
			tab:SetPoint("LEFT", prev, "RIGHT", 16, 0)
		else
			tab:SetPoint("TOPLEFT", 22, -196)
		end
		prev = tab
		frame.tabs[key] = tab
	end
end

local function buildSearch()
	local search = CreateFrame("EditBox", nil, frame)
	search:SetHeight(20)
	search:SetPoint("TOPLEFT", 22, -226)
	search:SetPoint("TOPRIGHT", -22, -226)
	search:SetAutoFocus(false)
	search:SetFont(BODY_FONT, 12, "")
	search:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
	search:SetMaxLetters(40)
	local underline = line(search, 0.35)
	underline:SetPoint("BOTTOMLEFT", 0, -2)
	underline:SetPoint("BOTTOMRIGHT", 0, -2)
	search.placeholder = text(search, 12, MUTED)
	search.placeholder:SetPoint("LEFT")
	search.placeholder:SetText(L.SEARCH)
	search:SetScript("OnTextChanged", function(self)
		self.placeholder:SetShown(self:GetText() == "" and not self:HasFocus())
		UI:Update()
	end)
	search:SetScript("OnEditFocusGained", function(self) self.placeholder:Hide() end)
	search:SetScript("OnEditFocusLost", function(self) self.placeholder:SetShown(self:GetText() == "") end)
	search:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	search:SetScript("OnEnterPressed", search.ClearFocus)
	frame.search = search
end

local function accountTooltip(self)
	local earned, total = ns.Data:GetAccountPoints()
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
	GameTooltip:AddLine(L.POINTS_LABEL, BRASS[1], BRASS[2], BRASS[3])
	GameTooltip:AddLine(L.TIP_ACCOUNT, TEXT[1], TEXT[2], TEXT[3], true)
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine(L.TIP_EARNED, earned, MUTED[1], MUTED[2], MUTED[3], TEXT[1], TEXT[2], TEXT[3])
	GameTooltip:AddDoubleLine(L.TIP_AVAILABLE, total, MUTED[1], MUTED[2], MUTED[3], TEXT[1], TEXT[2], TEXT[3])
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.TIP_TRACK, MUTED[1], MUTED[2], MUTED[3], true)
	GameTooltip:Show()
end

local function characterTooltip(self)
	local _, free = ns.Data:GetCharacterPoints()
	local c = classColor(select(2, UnitClass("player")))
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
	GameTooltip:AddLine(UnitName("player"), c[1], c[2], c[3])
	GameTooltip:AddLine(L.TIP_CHAR, TEXT[1], TEXT[2], TEXT[3], true)
	GameTooltip:AddLine(" ")
	for _, tree in ipairs(ns.Data:GetTreeSpending()) do
		GameTooltip:AddDoubleLine(tree.name, tree.spent, MUTED[1], MUTED[2], MUTED[3], BRASS[1], BRASS[2], BRASS[3])
	end
	local f = (free or 0) > 0 and PATINA or MUTED
	GameTooltip:AddDoubleLine(L.TIP_FREE, free or 0, MUTED[1], MUTED[2], MUTED[3], f[1], f[2], f[3])
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.TIP_OPEN_TREE, MUTED[1], MUTED[2], MUTED[3])
	GameTooltip:Show()
end

local function roundMask(parent, target)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(target)
	target:AddMaskTexture(mask)
end

local function buildHeader()
	-- account: one big number, and in plain words what it is
	local account = CreateFrame("Frame", nil, frame)
	frame.account = account
	account:SetSize(170, 54)
	account:SetPoint("TOPLEFT", 22, -56)
	account:EnableMouse(true)
	account:SetScript("OnEnter", accountTooltip)
	account:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local label = text(account, 10, MUTED)
	label:SetPoint("TOPLEFT")
	label:SetText(ns.Upper(L.POINTS_LABEL))

	frame.points = text(account, 36, BRASS, TITLE_FONT)
	frame.points:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -1, -2)
	frame.pointsOf = text(account, 13, TEXT)
	frame.pointsOf:SetPoint("TOPLEFT", frame.points, "TOPRIGHT", 8, -7)
	frame.pointsHint = text(account, 10, MUTED)
	frame.pointsHint:SetPoint("TOPLEFT", frame.pointsOf, "BOTTOMLEFT", 0, -3)
	frame.pointsHint:SetText(L.POINTS_HINT)

	-- character: portrait in a brass ring, one diamond per usable point
	local char = CreateFrame("Button", nil, frame)
	char:SetSize(176, 54)
	char:SetPoint("TOPRIGHT", -22, -56)
	char:SetScript("OnEnter", characterTooltip)
	char:SetScript("OnLeave", function() GameTooltip:Hide() end)
	char:SetScript("OnClick", function()
		if ToggleLegacySystemUI and not ns.Blocked() then ToggleLegacySystemUI() end
	end)
	frame.char = char

	local ring = char:CreateTexture(nil, "BACKGROUND")
	ring:SetColorTexture(BRASS[1], BRASS[2], BRASS[3], 1)
	ring:SetSize(44, 44)
	ring:SetPoint("LEFT", 0, 0)
	roundMask(char, ring)

	frame.portrait = char:CreateTexture(nil, "ARTWORK")
	frame.portrait:SetSize(40, 40)
	frame.portrait:SetPoint("CENTER", ring)
	roundMask(char, frame.portrait)

	frame.charName = text(char, 13, TEXT)
	frame.charName:SetPoint("TOPLEFT", ring, "TOPRIGHT", 10, -1)
	frame.charName:SetPoint("RIGHT", 0, 0)

	frame.pips = {}
	frame.charSub = text(char, 10, MUTED)
	frame.charSub:SetPoint("TOPLEFT", frame.charName, "BOTTOMLEFT", 0, -19)
	frame.charSub:SetPoint("RIGHT", 0, 0)

	-- the reward track: a line with the rewards hanging above it like charms
	frame.track = CreateFrame("Frame", nil, frame)
	frame.track:SetHeight(44)
	frame.track:SetPoint("TOPLEFT", 26, -112)
	frame.track:SetPoint("TOPRIGHT", -26, -112)

	local base = frame.track:CreateTexture(nil, "ARTWORK")
	base:SetColorTexture(MUTED[1], MUTED[2], MUTED[3], 0.3)
	base:SetHeight(2)
	base:SetPoint("BOTTOMLEFT", 0, 6)
	base:SetPoint("BOTTOMRIGHT", 0, 6)

	frame.fill = frame.track:CreateTexture(nil, "ARTWORK", nil, 1)
	frame.fill:SetColorTexture(PATINA[1], PATINA[2], PATINA[3], 1)
	frame.fill:SetHeight(2)
	frame.fill:SetPoint("BOTTOMLEFT", 0, 6)

	frame.head = diamond(frame.track, 10, "OVERLAY")
	paint(frame.head, PATINA)

	frame.nextReward = text(frame, 11, MUTED)
	frame.nextReward:SetPoint("TOPLEFT", 22, -162)
	frame.nextReward:SetPoint("RIGHT", -22, 0)

	local rule = line(frame, 0.35)
	rule:SetPoint("TOPLEFT", 22, -182)
	rule:SetPoint("TOPRIGHT", -18, -182)
	frame.rule = rule
end

local function build()
	frame = CreateFrame("Frame", "LegacyPilotFrame", UIParent)
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		savePosition()
	end)
	frame:SetScript("OnShow", function() UI:Update() end)
	frame:SetResizable(true)
	frame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
	frame:SetScript("OnSizeChanged", function(self)
		if self:IsShown() and self.track then updateTrack() end
	end)
	frame:Hide()
	tinsert(UISpecialFrames, "LegacyPilotFrame")

	local bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.classic = { bg }
	bg:SetAllPoints()
	bg:SetColorTexture(INK[1], INK[2], INK[3], INK[4])

	-- hairline border
	local top, bottom = line(frame, 0.55), line(frame, 0.55)
	top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
	bottom:SetPoint("BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT")
	local left, right = line(frame, 0.55), line(frame, 0.55)
	left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT"); left:SetWidth(1)
	right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT"); right:SetWidth(1)
	for _, t in ipairs({ top, bottom, left, right }) do table.insert(frame.classic, t) end

	-- the spine: thick brass edge on the left, like the back of a book
	local spine = line(frame, 0.9)
	spine:SetPoint("TOPLEFT")
	spine:SetPoint("BOTTOMLEFT")
	spine:SetWidth(4)
	table.insert(frame.classic, spine)

	local mark = diamond(frame, 9)
	mark:SetPoint("TOPLEFT", 22, -24)
	paint(mark, BRASS)

	frame.title = text(frame, 22, BRASS, TITLE_FONT)
	frame.title:SetPoint("LEFT", mark, "RIGHT", 10, -1)
	frame.title:SetText("LegacyPilot")
	table.insert(frame.classic, mark)
	table.insert(frame.classic, frame.title)

	local close = CreateFrame("Button", nil, frame)
	close:SetSize(24, 24)
	close:SetPoint("TOPRIGHT", -10, -12)
	close.label = text(close, 18, MUTED)
	close.label:SetPoint("CENTER")
	close.label:SetText("×")
	close:SetScript("OnEnter", function(self) self.label:SetTextColor(TEXT[1], TEXT[2], TEXT[3]) end)
	close:SetScript("OnLeave", function(self) self.label:SetTextColor(MUTED[1], MUTED[2], MUTED[3]) end)
	close:SetScript("OnClick", function() frame:Hide() end)
	table.insert(frame.classic, close)

	buildHeader()
	buildTabs()
	buildSearch()

	frame.scrollBox = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
	frame.scrollBox:SetPoint("TOPLEFT", 16, -256)
	frame.scrollBox:SetPoint("BOTTOMRIGHT", -26, 44)

	frame.scrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
	frame.scrollBar:SetPoint("TOPLEFT", frame.scrollBox, "TOPRIGHT", 6, 0)
	frame.scrollBar:SetPoint("BOTTOMLEFT", frame.scrollBox, "BOTTOMRIGHT", 6, 0)

	local view = CreateScrollBoxListLinearView()
	view:SetElementExtentCalculator(function(_, data)
		if data.kind == "header" then return HEADER_HEIGHT end
		if data.kind == "next" then return 54 end
		if data.kind == "step" then return 22 end
		if data.kind == "actions" then return 34 end
		return ROW_HEIGHT
	end)
	view:SetElementInitializer("Button", initRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(frame.scrollBox, frame.scrollBar, view)

	frame.empty = text(frame, 13, MUTED)
	frame.empty:SetPoint("TOP", frame.scrollBox, "TOP", 0, -40)
	frame.empty:SetJustifyH("CENTER")

	frame.announce = CreateFrame("Button", nil, frame)
	frame.announce:SetSize(160, 18)
	frame.announce:SetPoint("BOTTOMLEFT", 22, 13)
	frame.announce.label = text(frame.announce, 11, MUTED)
	frame.announce.label:SetPoint("LEFT")
	frame.announce:SetScript("OnClick", function()
		ns.db.announce = not ns.db.announce
		UI:Update()
	end)

	-- quick way into the zone map, opens on the zone you're in
	local explore = ns.CreateButton(frame, L.EXPLORE, function() ns.MapView:OpenHere() end, { primary = true })
	explore:SetPoint("BOTTOM", 0, 10)
	frame.explore = explore

	local version = text(frame, 10, MUTED)
	frame.version = version
	version:SetPoint("BOTTOMRIGHT", -28, 14)
	local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
	version:SetText("v" .. (getMeta(addonName, "Version") or "?"))

	-- resize grip: three little diamonds in the corner, drag to resize
	local grip = CreateFrame("Button", nil, frame)
	grip:SetSize(18, 18)
	grip:SetPoint("BOTTOMRIGHT", -3, 3)
	grip.dots = {}
	for i, pos in ipairs({ { 13, 5 }, { 8, 5 }, { 13, 10 } }) do
		local d = diamond(grip, 3)
		d:SetPoint("CENTER", grip, "BOTTOMLEFT", pos[1], pos[2])
		paint(d, BRASS, 0.6)
		grip.dots[i] = d
	end
	grip:SetScript("OnEnter", function(self) for _, d in ipairs(self.dots) do d:SetAlpha(1) end end)
	grip:SetScript("OnLeave", function(self) for _, d in ipairs(self.dots) do d:SetAlpha(0.6) end end)
	grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function()
		frame:StopMovingOrSizing()
		savePosition()
	end)

	restorePosition()
	UI:ApplyLayout()
end

----------------------------------------------------------------------
-- building the list
----------------------------------------------------------------------

local function copy(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

-- Steps of the challenge you clicked, plus links to the map and Blizzard's window.
local detailsShown
local function addDetails(rows, challenge)
	if challenge.id ~= UI.openChallenge or detailsShown then return end
	detailsShown = true

	local firstMap, doneMap
	local steps = {}
	for i = 1, GetAchievementNumCriteria(challenge.id) or 0 do
		local label, criteriaType, completed, have, need, _, _, assetID = GetAchievementCriteriaInfo(challenge.id, i)
		if label and label ~= "" then
			-- 43 = explore area, its asset is the map piece that gets uncovered
			local map, x, y = ns.Explore:Spot(criteriaType == 43 and assetID or nil, label)
			if completed then doneMap = doneMap or map else firstMap = firstMap or map end
			local step = { kind = "step", name = label, done = completed, have = have, need = need, map = map, x = x, y = y, steps = steps, title = challenge.name }
			steps[#steps + 1] = step
			rows[#rows + 1] = step
		end
	end
	rows[#rows + 1] = {
		kind = "actions", id = challenge.id, steps = steps, title = challenge.name,
		map = firstMap or doneMap or ns.Explore:ZoneFor(challenge.name, challenge.description),
	}
end

-- Turns a flat challenge list into header + rows. Order is whatever the
-- player arranged with the arrows, new groups go below sorted by open points.
local function grouped(list, withFavorites)
	local groups, order = {}, {}
	for _, challenge in ipairs(list) do
		local g = groups[challenge.group]
		if not g then
			g = { name = challenge.group, items = {}, points = 0 }
			groups[challenge.group] = g
			order[#order + 1] = g
		end
		g.items[#g.items + 1] = challenge
		g.points = g.points + challenge.points
	end

	local rank = {}
	for i, name in ipairs(ns.db.groupOrder) do rank[name] = i end
	table.sort(order, function(a, b)
		local ra, rb = rank[a.name], rank[b.name]
		if ra and rb then return ra < rb end
		if ra or rb then return ra ~= nil end
		if a.points ~= b.points then return a.points > b.points end
		return a.name < b.name
	end)

	local rows = {}
	local function add(header, items)
		rows[#rows + 1] = header
		if isOpen(header.key) then
			for _, item in ipairs(items) do
				rows[#rows + 1] = item
				addDetails(rows, item)
			end
		end
	end

	if withFavorites then
		local favs, points = {}, 0
		for _, challenge in ipairs(list) do
			if ns.db.favorites[challenge.id] then
				favs[#favs + 1] = copy(challenge)
				points = points + challenge.points
			end
		end
		if #favs > 0 then
			add({ kind = "header", key = FAVORITES, name = L.FAVORITES, count = #favs, points = points }, favs)
		end
	end

	UI.visibleOrder = {}
	for i, g in ipairs(order) do
		UI.visibleOrder[i] = g.name
		add({
			kind = "header", key = g.name, name = g.name, count = #g.items, points = g.points,
			movable = not searching, first = i == 1, last = i == #order,
		}, g.items)
	end
	return rows
end

local function matches(query, ...)
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if value and ns.Lower(value):find(query, 1, true) then return true end
	end
	return false
end

local function charRows()
	local rows = {}
	for key, c in pairs(ns.db.chars) do
		rows[#rows + 1] = { kind = "char", key = key, char = c }
	end
	table.sort(rows, function(a, b)
		if (a.char.level or 0) ~= (b.char.level or 0) then
			return (a.char.level or 0) > (b.char.level or 0)
		end
		return a.char.name < b.char.name
	end)

	-- the alt with the most open class challenges is where playing pays off most
	local best, most = nil, 0
	for _, row in ipairs(rows) do
		local left = (row.char.classTotal or 0) - (row.char.classDone or 0)
		if left > most then best, most = row, left end
	end
	if best and #rows > 1 then best.best = true end

	return rows
end

local function duration(seconds)
	seconds = math.max(seconds or 0, 0)
	local days, hours = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600)
	if days > 0 then return L.DAYS_HOURS:format(days, hours) end
	return L.HOURS_MINUTES:format(hours, math.floor(seconds % 3600 / 60))
end

ns.Duration = duration

local function number(n)
	return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

local function nextStep(open)
	return ns.Data:NextStep(open)
end

-- Alts tab: your own characters, then the guild board.
local function peopleRows(chars, query)
	local rows = {}
	rows[#rows + 1] = { kind = "header", key = "people:alts", name = L.YOUR_ALTS, count = #chars }
	if isOpen("people:alts") then
		for _, c in ipairs(chars) do rows[#rows + 1] = c end
	end

	if not IsInGuild() then
		if wowLayout() then
			rows[#rows + 1] = { kind = "header", key = "people:guild", name = L.GUILD_BOARD }
			rows[#rows + 1] = { kind = "task", name = L.NO_GUILD, dim = true, color = MUTED, markColor = MUTED }
		end
		return rows
	end

	local board = ns.Guild:GetBoard()
	local items = {}
	for i, p in ipairs(board) do
		if not query or matches(query, p.name, table.concat(p.alts, " ")) then
			local color = classColor(p.class)
			local name = i .. ".  " .. p.name
			if p.mine then name = name .. "  |cff86837e" .. L.YOU .. "|r" end
			local sub = L.GUILD_SUB:format(p.version or "?", date(L.DATE, p.seen))
			if #p.alts > 0 then sub = sub .. "  ·  " .. L.GUILD_ALTS:format(table.concat(p.alts, ", ")) end
			items[#items + 1] = {
				kind = "task", name = name, color = color,
				markColor = i <= 3 and BRASS or MUTED,
				sub = sub,
				right = tostring(p.earned),
			}
		end
	end
	if #board <= 1 then
		items[#items + 1] = { kind = "task", name = L.GUILD_ALONE, sub = L.GUILD_ALONE_SUB, dim = true, color = MUTED, markColor = MUTED }
	end
	rows[#rows + 1] = { kind = "header", key = "people:guild", name = L.GUILD_BOARD, count = #board }
	if isOpen("people:guild") then
		for _, item in ipairs(items) do rows[#rows + 1] = item end
	end
	return rows
end

-- Week tab: this character's weekly stuff, its raid IDs, then the alts.
local function weekRows()
	local Week = ns.Week
	local rows, tasks, openCount = {}, {}, 0

	local function task(t)
		t.kind = "task"
		if not t.done and not t.dim then openCount = openCount + 1 end
		tasks[#tasks + 1] = t
	end

	local pvp = Week:GetPvP()
	if pvp and pvp.left then
		task({
			name = L.PVP_RANK:format(pvp.rank),
			sub = pvp.left > 0 and L.PVP_LEFT or L.PVP_CAPPED,
			right = pvp.left > 0 and number(pvp.left) or L.DONE_SHORT,
			done = pvp.left == 0,
		})
	end

	if UnitLevel("player") >= 60 then
		for _, q in ipairs(Week:GetWeeklies()) do
			task({ name = q.name, sub = L.WEEKLY_SUB, right = q.done and L.DONE_SHORT or L.OPEN_SHORT, done = q.done })
		end
	else
		task({ name = L.WEEKLIES_AT_60, sub = L.WEEKLY_SUB, dim = true, color = MUTED, markColor = MUTED })
	end

	local function section(key, name, items, rightText, count)
		local header = { kind = "header", key = key, name = name, count = count, rightText = rightText }
		rows[#rows + 1] = header
		if isOpen(key) then
			for _, item in ipairs(items) do rows[#rows + 1] = item end
		end
	end

	section("week:now", L.THIS_WEEK, tasks, L.RESET_IN:format(duration(Week:GetResetIn())), openCount)

	local raids = {}
	for _, raid in ipairs(Week:GetRaids()) do
		raids[#raids + 1] = {
			kind = "task",
			name = raid.name,
			sub = L.RAID_SUB:format(raid.killed, raid.total),
			right = raid.killed >= raid.total and L.DONE_SHORT or (raid.killed .. "/" .. raid.total),
			done = raid.killed >= raid.total,
		}
	end
	if #raids == 0 then
		raids[1] = { kind = "task", name = L.NO_RAIDS, sub = L.NO_RAIDS_SUB, dim = true, color = MUTED, markColor = MUTED }
	end
	section("week:raids", L.RAID_IDS, raids, nil, #Week:GetRaids())

	local alts, now = {}, time()
	for key, c in pairs(ns.db.chars) do
		if key ~= ns.playerKey then
			local w = c.week
			local sub
			if (c.level or 0) < 60 then
				sub = L.ALT_BELOW_60:format(c.level or 0)
			elseif not w or (w.resetAt or 0) < now then
				sub = L.ALT_FRESH
			else
				sub = L.ALT_WEEK:format(w.done or 0, w.total or 0, w.raids or 0)
				if w.pvpLeft and w.pvpLeft > 0 then sub = sub .. "  ·  " .. L.ALT_PVP_OPEN end
			end
			local color = classColor(c.class)
			alts[#alts + 1] = { kind = "task", name = c.name, sub = sub, color = color, markColor = color, level = c.level or 0 }
		end
	end
	table.sort(alts, function(a, b)
		if a.level ~= b.level then return a.level > b.level end
		return a.name < b.name
	end)
	if #alts > 0 then
		section("week:alts", L.ALTS_THIS_WEEK, alts, nil, #alts)
	end

	return rows, openCount
end

----------------------------------------------------------------------
-- Blizzard layout: the same lists, in Blizzard's frame. Five tabs below
-- the window, the pages of a tab as red buttons in the header, settings
-- behind the gear. The ink and brass window stays as "classic".
----------------------------------------------------------------------

local AREAS = {
	{ key = "now", label = "AREA_NOW" },
	{ key = "challenges", label = "AREA_CHALLENGES", subs = { { "open", "TAB_OPEN" }, { "done", "TAB_DONE" } } },
	{ key = "explore", label = "EXPLORE", subs = { { "zones", "ZONES" } } },
	{ key = "week", label = "TAB_WEEK", subs = { { "now", "THIS_WEEK" }, { "raids", "RAID_IDS" } } },
	{ key = "people", label = "AREA_PEOPLE", subs = { { "alts", "YOUR_ALTS" }, { "guild", "GUILD_BOARD" } } },
}
local WOW_WIDTH = 560

-- /lp <word>: German and English names of the pages
UI.Pages = {
	now = { "now" }, jetzt = { "now" },
	open = { "challenges", "open" }, offen = { "challenges", "open" },
	done = { "challenges", "done" }, erledigt = { "challenges", "done" },
	explore = { "explore" }, erkunden = { "explore" }, zones = { "explore" }, gebiete = { "explore" },
	week = { "week", "now" }, woche = { "week", "now" }, raids = { "week", "raids" },
	alts = { "people", "alts" }, twinks = { "people", "alts" }, guild = { "people", "guild" }, gilde = { "people", "guild" },
	settings = "settings", einstellungen = "settings", options = "settings",
}

function wowLayout()
	return ns.db.layout ~= "classic"
end

local function areaOf(key)
	for _, area in ipairs(AREAS) do
		if area.key == key then return area end
	end
	return AREAS[1]
end

local function subOf(area)
	if not area.subs then return end
	UI.subs = UI.subs or {}
	local current = UI.subs[area.key]
	for _, sub in ipairs(area.subs) do
		if sub[1] == current then return current end
	end
	return area.subs[1][1]
end

function UI:OpenArea(key, sub)
	UI.area = key
	UI.settings = nil
	-- the classic window has four tabs for the same pages
	currentTab = key == "week" and "week" or key == "people" and "chars" or key == "challenges" and sub == "done" and "done" or "open"
	if sub then
		UI.subs = UI.subs or {}
		UI.subs[key] = sub
	end
	if not frame then build() end
	frame:Show()
	UI:Update()
end

local function headerButton(i)
	frame.headerButtons = frame.headerButtons or {}
	local b = frame.headerButtons[i]
	if not b then
		b = ns.CreateButton(frame, "", function(self) if self.run then self.run() end end)
		frame.headerButtons[i] = b
	end
	return b
end

local function buildWowFrame()
	if frame.rock then return end
	frame.rock = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
	frame.rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
	frame.rock:SetHorizTile(true)
	frame.rock:SetVertTile(true)
	frame.rock:SetPoint("TOPLEFT", 2, 20)
	frame.rock:SetPoint("BOTTOMRIGHT", -2, 2)
	frame.metal = CreateFrame("Frame", nil, frame)
	frame.metal:SetPoint("TOPLEFT", 0, 22)
	frame.metal:SetPoint("BOTTOMRIGHT", 0, 0)
	frame.metal:SetFrameLevel(frame:GetFrameLevel() + 40)
	if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
		pcall(NineSliceUtil.ApplyLayoutByName, frame.metal, "ButtonFrameTemplateNoPortrait")
	end
	local title = frame.metal:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOP", 0, -5)
	title:SetText("LegacyPilot")
	-- the title bar sits above the window itself: dragging it moves the window
	local titleBar = CreateFrame("Frame", nil, frame.metal)
	titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 22)
	titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -26, 22)
	titleBar:SetHeight(22)
	titleBar:EnableMouse(true)
	titleBar:RegisterForDrag("LeftButton")
	titleBar:SetScript("OnDragStart", function() frame:StartMoving() end)
	titleBar:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		savePosition()
	end)
	frame.titleBar = titleBar
	local ok, close = pcall(CreateFrame, "Button", nil, frame.metal, "UIPanelCloseButton")
	if ok and close then
		close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 3, 24)
		close:SetScript("OnClick", function() frame:Hide() end)
	end

	frame.areaTabs = {}
	for i, area in ipairs(AREAS) do
		local made, tab = pcall(CreateFrame, "Button", "LegacyPilotAreaTab" .. i, frame, "PanelTabButtonTemplate")
		if not made or not tab then
			tab = ns.CreateButton(frame, "", nil)
			tab.fallback = true
		end
		tab.area = area.key
		tab:SetScript("OnClick", function() UI:OpenArea(area.key) end)
		frame.areaTabs[i] = tab
	end

	frame.gear = CreateFrame("Button", nil, frame)
	frame.gear:SetSize(24, 24)
	frame.gear:SetPoint("TOPRIGHT", -14, -8)
	frame.gear:SetNormalTexture("Interface\\Icons\\INV_Misc_Gear_01")
	frame.gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	frame.gear:SetScript("OnClick", function()
		UI.settings = not UI.settings or nil
		UI:Update()
	end)
	frame.gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine(L.SETTINGS)
		GameTooltip:Show()
	end)
	frame.gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

	-- free points, right where you see them: opens Blizzard's Legacy window
	frame.spend = ns.CreateButton(frame, "", function()
		if ToggleLegacySystemUI and not ns.Blocked() then ToggleLegacySystemUI() end
	end, { primary = true, small = true })
end

-- where everything sits: classic numbers first, Blizzard layout second
local PLACES = {
	account = { -56, -8 }, char = { -56, -8 }, track = { -112, -62 }, nextReward = { -162, -108 },
	search = { -226, -160 }, list = { -256, -186 },
}

function UI:ApplyLayout()
	if not frame then return end
	local wow = wowLayout()
	if frame.wow == wow then return end
	frame.wow = wow
	if wow then buildWowFrame() end
	ns.SetWow(wow)
	local i = wow and 2 or 1
	for _, t in ipairs(frame.classic) do t:SetShown(not wow) end
	frame.rule:SetShown(not wow)
	frame.announce:SetShown(not wow)
	for _, tab in pairs(frame.tabs) do tab:SetShown(not wow) end
	if frame.rock then
		frame.rock:SetShown(wow)
		frame.metal:SetShown(wow)
		frame.gear:SetShown(wow)
		frame.spend:SetShown(false)
		for _, tab in ipairs(frame.areaTabs) do tab:SetShown(wow) end
	end
	frame.headerGap = nil
	if frame.headerButtons and not wow then
		for _, b in ipairs(frame.headerButtons) do b:Hide() end
	end

	frame.account:ClearAllPoints()
	frame.account:SetPoint("TOPLEFT", wow and 16 or 22, PLACES.account[i])
	frame.char:ClearAllPoints()
	frame.char:SetPoint("TOPRIGHT", wow and -48 or -22, PLACES.char[i])
	frame.track:ClearAllPoints()
	frame.track:SetPoint("TOPLEFT", 26, PLACES.track[i])
	frame.track:SetPoint("TOPRIGHT", -26, PLACES.track[i])
	frame.nextReward:ClearAllPoints()
	frame.nextReward:SetPoint("TOPLEFT", 22, PLACES.nextReward[i])
	frame.nextReward:SetPoint("RIGHT", -22, 0)
	frame.search:ClearAllPoints()
	frame.search:SetPoint("TOPLEFT", 22, PLACES.search[i])
	frame.search:SetPoint("TOPRIGHT", -22, PLACES.search[i])
	frame.scrollBox:ClearAllPoints()
	frame.scrollBox:SetPoint("TOPLEFT", 16, PLACES.list[i])
	frame.scrollBox:SetPoint("BOTTOMRIGHT", -26, 44)
	frame:SetClampRectInsets(0, 0, wow and 22 or 0, wow and -32 or 0)
	frame:SetResizeBounds(wow and WOW_WIDTH or MIN_W, MIN_H, MAX_W, MAX_H)
	if wow and frame:GetWidth() < WOW_WIDTH then frame:SetWidth(WOW_WIDTH) end
	if frame:IsShown() then updateTrack() end
end

local function renderChrome(counts)
	local area = areaOf(UI.area or "now")
	local x = 12
	for _, tab in ipairs(frame.areaTabs) do
		local def = areaOf(tab.area)
		local label = L[def.label]
		if counts[tab.area] and counts[tab.area] > 0 then label = label .. " " .. counts[tab.area] end
		if tab.fallback then tab:SetLabel(label) else tab:SetText(label) end
		if not tab.fallback and PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, tab, 0) end
		tab:ClearAllPoints()
		tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", x, 2)
		local on = not UI.settings and tab.area == area.key
		if tab.fallback then ns.RedButton(tab, true, on)
		elseif on and PanelTemplates_SelectTab then pcall(PanelTemplates_SelectTab, tab)
		elseif PanelTemplates_DeselectTab then pcall(PanelTemplates_DeselectTab, tab) end
		x = x + (tab:GetWidth() or 100) - 2
	end

	for _, b in ipairs(frame.headerButtons or {}) do b:Hide() end
	local list = {}
	if not UI.settings and area.subs and #area.subs > 1 then
		local current = subOf(area)
		for _, sub in ipairs(area.subs) do
			local label = L[sub[2]]
			if counts[area.key .. ":" .. sub[1]] then label = label .. "  " .. counts[area.key .. ":" .. sub[1]] end
			list[#list + 1] = { label = label, on = sub[1] == current, run = function() UI:OpenArea(area.key, sub[1]) end }
		end
	end
	if area.key == "explore" and not UI.settings then
		list[#list + 1] = { label = L.OPEN_MAP_HERE, run = function() ns.MapView:OpenHere() end }
	end
	local bx = 16
	for i, entry in ipairs(list) do
		local b = headerButton(i)
		b.run = entry.run
		b:SetLabel(entry.label)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", bx, -132)
		bx = bx + b:GetWidth() + 4
		ns.RedButton(b, true, entry.on)
		b:Show()
	end

	local _, free = ns.Data:GetCharacterPoints()
	free = free or 0
	frame.spend:SetShown(free > 0)
	-- no page buttons and nothing to spend: the search and the list move up
	local gap = (#list > 0 or free > 0) and 0 or 28
	if frame.headerGap ~= gap then
		frame.headerGap = gap
		frame.search:ClearAllPoints()
		frame.search:SetPoint("TOPLEFT", 22, PLACES.search[2] + gap)
		frame.search:SetPoint("TOPRIGHT", -22, PLACES.search[2] + gap)
		frame.scrollBox:ClearAllPoints()
		frame.scrollBox:SetPoint("TOPLEFT", 16, PLACES.list[2] + gap)
		frame.scrollBox:SetPoint("BOTTOMRIGHT", -26, 44)
	end
	if free > 0 then
		frame.spend:SetLabel(L.SPEND:format(free))
		frame.spend:ClearAllPoints()
		frame.spend:SetPoint("TOPRIGHT", -16, -132)
	end
	frame.explore:SetShown(area.key ~= "explore" or UI.settings)
end

-- keeps only the sections (header plus rows) whose key is listed
local function sections(rows, keep)
	local out, on = {}, false
	for _, row in ipairs(rows) do
		if row.kind == "header" then on = keep[row.key] or false end
		if on then out[#out + 1] = row end
	end
	return out
end

local function zoneRows(query)
	local list = {}
	for _, zone in pairs(ns.Explore:ZoneIndex()) do
		if not query or matches(query, zone.name) then list[#list + 1] = zone end
	end
	table.sort(list, function(a, b)
		if (a.open > 0) ~= (b.open > 0) then return a.open > 0 end
		return a.name < b.name
	end)
	local here = ns.Explore:CurrentZone()
	local rows, open = {}, 0
	for _, zone in ipairs(list) do
		if zone.open > 0 then open = open + 1 end
		rows[#rows + 1] = {
			kind = "task",
			name = zone.name .. (zone.map == here and ("  |cffb8975a" .. L.MAP_HERE .. "|r") or ""),
			sub = zone.title,
			right = zone.open > 0 and L.MAP_OPEN_COUNT:format(zone.open) or L.MAP_DONE_SHORT,
			done = zone.open == 0,
			onClick = function() ns.MapView:OpenZone(zone.map) end,
		}
	end
	return rows, open
end

local function settingRow(name, on, toggle)
	return {
		kind = "task", name = name, sub = L.CLICK_TOGGLE,
		right = on and L.ON or L.OFF, done = not on,
		onClick = function() toggle(); UI:Update() end,
	}
end

local function settingsRows()
	local db = ns.db
	local rows = { { kind = "header", key = "settings", name = L.SETTINGS, fixed = true } }
	rows[#rows + 1] = settingRow(L.ANNOUNCE, db.announce, function() db.announce = not db.announce end)
	rows[#rows + 1] = settingRow(L.HINTS_OPTION, db.hints ~= false, function() db.hints = db.hints == false end)
	rows[#rows + 1] = settingRow(L.TOAST_OPTION, db.toast, function() db.toast = not db.toast end)
	rows[#rows + 1] = settingRow(L.TRACKER, not db.tracker.hide, function() ns.Tracker:Toggle() end)
	rows[#rows + 1] = settingRow("Minimap", not (db.minimap and db.minimap.hide), function() ns:ToggleMinimapButton() end)
	rows[#rows + 1] = {
		kind = "task", name = L.LAYOUT, sub = L.CLICK_TOGGLE, right = wowLayout() and L.LAYOUT_WOW or L.LAYOUT_CLASSIC,
		onClick = function()
			db.layout = wowLayout() and "classic" or "wow"
			UI.settings = nil
			UI:ApplyLayout()
			UI:Update()
			if not wowLayout() then ns.Print(L.LAYOUT_BACK) end
		end,
	}
	rows[#rows + 1] = { kind = "task", name = L.TEST_TOAST, sub = L.CLICK_RUN, onClick = function()
		local saved = db.toast
		db.toast = true
		ns:ShowToast(L.TOAST_SAMPLE, 2)
		db.toast = saved
	end }
	rows[#rows + 1] = { kind = "task", name = L.TRACKER_RESET, sub = L.CLICK_RUN, onClick = function() ns.Tracker:Reset() end }
	return rows
end

-- Jetzt: the next step, starred challenges and what is nearly done
local function nowRows(open)
	local rows = {}
	local card = not searching and nextStep(open)
	if card then
		rows[1] = card
		addDetails(rows, card)
	end
	local favs, almost, points = {}, {}, 0
	for _, challenge in ipairs(open) do
		if ns.db.favorites[challenge.id] then
			favs[#favs + 1] = copy(challenge)
			points = points + challenge.points
		elseif challenge.need and challenge.need > 0 and challenge.have / challenge.need >= 0.75 then
			almost[#almost + 1] = copy(challenge)
		end
	end
	if #favs > 0 then
		rows[#rows + 1] = { kind = "header", key = FAVORITES, name = L.FAVORITES, count = #favs, points = points }
		if isOpen(FAVORITES) then
			for _, c in ipairs(favs) do rows[#rows + 1] = c; addDetails(rows, c) end
		end
	else
		rows[#rows + 1] = { kind = "task", name = L.NOW_EMPTY, sub = L.NOW_EMPTY_SUB, dim = true, color = MUTED, markColor = MUTED }
	end
	if #almost > 0 then
		rows[#rows + 1] = { kind = "header", key = "now:almost", name = L.ALMOST_DONE, count = #almost }
		if isOpen("now:almost") then
			for _, c in ipairs(almost) do rows[#rows + 1] = c; addDetails(rows, c) end
		end
	end
	return rows
end

-- headers stay when something below them matches
local function searched(rows, query)
	if not query then return rows, false end
	local out, header = {}, nil
	for _, row in ipairs(rows) do
		if row.kind == "header" then header = row
		elseif matches(query, row.name, row.sub) then
			if header then out[#out + 1] = header; header = nil end
			out[#out + 1] = row
		end
	end
	return out, #out == 0
end

local function wowRows(open, done, chars, query, locked)
	local area = UI.area or "now"
	local sub = subOf(areaOf(area))
	local week, weekOpen = weekRows()
	local zones, zonesOpen = zoneRows(query)
	local people = peopleRows(chars, query)
	local counts = {
		now = 0, challenges = #open, explore = zonesOpen, week = weekOpen,
		["challenges:open"] = #open, ["challenges:done"] = #done,
	}
	renderChrome(counts)
	if UI.settings then return searched(settingsRows(), query) end
	if locked and (area == "now" or area == "challenges") then return {}, true, L.LOCKED end
	if area == "now" and query then return grouped(open, false), #open == 0 end -- looking for one: in all open ones
	if area == "challenges" then
		if sub == "done" then return grouped(done, false), #done == 0, L.NOTHING_DONE end
		return grouped(open, false), #open == 0
	elseif area == "explore" then
		return zones, #zones == 0
	elseif area == "week" then
		if sub == "raids" then return searched(sections(week, { ["week:raids"] = true }), query) end
		return searched(sections(week, { ["week:now"] = true, ["week:alts"] = true }), query)
	elseif area == "people" then
		if sub == "guild" then return sections(people, { ["people:guild"] = true }), false end
		return sections(people, { ["people:alts"] = true }), false
	end
	return nowRows(open), false
end

-- the list stays where you scrolled to, but another page starts at its top
local lastPage
local function fill(rows)
	local area = areaOf(UI.area or "now")
	local page = UI.settings and "settings" or frame.wow and area.key .. ":" .. (subOf(area) or "") or currentTab
	frame.scrollBox:SetDataProvider(CreateDataProvider(rows), page == lastPage and ScrollBoxConstants.RetainScrollPosition or nil)
	lastPage = page
end

function UI:Update()
	if not frame or not frame:IsShown() then return end

	local locked = not ns.Data:IsUnlocked()
	if not locked then updateSummary() end

	local query = ns.Lower(strtrim(frame.search:GetText() or ""))
	searching = query ~= ""

	local open, done = {}, {}
	for _, challenge in ipairs(not locked and ns.Data:GetChallenges() or {}) do
		challenge.kind = "challenge"
		if not searching or matches(query, challenge.name, challenge.description, challenge.group, challenge.category) then
			if challenge.done then
				done[#done + 1] = challenge
			else
				open[#open + 1] = challenge
			end
		end
	end

	local chars = charRows()
	if searching then
		local hits = {}
		for _, row in ipairs(chars) do
			if matches(query, row.char.name) then hits[#hits + 1] = row end
		end
		chars = hits
	end

	if frame.wow then
		detailsShown = false
		local rows, empty, why = wowRows(open, done, chars, searching and query or nil, locked)
		fill(rows)
		frame.empty:SetText(why == L.LOCKED and why or searching and L.NO_MATCH or why or L.NOTHING_OPEN)
		frame.empty:SetShown(empty)
		return
	end

	local week, weekOpen = weekRows()
	local counts = { open = #open, done = #done, week = weekOpen, chars = #chars }
	local labels = { open = L.TAB_OPEN, done = L.TAB_DONE, week = L.TAB_WEEK, chars = L.TAB_CHARS }
	for key, tab in pairs(frame.tabs) do
		local active = key == currentTab and not UI.settings
		tab.label:SetText(labels[key] .. "  " .. counts[key])
		local color = active and TEXT or MUTED
		tab.label:SetTextColor(color[1], color[2], color[3])
		tab.underline:SetShown(active)
		tab:SetWidth(tab.label:GetStringWidth())
	end

	detailsShown = false
	local rows
	if UI.settings then
		rows = settingsRows()
	elseif currentTab == "chars" then
		rows = peopleRows(chars, searching and query or nil)
	elseif currentTab == "week" then
		rows = week
	elseif currentTab == "open" then
		-- card first, so its details show under the card and not further down
		local top = {}
		local card = not searching and nextStep(open)
		if card then
			top[1] = card
			addDetails(top, card)
		end
		rows = grouped(open, true)
		for i = #top, 1, -1 do table.insert(rows, 1, top[i]) end
	else
		rows = grouped(done, false)
	end
	fill(rows)

	if locked then
		frame.empty:SetText(L.LOCKED)
	elseif searching then
		frame.empty:SetText(L.NO_MATCH)
	else
		frame.empty:SetText(currentTab == "open" and L.NOTHING_OPEN or L.NOTHING_DONE)
	end
	frame.empty:SetShown(not UI.settings and currentTab ~= "week" and currentTab ~= "chars" and counts[currentTab] == 0)

	frame.announce.label:SetText(L.ANNOUNCE .. ": " .. (ns.db.announce and L.ON or L.OFF))
end

function UI:Open()
	if not frame then build() end
	frame:Show()
	frame:Raise()
end

function UI:Toggle()
	if not frame then build() end
	frame:SetShown(not frame:IsShown())
end

local addonName, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

-- Look: dark ink page, one brass hairline, verdigris for anything still to do.
-- Morpheus for the title only, Arial Narrow for the rest. No textures needed.
local INK    = { 0.059, 0.067, 0.075, 0.95 }
local BRASS  = { 0.722, 0.592, 0.353 }
local TEXT   = { 0.855, 0.831, 0.792 }
local MUTED  = { 0.525, 0.514, 0.494 }
local PATINA = { 0.435, 0.702, 0.635 }

local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
local BODY_FONT  = "Fonts\\ARIALN.TTF"

local WIDTH, HEIGHT = 400, 520
local ROW_HEIGHT = 40
local HEADER_HEIGHT = 28

local frame
local currentTab = "open"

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
local function diamond(parent, size)
	local tex = parent:CreateTexture(nil, "OVERLAY")
	tex:SetColorTexture(1, 1, 1, 1)
	tex:SetSize(size, size)
	tex:SetRotation(math.rad(45))
	return tex
end

local function paint(tex, color, alpha)
	tex:SetVertexColor(color[1], color[2], color[3], alpha or 1)
end

local function classColor(classFile)
	local c = C_ClassColor and C_ClassColor.GetClassColor(classFile)
	if c then return { c.r, c.g, c.b } end
	c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
	return c and { c.r, c.g, c.b } or TEXT
end

local function savePosition()
	local point, _, relPoint, x, y = frame:GetPoint()
	ns.db.window = { point, relPoint, x, y }
end

local function restorePosition()
	frame:ClearAllPoints()
	local pos = ns.db.window
	if pos then
		frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 260, 40)
	end
end

local function buildStat(parent, x, width, label)
	local stat = {}
	stat.label = text(parent, 10, MUTED)
	stat.label:SetPoint("TOPLEFT", x, -62)
	stat.label:SetText(label:upper())

	stat.value = text(parent, 18, TEXT)
	stat.value:SetPoint("TOPLEFT", stat.label, "BOTTOMLEFT", 0, -4)
	stat.value:SetWidth(width)

	stat.sub = text(parent, 11, MUTED)
	stat.sub:SetPoint("TOPLEFT", stat.value, "BOTTOMLEFT", 0, -3)
	stat.sub:SetWidth(width)
	return stat
end

local function buildTabs()
	frame.tabs = {}
	local order = { "open", "done", "chars" }
	local prev
	for _, key in ipairs(order) do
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
			UI:Update()
		end)

		if prev then
			tab:SetPoint("LEFT", prev, "RIGHT", 22, 0)
		else
			tab:SetPoint("TOPLEFT", 22, -146)
		end
		prev = tab
		frame.tabs[key] = tab
	end
end

local function showTooltip(row)
	local data = row.data
	if not data or data.kind ~= "challenge" then return end

	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(data.name, TEXT[1], TEXT[2], TEXT[3])
	if data.description and data.description ~= "" then
		GameTooltip:AddLine(data.description, MUTED[1], MUTED[2], MUTED[3], true)
	end
	if data.elsewhere then
		GameTooltip:AddLine(L.ELSEWHERE, BRASS[1], BRASS[2], BRASS[3])
	end

	-- the individual steps, so you see what's actually missing
	local steps = GetAchievementNumCriteria(data.id) or 0
	if steps > 1 then
		GameTooltip:AddLine(" ")
		for i = 1, math.min(steps, 12) do
			local label, _, completed, have, need = GetAchievementCriteriaInfo(data.id, i)
			if label and label ~= "" then
				if need and need > 1 then
					label = label .. "  " .. (have or 0) .. "/" .. need
				end
				local c = completed and MUTED or TEXT
				GameTooltip:AddLine((completed and "|cffb8975a+|r " or "-  ") .. label, c[1], c[2], c[3])
			end
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.CLICK_HINT, MUTED[1], MUTED[2], MUTED[3])
	GameTooltip:Show()
end

local function onRowClick(row)
	local data = row.data
	if data and data.kind == "header" then
		ns.db.collapsed[data.name] = not ns.db.collapsed[data.name] or nil
		UI:Update()
		return
	end
	if not data or data.kind ~= "challenge" then return end

	if IsModifiedClick("CHATLINK") then
		local insertLink = ChatEdit_InsertLink or (ChatFrameUtil and ChatFrameUtil.InsertLink)
		local link = GetAchievementLink(data.id)
		if insertLink and link then insertLink(link) end
	elseif ShowLegacyChallenge then
		ShowLegacyChallenge(data.id)
	end
end

local function initRow(row, data)
	if not row.title then
		row.hl = row:CreateTexture(nil, "BACKGROUND")
		row.hl:SetAllPoints()
		row.hl:SetColorTexture(1, 1, 1, 0.04)
		row.hl:Hide()

		row.mark = diamond(row, 6)
		row.mark:SetPoint("LEFT", 6, 0)

		row.title = text(row, 13, TEXT)
		row.title:SetPoint("TOPLEFT", 22, -6)
		row.title:SetPoint("RIGHT", -60, 0)

		row.sub = text(row, 10.5, MUTED)
		row.sub:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
		row.sub:SetPoint("RIGHT", -60, 0)

		row.right = text(row, 14, PATINA)
		row.right:SetPoint("RIGHT", -10, 0)
		row.right:SetJustifyH("RIGHT")

		row.sep = line(row, 0.12)
		row.sep:SetPoint("BOTTOMLEFT", 4, 0)
		row.sep:SetPoint("BOTTOMRIGHT", -4, 0)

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

	row.data = data
	row.sub:SetShown(data.kind ~= "header")
	row.sep:SetAlpha(data.kind == "header" and 0.45 or 0.12)

	if data.kind == "header" then
		row.title:SetFont(BODY_FONT, 11, "")
		row.title:ClearAllPoints()
		row.title:SetPoint("LEFT", 22, -2)
		row.title:SetPoint("RIGHT", -60, 0)
		row.title:SetText((data.collapsed and "+  " or "") .. data.name:upper() .. "   |cff86837e" .. data.count .. "|r")
		row.title:SetTextColor(BRASS[1], BRASS[2], BRASS[3])
		row.right:SetFont(BODY_FONT, 11, "")
		row.right:SetText(data.points > 0 and ("+" .. data.points) or "")
		row.right:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
		paint(row.mark, BRASS, data.collapsed and 0.4 or 1)
		return
	end

	row.title:SetFont(BODY_FONT, 13, "")
	row.title:ClearAllPoints()
	row.title:SetPoint("TOPLEFT", 22, -6)
	row.title:SetPoint("RIGHT", -60, 0)
	row.right:SetFont(BODY_FONT, 14, "")

	if data.kind == "challenge" then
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
		local sub = table.concat(parts, "  ·  ")

		row.title:SetText(data.name)
		row.sub:SetText(sub)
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
	else
		local c = data.char
		local color = classColor(c.class)
		local isMe = data.key == ns.playerKey

		local name = c.name
		if isMe then name = name .. "  |cff86837e" .. L.YOU .. "|r" end
		if data.best then name = name .. "  |cff6fb3a2" .. L.BEST_ALT .. "|r" end
		row.title:SetText(name)
		row.title:SetTextColor(color[1], color[2], color[3])
		row.sub:SetText(L.CHAR_LINE:format(c.level or 0, c.classDone or 0, c.classTotal or 0, date(L.DATE, c.seen or 0)))
		row.right:SetText((c.spent or 0) .. "/" .. (c.max or 0))
		row.right:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
		paint(row.mark, color)
	end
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
	frame:Hide()
	tinsert(UISpecialFrames, "LegacyPilotFrame")

	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(INK[1], INK[2], INK[3], INK[4])

	-- hairline border
	local top, bottom = line(frame, 0.55), line(frame, 0.55)
	top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
	bottom:SetPoint("BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT")
	local left, right = line(frame, 0.55), line(frame, 0.55)
	left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT"); left:SetWidth(1)
	right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT"); right:SetWidth(1)

	-- the spine: thick brass edge on the left, like the back of a book
	local spine = line(frame, 0.9)
	spine:SetPoint("TOPLEFT")
	spine:SetPoint("BOTTOMLEFT")
	spine:SetWidth(4)

	local mark = diamond(frame, 9)
	mark:SetPoint("TOPLEFT", 22, -24)
	paint(mark, BRASS)

	frame.title = text(frame, 22, BRASS, TITLE_FONT)
	frame.title:SetPoint("LEFT", mark, "RIGHT", 10, -1)
	frame.title:SetText("LegacyPilot")

	local close = CreateFrame("Button", nil, frame)
	close:SetSize(24, 24)
	close:SetPoint("TOPRIGHT", -10, -12)
	close.label = text(close, 18, MUTED)
	close.label:SetPoint("CENTER")
	close.label:SetText("×")
	close:SetScript("OnEnter", function(self) self.label:SetTextColor(TEXT[1], TEXT[2], TEXT[3]) end)
	close:SetScript("OnLeave", function(self) self.label:SetTextColor(MUTED[1], MUTED[2], MUTED[3]) end)
	close:SetScript("OnClick", function() frame:Hide() end)

	frame.account = buildStat(frame, 22, 110, L.ACCOUNT)
	frame.character = buildStat(frame, 146, 100, L.CHARACTER)
	frame.reward = buildStat(frame, 260, 124, L.NEXT_REWARD)
	frame.reward.value:SetFont(BODY_FONT, 13, "")
	frame.reward.value:SetWordWrap(true)
	frame.reward.value:SetMaxLines(2)

	-- progress for the account points, deliberately thin
	frame.track = frame:CreateTexture(nil, "ARTWORK")
	frame.track:SetColorTexture(MUTED[1], MUTED[2], MUTED[3], 0.25)
	frame.track:SetSize(104, 3)
	frame.track:SetPoint("TOPLEFT", frame.account.value, "BOTTOMLEFT", 0, -20)
	frame.fill = frame:CreateTexture(nil, "OVERLAY")
	frame.fill:SetColorTexture(PATINA[1], PATINA[2], PATINA[3], 1)
	frame.fill:SetHeight(3)
	frame.fill:SetPoint("LEFT", frame.track)

	local rule = line(frame, 0.35)
	rule:SetPoint("TOPLEFT", 22, -132)
	rule:SetPoint("TOPRIGHT", -18, -132)

	buildTabs()

	local search = CreateFrame("EditBox", nil, frame)
	search:SetSize(110, 20)
	search:SetPoint("TOPRIGHT", -22, -144)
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

	frame.scrollBox = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
	frame.scrollBox:SetPoint("TOPLEFT", 16, -180)
	frame.scrollBox:SetPoint("BOTTOMRIGHT", -26, 40)

	frame.scrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
	frame.scrollBar:SetPoint("TOPLEFT", frame.scrollBox, "TOPRIGHT", 6, 0)
	frame.scrollBar:SetPoint("BOTTOMLEFT", frame.scrollBox, "BOTTOMRIGHT", 6, 0)

	local view = CreateScrollBoxListLinearView()
	view:SetElementExtentCalculator(function(_, data)
		return data.kind == "header" and HEADER_HEIGHT or ROW_HEIGHT
	end)
	view:SetElementInitializer("Button", initRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(frame.scrollBox, frame.scrollBar, view)

	frame.empty = text(frame, 13, MUTED)
	frame.empty:SetPoint("TOP", frame.scrollBox, "TOP", 0, -40)
	frame.empty:SetJustifyH("CENTER")

	frame.announce = CreateFrame("Button", nil, frame)
	frame.announce:SetSize(160, 18)
	frame.announce:SetPoint("BOTTOMLEFT", 22, 12)
	frame.announce.label = text(frame.announce, 11, MUTED)
	frame.announce.label:SetPoint("LEFT")
	frame.announce:SetScript("OnClick", function()
		ns.db.announce = not ns.db.announce
		UI:Update()
	end)

	local version = text(frame, 10, MUTED)
	version:SetPoint("BOTTOMRIGHT", -14, 14)
	local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
	version:SetText("v" .. (getMeta(addonName, "Version") or "?"))

	restorePosition()
end

local function updateSummary()
	local earned, total = ns.Data:GetAccountPoints()
	frame.account.value:SetText(earned .. " / " .. total)
	frame.account.sub:SetText("")
	local ratio = total > 0 and math.min(earned / total, 1) or 0
	frame.fill:SetWidth(math.max(104 * ratio, 0.01))

	local spent, free, max = ns.Data:GetCharacterPoints()
	frame.character.value:SetText((spent or 0) .. " / " .. (max or 0))
	frame.character.sub:SetText(L.FREE:format(free or 0))
	if free and free > 0 then
		frame.character.sub:SetTextColor(PATINA[1], PATINA[2], PATINA[3])
	else
		frame.character.sub:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	end

	local level, name = ns.Data:GetNextReward()
	if level then
		frame.reward.value:SetText(name)
		frame.reward.sub:SetText(L.AT_POINTS:format(level))
	else
		frame.reward.value:SetText(L.ALL_REWARDS)
		frame.reward.sub:SetText("")
	end
end

-- Turns a flat challenge list into header + rows, biggest open reward first.
local function grouped(list, searching)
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
	table.sort(order, function(a, b)
		if a.points ~= b.points then return a.points > b.points end
		return a.name < b.name
	end)

	local rows = {}
	for _, g in ipairs(order) do
		-- while searching everything is unfolded, otherwise you'd miss hits
		local collapsed = not searching and ns.db.collapsed[g.name]
		rows[#rows + 1] = { kind = "header", name = g.name, count = #g.items, points = g.points, collapsed = collapsed }
		if not collapsed then
			for _, item in ipairs(g.items) do rows[#rows + 1] = item end
		end
	end
	return rows
end

local function matches(query, ...)
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if value and value:lower():find(query, 1, true) then return true end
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

function UI:Update()
	if not frame or not frame:IsShown() then return end

	if not ns.Data:IsUnlocked() then
		frame.scrollBox:SetDataProvider(CreateDataProvider({}))
		frame.empty:SetText(L.LOCKED)
		frame.empty:Show()
		return
	end

	updateSummary()

	local query = strtrim(frame.search:GetText() or ""):lower()
	local searching = query ~= ""

	local open, done = {}, {}
	for _, challenge in ipairs(ns.Data:GetChallenges()) do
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

	local counts = { open = #open, done = #done, chars = #chars }
	local labels = { open = L.TAB_OPEN, done = L.TAB_DONE, chars = L.TAB_CHARS }
	for key, tab in pairs(frame.tabs) do
		local active = key == currentTab
		tab.label:SetText(labels[key] .. "  " .. counts[key])
		local color = active and TEXT or MUTED
		tab.label:SetTextColor(color[1], color[2], color[3])
		tab.underline:SetShown(active)
		tab:SetWidth(tab.label:GetStringWidth())
	end

	local rows
	if currentTab == "chars" then
		rows = chars
	else
		rows = grouped(currentTab == "open" and open or done, searching)
	end
	frame.scrollBox:SetDataProvider(CreateDataProvider(rows), ScrollBoxConstants.RetainScrollPosition)

	if searching then
		frame.empty:SetText(L.NO_MATCH)
	else
		frame.empty:SetText(currentTab == "open" and L.NOTHING_OPEN or L.NOTHING_DONE)
	end
	frame.empty:SetShown(counts[currentTab] == 0)

	frame.announce.label:SetText(L.ANNOUNCE .. ": " .. (ns.db.announce and L.ON or L.OFF))
end

function UI:Toggle()
	if not frame then build() end
	frame:SetShown(not frame:IsShown())
end

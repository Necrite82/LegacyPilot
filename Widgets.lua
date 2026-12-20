local _, ns = ...

-- Buttons in the LegacyPilot look: dark plate, hairline frame, a small
-- diamond in front. "primary" is the green one for the main action.

local PLATE  = { 0.098, 0.106, 0.118 }
local BRASS  = { 0.722, 0.592, 0.353 }
local TEXT   = { 0.855, 0.831, 0.792 }
local PATINA = { 0.435, 0.702, 0.635 }
local FONT = "Fonts\\ARIALN.TTF"

local function edge(b, point1, point2, horizontal)
	local t = b:CreateTexture(nil, "BORDER")
	t:SetColorTexture(1, 1, 1, 1)
	t:SetPoint(point1)
	t:SetPoint(point2)
	if horizontal then t:SetHeight(1) else t:SetWidth(1) end
	return t
end

local function paint(b, hover)
	if b.red then return end
	local c = b.primary and PATINA or BRASS
	for _, t in ipairs(b.edges) do t:SetVertexColor(c[1], c[2], c[3], hover and 1 or 0.55) end
	b.mark:SetVertexColor(c[1], c[2], c[3], 1)
	b.bg:SetColorTexture(
		hover and (PLATE[1] + c[1] * 0.12) or PLATE[1],
		hover and (PLATE[2] + c[2] * 0.12) or PLATE[2],
		hover and (PLATE[3] + c[3] * 0.12) or PLATE[3], 1)
	local t = (hover or not b.primary) and TEXT or PATINA
	b.label:SetTextColor(t[1], t[2], t[3])
end

local methods = {}

function methods:SetLabel(text)
	self.label:SetText(text)
	self:SetWidth(math.ceil(self.label:GetStringWidth()) + self.padding)
end

-- opts: primary = true for the green variant, small = true for list rows
function ns.CreateButton(parent, text, onClick, opts)
	opts = opts or {}
	local b = CreateFrame("Button", nil, parent)
	for k, v in pairs(methods) do b[k] = v end
	b.primary = opts.primary
	b:SetHeight(opts.small and 20 or 24)
	b.padding = opts.small and 26 or 32

	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.edges = {
		edge(b, "TOPLEFT", "TOPRIGHT", true),
		edge(b, "BOTTOMLEFT", "BOTTOMRIGHT", true),
		edge(b, "TOPLEFT", "BOTTOMLEFT"),
		edge(b, "TOPRIGHT", "BOTTOMRIGHT"),
	}

	b.mark = b:CreateTexture(nil, "ARTWORK")
	b.mark:SetColorTexture(1, 1, 1, 1)
	b.mark:SetSize(5, 5)
	b.mark:SetRotation(math.rad(45))
	b.mark:SetPoint("LEFT", opts.small and 8 or 10, 0)

	b.label = b:CreateFontString(nil, "OVERLAY")
	b.label:SetFont(FONT, opts.small and 11 or 12, "")
	b.label:SetPoint("LEFT", b.mark, "RIGHT", 6, 0)

	b:SetScript("OnEnter", function(self) paint(self, true) end)
	b:SetScript("OnLeave", function(self) paint(self, false) end)
	b:SetScript("OnMouseDown", function(self) if not self.red then self.label:SetPoint("LEFT", self.mark, "RIGHT", 7, -1) end end)
	b:SetScript("OnMouseUp", function(self) if not self.red then self.label:SetPoint("LEFT", self.mark, "RIGHT", 6, 0) end end)
	b:SetScript("OnClick", onClick)

	paint(b, false)
	b:SetLabel(text)
	ns.buttons = ns.buttons or {}
	ns.buttons[#ns.buttons + 1] = b
	if ns.wow then ns.RedButton(b, true) end
	return b
end

-- Blizzard's red panel button, in three parts so it stretches to any width.
-- Used by the Blizzard layout; "pressed" marks the open page.
local RED = "Interface\\Buttons\\UI-Panel-Button-"
local PARTS = { { 0, 0.09375 }, { 0.09375, 0.53125 }, { 0.53125, 0.625 } }

function ns.RedButton(b, on, pressed)
	if on and not b.redParts then
		local parts = {}
		for i = 1, 3 do parts[i] = b:CreateTexture(nil, "BACKGROUND", nil, 1) end
		parts[1]:SetPoint("TOPLEFT"); parts[1]:SetPoint("BOTTOMLEFT"); parts[1]:SetWidth(12)
		parts[3]:SetPoint("TOPRIGHT"); parts[3]:SetPoint("BOTTOMRIGHT"); parts[3]:SetWidth(12)
		parts[2]:SetPoint("TOPLEFT", parts[1], "TOPRIGHT"); parts[2]:SetPoint("BOTTOMRIGHT", parts[3], "BOTTOMLEFT")
		b.redParts = parts
		b.redGlow = b:CreateTexture(nil, "HIGHLIGHT")
		b.redGlow:SetAllPoints()
		b.redGlow:SetTexture(RED .. "Highlight")
		b.redGlow:SetTexCoord(0, 0.625, 0, 0.6875)
		b.redGlow:SetBlendMode("ADD")
	end
	if not b.redParts then return end
	b.red = on or nil
	b.pressed = pressed or nil
	local file = RED .. (pressed and "Down" or "Up")
	for i, t in ipairs(b.redParts) do
		t:SetTexture(file)
		t:SetTexCoord(PARTS[i][1], PARTS[i][2], 0, 0.6875)
		t:SetShown(on and true or false)
	end
	b.redGlow:SetShown(on and true or false)
	b.bg:SetShown(not on)
	for _, t in ipairs(b.edges) do t:SetShown(not on) end
	b.mark:SetShown(not on)
	b.label:ClearAllPoints()
	if on then
		b.label:SetPoint("CENTER", 0, 1)
		if pressed or b.primary then b.label:SetTextColor(1, 1, 1) else b.label:SetTextColor(1, 0.82, 0) end
	else
		b.label:SetPoint("LEFT", b.mark, "RIGHT", 6, 0)
		paint(b, false)
	end
end

-- switches every LegacyPilot button between both looks
function ns.SetWow(on)
	ns.wow = on or nil
	for _, b in ipairs(ns.buttons or {}) do ns.RedButton(b, on, on and b.pressed) end
end

-- Blizzard's windows can't be opened by an addon in combat. True when it said so.
function ns.Blocked()
	if not (InCombatLockdown and InCombatLockdown()) then return false end
	if UIErrorsFrame and ERR_NOT_IN_COMBAT then UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.3, 0.3) end
	return true
end

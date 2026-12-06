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
	b:SetScript("OnMouseDown", function(self) self.label:SetPoint("LEFT", self.mark, "RIGHT", 7, -1) end)
	b:SetScript("OnMouseUp", function(self) self.label:SetPoint("LEFT", self.mark, "RIGHT", 6, 0) end)
	b:SetScript("OnClick", onClick)

	paint(b, false)
	b:SetLabel(text)
	return b
end

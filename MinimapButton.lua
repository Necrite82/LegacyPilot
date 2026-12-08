local _, ns = ...
local L = ns.L

-- Plain minimap button, no LibDBIcon. Drag it around the edge, the angle is saved.
local button

local function place()
	local angle = math.rad(ns.db.minimap.angle or 200)
	local radius = Minimap:GetWidth() / 2 + 5
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function followCursor()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	ns.db.minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
	place()
end

local function showTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine("LegacyPilot", 0.722, 0.592, 0.353)
	if ns.Data:IsUnlocked() then
		local earned, total = ns.Data:GetAccountPoints()
		GameTooltip:AddDoubleLine(L.ACCOUNT, earned .. " / " .. total, 0.85, 0.83, 0.79, 0.85, 0.83, 0.79)
		local _, free = ns.Data:GetCharacterPoints()
		if free and free > 0 then
			GameTooltip:AddDoubleLine(L.CHARACTER, L.FREE:format(free), 0.85, 0.83, 0.79, 0.435, 0.702, 0.635)
		end
		local level, name = ns.Data:GetNextReward()
		if level then
			GameTooltip:AddDoubleLine(L.NEXT_REWARD, name .. " (" .. level .. ")", 0.85, 0.83, 0.79, 0.435, 0.702, 0.635)
		end
		local step = ns.Data:NextStep(ns.Data:GetOpen())
		if step then
			GameTooltip:AddDoubleLine(L.NEXT_STEP, step.name, 0.85, 0.83, 0.79, 0.85, 0.83, 0.79)
		end
		local here = ns.Explore:CurrentZone()
		local zone = here and ns.Explore:ZoneIndex()[here]
		if zone and zone.open > 0 then
			GameTooltip:AddDoubleLine(zone.name, L.TRACK_AREAS:format(zone.open), 0.85, 0.83, 0.79, 0.722, 0.592, 0.353)
		end
	end
	if ns.Duration then
		GameTooltip:AddDoubleLine(L.WEEK_RESET_TIP, ns.Duration(ns.Week:GetResetIn()), 0.85, 0.83, 0.79, 0.525, 0.514, 0.494)
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.MINIMAP_HINT, 0.525, 0.514, 0.494)
	GameTooltip:Show()
end

function ns:SetupMinimapButton()
	ns.db.minimap = ns.db.minimap or {}
	if button then return end

	button = CreateFrame("Button", "LegacyPilotMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local bg = button:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetSize(20, 20)
	bg:SetPoint("TOPLEFT", 7, -5)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\AddOns\\LegacyPilot\\Media\\icon")
	icon:SetSize(19, 19)
	icon:SetPoint("TOPLEFT", 6, -5)

	-- green diamond in the corner when this character has points to spend
	button.badge = button:CreateTexture(nil, "OVERLAY", nil, 2)
	button.badge:SetColorTexture(0.435, 0.702, 0.635, 1)
	button.badge:SetSize(7, 7)
	button.badge:SetRotation(math.rad(45))
	button.badge:SetPoint("CENTER", button, "TOPRIGHT", -7, -7)
	button.badge:Hide()

	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")

	button:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then
			SlashCmdList.LEGACYPILOT("announce")
		else
			ns.UI:Toggle()
		end
	end)
	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:SetScript("OnUpdate", followCursor)
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
	end)
	button:SetScript("OnEnter", showTooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	place()
	button:SetShown(not ns.db.minimap.hide)
end

function ns:UpdateMinimapBadge(free)
	if button then
		button.badge:SetShown((free or 0) > 0)
	end
end

function ns:ToggleMinimapButton()
	ns.db.minimap.hide = not ns.db.minimap.hide
	button:SetShown(not ns.db.minimap.hide)
end

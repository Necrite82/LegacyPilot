local _, ns = ...
local L = ns.L

-- Small zone map in the LegacyPilot look. Draws the map like Blizzard's world
-- map does (base tiles + the pieces you've explored on top), so whatever is
-- still unexplored stays blank. Open steps get a marker; a waypoint is only
-- set when you press the button.

local MapView = {}
ns.MapView = MapView

local INK    = { 0.059, 0.067, 0.075, 0.97 }
local BRASS  = { 0.722, 0.592, 0.353 }
local TEXT   = { 0.855, 0.831, 0.792 }
local MUTED  = { 0.525, 0.514, 0.494 }
local PATINA = { 0.435, 0.702, 0.635 }
local BODY_FONT  = "Fonts\\ARIALN.TTF"
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"

local VIEW_W = 520
local HEAD, FOOT = 50, 46

local frame
local state = {}

-- zoom 1 = whole zone; pan is the map pixel at the top left corner of the view
local zoom, panX, panY = 1, 0, 0
local MAX_ZOOM = 5
local drag
local sizeMarkers -- defined further down, used when drawing markers

local function fs(parent, size, color, font)
	local s = parent:CreateFontString(nil, "OVERLAY")
	s:SetFont(font or BODY_FONT, size, "")
	s:SetTextColor(color[1], color[2], color[3])
	s:SetJustifyH("LEFT")
	s:SetWordWrap(false)
	return s
end

local function solid(parent, color, alpha, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
	return t
end

----------------------------------------------------------------------
-- drawing the map
----------------------------------------------------------------------

local function pool(list, make)
	local i = 0
	return function()
		i = i + 1
		local obj = list[i] or make()
		list[i] = obj
		obj:Show()
		return obj
	end, function()
		for j = i + 1, #list do list[j]:Hide() end
	end
end

local function drawTiles(map, layer)
	local textures = C_Map.GetMapArtLayerTextures(map, 1) or {}
	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	local rows = math.ceil(layer.layerHeight / layer.tileHeight)

	frame.tiles = frame.tiles or {}
	local get, done = pool(frame.tiles, function() return frame.canvas:CreateTexture(nil, "BACKGROUND") end)
	for row = 1, rows do
		for col = 1, cols do
			local tex = get()
			tex:SetSize(layer.tileWidth, layer.tileHeight)
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", (col - 1) * layer.tileWidth, -(row - 1) * layer.tileHeight)
			tex:SetTexture(textures[(row - 1) * cols + col], nil, nil, "TRILINEAR")
		end
	end
	done()
end

-- same math as Blizzard's MapExplorationDataProvider
local function drawExplored(map, layer)
	local tw, th = layer.tileWidth, layer.tileHeight
	frame.overlays = frame.overlays or {}
	local get, done = pool(frame.overlays, function() return frame.canvas:CreateTexture(nil, "BORDER") end)

	for _, info in ipairs(C_MapExplorationInfo.GetExploredMapTextures(map) or {}) do
		if not info.isShownByMouseOver then
			local wide = math.ceil(info.textureWidth / tw)
			local tall = math.ceil(info.textureHeight / th)
			for j = 1, tall do
				local ph = j < tall and th or (info.textureHeight % th == 0 and th or info.textureHeight % th)
				local fh = th
				if j == tall then fh = 16 while fh < ph do fh = fh * 2 end end
				for k = 1, wide do
					local pw = k < wide and tw or (info.textureWidth % tw == 0 and tw or info.textureWidth % tw)
					local fw = tw
					if k == wide then fw = 16 while fw < pw do fw = fw * 2 end end
					local tex = get()
					tex:SetSize(pw, ph)
					tex:SetTexCoord(0, pw / fw, 0, ph / fh)
					tex:ClearAllPoints()
					tex:SetPoint("TOPLEFT", info.offsetX + tw * (k - 1), -(info.offsetY + th * (j - 1)))
					tex:SetTexture(info.fileDataIDs[(j - 1) * wide + k], nil, nil, "TRILINEAR")
				end
			end
		end
	end
	done()
end

local function selectStep(step)
	state.selected = step
	for _, m in ipairs(frame.markers or {}) do
		if m:IsShown() then
			local on = m.step == step
			m.fill:SetVertexColor(unpack(on and BRASS or PATINA))
		end
	end
	sizeMarkers() -- the chosen one is drawn larger
	if step then
		frame.stepName:SetText(step.name)
		frame.coords:SetText(("%.1f  ·  %.1f"):format(step.x * 100, step.y * 100))
		frame.waypoint:Show()
	else
		frame.stepName:SetText(state.open > 0 and L.MAP_PICK or state.known == 0 and L.MAP_NO_SPOTS or L.MAP_ALL_DONE)
		frame.coords:SetText("")
		frame.waypoint:Hide()
	end
end

local function drawMarkers(layer)
	frame.markers = frame.markers or {}
	local get, done = pool(frame.markers, function()
		local m = CreateFrame("Button", nil, frame.canvas)
		m.edge = m:CreateTexture(nil, "OVERLAY", nil, 1)
		m.edge:SetColorTexture(INK[1], INK[2], INK[3], 1)
		m.edge:SetPoint("CENTER")
		m.edge:SetRotation(math.rad(45))
		m.fill = m:CreateTexture(nil, "OVERLAY", nil, 2)
		m.fill:SetColorTexture(1, 1, 1, 1)
		m.fill:SetPoint("CENTER")
		m.fill:SetRotation(math.rad(45))
		m:SetScript("OnClick", function(self) selectStep(self.step) end)
		m:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(self.step.name, TEXT[1], TEXT[2], TEXT[3])
			GameTooltip:Show()
		end)
		m:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return m
	end)

	state.open, state.known = 0, 0
	for _, step in ipairs(state.steps) do
		if step.map == state.map then state.known = state.known + 1 end
		if not step.done and step.map == state.map then
			state.open = state.open + 1
			local m = get()
			m.step = step
			m:ClearAllPoints()
			m:SetPoint("CENTER", frame.canvas, "TOPLEFT", step.x * layer.layerWidth, -step.y * layer.layerHeight)
		end
	end
	done()
	sizeMarkers()
end

local function updatePlayer()
	if not state.map or not state.layer then return end
	local pos = C_Map.GetPlayerMapPosition(state.map, "player")
	local x, y
	if pos then x, y = pos:GetXY() end
	if x and x > 0 then
		frame.player:ClearAllPoints()
		frame.player:SetPoint("CENTER", frame.canvas, "TOPLEFT", x * state.layer.layerWidth, -y * state.layer.layerHeight)
		frame.player:Show()
	else
		frame.player:Hide()
	end
end

----------------------------------------------------------------------
-- zoom and pan
----------------------------------------------------------------------

local function scale()
	return VIEW_W / state.layer.layerWidth * zoom
end

-- markers and the player dot keep their size on screen at any zoom
function sizeMarkers()
	local s = 1 / frame.canvas:GetScale()
	for _, m in ipairs(frame.markers or {}) do
		-- larger pictures, not SetScale: that would move the marker as well
		local big = m.step ~= nil and m.step == state.selected and s * 1.35 or s
		m:SetSize(20 * big, 20 * big)
		m.edge:SetSize(14 * big, 14 * big)
		m.fill:SetSize(10 * big, 10 * big)
	end
	frame.player:SetSize(9 * s, 9 * s)
end

local function applyView(resize)
	local s = scale()
	panX = math.max(0, math.min(panX, state.layer.layerWidth - VIEW_W / s))
	panY = math.max(0, math.min(panY, state.layer.layerHeight - frame.viewH / s))
	frame.canvas:SetScale(s)
	frame.canvas:ClearAllPoints()
	frame.canvas:SetPoint("TOPLEFT", frame.view, "TOPLEFT", -panX, panY)
	if resize then sizeMarkers() end
end

local function cursorInView()
	local x, y = GetCursorPosition()
	local es = frame.view:GetEffectiveScale()
	return x / es - frame.view:GetLeft(), frame.view:GetTop() - y / es
end

-- zoom towards the cursor, so the spot under the mouse stays put
local function onWheel(_, delta)
	if not state.layer then return end
	local cx, cy = cursorInView()
	local before = scale()
	local mx, my = panX + cx / before, panY + cy / before
	zoom = math.max(1, math.min(zoom * (delta > 0 and 1.25 or 0.8), MAX_ZOOM))
	local after = scale()
	panX, panY = mx - cx / after, my - cy / after
	applyView(true)
end

local function onMouseDown(_, button)
	if not state.layer then return end
	if button == "RightButton" then
		zoom, panX, panY = 1, 0, 0
		applyView(true)
	elseif button == "LeftButton" then
		local cx, cy = cursorInView()
		drag = { x = cx, y = cy, panX = panX, panY = panY }
	end
end

local function updateDrag()
	if not drag then return end
	local cx, cy = cursorInView()
	local s = scale()
	panX = drag.panX - (cx - drag.x) / s
	panY = drag.panY - (cy - drag.y) / s
	applyView(false)
end

----------------------------------------------------------------------
-- window
----------------------------------------------------------------------

local function build()
	local viewH = math.floor(VIEW_W * 668 / 1002)
	frame = CreateFrame("Frame", "LegacyPilotMap", UIParent)
	frame:SetSize(VIEW_W + 20, viewH + HEAD + FOOT)
	frame:SetPoint("CENTER", UIParent, "CENTER", -120, 40)
	frame:SetFrameStrata("HIGH")
	frame:SetFrameLevel(20)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	tinsert(UISpecialFrames, "LegacyPilotMap")

	local bg = solid(frame, INK, INK[4], "BACKGROUND")
	bg:SetAllPoints()
	for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
		local h = solid(frame, BRASS, 0.55)
		h:SetHeight(1); h:SetPoint(side[1]); h:SetPoint(side[2])
	end
	local right = solid(frame, BRASS, 0.55)
	right:SetWidth(1); right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT")
	local spine = solid(frame, BRASS, 0.9)
	spine:SetWidth(4); spine:SetPoint("TOPLEFT"); spine:SetPoint("BOTTOMLEFT")

	local mark = solid(frame, BRASS, 1, "OVERLAY")
	mark:SetSize(8, 8)
	mark:SetRotation(math.rad(45))
	mark:SetPoint("TOPLEFT", 18, -18)
	-- the zone name doubles as a picker: click it to switch to another zone
	local zoneButton = CreateFrame("Button", nil, frame)
	zoneButton:SetPoint("LEFT", mark, "RIGHT", 6, -1)
	zoneButton:SetHeight(22)
	frame.title = fs(zoneButton, 17, BRASS, TITLE_FONT)
	frame.title:SetPoint("LEFT", 3, 0)
	frame.zoneArrow = zoneButton:CreateTexture(nil, "OVERLAY")
	frame.zoneArrow:SetAtlas("minimal-scrollbar-arrow-bottom")
	frame.zoneArrow:SetSize(11, 11)
	frame.zoneArrow:SetPoint("LEFT", frame.title, "RIGHT", 7, 0)
	frame.zoneArrow:SetVertexColor(BRASS[1], BRASS[2], BRASS[3])
	zoneButton:SetScript("OnEnter", function()
		frame.title:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
		GameTooltip:SetOwner(zoneButton, "ANCHOR_BOTTOM")
		GameTooltip:AddLine(L.MAP_ZONE_HINT, MUTED[1], MUTED[2], MUTED[3])
		GameTooltip:Show()
	end)
	zoneButton:SetScript("OnLeave", function()
		frame.title:SetTextColor(BRASS[1], BRASS[2], BRASS[3])
		GameTooltip:Hide()
	end)
	zoneButton:SetScript("OnClick", function(self) MapView:ZoneMenu(self) end)
	frame.zoneButton = zoneButton
	frame.sub = fs(frame, 11, MUTED)
	frame.sub:SetPoint("TOPLEFT", 35, -32)
	frame.sub:SetPoint("RIGHT", -230, 0)
	local controls = fs(frame, 10, MUTED)
	controls:SetPoint("TOPRIGHT", -14, -33)
	controls:SetJustifyH("RIGHT")
	controls:SetText(L.MAP_CONTROLS)

	local close = CreateFrame("Button", nil, frame)
	close:SetSize(24, 24)
	close:SetPoint("TOPRIGHT", -8, -10)
	close.label = fs(close, 18, MUTED)
	close.label:SetPoint("CENTER")
	close.label:SetText("×")
	close:SetScript("OnClick", function() frame:Hide() end)

	-- the map itself: drawn at its native size and scaled down to fit
	local view = CreateFrame("Frame", nil, frame)
	view:SetSize(VIEW_W, viewH)
	view:SetPoint("TOPLEFT", 12, -HEAD)
	view:SetClipsChildren(true)
	view:EnableMouse(true)
	view:EnableMouseWheel(true)
	view:SetScript("OnMouseWheel", onWheel)
	view:SetScript("OnMouseDown", onMouseDown)
	view:SetScript("OnMouseUp", function() drag = nil end)
	view:SetScript("OnHide", function() drag = nil end)
	frame.view = view
	frame.viewH = viewH
	local edge = solid(view, BRASS, 0.35, "OVERLAY")
	edge:SetHeight(1); edge:SetPoint("BOTTOMLEFT"); edge:SetPoint("BOTTOMRIGHT")

	frame.canvas = CreateFrame("Frame", nil, view)
	frame.canvas:SetPoint("TOPLEFT")

	frame.stepName = fs(frame, 13, TEXT)
	frame.stepName:SetPoint("BOTTOMLEFT", 18, 24)
	frame.stepName:SetPoint("RIGHT", -220, 0)
	frame.coords = fs(frame, 11, MUTED)
	frame.coords:SetPoint("TOPLEFT", frame.stepName, "BOTTOMLEFT", 0, -2)

	frame.world = ns.CreateButton(frame, L.MAP_WORLD, function() ns.Explore:OpenMap(state.map) end)
	frame.world:SetPoint("BOTTOMRIGHT", -12, 11)
	frame.waypoint = ns.CreateButton(frame, L.MAP_SET_WAYPOINT, function()
		local s = state.selected
		if s then ns.Explore:SetWaypoint(s.map, s.x, s.y, s.name) end
	end, { primary = true })
	frame.waypoint:SetPoint("RIGHT", frame.world, "LEFT", -8, 0)

	-- you: a small diamond in your class colour
	frame.player = frame.canvas:CreateTexture(nil, "OVERLAY", nil, 4)
	frame.player:SetColorTexture(1, 1, 1, 1)
	pcall(frame.player.SetRotation, frame.player, math.rad(45))
	local _, classFile = UnitClass("player")
	local c = C_ClassColor and classFile and C_ClassColor.GetClassColor(classFile)
	if c then frame.player:SetVertexColor(c.r, c.g, c.b) end

	local elapsed = 0
	frame:SetScript("OnUpdate", function(_, dt)
		updateDrag()
		elapsed = elapsed + dt
		if elapsed > 0.25 then
			elapsed = 0
			updatePlayer()
		end
	end)
end

-- steps: list of { name, done, map, x, y }; selected: one of them or nil
function MapView:Open(map, steps, selected, title)
	if not map then return end
	if not frame or not frame.ready then
		if frame then frame:Hide() end
		frame = nil
		local ok, err = pcall(build)
		if not ok then
			if frame then frame:Hide() end
			frame = nil
			ns.Print(L.MAP_ERROR)
			geterrorhandler()(err)
			return
		end
		frame.ready = true
	end

	local layer = (C_Map.GetMapArtLayers(map) or {})[1]
	if not layer then
		ns.Explore:OpenMap(map)
		return
	end

	state.map, state.layer, state.steps = map, layer, steps or {}
	frame.canvas:SetSize(layer.layerWidth, layer.layerHeight)
	zoom, panX, panY = 1, 0, 0
	applyView(false)

	local info = C_Map.GetMapInfo(map)
	frame.title:SetText(info and info.name or "")
	frame.zoneButton:SetWidth(frame.title:GetStringWidth() + 26)
	frame.sub:SetText(title or "")

	drawTiles(map, layer)
	drawExplored(map, layer)
	drawMarkers(layer)

	-- preselect the clicked step, or the only one if there is just one
	if not selected and state.open == 1 then
		for _, s in ipairs(state.steps) do
			if not s.done and s.map == map then selected = s end
		end
	end
	selectStep(selected)
	updatePlayer()
	frame:Show()
	frame:Raise()
end

-- walking with the map open: a discovered area loses its marker and its piece of the map appears
function MapView:Refresh()
	if not frame or not frame.ready or not frame:IsShown() or not state.layer then return end
	if not ns.Explore:UpdateSteps(state.steps) then return end
	drawExplored(state.map, state.layer)
	drawMarkers(state.layer)
	selectStep(state.selected and not state.selected.done and state.selected or nil)
end

----------------------------------------------------------------------
-- zones
----------------------------------------------------------------------

local function sortedZones(zones)
	local list = {}
	for _, zone in pairs(zones) do list[#list + 1] = zone end
	-- zones with something left to explore first, then alphabetical
	table.sort(list, function(a, b)
		if (a.open > 0) ~= (b.open > 0) then return a.open > 0 end
		return a.name < b.name
	end)
	return list
end

function MapView:OpenZone(map, zones)
	zones = zones or ns.Explore:ZoneIndex()
	local zone = zones[map]
	state.zones = zones
	if zone then
		self:Open(map, zone.steps, nil, zone.title)
	else
		self:Open(map, {}, nil, "")
	end
end

-- open on the zone you're in; if that one has nothing to explore, the first
-- zone that still has open steps
function MapView:OpenHere()
	local zones = ns.Explore:ZoneIndex()
	local map = ns.Explore:CurrentZone()
	if not map or not zones[map] then
		local first = sortedZones(zones)[1]
		map = first and first.map or map
	end
	if not map then
		ns.Print(L.MAP_NO_ZONE)
		return
	end
	self:OpenZone(map, zones)
end

function MapView:ZoneMenu(owner)
	if not MenuUtil then return end
	state.zones = ns.Explore:ZoneIndex()
	local here = ns.Explore:CurrentZone()

	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:SetScrollMode(500) -- more than 40 zones don't fit on every screen
		root:CreateTitle(L.MAP_ZONES)
		for _, zone in ipairs(sortedZones(state.zones)) do
			local label = zone.name
			if zone.open > 0 then
				label = label .. "  |cff6fb3a2" .. L.MAP_OPEN_COUNT:format(zone.open) .. "|r"
			else
				label = label .. "  |cff86837e" .. L.MAP_DONE_SHORT .. "|r"
			end
			if zone.map == here then label = label .. "  |cffb8975a" .. L.MAP_HERE .. "|r" end
			root:CreateRadio(label,
				function(map) return map == state.map end,
				function(map) MapView:OpenZone(map, state.zones) end,
				zone.map)
		end
	end)
end

local _, ns = ...
local L = ns.L

-- Blizzard doesn't tell addons where an unexplored area is, only the ones you
-- already found. So we learn it ourselves: while you walk around, every sub
-- zone gets a few position samples, averaged into one point. Stored per
-- account, so whatever your main has seen becomes a waypoint for your alts.

local Explore = {}
ns.Explore = Explore

local SAMPLE_EVERY = 4
local MAX_SAMPLES = 8

local current -- { map, name, x, y, n }
local ticker

local function norm(name)
	return name and name:lower():gsub("%s+", " ") or ""
end

local function playerSpot()
	if IsInInstance() then return end
	local map = C_Map.GetBestMapForUnit("player")
	if not map then return end
	local pos = C_Map.GetPlayerMapPosition(map, "player")
	if not pos then return end
	local x, y = pos:GetXY()
	if not x or x <= 0 or y <= 0 then return end
	return map, x, y
end

local function save()
	if not current or current.n == 0 then return end
	local places = ns.db.places
	places[current.map] = places[current.map] or {}
	local old = places[current.map][current.key]
	-- keep more samples than we had before, otherwise leave it alone
	if not old or (old.n or 0) < current.n then
		places[current.map][current.key] = {
			name = current.name,
			x = math.floor(current.x / current.n * 1000 + 0.5) / 1000,
			y = math.floor(current.y / current.n * 1000 + 0.5) / 1000,
			n = current.n,
		}
	end
end

local function sample()
	if not current or current.n >= MAX_SAMPLES then return end
	local map, x, y = playerSpot()
	if not map or map ~= current.map then return end
	current.x, current.y, current.n = current.x + x, current.y + y, current.n + 1
	save()
end

function Explore:OnZoneChanged()
	local name = GetSubZoneText()
	if not name or name == "" then
		current = nil
		return
	end
	local map = playerSpot()
	if not map then return end

	local key = norm(name)
	if current and current.key == key and current.map == map then return end
	current = { map = map, name = name, key = key, x = 0, y = 0, n = 0 }
	sample()

	if not ticker then
		ticker = C_Timer.NewTicker(SAMPLE_EVERY, sample)
	end
end

-- where did we see a place with this name? (criteria names are the area names)
function Explore:Find(name)
	local key = norm(name)
	for map, list in pairs(ns.db.places) do
		local p = list[key]
		if p then return map, p.x, p.y end
	end
end

-- area names in the client's language -> spot from the shipped game data
local areaIndex
local function areaByName(name)
	local data = ns.ExploreData
	if not data or not C_Map.GetAreaInfo then return end
	if not areaIndex then
		areaIndex = {}
		for areaID, spot in pairs(data.areas) do
			local areaName = C_Map.GetAreaInfo(areaID)
			if areaName and areaName ~= "" then
				areaIndex[norm(areaName)] = areaIndex[norm(areaName)] or spot
			end
		end
	end
	return areaIndex[norm(name)]
end

-- Best known spot for a challenge step:
-- 1. the map piece the step uncovers (exact, from the game data)
-- 2. an area with the same name (game data again, works for any language)
-- 3. what we learned ourselves while walking around
function Explore:Spot(assetID, name)
	local data = ns.ExploreData
	local spot = data and assetID and data.overlays[assetID]
	spot = spot or areaByName(name)
	if spot then return spot[1], spot[2], spot[3] end
	return self:Find(name)
end

-- the zone a challenge is about, by looking for a zone name in its title
local zoneCache
local function zones()
	if zoneCache then return zoneCache end
	zoneCache = {}
	local root = C_Map.GetFallbackWorldMapID and C_Map.GetFallbackWorldMapID()
	for _, info in ipairs(root and C_Map.GetMapChildrenInfo(root, Enum.UIMapType.Zone, true) or {}) do
		zoneCache[#zoneCache + 1] = info
	end
	-- longest names first, so "Northern Barrens" wins over "Barrens"
	table.sort(zoneCache, function(a, b) return #a.name > #b.name end)
	return zoneCache
end

function Explore:ZoneFor(challengeName, description)
	local haystack = norm((challengeName or "") .. " " .. (description or ""))
	for _, info in ipairs(zones()) do
		if haystack:find(norm(info.name), 1, true) then return info.mapID end
	end
end

function Explore:SetWaypoint(map, x, y, title)
	if TomTom and TomTom.AddWaypoint then
		TomTom:AddWaypoint(map, x, y, { title = title, from = "LegacyPilot" })
		return true
	end
	if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(map) then
		return false
	end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
	if C_SuperTrack then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
	ns.Print(L.WAYPOINT_SET:format(title))
	return true
end

function Explore:OpenMap(map)
	if not map then return end
	if OpenWorldMap then
		OpenWorldMap(map)
	elseif WorldMapFrame then
		ShowUIPanel(WorldMapFrame)
		WorldMapFrame:SetMapID(map)
	end
end

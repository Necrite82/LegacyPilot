local _, ns = ...

local Data = {}
ns.Data = Data

-- Same IDs Blizzard_LegacySystem uses. Fallbacks are the 1.60.1 values in case the table moves.
local consts = Constants and Constants.LegacyConsts or {}
local FACTION  = consts.LEGACY_REWARD_TRACK_FACTION_ID or 2802
local CURRENCY = consts.LEGACY_POINTS_TRAIT_CURRENCY_ID or 4225
local TREE     = consts.LEGACY_TREE_PROFESSIONS_ID or 1187

Data.CURRENCY = CURRENCY

local function classCategory(classFile)
	return consts["LEGACY_DEFAULT_CATEGORY_" .. (classFile or "")]
end

function Data:IsUnlocked()
	return (C_MajorFactions.GetCurrentRenownLevel(FACTION) or 0) > 0
end

-- Account side: the renown level on the reward track is the number of
-- points earned so far, the trait currency max is what's obtainable right now.
function Data:GetAccountPoints()
	local earned = C_MajorFactions.GetCurrentRenownLevel(FACTION) or 0
	local total = C_Traits.GetMaxAvailableTraitCurrency(CURRENCY, false) or 0
	return earned, total
end

function Data:GetCharacterPoints()
	local configID = C_Traits.GetConfigIDByTreeID(TREE)
	if not configID then return end

	-- true: points that are only planned in Blizzard's window don't count until they are confirmed
	local info = C_Traits.GetTreeCurrencyInfo(configID, TREE, true)
	info = info and info[1]
	if not info then return end

	return info.spent or 0, info.quantity or 0, info.maxQuantity or 0
end

-- How the character's points are split over the three trees (for the tooltip).
local TREES = {
	{ id = consts.LEGACY_TREE_PROFESSIONS_ID or 1187, name = "LEGACY_TREE_PROFESSIONS" },
	{ id = consts.LEGACY_TREE_ADVENTURE_ID or 1188, name = "LEGACY_TREE_ADVENTURE" },
	{ id = consts.LEGACY_TREE_PROGRESSION_ID or 1189, name = "LEGACY_TREE_PROGRESSION" },
}

function Data:GetTreeSpending()
	local list = {}
	for _, tree in ipairs(TREES) do
		local configID = C_Traits.GetConfigIDByTreeID(tree.id)
		local info = configID and C_Traits.GetTreeCurrencyInfo(configID, tree.id, true)
		info = info and info[1]
		list[#list + 1] = { name = _G[tree.name] or tree.name, spent = info and info.spentInTree or 0 }
	end
	return list
end

local asked = {}
local function rewardName(reward)
	if reward.name then return reward.name end
	if reward.itemID then
		local name = C_Item.GetItemNameByID(reward.itemID)
		if not name and not asked[reward.itemID] and Item and Item.CreateFromItemID then
			-- the client has not seen this item yet: show its name once it is there
			asked[reward.itemID] = true
			Item:CreateFromItemID(reward.itemID):ContinueOnItemLoad(function() ns:QueueRefresh() end)
		end
		return name
	end
	if reward.mountID and C_MountJournal then
		return (C_MountJournal.GetMountInfoByID(reward.mountID))
	end
end

function Data:GetNextReward()
	local current = C_MajorFactions.GetCurrentRenownLevel(FACTION) or 0
	for _, level in ipairs(C_MajorFactions.GetRenownLevels(FACTION) or {}) do
		if level.level > current then
			local rewards = C_MajorFactions.GetRenownRewardsForLevel(FACTION, level.level) or {}
			local first = rewards[1]
			if first then
				return level.level, rewardName(first) or "?", first.icon
			end
		end
	end
end

-- All rewards on the track, for the milestone icons in the header.
function Data:GetRewards()
	local current = C_MajorFactions.GetCurrentRenownLevel(FACTION) or 0
	local list = {}
	for _, level in ipairs(C_MajorFactions.GetRenownLevels(FACTION) or {}) do
		local first = (C_MajorFactions.GetRenownRewardsForLevel(FACTION, level.level) or {})[1]
		if first then
			list[#list + 1] = {
				level = level.level,
				milestone = level.isMilestone or level.isCapstone,
				name = rewardName(first) or "?",
				icon = first.icon,
				itemID = first.itemID,
				mountID = first.mountID,
				spellID = first.spellID,
				description = first.description,
				reached = current >= level.level,
			}
		end
	end

	-- if Blizzard ever puts something on every single level, only show the big ones
	if #list > 6 then
		local big = {}
		for _, r in ipairs(list) do
			if r.milestone then big[#big + 1] = r end
		end
		if #big > 0 then list = big end
	end

	return list, current
end

-- quest lines with several ways to finish, one is enough: "0/18" would say nothing
local ONE_OF_MANY = { [62054] = true, [64014] = true }

local function getProgress(id)
	if ONE_OF_MANY[id] then return end
	local count = GetAchievementNumCriteria(id) or 0
	if count == 0 then return end

	if count == 1 then
		local _, _, _, have, need = GetAchievementCriteriaInfo(id, 1)
		if need and need > 1 then
			return have or 0, need
		end
		return
	end

	local done = 0
	for i = 1, count do
		local _, _, completed = GetAchievementCriteriaInfo(id, i)
		if completed then done = done + 1 end
	end
	return done, count
end

-- One flat list of every challenge. Like the Legacy window we only count a
-- challenge as done when *this* character earned it - account-wide completions
-- get flagged so the alt view can show them separately.
function Data:GetChallenges()
	local list = {}

	for _, category in ipairs(GetCategoryList() or {}) do
		-- group = top level category (Professions, Exploration, ...), the
		-- subcategory only goes into the second line of the row
		local categoryName, parent = GetCategoryInfo(category)
		local group = categoryName
		while parent and parent ~= -1 do
			group, parent = GetCategoryInfo(parent)
		end
		local subName = group ~= categoryName and categoryName or nil

		for i = 1, (GetCategoryNumAchievements(category)) or 0 do
			local id, name, _, completed, _, _, _, description, _, icon, _, _, wasEarnedByMe = GetAchievementInfo(category, i)
			if id then
				local have, need = getProgress(id)
				list[#list + 1] = {
					id = id,
					name = name,
					description = description,
					icon = icon,
					group = group or "?",
					category = subName,
					points = C_Traits.GetTraitCurrencyForAchievement(CURRENCY, id) or 0,
					done = completed and wasEarnedByMe,
					elsewhere = completed and not wasEarnedByMe,
					have = have,
					need = need,
				}
			end
		end
	end

	table.sort(list, function(a, b)
		if a.points ~= b.points then return a.points > b.points end
		return a.name < b.name
	end)

	return list
end

-- The open challenge you're closest to finishing; if nothing has progress
-- yet, simply the one worth the most points.
function Data:NextStep(open)
	-- standing in a zone with unexplored areas? that's the obvious next thing
	local here = ns.Explore:CurrentZone()
	local zone = here and ns.Explore:ZoneIndex()[here]
	if zone and zone.open > 0 then
		for _, c in ipairs(open) do
			if c.name == zone.title then
				local card = {}
				for k, v in pairs(c) do card[k] = v end
				card.kind = "next"
				card.zone = zone
				return card
			end
		end
	end

	local best, bestScore
	for _, c in ipairs(open) do
		local ratio = (c.need and c.need > 0) and (c.have / c.need) or 0
		if ratio < 1 then
			local score = ratio * 100 + c.points
			if not bestScore or score > bestScore then best, bestScore = c, score end
		end
	end
	if not best then return end
	local card = {}
	for k, v in pairs(best) do card[k] = v end
	card.kind = "next"
	return card
end

-- just the open ones, for the tracker and the minimap tooltip
function Data:GetOpen()
	local open = {}
	for _, c in ipairs(self:GetChallenges()) do
		if not c.done then open[#open + 1] = c end
	end
	return open
end

local function classProgress(classFile)
	local category = classCategory(classFile)
	if not category then return 0, 0 end

	local total, done = GetCategoryNumAchievements(category) or 0, 0
	for i = 1, total do
		local _, _, _, completed, _, _, _, _, _, _, _, _, wasEarnedByMe = GetAchievementInfo(category, i)
		if completed and wasEarnedByMe then done = done + 1 end
	end
	return done, total
end

-- Characters in Forever have a surname: UnitName gives it as the second value,
-- messages from the guild come with "First Last".
local separators = Constants and Constants.CharacterNameSeparatorConsts
local SEPARATOR = separators and separators.CHARACTERNAME_SURNAME_SEPARATOR or " "

function Data:PlayerName()
	local name, surname = UnitName("player")
	if name and surname and surname ~= "" then return name .. SEPARATOR .. surname, name end
	return name, name
end

-- Called on login and whenever something changes. This is what fills the
-- "Characters" tab, so every alt needs to log in once to show up there.
function Data:Snapshot()
	local db = ns.db
	local name, first = self:PlayerName()
	local realm = GetNormalizedRealmName()
	if not db or not name or not realm then return end

	local _, classFile = UnitClass("player")
	local spent, free, max = self:GetCharacterPoints()
	local classDone, classTotal = classProgress(classFile)

	-- Forever has no realms, GetNormalizedRealmName() comes back empty there
	local key = realm ~= "" and (name .. "-" .. realm) or name
	if first ~= name then
		-- up to 2.0.2 the surname was missing
		local old = realm ~= "" and (first .. "-" .. realm) or first
		if db.chars[old] and db.chars[old].class == classFile then
			db.chars[key] = db.chars[key] or db.chars[old]
			db.chars[old] = nil
		end
	end
	local entry = db.chars[key] or {}
	entry.name = name
	entry.class = classFile
	entry.level = UnitLevel("player")
	entry.spent, entry.free, entry.max = spent or 0, free or 0, max or 0
	entry.classDone, entry.classTotal = classDone, classTotal
	entry.seen = time()
	entry.week = ns.Week:Snapshot()
	db.chars[key] = entry

	db.earned, db.total = self:GetAccountPoints()
	ns.playerKey = key
end

local _, ns = ...
local L = ns.L

local sendChat = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
local lastSent = 0

function ns:Announce(id, alreadyEarned)
	if alreadyEarned or not self.db or not self.db.announce then return end
	if not IsInGuild() then return end
	-- addons can't talk in instances anymore, don't even try
	if IsInInstance() then return end

	local points = C_Traits.GetTraitCurrencyForAchievement(self.Data.CURRENCY, id) or 0
	if points <= 0 then return end

	-- a few challenges can complete at once (level 60 does that), one line is enough
	if GetTime() - lastSent < 10 then return end
	lastSent = GetTime()

	-- the reward track ticks up slightly after the achievement event, so wait a bit
	C_Timer.After(2, function()
		local link = GetAchievementLink(id)
		if not link then return end
		local earned, total = self.Data:GetAccountPoints()
		sendChat(L.ANNOUNCE_MSG:format(link, points, earned, total), "GUILD")
	end)
end

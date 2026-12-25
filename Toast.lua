local _, ns = ...
local L = ns.L

-- Small card that drops in when a challenge is done. Same look as the window:
-- ink, brass spine, one diamond. Several at once are shown one after another.

local INK    = { 0.059, 0.067, 0.075, 0.96 }
local BRASS  = { 0.722, 0.592, 0.353 }
local TEXT   = { 0.855, 0.831, 0.792 }
local MUTED  = { 0.525, 0.514, 0.494 }
local PATINA = { 0.435, 0.702, 0.635 }

local BODY_FONT  = "Fonts\\ARIALN.TTF"
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"

local TRACK_W = 152 -- 320 wide card minus the margins around the bar

local toast
local queue = {}
local showNext

local function fs(parent, size, color, font)
	local s = parent:CreateFontString(nil, "OVERLAY")
	s:SetFont(font or BODY_FONT, size, "")
	s:SetTextColor(color[1], color[2], color[3])
	s:SetJustifyH("LEFT")
	s:SetWordWrap(false)
	return s
end

local function solid(parent, color, alpha, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
	return t
end

local function build()
	toast = CreateFrame("Button", "LegacyPilotToast", UIParent)
	toast:SetSize(320, 74)
	toast:SetPoint("TOP", UIParent, "TOP", 0, -150)
	toast:SetFrameStrata("DIALOG")
	toast:Hide()

	local bg = solid(toast, INK, INK[4], "BACKGROUND")
	bg:SetAllPoints()
	for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
		local h = solid(toast, BRASS, 0.55)
		h:SetHeight(1)
		h:SetPoint(side[1]); h:SetPoint(side[2])
	end
	local right = solid(toast, BRASS, 0.55)
	right:SetWidth(1); right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT")
	local spine = solid(toast, BRASS, 0.9)
	spine:SetWidth(4); spine:SetPoint("TOPLEFT"); spine:SetPoint("BOTTOMLEFT")

	local mark = solid(toast, BRASS, 1, "OVERLAY")
	mark:SetSize(9, 9)
	mark:SetRotation(math.rad(45))
	mark:SetPoint("TOPLEFT", 18, -16)

	toast.label = fs(toast, 10, MUTED)
	toast.label:SetPoint("LEFT", mark, "RIGHT", 9, 0)
	toast.label:SetText(ns.Upper(L.TOAST_LABEL))

	toast.name = fs(toast, 14, TEXT)
	toast.name:SetPoint("TOPLEFT", 18, -30)
	toast.name:SetPoint("RIGHT", -64, 0)

	toast.points = fs(toast, 26, PATINA, TITLE_FONT)
	toast.points:SetPoint("RIGHT", -16, 4)
	toast.points:SetJustifyH("RIGHT")

	toast.track = solid(toast, MUTED, 0.3)
	toast.track:SetHeight(2)
	toast.track:SetPoint("BOTTOMLEFT", 18, 14)
	toast.track:SetPoint("BOTTOMRIGHT", -150, 14)
	toast.fill = solid(toast, PATINA, 1, "OVERLAY")
	toast.fill:SetHeight(2)
	toast.fill:SetPoint("LEFT", toast.track)

	toast.next = fs(toast, 10, MUTED)
	toast.next:SetPoint("LEFT", toast.track, "RIGHT", 8, 0)
	toast.next:SetPoint("RIGHT", -12, 0)

	-- drop in, stay, fade out
	local anim = toast:CreateAnimationGroup()
	local fadeIn = anim:CreateAnimation("Alpha")
	fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.25); fadeIn:SetOrder(1)
	local slide = anim:CreateAnimation("Translation")
	slide:SetOffset(0, -12); slide:SetDuration(0.25); slide:SetOrder(1)
	local fadeOut = anim:CreateAnimation("Alpha")
	fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(0.6)
	fadeOut:SetStartDelay(4.5); fadeOut:SetOrder(2)
	anim:SetScript("OnFinished", function()
		toast:Hide()
		showNext()
	end)
	toast.anim = anim

	toast:SetScript("OnClick", function()
		anim:Stop()
		toast:Hide()
		ns.UI:Open()
		showNext()
	end)
end

local function play()
	local kit = SOUNDKIT and (SOUNDKIT.UI_GARRISON_TOAST_MISSION_COMPLETE or SOUNDKIT.IG_QUEST_LIST_COMPLETE)
	if kit then pcall(PlaySound, kit) end
end

showNext = function()
	-- not over a fight: it would sit in the middle of the screen and catch clicks
	if InCombatLockdown and InCombatLockdown() then return end
	local item = table.remove(queue, 1)
	if not item then return end
	if not toast then build() end

	toast.name:SetText(item.name)
	toast.points:SetText("+" .. item.points)

	-- where this puts you on the reward track
	local level, rewardName = ns.Data:GetNextReward()
	local earned = ns.Data:GetAccountPoints()
	if level then
		toast.next:SetText(L.TOAST_NEXT:format(level - earned, rewardName))
		toast.fill:SetWidth(math.max(TRACK_W * math.min(earned / level, 1), 0.01))
	else
		toast.next:SetText(L.ALL_REWARDS)
		toast.fill:SetWidth(TRACK_W)
	end

	toast:SetAlpha(0)
	toast:Show()
	toast.anim:Play()
	play()
end

function ns:ShowToast(name, points)
	if ns.db and ns.db.toast == false then return end
	queue[#queue + 1] = { name = name, points = points }
	if not (toast and toast:IsShown()) then showNext() end
end

function ns:ToastAfterCombat()
	if #queue == 0 then return end
	C_Timer.After(1, function()
		if not (toast and toast:IsShown()) then showNext() end
	end)
end

function ns:OnChallengeEarned(id)
	local points = C_Traits.GetTraitCurrencyForAchievement(ns.Data.CURRENCY, id) or 0
	if points <= 0 then return end
	local _, name = GetAchievementInfo(id)
	-- reward track updates a moment after the event
	C_Timer.After(1.5, function() ns:ShowToast(name or "?", points) end)
end

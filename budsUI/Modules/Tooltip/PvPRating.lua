local K, C, L, _ = select(2, ...):unpack()

local _G = _G
local format = string.format
local pairs, tonumber = pairs, tonumber
local select = select
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local AchievementFrame = AchievementFrame
local UnitIsPlayer = UnitIsPlayer
local GetUnit = GetUnit
local ClearAchievementComparisonUnit = ClearAchievementComparisonUnit
local GetComparisonAchievementPoints = GetComparisonAchievementPoints
local GetComparisonStatistic = GetComparisonStatistic
local GetAchievementInfo = GetAchievementInfo

-- Arena function(ArenaExp by Fernir)
local active = false
local tooltip = _G["GameTooltip"]
local statistic = {
	370, -- Highest 2 man personal rating
	595, -- Highest 3 man personal rating
	596, -- Highest 5 man personal rating
}

local gradient = function(val, low, high)
	local percent, r, g
	if high > low then
		percent = val / (high - low)
	else
		percent = 1 - val / (low - high)
	end
	if percent > 1 then percent = 1 end
	if percent < 0 then percent = 0 end
	if percent < 0.5 then
		r, g = 1, 2 * percent
	else
		r, g = (1 - percent) * 2, 1
	end
	return format("|cff%02x%02x%02x%s|r", r * 255, g * 255, 0, val)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, ...)
	if event == "ADDON_LOADED" then
		if ... then
			frame:UnregisterEvent("ADDON_LOADED")
			tooltip:HookScript("OnTooltipSetUnit", function()
				if C.Tooltip.Enable ~= true or C.Tooltip.ArenaExperience ~= true then return end
				if InCombatLockdown() or (AchievementFrame and AchievementFrame:IsShown()) then return end

				local _, unit = tooltip:GetUnit()
				if not unit or not UnitIsPlayer(unit) then return end

				if _G.GearScore then
					_G.GearScore:UnregisterEvent("INSPECT_ACHIEVEMENT_READY")
				end

				frame.unit = unit
				ClearAchievementComparisonUnit()
				frame:RegisterEvent("INSPECT_ACHIEVEMENT_READY")
				SetAchievementComparisonUnit(unit)
			end)

			tooltip:HookScript("OnTooltipCleared", function()
				if frame:IsEventRegistered("INSPECT_ACHIEVEMENT_READY") then
					frame:UnregisterEvent("INSPECT_ACHIEVEMENT_READY")
					ClearAchievementComparisonUnit()
				end
				if _G.GearScore then
					_G.GearScore:RegisterEvent("INSPECT_ACHIEVEMENT_READY")
				end
				active = false
			end)
		end
	elseif event == "INSPECT_ACHIEVEMENT_READY" then
		if C.Tooltip.Enable ~= true or not GetComparisonAchievementPoints() then return end

		active = false
		for _, Achievement in pairs(statistic) do
			local rating = tonumber(GetComparisonStatistic(Achievement))
			if rating and rating > 0 then
				tooltip:AddDoubleLine(select(2, GetAchievementInfo(Achievement)), gradient(rating, 0, 100))
				active = true
			end
		end

		if active then tooltip:Show() end

		if _G.GearScore then
			_G.GearScore:RegisterEvent("INSPECT_ACHIEVEMENT_READY")
		end

		frame:UnregisterEvent("INSPECT_ACHIEVEMENT_READY")
		ClearAchievementComparisonUnit()
	end
end)
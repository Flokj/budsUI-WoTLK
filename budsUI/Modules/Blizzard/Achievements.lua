local K, C, L, _ = select(2, ...):unpack()

local unpack = unpack
local CreateFrame, UIParent = CreateFrame, UIParent

-- Based on AchievementMover
local AchievementAnchor = CreateFrame("Frame", "AchievementAnchor", UIParent)
AchievementAnchor:SetSize(DungeonCompletionAlertFrame1:GetWidth() - 36, DungeonCompletionAlertFrame1:GetHeight() - 4)
AchievementAnchor:SetPoint(unpack(C.Position.Achievements))

-- Achievement frame
local function Reanchor()
	local one, two, lfg = AchievementAlertFrame1, AchievementAlertFrame2, DungeonCompletionAlertFrame1
	if one then
		one:ClearAllPoints()
		one:SetPoint("TOP", AchievementAnchor, "TOP", 0, -20)
	end
	if two then
		two:ClearAllPoints()
		two:SetPoint("TOP", one, "BOTTOM", 0, -10)
	end
	if lfg:IsShown() then
		lfg:ClearAllPoints()
		if one then
			if two then
				lfg:SetPoint("TOP", two, "BOTTOM", 0, -10)
			else
				lfg:SetPoint("TOP", one, "BOTTOM", 0, -10)
			end
		else
			lfg:SetPoint("TOP", UIParent, "TOP", 0, -20)
		end
	end
end

local originalFixAnchors = AlertFrame_FixAnchors
local function ApplyAchievements()
	if C.Blizzard.MoveAchievements == true then
		AlertFrame_FixAnchors = Reanchor
	else
		AlertFrame_FixAnchors = originalFixAnchors
		if originalFixAnchors then pcall(originalFixAnchors) end
	end
end
K.AchievementsMove_Apply = ApplyAchievements
if K.RegisterConfigLive then
	K.RegisterConfigLive("Blizzard", function()
		if K.AchievementsMove_Apply then K.AchievementsMove_Apply() end
	end, { options = { MoveAchievements = true } })
end

local achframe = CreateFrame("Frame", nil, UIParent)
achframe:RegisterEvent("VARIABLES_LOADED")
achframe:SetScript("OnEvent", function()
	ApplyAchievements()
end)
local K, C, L, _ = select(2, ...):unpack()
if C.Chat.Enable ~= true then return end

local function Apply()
	if C.Chat.Enable ~= true then return end
	if InCombatLockdown and InCombatLockdown() then return false end
	if K.ChatApplySize then K.ChatApplySize() end
	if K.ChatApplySticky then K.ChatApplySticky() end
	if K.ChatApplyFading then K.ChatApplyFading() end
	if K.ChatApplyEditBoxPosition then K.ChatApplyEditBoxPosition() end
	if K.ChatApplyHideTextures then K.ChatApplyHideTextures() end
	if K.ChatApplyFonts then K.ChatApplyFonts() end
	if K.ChatApplyTabs then K.ChatApplyTabs() end
	if K.ChatApplySocial then K.ChatApplySocial() end
	if K.ChatApplyBar then K.ChatApplyBar() end
	if K.ChatApplyCombatLog then K.ChatApplyCombatLog() end
	if K.ChatApplyScrollButtons then K.ChatApplyScrollButtons() end
	if K.ChatApplyFilterGlobals then K.ChatApplyFilterGlobals() end
	if K.BubbleRelayout then K.BubbleRelayout() end
	return true
end
K.ChatRefresh = Apply

local pending = false
local listener = CreateFrame("Frame")
listener:RegisterEvent("PLAYER_REGEN_ENABLED")
listener:SetScript("OnEvent", function()
	if pending and not InCombatLockdown() then
		pending = false
		Apply()
	end
end)

if K.OnConfigChange then
	K.OnConfigChange("Chat", function(group, option)
		if option == "Enable" or option == "CombatLog" then return false end
		if K.ScheduleConfigApply then
			K.ScheduleConfigApply("ChatConfig", 0.1, function()
				if InCombatLockdown() then
					pending = true
				else
					Apply()
				end
			end)
		end
		return true
	end)
end

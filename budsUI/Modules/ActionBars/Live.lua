local K, C, L, _ = select(2, ...):unpack()
if C.ActionBar.Enable ~= true then return end

local function Apply(option)
	if C.ActionBar.Enable ~= true then return end
	if InCombatLockdown and InCombatLockdown() then return false end
	if K.ActionBarApplyAnchors then K.ActionBarApplyAnchors() end
	if K.ActionBarLayoutBar1 then K.ActionBarLayoutBar1() end
	if K.ActionBarLayoutBar2 then K.ActionBarLayoutBar2() end
	if K.ActionBarLayoutBar3 then K.ActionBarLayoutBar3() end
	if K.ActionBarLayoutBar4 then K.ActionBarLayoutBar4() end
	if K.ActionBarLayoutBar5 then K.ActionBarLayoutBar5() end
	if K.ActionBarLayoutPet then K.ActionBarLayoutPet(true) end
	if K.ActionBarLayoutStance then K.ActionBarLayoutStance(true) end
	if K.ActionBarLayoutTotem then K.ActionBarLayoutTotem() end
	if K.ActionBarRestyle then K.ActionBarRestyle() end
	if K.ActionBarApplyGrid then K.ActionBarApplyGrid() end
	if K.ActionBarApplyVehicle then K.ActionBarApplyVehicle() end
	if K.ActionBarRefreshRange then K.ActionBarRefreshRange() end
	if K.ActionBarRelabel and (option == "Hotkey" or option == "Macro") then
		K.ActionBarRelabel()
	end
	return true
end
K.ActionBarRefresh = Apply

local pending = false
local pendingOption
local listener = CreateFrame("Frame")
listener:RegisterEvent("PLAYER_REGEN_ENABLED")
listener:SetScript("OnEvent", function()
	if pending and not InCombatLockdown() then
		pending = false
		Apply(pendingOption)
	end
end)

if K.OnConfigChange then
	K.OnConfigChange("ActionBar", function(group, option)
		if option == "Enable" then return false end
		if K.ScheduleConfigApply then
			K.ScheduleConfigApply("ActionBarConfig", 0.1, function()
				if InCombatLockdown() then
					pending = true
					pendingOption = option
				else
					Apply(option)
				end
			end)
		end
		return true
	end)
end

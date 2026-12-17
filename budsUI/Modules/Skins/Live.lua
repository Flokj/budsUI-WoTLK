local K, C, L, _ = select(2, ...):unpack()

local pending = false

local function ApplyAll()
	if InCombatLockdown and InCombatLockdown() then
		pending = true
		return
	end
	if K.CharacterStats_Apply then K.CharacterStats_Apply(C.Skins.CharacterStats == true) end
	if K.WorldMap_Apply then K.WorldMap_Apply(C.Skins.WorldMap == true) end
	if K.WorldMap_ApplyScale then K.WorldMap_ApplyScale() end
	if K.MinimapButtons_Apply then K.MinimapButtons_Apply() end
	if K.BubbleRelayout then K.BubbleRelayout() end
end

local listener = CreateFrame("Frame")
listener:RegisterEvent("PLAYER_REGEN_ENABLED")
listener:SetScript("OnEvent", function()
	if pending then
		pending = false
		ApplyAll()
	end
end)

local ADDON_SKINS = { DBM = true, Skada = true, Recount = true, WeakAuras = true, Spy = true, CLCRet = true }

if K.OnConfigChange then
	K.OnConfigChange("Skins", function(group, option, key, value)
		if ADDON_SKINS[option] then return false end
		if K.ScheduleConfigApply then
			K.ScheduleConfigApply("SkinsConfig", 0.05, function()
				ApplyAll()
			end)
		else
			ApplyAll()
		end
		return true
	end)
end

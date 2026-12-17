local K, C, L = select(2, ...):unpack()

local function Init()

-- Cache Sap spell name for robust catching of all ranks/custom variations
local sapSpellName = K.GetSpellInfo(6770)

local SaySapped = CreateFrame("Frame")
local playerGUID = UnitGUID("player")

SaySapped:SetScript("OnEvent", function(self, event, ...)
	if C.Announcements.SaySapped ~= true then return end
	local _, subEvent, _, sourceName, _, destGUID, destName, destFlags, spellID, spellName = ...

	-- Short-circuit evaluation: Check target identity and event type first
	if (destGUID == playerGUID) and (subEvent == "SPELL_AURA_APPLIED" or subEvent == "SPELL_AURA_REFRESH") then
		-- Check both common IDs and the localized name to catch custom Ascension modifications
		if spellID == 51724 or spellID == 11297 or spellID == 2070 or spellID == 6770 or (spellName and spellName == sapSpellName) then
			SendChatMessage(L_ANNOUNCE_SAPPED or "Sapped", "SAY")
			K.Print((L_ANNOUNCE_SAPPED_BY or "Sapped by: ")..(sourceName or "(unknown)"))
		end
	end
end)
local function ApplySaySapped()
	if C.Announcements.SaySapped == true then
		SaySapped:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	else
		SaySapped:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	end
end
ApplySaySapped()
if K.RegisterConfigLive then
	K.RegisterConfigLive("Announcements", ApplySaySapped, { immediate = true })
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

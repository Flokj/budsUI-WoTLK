local K, C, L, _ = select(2, ...):unpack()

local function Init()

local _G = _G
local CreateFrame = CreateFrame

-- Disenchant confirmation(tekKrush by Tekkub)
local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(self, event, id)
	if C.Loot.ConfirmDisenchant ~= true then return end
	for i = 1, STATICPOPUP_NUMDIALOGS do
		local frame = _G["StaticPopup"..i]
		if (frame.which == "CONFIRM_LOOT_ROLL" or frame.which == "LOOT_BIND") and frame:IsVisible() then StaticPopup_OnClick(frame, 1) end
	end
end)
local EVENTS = { "CONFIRM_DISENCHANT_ROLL", "CONFIRM_LOOT_ROLL", "LOOT_BIND_CONFIRM" }
local function ApplyAutoConfirm()
	if C.Loot.ConfirmDisenchant == true then
		for i = 1, #EVENTS do frame:RegisterEvent(EVENTS[i]) end
	else
		for i = 1, #EVENTS do frame:UnregisterEvent(EVENTS[i]) end
	end
end
ApplyAutoConfirm()
if K.RegisterConfigLive then
	K.RegisterConfigLive("Loot", ApplyAutoConfirm, { immediate = true, options = { ConfirmDisenchant = true } })
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

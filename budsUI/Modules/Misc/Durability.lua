local K, C, L = select(2, ...):unpack()

local function Init()

local Durability = CreateFrame("Frame")
local TimerTracker = TimerTracker
local DurabilityFrame = DurabilityFrame

function Durability:OnShow()
	if C.Misc.DurabilityWarning ~= true then return end
	Durability.Warning:Show()
end

function Durability:OnHide()
	Durability.Warning:Hide()
end

Durability:FontString("Warning", C.Media.Font, 18, "THINOUTLINE")
Durability.Warning:SetPoint("TOP", UIParent, "TOP", 0, -8)
Durability.Warning:SetText(L_MISC_REPAIR)
Durability.Warning:SetTextColor(1, 0, 0)
Durability.Warning:Hide()

DurabilityFrame:SetAlpha(0)
DurabilityFrame:Hide()
DurabilityFrame:HookScript("OnShow", Durability.OnShow)
DurabilityFrame:HookScript("OnHide", Durability.OnHide)

local function ApplyDurability()
	if C.Misc.DurabilityWarning == true then
		DurabilityFrame:SetAlpha(0)
		if DurabilityFrame:IsShown() then
			DurabilityFrame:Hide()
		end
	else
		Durability.Warning:Hide()
		DurabilityFrame:SetAlpha(1)
	end
end
K.Durability_Apply = ApplyDurability
ApplyDurability()
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

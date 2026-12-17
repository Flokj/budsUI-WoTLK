local K, C, L, _ = select(2, ...):unpack()

local function Init()

local IsInInstance = IsInInstance
local CreateFrame = CreateFrame

-- Auto enables combat log text file in raid instances(EasyLogger by Sildor)
local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function()
	if C.Automation.LoggingCombat ~= true then return end
	local _, instanceType = IsInInstance()
	if instanceType and instanceType == "raid" then
		if not LoggingCombat() then
			LoggingCombat(1)
			K.Print("|cffffe02e"..COMBATLOGENABLED.."|r")
		end
	else
		if LoggingCombat() then
			LoggingCombat(0)
			K.Print("|cffffe02e"..COMBATLOGDISABLED.."|r")
		end
	end
end)
local function ApplyLoggingCombat()
	if C.Automation.LoggingCombat == true then
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	else
		frame:UnregisterEvent("PLAYER_ENTERING_WORLD")
	end
end
ApplyLoggingCombat()
if K.RegisterConfigLive then
	K.RegisterConfigLive("Automation", ApplyLoggingCombat, { immediate = true, options = { LoggingCombat = true } })
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

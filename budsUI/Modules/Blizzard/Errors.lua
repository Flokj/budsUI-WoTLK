local K, C, L, _ = select(2, ...):unpack()

-- Clear UIErrorsFrame(module from Kousei by Haste)

local errorFrame = CreateFrame("Frame")
errorFrame:SetScript("OnEvent", function(self, event, text)
	if C.Error.White == true and C.Error.Black == false then
		if K.White_List and K.White_List[text] then
			UIErrorsFrame:AddMessage(text, 1, 0, 0)
		else
			L_INFO_ERRORS = text
		end
	elseif C.Error.Black == true and C.Error.White == false then
		if K.Black_List and K.Black_List[text] then
			L_INFO_ERRORS = text
		else
			UIErrorsFrame:AddMessage(text, 1, 0, 0)
		end
	elseif C.Error.White ~= true and C.Error.Black ~= true then
		UIErrorsFrame:AddMessage(text, 1, 0, 0)
	end
end)

local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatFrame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		if C.Error.Combat == true then UIErrorsFrame:Hide() end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if C.Error.Combat == true then UIErrorsFrame:Show() end
	end
end)

local filterActive = false
local function ApplyErrorFilter()
	local active = C.Error.White == true or C.Error.Black == true
	if active and not filterActive then
		filterActive = true
		UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
		errorFrame:RegisterEvent("UI_ERROR_MESSAGE")
	elseif not active and filterActive then
		filterActive = false
		errorFrame:UnregisterEvent("UI_ERROR_MESSAGE")
		UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
	end
	if C.Error.Combat == true and InCombatLockdown and InCombatLockdown() then
		UIErrorsFrame:Hide()
	else
		UIErrorsFrame:Show()
	end
end
K.Error_ApplyLive = ApplyErrorFilter

SlashCmdList.ERROR = function()
	UIErrorsFrame:AddMessage(L_INFO_ERRORS, 1, 0, 0)
end
SLASH_ERROR1 = "/error"

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	ApplyErrorFilter()
	if K.RegisterConfigLive then
		K.RegisterConfigLive("Error", function(option)
			if K.Error_ApplyLive then K.Error_ApplyLive() end
		end)
	end
end)

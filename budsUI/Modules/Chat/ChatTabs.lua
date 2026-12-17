local K, C, L, _ = select(2, ...):unpack()
-- T9: Guard: return early if Chat module disabled

local function Init()
if C.Chat.Enable ~= true then return end

local _G = _G
local CreateFrame = CreateFrame

-- Based on Fane(by Haste)
local function ApplyTabAlphas()
	local none = C.Chat.TabsMouseover == true and 0 or 1
	CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = none
	CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA = none
	CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 1
	CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA = 1
	CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA = 1
	CHAT_FRAME_TAB_ALERTING_MOUSEOVER_ALPHA = 1
end
ApplyTabAlphas()

local Fane = CreateFrame("Frame")

local updateFS = function(self, inc, ...)
	local fstring = self:GetFontString()

	-- Font and font style for chat
	if C.Chat.TabsOutline == true then
		fstring:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
		fstring:SetShadowOffset(0, -0)
	else
		fstring:SetFont(C.Media.Font, C.Media.Font_Size)
		fstring:SetShadowOffset((K.Mult or 1), -(K.Mult or 1))
	end

	if (...) then
		fstring:SetTextColor(...)
	end
end

local OnEnter = function(self)
	local emphasis = _G["ChatFrame"..self:GetID().."TabFlash"]:IsShown()
	updateFS(self, emphasis, K.Color.r, K.Color.g, K.Color.b)
end

local OnLeave = function(self)
	local r, g, b
	local id = self:GetID()
	local emphasis = _G["ChatFrame"..id.."TabFlash"]:IsShown()

	if _G["ChatFrame"..id] == SELECTED_CHAT_FRAME then
		r, g, b = K.Color.r, K.Color.g, K.Color.b
	elseif emphasis then
		r, g, b = 1, 0, 0
	else
		r, g, b = 1, 1, 1
	end

	updateFS(self, emphasis, r, g, b)
end

local faneifyTab = function(frame, sel)
	local i = frame:GetID()

	if not frame.Fane then
		if frame.leftSelectedTexture then frame.leftSelectedTexture:SetAlpha(0) end
		if frame.middleSelectedTexture then frame.middleSelectedTexture:SetAlpha(0) end
		if frame.rightSelectedTexture then frame.rightSelectedTexture:SetAlpha(0) end
		if frame.leftHighlightTexture then frame.leftHighlightTexture:SetTexture(nil) end
		if frame.middleHighlightTexture then frame.middleHighlightTexture:SetTexture(nil) end
		if frame.rightHighlightTexture then frame.rightHighlightTexture:SetTexture(nil) end

		frame:HookScript("OnEnter", OnEnter)
		frame:HookScript("OnLeave", OnLeave)
		frame.Fane = true
	end

	-- We can't trust sel
	if i == SELECTED_CHAT_FRAME:GetID() then
		updateFS(frame, nil, K.Color.r, K.Color.g, K.Color.b)
	else
		updateFS(frame, nil, 1, 1, 1)
	end
end

hooksecurefunc("FCF_StartAlertFlash", function(frame)
	local tab = _G["ChatFrame"..frame:GetID().."Tab"]
	updateFS(tab, true, 1, 0, 0)
end)

hooksecurefunc("FCFTab_UpdateColors", faneifyTab)

for i = 1, NUM_CHAT_WINDOWS do
	faneifyTab(_G["ChatFrame"..i.."Tab"])
end

function K.ChatApplyTabs()
	ApplyTabAlphas()
	for i = 1, NUM_CHAT_WINDOWS do
		local tab = _G["ChatFrame"..i.."Tab"]
		if tab then faneifyTab(tab) end
		if FCFTab_UpdateAlpha and _G["ChatFrame"..i] then
			FCFTab_UpdateAlpha(_G["ChatFrame"..i])
		end
	end
end

-- T11: Explicit OnEvent dispatch script required for method-as-handler pattern
Fane:SetScript("OnEvent", function(self, event, ...)
	if self[event] then self[event](self, event, ...) end
end)

function Fane:ADDON_LOADED(event, addon)
	if addon == "Blizzard_CombatLog" then
		self:UnregisterEvent(event)
		self[event] = nil

		return CombatLogQuickButtonFrame_Custom:SetAlpha(0.4)
	end
end
Fane:RegisterEvent("ADDON_LOADED")
	-- Blizzard_CombatLog's ADDON_LOADED fired before PLAYER_LOGIN; fade its quick button.
	if IsAddOnLoaded("Blizzard_CombatLog") and CombatLogQuickButtonFrame_Custom then
		CombatLogQuickButtonFrame_Custom:SetAlpha(0.4)
	end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

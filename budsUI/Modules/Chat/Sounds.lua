local K, C, L, _ = select(2, ...):unpack()

local function Init()
if C.Chat.Enable ~= true then return end

local sub = string.sub
local CreateFrame = CreateFrame
local PlaySoundFile = PlaySoundFile

-- Play sound files system(by Tukz)
local SoundSys = CreateFrame("Frame")
SoundSys:RegisterEvent("CHAT_MSG_WHISPER")
SoundSys:RegisterEvent("CHAT_MSG_BN_WHISPER")
-- T22: SetScript (not HookScript) is correct for a freshly created frame with no prior handler
SoundSys:SetScript("OnEvent", function(self, event)
	if (event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_BN_WHISPER") and C.Chat.WhispSound == true then
		PlaySoundFile(C.Media.Whisp_Sound, "Master")
	end
end)
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

local K, C, L, _ = select(2, ...):unpack()

-- Helper to access per-character data from budsUIData
local function charData()
	if type(budsUIData) ~= "table" then budsUIData = {} end
	if type(budsUIData.CharacterData) ~= "table" then budsUIData.CharacterData = {} end
	local key = K.Realm .. "-" .. K.Name
	if type(budsUIData.CharacterData[key]) ~= "table" then budsUIData.CharacterData[key] = {} end
	return budsUIData.CharacterData[key]
end

local function autoInviteEnabled()
	return C.Automation.AutoInvite == true or charData().AutoInvite == true
end

local _G = _G
local format = string.format
local strmatch = strmatch
local strlower = strlower
local CreateFrame = CreateFrame
local GetNumPartyMembers = GetNumPartyMembers
local GetNumRaidMembers = GetNumRaidMembers
local GetNumGuildMembers = GetNumGuildMembers
local GetGuildRosterInfo = GetGuildRosterInfo
local AutoInvite = CreateFrame("Frame")
local InviteWhisper = CreateFrame("Frame")

local function CheckFriend(name)
	for i = 1, GetNumFriends() do
		if GetFriendInfo(i) == name then
			return true
		end
	end
	if IsInGuild() then
		for i = 1, GetNumGuildMembers() do
			if GetGuildRosterInfo(i) == name then
				return true
			end
		end
	end
end

-- Accept invites from guild members or friend list(by ALZA)
AutoInvite:RegisterEvent("PARTY_INVITE_REQUEST")
AutoInvite:SetScript("OnEvent", function(self, event, name)
	if not autoInviteEnabled() then return end
	if MiniMapLFGFrame:IsShown() then return end -- Prevent losing que inside LFD if someone invites you to group
	if GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 then return end
	if CheckFriend(name) then
		RaidNotice_AddMessage(RaidWarningFrame, L_INFO_INVITE..name, {r = 0.41, g = 0.8, b = 0.94}, 3)
		K.Print(format("|cffffff00"..L_INFO_INVITE..name..".|r"))
		AcceptGroup()
		for i = 1, STATICPOPUP_NUMDIALOGS do
			local frame = _G["StaticPopup"..i]
			if frame:IsVisible() and frame.which == "PARTY_INVITE" then
				frame.inviteAccepted = 1
				StaticPopup_Hide("PARTY_INVITE")
				return
			end
		end
	else
		SendWho(name)
	end
end)

-- Auto invite by whisper(by Tukz)
InviteWhisper:RegisterEvent("CHAT_MSG_WHISPER")
InviteWhisper:SetScript("OnEvent", function(self, event, msg, sender)
	local keyword = C.Misc.InviteKeyword or "inv"
	if (not UnitInParty("player") or UnitIsPartyLeader("player") or UnitIsRaidOfficer("player")) and strmatch(strlower(msg), keyword) and autoInviteEnabled() and not MiniMapLFGFrame:IsShown() then
		if event == "CHAT_MSG_WHISPER" then
			InviteUnit(sender)
		end
	end
end)

SlashCmdList["AUTOINVITE"] = function(msg)
	local cd = charData()
	if msg == "off" then
		cd.AutoInvite = false
		K.Print("|cffffff00"..L_INVITE_DISABLE..".|r")
	elseif msg == "" then
		cd.AutoInvite = true
		K.Print("|cffffff00"..L_INVITE_ENABLE..C.Misc.InviteKeyword..".|r")
	else
		cd.AutoInvite = true
		K.Print("|cffffff00"..L_INVITE_ENABLE..msg..".|r")
		C.Misc.InviteKeyword = msg
	end
end
SLASH_AUTOINVITE1 = "/ainv"

if K.RegisterConfigLive then
	K.RegisterConfigLive("Automation", function() end)
end

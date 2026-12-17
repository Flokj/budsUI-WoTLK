local K, C, L, _ = select(2, ...):unpack()

local function Init()

local format = string.format
local tostring, tonumber = tostring, tonumber
local CreateFrame = CreateFrame
local SendChatMessage = SendChatMessage
local UnitName = UnitName

-- Pull Countdown(by Dridzt)
local frame = CreateFrame("Frame", "PullCountdown")
local timerframe = CreateFrame("Frame")
local firstdone, delay, target
local interval = 1.5
local lastupdate = 0

local function reset()
	timerframe:SetScript("OnUpdate", nil)
	firstdone, delay, target = nil, nil, nil
	lastupdate = 0
end

local function pull(self, elapsed)
	if C.Announcements.PullCountdown ~= true then
		reset()
		return
	end
	if not firstdone then
		local tname = UnitName("target")
		if tname then
			target = tname
		else
			target = ""
		end
		SendChatMessage(format(L_ANNOUNCE_PC_MSG, target, tostring(delay)), K.CheckChat(true))
		firstdone = true
		delay = delay - 1
	end
	lastupdate = lastupdate + elapsed
	if lastupdate >= interval then
		lastupdate = 0
		if delay > 0 then
			SendChatMessage(tostring(delay).."..", K.CheckChat(true))
			delay = delay - 1
		else
			SendChatMessage(L_ANNOUNCE_PC_GO, K.CheckChat(true))
			reset()
		end
	end
end

function frame.Pull(timer)
	if C.Announcements.PullCountdown ~= true then return end
	delay = timer or 3
	if timerframe:GetScript("OnUpdate") then
		reset()
		SendChatMessage(L_ANNOUNCE_PC_ABORTED, K.CheckChat(true))
	else
		timerframe:SetScript("OnUpdate", pull)
	end
end

SlashCmdList.PULLCOUNTDOWN = function(msg)
	if tonumber(msg) ~= nil then
		frame.Pull(tonumber(msg))
	else
		frame.Pull()
	end
end
SLASH_PULLCOUNTDOWN1 = "/pc"
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

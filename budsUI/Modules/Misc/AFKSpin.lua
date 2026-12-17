local K, C, _ = select(2, ...):unpack()

local function Init()

local CAMERA_SPEED = 0.035
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local UnitIsAFK = UnitIsAFK
local UnitIsDead = UnitIsDead

local SpinCam = CreateFrame("Frame")
local spinning
local OnEvent = function(self, event, unit)
	if C.Misc.AFKCamera ~= true then
		if spinning then K.SpinStop() end
		return
	end
	if(InCombatLockdown()) then
		return
	end

	SetCVar("autoClearAFK", "1") -- We need to be sure

	if event == "PLAYER_FLAGS_CHANGED" then
		if unit == "player" then
			if UnitIsAFK(unit) and not UnitIsDead(unit) then
				K.SpinStart()
			else
				K.SpinStop()
			end
		end
	elseif event == "PLAYER_DEAD" then
		if UnitIsAFK("player") then
			K.SpinStop()
		end
	elseif event == "PLAYER_REGEN_DISABLED" then
		if UnitIsAFK("player") then
			K.SpinStop()
		end
	elseif event == "PLAYER_LEAVING_WORLD" then
		K.SpinStop()
	end
end
SpinCam:RegisterEvent("PLAYER_DEAD")
SpinCam:RegisterEvent("PLAYER_FLAGS_CHANGED")
SpinCam:RegisterEvent("PLAYER_LEAVING_WORLD")
SpinCam:RegisterEvent("PLAYER_REGEN_DISABLED")
SpinCam:SetScript("OnEvent", OnEvent)

function K.SpinStart()
	spinning = true
	MoveViewRightStart(CAMERA_SPEED)
	UIParent:Hide()
end

function K.SpinStop()
	if not spinning then return end
	spinning = nil
	MoveViewRightStop()
	UIParent:Show()
end
K.AFKSpin_Apply = function()
	if C.Misc.AFKCamera ~= true and spinning then K.SpinStop() end
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

local K, C, L, _ = select(2, ...):unpack()

local function Init()
if C.ActionBar.Enable ~= true then return end

local _G = _G
local hooksecurefunc = hooksecurefunc
local CreateFrame = CreateFrame
local UIParent = UIParent
local InCombatLockdown = InCombatLockdown

-- Create bar (always; PetBarHide only toggles visibility, so it can be changed live)
local bar = CreateFrame("Frame", "PetHolder", UIParent, "SecureHandlerStateTemplate")
bar:SetAllPoints(PetActionBarAnchor)

local driverOn = false

local function LayoutPet(live)
	if InCombatLockdown() and live then
		return
	end
	local scale = C.ActionBar.PetBarScale or 0.7
	local horizontal = C.ActionBar.PetBarHorizontal == true
	local space = C.ActionBar.ButtonSpace
	for i = 1, 10 do
		local button = _G["PetActionButton"..i]
		button:ClearAllPoints()
		if button:GetParent() ~= PetHolder then
			button:SetParent(PetHolder)
		end
		button:SetScale(scale)
		if i == 1 then
			if horizontal then
				button:SetPoint("BOTTOMLEFT", 0, 0)
			else
				button:SetPoint("TOPLEFT", 0, 0)
			end
		else
			if horizontal then
				button:SetPoint("LEFT", _G["PetActionButton"..(i-1)], "RIGHT", space, 0)
			else
				button:SetPoint("TOP", _G["PetActionButton"..(i-1)], "BOTTOM", 0, -space)
			end
		end
		if not live then
			button:Show()
			bar:SetAttribute("addchild", button)
		end
	end
	if C.ActionBar.PetBarHide then
		if driverOn and _G.UnregisterStateDriver then
			pcall(_G.UnregisterStateDriver, bar, "visibility")
			driverOn = false
		end
		bar:Hide()
	else
		if not driverOn then
			RegisterStateDriver(bar, "visibility", "[pet,novehicleui,nobonusbar:5] show; hide")
			driverOn = true
		end
		if not live then
			bar:Show()
		elseif _G.PetHasActionBar and _G.PetHasActionBar() then
			bar:Show()
		end
	end
end
K.ActionBarLayoutPet = LayoutPet

bar:RegisterEvent("PET_BAR_HIDE")
bar:RegisterEvent("PET_BAR_UPDATE")
bar:RegisterEvent("PET_BAR_UPDATE_COOLDOWN")
bar:RegisterEvent("PET_BAR_UPDATE_USABLE")
bar:RegisterEvent("PLAYER_CONTROL_GAINED")
bar:RegisterEvent("PLAYER_CONTROL_LOST")
bar:RegisterEvent("PLAYER_FARSIGHT_FOCUS_CHANGED")

bar:RegisterEvent("UNIT_AURA")
bar:RegisterEvent("UNIT_FLAGS")
bar:RegisterEvent("UNIT_PET")
bar:SetScript("OnEvent", function(self, event, arg1)
	if event == "PLAYER_LOGIN" then
		PetActionBarFrame.showgrid = 1
		LayoutPet()
		hooksecurefunc("PetActionBar_Update", K.PetBarUpdate)
		K.StylePet()
	elseif event == "PET_BAR_UPDATE" or event == "UNIT_PET" and arg1 == "player"
	or event == "PLAYER_CONTROL_LOST" or event == "PLAYER_CONTROL_GAINED" or event == "PLAYER_FARSIGHT_FOCUS_CHANGED" or event == "UNIT_FLAGS"
	or arg1 == "pet" and (event == "UNIT_AURA") or event == "PET_BAR_UPDATE_USABLE" then
		K.PetBarUpdate()
	elseif event == "PET_BAR_UPDATE_COOLDOWN" then
		PetActionBar_UpdateCooldowns()
	end
end)

	-- LOGIN work once, deterministically (body already runs at login).
	local fn = bar:GetScript("OnEvent")
	if fn then fn(bar, "PLAYER_LOGIN") end

end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

local K, C, L, _ = select(2, ...):unpack()
if C.ActionBar.Enable ~= true then return end

local _G = _G
local format = format
local tonumber = tonumber
local SetCVar = SetCVar
local CreateFrame = CreateFrame

-- Show empty buttons
local gridBars = {
	"ActionButton",
	"BonusActionButton",
	"MultiBarRightButton",
	"MultiBarBottomRightButton",
	"MultiBarLeftButton",
	"MultiBarBottomLeftButton",
}

function K.ActionBarApplyGrid()
	if SetActionBarToggles then
		SetActionBarToggles(1, 1, 1, 1, 0)
	end
	local showGrid = C.ActionBar.ShowGrid == true
	if showGrid then
		SetCVar("alwaysShowActionBars", 1)
	else
		SetCVar("alwaysShowActionBars", 0)
	end
	for _, base in ipairs(gridBars) do
		for i = 1, 12 do
			local button = _G[format("%s%d", base, i)]
			if button then
				local n = 0
				if button.GetAttribute then
					n = tonumber(button:GetAttribute("showgrid")) or 0
				end
				if showGrid then
					if n <= 0 then
						button:SetAttribute("showgrid", 1)
						if ActionButton_ShowGrid then
							pcall(ActionButton_ShowGrid, button)
						end
						local stateHidden = button.GetAttribute and button:GetAttribute("statehidden")
						if not stateHidden then
							button:Show()
						end
					end
				else
					if n > 0 and ActionButton_HideGrid then
						for _ = 1, n do
							pcall(ActionButton_HideGrid, button)
						end
					end
					button:SetAttribute("showgrid", 0)
					local action = button.action
					local hasAction = action and _G.HasAction and _G.HasAction(action)
					if not hasAction then
						button:Hide()
					end
				end
			end
		end
	end
end

local ShowGrid = CreateFrame("Frame")
ShowGrid:RegisterEvent("PLAYER_ENTERING_WORLD")
ShowGrid:SetScript("OnEvent", function(self, event)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	K.ActionBarApplyGrid()
end)

-- Vehicle button anchor
local VehicleButtonAnchor = _G.VehicleButtonAnchor or CreateFrame("Frame", "VehicleButtonAnchor", UIParent)
VehicleButtonAnchor:SetPoint(unpack(C.Position.VehicleBar))

-- Vehicle button
local vehicle = _G.VehicleButton or CreateFrame("BUTTON", "VehicleButton", UIParent, "SecureActionButtonTemplate")
vehicle:SetPoint("BOTTOMLEFT", VehicleButtonAnchor, "BOTTOMLEFT", 0, 0)
vehicle:SetNormalTexture("Interface\\Vehicles\\UI-Vehicles-Button-Exit-Up")
vehicle:GetNormalTexture():SetTexCoord(0.2, 0.8, 0.2, 0.8)
vehicle:GetNormalTexture():ClearAllPoints()
vehicle:GetNormalTexture():SetPoint("TOPLEFT", 2, -2)
vehicle:GetNormalTexture():SetPoint("BOTTOMRIGHT", -2, 2)
vehicle:CreateBackdrop(2)
vehicle:StyleButton(false)
vehicle:RegisterForClicks("AnyUp")
vehicle:SetScript("OnClick", function() VehicleExit() end)
RegisterStateDriver(vehicle, "visibility", "[target=vehicle,exists] show;hide")

function K.ActionBarApplyVehicle()
	local size = C.ActionBar.ButtonSize
	VehicleButtonAnchor:SetSize(size, size)
	vehicle:SetSize(size, size)
end
K.ActionBarApplyVehicle()

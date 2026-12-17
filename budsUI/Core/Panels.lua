local K, C, L, _ = select(2, ...):unpack()

local unpack = unpack
local _G = _G
local CreateFrame = CreateFrame
local UIParent = UIParent

-- Bottom bars anchor (height follows BottomBars/SplitBars, applied after profile merge)
local bottombaranchor = CreateFrame("Frame", "ActionBarAnchor", UIParent)
bottombaranchor:CreatePanel("Invisible", 1, 1, unpack(C.Position.BottomBars))
bottombaranchor:SetFrameStrata("LOW")

-- Right bars anchor: created only when something uses it (3rd bar, vertical pet/stance bar); else Bar4 floats alone.
local rightbaranchor
local function EnsureRightAnchor()
	if not rightbaranchor then
		rightbaranchor = _G.RightActionBarAnchor or CreateFrame("Frame", "RightActionBarAnchor", UIParent)
		rightbaranchor:CreatePanel("Invisible", 1, 1, unpack(C.Position.RightBars))
		rightbaranchor:SetFrameStrata("LOW")
	end
	return rightbaranchor
end

-- Split bar anchor
local SplitBarLeft = CreateFrame("Frame", "SplitBarLeft", UIParent)
SplitBarLeft:CreatePanel("Invisible", (C.ActionBar.ButtonSize * 3) + (C.ActionBar.ButtonSpace * 2), (C.ActionBar.ButtonSize * 2) + C.ActionBar.ButtonSpace, "BOTTOMRIGHT", ActionBarAnchor, "BOTTOMLEFT", -C.ActionBar.ButtonSpace, 0)
SplitBarLeft:SetFrameStrata("LOW")

local SplitBarRight = CreateFrame("Frame", "SplitBarRight", UIParent)
SplitBarRight:CreatePanel("Invisible", (C.ActionBar.ButtonSize * 3) + (C.ActionBar.ButtonSpace * 2), (C.ActionBar.ButtonSize * 2) + C.ActionBar.ButtonSpace, "BOTTOMLEFT", ActionBarAnchor, "BOTTOMRIGHT", C.ActionBar.ButtonSpace, 0)
SplitBarRight:SetFrameStrata("LOW")

-- Pet bar anchor (sized to the on-screen footprint: pet buttons render
-- with C.ActionBar.PetBarScale, so the anchor and its mover must match it)
local petbaranchor = CreateFrame("Frame", "PetActionBarAnchor", UIParent)
petbaranchor:SetFrameStrata("LOW")

-- Stance bar anchor (ShapeshiftBar.lua sizes it to the class form count)
local ShiftHolder = CreateFrame("Frame", "ShiftHolder", UIParent)

local function ApplyBottomLayout()
	if C.ActionBar.BottomBars == 2 then
		bottombaranchor:SetHeight((C.ActionBar.ButtonSize * 2) + C.ActionBar.ButtonSpace)
	elseif C.ActionBar.BottomBars == 3 then
		if C.ActionBar.SplitBars == true then
			bottombaranchor:SetHeight((C.ActionBar.ButtonSize * 2) + C.ActionBar.ButtonSpace)
		else
			bottombaranchor:SetHeight((C.ActionBar.ButtonSize * 3) + (C.ActionBar.ButtonSpace * 2))
		end
	else
		bottombaranchor:SetHeight(C.ActionBar.ButtonSize)
	end

	if C.ActionBar.SplitBars == true then
		SplitBarLeft:Show()
		SplitBarRight:Show()
	else
		SplitBarLeft:Hide()
		SplitBarRight:Hide()
	end
end

-- Movers control the position of these anchors; only set the default point when unmanaged.
local function SetDefaultPoint(frame, pointFn)
	if frame.budsUI_Mover then return end
	frame:ClearAllPoints()
	pointFn(frame)
end

local activeRightAnchor

local function PositionShiftHolder()
	if ShiftHolder.budsUI_Mover then return end
	if C.ActionBar.StanceBarHorizontal == true then
		ShiftHolder:ClearAllPoints()
		ShiftHolder:SetPoint(unpack(C.Position.StanceBar))
	else
		local pet = _G.PetHolder
		local space = C.ActionBar.ButtonSpace
		if pet and C.ActionBar.PetBarHorizontal ~= true and not C.ActionBar.PetBarHide then
			ShiftHolder:ClearAllPoints()
			ShiftHolder:SetPoint("RIGHT", pet, "LEFT", -space, (C.ActionBar.ButtonSize / 2) + 1)
		elseif activeRightAnchor then
			ShiftHolder:ClearAllPoints()
			ShiftHolder:SetPoint("RIGHT", activeRightAnchor, "LEFT", -space, (C.ActionBar.ButtonSize / 2) + 1)
		else
			ShiftHolder:ClearAllPoints()
			ShiftHolder:SetPoint(unpack(C.Position.StanceBar))
		end
	end
end
K.ActionBarPositionShiftHolder = PositionShiftHolder

function K.ActionBarApplyAnchors()
	local size = C.ActionBar.ButtonSize
	local space = C.ActionBar.ButtonSpace
	local rightBars = C.ActionBar.RightBars or 0
	if rightBars > 2 then rightBars = 2 end

	bottombaranchor:SetWidth((size * 12) + (space * 11))
	ApplyBottomLayout()
	local bottomMover = bottombaranchor.budsUI_Mover
	if bottomMover then
		bottomMover:SetSize(bottombaranchor:GetWidth(), bottombaranchor:GetHeight())
	end

	SplitBarLeft:SetSize((size * 3) + (space * 2), (size * 2) + space)
	SplitBarLeft:ClearAllPoints()
	SplitBarLeft:SetPoint("BOTTOMRIGHT", bottombaranchor, "BOTTOMLEFT", -space, 0)
	SplitBarRight:SetSize((size * 3) + (space * 2), (size * 2) + space)
	SplitBarRight:ClearAllPoints()
	SplitBarRight:SetPoint("BOTTOMLEFT", bottombaranchor, "BOTTOMRIGHT", space, 0)

	local needRight = rightBars >= 3
		or (C.ActionBar.PetBarHorizontal ~= true and rightBars > 0)
		or C.ActionBar.StanceBarHorizontal ~= true
	activeRightAnchor = nil
	if needRight then
		local ra = EnsureRightAnchor()
		activeRightAnchor = ra
		ra:SetHeight((size * 12) + (space * 11))
		if rightBars == 1 then
			ra:SetWidth(size)
			ra:Show()
		elseif rightBars == 2 then
			ra:SetWidth((size * 2) + space)
			ra:Show()
		elseif rightBars == 3 then
			ra:SetWidth((size * 3) + (space * 2))
			ra:Show()
		else
			ra:SetWidth(size)
			ra:Hide()
		end
		local rightMover = ra.budsUI_Mover
		if rightMover then
			rightMover:SetSize(ra:GetWidth(), ra:GetHeight())
		end
	else
		local ra = rightbaranchor or _G.RightActionBarAnchor
		if ra then ra:Hide() end
	end

	local scale = C.ActionBar.PetBarScale or 0.7
	local horizontal = C.ActionBar.PetBarHorizontal == true
	local ra = activeRightAnchor
	local pw, ph
	if horizontal then
		pw = ((size * 10) + (space * 9)) * scale
		ph = (size + space) * scale
	elseif ra then
		pw = (size + 3) * scale
		ph = ((size * 10) + (space * 9)) * scale
	else
		pw = (size + space) * scale
		ph = ((size * 10) + (space * 9)) * scale
	end
	petbaranchor:SetSize(pw, ph)
	SetDefaultPoint(petbaranchor, function(frame)
		if horizontal then
			frame:SetPoint(unpack(C.Position.PetHorizontal))
		elseif ra then
			frame:SetPoint("RIGHT", ra, "LEFT", 0, 0)
		else
			frame:SetPoint(unpack(C.Position.RightBars))
		end
	end)
	local petMover = petbaranchor.budsUI_Mover
	if petMover then petMover:SetSize(pw, ph) end
	if C.ActionBar.PetBarHide then
		petbaranchor:Hide()
	elseif not petbaranchor:IsShown() then
		petbaranchor:Show()
	end

	PositionShiftHolder()
end

K.ActionBarApplyAnchors()

local layoutLoader = CreateFrame("Frame")
layoutLoader:RegisterEvent("ADDON_LOADED")
layoutLoader:RegisterEvent("PLAYER_LOGIN")
layoutLoader:SetScript("OnEvent", function(self, event, addon)
	if event == "ADDON_LOADED" and addon ~= "budsUI" then
		return
	end
	K.ActionBarApplyAnchors()
end)

RegisterStateDriver(petbaranchor, "visibility", "[pet,novehicleui,nobonusbar:5] show; hide")

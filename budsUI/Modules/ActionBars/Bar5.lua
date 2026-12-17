local K, C, L, _ = select(2, ...):unpack()
if C.ActionBar.Enable ~= true then return end

local _G = _G
local CreateFrame = CreateFrame

-- Layout runs on PLAYER_LOGIN: 3.3.5 merges the profile into C only after the
-- files execute, so a file-scope build would always see the Settings.lua default.
local function BuildBar5()
	local rightBars = C.ActionBar.RightBars or 0
	if rightBars > 2 then rightBars = 2 end
	--	Setup MultiBarBottomRight as bar #5 by Tukz
	local bar = _G.Bar5Holder
	if not bar then
		bar = CreateFrame("Frame", "Bar5Holder", UIParent)
		MultiBarBottomRight:SetParent(bar)
	end
if rightBars < 3 then
	if C.ActionBar.SplitBars == true then
		bar:SetAllPoints(SplitBarLeft)
	else
		bar:SetAllPoints(ActionBarAnchor)
	end
else
	bar:SetAllPoints(RightActionBarAnchor)
end

for i = 1, 12 do
	local b = _G["MultiBarBottomRightButton"..i]
	local b2 = _G["MultiBarBottomRightButton"..i-1]
	b:SetSize(C.ActionBar.ButtonSize, C.ActionBar.ButtonSize)
	b:ClearAllPoints()
	if C.ActionBar.SplitBars == true and rightBars < 3 then
		if i == 1 then
			b:SetPoint("TOPLEFT", SplitBarLeft, "TOPLEFT", 0, 0)
		elseif i == 4 then
			b:SetPoint("BOTTOMLEFT", SplitBarLeft, "BOTTOMLEFT", 0, 0)
		elseif i == 7 then
			b:SetPoint("TOPLEFT", SplitBarRight, "TOPLEFT", 0, 0)
		elseif i == 10 then
			b:SetPoint("BOTTOMLEFT", SplitBarRight, "BOTTOMLEFT", 0, 0)
		else
			b:SetPoint("LEFT", b2, "RIGHT", C.ActionBar.ButtonSpace, 0)
		end
	else
		if i == 1 then
			if rightBars < 3 then
				b:SetPoint("TOPLEFT", Bar1Holder, 0, 0)
			else
				b:SetPoint("TOPLEFT", RightActionBarAnchor, "TOPLEFT", 0, 0)
			end
		else
			if rightBars < 3 then
				b:SetPoint("LEFT", b2, "RIGHT", C.ActionBar.ButtonSpace, 0)
			else
				b:SetPoint("TOP", b2, "BOTTOM", 0, -C.ActionBar.ButtonSpace)
			end
		end
	end
end

-- Hide bar
if rightBars < 3 and C.ActionBar.BottomBars < 3 then
	bar:Hide()
else
	bar:Show()
end
end
K.ActionBarLayoutBar5 = BuildBar5

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	if C.ActionBar.RightBars >= 3 and not RightActionBarAnchor and K.ActionBarApplyAnchors then
		K.ActionBarApplyAnchors()
	end
	BuildBar5()
end)
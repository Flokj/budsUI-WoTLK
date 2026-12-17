local K, C, L, _ = select(2, ...):unpack()
if C.ActionBar.Enable ~= true then return end

local _G = _G
local floor = floor
local CreateFrame = CreateFrame

local function square(i, totalSize)
	local row = floor((i-1)/4)
	return totalSize/2+(-2+i%4)*totalSize, row*totalSize
end

--	Setup MultiBarRight as right bar #4 (4x3 block, classic Tukz layout)
local bar = CreateFrame("Frame", "Bar4Holder", UIParent)
MultiBarRight:SetParent(bar)

local function LayoutBar4()
	local totalSize = C.ActionBar.ButtonSize + C.ActionBar.ButtonSpace
	bar:SetSize((C.ActionBar.ButtonSize * 4) + (C.ActionBar.ButtonSpace * 3), (C.ActionBar.ButtonSize * 3) + (C.ActionBar.ButtonSpace * 2))
	if not bar.budsUI_Mover then
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMLEFT", ActionButton1, "BOTTOMLEFT", -110 - (totalSize * 1.5), 0)
	end
	for i = 1, 12 do
		local b = _G["MultiBarRightButton"..i]
		-- NOTE: do not reparent the buttons (3.3.5 resolves slots via the direct
		-- parent); moving/hiding propagates through MultiBarRight -> holder anyway.
		b:SetSize(C.ActionBar.ButtonSize, C.ActionBar.ButtonSize)
		b:ClearAllPoints()
		local x, y = square(i, totalSize)
		b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x + (totalSize * 1.5), y)
	end
	if C.ActionBar.RightBars < 2 then
		bar:Hide()
	else
		bar:Show()
	end
end
K.ActionBarLayoutBar4 = LayoutBar4
LayoutBar4()

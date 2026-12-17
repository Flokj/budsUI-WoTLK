local K, C, L, _ = select(2, ...):unpack()

-- Worst-slot durability meter: standalone frame with a budsUI mover; hover shows all slots (runs on PLAYER_LOGIN).

local CreateFrame, UIParent = CreateFrame, UIParent
local pairs = pairs
local format = string.format
local GetInventorySlotInfo = GetInventorySlotInfo
local GetInventoryItemLink = GetInventoryItemLink
local GetInventoryItemDurability = GetInventoryItemDurability
local GetInventoryItemTexture = GetInventoryItemTexture

local SLOTS = { "Head", "Shoulder", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "MainHand", "SecondaryHand", "Ranged" }

local function RYGColorGradient(perc)
	local relperc = perc * 2 % 1
	if perc <= 0 then
		return 1, 0, 0
	elseif perc < 0.5 then
		return 1, relperc, 0
	elseif perc == 0.5 then
		return 1, 1, 0
	elseif perc < 1.0 then
		return 1 - relperc, 1, 0
	else
		return 0, 1, 0
	end
end

local function Durability_Init()
	local holder = CreateFrame("Frame", "budsUIDurability", UIParent)
	holder:SetSize(110, 18)
	holder:EnableMouse(true)
	holder:SetHitRectInsets(-4, -4, -4, -4)

	local backdrop = CreateFrame("Frame", nil, holder)
	backdrop:SetBackdrop(K.Backdrop)
	backdrop:SetBackdropColor(unpack(C.Media.Backdrop_Color))
	backdrop:SetBackdropBorderColor(unpack(C.Media.Border_Color))
	backdrop:ClearAllPoints()
	backdrop:SetPoint("TOPLEFT", holder, "TOPLEFT", -4, 4)
	backdrop:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", 4, -4)
	backdrop:SetFrameLevel(holder:GetFrameLevel() > 0 and holder:GetFrameLevel() - 1 or 0)
	holder.backdrop = backdrop

	local text = holder:CreateFontString(nil, "OVERLAY")
	text:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
	text:SetPoint("CENTER")
	text:SetShadowColor(0, 0, 0)
	text:SetShadowOffset(1, -1)
	holder.Text = text

	K.CreateMover(holder, "Durability", DURABILITY, { "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 450, 6 }, 110, 18, "CENTER")

	local function Update()
		local min, count = 1, 0
		for _, slot in pairs(SLOTS) do
			local id = GetInventorySlotInfo(slot .. "Slot")
			if id and GetInventoryItemLink("player", id) then
				local v1, v2 = GetInventoryItemDurability(id)
				if v1 and v2 and v2 ~= 0 then
					min = math.min(v1 / v2, min)
					count = count + 1
				end
			end
		end
		if count > 0 then
			local r, g, b = RYGColorGradient(min)
			text:SetFormattedText("|cff9d9d9d%s:|r |cff%02x%02x%02x%d%%|r",
				DURABILITY, r * 255, g * 255, b * 255, min * 100)
		else
			text:SetFormattedText("|cff9d9d9d%s: --|r", DURABILITY)
		end

		local textWidth = text:GetStringWidth()
		local textHeight = text:GetStringHeight()
		if textWidth and textWidth > 0 then
			holder:SetSize(math.max(100, math.floor(textWidth + 0.5)), math.max(16, math.floor(textHeight + 0.5)))
		end
	end

	holder:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 4)
		GameTooltip:AddLine(DURABILITY, 0.4, 0.6, 1)
		GameTooltip:AddLine(" ")
		for _, slot in pairs(SLOTS) do
			local id = GetInventorySlotInfo(slot .. "Slot")
			if id and GetInventoryItemLink("player", id) then
				local v1, v2 = GetInventoryItemDurability(id)
				if v1 and v2 and v2 ~= 0 then
					local perc = v1 / v2
					local r, g, b = RYGColorGradient(perc)
					local icon = GetInventoryItemTexture("player", id)
					local label = icon and format("|T%s:14:14:0:0:64:64:4:60:4:60|t %s", icon, _G[slot:upper()] or slot) or slot
					GameTooltip:AddDoubleLine(label, format("%d%%", perc * 100), 1, 1, 1, r, g, b)
				end
			end
		end
		GameTooltip:Show()
	end)
	holder:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local updater = CreateFrame("Frame")
	updater:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
	updater:RegisterEvent("PLAYER_ENTERING_WORLD")
	updater:RegisterEvent("UNIT_INVENTORY_CHANGED")
	updater:SetScript("OnEvent", function(_, _, unit)
		if C.Blizzard.Durability ~= true then return end
		if unit and unit ~= "player" then return end
		Update()
	end)

	local function ApplyDurability()
		if C.Blizzard.Durability == true then
			holder:Show()
			Update()
		else
			holder:Hide()
		end
	end
	K.DurabilityMeter_Apply = ApplyDurability
	if K.RegisterConfigLive then
		K.RegisterConfigLive("Blizzard", function()
			if K.DurabilityMeter_Apply then K.DurabilityMeter_Apply() end
		end, { options = { Durability = true } })
	end
	ApplyDurability()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Durability_Init()
end)

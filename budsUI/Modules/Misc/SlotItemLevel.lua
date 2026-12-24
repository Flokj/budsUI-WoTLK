local K, C, L, _ = select(2, ...):unpack()

local _G = _G
local pairs = pairs
local tonumber = tonumber

local GetInventoryItemID = GetInventoryItemID
local GetInventoryItemLink = GetInventoryItemLink
local GetInventoryItemTexture = GetInventoryItemTexture
local GetInventorySlotInfo = GetInventorySlotInfo
local GetItemInfo = GetItemInfo
local GetItemQualityColor = GetItemQualityColor
local InCombatLockdown = InCombatLockdown
local IsAddOnLoaded = IsAddOnLoaded
local hooksecurefunc = hooksecurefunc

local SLOTS = {
	"HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "WristSlot",
	"MainHandSlot", "SecondaryHandSlot", "RangedSlot", "HandsSlot", "WaistSlot",
	"LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot",
}

local buttons = { Character = {}, Inspect = {} }
local SLOT_SET = {}
for _, slot in ipairs(SLOTS) do
	SLOT_SET[slot] = true
end
local hookedSlots = {}
local frame = CreateFrame("Frame")
local updatePendingCombat = false

local function UnitFor(baseName)
	if baseName == "Character" then
		if InCombatLockdown() then
			updatePendingCombat = true
			frame:RegisterEvent("PLAYER_REGEN_ENABLED")
			return nil
		end
		return "player"
	end
	if InspectFrame and InspectFrame:IsShown() then
		return InspectFrame.unit
	end
end

-- The link is always current; GetInventoryItemID lags for a moment on some swaps.
local function SlotItemID(unit, slotID)
	local link = GetInventoryItemLink(unit, slotID)
	if link then
		local itemID = tonumber(link:match("item:(%d+)"))
		if itemID then
			return itemID
		end
	end
	return GetInventoryItemID(unit, slotID)
end

local function EnsureText(button)
	if not button.t then
		local font, _, flags = NumberFontNormal:GetFont()
		button.t = button:CreateFontString(nil, "OVERLAY")
		button.t:SetFont(font, 12, flags)
		button.t:SetPoint("TOP", button, "TOP", 0, -3)
	end
	return button.t
end

local function UpdateSlot(button, unit)
	if not unit then return end
	local buttonName = button:GetName()
	local slotName = buttonName and (buttonName:match("^Character(.+)$") or buttonName:match("^Inspect(.+)$"))
	-- BagSlotButtonTemplate also calls PaperDollItemSlotButton_Update; skip non-equipment slots.
	if not slotName or not SLOT_SET[slotName] then return end
	local slotID = button:GetID()
	if not slotID or slotID == 0 then
		slotID = GetInventorySlotInfo(slotName)
	end
	if not slotID then return end
	local text = EnsureText(button)
	if C.Misc.ItemLevel ~= true then
		text:Hide()
		return
	end
	text:Show()
	local itemID = SlotItemID(unit, slotID)

	if itemID then
		local _, _, rarity, itemLevel = GetItemInfo(itemID)
		if itemLevel then
			text:SetText(itemLevel)
			if rarity and rarity > 1 then
				local r, g, b = GetItemQualityColor(rarity)
				text:SetTextColor(r, g, b)
			else
				text:SetTextColor(1, 1, 1)
			end
		end
	elseif not GetInventoryItemTexture(unit, slotID) then
		text:SetText("")
	end
end

local function UpdatePanel(baseName)
	local unit = UnitFor(baseName)
	if not unit then return end
	local list = buttons[baseName]
	for _, button in pairs(list) do
		UpdateSlot(button, unit)
	end
end

local function CreateButtonsText(baseName)
	local list = buttons[baseName]
	for _, slot in pairs(SLOTS) do
		local button = _G[baseName..slot]
		if button then
			list[#list + 1] = button
			EnsureText(button)
		end
	end
end

-- Blizzard refreshes a slot on every relevant event; follow its paint instead of
-- guessing which event fired.
local function HookSlotUpdate(name)
	if not _G[name] or not hooksecurefunc or hookedSlots[name] then return end
	hookedSlots[name] = true
	hooksecurefunc(name, function(button)
		if not button then return end
		local buttonName = button:GetName()
		if not buttonName then return end
		local baseName = buttonName:match("^Inspect") and "Inspect" or "Character"
		UpdateSlot(button, UnitFor(baseName))
	end)
end

local function InitInspectUI()
	if buttons.Inspect[1] or not InspectFrame then return end
	CreateButtonsText("Inspect")
	InspectFrame:HookScript("OnShow", function() UpdatePanel("Inspect") end)
	if hooksecurefunc then
		hooksecurefunc("InspectFrame_UnitChanged", function() UpdatePanel("Inspect") end)
	end
	HookSlotUpdate("InspectPaperDollItemSlotButton_Update")
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("UNIT_INVENTORY_CHANGED")
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")

local function ApplyItemLevel()
	local enabled = C.Misc.ItemLevel == true
	for _, list in pairs(buttons) do
		for _, button in pairs(list) do
			if button.t then
				if enabled then
					button.t:Show()
					UpdateSlot(button, UnitFor(button:GetName() and button:GetName():match("^Inspect") and "Inspect" or "Character"))
				else
					button.t:Hide()
					button.t:SetText("")
				end
			end
		end
	end
end
K.ItemLevel_Apply = ApplyItemLevel

frame:SetScript("OnEvent", function(self, event, arg1)
	if event == "PLAYER_LOGIN" then
		CreateButtonsText("Character")
		HookSlotUpdate("PaperDollItemSlotButton_Update")
		if CharacterFrame then
			CharacterFrame:HookScript("OnShow", function()
				if C.Misc.ItemLevel == true then UpdatePanel("Character") end
			end)
		end
		if IsAddOnLoaded("Blizzard_InspectUI") or InspectFrame then
			InitInspectUI()
		else
			self:RegisterEvent("ADDON_LOADED")
		end
		ApplyItemLevel()
	elseif event == "ADDON_LOADED" and arg1 == "Blizzard_InspectUI" then
		InitInspectUI()
		self:UnregisterEvent("ADDON_LOADED")
		ApplyItemLevel()
	elseif C.Misc.ItemLevel ~= true then
		return
	elseif event == "PLAYER_ENTERING_WORLD" then
		UpdatePanel("Character")
		UpdatePanel("Inspect")
	elseif event == "UNIT_INVENTORY_CHANGED" then
		if arg1 == "player" then
			UpdatePanel("Character")
		elseif InspectFrame and InspectFrame:IsShown() and arg1 == InspectFrame.unit then
			UpdatePanel("Inspect")
		end
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		UpdatePanel("Character")
		UpdatePanel("Inspect")
	elseif event == "PLAYER_REGEN_ENABLED" then
		updatePendingCombat = false
		UpdatePanel("Character")
		if not updatePendingCombat then
			self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		end
	end
end)

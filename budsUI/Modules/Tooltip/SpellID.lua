local K, C, L, _ = select(2, ...):unpack()

local function Init()

local _G = _G
local match = string.match
local select = select
local tonumber = tonumber
local strfind = string.find
local IsModifierKeyDown = IsModifierKeyDown
local GetSpell, GetText, GetName = GetSpell, GetText, GetName
local GetGlyphSocketInfo = GetGlyphSocketInfo
local hooksecurefunc = hooksecurefunc
local UnitAura = UnitAura
local UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff
local UnitGUID = UnitGUID
local UnitIsPlayer = UnitIsPlayer
local NPC_ID_LABEL = L_TOOLTIP_NPC_ID or "NPC ID"

--	Spell/Item IDs(idTip by Silverwind)
local debuginfo = false
local LABEL_HEX = "|cff3366ff"
local function addLine(self, id, isItem, label)
	if C.Tooltip.Enable ~= true or C.Tooltip.SpellID ~= true then return end
	for i = 1, self:NumLines() do
		local line = _G[self:GetName().."TextLeft"..i]
		if not line then break end
		local text = line:GetText()
		if text and (text:match(L_TOOLTIP_ITEM_ID) or text:match(L_TOOLTIP_SPELL_ID) or strfind(text, NPC_ID_LABEL, 1, true)) then return end
	end
	for i = 1, self:NumLines() do
		local line = _G[self:GetName().."TextRight"..i]
		if not line then break end
		local text = line:GetText()
		if text and (text:match(L_TOOLTIP_ITEM_ID) or text:match(L_TOOLTIP_SPELL_ID) or strfind(text, NPC_ID_LABEL, 1, true)) then return end
	end
	label = label or (isItem and L_TOOLTIP_ITEM_ID or L_TOOLTIP_SPELL_ID)
	local line = ("%s%s|r: |cffffffff%d|r"):format(LABEL_HEX, label, id)
	if label == NPC_ID_LABEL then
		self:AddDoubleLine(line, "")
	else
		self:AddDoubleLine(" ", line)
	end
	self:Show()
end

local hooksInstalled = false
local function InstallSpellIDHooks()
	if hooksInstalled then return end
	hooksInstalled = true
GameTooltip:HookScript("OnTooltipSetSpell", function(self)
	local id = select(3, self:GetSpell())
	if id then addLine(self, id) end
end)

GameTooltip:HookScript("OnTooltipSetUnit", function(self)
	if C.Tooltip.Enable ~= true or C.Tooltip.SpellID ~= true then return end
	local _, unit = self:GetUnit()
	if not unit then
		local focus = GetMouseFocus()
		unit = focus and focus.GetAttribute and focus:GetAttribute("unit")
	end
	if not unit and UnitExists and UnitExists("mouseover") then unit = "mouseover" end
	if not unit or UnitIsPlayer(unit) then return end
	local guid = UnitGUID(unit)
	local id = guid and tonumber(guid:sub(7, 12), 16)
	if id and id > 0 then addLine(self, id, nil, NPC_ID_LABEL) end
end)

--	3.3.5 UnitAura/UnitBuff/UnitDebuff return spellID as 11th value (cf. ElvUI-7)
local function addAuraID(self, unit, index, filter, auraFunc)
	if C.Aura.CastBy == true then return end
	if not (unit and index and auraFunc) then return end
	local id = select(11, auraFunc(unit, index, filter))
	if id then addLine(self, id) return end
	if debuginfo == true and IsModifierKeyDown() then
		local name = auraFunc(unit, index, filter)
		if name then K.Print("Aura: "..name.." (SpellID not resolved)") end
	end
end

-- AuraSource renders aura tooltips (caster + ID) when CastBy is enabled
hooksecurefunc(GameTooltip, "SetUnitAura", function(self, unit, index, filter)
	addAuraID(self, unit, index, filter, UnitAura)
end)

hooksecurefunc(GameTooltip, "SetUnitBuff", function(self, unit, index, filter)
	addAuraID(self, unit, index, filter, UnitBuff)
end)

hooksecurefunc(GameTooltip, "SetUnitDebuff", function(self, unit, index, filter)
	addAuraID(self, unit, index, filter, UnitDebuff)
end)

hooksecurefunc("SetItemRef", function(link, ...)
	local id = tonumber(link:match("spell:(%d+)"))
	if id then addLine(ItemRefTooltip, id) end
end)

hooksecurefunc(GameTooltip, "SetGlyph", function(self, ...)
	local id = select(3, GetGlyphSocketInfo(...))
	if id then addLine(self, id) end
end)

local function attachItemTooltip(self)
	local link = select(2, self:GetItem())
	if not link then return end
	local id = select(3, strfind(link, "^|%x+|Hitem:(%-?%d+):(%d+):(%d+):(%d+):(%d+):(%d+):(%-?%d+):(%-?%d+)"))
	if id then addLine(self, id, true) end
end

GameTooltip:HookScript("OnTooltipSetItem", attachItemTooltip)
ItemRefTooltip:HookScript("OnTooltipSetItem", attachItemTooltip)
ItemRefShoppingTooltip1:HookScript("OnTooltipSetItem", attachItemTooltip)
ItemRefShoppingTooltip2:HookScript("OnTooltipSetItem", attachItemTooltip)
ShoppingTooltip1:HookScript("OnTooltipSetItem", attachItemTooltip)
ShoppingTooltip2:HookScript("OnTooltipSetItem", attachItemTooltip)

end

function K.SpellID_Apply()
	if C.Tooltip.Enable == true and C.Tooltip.SpellID == true then
		InstallSpellIDHooks()
	end
end
K.SpellID_Apply()

if K.RegisterConfigLive then
	K.RegisterConfigLive("Tooltip", K.SpellID_Apply, { immediate = true, options = { SpellID = true, Enable = true } })
end

SlashCmdList.SHOWSPELLID = function()
	if not debuginfo then
		debuginfo = true
	else
		debuginfo = false
	end
end

SLASH_SHOWSPELLID1 = "/showid"
SLASH_SHOWSPELLID2 = "/si"
SLASH_SHOWSPELLID3 = "/ыш"
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

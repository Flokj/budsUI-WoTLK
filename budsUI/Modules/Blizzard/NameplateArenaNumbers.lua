-- Arena opponent number left of enemy nameplates (FrostAtomUI NamePlates/Identity).
local K, C, L, _ = select(2, ...):unpack()

local abs = math.abs
local match = string.match
local tonumber = tonumber
local wipe = wipe

local MAX_ARENA = 5
local GAP = 2
local COLOR = { 1, 0.82, 0 }
local FONT_SIZE = 16
local HEALTH_TOLERANCE = 0.02

local arenaGuid, arenaName = {}, {}
local refreshedAt = -1

local function BaseName(name)
	if not name then return nil end
	return match(name, "^[^%-]+") or name
end

local function RefreshArenaUnits(now)
	if now - refreshedAt < 0.15 then return end
	refreshedAt = now
	wipe(arenaGuid)
	wipe(arenaName)
	for i = 1, MAX_ARENA do
		local unit = "arena" .. i
		if UnitExists(unit) then
			local guid = UnitGUID(unit)
			if guid then arenaGuid[guid] = i end
			local name = BaseName(UnitName(unit))
			if name and not arenaName[name] then arenaName[name] = i end
		end
	end
end

local function PlateFraction(plate)
	local hp = plate.hp
	if not hp or not hp.GetMinMaxValues then return nil end
	local _, max = hp:GetMinMaxValues()
	if not max or max <= 0 then return nil end
	return hp:GetValue() / max
end

local function UnitFraction(unit)
	local max = UnitHealthMax(unit)
	if not max or max <= 0 then return nil end
	return UnitHealth(unit) / max
end

local function ArenaIndexOf(plate)
	local unit = plate.unit
	if unit then
		local index = match(unit, "^arena(%d)$")
		if index then return tonumber(index) end
		local guid = UnitGUID(unit)
		if guid then return arenaGuid[guid] end
	end
	if plate.guid and arenaGuid[plate.guid] then return arenaGuid[plate.guid] end
	local name = BaseName(plate.hp and plate.hp.oldname and plate.hp.oldname:GetText())
	local i = name and arenaName[name]
	if not i then return nil end
	local ph, uh = PlateFraction(plate), UnitFraction("arena" .. i)
	if ph and uh and abs(ph - uh) > HEALTH_TOLERANCE then return nil end
	return i
end

local function EnsureLabel(plate)
	local label = plate.arenaLabel
	if label then return label end
	local hp = plate.hp
	if not hp then return nil end
	label = hp:CreateFontString(nil, "OVERLAY")
	label:SetPoint("RIGHT", hp, "LEFT", -GAP, 0)
	label:SetFont(C.Media.Font, FONT_SIZE * (K.NoScaleMult or 1), C.Media.Font_Style)
	label:SetShadowOffset(0, 0)
	label:SetTextColor(COLOR[1], COLOR[2], COLOR[3])
	plate.arenaLabel = label
	return label
end

function K.NameplateArenaNumbers_Update(plate)
	local label = plate.arenaLabel
	local iconShown = plate.unitIcon or (plate.totem and plate.totem:IsShown())
	if C.Nameplate.ArenaNumbers ~= true or iconShown then
		if label then label:SetText("") end
		return
	end
	RefreshArenaUnits(GetTime())
	local index = ArenaIndexOf(plate)
	if not index then
		if label then label:SetText("") end
		return
	end
	label = label or EnsureLabel(plate)
	if not label then return end
	label:SetFormattedText("%d", index)
end

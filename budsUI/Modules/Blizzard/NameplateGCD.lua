-- Enemy nameplate GCD icon (ported from SarychUI nameplates/gcd*).
local K, C, L, _ = select(2, ...):unpack()

local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local GetSpellBaseCooldown = GetSpellBaseCooldown
local UnitGUID = UnitGUID
local UnitClass = UnitClass
local UnitExists = UnitExists
local UnitAura = UnitAura
local band = bit.band
local match = string.match
local floor = math.floor
local max, min = math.max, math.min
local upper = string.upper
local wipe = wipe
local pairs = pairs

local ICON_CROP = 0.08
local DEFAULT_SIZE = 22
local GAP = 4
local ICON_BORDER = "Interface\\AddOns\\" .. (K.Directory or "budsUI") .. "\\Media\\Textures\\CastIconBorder.tga"
local UNIT_TOKENS = {
	"target", "focus", "mouseover", "targettarget", "focustarget",
	"party1", "party2", "party3", "party4",
	"arena1", "arena2", "arena3", "arena4", "arena5",
	"pet", "partypet1", "partypet2", "partypet3", "partypet4",
	"arenapet1", "arenapet2", "arenapet3", "arenapet4", "arenapet5",
}
local hasteAuras = { 2825, 32182, 10060, 12472, 26297 }
local PET_NAMES = {
	["Spirit Wolf"] = true, ["Дух волка"] = true,
	["Ebon Gargoyle"] = true, ["Вороная горгулья"] = true, ["Чёрная горгулья"] = true,
	["Shadowfiend"] = true, ["Исчадие Тьмы"] = true, ["Исчадие тьмы"] = true,
	["Army of the Dead Ghoul"] = true, ["Mirror Image"] = true, ["Зеркальное изображение"] = true,
	["Water Elemental"] = true, ["Элементаль воды"] = true,
	["Treant"] = true, ["Древень"] = true,
	["Venomous Snake"] = true, ["Viper"] = true, ["Ядовитая змея"] = true, ["Гадюка"] = true,
}

local states = {}
local casts = {}
local unitByGuid = {}
local visiblePlates = setmetatable({}, { __mode = "k" })
local namesByID, classByID, classByName, classSpells
local catalogReady = false

local function Enabled()
	return C.Nameplate and C.Nameplate.Enable == true and C.Nameplate.GCD == true
end

local function BaseName(name)
	return name and (match(name, "^[^%-]+") or name) or nil
end

local function SpellName(id)
	if not id then return nil end
	if not namesByID then namesByID = {} end
	if namesByID[id] == nil then
		local name = GetSpellInfo(id)
		namesByID[id] = name or false
	end
	return namesByID[id] or nil
end

local function EnsureCatalog()
	if catalogReady then return end
	namesByID = namesByID or {}
	classByID, classByName, classSpells = {}, {}, {}
	for classToken, ids in pairs(K.NameplateGCDSpells or {}) do
		local known = {}
		classSpells[classToken] = known
		for i = 1, #ids do
			local id = ids[i]
			classByID[id] = classToken
			local name = SpellName(id)
			if name then
				known[name] = id
				local previous = classByName[name]
				if previous == nil or previous == classToken then
					classByName[name] = classToken
				else
					classByName[name] = false
				end
			end
		end
	end
	catalogReady = true
end

local function Resolve(class, name, id)
	EnsureCatalog()
	local owner = (id and classByID[id]) or (name and classByName[name]) or nil
	if owner == false then owner = nil end
	class = class or owner
	if not class or not classSpells[class] then return nil end
	local known = (id and classByID[id] == class and id) or (name and classSpells[class][name]) or nil
	if not known and owner == class then known = id end
	return known, class
end

local function UnitForGUID(guid)
	if not guid then return nil end
	if guid == UnitGUID("player") then return "player" end
	local cached = unitByGuid[guid]
	if cached and UnitGUID(cached) == guid then return cached end
	for i = 1, #UNIT_TOKENS do
		local token = UNIT_TOKENS[i]
		if UnitGUID(token) == guid then
			unitByGuid[guid] = token
			return token
		end
	end
	unitByGuid[guid] = nil
end

local function HasAura(unit, id)
	if not unit or not UnitAura or not UnitExists(unit) then return false end
	local name = SpellName(id)
	if not name then return false end
	return UnitAura(unit, name) ~= nil
end

local function Duration(unit, class, name)
	if class == "ROGUE" then return 1 end
	if class == "DRUID" and name == SpellName(768) then return 1 end
	if class == "HUNTER" then return name == SpellName(23989) and 1 or 1.5 end
	if class == "WARRIOR" then
		return (name == SpellName(7384) or name == SpellName(57823)) and 1 or 1.5
	end
	if class == "SHAMAN" and (name == SpellName(60103) or name == SpellName(17364)) then return 1.5 end
	if class == "WARLOCK" and name == SpellName(47847) then return 0.5 end
	if class == "PALADIN" and (name == SpellName(57774) or name == SpellName(53408)
		or name == SpellName(53407) or name == SpellName(61411)) then return 1.5 end
	if class == "DEATHKNIGHT" then return HasAura(unit, 48265) and 1 or 1.5 end
	for i = 1, #hasteAuras do
		if HasAura(unit, hasteAuras[i]) then return 1 end
	end
	return class and 1.3 or 1.5
end

local function BaseDuration(id)
	if not id or not GetSpellBaseCooldown then return nil end
	local ok, _, duration = pcall(GetSpellBaseCooldown, id)
	if ok and type(duration) == "number" and duration >= 0 and duration <= 2000 then
		return duration / 1000
	end
end

local function ResolveCast(guid, spellId, spellName)
	EnsureCatalog()
	if not spellName and spellId then spellName = SpellName(spellId) end
	if not spellName then return nil end
	local unit = UnitForGUID(guid)
	local class = unit and UnitClass and select(2, UnitClass(unit)) or nil
	local known, inferred = Resolve(class, spellName, spellId)
	class = class or inferred
	if not known then return nil end
	local triggered = K.NameplateGCDTriggeredSpells
	if triggered and (triggered[known] or triggered[spellId]) then return nil end
	local id = spellId or known
	if BaseDuration(id) == 0 then return nil end
	local _, _, icon = GetSpellInfo(id)
	if not icon then _, _, icon = GetSpellInfo(known) end
	if not icon then return nil end
	return { guid = guid, name = spellName, class = class, unit = unit, icon = icon, id = id }
end

local PlateName

local function IsPetGUID(guid)
	if type(guid) ~= "string" then return false end
	if match(guid, "^Pet%-") then return true end
	local high = upper(guid:sub(3, 5) or "")
	return high == "F14" or high == "F54"
end

local function IsPetToken(unit)
	if not unit then return false end
	return unit == "pet" or match(unit, "pet") ~= nil
end

local function IsPetPlate(plate, guid)
	if IsPetGUID(guid) or IsPetGUID(plate.guid) then return true end
	if IsPetToken(plate.unit) or IsPetToken(UnitForGUID(guid)) then return true end
	if plate.unitIcon then return true end
	local name = PlateName(plate)
	return name and PET_NAMES[BaseName(name)] == true
end

local function HideIcon(plate)
	if not plate then return end
	local gcd = plate.gcdIcon
	if gcd and gcd:IsShown() then gcd:Hide() end
	plate.gcdState = nil
	plate.gcdGUID = nil
end

local function Clear(guid)
	if not guid then return end
	states[guid] = nil
	casts[guid] = nil
	for plate in pairs(visiblePlates) do
		if plate.gcdGUID == guid then HideIcon(plate) end
	end
end

local function ClearAll()
	for guid in pairs(states) do Clear(guid) end
	wipe(casts)
	for plate in pairs(visiblePlates) do HideIcon(plate) end
end

local function Expire(now)
	for guid, state in pairs(states) do
		if now >= state.expires then
			states[guid] = nil
			for plate in pairs(visiblePlates) do
				if plate.gcdGUID == guid then HideIcon(plate) end
			end
		end
	end
	for guid, cast in pairs(casts) do
		if now >= cast.expires then
			casts[guid] = nil
		end
	end
end

local function RecordStart(guid, sourceName, spellId, spellName)
	if not guid or guid == UnitGUID("player") or guid == UnitGUID("vehicle") then return end
	local info = ResolveCast(guid, spellId, spellName)
	if not info then return end
	-- Remember cast-time spells only so their SPELL_CAST_SUCCESS is not taken for an instant.
	local now = GetTime()
	local cast = casts[guid]
	if not (cast and cast.name == info.name and now - cast.started < 0.15) then
		casts[guid] = { name = info.name, started = now, expires = now + 15 }
	end
end

local function RecordSuccess(guid, sourceName, spellId, spellName)
	if not guid or guid == UnitGUID("player") or guid == UnitGUID("vehicle") then return end
	local info = ResolveCast(guid, spellId, spellName)
	if not info then return end
	local now = GetTime()
	local cast, state = casts[guid], states[guid]
	if cast then
		if cast.name == info.name then
			casts[guid] = nil
			return
		end
		casts[guid] = nil
	end
	if state and state.name == info.name and now - state.start < 0.15 then
		state.sourceName = sourceName or state.sourceName
		return
	end
	local duration = Duration(info.unit, info.class, info.name)
	if duration <= 0 then return end
	states[guid] = {
		guid = guid, sourceName = sourceName, name = info.name, icon = info.icon,
		start = now, duration = duration, expires = now + duration,
	}
end

local function RecordFailed(guid, spellName)
	local cast = casts[guid]
	if cast and (not spellName or cast.name == spellName) then
		casts[guid] = nil
	end
end

local function RecordInterrupt(guid)
	if not guid then return end
	casts[guid] = nil
end

local events = CreateFrame("Frame")
events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_LEAVING_WORLD")
events:SetScript("OnEvent", function(_, event, ...)
	if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LEAVING_WORLD" then
		ClearAll()
		if event == "PLAYER_LEAVING_WORLD" then wipe(visiblePlates) end
		return
	end
	if not Enabled() then return end
	local timestamp, subevent, third = ...
	if subevent ~= "SPELL_CAST_START" and subevent ~= "SPELL_CAST_SUCCESS"
		and subevent ~= "SPELL_CAST_FAILED" and subevent ~= "SPELL_INTERRUPT"
		and subevent ~= "UNIT_DIED" and subevent ~= "UNIT_DESTROYED" then
		return
	end
	local sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellId, spellName
	if type(third) == "boolean" then
		sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellId, spellName = select(4, ...)
	else
		sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellId, spellName = third, select(4, ...)
	end
	if subevent == "UNIT_DIED" or subevent == "UNIT_DESTROYED" then
		Clear(destGUID)
	elseif subevent == "SPELL_INTERRUPT" then
		RecordInterrupt(destGUID)
	elseif subevent == "SPELL_CAST_START" then
		RecordStart(sourceGUID, sourceName, spellId, spellName)
	elseif subevent == "SPELL_CAST_SUCCESS" then
		RecordSuccess(sourceGUID, sourceName, spellId, spellName)
	elseif subevent == "SPELL_CAST_FAILED" then
		RecordFailed(sourceGUID, spellName)
	end
end)

PlateName = function(plate)
	local hp = plate.hp
	if not hp then return nil end
	if hp.oldname then
		local n = hp.oldname:GetText()
		if n and n ~= "" then return n end
	end
	return hp.name and hp.name:GetText()
end

local function FindPlateState(plate, now)
	local guid = plate.guid
	if not guid and plate.unit then guid = UnitGUID(plate.unit) end
	if guid then
		local state = states[guid]
		if state and now < state.expires and not (state.clearAt and now >= state.clearAt) then
			return state, guid
		end
	end
	local pname = BaseName(PlateName(plate))
	if not pname then return nil end
	local best, bestGuid
	for g, state in pairs(states) do
		if now < state.expires and not (state.clearAt and now >= state.clearAt)
			and BaseName(state.sourceName) == pname then
			if not best or state.start > best.start then
				best, bestGuid = state, g
			end
		end
	end
	return best, bestGuid
end

local function CreateGcdIcon(plate)
	local gcd = CreateFrame("Frame", nil, plate)
	gcd:EnableMouse(false)
	local icon = gcd:CreateTexture(nil, "BORDER")
	icon:SetAllPoints(gcd)
	icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	gcd.icon = icon
	local border = gcd:CreateTexture(nil, "ARTWORK")
	border:SetTexture(ICON_BORDER)
	border:SetAllPoints(gcd)
	gcd.border = border
	plate.gcdIcon = gcd
	return gcd
end

function K.NameplateGCD_Update(plate)
	if not plate or not plate.hp then return end
	visiblePlates[plate] = true
	local gcd = plate.gcdIcon
	if not Enabled() then
		if gcd then HideIcon(plate) end
		return
	end
	local now = GetTime()
	Expire(now)
	if not plate:IsShown() or plate.hide or plate.totemConcealed or plate.totemSuppressed
		or (plate.totem and plate.totem:IsShown()) then
		HideIcon(plate)
		return
	end
	local state, guid = FindPlateState(plate, now)
	if not state then
		HideIcon(plate)
		return
	end
	if C.Nameplate.GCDShowPets == false and IsPetPlate(plate, guid) then
		HideIcon(plate)
		return
	end
	gcd = gcd or CreateGcdIcon(plate)
	local size = max(12, min(64, tonumber(C.Nameplate.GCDSize) or DEFAULT_SIZE))
	if gcd.gcdSize ~= size then
		gcd:SetSize(size, size)
		gcd.gcdSize = size
	end
	local anchor = plate.hp
	local label = plate.arenaLabel
	if label and label.IsShown and label:IsShown() and label.GetText and (label:GetText() or "") ~= "" then
		anchor = label
	end
	if gcd.gcdAnchor ~= anchor then
		gcd:ClearAllPoints()
		gcd:SetPoint("RIGHT", anchor, "LEFT", -GAP, 0)
		gcd.gcdAnchor = anchor
	end
	local level = max(plate:GetFrameLevel(), plate.hp:GetFrameLevel()) + 5
	if gcd:GetFrameLevel() ~= level then gcd:SetFrameLevel(level) end
	if plate.gcdState ~= state then
		plate.gcdState = state
		plate.gcdGUID = guid
		gcd.icon:SetTexture(state.icon)
	end
	gcd:Show()
end

function K.NameplateGCD_OnPlateHide(plate)
	if not plate then return end
	visiblePlates[plate] = nil
	HideIcon(plate)
end

function K.NameplateGCD_OnBlacklisted(plate)
	if plate then HideIcon(plate) end
end

function K.NameplateGCD_Refresh()
	if not Enabled() then
		ClearAll()
		return
	end
	for plate in pairs(visiblePlates) do
		if plate.hp and plate:IsShown() then
			K.NameplateGCD_Update(plate)
		end
	end
end

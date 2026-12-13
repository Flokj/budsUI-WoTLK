local K, C, L, _ = select(2, ...):unpack()

-- FrostAtomUI Modules/NamePlates/ArenaIcons.lua: pet plates become icons in arenas.
-- Identification is by plate NAME against maps built from arena/party/pet units,
-- because a plate has no unit token most of the time.
local UnitName, UnitClass, UnitCreatureFamily = UnitName, UnitClass, UnitCreatureFamily
local GetSpellInfo = GetSpellInfo
local IsInInstance = IsInInstance
local wipe, pairs = wipe, pairs

local MAX_ARENA = 5
local MAX_PARTY = 4

local HUNTER_FAMILIES = {
	Ability_Hunter_Pet_Wolf = { "Wolf", "Волк" },
	Ability_Hunter_Pet_Cat = { "Cat", "Кошка" },
	Ability_Hunter_Pet_Spider = { "Spider", "Паук" },
	Ability_Hunter_Pet_Bear = { "Bear", "Медведь" },
	Ability_Hunter_Pet_Boar = { "Boar", "Вепрь" },
	Ability_Hunter_Pet_Crocolisk = { "Crocolisk", "Кроколиск" },
	Ability_Hunter_Pet_Vulture = { "Carrion Bird", "Падальщик" },
	Ability_Hunter_Pet_Crab = { "Crab", "Краб" },
	Ability_Hunter_Pet_Gorilla = { "Gorilla", "Горилла" },
	Ability_Hunter_Pet_Raptor = { "Raptor", "Ящер" },
	Ability_Hunter_Pet_TallStrider = { "Tallstrider", "Долгоног" },
	Ability_Hunter_Pet_Scorpid = { "Scorpid", "Скорпид" },
	Ability_Hunter_Pet_Turtle = { "Turtle", "Черепаха" },
	Ability_Hunter_Pet_Bat = { "Bat", "Летучая мышь" },
	Ability_Hunter_Pet_Hyena = { "Hyena", "Гиена" },
	Ability_Hunter_Pet_Owl = { "Bird of Prey", "Сова", "Хищная птица" },
	Ability_Hunter_Pet_WindSerpent = { "Wind Serpent", "Крылатый змей" },
	Ability_Hunter_Pet_DragonHawk = { "Dragonhawk", "Дракондор" },
	Ability_Hunter_Pet_Ravager = { "Ravager", "Опустошитель" },
	Ability_Hunter_Pet_WarpStalker = { "Warp Stalker", "Прыгуана" },
	Ability_Hunter_Pet_Sporebat = { "Sporebat", "Спороскат" },
	Ability_Hunter_Pet_NetherRay = { "Nether Ray", "Скат Пустоты" },
	Spell_Nature_GuardianWard = { "Serpent", "Змей" },
	Ability_Hunter_Pet_Moth = { "Moth", "Мотылек" },
	Ability_Hunter_Pet_Chimera = { "Chimaera", "Химера" },
	Ability_Hunter_Pet_Devilsaur = { "Devilsaur", "Дьявозавр" },
	Ability_Hunter_Pet_Silithid = { "Silithid", "Силитид" },
	Ability_Hunter_Pet_Worm = { "Worm", "Червь" },
	Ability_Hunter_Pet_Rhino = { "Rhino", "Люторог" },
	Ability_Hunter_Pet_Wasp = { "Wasp", "Оса" },
	Ability_Hunter_Pet_CoreHound = { "Core Hound", "Гончая Недр" },
	Ability_Druid_PrimalPrecision = { "Spirit Beast", "Дух зверя" },
}

local DEMONS = {
	[688] = { "Imp", "Бес" },
	[697] = { "Voidwalker", "Демон Бездны" },
	[712] = { "Succubus", "Суккуб" },
	[691] = { "Felhunter", "Охотник Скверны" },
	[30146] = { "Felguard", "Страж Скверны" },
}

local HUNTER_PET_ICON = select(3, GetSpellInfo(883))
local GHOUL_ICON = select(3, GetSpellInfo(46584))
local WATER_ELEMENTAL_ICON = select(3, GetSpellInfo(31687))
local GARGOYLE_ICON = select(3, GetSpellInfo(49206))

local GUARDIANS = {
	["Ebon Gargoyle"] = GARGOYLE_ICON,
	["Вороная горгулья"] = GARGOYLE_ICON,
}

local familyIcons = {}
for icon, names in pairs(HUNTER_FAMILIES) do
	for i = 1, #names do
		familyIcons[names[i]] = "Interface\\Icons\\" .. icon
	end
end

local demonIcons = {}
for spellId, names in pairs(DEMONS) do
	local icon = select(3, GetSpellInfo(spellId))
	for i = 1, #names do
		demonIcons[names[i]] = icon
	end
end

local ARENA_UNITS, ARENA_PET_UNITS = {}, {}
local PARTY_UNITS, PARTY_PET_UNITS = {}, {}
for i = 1, MAX_ARENA do
	ARENA_UNITS[i] = "arena" .. i
	ARENA_PET_UNITS[i] = "arenapet" .. i
end
for i = 1, MAX_PARTY do
	PARTY_UNITS[i] = "party" .. i
	PARTY_PET_UNITS[i] = "partypet" .. i
end

local inArena = false
local pets = { friendly = {}, hostile = {} }
-- bumped whenever the scanned unit maps change, so plates re-identify only then
local version = 0

function K.NameplateUnitIcons_Version()
	return version
end

local function petIcon(unit, owner)
	local _, class = UnitClass(owner)
	if class == "HUNTER" then
		return familyIcons[UnitCreatureFamily(unit)] or HUNTER_PET_ICON
	elseif class == "WARLOCK" then
		return demonIcons[UnitCreatureFamily(unit)]
	elseif class == "DEATHKNIGHT" then
		return GHOUL_ICON
	elseif class == "MAGE" then
		return WATER_ELEMENTAL_ICON
	end
end

local function unitName(unit)
	local name = UnitName(unit)
	if name and name ~= UNKNOWN and name ~= "" then
		return name
	end
end

local function remember(map, name, value)
	if map[name] ~= value then
		map[name] = value
		version = version + 1
	end
end

local function scanPet(unit, owner, side)
	local name = unitName(unit)
	if name then
		remember(pets[side], name, petIcon(unit, owner))
	end
end

local function scan()
	if not inArena then
		return
	end
	scanPet("pet", "player", "friendly")
	for i = 1, MAX_PARTY do
		scanPet(PARTY_PET_UNITS[i], PARTY_UNITS[i], "friendly")
	end
	for i = 1, MAX_ARENA do
		scanPet(ARENA_PET_UNITS[i], ARENA_UNITS[i], "hostile")
	end
end

local function plateName(plate)
	local hp = plate.hp
	if hp and hp.oldname then
		return hp.oldname:GetText()
	end
end

-- Pet/guardian nameplates become icons (FrostAtomUI ArenaIcons, arena only)
function K.NameplateUnitIcons_Identify(plate)
	if not plate or not C.Nameplate.PetIcons then
		return
	end
	local _, instanceType = IsInInstance()
	if instanceType ~= "arena" then
		return
	end
	local name = plateName(plate)
	if not name or name == "" then
		return
	end
	local friendly
	if plate.unit and UnitExists(plate.unit) then
		friendly = UnitIsFriend(plate.unit, "player")
	else
		friendly = plate.plateReaction == "friendly"
	end
	if friendly and not C.Nameplate.PetIconsFriendly then
		return
	end
	if not friendly and not C.Nameplate.PetIconsEnemy then
		return
	end
	local side = friendly and "friendly" or "hostile"
	local icon = pets[side][name] or GUARDIANS[name]
	if icon then
		return icon, nil, C.Nameplate.PetIconSize or 22
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PARTY_MEMBERS_CHANGED")
events:RegisterEvent("ARENA_OPPONENT_UPDATE")
events:RegisterEvent("UNIT_PET")
events:RegisterEvent("UNIT_NAME_UPDATE")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" then
		local _, instanceType = IsInInstance()
		inArena = instanceType == "arena"
		wipe(pets.friendly)
		wipe(pets.hostile)
		version = version + 1
	end
	scan()
end)

local _, instanceType = IsInInstance()
inArena = instanceType == "arena"
scan()

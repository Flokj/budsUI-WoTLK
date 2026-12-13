local K, C, L, _ = select(2, ...):unpack()

local ClassIcons = {}
K.ClassIcons = ClassIcons

local CLASS_ICONS = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
local TRIM = 0.07
local SPELL_TRIM = 0.08
local CLASS_TRIM = 0.1

local SPEC_ICONS = {
	DEATHKNIGHT = {
		"Spell_Deathknight_BloodPresence",
		"Spell_Deathknight_FrostPresence",
		"Spell_Deathknight_UnholyPresence",
	},
	DRUID = { "Spell_Nature_StarFall", "Ability_Racial_BearForm", "Spell_Nature_HealingTouch" },
	HUNTER = { "Ability_Hunter_BeastTaming", "Ability_Marksmanship", "Ability_Hunter_SwiftStrike" },
	MAGE = { "Spell_Holy_MagicalSentry", "Spell_Fire_FlameBolt", "Spell_Frost_FrostBolt02" },
	PALADIN = { "Spell_Holy_HolyBolt", "Spell_Holy_DevotionAura", "Spell_Holy_AuraOfLight" },
	PRIEST = { "Spell_Holy_WordFortitude", "Spell_Holy_GuardianSpirit", "Spell_Shadow_ShadowWordPain" },
	ROGUE = { "Ability_Rogue_Eviscerate", "Ability_BackStab", "Ability_Stealth" },
	SHAMAN = { "Spell_Nature_Lightning", "Spell_Nature_LightningShield", "Spell_Nature_MagicImmunity" },
	WARLOCK = { "Spell_Shadow_DeathCoil", "Spell_Shadow_Metamorphosis", "Spell_Shadow_RainOfFire" },
	WARRIOR = { "Ability_Warrior_SavageBlow", "Ability_Warrior_InnerRage", "Ability_Warrior_DefensiveStance" },
}

for _, icons in pairs(SPEC_ICONS) do
	for i = 1, #icons do
		icons[i] = "Interface\\Icons\\" .. icons[i]
	end
end

local function trimCoords(trim)
	local result = {}
	for class, coords in pairs(CLASS_ICON_TCOORDS) do
		local l, r, t, b = unpack(coords)
		local w, h = (r - l) * trim, (b - t) * trim
		result[class] = { l + w, r - w, t + h, b - h }
	end
	return result
end

local classCoords = trimCoords(TRIM)
local innerClassCoords = trimCoords(CLASS_TRIM)

ClassIcons.TEXTURE = CLASS_ICONS
ClassIcons.TRIM = TRIM
ClassIcons.SPELL_TRIM = SPELL_TRIM
ClassIcons.coords = classCoords
ClassIcons.specIcons = SPEC_ICONS

local function specIconFor(class, spec)
	local icons = class and spec and SPEC_ICONS[class]
	return icons and icons[spec]
end

function ClassIcons.SetClassTexture(texture, class, spec)
	local coords = class and innerClassCoords[class]
	if not coords then
		return false
	end
	local specIcon = specIconFor(class, spec)
	if specIcon then
		texture:SetTexture(specIcon)
		texture:SetTexCoord(SPELL_TRIM, 1 - SPELL_TRIM, SPELL_TRIM, 1 - SPELL_TRIM)
	else
		texture:SetTexture(CLASS_ICONS)
		texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
	end
	return true
end

-- budsUI_Config :: Pages/CombatText.lua

local _, ns = ...

local function T(option, label, extra)
	local entry = { group = "CombatText", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

local function Apply()
	local K = ns.Engine()
	if K and K.CombatText_Refresh then
		K.CombatText_Refresh()
	end
end

local function A(extra)
	if not extra then extra = {} end
	extra.apply = Apply
	return extra
end

local JUSTIFY_VALUES = {
	{ "RIGHT", "Right" },
	{ "LEFT", "Left" },
	{ "CENTER", "Center" },
}

local function FontValues()
	local list, seen = {}, {}
	local C = ns.LiveConfig()
	local current = {}
	if C and C.CombatText then
		current[1] = C.CombatText.DamageFont
		current[2] = C.CombatText.Font
	end
	local function add(path, label)
		if type(path) ~= "string" or path == "" then return end
		for i = 1, #current do
			local cur = current[i]
			if type(cur) == "string" and cur:lower() == path:lower() then
				path = cur
				break
			end
		end
		if seen[path] then return end
		seen[path] = true
		list[#list + 1] = { path, label or path:match("([^\\/]+)$") or path }
	end
	if ns.FontValues then
		for _, item in ipairs(ns.FontValues()) do
			add(item[1], item[2])
		end
	end
	for i = 1, #current do
		add(current[i])
	end
	return list
end

ns.RegisterPage({
	key = "CombatText",
	name = L_GUI_COMBATTEXT or "Combat text",
	order = 10.5,
	schema = {
		{ header = L_GUI_COMBATTEXT or "Combat text" },
		T("Enable", L_GUI_COMBATTEXT_ENABLE or "Enable", A({
			type = "toggle",
			desc = "Own frame with outgoing damage and healing numbers (xCT).",
		})),
		T("Test", L_GUI_COMBATTEXT_TEST or "Test", {
			type = "execute", text = L_GUI_COMBATTEXT_TEST_BUTTON or "Toggle", noReset = true,
			enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_TEST_DESC or "Push sample outgoing damage and healing through the frame.",
			func = function()
				local K = ns.Engine()
				if K and K.CombatText_ToggleTest then K.CombatText_ToggleTest() end
			end,
		}),
		T("BlizzNumbers", L_GUI_COMBATTEXT_BLIZZ or "Blizzard damage numbers", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_BLIZZ_DESC or "Keep the game's own damage and healing numbers above units; when off, only this module draws them.",
		})),
		T("DamageStyle", L_GUI_COMBATTEXT_DAMAGESTYLE or "Blizzard damage font", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_DAMAGESTYLE_DESC or "Use the damage font below for the game's own floating numbers.",
		})),
		T("DamageFont", L_GUI_COMBATTEXT_DAMAGEFONT or "Blizzard damage font", A({
			type = "select", width = 240, values = FontValues,
			enabledBy = { "CombatText.Enable", "CombatText.DamageStyle" },
		})),

		{ header = L_GUI_COMBATTEXT_SECTION_OUT or "Outgoing events" },
		T("Damage", L_GUI_COMBATTEXT_DAMAGE or "Damage", A({
			type = "toggle", enabledBy = "CombatText.Enable",
		})),
		T("Healing", L_GUI_COMBATTEXT_HEALING or "Healing", A({
			type = "toggle", enabledBy = "CombatText.Enable",
		})),
		T("ShowHots", L_GUI_COMBATTEXT_SHOWHOTS or "Healing over time", A({
			type = "toggle", enabledBy = "CombatText.Enable",
		})),
		T("DamageColor", L_GUI_COMBATTEXT_DAMAGECOLOR or "Color damage by school", A({
			type = "toggle", enabledBy = "CombatText.Enable",
		})),
		T("Icons", L_GUI_COMBATTEXT_ICONS or "Spell icons", A({
			type = "toggle", enabledBy = "CombatText.Enable",
		})),
		T("IconSize", L_GUI_COMBATTEXT_ICONSIZE or "Icon size", A({
			type = "number", min = 12, max = 64, step = 1,
			enabledBy = { "CombatText.Enable", "CombatText.Icons" },
		})),
		T("PetDamage", L_GUI_COMBATTEXT_PET or "Pet damage", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.Damage" },
		})),
		T("DotDamage", L_GUI_COMBATTEXT_DOT or "Damage over time", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.Damage" },
		})),
		T("Threshold", L_GUI_COMBATTEXT_THRESHOLD or "Minimum damage", A({
			type = "number", min = 0, max = 100000, step = 50,
			enabledBy = { "CombatText.Enable", "CombatText.Damage" },
		})),
		T("HealThreshold", L_GUI_COMBATTEXT_HEALTHRESHOLD or "Minimum healing", A({
			type = "number", min = 0, max = 100000, step = 50,
			enabledBy = { "CombatText.Enable", "CombatText.Healing" },
		})),
		T("CritPrefix", L_GUI_COMBATTEXT_CRITPREFIX or "Crit prefix", A({
			type = "string", width = 140, maxLetters = 40, enabledBy = "CombatText.Enable",
		})),
		T("CritPostfix", L_GUI_COMBATTEXT_CRITPOSTFIX or "Crit postfix", A({
			type = "string", width = 140, maxLetters = 40, enabledBy = "CombatText.Enable",
		})),
		T("ShowOverkill", L_GUI_COMBATTEXT_SHOW_OVERKILL or "Show overkill", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.Damage" },
		})),
		T("ShowOverheal", L_GUI_COMBATTEXT_SHOW_OVERHEAL or "Show overheal", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_SHOW_OVERHEAL_DESC or "Show overheal in the heal amount; when off, only effective healing is shown.",
		})),
		T("ShowOverhealSuffix", L_GUI_COMBATTEXT_SHOW_OVERHEAL_SUFFIX or "Show overheal suffix", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.ShowOverheal" },
			desc = L_GUI_COMBATTEXT_SHOW_OVERHEAL_SUFFIX_DESC or "Append (overheal X) to the heal line.",
		})),

		{ header = L_GUI_COMBATTEXT_SECTION_IN_DMG or "Incoming damage" },
		T("IncomingDamage", L_GUI_COMBATTEXT_IN_DMG or "Show incoming damage", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_IN_DMG_DESC or "Damage taken appears in its own frame with its own mover.",
		})),
		T("IncomingDamageThreshold", L_GUI_COMBATTEXT_IN_DMG_THRESHOLD or "Minimum incoming damage", A({
			type = "number", min = 0, max = 100000, step = 50,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingDamage" },
		})),
		T("IncomingDamageWidth", L_GUI_COMBATTEXT_IN_DMG_WIDTH or "Incoming damage width", A({
			type = "number", min = 64, max = 768, step = 4,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingDamage" },
		})),
		T("IncomingDamageHeight", L_GUI_COMBATTEXT_IN_DMG_HEIGHT or "Incoming damage height", A({
			type = "number", min = 64, max = 768, step = 4,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingDamage" },
		})),
		T("IncomingDamageFontSize", L_GUI_COMBATTEXT_IN_DMG_FONTSIZE or "Incoming damage font size", A({
			type = "number", min = 8, max = 48, step = 1,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingDamage" },
		})),
		T("IncomingDamageIconSize", L_GUI_COMBATTEXT_IN_DMG_ICONSIZE or "Incoming damage icon size", A({
			type = "number", min = 12, max = 64, step = 1,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingDamage", "CombatText.Icons" },
		})),
		T("IncomingDamageJustify", L_GUI_COMBATTEXT_JUSTIFY_IN_DMG or "Incoming damage justify", A({
			type = "select", width = 120,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingDamage" },
			values = JUSTIFY_VALUES,
		})),

		{ header = L_GUI_COMBATTEXT_SECTION_IN_HEAL or "Incoming healing" },
		T("IncomingHealing", L_GUI_COMBATTEXT_IN_HEAL or "Show incoming healing", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_IN_HEAL_DESC or "Heals received appear in their own frame with healer names.",
		})),
		T("IncomingHealingThreshold", L_GUI_COMBATTEXT_IN_HEAL_THRESHOLD or "Minimum incoming healing", A({
			type = "number", min = 0, max = 100000, step = 50,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
		})),
		T("IncomingHealingWidth", L_GUI_COMBATTEXT_IN_HEAL_WIDTH or "Incoming healing width", A({
			type = "number", min = 64, max = 768, step = 4,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
		})),
		T("IncomingHealingHeight", L_GUI_COMBATTEXT_IN_HEAL_HEIGHT or "Incoming healing height", A({
			type = "number", min = 64, max = 768, step = 4,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
		})),
		T("IncomingHealingFontSize", L_GUI_COMBATTEXT_IN_HEAL_FONTSIZE or "Incoming healing font size", A({
			type = "number", min = 8, max = 48, step = 1,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
		})),
		T("IncomingHealingIconSize", L_GUI_COMBATTEXT_IN_HEAL_ICONSIZE or "Incoming healing icon size", A({
			type = "number", min = 12, max = 64, step = 1,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing", "CombatText.Icons" },
		})),
		T("IncomingHealingJustify", L_GUI_COMBATTEXT_JUSTIFY_IN_HEAL or "Incoming healing justify", A({
			type = "select", width = 120,
			enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
			values = JUSTIFY_VALUES,
		})),
		T("MergeHealing", L_GUI_COMBATTEXT_HEAL_MERGE or "Merge HoT ticks", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
			desc = L_GUI_COMBATTEXT_HEAL_MERGE_DESC or "Combine repeated ticks of the same HoT spell from the same healer into one line. Direct heals are never merged.",
		})),
		T("IncomingHealNames", L_GUI_COMBATTEXT_HEAL_NAMES or "Show healer names", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing" },
		})),
		T("IncomingHealClassColor", L_GUI_COMBATTEXT_HEAL_CLASS_COLOR or "Class-color healer names", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing", "CombatText.IncomingHealNames" },
		})),
		T("IncomingHealStripRealm", L_GUI_COMBATTEXT_HEAL_STRIP_REALM or "Strip realm names", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.IncomingHealing", "CombatText.IncomingHealNames" },
		})),

		{ header = L_GUI_COMBATTEXT_SECTION_LOOK or "Frame" },
		T("Font", L_GUI_COMBATTEXT_FONT or "Font", A({
			type = "select", width = 240, values = FontValues, enabledBy = "CombatText.Enable",
		})),
		T("FontSize", L_GUI_COMBATTEXT_FONTSIZE or "Font size", A({
			type = "number", min = 8, max = 48, step = 1, enabledBy = "CombatText.Enable",
		})),
		T("FontStyle", L_GUI_COMBATTEXT_FONTSTYLE or "Outline", A({
			type = "select", width = 140, enabledBy = "CombatText.Enable",
			values = {
				{ "OUTLINE", "OUTLINE" },
				{ "THINOUTLINE", "THINOUTLINE" },
				{ "THICKOUTLINE", "THICKOUTLINE" },
				{ "MONOCHROME", "MONOCHROME" },
				{ "", "None" },
			},
		})),
		T("DamageFontSize", L_GUI_COMBATTEXT_DAMAGEFONTSIZE or "Text size override", A({
			type = "number", min = 0, max = 64, step = 1, enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_DAMAGEFONTSIZE_DESC or "0 scales the text with the icon size; a number sets it directly.",
		})),
		T("TimeVisible", L_GUI_COMBATTEXT_TIMEVISIBLE or "Time visible", A({
			type = "number", min = 1, max = 10, step = 1, unit = "s", enabledBy = "CombatText.Enable",
		})),
		T("Scrollable", L_GUI_COMBATTEXT_SCROLLABLE or "Scrollable", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_SCROLLABLE_DESC or "Mouse wheel scrolls old lines; when off the frame keeps as many lines as fit its height.",
		})),
		T("MaxLines", L_GUI_COMBATTEXT_MAXLINES or "Max lines", A({
			type = "number", min = 2, max = 256, step = 2,
			enabledBy = { "CombatText.Enable", "CombatText.Scrollable" },
		})),
		T("Justify", L_GUI_COMBATTEXT_JUSTIFY_OUT or "Outgoing justify", A({
			type = "select", width = 120, enabledBy = "CombatText.Enable",
			values = JUSTIFY_VALUES,
		})),
		T("Width", L_GUI_COMBATTEXT_WIDTH or "Width", A({
			type = "number", min = 64, max = 768, step = 4, enabledBy = "CombatText.Enable",
		})),
		T("Height", L_GUI_COMBATTEXT_HEIGHT or "Height", A({
			type = "number", min = 64, max = 768, step = 4, enabledBy = "CombatText.Enable",
		})),

		{ header = L_GUI_COMBATTEXT_SECTION_NUMBERS or "Numbers" },
		T("Abbreviate", L_GUI_COMBATTEXT_ABBREVIATE or "Abbreviate numbers", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_ABBREVIATE_DESC or "Show 12.3K / 1.2M instead of full numbers.",
		})),
		T("AbbreviateDecimal", L_GUI_COMBATTEXT_ABBREVIATE_DECIMAL or "Decimal in abbreviations", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.Abbreviate" },
		})),
		T("SeparateThousands", L_GUI_COMBATTEXT_SEPARATE_THOUSANDS or "Thousands separator", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_SEPARATE_THOUSANDS_DESC or "Use commas as thousands separators when abbreviations are off.",
		})),

		{ header = L_GUI_COMBATTEXT_SECTION_SPAM or "Spam merge" },
		T("MergeAoeSpam", L_GUI_COMBATTEXT_MERGE or "Merge periodic spam", A({
			type = "toggle", enabledBy = "CombatText.Enable",
		})),
		T("MergeAoeSpamTime", L_GUI_COMBATTEXT_MERGETIME or "Merge window", A({
			type = "number", min = 1, max = 10, step = 1, unit = "s",
			enabledBy = { "CombatText.Enable", "CombatText.MergeAoeSpam" },
			desc = "Fallback window for spells without a per-spell merge interval and for merged incoming heals.",
		})),
		T("MergeSwings", L_GUI_COMBATTEXT_MERGE_SWINGS or "Merge auto-attack swings", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.Damage" },
		})),
		T("MergeRanged", L_GUI_COMBATTEXT_MERGE_RANGED or "Merge Auto Shot hits", A({
			type = "toggle", enabledBy = { "CombatText.Enable", "CombatText.Damage" },
		})),
		T("StopVespam", L_GUI_COMBATTEXT_STOPVESPAM or "Hide shadowform heals", A({
			type = "toggle", enabledBy = "CombatText.Enable",
			desc = L_GUI_COMBATTEXT_STOPVESPAM_DESC or "Priest only: turn Blizzard healing numbers off in Shadowform.",
		})),
	},
})

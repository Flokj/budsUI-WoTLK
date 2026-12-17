-- budsUI_Config :: Pages/Blizzard.lua

local _, ns = ...

local function T(option, label, extra)
	local entry = { group = "Blizzard", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

ns.RegisterPage({
	key = "Blizzard",
	name = L_GUI_BLIZZARD or "Blizzard",
	order = 7,
	schema = {
		{ header = L_GUI_BLIZZARD or "Blizzard" },
		{
			description = "Styling and improvements for default Blizzard frames.",
		},
		T("CaptureBar", L_GUI_BLIZZARD_CAPTUREBAR or "Capture bar", {
			type = "toggle",
			desc = "Style & move World state Capture bar.",
		}),
		T("ClassColor", L_GUI_BLIZZARD_CLASS_COLOR or "Class colors", {
			type = "toggle",
			desc = "Colorize player names by their class in friend list, who list, guild list, etc.",
		}),
		T("Durability", L_GUI_BLIZZARD_DURABILITY or "Durability meter", {
			type = "toggle",
			desc = "Show standalone durability meter.",
		}),
		T("EnhanceProfessions", L_GUI_BLIZZARD_ENHANCE_PROFESSIONS or "Enhanced professions", {
			type = "toggle", reload = true,
			desc = "Enhanced profession window (double-wide, more recipes).",
		}),
		T("ProfessionTabs", L_GUI_BLIZZARD_PROFESSION_TABS or "Profession switch tabs", {
			type = "toggle",
			desc = "Sidebar with your other professions next to the profession window; click a tab to switch.",
			apply = function()
				local K = ns.Engine()
				if K and K.ApplyProfessionTabs then K.ApplyProfessionTabs() end
			end,
		}),
		T("EnhanceTrainers", L_GUI_BLIZZARD_ENHANCE_TRAINERS or "Enhanced trainers", {
			type = "toggle", reload = true,
			desc = "Enhanced trainer window (double-wide, more skills).",
		}),
		T("TrainAllButton", L_GUI_BLIZZARD_TRAIN_ALL or "Train All button", {
			type = "toggle",
			desc = "Show Train All button in the trainer window.",
			enabledBy = "Blizzard.EnhanceTrainers",
		}),
		T("MoveAchievements", L_GUI_BLIZZARD_ACHIEVEMENTS or "Achievements", {
			type = "toggle",
			desc = "Style & move Achievement frame.",
		}),
		T("Reputations", L_GUI_BLIZZARD_REPUTATIONS or "Reputations", {
			type = "toggle",
			desc = "Display reputation rewards for quests.",
		}),
		T("SpellBook", L_GUI_BLIZZARD_SPELLBOOK or "Spellbook", {
			type = "toggle", reload = true,
			desc = "Replaces the spellbook: all tabs + pet book in one window, 4 columns, search, hide passive",
		}),
		T("SpellBookHidePassive", L_SPELLBOOK_HIDE_PASSIVE or "Hide passive abilities", {
			type = "toggle",
			desc = "Hide passive abilities in the replacement spellbook.",
			enabledBy = "Blizzard.SpellBook",
		}),
		T("SpellBookHideAuras", L_SPELLBOOK_HIDE_AURAS or "Hide auras", {
			type = "toggle",
			desc = "Hide paladin auras in the replacement spellbook.",
			enabledBy = "Blizzard.SpellBook",
		}),
		T("SpellBookHideTotems", L_SPELLBOOK_HIDE_TOTEMS or "Hide totems", {
			type = "toggle",
			desc = "Hide shaman totems in the replacement spellbook.",
			enabledBy = "Blizzard.SpellBook",
		}),
		T("TalentFrame", L_GUI_BLIZZARD_TALENTFRAME or "Talent Frame", {
			type = "toggle",
			reload = true,
			desc = "Replaces the talent window: all three trees side by side with glyphs, dual spec, pet talents, talent codes.",
		}),
	},
})

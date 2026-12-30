-- budsUI_Config :: Pages/Misc.lua

local _, ns = ...

local function T(option, label, extra)
	local entry = { group = "Misc", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

local function TM(option, label, extra)
	local entry = { group = "ThreatMeter", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

local function D(option, label, extra)
	local entry = { group = "Dispel", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

ns.RegisterPage({
	key = "Misc",
	name = L_GUI_MISC or "Miscellaneous",
	order = 15,
	schema = {
		{ header = L_GUI_MISC or "Miscellaneous" },
		T("ItemLevel", L_GUI_MISC_ITEM_LEVEL or "Item level on slots", {
			type = "toggle",
			desc = "Item level on character slot buttons.",
		}),
		T("AlreadyKnown", L_GUI_MISC_ALREADY_KNOWN or "Already known", {
			type = "toggle",
			desc = "Colorizes recipes, mounts & pets that are already known.",
		}),
		T("EnhancedMail", L_GUI_MISC_ENCHANCED_MAIL or "Enhanced mail", {
			type = "toggle",
			desc = "Adds a take all button to your mail frame.",
		}),
		T("HatTrick", L_GUI_MISC_HATTRICK or "Helm & cloak toggles", {
			type = "toggle",
			desc = "Adds checkboxes to toggle the helm & cloak settings.",
		}),
		T("DurabilityWarning", L_GUI_MISC_DURABILITY_WARNINIG or "Durability warning", {
			type = "toggle",
			desc = "Helps remind you to repair your gear when it is close to being broken.",
		}),
		T("BGSpam", L_GUI_MISC_HIDE_BG_SPAM or "Hide BG spam", {
			type = "toggle",
			desc = "Disables all center-screen boss emotes at the event level (Arathi Basin spam, raid emotes).",
		}),
		T("HideZoneText", L_GUI_MISC_HIDE_ZONE_TEXT or "Hide zone text", {
			type = "toggle",
			desc = "Hides the zone and sub-zone announcement banners when changing areas (applies right away).",
			apply = function()
				local K = ns.Engine()
				if K and K.ApplyZoneText then K.ApplyZoneText() end
			end,
		}),
		T("AFKCamera", L_GUI_MISC_SPIN_CAMERA or "AFK spin camera", {
			type = "toggle",
			desc = "Spin camera while afk.",
		}),
		T("PvPTimer", L_GUI_MISC_PVP_TIMER or "PvP timer", {
			type = "toggle",
			desc = "Retail-style PvP start timer (BG/arena countdown with big numbers).",
		}),
		T("Armory", L_GUI_MISC_ARMORY_LINK or "Armory link", {
			type = "toggle", advanced = true,
			desc = "Add Armory link in UnitPopupMenus (it can break UnitPopupMenus).",
		}),
		T("InviteKeyword", L_GUI_MISC_INVKEYWORD or "Invite keyword", {
			type = "string", width = 120, maxLetters = 16,
			desc = "Short keyword for invite (/ainv).",
		}),
		T("SpeedyLoad", L_GUI_MISC_SPEEDYLOAD or "Speedy load", {
			type = "toggle", advanced = true, reload = true,
			desc = "Disable certain events during loading screens to drastically improve loading times.",
		}),
		T("CombatLogFix", L_GUI_MISC_COMBATLOG_FIX or "Combat log freeze fix", {
			type = "toggle", advanced = true,
			desc = "Recovers from client-side combat log buffer stalls after casts in instances, dungeons and arenas (seen on WoW Circle and Warmane).",
		}),
		{ header = L_GUI_MISC_COMBAT_ALERT or "Combat alert" },
		T("CombatAlert", L_GUI_MISC_COMBAT_ALERT or "Combat alert", {
			type = "toggle",
			desc = "Flash a message when entering or leaving combat.",
		}),
		T("CombatAlertEnterText", L_GUI_MISC_COMBAT_ALERT_ENTER_TEXT or "Enter combat text", {
			type = "string", width = 120, maxLetters = 40, enabledBy = "Misc.CombatAlert",
		}),
		T("CombatAlertLeaveText", L_GUI_MISC_COMBAT_ALERT_LEAVE_TEXT or "Leave combat text", {
			type = "string", width = 120, maxLetters = 40, enabledBy = "Misc.CombatAlert",
		}),
		T("CombatAlertEnterColor", L_GUI_MISC_COMBAT_ALERT_ENTER_COLOR or "Enter combat color", {
			type = "color", enabledBy = "Misc.CombatAlert",
		}),
		T("CombatAlertLeaveColor", L_GUI_MISC_COMBAT_ALERT_LEAVE_COLOR or "Leave combat color", {
			type = "color", enabledBy = "Misc.CombatAlert",
		}),
		T("CombatAlertTest", L_GUI_MISC_COMBAT_ALERT_TEST or "Test combat alert", {
			type = "execute", text = "Show", noReset = true, enabledBy = "Misc.CombatAlert",
			desc = "Show the enter combat message once.",
			func = function()
				if _G["budsUICombatAlertTest"] then
					_G["budsUICombatAlertTest"]()
				end
			end,
		}),
		{ header = L_GUI_MISC_FADE or "Fading" },
		T("MicroMenuFade", L_GUI_MISC_MICRO_FADE or "Micro menu / bag fade", {
			type = "toggle",
			desc = "Fade the micro menu and bag button out on mouseover (FrostAtomUI-style).",
		}),
		{ header = L_GUI_THREATMETER or "Threat Meter" },
		TM("Enable", L_GUI_THREATMETER_ENABLE or "Enable", {
			type = "toggle",
			desc = "Enable threat meter on your target.",
		}),
		TM("Test", L_GUI_THREATMETER_TEST or "Test", {
			type = "execute", text = L_GUI_THREATMETER_TEST_BUTTON or "Toggle", noReset = true,
			enabledBy = "ThreatMeter.Enable",
			desc = L_GUI_THREATMETER_TEST_DESC or "Show sample bars with spec and class icons.",
			func = function()
				local K = ns.Engine()
				if K and K.ThreatMeter_ToggleTest then K.ThreatMeter_ToggleTest() end
			end,
		}),
		TM("Width", L_GUI_THREATMETER_WIDTH or "Bar width", {
			type = "number", min = 100, max = 400, step = 1,
			enabledBy = "ThreatMeter.Enable",
		}),
		TM("Height", L_GUI_THREATMETER_HEIGHT or "Bar height", {
			type = "number", min = 8, max = 40, step = 1,
			enabledBy = "ThreatMeter.Enable",
		}),
		TM("MaxBars", L_GUI_THREATMETER_MAXBARS or "Max bars", {
			type = "number", min = 1, max = 10, step = 1,
			enabledBy = "ThreatMeter.Enable",
			desc = "Max bars shown.",
		}),
		TM("Spacing", L_GUI_THREATMETER_SPACING or "Spacing", {
			type = "number", min = 0, max = 20, step = 1,
			enabledBy = "ThreatMeter.Enable",
			desc = "Spacing between bars.",
		}),
		TM("FontSize", L_GUI_THREATMETER_FONTSIZE or "Font size", {
			type = "number", min = 8, max = 24, step = 1,
			enabledBy = "ThreatMeter.Enable",
		}),
		{ header = L_GUI_DISPEL or "Dispel display" },
		D("Enable", L_GUI_DISPEL_ENABLE or "Enable dispel display", {
			type = "toggle",
			desc = "Show dispels, failed dispels and interrupts on screen.",
		}),
		D("Test", L_GUI_DISPEL_TEST or "Test", {
			type = "execute", text = L_GUI_DISPEL_TEST_BUTTON or "Toggle", noReset = true,
			enabledBy = "Dispel.Enable",
			desc = L_GUI_DISPEL_TEST_DESC or "Show sample dispel messages.",
			func = function()
				local K = ns.Engine()
				if K and K.Dispel_ToggleTest then K.Dispel_ToggleTest() end
			end,
		}),
		D("Width", L_GUI_DISPEL_WIDTH or "Width", {
			type = "number", min = 120, max = 800, step = 1,
			enabledBy = "Dispel.Enable",
		}),
		D("FontSize", L_GUI_DISPEL_FONTSIZE or "Font size", {
			type = "number", min = 8, max = 32, step = 1,
			enabledBy = "Dispel.Enable",
		}),
		D("Duration", L_GUI_DISPEL_DURATION or "Duration", {
			type = "number", min = 0.5, max = 10, step = 0.5, unit = "s",
			enabledBy = "Dispel.Enable",
		}),
		D("MaxLines", L_GUI_DISPEL_MAXLINES or "Max lines", {
			type = "number", min = 1, max = 5, step = 1,
			enabledBy = "Dispel.Enable",
		}),
		D("ShowIcon", L_GUI_DISPEL_SHOWICON or "Show icons", {
			type = "toggle", enabledBy = "Dispel.Enable",
		}),
		D("IconSize", L_GUI_DISPEL_ICONSIZE or "Icon size", {
			type = "number", min = 8, max = 64, step = 1,
			enabledBy = { "Dispel.Enable", "Dispel.ShowIcon" },
		}),
		D("IconSide", L_GUI_DISPEL_ICONSIDE or "Icon side", {
			type = "select", width = 120,
			values = {
				{ "left", L_GUI_DISPEL_ICON_LEFT or "Left" },
				{ "right", L_GUI_DISPEL_ICON_RIGHT or "Right" },
			},
			enabledBy = { "Dispel.Enable", "Dispel.ShowIcon" },
		}),
		D("IconGap", L_GUI_DISPEL_ICONGAP or "Icon gap", {
			type = "number", min = 0, max = 40, step = 1,
			enabledBy = { "Dispel.Enable", "Dispel.ShowIcon" },
		}),
		D("LineSpacing", L_GUI_DISPEL_LINESPACING or "Line spacing", {
			type = "number", min = 0, max = 40, step = 1,
			enabledBy = "Dispel.Enable",
		}),
		D("ShowDispels", L_GUI_DISPEL_SHOWDISPELS or "Show dispels", {
			type = "toggle", enabledBy = "Dispel.Enable",
		}),
		D("ShowFailed", L_GUI_DISPEL_SHOWFAILED or "Show failed dispels", {
			type = "toggle", enabledBy = "Dispel.Enable",
		}),
		D("ShowInterrupts", L_GUI_DISPEL_SHOWINTERRUPTS or "Show interrupts", {
			type = "toggle", enabledBy = "Dispel.Enable",
		}),
		D("DispelColor", L_GUI_DISPEL_DISPELCOLOR or "Dispel color", {
			type = "color", enabledBy = "Dispel.Enable",
		}),
		D("FailColor", L_GUI_DISPEL_FAILCOLOR or "Failed dispel color", {
			type = "color", enabledBy = "Dispel.Enable",
		}),
		D("InterruptColor", L_GUI_DISPEL_INTERRUPTCOLOR or "Interrupt color", {
			type = "color", enabledBy = "Dispel.Enable",
		}),
		{ header = L_GUI_MISC_DEATHRECAP or "Death recap" },
		T("DeathRecap", L_GUI_MISC_DEATHRECAP_ENABLE or "Enable death recap", {
			type = "toggle",
			desc = L_GUI_MISC_DEATHRECAP_DESC or "Record the damage you take and list the last hits before death with a chat link. Open with /recap.",
			apply = function()
				local K = ns.Engine()
				if K and K.UpdateDeathRecapConfig then K.UpdateDeathRecapConfig() end
			end,
		}),
		T("DeathRecapAutoOpen", L_GUI_MISC_DEATHRECAP_AUTO or "Auto open in PvP", {
			type = "toggle", enabledBy = "Misc.DeathRecap",
			desc = "Show the death recap window right away when you die in arena or battlegrounds.",
		}),
		T("DeathRecapHeals", L_GUI_MISC_DEATHRECAP_HEALS or "Show incoming heals", {
			type = "toggle", enabledBy = "Misc.DeathRecap",
			desc = "Also list incoming heals you received before death in green.",
		}),
		T("DeathRecapArenaDeaths", L_GUI_MISC_DEATHRECAP_ARENA or "Track every death in arena", {
			type = "toggle", enabledBy = "Misc.DeathRecap",
			desc = "In arena, keep a death recap for every player (teammates and enemies) and print a chat link.",
			apply = function()
				local K = ns.Engine()
				if K and K.UpdateDeathRecapConfig then K.UpdateDeathRecapConfig() end
			end,
		}),
		T("DeathRecapEntries", L_GUI_MISC_DEATHRECAP_ENTRIES or "Hits shown", {
			type = "number", min = 3, max = 15, step = 1, enabledBy = "Misc.DeathRecap",
			desc = "Number of hits visible at once in the recap window.",
		}),
		T("DeathRecapTest", L_GUI_MISC_DEATHRECAP_OPEN or "Open recap window", {
			type = "execute", text = "Open", noReset = true, enabledBy = "Misc.DeathRecap",
			func = function()
				local K = ns.Engine()
				if K and K.OpenDeathRecap then K.OpenDeathRecap() end
			end,
		}),
		{ header = L_GUI_MISC_PVP or "PvP" },
		T("SoloQueue", L_GUI_MISC_SOLOQUEUE or "Solo queue button", {
			type = "toggle",
			desc = "Queue for the solo arena with a click next to the minimap; the same button leaves the arena.",
		}),
		T("SoloQueueSize", L_GUI_MISC_SOLOQUEUE_SIZE or "Button size", {
			type = "number", min = 16, max = 48, step = 1, enabledBy = "Misc.SoloQueue",
		}),
		T("SoloQueueQueuedSize", L_GUI_MISC_SOLOQUEUE_QUEUED or "Size while queued", {
			type = "number", min = 16, max = 48, step = 1, enabledBy = "Misc.SoloQueue",
		}),
		T("SoloQueueMouseover", L_GUI_MISC_SOLOQUEUE_MOUSE or "Show on mouseover only", {
			type = "toggle", enabledBy = "Misc.SoloQueue",
		}),
		{ header = L_GUI_MISC_MACROS or "Macros" },
		{
			group = "Macros", option = "enabled", label = L_GUI_MISC_MACROS or "Macro manager",
			type = "toggle", reload = true,
			desc = "Replaces the /macro window: macros of any length, syntax and error highlighting, key bindings right in the window. /macro or /macros opens it.",
		},
		{
			group = "Macros", option = "OpenMacroWindow", label = L_GUI_MISC_MACROS_OPEN or "Open macro window",
			type = "execute", text = L_GUI_MISC_MACROS_OPEN_BUTTON or "Open", noReset = true,
			func = function()
				local K = ns.Engine()
				if K and K.Macros and K.Macros:GetModule("Macros") then
					K.Macros:GetModule("Macros").Toggle()
				end
			end,
		},
	},
})

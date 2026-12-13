-- budsUI_Config :: Pages/SpellAlerts.lua

local _, ns = ...

local function T(option, label, extra)
	local entry = { group = "SpellAlerts", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

ns.RegisterPage({
	key = "SpellAlerts",
	name = L_GUI_VOICE or "Voice alerts",
	order = 20,
	schema = {
		{ header = L_GUI_VOICE or "Voice alerts" },
		T("Enable", L_GUI_VOICE_ENABLE or "Enable", {
			type = "toggle",
			desc = "A voice names important spells of enemy players: crowd control cast at you or your allies, defensive and offensive cooldowns, trinkets.",
		}),
		T("Test", L_GUI_VOICE_TEST or "Test", {
			type = "execute", text = L_GUI_VOICE_PLAY or "Play", noReset = true,
			enabledBy = "SpellAlerts.Enable",
			desc = "Play three alerts in a row to hear the volume and the queue.",
			func = function()
				local K = ns.Engine()
				if K and K.SpellAlerts_Test then K.SpellAlerts_Test() end
			end,
		}),
		T("Channel", L_GUI_VOICE_CHANNEL or "Sound channel", {
			type = "select", width = 160,
			values = {
				{ "Master", L_GUI_VOICE_CHANNEL_MASTER or "Master" },
				{ "SFX", L_GUI_VOICE_CHANNEL_SFX or "Sound effects" },
				{ "Ambience", L_GUI_VOICE_CHANNEL_AMBIENCE or "Ambience" },
			},
			enabledBy = "SpellAlerts.Enable",
			desc = "Addon sounds follow the volume of the channel they play through.",
		}),
		{ header = L_GUI_VOICE_WHERE or "Play in" },
		T("Arena", L_GUI_VOICE_ARENA or "Arena", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "Announce every watched enemy in arenas.",
		}),
		T("Battleground", L_GUI_VOICE_BG or "Battlegrounds", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
		}),
		T("World", L_GUI_VOICE_WORLD or "World", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
		}),
		{ header = L_GUI_VOICE_GENERAL or "General" },
		T("TargetOnly", L_GUI_VOICE_TARGET_ONLY or "Outside arenas only target and focus", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "On battlegrounds and in the world announce only your target and focus, and crowd control cast at you or landing on your party.",
		}),
		T("DefensiveEnd", L_GUI_VOICE_DEFENSIVE_END or "Defensive ends", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "Also announce when Divine Shield, Ice Block, Hand of Protection, Deterrence, Cloak of Shadows or Anti-Magic Shell ends.",
		}),
		T("ControlOnYou", L_GUI_VOICE_CONTROL_ON_YOU or "Crowd control on you", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "Also announce crowd control that lands on you, not only on your allies.",
		}),
		T("UrgentWhenTargeted", L_GUI_VOICE_URGENT or "Urgent when targeted", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "Crowd control cast by an enemy who targets you plays at once, over other alerts. The caster's target is not the spell's: a focus macro can aim it at someone else.",
		}),
		T("ControlEnd", L_GUI_VOICE_CONTROL_END or "Your crowd control ends", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "Announce when your Polymorph, Sap, Blind, Fear or Freezing Trap ends on an enemy player.",
		}),
		T("Interrupted", L_GUI_VOICE_INTERRUPTED or "You are interrupted", {
			type = "toggle", enabledBy = "SpellAlerts.Enable",
			desc = "Announce when an enemy player interrupts your cast.",
		}),
		{
			description = "Alerts wait in a short queue: a more important one goes first, one that waits too long is dropped, and the same spell of the same player is not repeated for 3 seconds.",
		},
	},
})

-- budsUI_Config :: Pages/PowerBar.lua

local _, ns = ...

local function T(option, label, extra)
	local entry = { group = "PowerBar", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

ns.RegisterPage({
	key = "PowerBar",
	name = L_GUI_POWERBAR or "Powerbar",
	order = 17,
	schema = {
		{ header = L_GUI_POWERBAR_MAELSTROM or "Maelstrom" },
		T("Maelstrom", L_GUI_POWERBAR_SHOW_MAELSTROM or "Maelstrom tracker", {
			type = "toggle",
		}),
		T("MaelstromSize", L_GUI_POWERBAR_MAELSTROM_SIZE or "Maelstrom size", {
			type = "number", min = 64, max = 512, step = 8,
			enabledBy = "PowerBar.Maelstrom",
			desc = "Default 256.",
		}),
		T("MaelstromPulse", L_GUI_POWERBAR_MAELSTROM_PULSE or "Pulse animation", {
			type = "toggle",
			enabledBy = "PowerBar.Maelstrom",
			desc = "Pulse animation at stack threshold.",
		}),
		T("MaelstromPulseAt", L_GUI_POWERBAR_MAELSTROM_PULSE_AT or "Pulse at stacks", {
			type = "number", min = 1, max = 5, step = 1,
			enabledBy = { "PowerBar.Maelstrom", "PowerBar.MaelstromPulse" },
		}),
		T("MaelstromSpellID", "Maelstrom spell ID", {
			type = "number", min = 1, max = 9999999, step = 1, advanced = true,
			enabledBy = "PowerBar.Maelstrom",
			desc = "Spell ID tracked by the Maelstrom stack counter.",
		}),
	},
})

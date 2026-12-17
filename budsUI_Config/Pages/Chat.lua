-- budsUI_Config :: Pages/Chat.lua

local _, ns = ...

local function T(option, label, extra)
	local entry = { group = "Chat", option = option, label = label }
	if extra then
		for k, v in pairs(extra) do
			entry[k] = v
		end
	end
	return entry
end

local TIMESTAMP_VALUES = {
	{ 1, "Disable" },
	{ 2, "03:27 PM" },
	{ 3, "03:27:32 PM" },
	{ 4, "15:27" },
	{ 5, "15:27:32" },
}

local EDITBOX_VALUES = {
	{ "above", L_GUI_CHAT_EDITBOX_ABOVE or "Above" },
	{ "below", L_GUI_CHAT_EDITBOX_BELOW or "Below" },
}

ns.RegisterPage({
	key = "Chat",
	name = "Chat",
	order = 9,
	schema = {
		{ header = "Chat" },
		T("Enable", L_GUI_CHAT_ENABLE or "Enable chat", {
			type = "toggle", reload = true,
		}),
		T("ClassColorMentions", L_GUI_CHAT_CLASS_COLOR_MENTIONS or "Class-colored player names in chat", {
			type = "toggle",
			desc = "Color player names mentioned in chat messages by class (e.g. linked damage meters).",
		}),
		T("Width", L_GUI_CHAT_WIDTH or "Chat width", {
			type = "number", min = 200, max = 800, step = 10,
		}),
		T("Height", L_GUI_CHAT_HEIGHT or "Chat height", {
			type = "number", min = 100, max = 600, step = 10,
		}),
		T("BigWidth", "Big chat width (/bigchat)", {
			type = "number", min = 200, max = 800, step = 10, advanced = true,
			desc = "Width of the chat frame when /bigchat is toggled on.",
		}),
		T("BigHeight", "Big chat height (/bigchat)", {
			type = "number", min = 100, max = 800, step = 10, advanced = true,
			desc = "Height of the chat frame when /bigchat is toggled on.",
		}),
		T("TimestampFormat", L_GUI_CHAT_TIMESTAMP or "Timestamp format", {
			type = "select", width = 140, values = TIMESTAMP_VALUES,
		}),
		T("Sticky", L_GUI_CHAT_STICKY or "Sticky channels", {
			type = "toggle",
			desc = "Remember last channel.",
		}),
		T("Fading", L_GUI_CHAT_FADING or "Fading", {
			type = "toggle",
			desc = "Chat message fading (disable to keep messages always visible).",
		}),
		T("FadeTime", L_GUI_CHAT_FADE_TIME or "Fade time", {
			type = "number", min = 5, max = 120, step = 1, unit = "s",
			enabledBy = "Chat.Fading",
			desc = "How long chat lines stay visible before they start to fade.",
		}),
		{ header = "Tabs & Look" },
		T("EditBoxPosition", L_GUI_CHAT_EDITBOX_POSITION or "Editbox position", {
			type = "select", width = 120, values = EDITBOX_VALUES,
			desc = "Place chat editbox above or below the chat frame.",
		}),
		T("ScrollButton", L_GUI_CHAT_SCROLL_BUTTON or "Scroll to bottom button", {
			type = "toggle",
			desc = "Show a button to scroll to bottom when viewing chat history, with flash alert for new messages.",
		}),
		T("SocialButton", L_GUI_CHAT_SOCIAL_BUTTON or "Social button", {
			type = "toggle",
			desc = "Show social (friends) button in the top-left of the chat frame.",
		}),
		T("ChatBar", L_GUI_CHAT_CHATBAR or "Channel bar", {
			type = "toggle",
			desc = "Vertical channel bar next to the chat. Disabled by default: its chat-opening calls taint tab clicks in combat.",
		}),
		T("HideTextures", L_GUI_CHAT_HIDE_TEXTURES or "Hide background", {
			type = "toggle",
			desc = "Hide chat background.",
		}),
		T("TabsMouseover", L_GUI_CHAT_TABS_MOUSEOVER or "Tabs on mouseover", {
			type = "toggle",
			desc = "Chat tabs on mouseover.",
		}),
		T("Outline", L_GUI_CHAT_OUTLINE or "Font outline", {
			type = "toggle",
			desc = "Apply an outline to the chat font.",
		}),
		T("TabsOutline", L_GUI_CHAT_TABS_OUTLINE or "Tabs outline", {
			type = "toggle",
			desc = "Apply an outline to the chat tabs font.",
		}),
		T("CombatLog", L_GUI_CHAT_CL_TAB or "Combat Log tab", {
			type = "toggle", reload = true,
			desc = "Show Combat Log tab.",
		}),
		T("WhispSound", L_GUI_CHAT_WHISP or "Whisper sound", {
			type = "toggle",
			desc = "Sound when whisper.",
		}),
		{ header = "Chat Bubbles" },
		T("BubbleShowSender", L_GUI_CHAT_BUBBLE_SHOW_SENDER or "Show sender name on chat bubbles", {
			type = "toggle",
			desc = "Show sender name on chat bubbles.",
		}),
		T("BubbleTypeBorder", L_GUI_CHAT_BUBBLE_TYPE_BORDER or "Color chat bubble border by message type", {
			type = "toggle",
			desc = "Color chat bubble border by message type.",
		}),
		T("BubbleMaxWidth", L_GUI_CHAT_BUBBLE_MAX_WIDTH or "Maximum chat bubble width", {
			type = "number", min = 100, max = 600, step = 10,
			desc = "Maximum chat bubble width.",
		}),
		T("ClassColorMentionsSpeech", L_GUI_CHAT_BUBBLE_CLASS_COLOR_MENTIONS or "Class-colored player names in bubbles", {
			type = "toggle",
			desc = "Color player names mentioned inside chat bubbles by class.",
		}),
		{ header = "Spam filter", advanced = true },
		T("Filter", L_GUI_CHAT_SPAM or "Systems spam filter", {
			type = "toggle",
			desc = "Removing some systems spam ('Player1' won duel 'Player2').",
		}),
		T("Spam", L_GUI_CHAT_GOLD or "Gold spam filter", {
			type = "toggle",
			desc = "Removing some players spam.",
		}),
		T("DamageMeterSpam", L_GUI_CHAT_DAMAGE_METER_SPAM or "Merge meter spam", {
			type = "toggle",
			desc = "Merge damage meter spam in one line-link.",
		}),
		{ header = L_GUI_CHAT_HISTORY or "Chat history", advanced = true },
		T("SavedHistoryLines", L_GUI_CHAT_SAVED_LINES or "Saved chat lines", {
			type = "number", min = 0, max = 500, step = 10,
			desc = "How many chat lines per window survive a /reload (0 = disabled).",
		}),
		T("SavedCommands", L_GUI_CHAT_SAVED_COMMANDS or "Saved chat commands", {
			type = "number", min = 0, max = 500, step = 1,
			desc = "How many edit-box commands survive a /reload (0 = disabled).",
		}),
	},
})

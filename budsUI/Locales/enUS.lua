-- Localization for enUS & enGB clients
local K, C, L, _ = select(2, ...):unpack()

-- AdddonManager Localization
L_ADDON_DISABLE_ALL = "Disable all"
L_ADDON_ENABLE_ALL = "Enable all"
L_ADDON_LIST = "|cff388bdbAddonList|r"
L_ADDON_RELOAD = "Reload"
-- Announce Localization
L_ANNOUNCE_FP_CAST = "%s is casting %s."
L_ANNOUNCE_FP_CLICK = "%s is casting %s. Click!"
L_ANNOUNCE_FP_PRE = "%s has prepared %s."
L_ANNOUNCE_FP_PUT = "%s has put down %s."
L_ANNOUNCE_FP_STAT = "%s has prepared %s - [%s]."
L_ANNOUNCE_FP_USE = "%s used %s."
L_ANNOUNCE_INTERRUPTED = INTERRUPTED
L_ANNOUNCE_PC_ABORTED = "Pull ABORTED!"
L_ANNOUNCE_PC_GO = "GO!"
L_ANNOUNCE_PC_MSG = "Pulling %s in %s.."
L_ANNOUNCE_SAPPED = "Sapped"
L_ANNOUNCE_SAPPED_BY = "Sapped by "
-- Automation Localization
L_SELL_TRASH = "Sold %d trash item%s for %s"
L_REPAIR_BANK = "Guild bank repaired for %s."
L_REPAIRED_FOR = "Repaired for %s."
L_CANT_AFFORD_REPAIR = "Repairs were unaffordable."
-- Bags Localization
L_BAG_BAGS_BIDS = "Using bags: "
L_BAG_BUY_BANKS_SLOT = "buy bank slot. (need to have bank open)"
L_BAG_BUY_SLOTS = "Buy new slot with /bags purchase yes"
L_BAG_COSTS = "Cost: %.2f gold"
L_BAG_NOTHING_SORT = "Nothing to sort."
L_BAG_NO_SLOTS = "can't buy any more slots!"
L_BAG_OPEN_BANK = "You need to open your bank first."
L_BAG_RIGHT_CLICK_CLOSE = "Right-click to open menu"
L_BAG_SHOW_BAGS = "Show Bags"
L_BAG_SORT = "sort your bags or your bank, if open."
L_BAG_SORTING_BAGS = "Sorting finished."
L_BAG_SORT_MENU = "Sort"
L_BAG_SORT_SPECIAL = "Sort Special"
L_BAG_SHOW_KEYRING = "Show Keyring"
L_BAG_STACK = "fill up partial stacks in your bags or bank, if open."
L_BAG_RIGHT_CLICK_SEARCH = "Right-click to search."
L_BAG_STACK_END = "Restacking finished."
L_BAG_STACK_MENU = "Stack"
L_BAG_STACK_SPECIAL = "Stack Special"
-- Alt gold tooltip (hover the money in bags)
L_BAG_ALT_MONEY = "Character gold"
L_BAG_ALT_MONEY_TOTAL = "Total"
L_BAG_ALT_MONEY_NONE = "No other characters recorded yet"
L_BAG_ALT_MONEY_RESET_HINT = "Ctrl+Right-click: clear the list"
L_BAG_ALT_MONEY_RESET_CONFIRM = "Clear the recorded gold of all characters?"
L_BAG_ALT_MONEY_RESET_DONE = "Character gold list cleared."
-- Profession sidebar (trade skill window)
L_PROFESSIONS_CURRENT = "Current profession"
L_PROFESSIONS_SWITCH = "Click to open this profession"
L_PROFESSIONS_COMBAT = "Not available in combat"
-- Bindings Localization
L_BIND_BINDING = "Binding"
L_BIND_CLEARED = "All keybindings cleared for"
L_BIND_DISCARD = "All newly set keybindings were discarded."
L_BIND_INSTRUCT = "Hover, your mouse over any action button, to bind it. Press the escape key or right click to clear the current action button's keybinding."
L_BIND_KEY = "Key"
L_BIND_NO_SET = "No bindings set"
L_BIND_SAVED = "All keybindings have been saved."
-- Chat Localization
L_CHAT_AFK = "AFK"
L_CHAT_BATTLEGROUND = "BG"
L_CHAT_BATTLEGROUND_LEADER = "BGL"
L_CHAT_DND = "DND"
L_CHAT_GUILD = "G"
L_CHAT_OFFICER = "O"
L_CHAT_PARTY = "P"
L_CHAT_PARTY_LEADER = "PL"
L_CHAT_RAID = "R"
L_CHAT_RAID_LEADER = "RL"
L_CHAT_RAID_WARNING = "RW"
L_CHAT_SAYS = "says"
L_CHAT_WHISPERS = "whispers"
L_CHAT_YELLS = "yells"
-- BigChat Localization
L_CHAT_BIGCHAT_OFF = "|cffffe02eBig Chat Mode|r: Off"
L_CHAT_BIGCHAT_ON = "|cffffe02eBig Chat Mode|r: On"
-- Chat History Localization
L_CHAT_HISTORY_SEPARATOR = "— messages before the reload —"
L_CHAT_COPY = "Copy Chat"
L_CHAT_COPY_HINT = "|cff00ff00Left Click:|r Copy\n|cff00ff00Right Click:|r Chat Menu\n|cff00ff00Middle Click:|r /roll 1-100"
-- Class Localization
L_CLASS_HUNTER_CONTENT = "Your pet is content!"
L_CLASS_HUNTER_HAPPY = "Your pet is happy!"
L_CLASS_HUNTER_UNHAPPY = "Your pet is unhappy!"
-- Datatext Localization
L_DATATEXT_ALTERAC = "Alterac Valley"
L_DATATEXT_ANCIENTS = "Strand of the Ancients"
L_DATATEXT_ARATHI = "Arathi Basin"
L_DATATEXT_BASESASSAULTED = "Bases Assaulted:"
L_DATATEXT_BASESDEFENDED = "Bases Defended:"
L_DATATEXT_DEMOLISHERSDESTROYED = "Demolishers Destroyed:"
L_DATATEXT_EYE = "Eye of the Storm"
L_DATATEXT_FLAGSCAPTURED = "Flags Captured:"
L_DATATEXT_FLAGSRETURNED = "Flags Returned:"
L_DATATEXT_GATESDESTROYED = "Gates Destroyed:"
L_DATATEXT_GRAVEYARDSASSAULTED = "Graveyards Assaulted:"
L_DATATEXT_GRAVEYARDSDEFENDED = "Graveyards Defended:"
L_DATATEXT_ISLE = "Isle of Conquest"
L_DATATEXT_MEMORY_CLEANED = "|cffffe02eCleaned:|r "
L_DATATEXT_TOWERSASSAULTED = "Towers Assaulted:"
L_DATATEXT_TOWERSDEFENDED = "Towers Defended:"
L_DATATEXT_WARSONG = "Warsong Gulch"
-- Exp/Rep Bar Localization
L_CURRENT_EXPERIENCE = "Current: "
L_CURRENT_REPUTATION = "Rep: "
L_EXPERIENCE_BAR = "Experience: "
L_REMAINING_EXPERIENCE = "Remaining: "
L_REMAINING_REPUTATION = "Remaining: "
L_REPUTATION_BAR = "Reputation: "
L_RESTED_EXPERIENCE = "Rested: "
L_STANDING_REPUTATION = "Standing: "
-- In Combat Localization
L_ERR_NOT_IN_COMBAT = "You can't do that while in combat or while dead."
-- Autoinvite Localization
L_INVITE_ENABLE = "|cffffe02eAutoinvite|r |cFF008000ON|r: "
L_INVITE_DISABLE = "|cffffe02eAutoinvite|r |cFFFF0000OFF|r"
-- Info Localization
L_INFO_DISBAND = "Disbanding group..."
L_INFO_DUEL = "Declined duel request from "
L_INFO_ERRORS = "No error yet."
L_INFO_INVITE = "Accepted invite from "
L_INFO_NOT_INSTALLED = " is not installed."
L_INFO_SETTINGS_ALL = "Type |cff388bdb/settings all|r|cffffe02e, to apply the settings for all modifications."
L_INFO_SETTINGS_BT4 = "Type |cff388bdb/settings bartender4|r|cffffe02e, to apply the settings |cff388bdbBartender4|r"
L_INFO_SETTINGS_BUTTONFACADE = "Type |cff388bdb/settings bfacade|r|cffffe02e, to apply the settings |cff388bdbButtonFacade|r"
L_INFO_SETTINGS_CHATCONSOLIDATE = "Type |cff388bdb/settings chatfilter|r|cffffe02e, to apply the settings |cff388bdbChatConsolidate|r"
L_INFO_SETTINGS_CLASSCOLOR = "Type |cff388bdb/settings color|r|cffffe02e, to apply the settings |cff388bdb!ClassColor|r"
L_INFO_SETTINGS_CLASSTIMER = "Type |cff388bdb/settings classtimer|r|cffffe02e, to apply the settings |cff388bdbClassTimer|r"
L_INFO_SETTINGS_GRID = "Type |cff388bdb/settings bartender4|r|cffffe02e, to apply the settings |cff388bdbGrid4|r"
L_INFO_SETTINGS_MAPSTER = "Type |cff388bdb/settings mapster|r|cffffe02e, to apply the settings |cff388bdbMapster|r"
L_INFO_SETTINGS_MSBT = "Type |cff388bdb/settings msbt|r|cffffe02e, to apply the settings |cff388bdbMikScrollingBattleText|r"
L_INFO_SETTINGS_PLATES = "Type |cff388bdb/settings nameplates|r|cffffe02e, to apply the settings |cff388bdbNameplates|r"
L_INFO_SETTINGS_SKADA = "Type |cff388bdb/settings skada|r|cffffe02e, to apply the settings |cff388bdbSkada|r"
L_INFO_SETTINGS_THREATPLATES = "Type |cff388bdb/settings threatplates|r|cffffe02e, to apply the settings |cff388bdbTidyPlates_ThreatPlates|r"
L_INFO_SETTINGS_XLOOT = "Type |cff388bdb/settings xloot|r|cffffe02e, to apply the settings |cff388bdbXLoot|r"
-- Loot Localization
L_LOOT_ANNOUNCE = "Announce to"
L_LOOT_CANNOT = "Cannot roll"
L_LOOT_CHEST = ">> Loot from chest"
L_LOOT_FISH = "Fishing loot"
L_LOOT_MONSTER = ">> Loot from "
L_LOOT_RANDOM = "Random Player"
L_LOOT_SELF = "Self Loot"
L_LOOT_TO_GUILD = " guild"
L_LOOT_TO_PARTY = " party"
L_LOOT_TO_RAID = " raid"
L_LOOT_TO_SAY = " say"
-- Mail Localization
L_MAIL_COMPLETE = "All done."
L_MAIL_MESSAGES = "messages"
L_MAIL_NEED = "Need a mailbox."
L_MAIL_STOPPED = "Stopped, inventory is full."
L_MAIL_UNIQUE = "Stopped. Found a unique duplicate item in a bag or the bank."
-- Map Localization
L_MAP_BOUNDS = "Out of bounds!"
L_MAP_CURSOR = "Cursor: "
-- Misc Localization
L_MISC_UI_OUTDATED = "Your version of |cff388bdbbudsUI|r is out of date. You can download the latest version from |cffffe02ehttps://github.com/Flokj/budsUI-WoTLK/releases|r"
L_MISC_UNDRESS = "Undress"
L_MISC_REPAIR = "Warning! You need to do a repair of your equipment as soon as possible!"
L_MISC_GUILD_CLEANUP_PROMPT = "Are you sure you want to clean your guild? This will potentially kick many members!"
L_MISC_GUILD_CLEANUP_TITLE = "Guild Cleanup"
-- Trainer Localization
L_TRAIN_ALL = "Train All"
L_TRAIN_ALL_TOOLTIP_PLURAL = "Train %d skills for %s"
L_TRAIN_ALL_TOOLTIP_SINGLE = "Train skill for %s"
-- Popup Localization
L_POPUP_ARMORY = "|cffffe02eArmory|r"
L_POPUP_COPY_URL = "Ctrl+C to copy"
L_POPUP_BOOSTUI = "|cfff02c35WARNING:|r This will optimize your performance by turning down the graphics and tweaking them. Hit accept only if you are having |cfff02c35FPS|r issues!|r"
L_POPUP_INSTALLUI = "Thank you for choosing |cff388bdbbudsUI|r!|n|nAccept this installation dialog to apply settings."
L_POPUP_RELOADUI = "Installation is complete. Please click 'Accept' to reload the UI.|n|n|cffffe02eIMPORTANT:|r Type |cff388bdb/buds|r in chat after the loading screen to open the config menu and customize the UI to your liking!|n|nEnjoy |cff388bdbbudsUI|r!"
L_POPUP_RESETUI = "Are you sure you want to reset all settings for |cff388bdbbudsUI|r?"
L_POPUP_RESTART_GFX = "|cfff02c35WARNING:|r The UI gxMultisample is wrong, so the graphics might appear fuzzy.|n|nFix this issue now?"
L_POPUP_SETTINGS_ALL = "|cfff02c35WARNING:|r This will apply all the supported addons settings and import them to go with |cff388bdbbudsUI|r. This feature will not do anything if you do not have one of the supported add-ons."
L_POPUP_SETTINGS_DBM = "We need to change the bar positions of |cff388bdbDBM|r."
-- Reputation Standing Localization
L_REPUTATION_EXALTED = "Exalted"
L_REPUTATION_FRIENDLY = "Friendly"
L_REPUTATION_HATED = "Hated"
L_REPUTATION_HONORED = "Honored"
L_REPUTATION_HOSTILE = "Hostile"
L_REPUTATION_NEUTRAL = "Neutral"
L_REPUTATION_REVERED = "Revered"
L_REPUTATION_UNFRIENDLY = "Unfriendly"
-- Stats Localization
L_STATS_GLOBAL = "Global Latency:"
L_STATS_HOME = "Home Latency:"
L_STATS_INC = "Incoming:"
L_STATS_OUT = "Outgoing:"
L_STATS_SYSTEMLEFT = "|cff388bdbLeft Click: Open PvE-Frame|r"
L_STATS_SYSTEMRIGHT = "|cff388bdbRight Click: Clean Memoryusage|r"
-- Tooltip Localization
L_TOOLTIP_ACH_COMPLETE = "Your Status: Completed on "
L_TOOLTIP_ACH_INCOMPLETE = "Your Status: Incomplete"
L_TOOLTIP_ACH_STATUS = "Your Status:"
L_TOOLTIP_ITEM_COUNT_BAG = "Bags"
L_TOOLTIP_ITEM_COUNT_BANK = "Bank"
L_TOOLTIP_ITEM_ID = "ID"
L_TOOLTIP_NPC_ID = "NPC ID"
L_TOOLTIP_LOADING = "Loading..."
L_TOOLTIP_NO_TALENT = "No Talents"
L_TOOLTIP_SPELL_ID = "ID"
L_TOOLTIP_CAST_BY = "Cast by"
L_TOOLTIP_UNIT_DEAD = "|cffd94545Dead|r"
L_TOOLTIP_UNIT_GHOST = "|cff999999Ghost|r"
L_TOOLTIP_WHO_TARGET = "Targeted By"
-- L["Done By"] = "By: "
-- Total Memory Localization
L_TOTALMEMORY_USAGE = "Total Memory Usage:"
-- WowHead Link Localization
L_WATCH_WOWHEAD_LINK = "|cffffe02eWowhead link|r"
-- Welcome Localization
L_WELCOME_LINE_1 = "Welcome to |cff388bdbbudsUI|r v"
L_WELCOME_LINE_2_1 = ""
L_WELCOME_LINE_2_2 = "Type |cff388bdb/uihelp|r |cffffe02efor help or|r |cff388bdb/buds|r |cffffe02efor config|r"
-- Install Wizard Localization
L_INSTALL_TITLE = "|cff388bdbInstallation Wizard|r"
L_INSTALL_BTN_PREV = "< Previous"
L_INSTALL_BTN_NEXT = "Next >"
L_INSTALL_BTN_DONE = "Finish"
L_INSTALL_BTN_SKIP = "Skip"
L_INSTALL_STEP_TXT = "Step %d of %d"
L_INSTALL_ERROR = "|cffff0000budsUI Install Error:|r "

L_INSTALL_STEP1_TITLE = "Welcome to budsUI!"
L_INSTALL_STEP1_DESC = "This wizard will help you set up budsUI optimally.\n\nWe will configure the following areas:\n\n• Interface Settings\n• Graphics & Camera\n• Combat & Tooltips\n• Chat Settings\n• Chat Window Layout\n• Miscellaneous\n\nClick 'Next' to begin."
L_INSTALL_STEP2_TITLE = "Step 1: Interface"
L_INSTALL_STEP2_DESC = "Configure basic interface settings:\n\n• Always show action bars\n• Lock action bars\n• Enable auto-dismount\n• Enable quest tracking\n• Set auto-loot key to SHIFT\n• Set self-cast key to ALT"
L_INSTALL_STEP3_TITLE = "Step 2: Graphics & Camera"
L_INSTALL_STEP3_DESC = "Optimize graphics and camera settings:\n\n• Max camera distance to 50\n• Screenshot quality to maximum\n• Auto-adjust UI scaling\n• Violence level to maximum"
L_INSTALL_STEP4_TITLE = "Step 3: Combat & Tooltips"
L_INSTALL_STEP4_DESC = "Configure combat-related settings:\n\n• Show buff duration\n• Enable threat warning\n• Advanced tooltips\n• Class colors in nameplates\n• Disable buff consolidation"
L_INSTALL_STEP5_TITLE = "Step 4: Chat Settings"
L_INSTALL_STEP5_DESC = "Optimize chat features:\n\n• Enable mouse wheel scrolling\n• Use classic chat style\n• Remove chat delay\n• Configure spam filter"
L_INSTALL_STEP6_TITLE = "Step 5: Chat Windows"
L_INSTALL_STEP6_DESC = "Set up chat windows:\n\n• Create 5 chat windows\n• Window 1: General (Say, Yell, Emote, System)\n• Window 2: Guild Log\n• Window 3: Loot (Loot, XP, Gold)\n• Window 4: Trade\n• Window 5: Group (Whisper, Party, Raid, BG)\n• Enable class colors in all channels"
L_INSTALL_STEP7_TITLE = "Step 6: Miscellaneous"
L_INSTALL_STEP7_DESC = "Final settings:\n\n• Disable minimap rotation\n• Hide newbie tips\n• Disable tutorials\n• Configure error reporting"
L_INSTALL_STEP8_TITLE = "Installation Complete!"
L_INSTALL_STEP8_DESC = "All settings have been successfully configured.\n\nbudsUI is now ready for use!\n\nClick 'Finish' to reload the interface.\n\nEnjoy budsUI!\n\nVisit: |cff388bdbhttps://github.com/Flokj/budsUI-WoTLK|r"

-- PvP
L_PVP_SOLOQ_JOIN = "Join solo queue"
L_PVP_SOLOQ_TIME = "Time in queue: %s"
L_PVP_SOLOQ_AVERAGE = "Average wait: %s"
L_PVP_SOLOQ_LESS_MIN = "Less than a minute"
L_PVP_SOLOQ_LOCKED = "Available once the battle begins."

-- Gossip cards (PvP NPCs)
L_GOSSIP_FIND_BY_NAME = "Find by player name"
L_GOSSIP_OPEN_BY_ID = "Open by match ID"
L_GOSSIP_LIVE_GAMES = "Live games"
L_GOSSIP_REPLAYS = "Replays"
L_GOSSIP_LIVE_TITLE = "Live: %s"
L_GOSSIP_REPLAYS_TITLE = "Replays: %s"
L_GOSSIP_TOP_REPLAYS = "Top replays: %s"
L_GOSSIP_NO_LIVE = "No live games right now"
L_GOSSIP_NO_GAMES = "No games found"
L_GOSSIP_PAGE = "page %d"
L_GOSSIP_HOURS = "%d h"

-- Slash Commands Localization
L_SLASHCMD_HELP = {
    "|cffffffffAvailable slash commands:|r",
    "|cff388bdb/align|r - |cffffe02eBecause everyone loves to align their UI",
    "|cff388bdb/bigchat|r - |cffffe02eIncrease the size of the chat frame to see more.",
    "|cff388bdb/cfg|r - |cffffe02eOpens |cff388bdbbudsUI|r |cffffe02esettings.|r.",
    "|cff388bdb/clc, /clfix|r - |cffffe02eFixes the combatlog when it breaks.",
    "|cff388bdb/clearchat, /cc|r - |cffffe02eClear your focused chat frame.",
    "|cff388bdb/clearquests, /clquests|r - |cffffe02eFull clears all quests you have.",
    "|cff388bdb/dbmtest|r - |cffffe02eTest Deadly Boss Mods bars.",
    "|cff388bdb/frame|r - |cffffe02ePrints info about the frame you're hovered on.",
    "|cff388bdb/fs|r - |cffffe02eShow Framestack. Useful for Devs.",
    "|cff388bdb/gm|r - |cffffe02eOpens GM frame.",
    "|cff388bdb/moveui|r - |cffffe02eAllows the movement of interface elements.",
    "|cff388bdb/rc|r - |cffffe02eActivates a ready check.",
    "|cff388bdb/rd|r - |cffffe02eDisband any party or raid group.",
    "|cff388bdb/resetconfig|r - |cffffe02eResets |cff388bdbbudsUI|r |cffffe02esettings.|r",
    "|cff388bdb/resetui|r - |cffffe02eResets |cff388bdbbudsUI|r settings to default.",
    "|cff388bdb/rl|r - |cffffe02eReloads interface.",
    "|cff388bdb/settings ADDON_NAME|r - |cffffe02eApplies settings to msbt, dbm, skada, or all addons.",
    "|cff388bdb/spec, /ss|r - |cffffe02eSwitches between talent spec's.",
    "|cff388bdb/teleport|r - |cffffe02eTeleportation from & to random dungeons.",
    "|cff388bdb/testa|r - |cffffe02eTest Blizzard alert frames :D.",
    "|cff388bdb /toraid, /convert|r - |cffffe02eSimple convert party to raid.",
    "|cff388bdb/tt|r - |cffffe02eWhisper target.",
    "|cff388bdb/pc|r - |cffffe02eBuilt in pull countdown timer.",
}
-- Combat text (xCT port) Localization
L_COMBATTEXT_MOVER = "Combat text"
L_COMBATTEXT_TEST_ON = "Combat text test: on"
L_COMBATTEXT_TEST_OFF = "Combat text test: off"
L_THREATMETER_TEST_ON = "Threat meter test: on"
L_THREATMETER_TEST_OFF = "Threat meter test: off"
L_DISPEL_TEST_ON = "Dispel display test: on"
L_DISPEL_TEST_OFF = "Dispel display test: off"
L_DISPEL_MOVER = "Dispel display"
L_DISPEL_REMOVED = "Removed"
L_DISPEL_FAILED = "FAILED"
L_DISPEL_INTERRUPTED = "Interrupted"
L_COMBATTEXT_XCT_LOADED = "standalone xCT addon is enabled: built-in combat text stays off"
L_COMBATTEXT_DAMAGE_MOVER = "Incoming damage"
L_COMBATTEXT_HEALING_MOVER = "Incoming healing"
L_COMBATTEXT_OVERKILL = " (overkill: %s)"
L_COMBATTEXT_OVERHEAL = "%s (overheal %s)"

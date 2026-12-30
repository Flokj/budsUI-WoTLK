local K, C, L, _ = select(2, ...):unpack()

-- Media Options
C["Media"] = {
	["Backdrop_Color"] = {6/255, 6/255, 6/255, 0.9},
	["Blank"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Textures\Blank]],
	["Blank_Font"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Fonts\Invisible.ttf]],
	["Blizz"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Border\Border_Default.tga]],
	["Border_Color"] = {134/255, 134/255, 134/255, 1},
	["Border_Glow"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Border\Border_Glow.tga]],
	["Combat_Font"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Fonts\Damage.ttf]],
	["Combat_Font_Size"] = 16,
	["Combat_Font_Size_Style"] = "OUTLINE",
	["Font"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Fonts\Normal.ttf]],
	["Font_Size"] = 12,
	["Font_Style"] = "OUTLINE",
	["Glyph_Font"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Fonts\fa-solid-900.ttf]],
	["Glow"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Textures\GlowTex.tga]],
	["Overlay_Color"] = {0/255, 0/255, 0/255, 0.9},
	["Proc_Sound"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Sounds\Proc.ogg]],
	["Texture"] = [[Interface\TargetingFrame\UI-StatusBar]],
	["Warning_Sound"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Sounds\Warning.ogg]],
	["Whisp_Sound"] = [[Interface\AddOns\]] .. K.Directory .. [[\Media\Sounds\Whisper.ogg]],
}
-- ActionBar Options
C["ActionBar"] = {
	["BottomBars"] = 3,
	["ButtonSize"] = 34,
	["ButtonSpace"] = 3,
	["Enable"] = true,
	["EquipBorder"] = true,
	["Hotkey"] = true,
	["Macro"] = true,
	["OutOfMana"] = {128/255, 128/255, 255/255},
	["OutOfRange"] = {204/255, 26/255, 26/255},
	["PetBarHide"] = false,
	["PetBarHorizontal"] = true,
	["PetBarScale"] = 0.7,
	["RightBars"] = 2,
	["ShowGrid"] = true,
	["SplitBars"] = false,
	["StanceBarHide"] = false,
	["StanceBarHorizontal"] = true,
	["ClickAnimation"] = true,
	["TotemButtonSize"] = 34,
	["TotemButtonSpace"] = 4,
	["TotemColumns"] = 6,
	["TotemFlyoutSize"] = 26,
	["TotemFlyoutRows"] = 10,
	["TotemFlyoutSpace"] = 2,
}
-- Announcements Options
C["Announcements"] = {
	["Bad_Gear"] = false,
	["Feasts"] = false,
	["Interrupt"] = false,
	["Portals"] = false,
	["PullCountdown"] = false,
	["SaySapped"] = true,
	["Spells"] = false,
	["SpellsFromAll"] = false,
	["Toys"] = false,
}
-- Automation Options
C["Automation"] = {
	["AutoCollapse"] = true,
	["AutoInvite"] = false,
	["DeclineDuel"] = false,
	["LoggingCombat"] = false,
	["Resurrection"] = true,
	["ScreenShot"] = false,
	["SellGreyRepair"] = true,
	["TabBinder"] = true,
}
-- Bag Options
C["Bag"] = {
	["AltMoney"] = true,
	["BagColumns"] = 10,
	["BankColumns"] = 17,
	["ButtonSize"] = 34,
	["ButtonSpace"] = 4,
	["Currency"] = true,
	["Enable"] = true,
	["HideSoulBag"] = false,
	["ShowItemLevel"] = true,
}
-- Blizzard Options
C["Blizzard"] = {
	["CaptureBar"] = true,
	["ClassColor"] = true,
	["Durability"] = true,
	["EnhanceProfessions"] = true,
	["ProfessionTabs"] = true,
	["EnhanceTrainers"] = true,
	["TrainAllButton"] = true,
	["MoveAchievements"] = true,
	["Reputations"] = true,
	["SpellBook"] = true,
	["SpellBookHidePassive"] = true,
	["SpellBookHideAuras"] = false,
	["SpellBookHideTotems"] = false,
	["TalentFrame"] = true,
}
-- Buffs & Debuffs Options
C["Aura"] = {
	["Enable"] = true,
	["BuffSize"] = 34,
	["CastBy"] = true,
	["ClassColorBorder"] = true,
}
-- Chat Options
C["Chat"] = {
	["BigHeight"] = 450,
	["BigWidth"] = 450,
	["HideTextures"] = true,
	["CombatLog"] = true,
	["DamageMeterSpam"] = false,
	["Enable"] = true,
	["Fading"] = false,
	["Filter"] = true,
	["Height"] = 220,
	["Outline"] = false,
	["Spam"] = false,
	["FadeTime"] = 20,
	["Sticky"] = true,
	["SavedHistoryLines"] = 100,
	["SavedCommands"] = 50,
	["TabsMouseover"] = true,
	["TabsOutline"] = false,
	["TimestampFormat"] = 4, -- 1 = disabled, 2 = 03:27 PM, 3 = 03:27:32 PM, 4 = 15:27, 5 = 15:27:32 (same as KkthnxUI)
	["WhispSound"] = true,
	["Width"] = 420,
	["BubbleShowSender"] = true,
	["BubbleTypeBorder"] = true,
	["BubbleMaxWidth"] = 300,
	["ClassColorMentions"] = true, -- chat: recolor player names mentioned in messages by class color
	["ClassColorMentionsSpeech"] = true, -- bubbles: same, inside chat bubbles
	["EditBoxPosition"] = "above", -- "above" or "below"
	["ScrollButton"] = true, -- scroll to bottom button with flash alert
	["SocialButton"] = true, -- social button in top-left of chat
	["ChatBar"] = false, -- vertical channel bar
}
-- Cooldown Options
C["Cooldown"] = {
	["Enable"] = true,
	["FontSize"] = 16,
	["AuraFontSize"] = 17,
	["Threshold"] = 3,
	["IgnoreWeakAuras"] = false,
}
-- Combat Text (xCT port) Options
C["CombatText"] = {
	["Enable"] = true,
	["BlizzNumbers"] = false,
	["DamageStyle"] = true,
	["Damage"] = false,
	["Healing"] = true,
	["ShowHots"] = true,
	["DamageColor"] = true,
	["CritPrefix"] = "|cffFF0000*|r",
	["CritPostfix"] = "|cffFF0000*|r",
	["Icons"] = true,
	["IconSize"] = 26,
	["PetDamage"] = true,
	["DotDamage"] = true,
	["Threshold"] = 200,
	["HealThreshold"] = 200,
	["Font"] = "Fonts\\ARIALN.ttf",
	["FontSize"] = 14,
	["FontStyle"] = "OUTLINE",
	["DamageFont"] = "Fonts\\ARIALN.ttf",
	["DamageFontSize"] = 0,
	["TimeVisible"] = 3,
	["Scrollable"] = false,
	["MaxLines"] = 64,
	["Justify"] = "RIGHT",
	["Width"] = 120,
	["Height"] = 240,
	["MergeAoeSpam"] = true,
	["MergeAoeSpamTime"] = 3,
	["StopVespam"] = false,
	["ShowOverkill"] = true,
	["ShowOverheal"] = true,
	["ShowOverhealSuffix"] = false,
	["IncomingDamage"] = true,
	["IncomingDamageThreshold"] = 0,
	["IncomingDamageWidth"] = 160,
	["IncomingDamageHeight"] = 120,
	["IncomingDamageFontSize"] = 13,
	["IncomingDamageIconSize"] = 24,
	["IncomingDamageJustify"] = "LEFT",
	["IncomingHealing"] = true,
	["IncomingHealingThreshold"] = 0,
	["IncomingHealingWidth"] = 160,
	["IncomingHealingHeight"] = 120,
	["IncomingHealingFontSize"] = 13,
	["IncomingHealingIconSize"] = 24,
	["IncomingHealingJustify"] = "RIGHT",
	["MergeHealing"] = true,
	["IncomingHealNames"] = false,
	["IncomingHealClassColor"] = true,
	["IncomingHealStripRealm"] = true,
	["Abbreviate"] = false,
	["AbbreviateDecimal"] = true,
	["SeparateThousands"] = false,
	["MergeSwings"] = true,
	["MergeRanged"] = true,
}
-- Error Options
C["Error"] = {
	["Black"] = true,
	["White"] = false,
	["Combat"] = false,
}
-- Filger Options
C["Filger"] = {
	["BuffsSize"] = 34,
	["CooldownSize"] = 24,
	["Enable"] = true,
	["MaxTestIcon"] = 5,
	["PvPSize"] = 42,
	["ShowTooltip"] = false,
	["TestMode"] = false,
}
-- General Options
C["General"] = {
	["AutoScale"] = true,
	["BubbleFontSize"] = 12,
	["BubbleBackdrop"] = false,
	["ReplaceBlizzardFonts"] = true,
	["UIScale"] = 0.71,
	["MultisampleCheck"] = false,
	["WelcomeMessage"] = true,
	["DeveloperMode"] = false,
}
-- Loot Options
C["Loot"] = {
	["ConfirmDisenchant"] = false,
	["AutoGreed"] = false,
	["LootFilter"] = true,
	["IconSize"] = 30,
	["Enable"] = true,
	["GroupLoot"] = true,
	["Width"] = 222,
}
-- Minimap Options
C["Minimap"] = {
	["CollectButtons"] = true,
	["Enable"] = true,
	["Ping"] = false,
	["CDR"] = true,
	["Size"] = 180,
	["Offsets"] = {
		["Mail"] = {2, 8},
		["Battlefield"] = {4, -4},
		["Calendar"] = {0, 5},
		["LFG"] = {2, -2},
		["Clock"] = {0, -5},
		["RightClick"] = {0, 0, -160, 0},
	}
}
-- Voice alerts (FrostAtomUI SpellAlerts port)
C["SpellAlerts"] = {
	["Enable"] = true,
	["Channel"] = "Master",
	["Arena"] = true,
	["Battleground"] = true,
	["World"] = false,
	["TargetOnly"] = true,
	["DefensiveEnd"] = true,
	["ControlOnYou"] = true,
	["UrgentWhenTargeted"] = true,
	["ControlEnd"] = true,
	["Interrupted"] = true,
	["Spells"] = {},
}

-- Macro manager (FrostAtomUI Macros port)
C["Macros"] = {
	["enabled"] = true,
}

-- Miscellaneous Options
C["Misc"] = {
	["AFKCamera"] = false,
	["AlreadyKnown"] = true,
	["Armory"] = false,
	["BGSpam"] = true,
	["DurabilityWarning"] = false,
	["EnhancedMail"] = true,
	["HatTrick"] = true,
	["HideZoneText"] = true,
	["InviteKeyword"] = "inv",
	["ItemLevel"] = true,
	["PvPTimer"] = true,
	["SoloQueue"] = true,
	["SoloQueueSize"] = 26,
	["SoloQueueQueuedSize"] = 34,
	["SoloQueueMouseover"] = true,
	["SpeedyLoad"] = false,
	["CombatAlert"] = true,
	["CombatAlertEnterText"] = "+ combat",
	["CombatAlertLeaveText"] = "- combat",
	["CombatAlertEnterColor"] = { 1, 0.3, 0.3 },
	["CombatAlertLeaveColor"] = { 0.3, 1, 0.3 },
	["MicroMenuFade"] = false,
	["CombatLogFix"] = true,
	["DeathRecap"] = true,
	["DeathRecapAutoOpen"] = false,
	["DeathRecapHeals"] = true,
	["DeathRecapArenaDeaths"] = true,
	["DeathRecapEntries"] = 10,
}
-- Internal Cooldowns Options
C["InternalCooldowns"] = {
	["Enable"] = true,
	["Player"] = true,
	["PlayerDetached"] = false,
	["PlayerSize"] = 26,
	["Target"] = true,
	["Focus"] = true,
	["HideReady"] = false,
	["UnknownTrinkets"] = true,
	["ActiveColor"] = { 0.2, 1, 0.2 },
	["Size"] = 22,
	["Spacing"] = 2,
	["TargetOffsetX"] = 0,
	["TargetOffsetY"] = 4,
	["Slots"] = {
		["trinket"] = true,
		["ring"] = false,
		["weapon"] = false,
		["armor"] = false,
		["enchant"] = false,
		["gem"] = false,
		["set"] = false,
		["talent"] = false,
	},
}
-- Nameplate Options
C["Nameplate"] = {
	["AdditionalHeight"] = 0,
	["AdditionalWidth"] = 0,
	["AuraSize"] = 24,
	["AuraSizeHighlight"] = 28,
	["AuraOffsetY"] = 22,
	["BadColor"] = {199/255, 64/255, 64/255},
	["Combat"] = false,
	["Enable"] = true,
	["EnhanceThreat"] = true,
	["GoodColor"] = {74/255, 173/255, 74/255},
	["HealthValue"] = true,
	["Height"] = 18,
	["NameAbbreviate"] = true,
	["NearColor"] = {217/255, 196/255, 92/255},
	["CastBarName"] = true,
	["Auras"] = true,
	["Width"] = 180,
	-- Pet plate icons (FrostAtomUI ArenaIcons, now everywhere, not just arena)
	["PetIcons"] = true,
	["PetIconsEnemy"] = false,
	["PetIconsFriendly"] = true,
	["PetIconSize"] = 22,
	["PetIconTargetBorder"] = true,
	-- Arena opponent number left of enemy nameplates
	["ArenaNumbers"] = true,
	-- Enemy GCD icon left of the nameplate (SarychUI)
	["GCD"] = true,
	["GCDSize"] = 22,
	["GCDShowPets"] = false,
	-- Totem nameplate icons (FrostAtomUI Totems port)
	["TotemIcons"] = true,
	["TotemFilter"] = "important",
	["TotemIconSize"] = 24,
	["TotemTimer"] = true,
	["TotemPulse"] = true,
	["TotemPulseHeight"] = 4,
	["TotemPulseColor"] = {0.3, 0.75, 1},
	["BlacklistEnable"] = true,
	["Blacklist"] = (function()
		-- FrostAtomUI namePlates.hiddenNames, 1:1 (no totems: unimportant
		-- totems are hidden by the totem filter, not the blacklist).
		local list = {
			"Mirror Image",
			"Viper",
			"Venomous Snake",
			"Army of the Dead Ghoul",
			"Bloodworm",
			"Treant",
			"Spirit Wolf",
			"Val'kyr Protector",
		}
		if GetLocale() == "ruRU" then
			local ru = { "Зеркальное изображение", "Гадюка", "Ядовитая змея", "Войско мертвых", "Кровавый червь", "Древень", "Дух волка", "Валь'кира-защитница" }
			for _, n in ipairs(ru) do list[#list + 1] = n end
		end
		return list
	end)(),
}
-- PowerBar Options
C["PowerBar"] = {
	["Maelstrom"] = true,
	["MaelstromSize"] = 256,
	["MaelstromPulse"] = true,
	["MaelstromPulseAt"] = 5,
	["MaelstromSpellID"] = 1153817, -- Ascension: Maelstrom Weapon
}
-- PulseCD Options
C["PulseCD"] = {
	["Enable"] = false,
	["Size"] = 75,
	["Sound"] = false,
	["AnimationScale"] = 1.5,
	["HoldTime"] = 0,
	["Threshold"] = 3,
}
-- Skins Options
C["Skins"] = {
	["Spy"] = false,
	["CharacterStats"] = true,
	["ChatBubble"] = true,
	["CLCRet"] = false,
	["DBM"] = true,
	["MinimapButtons"] = false,
	["Recount"] = false,
	["Skada"] = false,
	["WeakAuras"] = false,
	["WorldMap"] = false,
	["WorldMapScale"] = 0.80,
	["WorldMapScaleMini"] = 1.20,
}
-- ThreatMeter Options
C["ThreatMeter"] = {
	["Enable"] = false,
	["Width"] = 200,
	["Height"] = 20,
	["MaxBars"] = 4,
	["Spacing"] = 4,
	["FontSize"] = 12,
}
-- Dispel Display Options
C["Dispel"] = {
	["Enable"] = true,
	["ShowIcon"] = true,
	["IconSize"] = 26,
	["IconSide"] = "left",
	["IconGap"] = 4,
	["LineSpacing"] = 4,
	["ShowDispels"] = true,
	["ShowFailed"] = false,
	["ShowInterrupts"] = false,
	["Width"] = 170,
	["FontSize"] = 18,
	["Duration"] = 2,
	["MaxLines"] = 3,
	["DispelColor"] = { 1, 1, 1 },
	["FailColor"] = { 1, 0.35, 0.35 },
	["InterruptColor"] = { 1, 0.82, 0 },
}
-- Tooltip Options
C["Tooltip"] = {
	["Scale"] = 1,
	["Achievements"] = false,
	["ArenaExperience"] = false,
	["Cursor"] = false,
	["Enable"] = true,
	["HealthValue"] = true,
	["HideCombat"] = false,
	["HideButtons"] = false,
	["InstanceLock"] = false,
	["ItemCount"] = true,
	["ItemIcon"] = true,
	["QualityBorder"] = true,
	["RaidIcon"] = true,
	["Rank"] = false,
	["SpellID"] = true,
	["Talents"] = true,
	["Target"] = true,
	["Title"] = true,
	["WhoTargetting"] = true,
}
-- Unitframe Options (oUF-based frames ported from KkthnxUI; Enable gates spawning)
C["Unitframe"] = {
	["Enable"] = true,
	["Texture"] = "budsUI_StatusBar",
	["ClassHealth"] = true,
	["ClassColorBorder"] = true,
	["ThreatHealthColor"] = false,
	["BarBackdrop"] = true,
	["Portrait"] = false,
	["PortraitStyle"] = "3D", -- 3D, 2D, Class
	["SpecIcon"] = true, -- spec icon in the top-right of player/target/focus health bars
	["SpecIconSize"] = 18,
	["HealthPrediction"] = true, -- incoming heals on the health bar
	["AbsorbShields"] = true, -- absorb shields on the health bar
	["HealthPredictionSplit"] = true, -- own heals as a separate segment
	["HealthPredictionColor"] = {0, 0.72, 0.35, 0.8},
	["HealthPredictionOwnColor"] = {0, 0.9, 0.5, 0.9},
	["AbsorbColor"] = {0.4, 0.7, 1, 0.8},
	["RangeFade"] = false, -- need fix
	["RangeAlpha"] = 0.4,
	["GroupDispelOnly"] = true, -- party/raid debuffs: only ones you can dispel
	["AuraWatch"] = true, -- corner dots on party/raid frames for tracked heals

	["HealthFormat"] = "Both", -- None, Current, Percent, Both
	["PowerFormat"] = "Current", -- None, Current, Percent, Both
	["NameColor"] = true,
	["NameLength"] = 18,
	["NameBackground"] = false, -- dark strip behind the name/level texts
	["FontOutline"] = false, -- OUTLINE on unitframe texts instead of shadow
	["PercentHealth"] = false, -- disable ClassHealth, show plain health color
	["BetterPowerColors"] = false, -- override global PowerBarColor table

	["PowerColors"] = {
		["MANA"] = { 0.36, 0.55, 0.81 },
		["RAGE"] = { 0.82, 0.31, 0.31 },
		["FOCUS"] = { 0.90, 0.52, 0.28 },
		["ENERGY"] = { 0.95, 0.76, 0.32 },
		["RUNIC_POWER"] = { 0.33, 0.72, 0.88 },
	},
	["ReactionColors"] = {
		[1] = { 0.82, 0.31, 0.31 },
		[2] = { 0.82, 0.31, 0.31 },
		[3] = { 0.85, 0.45, 0.25 },
		[4] = { 0.95, 0.76, 0.32 },
		[5] = { 0.22, 0.80, 0.30 },
		[6] = { 0.22, 0.80, 0.30 },
		[7] = { 0.22, 0.80, 0.30 },
		[8] = { 0.36, 0.72, 0.88 },
	},

	["Player"] = { ["Enable"] = true, ["Width"] = 190, ["Height"] = 36, ["PowerHeight"] = 16, ["ShowPower"] = true, ["Buffs"] = false, ["Debuffs"] = false, ["ClassPower"] = true, ["AdditionalPower"] = true, ["ShowName"] = false },
	["Target"] = { ["Enable"] = true, ["Width"] = 190, ["Height"] = 36, ["PowerHeight"] = 16, ["ShowPower"] = true, ["Buffs"] = true, ["Debuffs"] = true },
	["TargetOfTarget"] = { ["Enable"] = true, ["Width"] = 60, ["Height"] = 36, ["PowerHeight"] = 12, ["ShowPower"] = false, ["Debuffs"] = false },
	["Pet"] = { ["Enable"] = true, ["Width"] = 90, ["Height"] = 18, ["PowerHeight"] = 12, ["ShowPower"] = true, ["Debuffs"] = false },
	["Focus"] = { ["Enable"] = true, ["Width"] = 150, ["Height"] = 28, ["PowerHeight"] = 12, ["ShowPower"] = true, ["Debuffs"] = true },
	["FocusTarget"] = { ["Enable"] = false, ["Width"] = 80, ["Height"] = 18, ["PowerHeight"] = 12, ["ShowPower"] = true, ["Debuffs"] = false },
	["Party"] = { ["Enable"] = false, ["Width"] = 150, ["Height"] = 22, ["PowerHeight"] = 12, ["ShowPower"] = true, ["ShowSolo"] = false, ["ShowPlayer"] = true, ["Debuffs"] = true, ["DispelHighlight"] = true, ["Portrait"] = false, ["Castbar"] = true, ["RaidStyle"] = false },
	-- Height is the health bar, the power bar (PowerHeight) sits below it.
	-- PowerMode: All, Mana, or None.
	["Raid"] = { ["Enable"] = false, ["Width"] = 80, ["Height"] = 24, ["PowerHeight"] = 6, ["PowerGap"] = 6, ["PowerMode"] = "All", ["GroupsPerRow"] = 5, ["GroupBy"] = "GROUP", ["RaidWide"] = false, ["SortDirection"] = "ASC", ["Orientation"] = "DOWN_RIGHT", ["DispelHighlight"] = true, ["ShowGroupNumber"] = true },
	["Boss"] = { ["Enable"] = true, ["Width"] = 150, ["Height"] = 24, ["PowerHeight"] = 12, ["ShowPower"] = true, ["Spacing"] = 34, ["Debuffs"] = true, ["Castbar"] = true, ["Portrait"] = true },

	["Auras"] = {
		["PerRow"] = 6,
		["NumBuffs"] = 24,
		["NumDebuffs"] = 6,
		["Spacing"] = 6,
		["OnlyPlayerDebuffs"] = false,
		["DebuffsBelow"] = true,
		["AuraOrder"] = "debuffs",
		["SortOwnFirst"] = true,
	},

	["ClassPower"] = {
		["Height"] = 14,
		["Spacing"] = 6,
	},

	["Castbar"] = {
		["Enable"] = true,
		["ShowIcon"] = true,
		["ShowTimer"] = true,
		["ShowSpark"] = true,
		["ShowLatency"] = true,
		["ShowTicks"] = true,
		["TimeToHold"] = 0.4,
		["PlayerWidth"] = 360,
		["PlayerHeight"] = 26,
		["TargetWidth"] = 200,
		["TargetHeight"] = 26,
		["FocusWidth"] = 180,
		["FocusHeight"] = 20,
	},
}
-- Mover positions (integrated with profiles)
C["MoverPositions"] = {}

-- Config Validation to prevent UI breakage from invalid user input
local function ValidateConfig()
	-- General limits
	if type(C.General.UIScale) == "number" then
		C.General.UIScale = math.max(0.4, math.min(1.2, C.General.UIScale))
	else
		C.General.UIScale = 0.71
	end
	
	if type(C.General.BubbleFontSize) == "number" then
		C.General.BubbleFontSize = math.max(8, math.min(32, C.General.BubbleFontSize))
	else
		C.General.BubbleFontSize = 12
	end

	-- Media limits
	if type(C.Media.Font_Size) == "number" then
		C.Media.Font_Size = math.max(8, math.min(32, C.Media.Font_Size))
	else
		C.Media.Font_Size = 12
	end

	if type(C.Media.Combat_Font_Size) == "number" then
		C.Media.Combat_Font_Size = math.max(8, math.min(64, C.Media.Combat_Font_Size))
	else
		C.Media.Combat_Font_Size = 16
	end

	-- Chat limits
	if type(C.Chat.Width) == "number" then
		C.Chat.Width = math.max(200, math.min(800, C.Chat.Width))
	else
		C.Chat.Width = 400
	end

	if type(C.Chat.Height) == "number" then
		C.Chat.Height = math.max(100, math.min(600, C.Chat.Height))
	else
		C.Chat.Height = 150
	end

	if type(C.Chat.BigWidth) == "number" then
		C.Chat.BigWidth = math.max(200, math.min(800, C.Chat.BigWidth))
	else
		C.Chat.BigWidth = 400
	end

	if type(C.Chat.BigHeight) == "number" then
		C.Chat.BigHeight = math.max(100, math.min(800, C.Chat.BigHeight))
	else
		C.Chat.BigHeight = 400
	end

	-- PowerBar limits
	if type(C.PowerBar.MaelstromSize) == "number" then
		C.PowerBar.MaelstromSize = math.max(64, math.min(512, C.PowerBar.MaelstromSize))
	else
		C.PowerBar.MaelstromSize = 256
	end
end

ValidateConfig()

-- Snapshot pristine defaults for budsUI_Config (option tooltips, right-click reset).
do
	local function DeepCopyDefaults(src)
		if type(src) ~= "table" then return src end
		local copy = {}
		for k, v in pairs(src) do
			copy[k] = DeepCopyDefaults(v)
		end
		return copy
	end
	K.ConfigDefaults = DeepCopyDefaults(C)
end
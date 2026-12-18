-- budsUI :: combat text (xCT port): outgoing and incoming frames with live options
local K, C, L, _ = select(2, ...):unpack()

local _G = _G
local bit_band = bit.band
local floor, random = math.floor, math.random
local format = string.format
local select, time, unpack = select, time, unpack
local GetSpellInfo = GetSpellInfo
local UnitGUID = UnitGUID
local UnitClass = UnitClass
local UnitName = UnitName
local CreateFrame, UIParent = CreateFrame, UIParent

local PET_ATTACK_TEXTURE = PET_ATTACK_TEXTURE
local FRAME_NAME = "budsUICombatText"
local MOVER_KEY = "CombatText"
local DAMAGE_MOVER_KEY = "CombatTextDamage"
local HEALING_MOVER_KEY = "CombatTextHealing"
local BLANK_TEXTURE = "Interface\\AddOns\\" .. (K.Directory or "budsUI") .. "\\Media\\Textures\\Empty.tga"
local FALLBACK_DAMAGE_ICON = "Interface\\Icons\\INV_Sword_04"
local FALLBACK_HEAL_ICON = "Interface\\Icons\\Spell_Holy_Heal"

local OVERKILL_FMT = _G.L_COMBATTEXT_OVERKILL or " (overkill: %s)"
local OVERHEAL_FMT = _G.L_COMBATTEXT_OVERHEAL or "%s (overheal %s)"

local BLIZZ_CVARS = { "CombatLogPeriodicSpells", "PetMeleeDamage", "CombatDamage", "CombatHealing" }
local DMG_KEYS = { 1, 2, 4, 8, 16, 32, 64 }
local DMG_COLOR = {
	[1] = { 1, 1, 0 },
	[2] = { 1, .9, .5 },
	[4] = { 1, .5, 0 },
	[8] = { .3, 1, .3 },
	[16] = { .5, 1, 1 },
	[32] = { .5, .5, 1 },
	[64] = { 1, .5, 1 },
}
local INCOMING_DMG_PHYS = { .75, .1, .1 }
local INCOMING_DMG_PHYS_CRIT = { 1, .1, .1 }
local INCOMING_DMG_SPELL = { .75, .3, .85 }
local INCOMING_DMG_SPELL_CRIT = { 1, .35, 1 }
local INCOMING_HEAL_NORMAL = { .1, .75, .1 }
local INCOMING_HEAL_CRIT = { .1, 1, .1 }
local INCOMING_HEAL_PERIODIC = { .1, .5, .1 }

local INCOMING_SCHOOL_CRIT = {
	[1] = INCOMING_DMG_PHYS_CRIT,
	[2] = { 1, 1, .7 },
	[4] = { 1, .7, .35 },
	[8] = { .55, 1, .55 },
	[16] = { .75, 1, 1 },
	[32] = { .75, .75, 1 },
	[64] = { 1, .7, 1 },
}

local function IncomingDamageColor(spellSchool, critical, isSpell)
	if not isSpell or spellSchool == 1 then
		return critical and INCOMING_DMG_PHYS_CRIT or INCOMING_DMG_PHYS
	end
	local color = DMG_COLOR[spellSchool]
	if not color then
		return critical and INCOMING_DMG_SPELL_CRIT or INCOMING_DMG_SPELL
	end
	if critical then
		return INCOMING_SCHOOL_CRIT[spellSchool] or color
	end
	return color
end

local AFFILIATION_MINE = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x00000001
local TYPE_PET = COMBATLOG_OBJECT_TYPE_PET or 0x00001000
local TYPE_GUARDIAN = COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x00002000

local MERGE_SPELLS = {
	[122] = 0,
	[139] = 3,
	[172] = 3,
	[348] = 3,
	[589] = 6,
	[596] = 0.5,
	[774] = 3,
	[779] = 0,
	[980] = 3,
	[1079] = 2,
	[1449] = 0.5,
	[1680] = 3,
	[1822] = 3,
	[1978] = 3,
	[2120] = 0,
	[2643] = 0,
	[2812] = 0.5,
	[2818] = 0,
	[2944] = 6.5,
	[5570] = 3,
	[5857] = 0,
	[8050] = 3,
	[8680] = 0,
	[8921] = 3,
	[11366] = 3,
	[12654] = 3,
	[12721] = 3,
	[15237] = 0,
	[15290] = 5,
	[15407] = 3,
	[20153] = 3,
	[20167] = 3,
	[20187] = 3,
	[20267] = 5,
	[20424] = 1,
	[23455] = 3,
	[23880] = 3,
	[25504] = 0.5,
	[25742] = 0,
	[27086] = 4,
	[27243] = 3,
	[27285] = 0,
	[30108] = 3,
	[30213] = 0,
	[30294] = 3,
	[31661] = 0,
	[31803] = 6,
	[31935] = 3,
	[32175] = 3,
	[32546] = 3,
	[33110] = 3,
	[33745] = 3,
	[33763] = 3,
	[34861] = 0.5,
	[34914] = 6,
	[42208] = 0,
	[42463] = 3,
	[42917] = 0.5,
	[42921] = 3,
	[42925] = 4,
	[42926] = 4,
	[42931] = 3,
	[42938] = 3,
	[42945] = 3,
	[42950] = 0.5,
	[43813] = 3,
	[44457] = 3,
	[44461] = 3,
	[45462] = 3,
	[45902] = 3,
	[46968] = 0.5,
	[47465] = 0,
	[47468] = 4,
	[47502] = 0.5,
	[47520] = 0.5,
	[47666] = 3,
	[47750] = 3,
	[47811] = 0,
	[47818] = 6,
	[47822] = 3,
	[47834] = 3,
	[47843] = 0,
	[47847] = 0,
	[47857] = 3,
	[47864] = 0,
	[47893] = 10,
	[47994] = 3,
	[48068] = 0,
	[48072] = 0,
	[48078] = 0.5,
	[48160] = 0,
	[48300] = 0,
	[48438] = 3,
	[48441] = 3,
	[48443] = 3,
	[48445] = 3,
	[48451] = 0,
	[48463] = 0,
	[48466] = 3,
	[48468] = 0,
	[48503] = 3,
	[48562] = 0.5,
	[48568] = 0,
	[48574] = 0,
	[48817] = 0,
	[48819] = 8,
	[49020] = 3,
	[49048] = 0.5,
	[49065] = 3,
	[49143] = 3,
	[49184] = 0.5,
	[49271] = 0.5,
	[49800] = 0,
	[49941] = 0.5,
	[49998] = 3,
	[50288] = 3,
	[50475] = 3,
	[50526] = 3,
	[50590] = 11,
	[50622] = 3,
	[51460] = 0,
	[51723] = 0.5,
	[52000] = 3,
	[52042] = 4,
	[52212] = 3,
	[53022] = 3,
	[53190] = 0.8,
	[53195] = 0,
	[53227] = 0.5,
	[53251] = 3,
	[53365] = 4,
	[53385] = 0.5,
	[53595] = 3,
	[53652] = 3,
	[53742] = 0,
	[54053] = 0,
	[54172] = 3,
	[54181] = 3,
	[54968] = 1,
	[55050] = 0.5,
	[55078] = 3,
	[55095] = 3,
	[55262] = 3,
	[55459] = 0.5,
	[55536] = 3,
	[55694] = 3,
	[56161] = 3,
	[56350] = 5,
	[56488] = 3.5,
	[56815] = 3,
	[57965] = 3,
	[57970] = 3,
	[58381] = 0,
	[58433] = 0.5,
	[58735] = 0.5,
	[59159] = 3,
	[59653] = 0,
	[61290] = 3,
	[61291] = 0.5,
	[61295] = 3,
	[61654] = 3,
	[61840] = 3,
	[62078] = 0.5,
	[63106] = 3,
	[63544] = 3,
	[63675] = 3,
	[64801] = 3,
	[64844] = 3,
	[66922] = 0,
	[69766] = 0.5,
	[70691] = 3,
	[70809] = 3,
	[70842] = 0,
	[70872] = 0,
	[71023] = 0,
	[71829] = 0.5,
	[71865] = 0.5,
	[71866] = 0,
	[71868] = 3,
	[71904] = 3.5,
	[72672] = 0.5,
	[75493] = 0.5,
	[75494] = 3,
	[77489] = 0,
	[81269] = 0,
	[85421] = 0,
	[85455] = 0,
	[87389] = 0,
	[87532] = 0,
	[89753] = 0,
	[94009] = 3,
}

local MERGE_ALIASES = {
	[2818] = 57970,
	[27285] = 27243,
	[32176] = 32175,
	[44949] = 1680,
	[45297] = 49271,
	[46924] = 50622,
	[49821] = 53022,
	[52874] = 51723,
	[53195] = 53190,
	[55362] = 44457,
	[66188] = 49998,
	[66196] = 49143,
	[66198] = 49020,
	[66215] = 45902,
	[66216] = 45462,
	[66217] = 56815,
	[71865] = 71868,
	[72451] = 72672,
	[72463] = 72672,
	[72671] = 72672,
	[75493] = 75494,
	[61299] = 61295,
	[61300] = 61295,
	[61301] = 61295,
}

local CLASS_HEAL_FILTER = {
	WARLOCK = { 47893, 63106, 54181, 89653, 79268, 30294 },
	DRUID = { 20267, 34299 },
	PALADIN = { 20267, 34299 },
	PRIEST = { 2944, 15290 },
	WARRIOR = { 20267, 34299, 23880 },
	HUNTER = { 20267, 34299 },
	DEATHKNIGHT = { 20267, 34299, 50475, 53365 },
	ROGUE = { 20267, 34299 },
}

local HEAL_FILTER, SQ, HQ = {}, {}, {}
local spellIconCache = {}
local guardianOwner = {}
local playerGUID, petGUID

local function NewTextFrame(name)
	local f = CreateFrame("ScrollingMessageFrame", name, UIParent)
	f:SetShadowColor(0, 0, 0, 1)
	f:SetShadowOffset(1.25, -1.25)
	f:SetFading(true)
	f:SetFadeDuration(0.5)
	f:SetSpacing(2)
	f:SetClampedToScreen(true)
	f:Hide()
	return f
end

local frame = NewTextFrame(FRAME_NAME)
local damageFrame = NewTextFrame("budsUICombatTextDamage")
local healingFrame = NewTextFrame("budsUICombatTextHealing")
local allFrames = { frame, damageFrame, healingFrame }

local defaultDamageFont = _G.DAMAGE_TEXT_FONT

local function SpellIcon(spellId)
	if not spellId or spellId == 0 then return nil end
	local cached = spellIconCache[spellId]
	if cached == nil then
		local _, _, icon = GetSpellInfo(spellId)
		cached = icon or false
		spellIconCache[spellId] = cached
	end
	return cached or nil
end

local function IconTag(icon, size)
	return " |T" .. icon .. ":" .. size .. ":" .. size .. ":0:0:64:64:5:59:5:59|t"
end

local function Decorate(text, icon, opt, iconSize, justify)
	if not opt.Icons then return text end
	local tag = IconTag(icon or BLANK_TEXTURE, iconSize or opt.IconSize or 28)
	if (justify or opt.Justify) == "LEFT" then
		return tag:sub(2) .. text
	end
	return text .. tag
end

local function FormatNumber(amount, opt)
	if type(amount) ~= "number" then return tostring(amount) end
	local negative = amount < 0
	local value = negative and -amount or amount
	local text
	if opt.Abbreviate then
		local decimals = opt.AbbreviateDecimal ~= false
		if value >= 1000000 then
			if decimals then
				text = tostring(floor((value + 50000) / 100000) / 10) .. "M"
			else
				text = tostring(floor((value + 500000) / 1000000)) .. "M"
			end
		elseif value >= 1000 then
			if decimals then
				text = tostring(floor((value + 50) / 100) / 10) .. "K"
			else
				text = tostring(floor((value + 500) / 1000)) .. "K"
			end
		else
			text = tostring(value)
		end
	elseif opt.SeparateThousands then
		text = tostring(value)
		while true do
			local newText, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
			if count == 0 then break end
			text = newText
		end
	else
		text = tostring(value)
	end
	if negative then return "-" .. text end
	return text
end

local function UpdateUnitGUIDs()
	playerGUID = UnitGUID and UnitGUID("player")
	petGUID = UnitGUID and UnitGUID("pet")
end

local function IsOwnPetOrGuardian(sourceGUID, sourceFlags)
	if sourceGUID and petGUID and sourceGUID == petGUID then return true end
	if bit_band(sourceFlags or 0, AFFILIATION_MINE) ~= 0 then
		local flags = sourceFlags or 0
		if bit_band(flags, TYPE_GUARDIAN) ~= 0 or bit_band(flags, TYPE_PET) ~= 0 then
			return true
		end
	end
	return false
end

local function FormatHealerName(name, opt)
	if opt.IncomingHealNames == false or not name or name == "" then return nil end
	local display = name
	local stripped = name
	if opt.IncomingHealStripRealm ~= false then
		stripped = name:match("^(.*)%-[^-]+$") or name
		display = stripped
	end
	if opt.IncomingHealClassColor ~= false and UnitClass then
		local _, class = UnitClass(name)
		if not class and stripped ~= name then
			_, class = UnitClass(stripped)
		end
		local color = class and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[class]
		if color then
			if color.colorStr then
				display = "|c" .. color.colorStr .. display .. "|r"
			else
				display = format("|cff%02x%02x%02x%s|r",
					floor((color.r or 1) * 255 + 0.5), floor((color.g or 1) * 255 + 0.5), floor((color.b or 1) * 255 + 0.5), display)
			end
		end
	end
	return display
end

local function BuildClassSpells()
	for k in pairs(HEAL_FILTER) do HEAL_FILTER[k] = nil end
	local class = select(2, UnitClass("player"))
	local filter = class and CLASS_HEAL_FILTER[class]
	if filter then
		for i = 1, #filter do HEAL_FILTER[filter[i]] = true end
	end
end

local function MergeKey(spellId)
	local alias = MERGE_ALIASES[spellId]
	if alias and MERGE_SPELLS[alias] ~= nil then return alias end
	if MERGE_SPELLS[spellId] ~= nil then return spellId end
	return nil
end

local function MergeInterval(key, opt)
	local interval = MERGE_SPELLS[key]
	if interval and interval > 0 then return interval end
	return opt.MergeAoeSpamTime or 3
end

local function ResetSpamQueue()
	for k in pairs(SQ) do SQ[k] = nil end
	for k in pairs(HQ) do HQ[k] = nil end
end

-- ===== blizzard combat text =====
local blizzSuppressed = false
local savedOnLoad, savedOnEvent, savedOnUpdate, savedAddMessage
local savedCVarValues

local function GetScriptSafe(object, script)
	if not object.GetScript then return nil end
	local ok, value = pcall(object.GetScript, object, script)
	return ok and value or nil
end

local function SetBlizzardSuppressed(suppress)
	local ct = _G.CombatText
	if not ct then return end
	if suppress == blizzSuppressed then return end
	if suppress then
		savedOnLoad = GetScriptSafe(ct, "OnLoad")
		savedOnEvent = GetScriptSafe(ct, "OnEvent")
		savedOnUpdate = GetScriptSafe(ct, "OnUpdate")
		savedAddMessage = savedAddMessage or _G.CombatText_AddMessage
		ct:UnregisterAllEvents()
		ct:SetScript("OnLoad", nil)
		ct:SetScript("OnEvent", nil)
		ct:SetScript("OnUpdate", nil)
		if _G.CombatText_ClearAnimationList then _G.CombatText_ClearAnimationList() end
		_G.CombatText_AddMessage = function() end
		blizzSuppressed = true
	else
		ct:SetScript("OnLoad", savedOnLoad or _G.CombatText_OnLoad)
		ct:SetScript("OnEvent", savedOnEvent or _G.CombatText_OnEvent)
		ct:SetScript("OnUpdate", savedOnUpdate or _G.CombatText_OnUpdate)
		_G.CombatText_AddMessage = savedAddMessage or _G.Blizzard_CombatText_AddMessage or function() end
		blizzSuppressed = false
		if _G.CombatText_UpdateDisplayedMessages then
			_G.CombatText_UpdateDisplayedMessages()
		end
	end
end

local function SetBlizzardCVars(disable)
	if disable then
		if not savedCVarValues then
			savedCVarValues = {}
			for i = 1, #BLIZZ_CVARS do
				local name = BLIZZ_CVARS[i]
				savedCVarValues[name] = _G.GetCVar and _G.GetCVar(name) or nil
			end
		end
		for i = 1, #BLIZZ_CVARS do
			K.SafeSetCVar(BLIZZ_CVARS[i], 0)
		end
	elseif savedCVarValues then
		for i = 1, #BLIZZ_CVARS do
			local name = BLIZZ_CVARS[i]
			if savedCVarValues[name] ~= nil then
				K.SafeSetCVar(name, savedCVarValues[name])
			end
		end
		savedCVarValues = nil
	end
end

local HIDDEN_PANEL_NAMES = {
	"InterfaceOptionsCombatTextPanelFriendlyHealerNames",
	"InterfaceOptionsCombatTextPanelFCTDropDown",
}
local HIDDEN_PANEL_NAMES_OFF = {
	"InterfaceOptionsCombatTextPanelTargetDamage",
	"InterfaceOptionsCombatTextPanelPeriodicDamage",
	"InterfaceOptionsCombatTextPanelPetDamage",
	"InterfaceOptionsCombatTextPanelHealing",
}
local hiddenPanels = {}

local function BlizzLabel()
	return _G.COMBAT_TEXT_LABEL or _G.COMBATTEXT_LABEL or "Combat Text"
end

local function ApplyBlizzardPanels(enabled, blizzNumbers)
	for i = 1, #hiddenPanels do
		local widget = hiddenPanels[i]
		if widget and widget.Show then widget:Show() end
	end
	for k in pairs(hiddenPanels) do hiddenPanels[k] = nil end
	local title = _G.InterfaceOptionsCombatTextPanelTitle
	if enabled then
		local function hideName(name)
			local widget = _G[name]
			if widget and widget.Hide then
				widget:Hide()
				hiddenPanels[#hiddenPanels + 1] = widget
			end
		end
		for i = 1, #HIDDEN_PANEL_NAMES do hideName(HIDDEN_PANEL_NAMES[i]) end
		if not blizzNumbers then
			for i = 1, #HIDDEN_PANEL_NAMES_OFF do hideName(HIDDEN_PANEL_NAMES_OFF[i]) end
		end
		if title and title.SetText then
			title:SetText(BlizzLabel() .. " (budsUI)")
		end
	elseif title and title.SetText then
		title:SetText(BlizzLabel())
	end
end

local function ApplyDamageFont(enabled)
	local opt = C.CombatText
	if enabled and opt.DamageStyle then
		_G.DAMAGE_TEXT_FONT = opt.DamageFont or defaultDamageFont
	elseif C.General and C.General.ReplaceBlizzardFonts and C.Media and C.Media.Combat_Font then
		_G.DAMAGE_TEXT_FONT = C.Media.Combat_Font
	else
		_G.DAMAGE_TEXT_FONT = defaultDamageFont
	end
end

-- ===== frame style =====
local function ScrollWheel(self, delta)
	if delta > 0 then
		self:ScrollUp()
	elseif delta < 0 then
		self:ScrollDown()
	end
end

local function ApplyTextFrame(f, opt, width, height, fontSize, iconSize, justify)
	width = width or opt.Width or 150
	height = height or opt.Height or 250
	fontSize = fontSize or opt.FontSize or 14
	f:SetSize(width, height)
	f:SetFont(opt.Font or "Fonts\\ARIALN.ttf", fontSize, opt.FontStyle or "")
	f:SetTimeVisible(opt.TimeVisible or 3)
	f:SetJustifyH(justify or opt.Justify or "RIGHT")
	f:SetClampRectInsets(0, 0, fontSize, 0)
	if opt.Scrollable then
		f:SetMaxLines(math.max(1, floor(opt.MaxLines or 64)))
		f:EnableMouseWheel(true)
		f:SetScript("OnMouseWheel", ScrollWheel)
	else
		f:EnableMouseWheel(false)
		f:SetScript("OnMouseWheel", nil)
		f:SetMaxLines(math.max(1, floor(height / math.max(1, fontSize))))
	end
	local mover = f.budsUI_Mover
	if mover and mover.SetSize then
		mover:SetSize(width, height)
	end
end

-- ===== spam / heal merge =====
local function QueueSpam(key, rawamount, icon, color, suffix, interval, overheal)
	local entry = SQ[key]
	if not entry then
		entry = { queue = 0, color = color, count = 0, last = 0, locked = false, icon = icon, suffix = suffix, interval = interval or 3, overheal = 0 }
		SQ[key] = entry
	end
	entry.locked = true
	entry.queue = entry.queue + rawamount
	entry.icon = icon or entry.icon
	entry.suffix = suffix or entry.suffix
	entry.color = color
	entry.interval = interval or entry.interval
	entry.overheal = (entry.overheal or 0) + (overheal or 0)
	entry.count = entry.count + 1
	entry.locked = false
end

local function QueueHealMerge(key, amount, overheal, healerName, icon, color)
	local entry = HQ[key]
	if not entry then
		entry = { total = 0, overheal = 0, count = 0, last = 0, healer = healerName, icon = icon, color = color }
		HQ[key] = entry
	end
	entry.total = entry.total + amount
	entry.overheal = entry.overheal + (overheal or 0)
	entry.count = entry.count + 1
	entry.healer = healerName or entry.healer
	entry.icon = icon or entry.icon
	entry.color = color
end

local spamAccum = 0
local function FlushSpam(_, elapsed)
	spamAccum = spamAccum + elapsed
	if spamAccum <= 0.5 then return end
	spamAccum = 0
	local opt = C.CombatText
	if not opt then return end
	local life = opt.MergeAoeSpamTime or 3
	if life < 1 then life = 1 end
	local utime = time()
	for _, entry in pairs(SQ) do
		if not entry.locked and entry.queue > 0 and entry.last + (entry.interval or life) <= utime then
			entry.last = utime
			local count = ""
			if entry.count > 1 then
				count = " |cffFFFFFFx" .. entry.count .. "|r"
			end
			local text = FormatNumber(entry.queue, opt)
			if entry.overheal and entry.overheal > 0 and opt.ShowOverhealSuffix == true then
				text = format(OVERHEAL_FMT, text, FormatNumber(entry.overheal, opt))
			end
			text = text .. (entry.suffix or "")
			local line = Decorate(text, entry.icon, opt, opt.IconSize or 28, opt.Justify or "RIGHT") .. count
			local color = entry.color
			if color and color[1] then
				frame:AddMessage(line, color[1], color[2], color[3])
			else
				frame:AddMessage(line)
			end
			entry.queue = 0
			entry.count = 0
			entry.overheal = 0
			entry.suffix = nil
			entry.icon = nil
		end
	end
	for _, entry in pairs(HQ) do
		if entry.count > 0 and entry.last + life <= utime then
			entry.last = utime
			local text = "+" .. FormatNumber(entry.total, opt)
			if opt.ShowOverhealSuffix == true and entry.overheal > 0 then
				text = format(OVERHEAL_FMT, text, FormatNumber(entry.overheal, opt))
			end
			local display = FormatHealerName(entry.healer, opt)
			local justify = opt.IncomingHealingJustify or opt.Justify or "RIGHT"
			if display then
				if justify == "LEFT" then
					text = text .. " " .. display
				else
					text = display .. " " .. text
				end
			end
			if entry.count > 1 then
				text = text .. " |cffFFFFFFx" .. entry.count .. "|r"
			end
			text = Decorate(text, entry.icon, opt, opt.IncomingHealingIconSize or opt.IconSize or 28, justify)
			local color = entry.color
			if color and color[1] then
				healingFrame:AddMessage(text, color[1], color[2], color[3])
			else
				healingFrame:AddMessage(text)
			end
			entry.total = 0
			entry.overheal = 0
			entry.count = 0
			entry.icon = nil
		end
	end
end

-- ===== outgoing damage =====
local function SwingIcon(sourceGUID, sourceFlags)
	if IsOwnPetOrGuardian(sourceGUID, sourceFlags) then
		return PET_ATTACK_TEXTURE or FALLBACK_DAMAGE_ICON
	end
	return SpellIcon(6603) or FALLBACK_DAMAGE_ICON
end

local function OverkillSuffix(opt, overkill)
	if opt.ShowOverkill ~= false and overkill and overkill > 0 then
		return format(OVERKILL_FMT, FormatNumber(overkill, opt))
	end
end

local function BuildDamageText(opt, amount, critical, overkill)
	local text = FormatNumber(amount, opt)
	if critical then
		text = (opt.CritPrefix or "") .. text .. (opt.CritPostfix or "")
	end
	local suffix = OverkillSuffix(opt, overkill)
	if suffix then text = text .. suffix end
	return text
end

local function HandleDamage(opt, eventType, sourceGUID, sourceFlags, ...)
	local iconSize = opt.IconSize or 28
	local threshold = opt.Threshold or 0

	if eventType == "SWING_DAMAGE" then
		local amount, overkill, _, _, _, _, critical = select(1, ...)
		if amount and amount >= threshold then
			local suffix = OverkillSuffix(opt, overkill)
			local icon = opt.Icons and SwingIcon(sourceGUID, sourceFlags) or nil
			if opt.MergeSwings then
				local key = IsOwnPetOrGuardian(sourceGUID, sourceFlags) and "swing_pet" or "swing_melee"
				QueueSpam(key, amount, icon, nil, suffix, 6)
				return
			end
			local text = FormatNumber(amount, opt)
			if critical then
				text = (opt.CritPrefix or "") .. text .. (opt.CritPostfix or "")
			end
			if suffix then text = text .. suffix end
			frame:AddMessage(Decorate(text, icon, opt, iconSize))
		end

	elseif eventType == "RANGE_DAMAGE" then
		local spellId, _, _, amount, overkill, _, _, _, _, critical = select(1, ...)
		if amount and amount >= threshold then
			local suffix = OverkillSuffix(opt, overkill)
			local icon = opt.Icons and SpellIcon(spellId) or nil
			local key, interval
			if opt.MergeRanged and spellId == 75 then
				key, interval = "ranged_auto", 6
			elseif opt.MergeAoeSpam then
				key = MergeKey(spellId)
				if key then interval = MergeInterval(key, opt) end
			end
			if key then
				QueueSpam(key, amount, icon or (opt.Icons and BLANK_TEXTURE or nil), nil, suffix, interval)
				return
			end
			local text = FormatNumber(amount, opt)
			if critical then
				text = (opt.CritPrefix or "") .. text .. (opt.CritPostfix or "")
			end
			if suffix then text = text .. suffix end
			frame:AddMessage(Decorate(text, icon, opt, iconSize))
		end

	elseif eventType == "SPELL_DAMAGE" or (eventType == "SPELL_PERIODIC_DAMAGE" and opt.DotDamage) then
		local spellId, _, spellSchool, amount, overkill, _, _, _, _, critical = select(1, ...)
		if amount and amount >= threshold then
			local icon = opt.Icons and SpellIcon(spellId) or nil
			local color
			if opt.DamageColor then
				color = DMG_COLOR[spellSchool] or DMG_COLOR[1]
			else
				color = { 1, 1, 0 }
			end
			local suffix = OverkillSuffix(opt, overkill)
			if opt.MergeAoeSpam then
				local key = MergeKey(spellId)
				if key then
					QueueSpam(key, amount, icon or (opt.Icons and BLANK_TEXTURE or nil), color, suffix, MergeInterval(key, opt))
					return
				end
			end
			local text = FormatNumber(amount, opt)
			if critical then
				text = (opt.CritPrefix or "") .. text .. (opt.CritPostfix or "")
			end
			if suffix then text = text .. suffix end
			text = Decorate(text, icon or BLANK_TEXTURE, opt, iconSize)
			frame:AddMessage(text, color[1], color[2], color[3])
		end

	elseif eventType == "SWING_MISSED" then
		local missType = select(1, ...)
		if missType then
			local icon = opt.Icons and SwingIcon(sourceGUID, sourceFlags) or nil
			frame:AddMessage(Decorate(tostring(missType), icon, opt, iconSize))
		end

	elseif eventType == "SPELL_MISSED" or eventType == "RANGE_MISSED" then
		local spellId, _, _, missType = select(1, ...)
		if missType then
			local icon = opt.Icons and SpellIcon(spellId) or nil
			frame:AddMessage(Decorate(tostring(missType), icon, opt, iconSize))
		end
	end
end

local function HandleHeal(opt, eventType, ...)
	if eventType ~= "SPELL_HEAL" and not (eventType == "SPELL_PERIODIC_HEAL" and opt.ShowHots) then
		return
	end
	local spellId, _, _, amount, overhealing, _, critical = select(1, ...)
	if HEAL_FILTER[spellId] then return end
	if not amount or amount < (opt.HealThreshold or 0) then return end
	local overheal = overhealing or 0
	if opt.ShowOverheal == false then
		amount = amount - overheal
		if amount < 1 then return end
		overheal = 0
	end
	local rawamount = amount
	local color
	if critical then
		color = { .1, 1, .1 }
	else
		color = { .1, .65, .1 }
	end
	local icon = opt.Icons and SpellIcon(spellId) or nil
	if opt.MergeAoeSpam then
		local key = MergeKey(spellId)
		if key then
			QueueSpam(key, rawamount, icon or (opt.Icons and BLANK_TEXTURE or nil), color, nil, MergeInterval(key, opt), overheal)
			return
		end
	end
	local text = FormatNumber(amount, opt)
	if critical then
		text = (opt.CritPrefix or "") .. text .. (opt.CritPostfix or "")
	end
	if opt.ShowOverhealSuffix == true and overheal > 0 then
		text = format(OVERHEAL_FMT, text, FormatNumber(overheal, opt))
	end
	frame:AddMessage(Decorate(text, icon, opt, opt.IconSize or 28, opt.Justify or "RIGHT"), color[1], color[2], color[3])
end

-- ===== incoming damage =====
local function AddIncomingDamage(opt, amount, overkill, critical, spellId, isSpell, fallbackIcon, spellSchool)
	if not amount or amount < (opt.IncomingDamageThreshold or 0) then return end
	local text = "-" .. FormatNumber(amount, opt)
	local icon
	if opt.Icons then
		icon = SpellIcon(spellId) or fallbackIcon or FALLBACK_DAMAGE_ICON
	end
	local color = IncomingDamageColor(spellSchool, critical, isSpell)
	damageFrame:AddMessage(Decorate(text, icon, opt, opt.IncomingDamageIconSize or opt.IconSize or 28,
		opt.IncomingDamageJustify or opt.Justify or "RIGHT"), color[1], color[2], color[3])
end

local function HandleIncomingDamage(opt, eventType, ...)
	if eventType == "SWING_DAMAGE" then
		local amount, overkill, spellSchool, _, _, _, critical = select(1, ...)
		AddIncomingDamage(opt, amount, overkill, critical, nil, false, nil, spellSchool)
	elseif eventType == "SPELL_DAMAGE" or eventType == "SPELL_PERIODIC_DAMAGE" or eventType == "RANGE_DAMAGE" then
		local spellId, _, spellSchool, amount, overkill, _, _, _, _, critical = select(1, ...)
		AddIncomingDamage(opt, amount, overkill, critical, spellId, true, nil, spellSchool)
	elseif eventType == "ENVIRONMENTAL_DAMAGE" then
		local _, amount, overkill, school = select(1, ...)
		AddIncomingDamage(opt, amount, overkill, nil, nil, false, nil, school)
	end
end

-- ===== incoming healing =====
local function HandleIncomingHeal(opt, eventType, sourceGUID, sourceName, ...)
	if eventType ~= "SPELL_HEAL" and eventType ~= "SPELL_PERIODIC_HEAL" then return end
	local spellId, _, _, amount, overhealing, _, critical = select(1, ...)
	if not amount or amount < (opt.IncomingHealingThreshold or 0) then return end
	local overheal = overhealing or 0
	if opt.ShowOverheal == false then
		amount = amount - overheal
		if amount < 1 then return end
		overheal = 0
	end
	local color
	if eventType == "SPELL_PERIODIC_HEAL" then
		color = INCOMING_HEAL_PERIODIC
	elseif critical then
		color = INCOMING_HEAL_CRIT
	else
		color = INCOMING_HEAL_NORMAL
	end
	local healerName = guardianOwner[sourceGUID] or sourceName or ""
	local icon = opt.Icons and (SpellIcon(spellId) or FALLBACK_HEAL_ICON) or nil
	if opt.MergeHealing ~= false and eventType == "SPELL_PERIODIC_HEAL" then
		local spellKey = MergeKey(spellId)
		if spellKey then
			local healerKey = sourceGUID or healerName or "?"
			QueueHealMerge(tostring(healerKey) .. ":" .. tostring(spellKey), amount, overheal, healerName, icon, color)
			return
		end
	end
	local text = "+" .. FormatNumber(amount, opt)
	if opt.ShowOverhealSuffix == true and overheal > 0 then
		text = format(OVERHEAL_FMT, text, FormatNumber(overheal, opt))
	end
	local display = FormatHealerName(healerName, opt)
	local justify = opt.IncomingHealingJustify or opt.Justify or "RIGHT"
	if display then
		if justify == "LEFT" then
			text = text .. " " .. display
		else
			text = display .. " " .. text
		end
	end
	healingFrame:AddMessage(Decorate(text, icon, opt, opt.IncomingHealingIconSize or opt.IconSize or 28, justify),
		color[1], color[2], color[3])
end

-- ===== combat log =====
local function ProcessCombatLog(timestamp, eventType, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, ...)
	local opt = C.CombatText
	if not opt or opt.Enable ~= true then return end
	if not sourceGUID then return end
	if not playerGUID then UpdateUnitGUIDs() end
	local pguid = playerGUID

	if eventType == "SPELL_SUMMON" then
		if sourceGUID == pguid and destGUID then
			guardianOwner[destGUID] = sourceName or (UnitName and UnitName("player")) or "?"
		end
		return
	end
	if eventType == "UNIT_DIED" or eventType == "PARTY_KILL" then
		if destGUID then guardianOwner[destGUID] = nil end
		return
	end

	if opt.Damage == true then
		local owned = sourceGUID == pguid
			or (opt.PetDamage and IsOwnPetOrGuardian(sourceGUID, sourceFlags))
		if owned and not (sourceGUID == pguid and destGUID == pguid) then
			HandleDamage(opt, eventType, sourceGUID, sourceFlags, ...)
		end
	end

	if opt.Healing == true and sourceGUID == pguid then
		HandleHeal(opt, eventType, ...)
	end

	if opt.IncomingDamage ~= false and destGUID == pguid then
		HandleIncomingDamage(opt, eventType, ...)
	end

	if opt.IncomingHealing ~= false and destGUID == pguid then
		HandleIncomingHeal(opt, eventType, sourceGUID, sourceName, ...)
	end
end

local function OnCombatLog(_, _, ...)
	local timestamp, eventType, third = ...
	if type(third) == "boolean" then
		ProcessCombatLog(timestamp, eventType, select(4, ...))
	else
		ProcessCombatLog(...)
	end
end

-- ===== test mode =====
local testActive = false
local testAccum = 0

local function TestOnUpdate(_, elapsed)
	local opt = C.CombatText
	local interval = random(65, 1000) / 250
	testAccum = testAccum + elapsed
	if testAccum <= interval then return end
	testAccum = 0

	local amount = random(40000)
	local text = FormatNumber(amount, opt)
	local icon = opt.Icons and SpellIcon(amount) or nil
	local color
	if opt.DamageColor then
		color = DMG_COLOR[DMG_KEYS[random(#DMG_KEYS)]]
	else
		color = { 1, 1, 0 }
	end
	local line = Decorate(text, icon, opt, opt.IconSize or 28, opt.Justify or "RIGHT")
	frame:AddMessage(line, color[1], color[2], color[3])
	if opt.IncomingDamage ~= false and damageFrame:IsShown() then
		local justify = opt.IncomingDamageJustify or opt.Justify or "RIGHT"
		local dmg = Decorate("-" .. text, icon or FALLBACK_DAMAGE_ICON, opt,
			opt.IncomingDamageIconSize or opt.IconSize or 28, justify)
		local school = DMG_KEYS[random(#DMG_KEYS)]
		local dmgColor = IncomingDamageColor(school, random(0, 1) == 1, true)
		damageFrame:AddMessage(dmg, dmgColor[1], dmgColor[2], dmgColor[3])
	end
	if opt.IncomingHealing ~= false and healingFrame:IsShown() then
		local justify = opt.IncomingHealingJustify or opt.Justify or "RIGHT"
		local heal = Decorate("+" .. text, icon or FALLBACK_HEAL_ICON, opt,
			opt.IncomingHealingIconSize or opt.IconSize or 28, justify)
		healingFrame:AddMessage(heal, INCOMING_HEAL_NORMAL[1], INCOMING_HEAL_NORMAL[2], INCOMING_HEAL_NORMAL[3])
	end
end

local function StartTestMode()
	random(time())
	random()
	random(time())
	testAccum = 0
	testActive = true
	frame:SetScript("OnUpdate", TestOnUpdate)
end

local function EndTestMode()
	frame:SetScript("OnUpdate", nil)
	for _, f in ipairs(allFrames) do f:Clear() end
	testActive = false
end

function K.CombatText_ToggleTest(force)
	if force == false or (testActive and force ~= true) then
		EndTestMode()
		if K.Print then K.Print(L_COMBATTEXT_TEST_OFF or "Combat text test: off") end
	else
		StartTestMode()
		if K.Print then K.Print(L_COMBATTEXT_TEST_ON or "Combat text test: on") end
	end
end

-- ===== shadow priest helper =====
local shadowChanged = false
local function UpdateShadowHeal(opt, enabled)
	if enabled and opt.StopVespam and opt.BlizzNumbers and K.Class == "PRIEST" and _G.GetShapeshiftForm then
		local inShadow = _G.GetShapeshiftForm() == 1
		K.SafeSetCVar("CombatHealing", inShadow and 0 or 1)
		if inShadow then shadowChanged = true end
	elseif shadowChanged then
		K.SafeSetCVar("CombatHealing", 1)
		shadowChanged = false
	end
end

-- ===== events =====
local M = CreateFrame("Frame")
local spamFrame = CreateFrame("Frame")

local externalXCT = false

local function Refresh()
	local opt = C.CombatText
	if not opt or externalXCT then return end
	local enabled = opt.Enable == true
	local suppress = enabled and not opt.BlizzNumbers

	SetBlizzardSuppressed(suppress)
	SetBlizzardCVars(suppress)
	ApplyBlizzardPanels(enabled, opt.BlizzNumbers)
	ApplyDamageFont(enabled)

	if enabled then
		local outFont = tonumber(opt.DamageFontSize) or 0
		if outFont <= 0 then outFont = opt.FontSize or 14 end
		ApplyTextFrame(frame, opt, opt.Width, opt.Height, outFont, opt.IconSize or 28, opt.Justify or "RIGHT")
		ApplyTextFrame(damageFrame, opt, opt.IncomingDamageWidth or 160, opt.IncomingDamageHeight or 120,
			opt.IncomingDamageFontSize or opt.FontSize or 14, opt.IncomingDamageIconSize or opt.IconSize or 28,
			opt.IncomingDamageJustify or opt.Justify or "RIGHT")
		ApplyTextFrame(healingFrame, opt, opt.IncomingHealingWidth or 200, opt.IncomingHealingHeight or 120,
			opt.IncomingHealingFontSize or opt.FontSize or 14, opt.IncomingHealingIconSize or opt.IconSize or 28,
			opt.IncomingHealingJustify or opt.Justify or "RIGHT")
		frame:Show()
		if opt.IncomingDamage ~= false then
			damageFrame:Show()
		else
			damageFrame:Hide()
			damageFrame:Clear()
		end
		if opt.IncomingHealing ~= false then
			healingFrame:Show()
		else
			healingFrame:Hide()
			healingFrame:Clear()
		end
	else
		if testActive then EndTestMode() end
		for _, f in ipairs(allFrames) do
			f:Hide()
			f:Clear()
		end
	end

	UpdateShadowHeal(opt, enabled)

	if enabled and (opt.Damage == true or opt.Healing == true or opt.IncomingDamage ~= false or opt.IncomingHealing ~= false) then
		M:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	else
		M:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	end

	local needSpam = enabled and (
		(opt.MergeAoeSpam and (opt.Damage == true or opt.Healing == true))
		or (opt.Damage == true and (opt.MergeSwings or opt.MergeRanged))
		or (opt.IncomingHealing ~= false and opt.MergeHealing ~= false)
	)
	if needSpam then
		spamFrame:SetScript("OnUpdate", FlushSpam)
	else
		spamFrame:SetScript("OnUpdate", nil)
		ResetSpamQueue()
	end
end

K.CombatText_Refresh = Refresh

M:RegisterEvent("PLAYER_LOGIN")
M:RegisterEvent("ADDON_LOADED")
M:RegisterEvent("PLAYER_ENTERING_WORLD")

local function StandaloneXCTLoaded()
	return _G.IsAddOnLoaded and _G.IsAddOnLoaded("xCT") and true or false
end

M:SetScript("OnEvent", function(self, event, ...)
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		OnCombatLog(self, event, ...)
		return
	end
	local arg1 = ...
	if event == "ADDON_LOADED" then
		if arg1 == "budsUI" then
			externalXCT = StandaloneXCTLoaded()
			if externalXCT then return end
			UpdateUnitGUIDs()
			BuildClassSpells()
			ResetSpamQueue()
			Refresh()
		end
		return
	end
	if event == "PLAYER_LOGIN" then
		externalXCT = StandaloneXCTLoaded()
		if externalXCT then
			if K.Print then K.Print(L_COMBATTEXT_XCT_LOADED or "standalone xCT addon is enabled: built-in combat text stays off") end
			return
		end
		UpdateUnitGUIDs()
		BuildClassSpells()
		ResetSpamQueue()
		if K.CreateMover then
			local opt = C.CombatText
			K.CreateMover(frame, MOVER_KEY, L_COMBATTEXT_MOVER or "Combat text",
				{ "CENTER", UIParent, "CENTER", 160, 200 }, opt.Width or 120, opt.Height or 240)
			K.CreateMover(damageFrame, DAMAGE_MOVER_KEY, L_COMBATTEXT_DAMAGE_MOVER or "Incoming damage",
				{ "CENTER", UIParent, "CENTER", -385, 215 }, opt.IncomingDamageWidth or 160, opt.IncomingDamageHeight or 120)
			K.CreateMover(healingFrame, HEALING_MOVER_KEY, L_COMBATTEXT_HEALING_MOVER or "Incoming healing",
				{ "CENTER", UIParent, "CENTER", -355, 215 }, opt.IncomingHealingWidth or 160, opt.IncomingHealingHeight or 120)
		end
		Refresh()
		if K.Class == "PRIEST" then
			self:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
			self:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		UpdateUnitGUIDs()
		for k in pairs(guardianOwner) do guardianOwner[k] = nil end
		ResetSpamQueue()
		Refresh()
	elseif event == "UPDATE_SHAPESHIFT_FORM" or event == "UPDATE_SHAPESHIFT_FORMS" then
		UpdateShadowHeal(C.CombatText, C.CombatText and C.CombatText.Enable == true)
	end
end)

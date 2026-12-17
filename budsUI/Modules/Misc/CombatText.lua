-- budsUI :: combat text (xCT port): own outgoing damage/healing frame with live options
local K, C, L, _ = select(2, ...):unpack()

local _G = _G
local bit_bor = bit.bor
local floor = math.floor
local random = math.random
local select = select
local time = time
local unpack = unpack
local GetSpellInfo = GetSpellInfo
local UnitGUID = UnitGUID

local PET_ATTACK_TEXTURE = PET_ATTACK_TEXTURE
local FRAME_NAME = "budsUICombatText"
local MOVER_KEY = "CombatText"
local BLANK_TEXTURE = "Interface\\AddOns\\" .. (K.Directory or "budsUI") .. "\\Media\\Textures\\Empty.tga"

local BLIZZ_CVARS = { "CombatLogPeriodicSpells", "PetMeleeDamage", "CombatDamage", "CombatHealing" }
local DMG_KEYS = { 1, 2, 4, 8, 16, 32, 64 }
local DMG_COLOR = {
	[1] = { 1, 1, 0 },     -- physical
	[2] = { 1, .9, .5 },   -- holy
	[4] = { 1, .5, 0 },    -- fire
	[8] = { .3, 1, .3 },   -- nature
	[16] = { .5, 1, 1 },   -- frost
	[32] = { .5, .5, 1 },  -- shadow
	[64] = { 1, .5, 1 },   -- arcane
}

local AFFILIATION_MINE = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x00000001
local REACTION_FRIENDLY = COMBATLOG_OBJECT_REACTION_FRIENDLY or 0x00000010
local CONTROL_PLAYER = COMBATLOG_OBJECT_CONTROL_PLAYER or 0x00000100
local TYPE_GUARDIAN = COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x00002000
local GFLAGS = bit_bor(bit_bor(AFFILIATION_MINE, REACTION_FRIENDLY), bit_bor(CONTROL_PLAYER, TYPE_GUARDIAN))

local CLASS_AOE_SPAM = {
	WARLOCK = { 27243, 27285, 47834, 172, 87389, 47843, 47811, 980, 85455, 85421, 47818, 5857, 50590, 30213, 89753, 20153, 47847, 61290, 61291, 54053, 47864 },
	DRUID = { 48441, 71866, 75494, 53251, 48443, 70691, 48451, 81269, 48463, 71023, 48468, 48466, 53195, 53190, 53227, 48574, 62078, 779, 48568, 49800 },
	PALADIN = { 48819, 2812, 53385, 53742, 31803, 61840, 42463, 54968, 75494, 48817, 71904, 25742, 66922 },
	PRIEST = { 47750, 48068, 48072, 56161, 75494, 64844, 32546, 77489, 34861, 48078, 33110, 63544, 70842, 47666, 15237, 589, 48160, 48300, 63675, 58381, 53022, 87532 },
	SHAMAN = { 55459, 52000, 70809, 52042, 71866, 75494, 75493, 70872 },
	MAGE = { 44461, 44457, 2120, 12654, 11366, 31661, 42208, 122, 1449 },
	WARRIOR = { 47520, 46968, 47502, 47465, 12721, 71904, 59653 },
	HUNTER = { 2643, 58433 },
	DEATHKNIGHT = { 55095, 55078, 50526, 51460, 47468, 71904, 52212 },
	ROGUE = { 51723, 2818, 8680 },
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

local AOE_SPAM, HEAL_FILTER, SQ = {}, {}, {}

-- ===== frame =====
local frame = CreateFrame("ScrollingMessageFrame", FRAME_NAME, UIParent)
frame:SetShadowColor(0, 0, 0, 1)
frame:SetShadowOffset(1.25, -1.25)
frame:SetFading(true)
frame:SetFadeDuration(0.5)
frame:SetSpacing(2)
frame:SetClampedToScreen(true)
frame:Hide()

local defaultDamageFont = _G.DAMAGE_TEXT_FONT

local function IconTag(icon, size)
	return " |T" .. icon .. ":" .. size .. ":" .. size .. ":0:0:64:64:5:59:5:59|t"
end

local function BuildClassSpells()
	for k in pairs(AOE_SPAM) do AOE_SPAM[k] = nil end
	for k in pairs(HEAL_FILTER) do HEAL_FILTER[k] = nil end
	local class = select(2, UnitClass("player"))
	local spam = class and CLASS_AOE_SPAM[class]
	if spam then
		for i = 1, #spam do AOE_SPAM[spam[i]] = true end
	end
	local filter = class and CLASS_HEAL_FILTER[class]
	if filter then
		for i = 1, #filter do HEAL_FILTER[filter[i]] = true end
	end
end

local function ResetSpamQueue()
	for k in pairs(SQ) do SQ[k] = nil end
	for spellId in pairs(AOE_SPAM) do
		SQ[spellId] = { queue = 0, msg = "", color = {}, count = 0, utime = 0, locked = false }
	end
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

local function ApplyFrame(opt)
	local width = opt.Width or 150
	local height = opt.Height or 250
	frame:SetSize(width, height)
	frame:SetFont(opt.Font, opt.FontSize or 14, opt.FontStyle or "")
	local font, _, style = frame:GetFont()
	local override = tonumber(opt.DamageFontSize) or 0
	if override > 0 then
		frame:SetFont(font, override, style)
	elseif opt.Icons then
		frame:SetFont(font, (opt.IconSize or 28) / 2, style)
	end
	frame:SetTimeVisible(opt.TimeVisible or 3)
	frame:SetJustifyH(opt.Justify or "RIGHT")
	frame:SetClampRectInsets(0, 0, opt.FontSize or 14, 0)
	if opt.Scrollable then
		frame:SetMaxLines(math.max(1, floor(opt.MaxLines or 64)))
		frame:EnableMouseWheel(true)
		frame:SetScript("OnMouseWheel", ScrollWheel)
	else
		frame:EnableMouseWheel(false)
		frame:SetScript("OnMouseWheel", nil)
		frame:SetMaxLines(math.max(1, floor(height / math.max(1, opt.FontSize or 14))))
	end
	local mover = frame.budsUI_Mover
	if mover and mover.SetSize then
		mover:SetSize(width, height)
	end
end

-- ===== spam merge =====
local function QueueSpam(spellId, rawamount, msg, color)
	local entry = SQ[spellId]
	if not entry then return end
	entry.locked = true
	entry.queue = entry.queue + rawamount
	entry.msg = msg
	entry.color = color
	entry.count = entry.count + 1
	if entry.count == 1 then
		entry.utime = time()
	end
	entry.locked = false
end

local spamAccum = 0
local function FlushSpam(_, elapsed)
	spamAccum = spamAccum + elapsed
	if spamAccum <= 0.5 then return end
	spamAccum = 0
	local opt = C.CombatText
	local life = opt.MergeAoeSpamTime or 3
	if life < 1 then life = 1 end
	local utime = time()
	for spellId, entry in pairs(SQ) do
		if not entry.locked and entry.queue > 0 and entry.utime + life <= utime then
			local count = ""
			if entry.count > 1 then
				count = " |cffFFFFFF x " .. entry.count .. "|r"
			end
			local color = entry.color
			if color and color[1] then
				frame:AddMessage(entry.queue .. entry.msg .. count, color[1], color[2], color[3])
			else
				frame:AddMessage(entry.queue .. entry.msg .. count)
			end
			entry.queue = 0
			entry.count = 0
		end
	end
end

-- ===== combat log =====
local function HandleDamage(opt, eventType, sourceGUID, sourceFlags, ...)
	local iconSize = opt.IconSize or 28
	local threshold = opt.Threshold or 0
	local function swingIcon()
		if sourceGUID == UnitGUID("pet") or sourceFlags == GFLAGS then
			return PET_ATTACK_TEXTURE
		end
		local _, _, icon = GetSpellInfo(6603)
		return icon
	end

	if eventType == "SWING_DAMAGE" then
		local amount, _, _, _, _, _, critical = select(9, ...)
		if amount and amount >= threshold then
			local msg = tostring(amount)
			if critical then
				msg = (opt.CritPrefix or "") .. msg .. (opt.CritPostfix or "")
			end
			if opt.Icons then
				local icon = swingIcon()
				if icon then msg = msg .. IconTag(icon, iconSize) end
			end
			frame:AddMessage(msg)
		end

	elseif eventType == "RANGE_DAMAGE" then
		local spellId, _, _, amount, _, _, _, _, _, critical = select(9, ...)
		if amount and amount >= threshold then
			local msg = tostring(amount)
			if critical then
				msg = (opt.CritPrefix or "") .. msg .. (opt.CritPostfix or "")
			end
			if opt.Icons then
				local _, _, icon = GetSpellInfo(spellId)
				if icon then msg = msg .. IconTag(icon, iconSize) end
			end
			frame:AddMessage(msg)
		end

	elseif eventType == "SPELL_DAMAGE" or (eventType == "SPELL_PERIODIC_DAMAGE" and opt.DotDamage) then
		local spellId, _, spellSchool, amount, _, _, _, _, _, critical = select(9, ...)
		if amount and amount >= threshold then
			local rawamount = amount
			if critical then
				amount = (opt.CritPrefix or "") .. amount .. (opt.CritPostfix or "")
			end
			local icon
			if opt.Icons then
				local _, _, spellIcon = GetSpellInfo(spellId)
				icon = spellIcon
			end
			local color
			if opt.DamageColor then
				color = DMG_COLOR[spellSchool] or DMG_COLOR[1]
			else
				color = { 1, 1, 0 }
			end
			local msg = ""
			if icon then
				msg = IconTag(icon, iconSize)
			elseif opt.Icons then
				msg = IconTag(BLANK_TEXTURE, iconSize)
			end
			if opt.MergeAoeSpam and AOE_SPAM[spellId] and SQ[spellId] then
				QueueSpam(spellId, rawamount, msg, color)
				return
			end
			frame:AddMessage(tostring(amount) .. msg, color[1], color[2], color[3])
		end

	elseif eventType == "SWING_MISSED" then
		local missType = select(9, ...)
		if missType then
			local msg = tostring(missType)
			if opt.Icons then
				local icon = swingIcon()
				if icon then msg = msg .. IconTag(icon, iconSize) end
			end
			frame:AddMessage(msg)
		end

	elseif eventType == "SPELL_MISSED" or eventType == "RANGE_MISSED" then
		local spellId, _, _, missType = select(9, ...)
		if missType then
			local msg = tostring(missType)
			if opt.Icons then
				local _, _, icon = GetSpellInfo(spellId)
				if icon then msg = msg .. IconTag(icon, iconSize) end
			end
			frame:AddMessage(msg)
		end
	end
end

local function HandleHeal(opt, eventType, ...)
	if eventType ~= "SPELL_HEAL" and not (eventType == "SPELL_PERIODIC_HEAL" and opt.ShowHots) then
		return
	end
	local spellId, _, _, amount, _, _, critical = select(9, ...)
	if HEAL_FILTER[spellId] then return end
	if not amount or amount < (opt.HealThreshold or 0) then return end

	local rawamount = amount
	local color
	if critical then
		amount = (opt.CritPrefix or "") .. amount .. (opt.CritPostfix or "")
		color = { .1, 1, .1 }
	else
		color = { .1, .65, .1 }
	end

	local msg = ""
	if opt.Icons then
		local _, _, icon = GetSpellInfo(spellId)
		if icon then
			msg = IconTag(icon, opt.IconSize or 28)
		else
			msg = IconTag(BLANK_TEXTURE, opt.IconSize or 28)
		end
	end

	if opt.MergeAoeSpam and AOE_SPAM[spellId] and SQ[spellId] then
		QueueSpam(spellId, rawamount, msg, color)
		return
	end
	frame:AddMessage(tostring(amount) .. msg, color[1], color[2], color[3])
end

local function OnCombatLog(_, event, ...)
	local opt = C.CombatText
	if opt.Enable ~= true then return end
	local timestamp, eventType, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags = select(1, ...)
	if not eventType then return end
	local pguid = UnitGUID("player")

	if opt.Damage == true then
		if (sourceGUID == pguid and destGUID ~= pguid) or (sourceGUID == UnitGUID("pet") and opt.PetDamage) or sourceFlags == GFLAGS then
			HandleDamage(opt, eventType, sourceGUID, sourceFlags, ...)
		end
	end
	if opt.Healing == true and sourceGUID == pguid then
		HandleHeal(opt, eventType, ...)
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

	local msg = random(40000)
	local icon
	local color
	if opt.Icons then
		local _, _, spellIcon = GetSpellInfo(msg)
		icon = spellIcon
	end
	if icon then
		msg = msg .. IconTag(icon, opt.IconSize or 28)
		if opt.DamageColor then
			color = DMG_COLOR[DMG_KEYS[random(#DMG_KEYS)]]
		else
			color = { 1, 1, 0 }
		end
	elseif opt.DamageColor and not opt.Icons then
		color = DMG_COLOR[DMG_KEYS[random(#DMG_KEYS)]]
	elseif not opt.DamageColor then
		color = { 1, 1, random(0, 1) }
	end
	if color and color[1] then
		frame:AddMessage(tostring(msg), color[1], color[2], color[3])
	else
		frame:AddMessage(tostring(msg))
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
	frame:Clear()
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
		ApplyFrame(opt)
		if not frame:IsShown() then frame:Show() end
	else
		if testActive then EndTestMode() end
		frame:Hide()
		frame:Clear()
	end

	UpdateShadowHeal(opt, enabled)

	if enabled and (opt.Damage == true or opt.Healing == true) then
		M:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	else
		M:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
	end

	if enabled and opt.MergeAoeSpam and (opt.Damage == true or opt.Healing == true) then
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
		BuildClassSpells()
		ResetSpamQueue()
		if K.CreateMover then
			K.CreateMover(frame, MOVER_KEY, L_COMBATTEXT_MOVER or "Combat text", { "CENTER", UIParent, "CENTER", 160, 200 }, 120, 240)
		end
		Refresh()
		if K.Class == "PRIEST" then
			self:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
			self:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		Refresh()
	elseif event == "UPDATE_SHAPESHIFT_FORM" or event == "UPDATE_SHAPESHIFT_FORMS" then
		UpdateShadowHeal(C.CombatText, C.CombatText and C.CombatText.Enable == true)
	end
end)

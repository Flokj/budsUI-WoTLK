local K, C, L, _ = select(2, ...):unpack()

local function Init()
if C.Nameplate.Enable ~= true then return end

local tonumber, pairs, select, unpack = tonumber, pairs, select, unpack
local match = string.match
local floor = math.floor
local find = string.find
local band = bit.band
local CreateFrame = CreateFrame
local UnitGUID = UnitGUID
local UnitName = UnitName
local UnitExists = UnitExists
local GetNumRaidMembers = GetNumRaidMembers
local GetNumPartyMembers = GetNumPartyMembers
local wipe = wipe
local InCombatLockdown = InCombatLockdown
local SetCVar = SetCVar
local GetUnitName = GetUnitName
local RAID_CLASS_COLORS = RAID_CLASS_COLORS
local WorldFrame = WorldFrame

local frames, numChildren, scanThrottle = {}, -1, 0
-- Persistent guid -> plate uniqueness table (FrostAtom Identity.lua setGUID model).
-- Declared up here so OnHide (below) can release bindings on plate hide.
local plateByGuid = {}
local goodR, goodG, goodB = unpack(C.Nameplate.GoodColor)
local badR, badG, badB = unpack(C.Nameplate.BadColor)
local transitionR, transitionG, transitionB = unpack(C.Nameplate.NearColor)

local function RefreshColorCache()
	goodR, goodG, goodB = unpack(C.Nameplate.GoodColor)
	badR, badG, badB = unpack(C.Nameplate.BadColor)
	transitionR, transitionG, transitionB = unpack(C.Nameplate.NearColor)
end

-- Target name cache to reduce API calls
local cachedTargetName = nil
local targetNameCache = 0

local function GetCachedTargetName()
	local now = GetTime()
	if (now - targetNameCache) > 0.1 then
		cachedTargetName = UnitExists("target") and GetUnitName("target") or nil
		targetNameCache = now
	end
	return cachedTargetName
end

local OVERLAY = [=[Interface\TargetingFrame\UI-TargetingFrame-Flash]=]

-- Based on dNameplates(by Dawn, editor Kkthnx)
local NamePlates = CreateFrame("Frame", nil, UIParent)
NamePlates:SetScript("OnEvent", function(self, event, ...) self[event](self, ...) end)

-- Combat-only plates: 3.3.5 uses ShowNameplates instead of nameplateShowEnemies.
local combatEventsOn, combatCvarApplied = false, false

function NamePlates:PLAYER_REGEN_ENABLED()
	if C.Nameplate.Combat == true then
		SetCVar("ShowNameplates", 0)
	end
end

function NamePlates:PLAYER_REGEN_DISABLED()
	if C.Nameplate.Combat == true then
		SetCVar("ShowNameplates", 1)
	end
end

local function ApplyCombatOption()
	local on = C.Nameplate.Combat == true
	if on and not combatEventsOn then
		NamePlates:RegisterEvent("PLAYER_REGEN_ENABLED")
		NamePlates:RegisterEvent("PLAYER_REGEN_DISABLED")
		combatEventsOn = true
	elseif not on and combatEventsOn then
		NamePlates:UnregisterEvent("PLAYER_REGEN_ENABLED")
		NamePlates:UnregisterEvent("PLAYER_REGEN_DISABLED")
		combatEventsOn = false
	end
	if on then
		if InCombatLockdown() then
			SetCVar("ShowNameplates", 1)
		else
			SetCVar("ShowNameplates", 0)
		end
		combatCvarApplied = true
	elseif combatCvarApplied then
		SetCVar("ShowNameplates", 1)
		combatCvarApplied = false
	end
end

local function Abbrev(name)
	local newname = (string.len(name) > 18) and string.gsub(name, "%s?(.[\128-\191]*)%S+%s", "%1. ") or name
	return K.ShortenString(newname, 18, false)
end

local function QueueObject(frame, object)
	frame.queue = frame.queue or {}
	frame.queue[object] = true
end

local function HideObjects(frame)
	for object in pairs(frame.queue) do
		if object:GetObjectType() == "Texture" then
			object:SetTexture("")
		elseif object:GetObjectType() == "FontString" then
			object:SetWidth(0.001)
		elseif object:GetObjectType() == "StatusBar" then
			object:SetStatusBarTexture("")
		else
			object:Hide()
		end
	end
end

-- FrostAtomUI-style frame: UI-Tooltip-Border in Frost colors, fixed size (no K.NoScaleMult).
local BORDER_EDGE_SIZE = 8
local BORDER_INSET = 2
local BORDER_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
-- Frost theme borderColor (default { 0.35, 0.35, 0.35 }).
local BORDER_COLOR = { 0.35, 0.35, 0.35 }

local function CreateVirtualFrame(parent, point)
	if point == nil then point = parent end

	if point.backdrop then return end
	parent.backdrop = CreateFrame("Frame", nil , parent)
	parent.backdrop:SetAllPoints()
	parent.backdrop:SetBackdrop({
		bgFile = C.Media.Blank,
		edgeFile = BORDER_EDGE,
		edgeSize = BORDER_EDGE_SIZE,
		insets = {top = BORDER_INSET, left = BORDER_INSET, bottom = BORDER_INSET, right = BORDER_INSET}
	})
	parent.backdrop:SetPoint("TOPLEFT", point, -BORDER_INSET, BORDER_INSET)
	parent.backdrop:SetPoint("BOTTOMRIGHT", point, BORDER_INSET, -BORDER_INSET)
	parent.backdrop:SetBackdropColor(C.Media.Backdrop_Color[1], C.Media.Backdrop_Color[2], C.Media.Backdrop_Color[3], C.Media.Backdrop_Color[4] or 1)
	parent.backdrop:SetBackdropBorderColor(BORDER_COLOR[1], BORDER_COLOR[2], BORDER_COLOR[3], 1)

	if parent:GetFrameLevel() - 1 > 0 then
		parent.backdrop:SetFrameLevel(parent:GetFrameLevel() - 1)
	else
		parent.backdrop:SetFrameLevel(0)
	end
end

-- Aura icons are provided by the NamePlateAuras engine (Modules/Blizzard/NamePlateAuras.lua)

-- Read the live spell for the EXISTING Blizzard castbar. No second castbar,
-- combat-log duration guesses or independent progress driver are introduced.
local CAST_UNITS = { "target", "focus", "mouseover" }
-- FrostAtomUI Identity.EVENT_UNITS: other tokens expose unreliable lock flags.
local CAST_LOCK_UNITS = { target = true, focus = true }
for i = 1, 4 do CAST_UNITS[#CAST_UNITS + 1] = "boss" .. i end
for i = 1, 5 do
	CAST_UNITS[#CAST_UNITS + 1] = "arena" .. i
	CAST_LOCK_UNITS["arena" .. i] = true
	CAST_LOCK_UNITS["arenapet" .. i] = true
end
-- Match FrostAtomUI CastShared target rules (spell names are localized from IDs).
local CAST_KINDS = {
	control = {
		118, -- Polymorph
		5782, -- Fear
		6358, -- Seduction
		33786, -- Cyclone
		51514, -- Hex
		605, -- Mind Control
		2637, -- Hibernate
		339, -- Entangling Roots
		1513, -- Scare Beast
		10326, -- Turn Evil
	},
	help = {
		2060, -- Greater Heal
		2061, -- Flash Heal
		2054, -- Heal
		2050, -- Lesser Heal
		32546, -- Binding Heal
		596, -- Prayer of Healing
		635, -- Holy Light
		19750, -- Flash of Light
		5185, -- Healing Touch
		8936, -- Regrowth
		50464, -- Nourish
		331, -- Healing Wave
		8004, -- Lesser Healing Wave
		1064, -- Chain Heal
		2006, -- Resurrection
		7328, -- Redemption
		2008, -- Ancestral Spirit
		50769, -- Revive
		20484, -- Rebirth
	},
	none = {
		5484, -- Howl of Terror
		64843, -- Divine Hymn
		64901, -- Hymn of Hope
		740, -- Tranquility
		12051, -- Evocation
		1949, -- Hellfire
		5740, -- Rain of Fire
		10, -- Blizzard
		16914, -- Hurricane
		1510, -- Volley
	},
	any = {
		47540, -- Penance
	},
}
local castKinds = {}
for kind, ids in pairs(CAST_KINDS) do
	for i = 1, #ids do
		local name = GetSpellInfo(ids[i])
		if name then
			castKinds[name] = kind
		end
	end
end

-- FrostAtomUI nameplate palette (not the unit-frame cast/channel palette).
local CASTBAR_TEXTURE = [=[Interface\Buttons\WHITE8x8]=]
local CASTBAR_COLOR = { 0.75, 0.4, 0 }
local CASTBAR_LOCKED_COLOR = { 0.4, 0.4, 0.4 }
local STALE_CAST_GRACE = 1
-- FrostAtomUI castbar icon: 18px, left of the holder, no K.NoScaleMult scaling.
local CASTBAR_ICON_SIZE = 18
local CASTBAR_ICON_GAP = 2
local CASTBAR_ICON_Y = 0
local CASTBAR_ICON_BORDER = "Interface\\AddOns\\" .. K.Directory .. "\\Media\\Textures\\CastIconBorder.tga"
-- Blizzard's original cast icon is parked here so its re-anchoring cannot affect ours.
local castIconTrash = CreateFrame("Frame")
castIconTrash:Hide()

local function LayoutCastIcon(cb)
	if not cb or not cb.castHolder or not cb.icon then return end
	cb.icon:ClearAllPoints()
	cb.icon:SetPoint("RIGHT", cb.castHolder, "LEFT", -CASTBAR_ICON_GAP, CASTBAR_ICON_Y)
	cb.icon:SetSize(CASTBAR_ICON_SIZE, CASTBAR_ICON_SIZE)
end

-- Mirror the live texture from Blizzard's (hidden) cast icon onto our own icon.
local function SyncCastIcon(cb)
	if not cb or not cb.icon then return end
	local texture = cb.castTexture
	if not texture or texture == "" then
		texture = cb.blizzardIcon and cb.blizzardIcon:GetTexture()
	end
	if texture and texture ~= "" then
		if cb.icon:GetTexture() ~= texture then
			cb.icon:SetTexture(texture)
		end
		if cb:IsShown() and not cb.icon:IsShown() then
			cb.icon:Show()
		end
	end
end

local function UpdateCastTarget(bar, unit, spell)
	local text = bar.target
	if not text then return end
	local targetUnit = unit and unit .. "target"
	local name = targetUnit and spell and UnitName(targetUnit)
	local kind = castKinds[spell]
	local shown = name and kind ~= "none" and not UnitIsUnit(targetUnit, unit)
	if shown then
		if kind == "help" then
			shown = UnitIsFriend(unit, targetUnit)
		elseif kind ~= "any" then
			shown = UnitCanAttack(unit, targetUnit)
		end
	end
	if not shown then
		text:SetText("")
		text:SetAlpha(1)
		return
	end
	local uncertain = kind == "control" and select(2, IsInInstance()) == "arena"
	local targetName = uncertain and name .. "?" or name
	if text:GetText() ~= targetName then text:SetText(targetName) end
	text:SetAlpha(uncertain and 0.5 or 1)
	local _, class = UnitClass(targetUnit)
	local color = UnitIsPlayer(targetUnit) and class
		and ((CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or RAID_CLASS_COLORS[class])
	if color then
		text:SetTextColor(color.r, color.g, color.b)
	else
		text:SetTextColor(1, 1, 1)
	end
end

local function CastUnitMatches(plate, unit, name)
	if not unit or not name or not UnitExists(unit) or UnitName(unit) ~= name then
		return false
	end
	return not plate.guid or UnitGUID(unit) == plate.guid
end

local function UpdateCastSpell(bar)
	local plate = bar:GetParent()
	if not plate or not plate.hp then return end
	local name = plate.hp.oldname and plate.hp.oldname:GetText()
	local unit = plate.unit
	if not CastUnitMatches(plate, unit, name) then
		unit = nil
		for _, token in ipairs(CAST_UNITS) do
			if CastUnitMatches(plate, token, name) then
				unit = token
				break
			end
		end
	end

	local spell, texture, locked, startTime, endTime
	bar.isChannel = nil
	if unit then
		local castName, _, _, castTexture, castStart, castEnd, _, _, notInterruptible = UnitCastingInfo(unit)
		spell, texture, locked, startTime, endTime = castName, castTexture, notInterruptible, castStart, castEnd
		if not spell then
			local channelName, _, _, channelTexture, channelStart, channelEnd, _, channelLocked = UnitChannelInfo(unit)
			spell, texture, locked, startTime, endTime = channelName, channelTexture, channelLocked, channelStart, channelEnd
			bar.isChannel = spell and true or nil
		elseif spell then
			bar.isChannel = false
		end
	end
	-- Match FrostAtomUI Casts.recordUnitCast: only event-capable tokens have
	-- a trustworthy notInterruptible flag. Aura immunity is checked separately.
	if not CAST_LOCK_UNITS[unit] then locked = nil end
	bar.castLocked = locked
	bar.castTexture = texture
	SyncCastIcon(bar)
	local text = C.Nameplate.CastBarName == true and spell or ""
	if bar.name and bar.name:GetText() ~= (text or "") then
		bar.name:SetText(text or "")
	end
	bar.castUnit = unit
	UpdateCastTarget(bar, unit, spell)
	local hasCast = spell ~= nil
	if K.NamePlateCastEnhancements
		and K.NamePlateCastEnhancements.Update(bar, unit, spell, texture, startTime, endTime) == false then
		return hasCast
	end
	local locked = bar.castLocked
	-- Default shield is unreliable as a loc source for non-target plates: IsShown() may stay true.
	local color = locked and CASTBAR_LOCKED_COLOR or CASTBAR_COLOR
	bar:SetStatusBarColor(color[1], color[2], color[3])
	return hasCast
end

local function ClearCastSpell(bar)
	if K.NamePlateCastEnhancements then K.NamePlateCastEnhancements.Hide(bar) end
	bar.last = nil
	bar.isChannel = nil
	bar.castLocked = nil
	bar.castUnit = nil
	bar.castTexture = nil
	bar.staleSince = nil
	if bar.icon then bar.icon:Hide() end
	if bar.name then bar.name:SetText("") end
	if bar.target then bar.target:SetText(""); bar.target:SetAlpha(1) end
	if bar.time then bar.time:SetText("") end
end

local function CastTextUpdate(frame, curValue)
	local plate = frame:GetParent()
	if plate and (plate.hide or plate.totemSuppressed) then
		if frame.icon then
			frame.icon:SetAlpha(0)
			frame.icon:Hide()
		end
		if frame.shield then
			frame.shield:SetAlpha(0)
			frame.shield:Hide()
		end
		frame:SetAlpha(0)
		frame:Hide()
		return
	end
	UpdateCastSpell(frame)
	-- The right side is the cast target, not a countdown (FrostAtomUI layout).
	frame.time:SetText("")
end

local function HealthBar_ValueChanged(frame)
	frame = frame:GetParent()
	if not frame or not frame.hp or not frame.healthOriginal then return end
	frame.hp:SetMinMaxValues(frame.healthOriginal:GetMinMaxValues())
	frame.hp:SetValue(frame.healthOriginal:GetValue())
end

-- BG healers on both teams: healing classes with healing > 2x damage.
-- Keep the original role icon and the existing budsUI icon size/position.
local healerNames = {}
local inBattleground = false
local healerPollElapsed = 0
local HEALER_CLASSES = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
local HEALER_ICON_SIZE = 24
local HEALER_ICON_OFFSET_X = -2
local HEALER_ICON_OFFSET_Y = 0
local HEALER_ICON_TEXTURE = [=[Interface\LFGFrame\UI-LFG-ICON-ROLES]=]

local function UpdateHealerIcon(frame)
	if not frame or not frame.hp then return end
	local icon = frame.healerIcon
	local name = frame.hp.oldname and frame.hp.oldname:GetText()
	local base = name and (match(name, "^[^%-]+") or name)
	if not inBattleground or not healerNames[base] or frame.hide or not frame:IsShown() then
		if icon then icon:Hide() end
		return
	end
	if not icon then
		icon = frame:CreateTexture(nil, "OVERLAY")
		icon:SetTexture(HEALER_ICON_TEXTURE)
		if GetTexCoordsForRole then
			icon:SetTexCoord(GetTexCoordsForRole("HEALER"))
		else
			icon:SetTexCoord(0.26171875, 0.5234375, 0, 0.26171875)
		end
		icon:SetSize(HEALER_ICON_SIZE, HEALER_ICON_SIZE)
		icon:SetPoint("RIGHT", frame.hp, "LEFT", HEALER_ICON_OFFSET_X, HEALER_ICON_OFFSET_Y)
		frame.healerIcon = icon
	end
	if not icon:IsShown() then icon:Show() end
end

local function UpdateHealers()
	wipe(healerNames)
	if inBattleground then
		for i = 1, GetNumBattlefieldScores() do
			local name, _, _, _, _, _, _, _, _, classToken, damage, healing = GetBattlefieldScore(i)
			if name and HEALER_CLASSES[classToken] and type(damage) == "number"
				and type(healing) == "number" and healing > damage * 2 then
				healerNames[match(name, "^[^%-]+") or name] = true
			end
		end
	end
	for frame in pairs(frames) do
		UpdateHealerIcon(frame)
	end
end

function NamePlates:UPDATE_BATTLEFIELD_SCORE()
	UpdateHealers()
end
NamePlates:RegisterEvent("UPDATE_BATTLEFIELD_SCORE")

-- Hide blacklisted plate and zero click-rect via NameplateHitRect.
local function ApplyBlacklistHide(frame)
	if not frame or not frame.hp then return end
	-- Remember the normal hit size once so un-blacklist can restore it.
	if not frame.blacklistW then
		local w, h = frame:GetWidth(), frame:GetHeight()
		if w and w > 1 then frame.blacklistW = w end
		if h and h > 1 then frame.blacklistH = h end
	end
	frame:SetScript("OnUpdate", function() end)
	frame.hp:SetAlpha(0)
	if frame.cb and K.NamePlateCastEnhancements then K.NamePlateCastEnhancements.Reset(frame.cb) end
	if frame.healerIcon then frame.healerIcon:Hide() end
	if frame.cb then
		frame.cb:SetAlpha(0)
		frame.cb:Hide()
	end
	if frame.overlay then frame.overlay:Hide() end
	if frame.raidicon then frame.raidicon:Hide() end
	if frame.threat then frame.threat:Hide() end
	local hp = frame.hp
	if hp.oldname then hp.oldname:Hide() end
	if hp.oldlevel then hp.oldlevel:Hide() end
	if hp.boss then hp.boss:Hide() end
	if hp.elite then hp.elite:Hide() end
	if hp.name then hp.name:Hide() end
	if hp.level then hp.level:Hide() end
	if hp.value then hp.value:Hide() end
	if hp.bg then hp.bg:Hide() end
	if hp.backdrop then hp.backdrop:Hide() end
	if frame.cb then
		if frame.cb.backdrop then frame.cb.backdrop:Hide() end
		if frame.cb.icon then
			frame.cb.icon:SetAlpha(0)
			frame.cb.icon:Hide()
		end
		if frame.cb.shield then
			frame.cb.shield:SetAlpha(0)
			frame.cb.shield:Hide()
		end
	end
	if frame.class then frame.class:Hide() end
	if frame.class and frame.class.Glow then frame.class.Glow:Hide() end
	-- Totem icon must never leak through the blacklist (FrostAtomUI port)
	if K.NameplateTotems_OnBlacklisted then
		K.NameplateTotems_OnBlacklisted(frame)
	end
	if K.NameplateGCD_OnBlacklisted then
		K.NameplateGCD_OnBlacklisted(frame)
	end
	-- Neutralize the hit zone via the secure HitRect module: click rect (w, 0).
	-- Runs inside the WrapScript sweep, so it survives combat lockdown.
	if K.NameplateHitRect_Update then
		local w = frame.blacklistW or frame:GetWidth()
		if w and w > 1 then
			K.NameplateHitRect_Update(frame, w, 0, true)
		end
	end
	frame.hide = true
end

-- Restore a plate when removed from the blacklist; cast/overlay/raid icons are left to Blizzard.
local function RestoreBlacklistShow(frame)
	if not frame then return end
	frame:SetScript("OnUpdate", nil)
	if frame.hp then frame.hp:SetAlpha(1) end
	if frame.blacklistW then
		local w, h = frame.blacklistW, frame.blacklistH or frame:GetHeight()
		if K.NameplateHitRect_Update then
			K.NameplateHitRect_Update(frame, w, h, false)
		end
	end
	if frame.hp then
		local hp = frame.hp
		if hp.name then hp.name:Show() end
		if hp.level then hp.level:Show() end
		if hp.value then hp.value:Show() end
		if hp.bg then hp.bg:Show() end
		if hp.backdrop then hp.backdrop:Show() end
		if hp.oldname then hp.oldname:Show() end
		if hp.oldlevel then hp.oldlevel:Show() end
		if hp.boss then hp.boss:Show() end
		if hp.elite then hp.elite:Show() end
	end
	if frame.threat then frame.threat:Show() end
	if frame.cb then
		frame.cb:SetAlpha(1)
		if frame.cb.backdrop then frame.cb.backdrop:Show() end
		if frame.cb.icon then
			frame.cb.icon:SetAlpha(1)
			frame.cb.icon:Hide()
		end
		if frame.cb.shield then
			frame.cb.shield:SetAlpha(1)
			frame.cb.shield:Show()
		end
	end
	if frame.class and C.Nameplate.ClassIcons == true then frame.class:Show() end
	-- cb/overlay/raidicon/cb.icon stay hidden on purpose - Blizzard restores them on the next cast/hover/raid target.
	frame.hide = false
end

function K.IsPlateBlacklisted(name)
	if not C.Nameplate or C.Nameplate.BlacklistEnable == false then
		return false
	end
	if not name or not K.PlateBlacklist then
		return false
	end
	return K.PlateBlacklist[name] == true or K.PlateBlacklist[string.lower(name)] == true
end

-- Re-assert blacklist concealment whenever Blizzard re-shows a plate, so a
-- re-drawn stock frame never resurrects the click zone/highlight.
local function OnPlateShow(frame)
	if not frame or not frame.hp then return end
	local name = (frame.hp.oldname and frame.hp.oldname:GetText()) or (frame.hp.name and frame.hp.name:GetText())
	if (name and K.IsPlateBlacklisted(name)) or frame.hide then
		pcall(ApplyBlacklistHide, frame)
	end
	-- Early totem pass so the icon replaces the UI right on show
	if K.NameplateTotems_Update then
		K.NameplateTotems_Update(frame)
	end
	UpdateHealerIcon(frame)
end

-- We need to reset everything when a nameplate it hidden
local function OnHide(frame)
	-- Release ported aura icons (NamePlateAuras engine)
	if K.NamePlateAuras_Hide then
		K.NamePlateAuras_Hide(frame)
	end

	-- Release totem icon claims (FrostAtomUI Totems port)
	if K.NameplateTotems_OnPlateHide then
		K.NameplateTotems_OnPlateHide(frame)
	end
	if K.NameplateGCD_OnPlateHide then
		K.NameplateGCD_OnPlateHide(frame)
	end

	-- Release guid ownership so a hidden plate never blocks a new bind
	local g = frame.guid
	if g and plateByGuid[g] == frame then
		plateByGuid[g] = nil
	end

	-- Visual cleanup
	if frame.healerIcon then frame.healerIcon:Hide() end
	frame.hp:SetStatusBarColor(frame.hp.rcolor, frame.hp.gcolor, frame.hp.bcolor)
	frame.hp:SetScale(1)
	frame.overlay:Hide()
	frame.totemSuppressed = nil
	frame.cb:SetAlpha(1)
	frame.cb:Hide()
	frame.cb:SetScale(1)
	if frame.cb.icon then
		frame.cb.icon:SetAlpha(1)
		frame.cb.icon:Hide()
	end
	if frame.cb.shield then
		frame.cb.shield:SetAlpha(1)
	end
	frame.unit = nil
	frame.guid = nil
	frame.plateReaction = nil
	frame.boundName = nil
	frame.confirmedAt = 0
	frame.isClass = nil
	frame.isFriendly = nil
	frame.hp.rcolor = nil
	frame.hp.gcolor = nil
	frame.hp.bcolor = nil
	frame.blacklistChecked = nil -- Reset blacklist check flag
	-- Reset blacklist concealment so a recycled stock frame never inherits a
	-- dead click zone, zero-height size, or invisible content.
	if frame.hide or frame.blacklistW then
		RestoreBlacklistShow(frame)
	end
	frame.hide = false
	frame.blacklistW = nil
	frame.blacklistH = nil
	frame:SetScript("OnUpdate", nil)
end

-- Color Nameplate
local function Colorize(frame)
	local r, g, b = frame.healthOriginal:GetStatusBarColor()
	local classToken, texcoord
	frame.isClass = false

	for token, color in pairs(RAID_CLASS_COLORS) do
		-- Fix: use new naming to prevent leak and add tolerance to comparison
		if math.abs(color.r - r) < 0.02 and math.abs(color.g - g) < 0.02 and math.abs(color.b - b) < 0.02 then
			frame.isClass = true
			frame.isFriendly = false
			classToken = token
			local classIcons = K.ClassIcons
			texcoord = classIcons and classIcons.coords and classIcons.coords[token]
			frame.hp.name:SetTextColor(color.r, color.g, color.b)
			frame.hp:SetStatusBarColor(color.r, color.g, color.b)
			frame.hp.bg:SetTexture(color.r, color.g, color.b, 0.2)
			break
		end
	end

	if not frame.isClass then
		frame.isTapped = false
		frame.plateReaction = "hostile"

		if (r + g + b) == 1.59 then
			r, g, b = 153/255, 153/255, 153/255
			frame.isFriendly = false
			frame.isTapped = true
		elseif g + b == 0 then
			r, g, b = 217/255, 69/255, 69/255
			frame.isFriendly = false
		elseif r + b == 0 then
			r, g, b = 79/255, 115/255, 161/255
			frame.isFriendly = true
			frame.plateReaction = "friendly"
		elseif r + g > 1.95 then
			r, g, b = 217/255, 196/255, 92/255
			frame.isFriendly = false
			frame.plateReaction = "neutral"
		elseif r + g == 0 then
			r, g, b = 84/255, 150/255, 84/255
			frame.isFriendly = true
			frame.plateReaction = "friendly"
		else
			frame.isFriendly = false
		end

		frame.hp:SetStatusBarColor(r, g, b)
		frame.hp.bg:SetTexture(r, g, b, 0.2)
		frame.hp.name:SetTextColor(r, g, b)
	end

	if frame.class then
		if C.Nameplate.ClassIcons == true and frame.isClass == true and texcoord then
			frame.class:Show()
			frame.class:SetTexCoord(texcoord[1], texcoord[2], texcoord[3], texcoord[4])
			frame.class.Glow:Show()
		else
			frame.class:Hide()
			frame.class.Glow:Hide()
		end
	end

	return classToken
end

-- HealthBar OnShow, use this to set variables for the nameplate
local function UpdateObjects(frame)
	frame = frame:GetParent()

	-- Set scale
	while frame.hp:GetEffectiveScale() < 1 do
		frame.hp:SetScale(frame.hp:GetScale() + 0.01)
	end

	while frame.cb:GetEffectiveScale() < 1 do
		frame.cb:SetScale(frame.cb:GetScale() + 0.01)
	end

	-- Have to reposition this here so it doesnt resize after being hidden
	frame.hp:ClearAllPoints()
	frame.hp:SetSize(C.Nameplate.Width * K.NoScaleMult, C.Nameplate.Height * K.NoScaleMult)
	frame.hp:SetPoint("TOP", frame, "TOP", 0, -15)

	-- Match values
	HealthBar_ValueChanged(frame.hp)

	-- Colorize Plate
	Colorize(frame)
	frame.hp.rcolor, frame.hp.gcolor, frame.hp.bcolor = frame.hp:GetStatusBarColor()

	-- Set the name text
	if C.Nameplate.NameAbbreviate == true then
		frame.hp.name:SetText(Abbrev(frame.hp.oldname:GetText()))
	else
		frame.hp.name:SetText(frame.hp.oldname:GetText())
	end

	frame.overlay:ClearAllPoints()
	frame.overlay:SetAllPoints(frame.hp)

	HideObjects(frame)
end

-- FrostAtom calls plate:OnShow() when the unit scan changes; this is our relayout.
function K.NameplateUpdateObjects(plate)
	if plate and plate.hp then
		UpdateObjects(plate.hp)
	end
end

-- This is where we create most "Static" objects for the nameplate
local function SkinObjects(frame, nameFrame)
	local hp, cb = frame:GetChildren()
	local threat, hpborder, cbshield, cbborder, cbicon, overlay, oldname, oldlevel, bossicon, raidicon, elite = frame:GetRegions()

	-- Health Bar
	frame.healthOriginal = hp
	hp:SetStatusBarTexture(C.Media.Texture)
	CreateVirtualFrame(hp)

	-- Create Level
	hp.level = hp:CreateFontString(nil, "OVERLAY")
	hp.level:SetFont(C.Media.Font, C.Media.Font_Size * K.NoScaleMult, C.Media.Font_Style)
	hp.level:SetShadowOffset((0), -(0))
	hp.level:SetTextColor(255/255, 255/255, 255/255)
	hp.oldlevel = oldlevel
	hp.boss = bossicon
	hp.elite = elite

	-- Create Health Text (always; visibility follows the option live)
	hp.value = hp:CreateFontString(nil, "OVERLAY")
	hp.value:SetFont(C.Media.Font, C.Media.Font_Size * K.NoScaleMult - 1, C.Media.Font_Style)
	hp.value:SetShadowOffset((0), -(0))
	hp.value:SetPoint("CENTER", hp, "CENTER", 0, 0)
	hp.value:SetTextColor(255/255, 255/255, 255/255)
	if C.Nameplate.HealthValue ~= true then
		hp.value:Hide()
	end

	-- Create Name Text
	hp.name = hp:CreateFontString(nil, "OVERLAY")
	hp.name:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", -3, 4)
	hp.name:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", 3, 4)
	hp.name:SetFont(C.Media.Font, C.Media.Font_Size * K.NoScaleMult, C.Media.Font_Style)
	hp.name:SetShadowOffset((0), -(0))
	hp.oldname = oldname

	hp.bg = hp:CreateTexture(nil, "BORDER")
	hp.bg:SetAllPoints(hp)
	hp.bg:SetTexture(255/255, 255/255, 255/255, 0.2)

	hp:HookScript("OnShow", UpdateObjects)
	frame.hp = hp
	UpdateHealerIcon(frame)

	if not frame.threat then
		frame.threat = threat
	end

	-- Create Cast Bar
	cb:ClearAllPoints()
	cb:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 0, -8)
	cb:SetPoint("BOTTOMLEFT", hp, "BOTTOMLEFT", 0, -8-(C.Nameplate.Height * K.NoScaleMult))
	cb:SetStatusBarTexture(CASTBAR_TEXTURE)
	CreateVirtualFrame(cb)
	cb.castHolder = cb.backdrop -- preserve the bar holder before the icon creates its backdrop
	cb.castHolder:SetBackdropColor(C.Media.Backdrop_Color[1], C.Media.Backdrop_Color[2], C.Media.Backdrop_Color[3], 0.6)
	cb.castHolder:SetBackdropBorderColor(BORDER_COLOR[1], BORDER_COLOR[2], BORDER_COLOR[3], 1)

	cb.bg = cb:CreateTexture(nil, "BORDER")
	cb.bg:SetAllPoints(cb)
	cb.bg:SetTexture(CASTBAR_TEXTURE)
	cb.bg:SetVertexColor(0, 0, 0, 0)
	cb.bg:Hide()

	-- Create Cast Time Text
	cb.time = cb:CreateFontString(nil, "ARTWORK")
	cb.time:SetPoint("RIGHT", cb, "RIGHT", 3, 0)
	cb.time:SetFont(C.Media.Font, C.Media.Font_Size * K.NoScaleMult, C.Media.Font_Style)
	cb.time:SetShadowOffset((0), -(0))
	cb.time:SetTextColor(255/255, 255/255, 255/255)
	cb.time:Hide()

	-- FrostAtomUI layout: target on the right; spell takes the remaining left area.
	cb.target = cb:CreateFontString(nil, "OVERLAY")
	cb.target:SetPoint("RIGHT", cb, "RIGHT", -3, 0)
	cb.target:SetJustifyH("RIGHT")
	cb.target:SetWordWrap(false)
	cb.target:SetFont(C.Media.Font, C.Media.Font_Size * K.NoScaleMult, C.Media.Font_Style)
	cb.target:SetShadowOffset(0, 0)
	cb.target:SetTextColor(1, 1, 1)

	-- Create Cast Name Text
	cb.name = cb:CreateFontString(nil, "OVERLAY")
	cb.name:SetPoint("LEFT", cb, "LEFT", 3, 0)
	cb.name:SetPoint("RIGHT", cb.target, "LEFT", -3, 0)
	cb.name:SetJustifyH("LEFT")
	cb.name:SetWordWrap(false)
	cb.name:SetFont(C.Media.Font, C.Media.Font_Size * K.NoScaleMult, C.Media.Font_Style)
	cb.name:SetShadowOffset((0), -(0))
	cb.name:SetTextColor(255/255, 255/255, 255/255)

	-- Create Class Icon (always; Colorize toggles visibility live)
	local cIconTex = hp:CreateTexture(nil, "OVERLAY")
	cIconTex:SetPoint("TOPRIGHT", hp, "TOPLEFT", -8, K.NoScaleMult * 2)
	local classTexture = (K.ClassIcons and K.ClassIcons.TEXTURE) or "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
	cIconTex:SetTexture(classTexture)
	cIconTex:SetSize((C.Nameplate.Height * 2 * K.NoScaleMult) + 11, (C.Nameplate.Height * 2 * K.NoScaleMult) + 11)
	frame.class = cIconTex

	frame.class.Glow = CreateFrame("Frame", nil, frame)
	frame.class.Glow:SetBackdrop({
		bgFile = C.Media.Blank,
		edgeFile = BORDER_EDGE,
		edgeSize = BORDER_EDGE_SIZE,
		insets = {
			top = BORDER_INSET, left = BORDER_INSET, bottom = BORDER_INSET, right = BORDER_INSET
		}
	})
	frame.class.Glow:SetPoint("TOPLEFT", frame.class, -BORDER_INSET, BORDER_INSET)
	frame.class.Glow:SetPoint("BOTTOMRIGHT", frame.class, BORDER_INSET, -BORDER_INSET)
	frame.class.Glow:SetBackdropColor(C.Media.Backdrop_Color[1], C.Media.Backdrop_Color[2], C.Media.Backdrop_Color[3], C.Media.Backdrop_Color[4] or 1)
	frame.class.Glow:SetBackdropBorderColor(BORDER_COLOR[1], BORDER_COLOR[2], BORDER_COLOR[3], 1)
	frame.class.Glow:SetScale(K.NoScaleMult)
	frame.class.Glow:SetFrameLevel(hp:GetFrameLevel() -1 > 0 and hp:GetFrameLevel() -1 or 0)
	frame.class.Glow:Hide()
	if C.Nameplate.ClassIcons ~= true then
		frame.class:Hide()
	end

	-- Own castbar icon (FrostAtomUI): Blizzard's stock icon is moved to hidden
	-- trash and only read for its texture, so Blizzard cannot re-anchor it.
	local icon = cb:CreateTexture(nil, "BORDER")
	icon:SetTexCoord(unpack(K.TexCoords))
	cb.icon = icon
	cb.blizzardIcon = cbicon
	cbicon:SetParent(castIconTrash)
	LayoutCastIcon(cb)
	local iconBorder = cb:CreateTexture(nil, "ARTWORK")
	iconBorder:SetTexture(CASTBAR_ICON_BORDER)
	iconBorder:SetAllPoints(icon)
	cb.iconBorder = iconBorder

	cb.shield = cbshield
	if K.NamePlateCastEnhancements then K.NamePlateCastEnhancements.Setup(cb) end
	cb:SetScript("OnUpdate", SyncCastIcon)
	cb:HookScript("OnValueChanged", CastTextUpdate)
	cb:HookScript("OnShow", function(bar)
		local plate = bar:GetParent()
		if plate and (plate.hide or plate.totemSuppressed) then
			if bar.icon then
				bar.icon:SetAlpha(0)
				bar.icon:Hide()
			end
			if bar.shield then
				bar.shield:SetAlpha(0)
				bar.shield:Hide()
			end
			bar:SetAlpha(0)
			bar:Hide()
			return
		end
		bar.last = nil
		SyncCastIcon(bar)
		UpdateCastSpell(bar)
	end)
	cb:HookScript("OnHide", ClearCastSpell)
	frame.cb = cb

	-- Aura icons are owned by the NamePlateAuras engine and bound once per
	-- update pass by ResolvePlateAuras (one plate per guid).

	-- Highlight texture
	if not frame.overlay then
		overlay:SetTexture(255/255, 255/255, 255/255, 0.15)
		overlay:SetAllPoints(frame.hp)
		frame.overlay = overlay
	end

	-- Raid icon
	if not frame.raidicon then
		raidicon:ClearAllPoints()
		raidicon:SetPoint("BOTTOM", hp, "TOP", 0, C.Nameplate.Auras == true and 38 or 16)
		raidicon:SetSize((C.Nameplate.Height * 2) + 8, (C.Nameplate.Height * 2) + 8)
		frame.raidicon = raidicon
	end

	-- Hide Old Stuff
	QueueObject(frame, oldlevel)
	QueueObject(frame, threat)
	QueueObject(frame, hpborder)
	QueueObject(frame, cbshield)
	QueueObject(frame, cbborder)
	QueueObject(frame, oldname)
	QueueObject(frame, bossicon)
	QueueObject(frame, elite)

	UpdateObjects(hp)

	--frame.hp:HookScript("OnShow", UpdateObjects)
	frame:HookScript("OnHide", OnHide)
	frame:HookScript("OnShow", OnPlateShow)
	-- Totem icon stack (FrostAtomUI Totems port)
	if K.NameplateTotems_Setup then
		K.NameplateTotems_Setup(frame)
	end
	frames[frame] = true
	if frame:IsShown() then
		OnPlateShow(frame)
		frame.blacklistChecked = true
	end
	if cb:IsShown() and not frame.hide and not frame.totemSuppressed then
		UpdateCastSpell(cb)
	end
end

local function UpdateThreat(frame, elapsed)
	Colorize(frame)

	if frame.isClass then return end

	if C.Nameplate.EnhanceThreat ~= true then

	else

		if not frame.threat:IsShown() then
			if InCombatLockdown() and frame.isFriendly ~= true then
				-- No Threat
				if K.Role == "Tank" then
					frame.hp:SetStatusBarColor(badR, badG, badB)
					frame.hp.bg:SetTexture(badR, badG, badB, 0.2)
				else
					frame.hp:SetStatusBarColor(goodR, goodG, goodB)
					frame.hp.bg:SetTexture(goodR, goodG, goodB, 0.2)
				end
			end
		else
			-- Ok we either have threat or we"re losing/gaining it
			local r, g, b = frame.threat:GetVertexColor()
			if g + b == 0 then
				-- Have Threat
				if K.Role == "Tank" then
					frame.hp:SetStatusBarColor(goodR, goodG, goodB)
					frame.hp.bg:SetTexture(goodR, goodG, goodB, 0.2)
				else
					frame.hp:SetStatusBarColor(badR, badG, badB)
					frame.hp.bg:SetTexture(badR, badG, badB, 0.2)
				end
			else
				-- Losing/Gaining Threat
				frame.hp:SetStatusBarColor(transitionR, transitionG, transitionB)
				frame.hp.bg:SetTexture(transitionR, transitionG, transitionB, 0.2)
			end
		end
	end
end

-- Plate blacklist: matched by the full unabbreviated name (oldname).
local function CheckBlacklist(frame, ...)
	local name = frame.hp and (frame.hp.oldname and frame.hp.oldname:GetText() or frame.hp.name and frame.hp.name:GetText())
	if name and K.IsPlateBlacklisted(name) then
		ApplyBlacklistHide(frame)
	elseif frame.hide then
		RestoreBlacklistShow(frame)
	end
end

-- Force the name text of a nameplate to be behind other nameplates unless it is our target
local function AdjustNameLevel(frame, ...)
	local targetName = GetCachedTargetName()
	if targetName and frame.hp.name:GetText() == targetName and frame:GetParent():GetAlpha() == 1 then
		frame.hp.name:SetDrawLayer("OVERLAY")
	else
		frame.hp.name:SetDrawLayer("BORDER")
	end
end

-- Health Text, also border coloring for certain plates depending on health
local function ShowHealth(frame, ...)
	-- Match values
	HealthBar_ValueChanged(frame.hp)

	-- Show current health value
	local _, maxHealth = frame.healthOriginal:GetMinMaxValues()
	local valueHealth = frame.healthOriginal:GetValue()
	local percent = (valueHealth / maxHealth) * 100

	if C.Nameplate.HealthValue == true then
		if frame.hp.value then
			frame.hp.value:Show()
			frame.hp.value:SetFormattedText(K.ShortValue(valueHealth).." - ".."%d%%", percent)
		end
	elseif frame.hp.value then
		frame.hp.value:Hide()
	end

	-- Use cached target name
	local targetName = GetCachedTargetName()
	if targetName and frame.hp.name:GetText() == targetName and frame:GetParent():GetAlpha() == 1 then
		frame.hp:SetSize((C.Nameplate.Width + C.Nameplate.AdditionalWidth) * K.NoScaleMult, (C.Nameplate.Height + C.Nameplate.AdditionalHeight) * K.NoScaleMult)
		if not frame.unitIcon then
			frame.cb:SetPoint("BOTTOMLEFT", frame.hp, "BOTTOMLEFT", 0, -8-((C.Nameplate.Height + C.Nameplate.AdditionalHeight) * K.NoScaleMult))
		end
	else
		frame.hp:SetSize(C.Nameplate.Width * K.NoScaleMult, C.Nameplate.Height * K.NoScaleMult)
		if not frame.unitIcon then
			frame.cb:SetPoint("BOTTOMLEFT", frame.hp, "BOTTOMLEFT", 0, -8-(C.Nameplate.Height * K.NoScaleMult))
		end
	end
end

-- Unit resolution and plate->GUID binding.
local HEALTH_TOLERANCE = 0.02
local CONFIRM_HOLD = 1
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitIsPlayer = UnitIsPlayer
local GetTime = GetTime

local nameIndex = {} -- plate name -> single visible plate, or false on duplicates
local claims = {} -- plate -> guid resolved this pass
local owners = {} -- guid -> plate resolved this pass
local claimUnit = {} -- plate -> unit token resolved this pass
local resolveUnits = {} -- ordered unit tokens for this pass (priority order)

local function GetPlateName(frame)
	local hp = frame.hp
	if not hp then return nil end
	if hp.oldname then
		local n = hp.oldname:GetText()
		if n then return n end
	end
	if hp.name then
		return hp.name:GetText()
	end
	return nil
end

local function HealthMatches(frame, unit)
	local hb = frame.healthOriginal
	if not hb or not hb.GetMinMaxValues then return false end
	local _, max = hb:GetMinMaxValues()
	local cur = hb:GetValue()
	if not max or max <= 0 then return false end
	local uMax = UnitHealthMax(unit)
	if not uMax or uMax <= 0 then return false end
	local uCur = UnitHealth(unit)
	if not uCur then return false end
	local d = (cur / max) - (uCur / uMax)
	if d < 0 then d = -d end
	return d <= HEALTH_TOLERANCE
end

local function IsCandidate(frame, guid, now)
	local claimed = claims[frame]
	if claimed then
		return claimed == guid
	end
	return frame.guid == nil or frame.guid == guid or (now - (frame.confirmedAt or 0)) > CONFIRM_HOLD
end

local function KnownPlate(guid, name)
	local plate = plateByGuid[guid]
	if plate and plate:IsShown() and not plate.hide and GetPlateName(plate) == name then
		return plate
	end
	return nil
end

local function TargetPlate(name)
	if not UnitExists("target") then return nil end
	local found = nil
	for frame in pairs(frames) do
		if frame:IsShown() and not frame.hide and GetPlateName(frame) == name and HealthMatches(frame, "target") then
			if found then return nil end
			found = frame
		end
	end
	return found
end

local function MouseoverPlate(name)
	if not UnitExists("mouseover") then return nil end
	local found = nil
	for frame in pairs(frames) do
		if frame:IsShown() and not frame.hide and GetPlateName(frame) == name and HealthMatches(frame, "mouseover") then
			if found then return nil end
			found = frame
		end
	end
	return found
end

local function MatchPlate(unit, guid, name, now)
	local candidate = nameIndex[name]
	if candidate == nil then return nil end
	if candidate then
		-- Uniquely-named plate: still require health agreement for mobs so a
		-- same-name mob elsewhere can never steal the bind; players skip it.
		if IsCandidate(candidate, guid, now) and (UnitIsPlayer(unit) or HealthMatches(candidate, unit)) then
			return candidate
		end
		return nil
	end
	-- Duplicate name (nameIndex == false): scan every same-named plate and
	-- require a health-fraction match; ambiguous (>1 match) binds nothing.
	local found = nil
	for frame in pairs(frames) do
		if frame:IsShown() and not frame.hide and GetPlateName(frame) == name and IsCandidate(frame, guid, now) and HealthMatches(frame, unit) then
			if found then return nil end
			found = frame
		end
	end
	return found
end

local function ResolveUnit(unit, now)
	if not UnitExists(unit) then return nil end
	local guid = UnitGUID(unit)
	if not guid then return nil end
	if owners[guid] then return owners[guid] end
	local name = UnitName(unit)
	if not name then return nil end
	local plate = nil
	if unit == "target" then
		plate = TargetPlate(name) or KnownPlate(guid, name)
	elseif unit == "mouseover" then
		plate = MouseoverPlate(name) or KnownPlate(guid, name)
	else
		plate = KnownPlate(guid, name) or MatchPlate(unit, guid, name, now)
	end
	if not plate or claims[plate] then return nil end
	owners[guid] = plate
	claims[plate] = guid
	claimUnit[plate] = unit
	return plate
end

-- Priority matches FrostAtom FIXED_UNITS spirit adapted to budsUI tokens:
-- target -> focus -> mouseover -> boss1-4 -> arena1-5 -> pet -> group targets.
local function BuildResolveUnits()
	wipe(resolveUnits)
	local n = 0
	local function push(u)
		if UnitExists(u) then
			n = n + 1
			resolveUnits[n] = u
		end
	end
	push("target")
	push("focus")
	push("mouseover")
	for i = 1, 4 do push("boss" .. i) end
	for i = 1, 5 do push("arena" .. i) end
	push("pet")
	push("pettarget")
	if GetNumRaidMembers and GetNumRaidMembers() > 0 then
		for i = 1, GetNumRaidMembers() do push("raid" .. i .. "target") end
		for i = 1, GetNumRaidMembers() do push("raid" .. i) end
	elseif GetNumPartyMembers then
		for i = 1, GetNumPartyMembers() do push("party" .. i .. "target") end
		for i = 1, GetNumPartyMembers() do push("party" .. i) end
	end
	return resolveUnits
end

-- name->guid map from CLEU for tokenless enemy players; mobs with duplicate names are skipped.
local enemyGuidByName = {}
local BAND_TYPE_PLAYER = COMBATLOG_OBJECT_TYPE_PLAYER or 0x00000400
local BAND_REACTION_HOSTILE = COMBATLOG_OBJECT_REACTION_HOSTILE or 0x00000040

local COMBATLOG_NAME_EVENTS = {
	SWING_DAMAGE = true,
	RANGE_DAMAGE = true,
	SPELL_DAMAGE = true,
	SPELL_PERIODIC_DAMAGE = true,
	SPELL_HEAL = true,
	SPELL_PERIODIC_HEAL = true,
	SPELL_CAST_SUCCESS = true,
	SPELL_CAST_START = true,
	SPELL_AURA_APPLIED = true,
	SPELL_AURA_REFRESH = true,
	SPELL_MISSED = true,
}

local function StripBaseName(name)
	if not name then return nil end
	return match(name, "^[^%-]+") or name
end

local function RememberEnemyGuid(guid, name, flags)
	if not guid or not name or not flags then return end
	if band(flags, BAND_TYPE_PLAYER) == 0 then return end
	if band(flags, BAND_REACTION_HOSTILE) == 0 then return end
	enemyGuidByName[StripBaseName(name)] = guid
end

function NamePlates:COMBAT_LOG_EVENT_UNFILTERED(timestamp, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...)
	if not COMBATLOG_NAME_EVENTS[event] then return end
	if srcName then RememberEnemyGuid(srcGUID, srcName, srcFlags) end
	if dstName then RememberEnemyGuid(dstGUID, dstName, dstFlags) end
end

-- Plate-name skip for the guid path; totems match by suffix.
local PLATE_AURA_SKIPS = {
	["Viper"] = true,
	["Venomous Snake"] = true,
	["Army of the Dead Ghoul"] = true,
}

local function PlateNameSkipped(base)
	if not base then return true end
	if PLATE_AURA_SKIPS[base] then return true end
	if base:sub(-5) == "Totem" then return true end
	return false
end

-- One guid per plate: plateByGuid is the uniqueness table; on eviction icons hide first.
local function ReleasePlate(frame, hideIcons)
	if not frame then return end
	local g = frame.guid
	if g and plateByGuid[g] == frame then
		plateByGuid[g] = nil
	end
	frame.guid = nil
	frame.unit = nil
	frame.boundName = nil
	frame.confirmedAt = 0
	if hideIcons ~= false and K.NamePlateAuras_Hide then
		K.NamePlateAuras_Hide(frame)
	end
end

local function BindPlateToUnit(frame, unit, guid, now)
	local other = plateByGuid[guid]
	if other and other ~= frame then
		if K.NamePlateAuras_Hide then
			K.NamePlateAuras_Hide(other)
		end
		other.guid = nil
		other.unit = nil
		other.boundName = nil
		other.confirmedAt = 0
	end
	local old = frame.guid
	if old and old ~= guid and plateByGuid[old] == frame then
		plateByGuid[old] = nil
	end
	frame.guid = guid
	frame.unit = unit
	frame.boundName = GetPlateName(frame)
	frame.confirmedAt = now
	plateByGuid[guid] = frame
	K.NamePlateAuras_Update(frame, unit)
end

local function BindPlateToGuid(frame, guid, now)
	local other = plateByGuid[guid]
	if other and other ~= frame then
		return false
	end
	local old = frame.guid
	if old and old ~= guid and plateByGuid[old] == frame then
		plateByGuid[old] = nil
	end
	frame.guid = guid
	frame.unit = nil
	frame.boundName = GetPlateName(frame)
	frame.confirmedAt = now
	plateByGuid[guid] = frame
	owners[guid] = frame
	K.NamePlateAuras_Update(frame, guid)
	return true
end

-- Resolve unit tokens to plates, redraw cached auras.
local function ResolvePlateAuras(now)
	if C.Nameplate.Auras ~= true or not K.NamePlateAuras_Update then return end
	now = now or GetTime()
	wipe(nameIndex)
	wipe(claims)
	wipe(owners)
	wipe(claimUnit)
	for frame in pairs(frames) do
		if frame:IsShown() and not frame.hide then
			local pname = GetPlateName(frame)
			if pname then
				local cur = nameIndex[pname]
				if cur == nil then
					nameIndex[pname] = frame
				elseif cur ~= frame then
					nameIndex[pname] = false
				end
			end
		end
	end
	BuildResolveUnits()
	for i = 1, #resolveUnits do
		ResolveUnit(resolveUnits[i], now)
	end
	for plate, guid in pairs(claims) do
		local unit = claimUnit[plate]
		if plate:IsShown() and not plate.hide and unit and UnitExists(unit) then
			local base = StripBaseName(GetPlateName(plate))
			if base and not PlateNameSkipped(base) then
				BindPlateToUnit(plate, unit, guid, now)
			else
				ReleasePlate(plate, true)
			end
		end
	end
	for frame in pairs(frames) do
		if frame:IsShown() and not claims[frame] then
			if frame.hide then
				if frame.unit ~= nil or frame.guid ~= nil then
					ReleasePlate(frame, true)
				end
			else
				local pname = GetPlateName(frame)
				local sticky = frame.guid
				-- Recycled stock frame showing a new name: drop the old bind.
				if sticky and frame.boundName and pname ~= frame.boundName then
					ReleasePlate(frame, true)
					sticky = nil
				end
				-- Guid stolen by a claimed plate this pass: drop it.
				if sticky and plateByGuid[sticky] and plateByGuid[sticky] ~= frame then
					ReleasePlate(frame, true)
					sticky = nil
				end
				if sticky and owners[sticky] and owners[sticky] ~= frame then
					ReleasePlate(frame, true)
					sticky = nil
				end
				if sticky then
					if not plateByGuid[sticky] then
						plateByGuid[sticky] = frame
					end
					local base = pname and StripBaseName(pname) or nil
					if base and not PlateNameSkipped(base) then
						K.NamePlateAuras_Update(frame, sticky)
					else
						ReleasePlate(frame, true)
					end
				else
					-- Token-less enemy PLAYER bind: unique visible name only,
					-- guid not taken by any claimed/sticky plate this pass.
					local done = false
					local base = pname and StripBaseName(pname) or nil
					if base and not PlateNameSkipped(base) and nameIndex[pname] == frame then
						local eGuid = enemyGuidByName[base]
						if eGuid and not owners[eGuid] and (not plateByGuid[eGuid] or plateByGuid[eGuid] == frame) then
							done = BindPlateToGuid(frame, eGuid, now)
						end
					end
					if not done and frame.unit ~= nil then
						ReleasePlate(frame, true)
					end
				end
			end
		end
	end
end

-- Legacy per-plate entry kept for compatibility; the ticker now calls
-- ResolvePlateAuras once per pass, so this is a no-op shim.
local function CheckUnit_Guid(frame, ...)
	return
end

-- Run a function for all visible nameplates, we use this for the blacklist, to check unitguid, and to hide drunken text
local function ForEachPlate(functionToRun, ...)
	local count = 0
	for frame in pairs(frames) do
		if frame:IsShown() then
			local success, err = pcall(functionToRun, frame, ...)
			if not success and C.General.DeveloperMode then
				K.Print("ForEachPlate error:", err)
			end
			count = count + 1
		end
	end
	return count
end

local function UpdatePlateBlacklist()
	if not K.PlateBlacklist then
		K.PlateBlacklist = {}
	end
	wipe(K.PlateBlacklist)
	if C.Nameplate and C.Nameplate.BlacklistEnable ~= false then
		local list = C.Nameplate.Blacklist
		if list then
			for _, name in ipairs(list) do
				if name and name ~= "" then
					K.PlateBlacklist[name] = true
					K.PlateBlacklist[string.lower(name)] = true
				end
			end
		end
	end
	ForEachPlate(CheckBlacklist)
end
K.UpdatePlateBlacklist = UpdatePlateBlacklist

-- Optimized version with batch-processing
local visiblePlates = {}
local function UpdateVisiblePlates()
	wipe(visiblePlates)
	for frame in pairs(frames) do
		if frame:IsShown() then
			table.insert(visiblePlates, frame)
		end
	end
end

local function ForEachVisiblePlate(functionToRun, ...)
	for i = 1, #visiblePlates do
		local success, err = pcall(functionToRun, visiblePlates[i], ...)
		if not success and C.General.DeveloperMode then
			K.Print("ForEachVisiblePlate error:", err)
		end
	end
end

-- Check if the frames default overlay texture matches blizzards nameplates default overlay texture
local select = select
local function HookFrames(...)
	for index = 1, select("#", ...) do
		local frame = select(index, ...)
		local region = frame:GetRegions()

		if (not frames[frame] and not (frame:GetName() and (frame:GetName():find("NamePlate%d") or frame:GetName():find("NamePlateDriverFrame"))) and not frame.UnitFrame and not frame._unit and region and region:GetObjectType() == "Texture" and region:GetTexture() == OVERLAY) then
			SkinObjects(frame)
			frame.region = region
		end
	end
end


-- Consolidated update throttle
local updateThrottle = 0
local UPDATE_INTERVAL = 0.2

-- Core right here, scan for any possible nameplate frames that are Children of the WorldFrame
NamePlates:SetScript("OnUpdate", K.SafeOnUpdate(function(self, elapsed)
	-- Poll cached scores too, like stamp; do not rely only on score events.
	if inBattleground then
		healerPollElapsed = healerPollElapsed + elapsed
		if healerPollElapsed >= 10 then
			healerPollElapsed = 0
			UpdateHealers()
			RequestBattlefieldScoreData()
		end
	end
	-- Scan for new nameplates (faster check, 0.1s interval)
	scanThrottle = scanThrottle + elapsed
	if scanThrottle > 0.1 then
		if WorldFrame:GetNumChildren() ~= numChildren then
			numChildren = WorldFrame:GetNumChildren()
			HookFrames(WorldFrame:GetChildren())
		end
		scanThrottle = 0
	end
	
	-- Consolidated update for all nameplate functions (0.2s interval)
	updateThrottle = updateThrottle + elapsed
	if updateThrottle >= UPDATE_INTERVAL then
		-- Update visible plates cache once
		UpdateVisiblePlates()

		-- Resolve aura bindings ONCE per pass (one plate per guid), then paint.
		if C.Nameplate.Auras then
			local ok, err = pcall(ResolvePlateAuras, GetTime())
			if not ok and C.General.DeveloperMode then
				K.Print("ResolvePlateAuras error:", err)
			end
		end
		
		-- Batch-update all functions in a single loop
		for i = 1, #visiblePlates do
			local frame = visiblePlates[i]

			-- Totem icons: identify/filter/hit-rect per pass (FrostAtomUI port)
			if K.NameplateTotems_Update then
				local ok, err = pcall(K.NameplateTotems_Update, frame)
				if not ok and C.General.DeveloperMode then
					K.Print("NameplateTotems error:", err)
				end
			end

			-- Arena opponent number left of the plate (FrostAtomUI Identity port)
			if K.NameplateArenaNumbers_Update then
				local ok, err = pcall(K.NameplateArenaNumbers_Update, frame)
				if not ok and C.General.DeveloperMode then
					K.Print("NameplateArenaNumbers error:", err)
				end
			end

			-- Enemy GCD icon left of the plate (SarychUI port)
			if K.NameplateGCD_Update then
				local ok, err = pcall(K.NameplateGCD_Update, frame)
				if not ok and C.General.DeveloperMode then
					K.Print("NameplateGCD error:", err)
				end
			end
			
			-- Threat update (only when in combat and threat system active)
			if C.Nameplate.EnhanceThreat and InCombatLockdown() then
				UpdateThreat(frame, updateThrottle)
			end
			
			-- Refresh spell text independently of mouseover and of the aura option.
			if not frame.hide and not frame.totemSuppressed and frame.cb:IsShown() then
				local now = GetTime()
				if UpdateCastSpell(frame.cb) then
					frame.cb.staleSince = nil
				elseif frame.cb.castUnit then
					frame.cb.staleSince = frame.cb.staleSince or now
					if now - frame.cb.staleSince >= STALE_CAST_GRACE then
						if frame.cb.icon then frame.cb.icon:Hide() end
						frame.cb:Hide()
					end
				else
					frame.cb.staleSince = nil
				end
			end

			-- Health update
			ShowHealth(frame)
			
			-- Name level adjust (only when target exists)
			if UnitExists("target") then
				AdjustNameLevel(frame)
			end
			
			-- Blacklist check (only once per frame)
			if not frame.blacklistChecked then
				CheckBlacklist(frame)
				frame.blacklistChecked = true
			elseif frame.hide then
				-- Re-assert in a stable state: neutralize the hover/click zone after Blizzard's redraw.
				pcall(ApplyBlacklistHide, frame)
			end
			UpdateHealerIcon(frame)
		end
		
		updateThrottle = 0
	end
end, "NamePlates"))

-- A caster changing targets refreshes the right-hand text immediately. The
-- regular pass still refreshes all live bars, so mouseover is never required.
local function RefreshCastTargets()
	for frame in pairs(frames) do
		if frame:IsShown() and not frame.hide and not frame.totemSuppressed and frame.cb and frame.cb:IsShown() then
			UpdateCastSpell(frame.cb)
		end
	end
end
function NamePlates:UNIT_AURA(unit)
	if not unit then return end
	for frame in pairs(frames) do
		local bar = frame.cb
		if frame:IsShown() and not frame.hide and not frame.totemSuppressed and bar and bar:IsShown() and bar.castUnit
			and (bar.castUnit == unit or UnitIsUnit(bar.castUnit, unit)) then
			bar.immunityNextScan = nil
			UpdateCastSpell(bar)
		end
	end
end
NamePlates:RegisterEvent("UNIT_AURA")
function NamePlates:UNIT_TARGET()
	RefreshCastTargets()
end
function NamePlates:PLAYER_TARGET_CHANGED()
	RefreshCastTargets()
end
NamePlates:RegisterEvent("UNIT_TARGET")
NamePlates:RegisterEvent("PLAYER_TARGET_CHANGED")


NamePlates:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
NamePlates:RegisterEvent("PLAYER_ENTERING_WORLD")
function NamePlates:PLAYER_ENTERING_WORLD()
	inBattleground = select(2, IsInInstance()) == "pvp"
	healerPollElapsed = 0
	UpdateHealers()
	if inBattleground then RequestBattlefieldScoreData() end
	wipe(enemyGuidByName)
	wipe(plateByGuid)
	wipe(nameIndex)
	wipe(claims)
	wipe(owners)
	wipe(claimUnit)
	ApplyCombatOption()
	UpdatePlateBlacklist()
end

local function RefreshConfig()
	RefreshColorCache()
	ApplyCombatOption()
	for frame in pairs(frames) do
		if frame.hp then
			UpdateObjects(frame.hp)
			ShowHealth(frame)
			if frame.raidicon then
				frame.raidicon:SetSize((C.Nameplate.Height * 2) + 8, (C.Nameplate.Height * 2) + 8)
				frame.raidicon:SetPoint("BOTTOM", frame.hp, "TOP", 0, C.Nameplate.Auras == true and 38 or 16)
			end
			if frame.cb and frame.cb:IsShown() then
				UpdateCastSpell(frame.cb)
			end
		end
	end
	if K.NamePlateAuras_RefreshConfig then
		K.NamePlateAuras_RefreshConfig()
	end
	if K.NameplateGCD_Refresh then
		K.NameplateGCD_Refresh()
	end
end
K.Nameplate_RefreshConfig = RefreshConfig

if K.OnConfigChange then
	K.OnConfigChange("Nameplate", function(group, option)
		if option == "Enable" then
			return false
		end
		if K.ScheduleConfigApply then
			K.ScheduleConfigApply("NameplateConfig", 0.1, RefreshConfig)
		else
			RefreshConfig()
		end
		return true
	end)
end

ApplyCombatOption()
UpdatePlateBlacklist()
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

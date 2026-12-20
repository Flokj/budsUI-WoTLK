local K, C, L, _ = select(2, ...):unpack()

local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local GetPlayerInfoByGUID = GetPlayerInfoByGUID
local UnitGUID = UnitGUID
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local IsInInstance = IsInInstance
local UnitIsFeignDeath = UnitIsFeignDeath
local GameTooltip = GameTooltip
local DebuffTypeColor = DebuffTypeColor
local FauxScrollFrame_Update = FauxScrollFrame_Update
local FauxScrollFrame_OnVerticalScroll = FauxScrollFrame_OnVerticalScroll
local FauxScrollFrame_GetOffset = FauxScrollFrame_GetOffset
local FauxScrollFrame_SetOffset = FauxScrollFrame_SetOffset
local floor, min, max = math.floor, math.min, math.max
local band = bit.band
local concat = table.concat
local format = string.format
local gsub = string.gsub
local tostring = tostring
local tinsert = table.insert

local LINK_PREFIX = "budsrecap:"
-- K.Print already prefixes every message with the addon name.
local CHAT_LINE = "%s |cffff4d4d|H" .. LINK_PREFIX .. "%d|h[%s]|h|r"
local RECAPS_KEPT = 30
local BUFFER_SIZE = 80
local RECAP_WINDOW = 10
local WIDTH = 420
local PADDING = 10
local HEADER_HEIGHT = 24
local ROW_HEIGHT = 21
local BAR_HEIGHT = 19
local ICON_SIZE = 18
local ICON_TRIM = 0.08
local SCROLL_WIDTH = 20
local TOMBSTONE_SIZE = 12
local ROW_BAR_TEXTURE = "Interface\\Tooltips\\UI-Tooltip-Background"
local BAND_TYPE_PLAYER = COMBATLOG_OBJECT_TYPE_PLAYER or 0x00000400
local BAND_AFFILIATION_OUTSIDER = COMBATLOG_OBJECT_AFFILIATION_OUTSIDER or 0x00000008
local TOMBSTONE_ICON = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local ENVIRONMENT_ICON = "Interface\\Icons\\Ability_Creature_Cursed_05"
local MELEE_SPELL = 6603
local NO_ENTRIES = {}

local FIXED_ICONS = {
	[MELEE_SPELL] = "Interface\\Icons\\Ability_MeleeDamage",
	[75] = "Interface\\Icons\\Ability_Marksmanship",
	[5019] = "Interface\\Icons\\Ability_ShootWand",
}

local LARGEST_COLOR = { 1, 0.2, 0.2 }
local EXTRA_COLOR = { 0.7, 0.7, 0.7 }
local TIME_COLOR = { 1, 0.82, 0 }
local HEAL_COLOR = { 0.3, 0.9, 0.3 }
local BAR_DAMAGE_COLOR = { 0.66, 0.25, 0.25 }
local BAR_HEAL_COLOR = { 0.25, 0.66, 0.35 }
local SCHOOL_COLORS = {
	[1] = "CC0000",
	[2] = "FFE680",
	[4] = "FF8000",
	[8] = "4DFF4D",
	[16] = "80FFFF",
	[32] = "8080FF",
	[64] = "FF80FF",
}

local HEAL_EVENTS = {
	SPELL_HEAL = true,
	SPELL_PERIODIC_HEAL = true,
}

local SPELL_DAMAGE_EVENTS = {
	SPELL_DAMAGE = true,
	SPELL_PERIODIC_DAMAGE = true,
	RANGE_DAMAGE = true,
	DAMAGE_SHIELD = true,
	DAMAGE_SPLIT = true,
}

local SPELL_MISSED_EVENTS = {
	SPELL_MISSED = true,
	SPELL_PERIODIC_MISSED = true,
	RANGE_MISSED = true,
	DAMAGE_SHIELD_MISSED = true,
}

local SCHOOLS = {
	{ 1, "Physical" },
	{ 2, "Holy" },
	{ 4, "Fire" },
	{ 8, "Nature" },
	{ 16, "Frost" },
	{ 32, "Shadow" },
	{ 64, "Arcane" },
}

local ENVIRONMENT = {
	FALLING = { "Falling", "Interface\\Icons\\Ability_Rogue_QuickRecovery" },
	DROWNING = { "Drowning", "Interface\\Icons\\Spell_Shadow_DemonBreath" },
	FATIGUE = { "Fatigue", ENVIRONMENT_ICON },
	FIRE = { "Fire", "Interface\\Icons\\Spell_Fire_Fire" },
	LAVA = { "Lava", "Interface\\Icons\\Spell_Fire_Fire" },
	SLIME = { "Slime", "Interface\\Icons\\INV_Misc_Slime_01" },
}

local ENTRY_FIELDS = {
	"time", "kind", "source", "sourceGUID", "spellId", "spellName", "environment",
	"amount", "overkill", "school", "resisted", "blocked", "absorbed",
	"critical", "health", "healthMax",
}

local UNIT_TOKENS = {
	"target", "focus", "mouseover", "targettarget", "focustarget",
	"party1", "party2", "party3", "party4",
	"arena1", "arena2", "arena3", "arena4", "arena5",
	"pet", "partypet1", "partypet2", "partypet3", "partypet4",
	"arenapet1", "arenapet2", "arenapet3", "arenapet4", "arenapet5",
}

local playerGUID
local buffers = {}
local units = {}
local trackArena = false
local recaps = {}
local lastRecapId = 0
local shownId
local deathTime = 0
local frame

local function unitFor(guid)
	if guid == playerGUID then return "player" end
	local unit = units[guid]
	if unit and UnitGUID(unit) == guid then
		return unit
	end
	for i = 1, #UNIT_TOKENS do
		local token = UNIT_TOKENS[i]
		if UnitGUID(token) == guid then
			units[guid] = token
			return token
		end
	end
	units[guid] = nil
end

local function recordHit(guid, sourceGUID, sourceName, spellId, spellName, environment, amount, overkill, school, resisted, blocked, absorbed, critical)
	local buffer = buffers[guid]
	if not buffer then
		buffer = { head = 0 }
		buffers[guid] = buffer
	end
	local head = buffer.head % BUFFER_SIZE + 1
	buffer.head = head
	local entry = buffer[head]
	if not entry then
		entry = {}
		buffer[head] = entry
	end
	entry.time = GetTime()
	entry.kind = nil
	entry.sourceGUID = sourceGUID
	entry.source = sourceName and (gsub(sourceName, "%-.*$", "")) or nil
	entry.spellId = spellId
	entry.spellName = spellName
	entry.environment = environment
	entry.amount = amount or 0
	entry.overkill = overkill or 0
	entry.school = school
	entry.resisted = resisted or 0
	entry.blocked = blocked or 0
	entry.absorbed = absorbed or 0
	entry.critical = critical
	local unit = unitFor(guid)
	entry.health = unit and UnitHealth(unit) or nil
	entry.healthMax = unit and UnitHealthMax(unit) or nil
end

local function recordOther(guid, kind, sourceGUID, sourceName, spellId, spellName, amount)
	recordHit(guid, sourceGUID, sourceName, spellId, spellName, nil, amount)
	local buffer = buffers[guid]
	buffer[buffer.head].kind = kind
end

local onUnitDied

local function isEnemyHunter(guid, flags)
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	return class == "HUNTER" and band(flags or 0, BAND_AFFILIATION_OUTSIDER) ~= 0
end

-- Normalized 3.3.5 CLEU payload (no frame/event prefix or hideCaster slot).
local function onCombatLogEvent(timestamp, event, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10)
	if destGUID ~= playerGUID then
		if not trackArena or band(destFlags or 0, BAND_TYPE_PLAYER) == 0 then
			return
		end
		if event == "UNIT_DIED" or event == "PARTY_KILL" then
			-- 3.3.5: Feign Death logs UNIT_DIED too; only PARTY_KILL proves an enemy hunter died.
			if (event == "PARTY_KILL") == isEnemyHunter(destGUID, destFlags) then
				onUnitDied(destGUID, destName)
			end
			return
		end
	end

	if HEAL_EVENTS[event] then
		local healed = (a4 or 0) - (a5 or 0)
		if healed > 0 and C.Misc and C.Misc.DeathRecapHeals ~= false then
			recordOther(destGUID, "heal", sourceGUID, sourceName, a1, a2, healed)
		end
		return
	end

	if event == "SWING_DAMAGE" then
		recordHit(destGUID, sourceGUID, sourceName, MELEE_SPELL, nil, nil, a1, a2, a3, a4, a5, a6, a7)
	elseif SPELL_DAMAGE_EVENTS[event] then
		recordHit(destGUID, sourceGUID, sourceName, a1, a2, nil, a4, a5, a6, a7, a8, a9, a10)
	elseif event == "ENVIRONMENTAL_DAMAGE" then
		recordHit(destGUID, sourceGUID, nil, nil, nil, a1, a2, a3, a4, a5, a6, a7, a8)
	elseif event == "SWING_MISSED" then
		if a1 == "ABSORB" then
			recordHit(destGUID, sourceGUID, sourceName, MELEE_SPELL, nil, nil, 0, 0, 1, 0, 0, a2, nil)
		end
	elseif SPELL_MISSED_EVENTS[event] then
		if a4 == "ABSORB" then
			recordHit(destGUID, sourceGUID, sourceName, a1, a2, nil, 0, 0, a3, 0, 0, a5, nil)
		end
	end
end

local schoolNames = {}
local schoolParts = {}

local function schoolName(school)
	if not school or school == 0 then return end
	local name = schoolNames[school]
	if not name then
		wipe(schoolParts)
		for i = 1, #SCHOOLS do
			if band(school, SCHOOLS[i][1]) ~= 0 then
				schoolParts[#schoolParts + 1] = ((L_RECAP_SCHOOLS and L_RECAP_SCHOOLS[SCHOOLS[i][1]]) or SCHOOLS[i][2])
			end
		end
		name = concat(schoolParts, "/")
		schoolNames[school] = name
	end
	return name
end

local function shortAmount(value)
	if not value then return "0" end
	if value < 1e3 then
		return tostring(value)
	elseif value < 1e6 then
		return format("%.1fk", value / 1e3)
	end
	return format("%.2fm", value / 1e6)
end

local function schoolColorHex(school)
	if not school or school == 0 then return "FFFFFF" end
	if school == 1 then
		local c = DebuffTypeColor and DebuffTypeColor.none
		if c then
			return format("%02x%02x%02x", floor(c.r * 255 + 0.5), floor(c.g * 255 + 0.5), floor(c.b * 255 + 0.5))
		end
	end
	for i = 1, #SCHOOLS do
		if band(school, SCHOOLS[i][1]) ~= 0 then
			return SCHOOL_COLORS[SCHOOLS[i][1]] or "FFFF00"
		end
	end
	return "FFFF00"
end

local function coloredName(guid, name)
	local color
	if guid then
		local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
		color = class and ((RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]) or (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]))
	end
	if color and color.r then
		return format("|cff%02x%02x%02x%s|r", floor(color.r * 255 + 0.5), floor(color.g * 255 + 0.5), floor(color.b * 255 + 0.5), name)
	end
	return name
end

local function sourceLabel(entry)
	if not entry.source then return nil end
	return coloredName(entry.sourceGUID, entry.source)
end

local function formatEntryText(entry)
	local source = sourceLabel(entry)
	if entry.kind == "heal" then
		local text = format("|cff4DE04D+%s|r", shortAmount(entry.amount or 0))
		local spell = format("|cff4DE04D%s|r", entry.name or "?")
		if source then
			return format("%s [%s - %s]", text, source, spell)
		end
		return format("%s [%s]", text, spell)
	end
	local text = (entry.amount or 0) > 0
		and format("|cffFF4d4d-%s|r", shortAmount(entry.amount))
		or "|cffAAAAAA0|r"
	if entry.critical then text = text .. "|cffFFD100*|r" end
	if (entry.overkill or 0) > 0 then text = text .. format("|cffB266CC>%s|r", shortAmount(entry.overkill)) end
	if (entry.absorbed or 0) > 0 then text = text .. format("|cffFFFF66-%s|r", shortAmount(entry.absorbed)) end
	if (entry.blocked or 0) > 0 then text = text .. format("|cffAAAAAA-%s|r", shortAmount(entry.blocked)) end
	if (entry.resisted or 0) > 0 then text = text .. format("|cffB266CC-%s|r", shortAmount(entry.resisted)) end
	local spell = format("|cff%s%s|r", schoolColorHex(entry.school), entry.name or "?")
	if source then
		return format("%s [%s - %s]", text, source, spell)
	end
	return format("%s [%s]", text, spell)
end

local function resolveNameAndIcon(entry)
	local environment = entry.environment
	if environment then
		local info = ENVIRONMENT[environment]
		entry.name = info and ((L_RECAP_ENVIRONMENT and L_RECAP_ENVIRONMENT[environment]) or info[1]) or environment
		entry.icon = info and info[2] or ENVIRONMENT_ICON
		return
	end
	local spellId = entry.spellId
	local name, _, icon = GetSpellInfo(spellId)
	if spellId == MELEE_SPELL then
		entry.name = L_RECAP_MELEE or "Melee"
	else
		entry.name = entry.spellName or name or UNKNOWN or "Unknown"
	end
	entry.icon = FIXED_ICONS[spellId] or icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function freezeRecap(guid, name)
	local buffer = buffers[guid]
	if not buffer then return end
	local now = GetTime()
	local entries = {}
	local index = buffer.head
	for _ = 1, BUFFER_SIZE do
		local entry = buffer[index]
		if not entry or not entry.time or now - entry.time > RECAP_WINDOW then
			break
		end
		local target = {}
		for i = 1, #ENTRY_FIELDS do
			local field = ENTRY_FIELDS[i]
			target[field] = entry[field]
		end
		entries[#entries + 1] = target
		index = (index - 2) % BUFFER_SIZE + 1
	end

	local killIndex
	for i = 1, #entries do
		if not entries[i].kind then
			killIndex = i
			break
		end
	end

	for i = 1, #buffer do
		buffer[i].time = nil
	end
	local largest, largestAmount = nil, 0
	for i = 1, #entries do
		local entry = entries[i]
		resolveNameAndIcon(entry)
		if not entry.kind and entry.amount > largestAmount then
			largest, largestAmount = entry, entry.amount
		end
	end
	if largest then
		largest.largest = true
	end

	lastRecapId = lastRecapId + 1
	recaps[lastRecapId] = {
		entries = entries,
		deathTime = entries[killIndex].time,
		killIndex = killIndex,
		name = name,
	}
	recaps[lastRecapId - RECAPS_KEPT] = nil
	return lastRecapId
end

local function addTooltipLine(text, color)
	if color then
		GameTooltip:AddLine(text, color[1], color[2], color[3])
	else
		GameTooltip:AddLine(text)
	end
end

local function addExtra(template, value)
	if value and value > 0 then
		addTooltipLine(format(template, value), EXTRA_COLOR)
	end
end

local function onRowEnter(self)
	local entry = self.entry
	if not entry then return end
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	local school = schoolName(entry.school)
	if entry.kind == "heal" then
		addTooltipLine(format(L_RECAP_HEAL or "%d healing", entry.amount), HEAL_COLOR)
	elseif school then
		addTooltipLine(format(L_RECAP_DAMAGE_SCHOOL or "%d %s damage", entry.amount, school), LARGEST_COLOR)
	else
		addTooltipLine(format(L_RECAP_DAMAGE or "%d damage", entry.amount), LARGEST_COLOR)
	end
	if entry.critical then
		addTooltipLine(L_RECAP_CRITICAL or "Critical hit", EXTRA_COLOR)
	end
	addExtra(L_RECAP_OVERKILL or "%d overkill", entry.overkill)
	addExtra(L_RECAP_ABSORBED or "%d absorbed", entry.absorbed)
	addExtra(L_RECAP_RESISTED or "%d resisted", entry.resisted)
	addExtra(L_RECAP_BLOCKED or "%d blocked", entry.blocked)

	local source = sourceLabel(entry)
	if source then
		GameTooltip:AddLine(format(L_RECAP_SOURCE or "%s by %s", entry.name, source), 1, 1, 1, true)
	else
		GameTooltip:AddLine(entry.name, 1, 1, 1, true)
	end

	if entry.healthMax and entry.healthMax > 0 then
		local percent = floor(entry.health / entry.healthMax * 100)
		if self.index == frame.killIndex then
			addTooltipLine(format(L_RECAP_KILLING_BLOW or "Killing blow at %d%% health", percent), TIME_COLOR)
		else
			addTooltipLine(format(L_RECAP_BEFORE_DEATH or "%.1fs before death at %d%% health", deathTime - entry.time, percent), TIME_COLOR)
		end
	end
	GameTooltip:Show()
end

local function onIconEnter(self)
	local spellId = self.row.entry and self.row.entry.spellId
	if not spellId or FIXED_ICONS[spellId] then
		onRowEnter(self.row)
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetHyperlink("spell:" .. spellId)
	GameTooltip:Show()
end

local function createRow(index)
	local list = frame.list
	local top = -(index - 1) * ROW_HEIGHT
	local row = CreateFrame("StatusBar", nil, list)
	row:SetHeight(BAR_HEIGHT)
	row:SetPoint("TOPLEFT", list, "TOPLEFT", ICON_SIZE + 4, top)
	row:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, top)
	row:SetStatusBarTexture(ROW_BAR_TEXTURE)
	row:SetMinMaxValues(0, 100)
	row:EnableMouse(true)
	row:SetScript("OnEnter", onRowEnter)
	row:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local icon = row:CreateTexture(nil, "ARTWORK")
	icon:SetSize(ICON_SIZE, ICON_SIZE)
	icon:SetPoint("RIGHT", row, "LEFT", -3, 0)
	icon:SetTexCoord(ICON_TRIM, 1 - ICON_TRIM, ICON_TRIM, 1 - ICON_TRIM)
	row.icon = icon

	local iconHover = CreateFrame("Frame", nil, row)
	iconHover:SetAllPoints(icon)
	iconHover:EnableMouse(true)
	iconHover.row = row
	iconHover:SetScript("OnEnter", onIconEnter)
	iconHover:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local value = row:CreateFontString(nil, "OVERLAY")
	value:SetFont(C.Media.Font, 11, C.Media.Font_Style)
	value:SetPoint("RIGHT", -4, 0)
	value:SetWidth(34)
	value:SetJustifyH("RIGHT")
	row.value = value

	local text = row:CreateFontString(nil, "OVERLAY")
	text:SetFont(C.Media.Font, 11, C.Media.Font_Style)
	text:SetPoint("LEFT", 4, 0)
	text:SetPoint("RIGHT", value, "LEFT", -4, 0)
	text:SetHeight(14)
	text:SetJustifyH("LEFT")
	text:SetWordWrap(false)
	row.text = text

	local tombstone = row:CreateTexture(nil, "OVERLAY")
	tombstone:SetSize(TOMBSTONE_SIZE, TOMBSTONE_SIZE)
	tombstone:SetTexture(TOMBSTONE_ICON)
	tombstone:SetPoint("LEFT", row, "LEFT", 2, 0)
	row.tombstone = tombstone

	frame.rows[index] = row
	return row
end

local function fillRow(row, entry, index)
	row.entry = entry
	row.index = index
	row.icon:SetTexture(entry.icon)
	row.text:SetText(format("|cffAAAAAA%.1fs|r %s", max(0, deathTime - (entry.time or deathTime)), formatEntryText(entry)))

	local pct = 0
	local known = entry.healthMax and entry.healthMax > 0 and entry.health
	if known then
		pct = floor(entry.health / entry.healthMax * 100 + 0.5)
		if pct < 0 then pct = 0 elseif pct > 100 then pct = 100 end
		row:SetValue(pct)
		local color = entry.kind == "heal" and BAR_HEAL_COLOR or BAR_DAMAGE_COLOR
		row:SetStatusBarColor(color[1], color[2], color[3], 1)
		row.value:SetText(pct .. "%")
	else
		row:SetValue(100)
		row:SetStatusBarColor(0.2, 0.2, 0.2, 0.8)
		row.value:SetText("?")
	end

	if index == frame.killIndex then
		row.tombstone:Show()
		row.text:SetPoint("LEFT", TOMBSTONE_SIZE + 4, 0)
	else
		row.tombstone:Hide()
		row.text:SetPoint("LEFT", 4, 0)
	end
end

local function refreshRows()
	local entries = frame.entries
	local visible = frame.visibleRows
	local offset = FauxScrollFrame_GetOffset(frame.scroll)
	local rows = frame.rows
	for i = 1, visible do
		local index = i + offset
		local entry = entries[index]
		local row = rows[i] or createRow(i)
		if entry then
			fillRow(row, entry, index)
			row:Show()
		else
			row:Hide()
		end
	end
	for i = visible + 1, #rows do
		rows[i]:Hide()
	end
	FauxScrollFrame_Update(frame.scroll, #entries, visible, ROW_HEIGHT)
end

local function refresh()
	if not frame or not frame:IsShown() then
		return
	end
	local recap = recaps[shownId]
	local entries = recap and recap.entries or NO_ENTRIES
	local count = #entries
	local maxVisible = (C.Misc and C.Misc.DeathRecapEntries) or 10
	local visible = min(count, maxVisible)
	deathTime = recap and recap.deathTime or 0
	frame.killIndex = recap and recap.killIndex or 1

	local title = L_RECAP_TITLE or "Death recap"
	if recap and recap.name then
		title = format("%s: %s", title, recap.name)
	end
	frame.title:SetText(title)
	frame.entries = entries
	frame.visibleRows = visible
	local height = max(visible, 1) * ROW_HEIGHT
	local right = count > visible and PADDING + SCROLL_WIDTH or PADDING
	frame.list:SetPoint("TOPRIGHT", -right, -(PADDING + HEADER_HEIGHT))
	frame.list:SetHeight(height)
	refreshRows()
	if frame.empty then
		if count == 0 then frame.empty:Show() else frame.empty:Hide() end
	end
	frame:SetHeight(PADDING * 2 + HEADER_HEIGHT + height)
end

local function createFrame()
	frame = CreateFrame("Frame", "budsUI_DeathRecap", UIParent)
	frame:SetSize(WIDTH, 200)
	frame:Hide()
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 100)
	frame:SetFrameStrata("DIALOG")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	frame:SetBackdrop(K.Backdrop)
	if K.CreateBorder then K.CreateBorder(frame) end
	-- CreateBorder re-applies SetBackdrop, which resets the background tint.
	frame:SetBackdropColor(unpack(C.Media.Backdrop_Color))
	frame:SetBackdropBorderColor(unpack(C.Media.Border_Color))
	tinsert(UISpecialFrames, "budsUI_DeathRecap")

	frame:SetScript("OnShow", refresh)
	frame.rows = {}
	frame.entries = NO_ENTRIES
	frame.visibleRows = 0

	local title = frame:CreateFontString(nil, "OVERLAY")
	title:SetFont(C.Media.Font, 12, C.Media.Font_Style)
	title:SetPoint("TOP", 0, -8)
	title:SetWidth(WIDTH - PADDING * 2)
	title:SetJustifyH("CENTER")
	frame.title = title

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
	close:SetScript("OnClick", function() frame:Hide() end)

	local list = CreateFrame("Frame", nil, frame)
	list:SetPoint("TOPLEFT", PADDING, -(PADDING + HEADER_HEIGHT))
	list:SetPoint("TOPRIGHT", -PADDING, -(PADDING + HEADER_HEIGHT))
	frame.list = list

	local scroll = CreateFrame("ScrollFrame", "budsUI_DeathRecapScroll", list, "FauxScrollFrameTemplate")
	scroll:SetAllPoints()
	scroll:SetScript("OnVerticalScroll", function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, refreshRows)
	end)
	frame.scroll = scroll

	local empty = frame:CreateFontString(nil, "OVERLAY")
	empty:SetFont(C.Media.Font, 13, C.Media.Font_Style)
	empty:SetTextColor(0.5, 0.5, 0.5)
	empty:SetPoint("TOP", 0, -(PADDING + HEADER_HEIGHT + ROW_HEIGHT / 2 - 7))
	empty:SetText(L_RECAP_EMPTY or "No death recorded yet")
	frame.empty = empty

	K.CreateMover(frame, "DeathRecap", L_RECAP_TITLE or "Death recap", { "CENTER", UIParent, "CENTER", 0, 100 }, WIDTH, 200)
end

local function show(id)
	if not frame then
		createFrame()
	end
	shownId = id or lastRecapId
	FauxScrollFrame_SetOffset(frame.scroll, 0)
	if frame.scroll.scrollBar then
		frame.scroll.scrollBar:SetValue(0)
	end
	if frame:IsShown() then
		refresh()
	else
		frame:Show()
	end
end
K.OpenDeathRecap = show

local function onPlayerDead()
	if not C.Misc or C.Misc.DeathRecap ~= true then return end
	local id = freezeRecap(playerGUID)
	if not id then return end
	K.Print(format(CHAT_LINE, L_RECAP_YOU_DIED or "You died.", id, L_RECAP_TITLE or "Death recap"))
	if C.Misc and C.Misc.DeathRecapAutoOpen then
		local _, instanceType = IsInInstance()
		if instanceType == "arena" or instanceType == "pvp" then
			show(id)
			return
		end
	end
	if frame and frame:IsShown() then
		show(id)
	end
end

onUnitDied = function(guid, name)
	local unit = unitFor(guid)
	if UnitIsFeignDeath and unit and UnitIsFeignDeath(unit) then
		return
	end
	name = name or UNKNOWN or "Unknown"
	name = coloredName(guid, (gsub(name, "%-.*$", "")))
	local id = freezeRecap(guid, name)
	if id then
		K.Print(format(CHAT_LINE, format(L_RECAP_PLAYER_DIED or "%s died.", name), id, L_RECAP_TITLE or "Death recap"))
	end
end

local listener = CreateFrame("Frame")

local function updateZone()
	local _, instanceType = IsInInstance()
	trackArena = instanceType == "arena" and C.Misc and C.Misc.DeathRecapArenaDeaths ~= false
	if not trackArena then
		for guid in pairs(buffers) do
			if guid ~= playerGUID then
				buffers[guid] = nil
			end
		end
		wipe(units)
	end
end

local function applyConfig()
	playerGUID = UnitGUID("player")
	if C.Misc and C.Misc.DeathRecap == true then
		listener:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
		listener:RegisterEvent("PLAYER_DEAD")
	else
		listener:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
		listener:UnregisterEvent("PLAYER_DEAD")
		for guid in pairs(buffers) do
			buffers[guid] = nil
		end
		wipe(units)
		if frame then frame:Hide() end
	end
	updateZone()
	refresh()
end
K.UpdateDeathRecapConfig = applyConfig

listener:RegisterEvent("PLAYER_LOGIN")
listener:RegisterEvent("PLAYER_ENTERING_WORLD")
listener:SetScript("OnEvent", function(self, event, ...)
	if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
		if event == "PLAYER_LOGIN" then self:UnregisterEvent(event) end
		applyConfig()
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		-- Private clients may add boolean hideCaster after the subevent.
		-- Strip it at the boundary without copying the hot-path tuple.
		local timestamp, subevent, third = ...
		if type(third) == "boolean" then
			onCombatLogEvent(timestamp, subevent, select(4, ...))
		else
			onCombatLogEvent(...)
		end
	elseif event == "PLAYER_DEAD" then
		onPlayerDead()
	end
end)

-- The recap owns its link handler; it must also work with C.Chat.Enable off.
-- Keep the previous handler for items, spells and other addons' links.
local function handleRecapLink(link)
	if type(link) ~= "string" or link:sub(1, #LINK_PREFIX) ~= LINK_PREFIX then
		return false
	end
	local value = link:sub(#LINK_PREFIX + 1)
	local id = value:match("^%d+$") and tonumber(value)
	if id then K.OpenDeathRecap(id) end
	return true
end

local previousSetItemRef = SetItemRef
function _G.SetItemRef(link, ...)
	if handleRecapLink(link) then return end
	return previousSetItemRef(link, ...)
end

local previousSetHyperlink = ItemRefTooltip.SetHyperlink
function ItemRefTooltip:SetHyperlink(link, ...)
	if handleRecapLink(link) then return end
	return previousSetHyperlink(self, link, ...)
end

SLASH_RECAP1 = "/recap"
SLASH_RECAP2 = "/deathrecap"
SlashCmdList["RECAP"] = function()
	show()
end

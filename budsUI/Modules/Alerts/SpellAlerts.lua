local K, C, L, _ = select(2, ...):unpack()

-- FrostAtomUI Modules/Alerts/SpellAlerts.lua: a voice names dangerous enemy spells
local Data = K.SpellAlertData
if not Data then return end

local START, SUCCESS, AURA, AURA_NAMES, CONTROL = Data.START, Data.SUCCESS, Data.AURA, Data.AURA_NAMES, Data.CONTROL
local CAST_NAMES, MY_CONTROL, CLASS_SOUNDS = Data.CAST_NAMES, Data.MY_CONTROL, Data.CLASS_SOUNDS
local CONTROL_ON_YOU = Data.CONTROL_ON_YOU
local VOICE_PATH, LENGTHS, DEFAULT_LENGTH = Data.VOICE_PATH, Data.LENGTHS, Data.DEFAULT_LENGTH

local bit_band = bit.band
local tinsert, tremove, wipe = table.insert, table.remove, wipe
local GetTime, PlaySoundFile, GetPlayerInfoByGUID = GetTime, PlaySoundFile, GetPlayerInfoByGUID
local UnitGUID, UnitIsUnit, UnitIsPlayer, UnitIsEnemy, UnitClass = UnitGUID, UnitIsUnit, UnitIsPlayer, UnitIsEnemy, UnitClass
local IsInInstance = IsInInstance
local COMBATLOG_OBJECT_CONTROL_PLAYER = 0x100
local COMBATLOG_OBJECT_REACTION_HOSTILE = COMBATLOG_OBJECT_REACTION_HOSTILE

local URGENT = 3
local GAP = 0.15
local MAX_DELAY = 3
local MAX_QUEUE = 3
local REPEAT_TIME = 3

local ZONES = { arena = "arena", pvp = "battleground", none = "world" }

local CASTERS, CASTER_TARGETS = { "target", "focus", "mouseover" }, {}
for i = 1, 5 do
	CASTERS[#CASTERS + 1] = "arena" .. i
	CASTERS[#CASTERS + 1] = "arenapet" .. i
end
for i = 1, 4 do
	CASTERS[#CASTERS + 1] = "party" .. i .. "target"
end
for i = 1, #CASTERS do
	CASTER_TARGETS[i] = CASTERS[i] .. "target"
end

local PARTY = {}
for i = 1, 4 do
	PARTY[i] = "party" .. i
end

local queue, recent = {}, {}
local busyUntil, pumpScheduled = 0, false

local function config()
	return C.SpellAlerts
end

local function zoneState()
	local _, instanceType = IsInInstance()
	return ZONES[instanceType] or "world"
end

local function zoneEnabled(zone)
	local settings = config()
	if zone == "arena" then
		return settings.Arena
	elseif zone == "battleground" then
		return settings.Battleground
	end
	return settings.World
end

local function play(sound, now)
	PlaySoundFile(VOICE_PATH:format(sound), config().Channel)
	busyUntil = now + (LENGTHS[sound] or DEFAULT_LENGTH) + GAP
end

local pump

local function schedulePump(now)
	if not pumpScheduled and #queue > 0 then
		pumpScheduled = true
		K.Scheduler.After(busyUntil - now, pump)
	end
end

pump = function()
	pumpScheduled = false
	local now = GetTime()
	if now >= busyUntil then
		while #queue > 0 do
			local item = tremove(queue, 1)
			if now - item.time <= MAX_DELAY then
				play(item.sound, now)
				break
			end
		end
	end
	schedulePump(now)
end

local function enqueue(sound, priority)
	local now = GetTime()
	if priority >= URGENT or now >= busyUntil then
		play(sound, now)
		return
	end
	local index = #queue + 1
	while index > 1 and queue[index - 1].priority < priority do
		index = index - 1
	end
	if index > MAX_QUEUE then
		return
	end
	tinsert(queue, index, { sound = sound, priority = priority, time = now })
	queue[MAX_QUEUE + 1] = nil
	schedulePump(now)
end

local function isEnabled(spell)
	local value = config().Spells[spell.key]
	if value == nil then
		value = not spell.off
	end
	return value and (not spell.arena or zoneState() == "arena")
end

local function isHostile(flags)
	return bit_band(flags, COMBATLOG_OBJECT_CONTROL_PLAYER) ~= 0
		and bit_band(flags, COMBATLOG_OBJECT_REACTION_HOSTILE) ~= 0
end

local function findUnit(units, guid)
	for i = 1, #units do
		if UnitGUID(units[i]) == guid then
			return i
		end
	end
end

local function isPlayerGUID(guid)
	local kind = guid and tonumber(guid:sub(5, 5), 16)
	return kind ~= nil and kind % 8 == 0
end

local function classOf(guid)
	local _, class = GetPlayerInfoByGUID(guid)
	if class then
		return class
	end
	local index = findUnit(CASTERS, guid)
	if index then
		local _, unitClass = UnitClass(CASTERS[index])
		return unitClass
	end
end

local function isCastBy(spell, guid)
	if not spell.casterClass or not isPlayerGUID(guid) then
		return true
	end
	return classOf(guid) == spell.casterClass
end

local function isWatched(guid)
	return zoneState() == "arena"
		or not config().TargetOnly
		or guid == UnitGUID("target")
		or guid == UnitGUID("focus")
end

local function alert(sound, priority, guid)
	local id = sound .. guid
	local now = GetTime()
	local last = recent[id]
	if last and now - last < REPEAT_TIME then
		return
	end
	recent[id] = now
	enqueue(sound, priority)
end

local function onCastStart(spell, sourceGUID)
	local index = not spell.area and findUnit(CASTERS, sourceGUID)
	local targetsYou = index and UnitIsUnit(CASTER_TARGETS[index], "player")
	if targetsYou or isWatched(sourceGUID) then
		alert(spell.sound, targetsYou and config().UrgentWhenTargeted and URGENT or spell.priority, sourceGUID)
	end
end

local function onControl(spell, sourceGUID, destGUID)
	if destGUID == UnitGUID("player") then
		if config().ControlOnYou then
			alert(spell.youSound, spell.priority, sourceGUID)
		end
	elseif findUnit(PARTY, destGUID) then
		alert(spell.sound, spell.priority, sourceGUID)
	end
end

local function castSound(spell, sourceGUID)
	if spell.class then
		local _, class = GetPlayerInfoByGUID(sourceGUID)
		local suffix = class and CLASS_SOUNDS[class]
		if suffix then
			return spell.sound .. suffix
		end
	end
	return spell.sound
end

local function onCombatLog(subevent, sourceGUID, sourceFlags, destGUID, destFlags, spellId, spellName)
	local spell
	if subevent == "SPELL_CAST_START" then
		spell = START[spellId]
		if spell and isEnabled(spell) and isHostile(sourceFlags) and isCastBy(spell, sourceGUID) then
			onCastStart(spell, sourceGUID)
		end
	elseif subevent == "SPELL_CAST_SUCCESS" then
		spell = SUCCESS[spellId]
		if
			spell
			and isEnabled(spell)
			and isHostile(sourceFlags)
			and isWatched(sourceGUID)
			and isCastBy(spell, sourceGUID)
		then
			alert(castSound(spell, sourceGUID), spell.priority, sourceGUID)
		end
	elseif subevent == "SPELL_AURA_APPLIED" then
		spell = AURA[spellId] or AURA_NAMES[spellName]
		if spell then
			if isEnabled(spell) and isHostile(destFlags) and isWatched(destGUID) and isCastBy(spell, sourceGUID) then
				alert(spell.sound, spell.priority, sourceGUID)
			end
			return
		end
		spell = CONTROL[spellId] or destGUID == UnitGUID("player") and CONTROL_ON_YOU[spellId]
		if spell and isEnabled(spell) and isHostile(sourceFlags) and isCastBy(spell, sourceGUID) then
			onControl(spell, sourceGUID, destGUID)
		end
	elseif subevent == "SPELL_AURA_REMOVED" then
		spell = AURA[spellId]
		if spell then
			if
				spell.downSound
				and config().DefensiveEnd
				and isEnabled(spell)
				and isHostile(destFlags)
				and isWatched(destGUID)
				and isCastBy(spell, sourceGUID)
			then
				alert(spell.downSound, spell.priority, destGUID)
			end
			return
		end
		spell = MY_CONTROL[spellId]
		if spell and config().ControlEnd and sourceGUID == UnitGUID("player") and isHostile(destFlags) then
			alert(spell.downSound, spell.priority, UnitGUID("player"))
		end
	elseif subevent == "SPELL_INTERRUPT" then
		if config().Interrupted and destGUID == UnitGUID("player") and isHostile(sourceFlags) then
			alert("interrupted", URGENT, sourceGUID)
		end
	end
end

local function onUnitSpell(unit, spellName)
	local spell = CAST_NAMES[spellName]
	if spell and isEnabled(spell) and UnitIsPlayer(unit) and UnitIsEnemy("player", unit) then
		local guid = UnitGUID(unit)
		if isWatched(guid) and isCastBy(spell, guid) then
			alert(spell.sound, spell.priority, guid)
		end
	end
end

local function reset()
	wipe(queue)
	wipe(recent)
end

local events = CreateFrame("Frame")
events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, ...)
	if not C.SpellAlerts.Enable then
		return
	end
	if event == "COMBAT_LOG_EVENT_UNFILTERED" then
		local _, subevent, sourceGUID, _, sourceFlags, destGUID, _, destFlags, spellId, spellName = ...
		if not zoneEnabled(zoneState()) then
			return
		end
		onCombatLog(subevent, sourceGUID, sourceFlags, destGUID, destFlags, spellId, spellName)
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		local unit, spellName = ...
		if zoneEnabled(zoneState()) then
			onUnitSpell(unit, spellName)
		end
	else
		reset()
	end
end)

function K.SpellAlerts_Test()
	reset()
	enqueue("polymorphYou", URGENT)
	enqueue("trinket", 2)
	enqueue("divineShield", 1)
end

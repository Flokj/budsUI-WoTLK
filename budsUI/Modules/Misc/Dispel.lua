local Engine = select(2, ...)
local K, C, L, _ = Engine:unpack()

-- On-screen dispel/interrupt feed ported from Purgeatory (screen output only).

local CreateFrame, UIParent = CreateFrame, UIParent
local GetTime = GetTime
local GetSpellInfo = GetSpellInfo
local UnitGUID, UnitName = UnitGUID, UnitName
local band = bit.band
local floor, max, min = math.floor, math.max, math.min
local tinsert, tremove, wipe = table.insert, table.remove, wipe

local MINE = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x00000001
local EVENTS = {
	SPELL_DISPEL = true,
	SPELL_STOLEN = true,
	SPELL_DISPEL_FAILED = true,
	SPELL_INTERRUPT = true,
}
local FADE_TIME = 0.5
local TEST_INTERVAL = 0.5

local initialized = false
local holder, rows = nil, {}
local entries = {}
local testActive = false
local testAccum = 0
local updateRunning = false
local width, fontSize, duration, maxLines, showIcon, iconSize, iconSide, iconGap, lineSpacing
local showDispels, showFailed, showInterrupts

local function Enabled()
	return C.Dispel and C.Dispel.Enable == true
end

local function Clamp(value, lo, hi, fallback)
	value = tonumber(value) or fallback
	if value < lo then return lo end
	if value > hi then return hi end
	return value
end

local function Color(value, default)
	if type(value) == "table" then
		return value[1] or default[1], value[2] or default[2], value[3] or default[3]
	end
	return default[1], default[2], default[3]
end

local function ReadConfig()
	local cfg = C.Dispel or {}
	width = Clamp(cfg.Width, 120, 800, 170)
	fontSize = Clamp(cfg.FontSize, 8, 32, 18)
	duration = Clamp(cfg.Duration, 0.5, 10, 2)
	maxLines = floor(Clamp(cfg.MaxLines, 1, 5, 3))
	showIcon = cfg.ShowIcon ~= false
	iconSize = floor(Clamp(cfg.IconSize, 8, 64, 26))
	iconSide = cfg.IconSide == "right" and "right" or "left"
	iconGap = floor(Clamp(cfg.IconGap, 0, 40, 4))
	lineSpacing = floor(Clamp(cfg.LineSpacing, 0, 40, 4))
	showDispels = cfg.ShowDispels ~= false
	showFailed = cfg.ShowFailed == true
	showInterrupts = cfg.ShowInterrupts == true
end

local function RowHeight()
	return max(fontSize, (showIcon and iconSize) or 0) + lineSpacing
end

local function HolderHeight()
	return RowHeight() * maxLines
end

local function StripServer(text)
	if not text then return "" end
	return (text:gsub("%-.*$", ""))
end

local function FormatMessage(pattern, spellName, usedSpellName, targetName)
	local msg = string.gsub(pattern or "", "%*spell", function() return spellName or "" end)
	msg = string.gsub(msg, "%*used", function() return usedSpellName or "" end)
	msg = string.gsub(msg, "%*target", function() return StripServer(targetName) end)
	msg = string.gsub(msg, "%(%s*%)", "")
	msg = string.gsub(msg, "^%s+", "")
	msg = string.gsub(msg, "%s+$", "")
	return msg
end

local function EntryColor(kind)
	if kind == "fail" then
		return Color(C.Dispel and C.Dispel.FailColor, { 1, 0.35, 0.35 })
	elseif kind == "interrupt" then
		return Color(C.Dispel and C.Dispel.InterruptColor, { 1, 0.82, 0 })
	end
	return Color(C.Dispel and C.Dispel.DispelColor, { 1, 1, 1 })
end

local function FadeAlpha(entry, now)
	if not entry.expires then return 1 end
	local remain = entry.expires - now
	local fade = min(FADE_TIME, duration * 0.5)
	if fade <= 0 then return remain > 0 and 1 or 0 end
	if remain >= fade then return 1 end
	if remain <= 0 then return 0 end
	return remain / fade
end

local function EnsureRows(count)
	for i = #rows + 1, count do
		local row = holder:CreateFontString(nil, "OVERLAY")
		row:SetJustifyH("LEFT")
		row:SetShadowColor(0, 0, 0)
		row:SetShadowOffset(1, -1)
		local icon = holder:CreateTexture(nil, "OVERLAY")
		icon:Hide()
		row.icon = icon
		rows[i] = row
	end
end

local Render

local function EnsureUpdate()
	if updateRunning or not holder then return end
	updateRunning = true
	holder:SetScript("OnUpdate", function(_, elapsed)
		if testActive then
			testAccum = testAccum + elapsed
			if testAccum >= TEST_INTERVAL then
				testAccum = 0
				Render()
			end
			return
		end
		if #entries == 0 then
			holder:SetScript("OnUpdate", nil)
			updateRunning = false
			return
		end
		local now = GetTime()
		local removed = false
		for i = #entries, 1, -1 do
			local entry = entries[i]
			if entry.expires and now >= entry.expires then
				tremove(entries, i)
				removed = true
			end
		end
		if removed then
			Render()
		else
			for i = 1, maxLines do
				local row = rows[i]
				local entry = entries[i]
				if row and entry then
					local alpha = FadeAlpha(entry, now)
					row:SetAlpha(alpha)
					if row.icon then row.icon:SetAlpha(alpha) end
				end
			end
		end
		if #entries == 0 then
			holder:SetScript("OnUpdate", nil)
			updateRunning = false
		end
	end)
end

Render = function()
	if not holder then return end
	ReadConfig()
	EnsureRows(maxLines)
	local now = GetTime()
	local rowHeight = RowHeight()
	for i = 1, #rows do
		local row = rows[i]
		local icon = row.icon
		local entry = entries[i]
		if i <= maxLines and entry then
			local r, g, b = EntryColor(entry.kind)
			row:SetText(entry.text)
			row:SetTextColor(r, g, b)
			local alpha = FadeAlpha(entry, now)
			row:SetAlpha(alpha)
			local showI = showIcon and entry.icon
			local iw = showI and iconSize or 0
			local gap = showI and iconGap or 0
			local textWidth = row.GetStringWidth and row:GetStringWidth() or 0
			local total = textWidth + (showI and (iw + gap) or 0)
			local startX = (width - total) / 2
			local textX = startX + ((showI and iconSide == "left") and (iw + gap) or 0)
			local y = -((i - 1) * rowHeight + rowHeight / 2)
			row:ClearAllPoints()
			row:SetPoint("LEFT", holder, "TOPLEFT", textX, y)
			row:Show()
			if showI then
				icon:SetTexture(entry.icon)
				icon:SetSize(iw, iw)
				icon:ClearAllPoints()
				if iconSide == "right" then
					icon:SetPoint("LEFT", row, "RIGHT", gap, 0)
				else
					icon:SetPoint("RIGHT", row, "LEFT", -gap, 0)
				end
				icon:SetAlpha(alpha)
				icon:Show()
			else
				icon:Hide()
			end
		else
			row:SetText("")
			row:Hide()
			icon:Hide()
		end
	end
end

local function PushEntry(kind, spellId, spellName, usedSpellName, targetName, persistent)
	if not C.Dispel or C.Dispel.Enable ~= true then return end
	local pattern
	if kind == "fail" then
		pattern = L_DISPEL_FAILED or "FAILED *spell (*target)"
	elseif kind == "interrupt" then
		pattern = L_DISPEL_INTERRUPTED or "Interrupted *spell (*target)"
	else
		pattern = L_DISPEL_REMOVED or "Removed *spell (*target)"
	end
	local icon
	if spellId and GetSpellInfo then
		local _, _, tex = GetSpellInfo(spellId)
		icon = tex
	end
	local text = FormatMessage(pattern, spellName, usedSpellName, targetName)
	tinsert(entries, 1, {
		kind = kind,
		text = text,
		icon = icon,
		expires = persistent and nil or (GetTime() + duration),
	})
	while #entries > maxLines do
		tremove(entries)
	end
	holder:Show()
	EnsureUpdate()
	Render()
end

local TestSpell = 118
local TestUsed = 2139

local function FillTestData()
	wipe(entries)
	local spellName = (GetSpellInfo and select(1, GetSpellInfo(TestSpell))) or "Polymorph"
	local usedName = (GetSpellInfo and select(1, GetSpellInfo(TestUsed))) or "Counterspell"
	local target = UnitName and UnitName("player") or "Player"
	local list = {
		{ "success", 1 },
		{ "fail", 1 },
		{ "interrupt", 1 },
	}
	for i = #list, 1, -1 do
		local kind = list[i][1]
		if (kind == "success" and showDispels) or (kind == "fail" and showFailed) or (kind == "interrupt" and showInterrupts) then
			local pattern
			if kind == "fail" then
				pattern = L_DISPEL_FAILED or "FAILED *spell (*target)"
			elseif kind == "interrupt" then
				pattern = L_DISPEL_INTERRUPTED or "Interrupted *spell (*target)"
			else
				pattern = L_DISPEL_REMOVED or "Removed *spell (*target)"
			end
			local icon = GetSpellInfo and select(3, GetSpellInfo(TestSpell)) or nil
			tinsert(entries, 1, {
				kind = kind,
				text = FormatMessage(pattern, spellName, usedName, target),
				icon = icon,
			})
		end
	end
	Render()
end

local function StopTestMode()
	if not testActive then return end
	testActive = false
	testAccum = 0
	wipe(entries)
	if holder then
		holder:SetScript("OnUpdate", nil)
		updateRunning = false
		Render()
	end
end

local function StartTestMode()
	if not Enabled() or not initialized then return end
	testActive = true
	testAccum = 0
	holder:Show()
	FillTestData()
	EnsureUpdate()
end

function K.Dispel_ToggleTest(force)
	if not initialized then return end
	if force == false or (testActive and force ~= true) then
		StopTestMode()
		if K.Print then K.Print(L_DISPEL_TEST_OFF or "Dispel display test: off") end
	else
		StartTestMode()
		if K.Print then K.Print(L_DISPEL_TEST_ON or "Dispel display test: on") end
	end
end

local function ApplyLayout()
	if not holder then return end
	holder:SetSize(width, HolderHeight())
	if holder.budsUI_Mover then
		holder.budsUI_Mover:SetSize(width, HolderHeight())
	end
	EnsureRows(maxLines)
	for i = 1, #rows do
		rows[i]:SetFont(C.Media.Font, fontSize, C.Media.Font_Style)
	end
	Render()
end

local function Dispel_Init()
	if initialized then return end
	ReadConfig()
	initialized = true
	holder = CreateFrame("Frame", "budsUIDispelDisplay", UIParent)
	holder.rows = rows
	holder:SetSize(width, HolderHeight())
	holder:SetFrameStrata("HIGH")
	holder:EnableMouse(false)
	EnsureRows(maxLines)
	ApplyLayout()
	K.CreateMover(holder, "Dispel", L_DISPEL_MOVER or "Dispel display",
		{ "TOP", UIParent, "TOP", 0, -360 }, width, HolderHeight())
	holder:Hide()
end

function K.Dispel_ApplyConfig()
	if not initialized then
		if Enabled() then
			Dispel_Init()
		else
			return
		end
	end
	ReadConfig()
	ApplyLayout()
	if Enabled() then
		holder:Show()
		if testActive then
			FillTestData()
		end
	else
		StopTestMode()
		wipe(entries)
		Render()
		holder:Hide()
	end
	Render()
end

local function AddEvent(kind, spellId, spellName, usedSpellName, targetName)
	if kind == "success" and not showDispels then return end
	if kind == "fail" and not showFailed then return end
	if kind == "interrupt" and not showInterrupts then return end
	PushEntry(kind, spellId, spellName, usedSpellName, targetName, false)
end

local events = CreateFrame("Frame")
events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
events:SetScript("OnEvent", function(_, _, ...)
	if not Enabled() or testActive or not initialized then return end
	local timestamp, subevent, third = ...
	if not EVENTS[subevent] then return end
	local sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellID, spellName, spellSchool, extraSpellID, extraSpellName
	if type(third) == "boolean" then
		sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellID, spellName, spellSchool, extraSpellID, extraSpellName = select(4, ...)
	else
		sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellID, spellName, spellSchool, extraSpellID, extraSpellName = third, select(4, ...)
	end
	local playerGUID = UnitGUID and UnitGUID("player")
	local petGUID = UnitGUID and UnitGUID("pet")
	if sourceGUID ~= playerGUID and sourceGUID ~= petGUID and band(sourceFlags or 0, MINE) == 0 then
		return
	end
	local affectedID = extraSpellID or spellID
	local affectedName = extraSpellName
	if (not affectedName or affectedName == "") and affectedID and GetSpellInfo then
		affectedName = select(1, GetSpellInfo(affectedID))
	end
	if subevent == "SPELL_INTERRUPT" then
		AddEvent("interrupt", affectedID, affectedName, spellName, destName)
	elseif subevent == "SPELL_DISPEL_FAILED" then
		AddEvent("fail", affectedID, affectedName, spellName, destName)
	else
		AddEvent("success", affectedID, affectedName, spellName, destName)
	end
end)

if K.RegisterConfigLive then
	K.RegisterConfigLive("Dispel", function()
		if Enabled() then
			K.Dispel_ApplyConfig()
		elseif initialized then
			K.Dispel_ApplyConfig()
		end
	end)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	if Enabled() then
		Dispel_Init()
		K.Dispel_ApplyConfig()
	end
end)

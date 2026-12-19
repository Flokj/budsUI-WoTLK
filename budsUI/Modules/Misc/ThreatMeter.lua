local Engine = select(2, ...)
local K, C, L, _ = Engine:unpack()

-- budsUI Threat Meter (ported from Threath): top threat holders on your attackable
-- target, budsUI panel look + mover; runs on PLAYER_LOGIN so Core (Movers/Border) is loaded.

local tinsert, wipe = table.insert, wipe
local select, pairs = select, pairs
local CreateFrame, UIParent = CreateFrame, UIParent
local UnitExists, UnitIsDead, UnitIsPlayer = UnitExists, UnitIsDead, UnitIsPlayer
local UnitCanAttack, UnitName, UnitGUID, UnitClass = UnitCanAttack, UnitName, UnitGUID, UnitClass
local UnitDetailedThreatSituation = UnitDetailedThreatSituation
local GetNumRaidMembers, GetNumPartyMembers = GetNumRaidMembers, GetNumPartyMembers
local GetTime = GetTime

local PET_COLOR = { r = 0, g = 0.7, b = 0 }
local ICON_GAP = 2
local threatInitialized = false

local function Threat_Init()
	if threatInitialized then return end
	threatInitialized = true
	local width, height, spacing, maxBars, fontSize
	local function HolderWidth()
		return width + height + ICON_GAP
	end
	local function ReadThreatConfig()
		width = C.ThreatMeter.Width or 220
		height = C.ThreatMeter.Height or 20
		spacing = C.ThreatMeter.Spacing or 4
		maxBars = C.ThreatMeter.MaxBars or 4
		fontSize = C.ThreatMeter.FontSize or 12
	end
	ReadThreatConfig()

	-- ===== HOLDER (anchored to the budsUI mover) =====

	local holder = CreateFrame("Frame", "budsUIThreatMeter", UIParent)
	holder:SetSize(HolderWidth(), (height + spacing) * maxBars)
	holder:SetClampedToScreen(true)

	K.CreateMover(holder, "ThreatMeter", "Threat Meter",
		{ "TOPLEFT", UIParent, "BOTTOMRIGHT", -565, 113 },
		HolderWidth(), (height + spacing) * maxBars)

	-- ===== DATA =====

	local bars, tList, barList = {}, {}, {}
	local targeted = false
	local lastThreat = 0

	local function Truncate(value)
		if value >= 1e6 then
			return string.format("%.2fm", value / 1e6)
		elseif value >= 1e4 then
			return string.format("%.1fk", value / 1e3)
		else
			return string.format("%.0f", value)
		end
	end

	local function AddUnit(unit)
		local threatpct, _, threatval = select(3, UnitDetailedThreatSituation(unit, "target"))
		if not threatval then return end

		-- 3.3.5 returns threat as signed 32-bit, fix the overflow
		if threatval < 0 then
			threatval = threatval + 410065408
		end

		local guid = UnitGUID(unit)
		if not guid then return end

		if not tList[guid] then
			tinsert(barList, guid)
			tList[guid] = {
				name = UnitName(unit),
				class = UnitIsPlayer(unit) and select(2, UnitClass(unit)) or "PET",
			}
		end

		tList[guid].unit = unit
		tList[guid].pct = threatpct or 0
		tList[guid].val = threatval or 0
	end

	local function CheckUnit(unit)
		if UnitExists(unit) then
			AddUnit(unit)
			if UnitExists(unit .. "pet") then
				AddUnit(unit .. "pet")
			end
		end
	end

	-- ===== BAR CREATION (budsUI style: backdrop + border) =====

	local function CreateBar(index)
		local row = CreateFrame("Frame", nil, holder)
		row:SetSize(HolderWidth(), height)
		row:SetBackdrop(K.Backdrop)
		K.CreateBorder(row)
		row:SetBackdropColor(unpack(C.Media.Backdrop_Color))
		row:SetBackdropBorderColor(unpack(C.Media.Border_Color))
		row:EnableMouse(false)

		local icon = row:CreateTexture(nil, "OVERLAY")
		icon:SetSize(height, height)
		icon:SetPoint("LEFT", row, "LEFT", 0, 0)
		icon:SetTexCoord(0, 1, 0, 1)
		icon:Hide()
		row.icon = icon

		local bar = CreateFrame("StatusBar", nil, row)
		bar:SetSize(width, height)
		bar:SetPoint("LEFT", row, "LEFT", height + ICON_GAP, 0)
		bar:SetStatusBarTexture(C.Media.Texture)
		bar:SetMinMaxValues(0, 100)
		bar:EnableMouse(false)

		bar.left = bar:CreateFontString(nil, "OVERLAY")
		bar.left:SetFont(C.Media.Font, fontSize, C.Media.Font_Style)
		bar.left:SetPoint("LEFT", 2, 0)
		bar.left:SetJustifyH("LEFT")
		bar.left:SetShadowColor(0, 0, 0)
		bar.left:SetShadowOffset(1, -1)

		bar.right = bar:CreateFontString(nil, "OVERLAY")
		bar.right:SetFont(C.Media.Font, fontSize, C.Media.Font_Style)
		bar.right:SetPoint("RIGHT", -2, 0)
		bar.right:SetJustifyH("RIGHT")
		bar.right:SetShadowColor(0, 0, 0)
		bar.right:SetShadowOffset(1, -1)

		row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(height + spacing) * (index - 1))
		row.bar = bar
		row.left = bar.left
		row.right = bar.right
		row:Hide()

		return row
	end

	-- ===== UPDATES =====

	local function SortMethod(a, b)
		local ta, tb = tList[a], tList[b]
		if not ta then return false end
		if not tb then return true end
		return tb.pct < ta.pct
	end

	local function UpdateBars()
		for _, v in pairs(bars) do
			v:Hide()
		end
		if C.ThreatMeter.Enable ~= true then return end

		table.sort(barList, SortMethod)

		if #barList == 0 then return end

		local maxThreat = tList[barList[1]]
		if not maxThreat then return end

		for i = 1, #barList do
			local cur = tList[barList[i]]
			if i > maxBars or not cur or cur.pct == 0 then break end

			if not bars[i] then
				bars[i] = CreateBar(i)
			end

			local value = 0
			if maxThreat.pct and maxThreat.pct > 0 then
				value = 100 * cur.pct / maxThreat.pct
			end
			bars[i].bar:SetValue(value)

			-- Empty part of the bar: dark class color on the backdrop
			-- (a separate tint texture mislayers on 3.3.5 and shows white).
			local spec = cur.spec
			local UnitFrames = Engine.UnitFrames
			if not spec and cur.unit and UnitFrames and UnitFrames.GetSpec then
				spec = UnitFrames.GetSpec(cur.unit)
			end
			if bars[i].icon then
				if K.ClassIcons and K.ClassIcons.SetClassTexture
					and K.ClassIcons.SetClassTexture(bars[i].icon, cur.class, spec) then
					bars[i].icon:Show()
				else
					bars[i].icon:Hide()
				end
			end

			local color = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[cur.class] or (cur.class == "PET" and PET_COLOR)
			if color then
				bars[i].bar:SetStatusBarColor(color.r, color.g, color.b)
				bars[i]:SetBackdropColor(color.r * 0.22, color.g * 0.22, color.b * 0.22, 0.9)
			else
				bars[i]:SetBackdropColor(unpack(C.Media.Backdrop_Color))
			end

			bars[i].left:SetText(cur.name)
			bars[i].right:SetText(string.format("%s (%d%%)", Truncate(cur.val / 100), cur.pct))
			bars[i]:Show()
		end
	end

	local testActive = false

	local function UpdateThreat()
		if testActive or C.ThreatMeter.Enable ~= true or not targeted then return end

		-- Threat events burst once per AoE/DoT tick on every enemy; one raid
		-- scan per burst is enough for a display meter (fixes mass-DoT freezes)
		local now = GetTime()
		if now - lastThreat < 0.2 then return end
		lastThreat = now

		wipe(tList)
		wipe(barList)
		if GetNumRaidMembers() > 0 then
			for i = 1, GetNumRaidMembers() do
				CheckUnit("raid" .. i)
			end
		elseif GetNumPartyMembers() > 0 then
			for i = 1, GetNumPartyMembers() do
				CheckUnit("party" .. i)
			end
		end

		CheckUnit("targettarget")
		CheckUnit("player")

		UpdateBars()
	end

	local function Reset()
		wipe(tList)
		wipe(barList)
		lastThreat = 0
		UpdateBars()
	end

	local testAccum, testPhase = 0, 0
	local TEST_ROSTER = {
		{ name = "Healer", class = "PRIEST" },
		{ name = "Mage", class = "MAGE", spec = 2 },
		{ name = "Tank", class = "WARRIOR", spec = 1 },
		{ name = "Shaman", class = "SHAMAN", spec = 3 },
	}

	local function FillTestData()
		wipe(tList)
		wipe(barList)
		local name, class = UnitName("player"), select(2, UnitClass("player"))
		local ownSpec
		local UnitFrames = Engine.UnitFrames
		if UnitFrames and UnitFrames.GetSpec then
			ownSpec = UnitFrames.GetSpec("player")
		end
		local roster = { { name = name or "Player", class = class or "WARRIOR", spec = ownSpec } }
		for i = 1, #TEST_ROSTER do
			roster[#roster + 1] = TEST_ROSTER[i]
		end
		for i = 1, maxBars do
			local template = roster[(i - 1) % #roster + 1]
			local base = maxBars - i + 1
			local pct = base * 20 - (testPhase % 4) * (i % 2 == 1 and 2 or 0)
			if pct < 1 then pct = 1 end
			tList[i] = {
				name = template.name,
				class = template.class,
				spec = template.spec,
				pct = pct,
				val = base * 12000 + ((testPhase * 3571 + i * 977) % 4000),
			}
			barList[#barList + 1] = i
		end
		UpdateBars()
	end

	local function TestOnUpdate(_, elapsed)
		testAccum = testAccum + elapsed
		if testAccum < 0.35 then return end
		testAccum = 0
		testPhase = testPhase + 1
		if C.ThreatMeter.Enable == true then FillTestData() end
	end

	local function StopTestMode()
		if not testActive then return end
		testActive = false
		holder:SetScript("OnUpdate", nil)
		testAccum = 0
		Reset()
		if C.ThreatMeter.Enable == true then UpdateThreat() end
	end

	local function StartTestMode()
		if C.ThreatMeter.Enable ~= true then return end
		testActive = true
		testAccum, testPhase = 0, 0
		holder:Show()
		FillTestData()
		holder:SetScript("OnUpdate", TestOnUpdate)
	end

	K.ThreatMeter_ToggleTest = function(force)
		if not threatInitialized then return end
		if force == false or (testActive and force ~= true) then
			StopTestMode()
			if K.Print then K.Print(L_THREATMETER_TEST_OFF or "Threat meter test: off") end
		else
			StartTestMode()
			if K.Print then K.Print(L_THREATMETER_TEST_ON or "Threat meter test: on") end
		end
	end

	local UnitFrames = Engine.UnitFrames
	if UnitFrames and UnitFrames.RegisterSpecListener then
		UnitFrames.RegisterSpecListener(function(guid)
			if not threatInitialized or testActive or C.ThreatMeter.Enable ~= true then return end
			local cur = tList[guid]
			if cur and cur.unit then UpdateBars() end
		end)
	end

	function K.ThreatMeter_ApplyConfig()
		ReadThreatConfig()
		holder:SetSize(HolderWidth(), (height + spacing) * maxBars)
		if holder.budsUI_Mover then
			holder.budsUI_Mover:SetSize(HolderWidth(), (height + spacing) * maxBars)
		end
		for i, row in pairs(bars) do
			row:SetSize(HolderWidth(), height)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(height + spacing) * (i - 1))
			if row.bar then row.bar:SetSize(width, height) end
			if row.icon then row.icon:SetSize(height, height) end
			row.left:SetFont(C.Media.Font, fontSize, C.Media.Font_Style)
			row.right:SetFont(C.Media.Font, fontSize, C.Media.Font_Style)
		end
		if C.ThreatMeter.Enable == true then
			holder:Show()
			if testActive then
				FillTestData()
			else
				Reset()
				UpdateThreat()
			end
		else
			StopTestMode()
			holder:Hide()
			Reset()
		end
	end

	-- ===== EVENTS =====

	local addon = CreateFrame("Frame")
	local function RefreshTarget()
		targeted = UnitExists("target") and not UnitIsDead("target")
			and not UnitIsPlayer("target") and UnitCanAttack("player", "target") and true or false
	end
	addon:SetScript("OnEvent", function(_, event, unit)
		if event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
			RefreshTarget()
			if not testActive then Reset() end
		elseif event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE" then
			UpdateThreat()
		elseif event == "UNIT_HEALTH" and unit == "target" then
			local was = targeted
			RefreshTarget()
			if was ~= targeted and not testActive then Reset() end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if not testActive then Reset() end
		end
	end)
	addon:RegisterEvent("PLAYER_TARGET_CHANGED")
	addon:RegisterEvent("PLAYER_ENTERING_WORLD")
	addon:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
	addon:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
	addon:RegisterEvent("UNIT_HEALTH")
	addon:RegisterEvent("PLAYER_REGEN_ENABLED")

	-- Preview: /bthreat fills the meter with fake data (KkthnxUI /kkthreat)
	SlashCmdList["BUDS_THREAT"] = function()
		if C.ThreatMeter.Enable ~= true then return end
		if K.ThreatMeter_ToggleTest then
			K.ThreatMeter_ToggleTest()
		end
	end
	SLASH_BUDS_THREAT1 = "/bthreat"

end

if K.RegisterConfigLive then
	K.RegisterConfigLive("ThreatMeter", function()
		if C.ThreatMeter.Enable == true then
			Threat_Init()
			if K.ThreatMeter_ApplyConfig then K.ThreatMeter_ApplyConfig() end
		elseif threatInitialized and K.ThreatMeter_ApplyConfig then
			K.ThreatMeter_ApplyConfig()
		end
	end)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	if C.ThreatMeter.Enable == true then
		Threat_Init()
	end
end)

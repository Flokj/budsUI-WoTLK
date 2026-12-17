local K, C, L, _ = select(2, ...):unpack()

local function Init()
if C.Filger.Enable ~= true or IsAddOnLoaded("Stuf") or IsAddOnLoaded("PitBull4") or IsAddOnLoaded("ShadowedUnitFrames") or IsAddOnLoaded("XPerl") then return end

local _G = _G
local pairs = pairs
local unpack = unpack
local format = string.format
local time = time
local print = print
local UnitDebuff, UnitBuff, UnitAura = UnitDebuff, UnitBuff, UnitAura
local UnitCanAttack = UnitCanAttack
local GetParent = GetParent
local GetItemInfo = GetItemInfo
local GetSpellInfo = GetSpellInfo
local GetInventoryItemLink = GetInventoryItemLink
local GetSpellCooldown = GetSpellCooldown

local P_BUFF_ICON_Anchor = K.Frames.P_BUFF_ICON_Anchor
local P_PROC_ICON_Anchor = K.Frames.P_PROC_ICON_Anchor
local SPECIAL_P_BUFF_ICON_Anchor = K.Frames.SPECIAL_P_BUFF_ICON_Anchor
local T_DEBUFF_ICON_Anchor = K.Frames.T_DEBUFF_ICON_Anchor
local T_BUFF_Anchor = K.Frames.T_BUFF_Anchor
local PVE_PVP_DEBUFF_Anchor = K.Frames.PVE_PVP_DEBUFF_Anchor
local PVE_PVP_CC_Anchor = K.Frames.PVE_PVP_CC_Anchor
local COOLDOWN_Anchor = K.Frames.COOLDOWN_Anchor
local T_DE_BUFF_BAR_Anchor = K.Frames.T_DE_BUFF_BAR_Anchor

P_BUFF_ICON_Anchor:SetPoint(unpack(C.Position.Filger.PlayerBuffIcon))
P_BUFF_ICON_Anchor:SetSize(C.Filger.BuffsSize, C.Filger.BuffsSize)

P_PROC_ICON_Anchor:SetPoint(unpack(C.Position.Filger.PlayerProcIcon))
P_PROC_ICON_Anchor:SetSize(C.Filger.BuffsSize, C.Filger.BuffsSize)

SPECIAL_P_BUFF_ICON_Anchor:SetPoint(unpack(C.Position.Filger.SpecialProcIcon))
SPECIAL_P_BUFF_ICON_Anchor:SetSize(C.Filger.BuffsSize, C.Filger.BuffsSize)

T_DEBUFF_ICON_Anchor:SetPoint(unpack(C.Position.Filger.TargetDebuffIcon))
T_DEBUFF_ICON_Anchor:SetSize(C.Filger.BuffsSize, C.Filger.BuffsSize)

T_BUFF_Anchor:SetPoint(unpack(C.Position.Filger.TargetBuffIcon))
T_BUFF_Anchor:SetSize(C.Filger.PvPSize, C.Filger.PvPSize)

PVE_PVP_DEBUFF_Anchor:SetPoint(unpack(C.Position.Filger.PvEDebuff))
PVE_PVP_DEBUFF_Anchor:SetSize(C.Filger.PvPSize, C.Filger.PvPSize)

PVE_PVP_CC_Anchor:SetPoint(unpack(C.Position.Filger.PvECC))
PVE_PVP_CC_Anchor:SetSize(221, 25)

COOLDOWN_Anchor:SetPoint(unpack(C.Position.Filger.Cooldown))
COOLDOWN_Anchor:SetSize(C.Filger.CooldownSize, C.Filger.CooldownSize)

T_DE_BUFF_BAR_Anchor:SetPoint(unpack(C.Position.Filger.TargetBar))
T_DE_BUFF_BAR_Anchor:SetSize(C.Filger.BuffsSize, C.Filger.BuffsSize)

-- Filger(by Nils Ruesch, editors Affli/SinaC/Ildyria)
local Filger = {}
local MyUnits = {player = true, vehicle = true, pet = true}

local MAX_AURAS = 255
local auraPool = {}

local function IsMyUnit(unitCaster)
	if unitCaster == nil or unitCaster == "" then return false end
	if MyUnits[unitCaster] or unitCaster == K.Name then return true end
	return UnitIsUnit(unitCaster, "player") or UnitIsUnit(unitCaster, "vehicle") or UnitIsUnit(unitCaster, "pet")
end

local function IsPreferredCaster(unitCaster, wantCaster)
	if IsMyUnit(unitCaster) then return true end
	if not unitCaster or wantCaster == nil or wantCaster == "all" or wantCaster == 1 then return false end
	return unitCaster == wantCaster
end

local function CasterMatches(unitID, unitCaster, wantCaster)
	if wantCaster == "all" then return true end
	if IsMyUnit(unitCaster) then return true end
	if unitCaster == nil or unitCaster == "" then
		return wantCaster == nil or not UnitCanAttack("player", unitID)
	end
	if wantCaster == nil or wantCaster == 1 then return false end
	return unitCaster == wantCaster
end

local function GetAuraList(unitID, isBuff, playerOnly)
	local cache = auraPool[unitID]
	if not cache then
		cache = {}
		auraPool[unitID] = cache
	end
	local filter = (isBuff and "HELPFUL" or "HARMFUL") .. (playerOnly and "|PLAYER" or "")
	local list = cache[filter]
	if list then return list end
	list = {}
	cache[filter] = list
	local used = 0
	for i = 1, MAX_AURAS do
		local name, rank, icon, count, debuffType, duration, expirationTime, unitCaster, isStealable, shouldConsolidate, spellID = UnitAura(unitID, i, filter)
		if not name then
			if not icon then break end
		else
			used = used + 1
			list[used] = {
				name = name, rank = rank, icon = icon, count = count, debuffType = debuffType,
				duration = duration, expirationTime = expirationTime, unitCaster = unitCaster,
				isStealable = isStealable, shouldConsolidate = shouldConsolidate, spellID = spellID,
			}
		end
	end
	return list
end

local function FindAura(unitID, isBuff, inSpellID, spn, absID, wantCaster)
	if wantCaster == "player" then
		local ownList = GetAuraList(unitID, isBuff, true)
		for i = 1, #ownList do
			local aura = ownList[i]
			if (inSpellID and aura.spellID == inSpellID) or (not absID and spn and aura.name == spn) then
				return aura
			end
		end
	end

	local list = GetAuraList(unitID, isBuff, false)
	local unknown, fallback
	for i = 1, #list do
		local aura = list[i]
		if (inSpellID and aura.spellID == inSpellID) or (not absID and spn and aura.name == spn) then
			if IsPreferredCaster(aura.unitCaster, wantCaster) then
				return aura
			elseif aura.unitCaster == nil or aura.unitCaster == "" then
				if unknown == nil or (aura.expirationTime or 0) > (unknown.expirationTime or 0) then
					unknown = aura
				end
			elseif fallback == nil or (aura.expirationTime or 0) > (fallback.expirationTime or 0) then
				fallback = aura
			end
		end
	end
	return unknown or fallback
end

local function ReturnAura(aura)
	if not aura then return nil end
	return aura.name, aura.rank, aura.icon, aura.count, aura.debuffType, aura.duration, aura.expirationTime, aura.unitCaster, aura.isStealable, aura.shouldConsolidate, aura.spellID
end

function Filger:UnitBuff(unitID, inSpellID, spn, absID, wantCaster)
	return ReturnAura(FindAura(unitID, true, inSpellID, spn, absID, wantCaster))
end

function Filger:UnitDebuff(unitID, inSpellID, spn, absID, wantCaster)
	return ReturnAura(FindAura(unitID, false, inSpellID, spn, absID, wantCaster))
end

function Filger:TooltipOnEnter()
	if self.spellID > 20 then
		local str = "spell:%s"
		GameTooltip:ClearLines()
		GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT", 0, 3)
		GameTooltip:SetHyperlink(format(str, self.spellID))
		GameTooltip:Show()
	end
end

function Filger:TooltipOnLeave()
	GameTooltip:Hide()
end

function Filger:UpdateCD()
	local time = self.value.start + self.value.duration - GetTime()

	if self:GetParent().Mode == "BAR" then
		self.statusbar:SetValue(time)
		if time <= 60 then
			self.time:SetFormattedText("%.1f", time)
		else
			self.time:SetFormattedText("%d:%.2d", time / 60, time % 60)
		end
	else
		if time < 0 then
			local frame = self:GetParent()
			frame.actives[self.activeIndex] = nil
			self:SetScript("OnUpdate", nil)
			Filger.DisplayActives(frame)
		end
	end
end

function Filger:DisplayActives()
	if not self.actives then return end
	if not self.bars then self.bars = {} end
	local id = self.Id
	local index = 1
	local previous = nil

	for _, _ in pairs(self.actives) do
		local bar = self.bars[index]
		if not bar then
			bar = CreateFrame("Frame", "FilgerAnchor"..id.."Frame"..index, self)
			bar:SetScale(1)
			bar:CreateBackdrop(2)

			if index == 1 then
				bar:SetPoint(unpack(self.Position))
			else
				if self.Direction == "UP" then
					bar:SetPoint("BOTTOM", previous, "TOP", 0, self.Interval)
				elseif self.Direction == "RIGHT" then
					bar:SetPoint("LEFT", previous, "RIGHT", self.Mode == "ICON" and self.Interval or (self.BarWidth + self.Interval + 7), 0)
				elseif self.Direction == "LEFT" then
					bar:SetPoint("RIGHT", previous, "LEFT", self.Mode == "ICON" and -self.Interval or -(self.BarWidth + self.Interval + 7), 0)
				else
					bar:SetPoint("TOP", previous, "BOTTOM", 0, -self.Interval)
				end
			end

			if bar.icon then
				bar.icon = _G[bar.icon:GetName()]
			else
				bar.icon = bar:CreateTexture("$parentIcon", "BORDER")
				bar.icon:SetPoint("TOPLEFT", 2, -2)
				bar.icon:SetPoint("BOTTOMRIGHT", -2, 2)
				bar.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
			end

			if self.Mode == "ICON" then
				bar:CreateBlizzShadow(5)
				if bar.cooldown then
					bar.cooldown = _G[bar.cooldown:GetName()]
				else
					bar.cooldown = CreateFrame("Cooldown", "$parentCD", bar, "CooldownFrameTemplate")
					bar.cooldown:SetInside()
					bar.cooldown:SetReverse(true)
					bar.cooldown:SetFrameLevel(2)
				end

				if bar.count then
					bar.count = _G[bar.count:GetName()]
				else
					bar.count = bar:CreateFontString("$parentCount", "OVERLAY")
					bar.count:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
					bar.count:SetPoint("BOTTOMRIGHT", 2, -2)
					bar.count:SetJustifyH("RIGHT")
				end
			else
				if bar.statusbar then
					bar.statusbar = _G[bar.statusbar:GetName()]
				else
					bar.statusbar = CreateFrame("StatusBar", "$parentStatusBar", bar)
					bar.statusbar:SetWidth(self.BarWidth)
					bar.statusbar:SetHeight(self.IconSize - 10)
					bar.statusbar:SetStatusBarTexture(C.Media.Texture)
					bar.statusbar:SetStatusBarColor(K.Color.r, K.Color.g, K.Color.b, 1)
					if self.IconSide == "LEFT" then
						bar.statusbar:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT", 5, 2)
					elseif self.IconSide == "RIGHT" then
						bar.statusbar:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", -5, 2)
					end
				end
				bar.statusbar:SetMinMaxValues(0, 1)
				bar.statusbar:SetValue(0)

				if bar.bg then
					bar.bg = _G[bar.bg:GetName()]
				else
					bar.bg = CreateFrame("Frame", "$parentBG", bar.statusbar)
					bar.bg:SetPoint("TOPLEFT", -2, 2)
					bar.bg:SetPoint("BOTTOMRIGHT", 2, -2)
					bar.bg:SetFrameStrata("BACKGROUND")
					bar.bg:CreateBackdrop(2)
				end

				if bar.background then
					bar.background = _G[bar.background:GetName()]
				else
					bar.background = bar.statusbar:CreateTexture(nil, "BACKGROUND")
					bar.background:SetAllPoints()
					bar.background:SetTexture(C.Media.Texture)
					bar.background:SetVertexColor(K.Color.r, K.Color.g, K.Color.b, 0.2)
				end

				if bar.time then
					bar.time = _G[bar.time:GetName()]
				else
					bar.time = bar.statusbar:CreateFontString("$parentTime", "OVERLAY")
					bar.time:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
					bar.time:SetPoint("RIGHT", bar.statusbar, 0, 0)
					bar.time:SetJustifyH("RIGHT")
				end

				if bar.count then
					bar.count = _G[bar.count:GetName()]
				else
					bar.count = bar:CreateFontString("$parentCount", "OVERLAY")
					bar.count:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
					bar.count:SetPoint("BOTTOMRIGHT", 2, -2)
					bar.count:SetJustifyH("RIGHT")
				end

				if bar.spellname then
					bar.spellname = _G[bar.spellname:GetName()]
				else
					bar.spellname = bar.statusbar:CreateFontString("$parentSpellName", "OVERLAY")
					bar.spellname:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
					bar.spellname:SetPoint("LEFT", bar.statusbar, 2, 0)
					bar.spellname:SetPoint("RIGHT", bar.time, "LEFT")
					bar.spellname:SetJustifyH("LEFT")
				end
			end
			bar.spellID = 0
			self.bars[index] = bar
		end
		previous = bar
		index = index + 1
	end

	local order = {}
	for n in pairs(self.actives) do
		order[#order + 1] = n
	end
	table.sort(order)

	local limit = (32 * 12)/self.IconSize

	index = 1

	for n = 1, #order do
		if index > limit then
			break
		end
		local activeIndex = order[n]
		local value = self.actives[activeIndex]
		local bar = self.bars[index]
		bar.spellName = value.spid and GetSpellInfo(value.spid)
		if self.Mode == "BAR" then
			bar.spellname:SetText(bar.spellName)
		end
		bar.icon:SetTexture(value.icon)
		if value.count and value.count > 1 then
			bar.count:SetText(value.count)
			bar.count:Show()
		else
			bar.count:Hide()
		end
		if value.duration and value.duration > 0 then
			if self.Mode == "ICON" then
				CooldownFrame_SetTimer(bar.cooldown, value.start, value.duration, 1)
				if value.data.filter == "CD" or value.data.filter == "ICD" then
					bar.value = value
					bar.activeIndex = activeIndex
					bar:SetScript("OnUpdate", Filger.UpdateCD)
				else
					bar:SetScript("OnUpdate", nil)
				end
				bar.cooldown:Show()
			else
				bar.statusbar:SetMinMaxValues(0, value.duration)
				bar.value = value
				bar.activeIndex = activeIndex
				bar:SetScript("OnUpdate", Filger.UpdateCD)
			end
		else
			if self.Mode == "ICON" then
				bar.cooldown:Hide()
			else
				bar.statusbar:SetMinMaxValues(0, 1)
				bar.statusbar:SetValue(1)
				bar.time:SetText("")
			end
			bar:SetScript("OnUpdate", nil)
		end
		bar.spellID = value.spid
		if C.Filger.ShowTooltip then
			bar:EnableMouse(true)
			bar:SetScript("OnEnter", Filger.TooltipOnEnter)
			bar:SetScript("OnLeave", Filger.TooltipOnLeave)
		else
			bar:EnableMouse(false)
			bar:SetScript("OnEnter", nil)
			bar:SetScript("OnLeave", nil)
		end
		bar:SetWidth(self.IconSize or 37)
		bar:SetHeight(self.IconSize or 37)
		bar:SetAlpha(value.data.opacity or 1)
		bar:Show()
		index = index + 1
	end

	for i = index, #self.bars, 1 do
		local bar = self.bars[i]
		bar:Hide()
	end
end

function Filger:OnEvent(event, unit)
	if C.Filger.TestMode then return end
	if event == "SPELL_UPDATE_COOLDOWN" or event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_FOCUS_CHANGED" or event == "PLAYER_ENTERING_WORLD" or event == "UNIT_AURA" and (unit == "target" or unit == "player" or unit == "pet" or unit == "focus") then
		local needUpdate = false
		local id = self.Id

		for key in pairs(auraPool) do
			auraPool[key] = nil
		end

		for i = 1, #C["filger_spells"][K.Class][id], 1 do
			local data = C["filger_spells"][K.Class][id][i]
			local found = false
			local name, icon, count, duration, start, spid
			spid = 0

			if data.filter == "BUFF" then
				local caster, spn, expirationTime
				spn = data.spn or GetSpellInfo(data.spellID)
				if spn then
					name, _, icon, count, _, duration, expirationTime, caster, _, _, spid = Filger:UnitBuff(data.unitID, data.spellID, spn, data.absID, data.caster)
					if name and CasterMatches(data.unitID, caster, data.caster) then
						if not data.count or count >= data.count then
							start = (expirationTime or 0) - (duration or 0)
							found = true
						end
					end
				end
			elseif data.filter == "DEBUFF" then
				local caster, spn, expirationTime
				spn = data.spn or GetSpellInfo(data.spellID)
				if spn then
					name, _, icon, count, _, duration, expirationTime, caster, _, _, spid = Filger:UnitDebuff(data.unitID, data.spellID, spn, data.absID, data.caster)
					if name and CasterMatches(data.unitID, caster, data.caster) then
						start = (expirationTime or 0) - (duration or 0)
						found = true
					end
				end
			elseif data.filter == "CD" then
				if data.spellID then
					name, _, icon = GetSpellInfo(data.spellID)
					if name then
						if data.absID then
							start, duration = GetSpellCooldown(data.spellID)
						else
							start, duration = GetSpellCooldown(name)
						end
						spid = data.spellID
					end
				elseif data.slotID then
					spid = data.slotID
					local slotLink = GetInventoryItemLink("player", data.slotID)
					if slotLink then
						name, _, _, _, _, _, _, _, _, icon = GetItemInfo(slotLink)
						start, duration = GetInventoryItemCooldown("player", data.slotID)
					end
				end
				if name and (duration or 0) > 1.5 then
					found = true
				end
			elseif data.filter == "ICD" then
				if data.trigger == "BUFF" then
					local spn
					spn, _, icon = GetSpellInfo(data.spellID)
					if spn then
						name, _, _, _, _, _, _, _, _, _, spid = Filger:UnitBuff("player", data.spellID, spn, data.absID)
					end
				elseif data.trigger == "DEBUFF" then
					local spn
					spn, _, icon = GetSpellInfo(data.spellID)
					if spn then
						name, _, _, _, _, _, _, _, _, _, spid = Filger:UnitDebuff("player", data.spellID, spn, data.absID)
					end
				end
				if name then
					if data.slotID then
						local slotLink = GetInventoryItemLink("player", data.slotID)
						_, _, _, _, _, _, _, _, _, icon = GetItemInfo(slotLink)
					end
					duration = data.duration
					start = GetTime()
					found = true
				end
			end

			if found then
				if not self.actives then self.actives = {} end
				if not self.actives[i] then
					self.actives[i] = {data = data, name = name, icon = icon, count = count, start = start, duration = duration, spid = spid}
					needUpdate = true
					if K.Class == "DEATHKNIGHT" and self.actives[i].duration == 10 then
						self.actives[i] = nil
					end
				else
					if data.filter ~= "ICD" and (self.actives[i].count ~= count or self.actives[i].start ~= start or self.actives[i].duration ~= duration) then
						self.actives[i].count = count
						self.actives[i].start = start
						self.actives[i].duration = duration
						needUpdate = true
					end
				end
			else
				if data.filter ~= "ICD" and self.actives and self.actives[i] then
					self.actives[i] = nil
					needUpdate = true
				end
			end
		end

		if needUpdate and self.actives then
			Filger.DisplayActives(self)
		end
	end
end

Filger.frames = {}

local function PopulateTestMode(frame)
	local list = frame.Data
	frame.actives = {}
	local maxIcons = math.min(C.Filger.MaxTestIcon or 5, #list)
	for j = 1, maxIcons do
		local data = list[j]
		local name, icon
		if data.spellID then
			name, _, icon = GetSpellInfo(data.spellID)
		elseif data.slotID then
			local slotLink = GetInventoryItemLink("player", data.slotID)
			if slotLink then
				name, _, _, _, _, _, _, _, _, icon = GetItemInfo(slotLink)
			end
		end
		frame.actives[j] = {data = data, name = name, icon = icon, count = 9, start = 0, duration = 0, spid = data.spellID or data.slotID}
	end
	frame.__testActive = true
end

if C["filger_spells"] and C["filger_spells"]["ALL"] then
	if not C["filger_spells"][K.Class] then
		C["filger_spells"][K.Class] = {}
	end

	for i = 1, #C["filger_spells"]["ALL"], 1 do
		local merge = false
		local spellListAll = C["filger_spells"]["ALL"][i]
		local spellListClass = nil
		for j = 1, #C["filger_spells"][K.Class], 1 do
			spellListClass = C["filger_spells"][K.Class][j]
			local mergeAll = spellListAll.Merge or false
			local mergeClass = spellListClass.Merge or false
			if spellListClass.Name == spellListAll.Name and (mergeAll or mergeClass) then
				merge = true
				break
			end
		end
		if not merge or not spellListClass then
			table.insert(C["filger_spells"][K.Class], C["filger_spells"]["ALL"][i])
		else
			for j = 1, #spellListAll, 1 do
				table.insert(spellListClass, spellListAll[j])
			end
		end
	end
end

if C["filger_spells"] and C["filger_spells"][K.Class] then
	for index in pairs(C["filger_spells"]) do
		if index ~= K.Class then
			C["filger_spells"][index] = nil
		end
	end

	local idx = {}
	for i = 1, #C["filger_spells"][K.Class], 1 do
		local jdx = {}
		local data = C["filger_spells"][K.Class][i]

		for j = 1, #data, 1 do
			local spn
			if data[j].spellID then
				spn = GetSpellInfo(data[j].spellID)
				data[j].spn = spn
			else
				local slotLink = GetInventoryItemLink("player", data[j].slotID)
				if slotLink then
					spn = GetItemInfo(slotLink)
				end
			end
			if not spn and not data[j].slotID then
				K.Print("|cffff0000WARNING: spell/slot ID ["..(data[j].spellID or data[j].slotID or "UNKNOWN").."] no longer exists! Report this to Kkthnx.|r")
				table.insert(jdx, j)
			end
		end

		for _, v in ipairs(jdx) do
			table.remove(data, v)
		end

		if #data == 0 then
			K.Print("|cffff0000WARNING: section ["..data.Name.."] is empty! Report this to Kkthnx.|r")
			table.insert(idx, i)
		end
	end

	for _, v in ipairs(idx) do
		table.remove(C["filger_spells"][K.Class], v)
	end

	for i = 1, #C["filger_spells"][K.Class], 1 do
		local data = C["filger_spells"][K.Class][i]
		local frame = CreateFrame("Frame", "FilgerFrame"..i.."_"..data.Name, UIParent)
		frame.Id = i
		frame.Name = data.Name
		frame.Direction = data.Direction or "DOWN"
		frame.IconSide = data.IconSide or "LEFT"
		frame.Mode = data.Mode or "ICON"
		frame.Interval = data.Interval or 3
		frame:SetAlpha(data.Alpha or 1)
		frame.IconSize = data.IconSize or 37
		frame.BarWidth = data.BarWidth or 186
		frame.Position = data.Position or "CENTER"
		frame:SetPoint(unpack(data.Position))
		frame.Data = data
		Filger.frames[i] = frame

		for j = 1, #C["filger_spells"][K.Class][i], 1 do
			local entry = C["filger_spells"][K.Class][i][j]
			if entry.filter == "CD" then
				frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
				break
			end
		end
		frame:RegisterEvent("UNIT_AURA")
		frame:RegisterEvent("PLAYER_FOCUS_CHANGED")
		frame:RegisterEvent("PLAYER_TARGET_CHANGED")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:SetScript("OnEvent", Filger.OnEvent)

		if C.Filger.TestMode then
			PopulateTestMode(frame)
			Filger.DisplayActives(frame)
		end
	end
end

local ANCHOR_BUFFS = { P_BUFF_ICON_Anchor, P_PROC_ICON_Anchor, SPECIAL_P_BUFF_ICON_Anchor, T_DEBUFF_ICON_Anchor, T_DE_BUFF_BAR_Anchor }
local ANCHOR_PVP = { T_BUFF_Anchor, PVE_PVP_DEBUFF_Anchor }

local function ApplyFilgerConfig()
	local buffs = C.Filger.BuffsSize or 34
	local cooldown = C.Filger.CooldownSize or 24
	local pvp = C.Filger.PvPSize or 42
	for i = 1, #ANCHOR_BUFFS do ANCHOR_BUFFS[i]:SetSize(buffs, buffs) end
	for i = 1, #ANCHOR_PVP do ANCHOR_PVP[i]:SetSize(pvp, pvp) end
	COOLDOWN_Anchor:SetSize(cooldown, cooldown)

	local spells = C["filger_spells"] and C["filger_spells"][K.Class]
	if spells then
		for i = 1, #spells do
			local data = spells[i]
			if data.Name == "COOLDOWN" then
				data.IconSize = cooldown
			elseif data.Name == "T_BUFF" or data.Name == "PVE/PVP_DEBUFF" then
				data.IconSize = pvp
			elseif data.Name ~= "PVE/PVP_CC" then
				data.IconSize = buffs
			end
			local frame = Filger.frames[i]
			if frame then
				frame.Data = data
				frame.IconSize = data.IconSize or 37
				frame:SetAlpha(data.Alpha or 1)
				if frame.bars then
					for b = 1, #frame.bars do
						local bar = frame.bars[b]
						if bar.statusbar then
							bar.statusbar:SetHeight(frame.IconSize - 10)
						end
					end
				end
			end
		end
	end

	for _, frame in pairs(Filger.frames) do
		if C.Filger.TestMode then
			PopulateTestMode(frame)
			Filger.DisplayActives(frame)
		elseif frame.__testActive then
			frame.__testActive = nil
			frame.actives = {}
			Filger.DisplayActives(frame)
			Filger.OnEvent(frame, "PLAYER_ENTERING_WORLD")
		elseif frame.actives then
			Filger.DisplayActives(frame)
		end

		if frame.bars then
			for b = 1, #frame.bars do
				local bar = frame.bars[b]
				if C.Filger.ShowTooltip then
					bar:EnableMouse(true)
					bar:SetScript("OnEnter", Filger.TooltipOnEnter)
					bar:SetScript("OnLeave", Filger.TooltipOnLeave)
				else
					bar:EnableMouse(false)
					bar:SetScript("OnEnter", nil)
					bar:SetScript("OnLeave", nil)
				end
			end
		end
	end
end
K.Filger_ApplyConfig = ApplyFilgerConfig

if K.RegisterConfigLive then
	K.RegisterConfigLive("Filger", function()
		if K.Filger_ApplyConfig then K.Filger_ApplyConfig() end
	end, { reload = { Enable = true } })
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

local K, C, L, _ = select(2, ...):unpack()

local function Init()

local _G = _G
local gsub, find, format = string.gsub, string.find, string.format
local min, max = math.min, math.max
local next = next
local pairs = pairs
local select = select
local unpack = unpack
local CreateFrame = CreateFrame
local GetGuildInfo = GetGuildInfo
local GetItem, GetItemInfo, GetItemQualityColor = GetItem, GetItemInfo, GetItemQualityColor
local GetMouseFocus = GetMouseFocus
local GetNumPartyMembers, GetNumRaidMembers = GetNumPartyMembers, GetNumRaidMembers
local InCombatLockdown = InCombatLockdown
local IsShiftKeyDown = IsShiftKeyDown
local LEVEL = LEVEL
local RAID_CLASS_COLORS, CUSTOM_CLASS_COLORS = RAID_CLASS_COLORS, CUSTOM_CLASS_COLORS
local Short = K.ShortValue
local UnitClass = UnitClass
local UnitExists = UnitExists
local UnitIsAFK, UnitIsDND = UnitIsAFK, UnitIsDND
local UnitIsDead = UnitIsDead
local UnitIsPlayer = UnitIsPlayer
local UnitIsTapped = UnitIsTapped
local UnitIsTappedByAllThreatList = UnitIsTappedByAllThreatList
local UnitIsTappedByPlayer = UnitIsTappedByPlayer
local UnitIsUnit = UnitIsUnit
local UnitPVPName = UnitPVPName
local UnitReaction = UnitReaction
local hooksecurefunc = hooksecurefunc

local GameTooltip, GameTooltipStatusBar = _G["GameTooltip"], _G["GameTooltipStatusBar"]
local NeedBackdropBorderRefresh = false
local Tooltip = CreateFrame("Frame", nil, UIParent)
local Tooltips = {GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2, ShoppingTooltip3, WorldMapTooltip}
local savedBackdrops = {}
local function RememberBackdrop(frame)
	if savedBackdrops[frame] == nil then
		local bd = frame.GetBackdrop and frame:GetBackdrop()
		savedBackdrops[frame] = bd and CopyTable(bd) or false
	end
end
local function RestoreBackdrops()
	for frame, bd in pairs(savedBackdrops) do
		if bd == false then
			frame:SetBackdrop(nil)
		else
			frame:SetBackdrop(bd)
		end
	end
	wipe(savedBackdrops)
end

local TipAnchor = CreateFrame("Frame", "TooltipAnchor", UIParent)
TipAnchor:SetSize(200, 40)
TipAnchor:SetPoint(unpack(C.Position.Tooltip))

local classification = {
	worldboss = "|cffAF5050Boss|r",
	rareelite = "|cffAF5050+ Rare|r",
	elite = "|cffAF5050+|r",
	rare = "|cffAF5050Rare|r",
}

hooksecurefunc("GameTooltip_SetDefaultAnchor", function(self, parent)
	if C.Tooltip.Enable ~= true then return end
	if C.Tooltip.Cursor == true then
		self:SetOwner(parent, "ANCHOR_CURSOR")
	else
		self:SetOwner(parent, "ANCHOR_NONE")
		self:SetPoint("BOTTOMRIGHT", TooltipAnchor, "BOTTOMRIGHT", 0, 0)
	end
	self.default = 1
end)

local lastAlpha, lastBagState = -1, nil
GameTooltip:HookScript("OnUpdate", function(self)
	if C.Tooltip.Enable ~= true then
		if lastAlpha ~= -1 then
			self:SetAlpha(1)
			lastAlpha, lastBagState = -1, nil
		end
		return
	end
	local anchor = self:GetAnchorType()
	if anchor == "ANCHOR_CURSOR" then
		if NeedBackdropBorderRefresh == true and C.Tooltip.Cursor ~= true then
			NeedBackdropBorderRefresh = false
			self:SetBackdropColor(unpack(C.Media.Backdrop_Color))
			self:SetBackdropBorderColor(unpack(C.Media.Border_Color))
		end
	elseif anchor == "ANCHOR_NONE" then
		local alpha = (InCombatLockdown() and C.Tooltip.HideCombat == true) and 0 or 1
		if alpha ~= lastAlpha then
			self:SetAlpha(alpha)
			lastAlpha = alpha
		end

		if alpha > 0 then
			local bagShown = C["Bag"].enable == true and _G["StuffingFrameBags"] and _G["StuffingFrameBags"]:IsShown()
			if bagShown ~= lastBagState then
				self:ClearAllPoints()
				if bagShown then
					self:SetPoint("BOTTOMRIGHT", _G["StuffingFrameBags"], "TOPRIGHT", 0, 4)
				else
					self:SetPoint("BOTTOMRIGHT", TooltipAnchor, "BOTTOMRIGHT", 0, 0)
				end
				lastBagState = bagShown
			end
		end
	else
		lastAlpha = -1
		lastBagState = nil
	end
end)

local function Hex(color)
	return string.format('|cff%02x%02x%02x', color.r * 255, color.g * 255, color.b * 255)
end

-- Fallback reaction colors (standard WoW UnitReaction indices 1-8)
local FACTION_BAR_COLORS = {
	[1] = {r = 0.8,  g = 0.13, b = 0.13}, -- Hated
	[2] = {r = 0.8,  g = 0.13, b = 0.13}, -- Hostile
	[3] = {r = 0.75, g = 0.27, b = 0.00}, -- Unfriendly
	[4] = {r = 0.90, g = 0.70, b = 0.00}, -- Neutral
	[5] = {r = 0.00, g = 0.75, b = 0.30}, -- Friendly
	[6] = {r = 0.00, g = 0.75, b = 0.30}, -- Honored
	[7] = {r = 0.00, g = 0.75, b = 0.30}, -- Revered
	[8] = {r = 0.00, g = 0.75, b = 0.30}, -- Exalted
}
local ReactionColors = BETTER_FACTION_BAR_COLORS or FACTION_BAR_COLORS

local function GetColor(unit)
	if(UnitIsPlayer(unit) and not UnitHasVehicleUI(unit)) then
		local _, class = UnitClass(unit)
		local color = RAID_CLASS_COLORS[class]
		if not color then return end
		local r,g,b = color.r, color.g, color.b
		return Hex(color), r, g, b
	else
		local color = ReactionColors[UnitReaction("player", unit)]
		if not color then return end
		local r,g,b = color.r, color.g, color.b
		return Hex(color), r, g, b
	end
end

local origStatusBarOnValueChanged = GameTooltipStatusBar:GetScript("OnValueChanged")
GameTooltipStatusBar:SetScript("OnValueChanged", function(self, value)
	if C.Tooltip.Enable ~= true then
		if origStatusBarOnValueChanged then return origStatusBarOnValueChanged(self, value) end
		return
	end
	if not value then
		return
	end
	local min, max = self:GetMinMaxValues()

	if (value < min) or (value > max) then
		return
	end
	local _, unit = GameTooltip:GetUnit()

	if (not unit) then
		local GMF = GetMouseFocus()
		unit = GMF and GMF:GetAttribute("unit")
	end

if C.Tooltip.HealthValue == true then
	if not self.text then
		self.text = self:CreateFontString(nil, "OVERLAY")
		self.text:SetPoint("CENTER", GameTooltipStatusBar, 0, 6)
		self.text:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
		self.text:Show()
		if unit then
			min, max = UnitHealth(unit), UnitHealthMax(unit)
			local hp = Short(min).." / "..Short(max)
			if UnitIsGhost(unit) then
				self.text:SetText(L_TOOLTIP_UNIT_GHOST)
			elseif min == 0 or UnitIsDead(unit) or UnitIsGhost(unit) then
				self.text:SetText(L_TOOLTIP_UNIT_DEAD)
			else
				self.text:SetText(hp)
			end
		end
	else
		if unit then
			min, max = UnitHealth(unit), UnitHealthMax(unit)
			self.text:Show()
			local hp = Short(min).." / "..Short(max)
			if UnitIsGhost(unit) then
				self.text:SetText(L_TOOLTIP_UNIT_GHOST)
			elseif min == 0 or UnitIsDead(unit) or UnitIsGhost(unit) then
				self.text:SetText(L_TOOLTIP_UNIT_DEAD)
			else
				self.text:SetText(hp)
			end
		else
			self.text:Hide()
		end
	end
elseif self.text then
	self.text:Hide()
end
end)

local healthBar = GameTooltipStatusBar
local healthBarBG
local healthBarStyled = false
local healthBarOriginal
local function SaveHealthBar()
	if healthBarOriginal then return end
	healthBarOriginal = { points = {} }
	if healthBar.GetNumPoints then
		for i = 1, healthBar:GetNumPoints() do
			healthBarOriginal.points[i] = { healthBar:GetPoint(i) }
		end
	end
	if healthBar.GetHeight then healthBarOriginal.height = healthBar:GetHeight() end
	local tex = healthBar.GetStatusBarTexture and healthBar:GetStatusBarTexture()
	if tex and tex.GetTexture then healthBarOriginal.texture = tex:GetTexture() end
end
local function ApplyHealthBarSkin()
	if healthBarStyled then return end
	healthBarStyled = true
	SaveHealthBar()
	healthBar:ClearAllPoints()
	healthBar:SetHeight(6)
	healthBar:SetPoint("BOTTOMLEFT", healthBar:GetParent(), "TOPLEFT", 4, 1)
	healthBar:SetPoint("BOTTOMRIGHT", healthBar:GetParent(), "TOPRIGHT", -4, 1)
	healthBar:SetStatusBarTexture(C.Media.Texture)

	if not healthBarBG then
		healthBarBG = CreateFrame("Frame", "StatusBarBG", healthBar)
		healthBarBG:SetFrameLevel(healthBar:GetFrameLevel() - 1)
		healthBarBG:SetPoint("TOPLEFT", -1, 1)
		healthBarBG:SetPoint("BOTTOMRIGHT", 1, -1)
		healthBarBG:CreatePixelShadow(2)
		healthBarBG:SetBackdrop(K.BorderBackdrop)
		healthBarBG:SetBackdropColor(unpack(C.Media.Backdrop_Color))
	else
		healthBarBG:Show()
	end
end
local function RestoreHealthBar()
	if healthBarBG then healthBarBG:Hide() end
	if healthBar.text then healthBar.text:Hide() end
	if not healthBarOriginal then return end
	if healthBarOriginal.points and #healthBarOriginal.points > 0 then
		healthBar:ClearAllPoints()
		for _, p in ipairs(healthBarOriginal.points) do
			if p[2] then
				healthBar:SetPoint(p[1], p[2], p[3], p[4], p[5])
			else
				healthBar:SetPoint(p[1], p[4], p[5])
			end
		end
	end
	if healthBarOriginal.height then healthBar:SetHeight(healthBarOriginal.height) end
	if healthBarOriginal.texture then healthBar:SetStatusBarTexture(healthBarOriginal.texture) end
	healthBarStyled = false
end
if C.Tooltip.Enable == true then ApplyHealthBarSkin() end

-- Raid icon
local ricon = GameTooltip:CreateTexture("GameTooltipRaidIcon", "OVERLAY")
ricon:SetSize(18, 18)
ricon:SetPoint("BOTTOM", GameTooltip, "TOP", 0, 5)

GameTooltip:HookScript("OnHide", function(self) ricon:SetTexture(nil) end)

-- Add "Targeted By" line
local targetedList = {}
local ClassColors = {}
local token
for class, color in next, RAID_CLASS_COLORS do
	ClassColors[class] = ("|cff%.2x%.2x%.2x"):format(color.r * 255, color.g * 255, color.b * 255)
end

local function AddTargetedBy()
	local numParty, numRaid = GetNumPartyMembers(), GetNumRaidMembers()
	if numParty > 0 or numRaid > 0 then
		for i = 1, (numRaid > 0 and numRaid or numParty) do
			local unit = (numRaid > 0 and "raid"..i or "party"..i)
			if UnitExists(unit) and UnitIsUnit(unit.."target", token) and not UnitIsUnit(unit, "player") then
				local _, class = UnitClass(unit)
				if class then
					targetedList[#targetedList + 1] = ClassColors[class]
					targetedList[#targetedList + 1] = UnitName(unit)
					targetedList[#targetedList + 1] = "|r, "
				end
			end
		end
		if #targetedList > 0 then
			targetedList[#targetedList] = nil
			GameTooltip:AddLine(" ", nil, nil, nil, 1)
			local line = _G["GameTooltipTextLeft"..GameTooltip:NumLines()]
			if not line then return end
			line:SetFormattedText(L_TOOLTIP_WHO_TARGET.." (|cffffffff%d|r): %s", (#targetedList + 1) / 3, table.concat(targetedList))
			wipe(targetedList)
		end
	end
end

GameTooltip:HookScript("OnTooltipSetUnit", function(self)
	if C.Tooltip.Enable ~= true then return end
	local lines = self:NumLines()
	local GMF = GetMouseFocus()
	local unit = (select(2, self:GetUnit())) or (GMF and GMF:GetAttribute("unit"))

	if (not unit) and (UnitExists("mouseover")) then
		unit = "mouseover"
	end

	if not unit then self:Hide() return end

	if (UnitIsUnit(unit,"mouseover")) then
		unit = "mouseover"
	end

	local race = UnitRace(unit)
	local class = UnitClass(unit)
	local level = UnitLevel(unit)
	local guild = GetGuildInfo(unit)
	local name, realm = UnitName(unit)
	local crtype = UnitCreatureType(unit)
	local classif = UnitClassification(unit)
	local title = UnitPVPName(unit)
	local r, g, b = GetQuestDifficultyColor(level).r, GetQuestDifficultyColor(level).g, GetQuestDifficultyColor(level).b

	local color = GetColor(unit)
	if not color then color = "|CFFFFFFFF" end

	_G["GameTooltipTextLeft1"]:SetFormattedText("%s%s%s", color, title or name, realm and realm ~= "" and " - "..realm.."|r" or "|r")

	if(UnitIsPlayer(unit)) then
		if UnitIsAFK(unit) then
			self:AppendText((" %s"):format(CHAT_FLAG_AFK))
		elseif UnitIsDND(unit) then
			self:AppendText((" %s"):format(CHAT_FLAG_DND))
		end

		local offset = 2
		if guild then
			_G["GameTooltipTextLeft2"]:SetFormattedText("%s", IsInGuild() and GetGuildInfo("player") == guild and "|cff0090ff"..guild.."|r" or "|cff00ff10"..guild.."|r")
			offset = offset + 1
		end

		for i= offset, lines do
			if(_G["GameTooltipTextLeft"..i]:GetText():find("^"..LEVEL)) then
				_G["GameTooltipTextLeft"..i]:SetFormattedText("|cff%02x%02x%02x%s|r %s %s%s", r*255, g*255, b*255, level > 0 and level or "??", race, color, class.."|r")
				break
			end
		end
	else
		for i = 2, lines do
			if((_G["GameTooltipTextLeft"..i]:GetText():find("^"..LEVEL)) or (crtype and _G["GameTooltipTextLeft"..i]:GetText():find("^"..crtype))) then
				if level == -1 and classif == "elite" then classif = "worldboss" end
				_G["GameTooltipTextLeft"..i]:SetFormattedText("|cff%02x%02x%02x%s|r%s %s", r*255, g*255, b*255, classif ~= "worldboss" and level ~= 0 and level or "", classification[classif] or "", crtype or "")
				break
			end
		end
	end

	local pvpLine
	for i = 1, lines do
		local text = _G["GameTooltipTextLeft"..i]:GetText()
		if text and text == PVP_ENABLED then
			pvpLine = _G["GameTooltipTextLeft"..i]
			pvpLine:SetText()
			break
		end
	end

	if C.Tooltip.Target == true and UnitExists(unit.."target") then
		local hex, r, g, b = GetColor(unit.."target")
		--local r, g, b = GameTooltip_UnitColor(unit.."target")
		local text = ""

		if UnitIsEnemy("player", unit.."target") then
			r, g, b = 0.85, 0.27, 0.27
		elseif not UnitIsFriend("player", unit.."target") then
			r, g, b = 0.85, 0.77, 0.36
		end

		if UnitName(unit.."target") == UnitName("player") then
			text = "|cfffed100"..STATUS_TEXT_TARGET..":|r ".."|cfff02c35> "..UNIT_YOU.." <|r"
		else
			text = "|cfffed100"..STATUS_TEXT_TARGET..":|r "..UnitName(unit.."target"), r, g, b
		end

		self:AddLine(text, r, g, b)
	end

	if C.Tooltip.RaidIcon == true then
		local raidIndex = GetRaidTargetIndex(unit)
		if raidIndex then
			ricon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_"..raidIndex)
		end
	end

	if title and C.Tooltip.Title then
		name = title
	end

	if C.Tooltip.WhoTargetting == true then
		token = unit
		AddTargetedBy()
	end

	self.fadeOut = nil
end)

-- Adds guild rank to tooltips(GuildRank by Meurtcriss)
GameTooltip:HookScript("OnTooltipSetUnit", function(self, ...)
	if C.Tooltip.Enable ~= true or C.Tooltip.Rank ~= true then return end
	-- Get the unit
	local _, unit = self:GetUnit()
	if not unit then
		local mFocus = GetMouseFocus()
		if mFocus and mFocus.unit then
			unit = mFocus.unit
		end
	end
	-- Get and display guild rank
	if UnitIsPlayer(unit) then
		local guildName, guildRank = GetGuildInfo(unit)
		if guildName then
			self:AddLine(RANK..": |cffffffff"..guildRank.."|r")
		end
	end
end)

local BorderColor = function(self)
	if C.Tooltip.Enable ~= true then return end
	local GMF = GetMouseFocus()
	local unit = (select(2, self:GetUnit())) or (GMF and GMF:GetAttribute("unit"))

	local reaction = unit and UnitReaction("player", unit)
	local player = unit and UnitIsPlayer(unit)
	local tapped = unit and UnitIsTapped(unit)
	local tappedbyme = unit and UnitIsTappedByPlayer(unit)
	local connected = unit and UnitIsConnected(unit)
	local dead = unit and UnitIsDead(unit)

	if player then
		local class = select(2, UnitClass(unit))
		local c = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class]
		r, g, b = c.r, c.g, c.b
		self:SetBackdropBorderColor(r, g, b)
		healthBarBG:SetBackdropBorderColor(r, g, b)
		healthBar:SetStatusBarColor(r, g, b)
	elseif reaction then
		local c = ReactionColors[reaction]
		if not c then return end
		r, g, b = c.r, c.g, c.b
		self:SetBackdropBorderColor(r, g, b)
		healthBarBG:SetBackdropBorderColor(r, g, b)
		healthBar:SetStatusBarColor(r, g, b)
	else
	if C.Tooltip.QualityBorder == true then
		local _, link = self:GetItem()
		local quality = link and select(3, GetItemInfo(link))
		if quality and quality >= 2 then
			local r, g, b = GetItemQualityColor(quality)
			self:SetBackdropBorderColor(r, g, b)
	end
		else
			self:SetBackdropBorderColor(unpack(C.Media.Border_Color))
			healthBarBG:SetBackdropBorderColor(unpack(C.Media.Border_Color))
			healthBar:SetStatusBarColor(unpack(C.Media.Border_Color))
		end
	end

	NeedBackdropBorderRefresh = true
end

local SetStyle = function(self)
	if C.Tooltip.Enable ~= true then return end
	self:SetBackdropColor(unpack(C.Media.Backdrop_Color))
	self:SetBackdropBorderColor(unpack(C.Media.Border_Color))
	BorderColor(self)
end

local skinHooksInstalled = false
local function ApplyTooltipSkin()
	ApplyHealthBarSkin()
	LFDSearchStatus:SetFrameStrata("TOOLTIP")
	for _, tt in pairs(Tooltips) do
		RememberBackdrop(tt)
		tt:SetBackdrop(K.Backdrop)
		tt:SetScale((C.Tooltip.Enable == true and C.Tooltip.Scale) or 1)
		if not skinHooksInstalled then
			tt:HookScript("OnShow", SetStyle)
		end
	end

	for i = 1, UIDROPDOWNMENU_MAXLEVELS do
		for _, suffix in next, { "Backdrop", "MenuBackdrop" } do
			local frame = _G["DropDownList" .. i .. suffix]
			if frame then
				RememberBackdrop(frame)
				frame:SetBackdrop(K.Backdrop)
				frame:SetBackdropColor(unpack(C.Media.Backdrop_Color))
				frame:SetBackdropBorderColor(unpack(C.Media.Border_Color))
			end
		end
	end

	for _, menuName in next, { "ChatMenu", "EmoteMenu", "LanguageMenu", "VoiceMacroMenu" } do
		local menu = _G[menuName]
		if menu then
			RememberBackdrop(menu)
			menu:SetBackdrop(K.Backdrop)
			local function Paint(self)
				self:SetBackdropColor(unpack(C.Media.Backdrop_Color))
				self:SetBackdropBorderColor(unpack(C.Media.Border_Color))
			end
			Paint(menu)
			if not skinHooksInstalled then
				menu:HookScript("OnShow", Paint)
			end
		end
	end
	skinHooksInstalled = true
end

local function CombatHideActionButtonsTooltip(self)
	if C.Tooltip.Enable == true and C.Tooltip.HideButtons == true and not IsShiftKeyDown() then
		self:Hide()
	end
end
hooksecurefunc(GameTooltip, "SetAction", CombatHideActionButtonsTooltip)
hooksecurefunc(GameTooltip, "SetPetAction", CombatHideActionButtonsTooltip)
hooksecurefunc(GameTooltip, "SetShapeshift", CombatHideActionButtonsTooltip)

Tooltip:RegisterEvent("PLAYER_ENTERING_WORLD")
Tooltip:SetScript("OnEvent", function(self, event)
	if event ~= "PLAYER_ENTERING_WORLD" then return end
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	self:SetScript("OnEvent", nil)
	if C.Tooltip.Enable == true then
		ApplyTooltipSkin()
	end
end)

function K.TooltipApplyScale()
	local scale = (C.Tooltip.Enable == true and C.Tooltip.Scale) or 1
	for _, tt in pairs(Tooltips) do
		tt:SetScale(scale)
	end
end
K.Tooltip_Apply = function()
	if C.Tooltip.Enable == true then
		ApplyHealthBarSkin()
		ApplyTooltipSkin()
		K.TooltipApplyScale()
	else
		RestoreHealthBar()
		RestoreBackdrops()
		GameTooltip:SetAlpha(1)
		K.TooltipApplyScale()
	end
end
if C.Tooltip.Enable == true then K.TooltipApplyScale() end

if K.RegisterConfigLive then
	K.RegisterConfigLive("Tooltip", K.Tooltip_Apply)
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

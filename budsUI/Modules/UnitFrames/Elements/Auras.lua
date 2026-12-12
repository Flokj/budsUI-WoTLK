-- budsUI :: Modules/UnitFrames/Elements/Auras.lua

local Engine = select(2, ...)
local K, C = Engine:unpack()
local Module = Engine.UnitFrames
local Build = Module.Build

local max = math.max
local ceil = math.ceil
local DebuffTypeColor = DebuffTypeColor
local UnitIsUnit = UnitIsUnit

-- Extra pixels between the buff block and the debuff block when both stack under the frame.
local STACK_GAP = 3

-- Style a fresh aura button (cropped icon, thin border, cooldown swipe, stack count).
-- oUF calls element:PostCreateIcon(button), so the button is the second argument.
local function StyleButton(_, button)
	if not button then
		return
	end
	local icon = button.icon
	if icon then
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end

	K.CreateBorder(button, 10)

	local cd = button.cd
	if cd then
		cd:SetReverse(true)
		K.StyleCooldownSwipe(cd)
	end

	local count = button.count
	if count then
		K.SetFont(count, 12, "OUTLINE")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 3, -3)
		count:SetJustifyH("RIGHT")
	end

	if button.overlay then
		button.overlay:Hide()
	end
end

-- Recolour the button border by dispel type so dispellable debuffs stand out.
local function PostUpdateIcon(element, unit, button, index, position, duration, expiration, debuffType, isStealable)
	if debuffType and button.SetBackdropBorderColor then
		local c = DebuffTypeColor[debuffType]
		if c then
			button:SetBackdropBorderColor(c.r, c.g, c.b)
			return
		end
	end
	if button.SetBackdropBorderColor then
		button:SetBackdropBorderColor()
	end
end

-- Physical / school-less debuffs take Blizzard's "none" colour (red), like BuffFrame does.
local function PostUpdateDebuff(element, unit, button, index, position, duration, expiration, debuffType, isStealable)
	if not button or not button.SetBackdropBorderColor then
		return
	end
	local c = DebuffTypeColor[debuffType or "none"] or DebuffTypeColor.none or { r = 0.8, g = 0, b = 0 }
	button:SetBackdropBorderColor(c.r, c.g, c.b)
end

local function IsMine(caster)
	return caster and (UnitIsUnit(caster, "player") or UnitIsUnit(caster, "vehicle") or UnitIsUnit(caster, "pet"))
end

-- Debuffs/buffs layout: DebuffsBelow stacks both under the frame; else debuffs above, buffs below.
function Build.Auras(self, cfg)
	local db = C.Unitframe.Auras
	local width = cfg.Width or 220
	local perRow = max(1, db.PerRow or 7)
	local spacing = db.Spacing or 6
	local size = max(8, (width - (perRow - 1) * spacing) / perRow)
	local rowWidth = width

	local debuffsBelow = (cfg.DebuffsBelow ~= nil and cfg.DebuffsBelow) or (db.DebuffsBelow == true)
	local auraOrder = db.AuraOrder or "debuffs"

	if cfg.Debuffs then
		local debuffs = CreateFrame("Frame", nil, self)
		debuffs:SetSize(rowWidth, size)
		debuffs.size = size
		debuffs.spacing = spacing
		debuffs.num = db.NumDebuffs or 8
		debuffs.onlyShowPlayer = db.OnlyPlayerDebuffs or false
		debuffs.sortOwnFirst = db.SortOwnFirst ~= false
		debuffs.PostCreateIcon = StyleButton
		debuffs.PostUpdateIcon = PostUpdateDebuff

		if debuffsBelow then
			debuffs:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -Module.GAP)
			debuffs.initialAnchor = "TOPRIGHT"
			debuffs["growth-x"] = "LEFT"
			debuffs["growth-y"] = "DOWN"
		else
			local anchorTo = self.__stackUp or self
			debuffs:SetPoint("BOTTOMRIGHT", anchorTo, "TOPRIGHT", 0, Module.GAP)
			debuffs.initialAnchor = "BOTTOMRIGHT"
			debuffs["growth-x"] = "LEFT"
			debuffs["growth-y"] = "UP"
		end
		self.Debuffs = debuffs
	end

	if cfg.Buffs then
		local buffs = CreateFrame("Frame", nil, self)
		buffs:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -Module.GAP)
		buffs:SetSize(rowWidth, size)
		buffs.size = size
		buffs.spacing = spacing
		buffs.num = db.NumBuffs or 12
		buffs.initialAnchor = "TOPRIGHT"
		buffs["growth-x"] = "LEFT"
		buffs["growth-y"] = "DOWN"
		buffs.sortOwnFirst = db.SortOwnFirst ~= false
		buffs.PostCreateIcon = StyleButton
		buffs.PostUpdateIcon = PostUpdateIcon
		self.Buffs = buffs
	end

	if debuffsBelow and cfg.Debuffs and cfg.Buffs then
		if auraOrder == "buffs" then
			self.Buffs.PostUpdate = function(element)
				local debuffs = self.Debuffs
				if not debuffs then return end
				local visible = element.visibleBuffs or 0
				local rows = ceil(visible / perRow)
				debuffs:ClearAllPoints()
				if rows > 0 then
					local offset = -Module.GAP - rows * (size + spacing) - STACK_GAP
					debuffs:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, offset)
				else
					debuffs:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -Module.GAP)
				end
			end
		else
			self.Debuffs.PostUpdate = function(element)
				local buffs = self.Buffs
				if not buffs then return end
				local visible = element.visibleDebuffs or 0
				local rows = ceil(visible / perRow)
				buffs:ClearAllPoints()
				if rows > 0 then
					local offset = -Module.GAP - rows * (size + spacing) - STACK_GAP
					buffs:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, offset)
				else
					buffs:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -Module.GAP)
				end
			end
		end
	end
end

-- Compact debuff row beside a group health bar; side "right" clears the party portrait,
-- showAll skips the dispel-only filter (pet/tot/focustarget, which show everything).
function Build.GroupDebuffs(self, count, size, side, showAll)
	local spacing = Module.GAP
	local debuffs = CreateFrame("Frame", nil, self)
	if side == "right" then
		debuffs:SetPoint("BOTTOMLEFT", self.Health, "RIGHT", spacing, 0)
		debuffs.initialAnchor = "BOTTOMLEFT"
		debuffs["growth-x"] = "RIGHT"
	else
		debuffs:SetPoint("BOTTOMRIGHT", self.Health, "LEFT", -spacing, 0)
		debuffs.initialAnchor = "BOTTOMRIGHT"
		debuffs["growth-x"] = "LEFT"
	end
	debuffs:SetSize(size * count + spacing * (count - 1), size)
	debuffs["growth-y"] = "UP"
	debuffs.size = size
	debuffs.spacing = spacing
	debuffs.num = count

	-- Default group rows to auras the player can dispel; small companion frames always show everything.
	if not showAll and C.Unitframe.GroupDispelOnly then
		debuffs.CustomFilter = function(element, unit, button, name, rank, icon, count, debuffType)
			if debuffType and K.CanDispel and K.CanDispel[debuffType] then
				return true
			end
			return false
		end
	end

	debuffs.PostCreateIcon = StyleButton
	debuffs.PostUpdateIcon = PostUpdateDebuff
	self.Debuffs = debuffs
	return debuffs
end

-- Bottom debuff row for the small companion frames (tot/focustarget):
-- 3 icons below the frame, first at bottom-right, growing left.
function Build.BottomDebuffs(self, count, size)
	local spacing = Module.GAP
	local debuffs = CreateFrame("Frame", nil, self)
	local anchor = self.Power or self.Health or self
	debuffs:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -spacing)
	debuffs:SetSize(size * count + spacing * (count - 1), size)
	debuffs.initialAnchor = "TOPRIGHT"
	debuffs["growth-x"] = "LEFT"
	debuffs["growth-y"] = "DOWN"
	debuffs.size = size
	debuffs.spacing = spacing
	debuffs.num = count
	debuffs.PostCreateIcon = StyleButton
	debuffs.PostUpdateIcon = PostUpdateDebuff
	self.Debuffs = debuffs
	return debuffs
end

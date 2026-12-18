local K, C, L, _ = select(2, ...):unpack()
if IsAddOnLoaded("OmniCC") or IsAddOnLoaded("ncCooldown") then return end

-- Cooldown count(tullaCC by Tuller)
local _G = _G
local floor = math.floor
local find = string.find
local getmetatable = getmetatable
local CreateFrame = CreateFrame
local GetTime = GetTime

local ICON_SIZE = 36
local DEFAULT_FONT_SIZE = 17
local MIN_SCALE = 0.5
local MIN_DURATION = 1.5

local tracked = setmetatable({}, { __mode = "k" })

-- Buff/aura cooldowns (Buffs/BuffFrame marks them) get their own text size.
local function BaseFontSize(cd)
	if cd and cd.isAuraCooldown then
		return C.Cooldown.AuraFontSize or C.Cooldown.FontSize or DEFAULT_FONT_SIZE
	end
	return C.Cooldown.FontSize or DEFAULT_FONT_SIZE
end

local function Timer_Stop(self)
	self.enabled = nil
	self:Hide()
end

local function Timer_ForceUpdate(self)
	self.nextUpdate = 0
	self:Show()
end

local function Timer_OnSizeChanged(self, width, height)
	local cd = self:GetParent():GetParent()
	if not width or width <= 0 then
		width = (cd and cd:GetWidth()) or 0
		if width <= 0 and cd and cd:GetParent() then
			width = cd:GetParent():GetWidth() or 0
		end
	end

	if not width or width <= 0 then
		self.fontScale = nil
		self.text:SetFont(C.Media.Font, BaseFontSize(cd), C.Media.Font_Style)
		return
	end

	local base = BaseFontSize(cd)
	local fontScale = floor(width + 0.5) / ICON_SIZE
	local override = cd and (cd.SizeOverride or (cd:GetParent() and cd:GetParent().SizeOverride))
	if override then
		fontScale = override / base
	end

	if fontScale == self.fontScale then
		return
	end

	self.fontScale = fontScale

	local scale = fontScale
	if scale < MIN_SCALE and not override then
		scale = MIN_SCALE
	end

	self.text:SetFont(C.Media.Font, scale * base, C.Media.Font_Style)
	if self.enabled then
		Timer_ForceUpdate(self)
	end
end

local function Timer_OnUpdate(self, elapsed)
	if C.Cooldown.Enable ~= true then
		Timer_Stop(self)
		return
	end
	if self.nextUpdate > 0 then
		self.nextUpdate = self.nextUpdate - elapsed
		return
	end

	local remain = self.duration - (GetTime() - self.start)

	if remain > 0.05 then
		local timervalue, formatid
		timervalue, formatid, self.nextUpdate = K.GetTimeInfo(remain, C.Cooldown.Threshold)
		self.text:SetFormattedText(("%s%s|r"):format(K.TimeColors[formatid], K.TimeFormats[formatid][2]), timervalue)
	else
		Timer_Stop(self)
	end
end

local function Timer_Create(self)
	tracked[self] = true
	local scaler = CreateFrame("Frame", nil, self)
	scaler:SetAllPoints(self)

	local timer = CreateFrame("Frame", nil, scaler)
	timer:Hide()
	timer:SetAllPoints(scaler)
	timer:SetScript("OnUpdate", Timer_OnUpdate)

	local text = timer:CreateFontString(nil, "OVERLAY")
	text:SetPoint("CENTER", 1, 0)
	text:SetJustifyH("CENTER")
	timer.text = text

	local width, height = self:GetSize()
	if not width or width <= 0 then
		width, height = scaler:GetSize()
	end
	Timer_OnSizeChanged(timer, width, height)

	scaler:SetScript("OnSizeChanged", function(_, w, h)
		Timer_OnSizeChanged(timer, w, h)
	end)

	timer:SetScript("OnShow", function(t)
		local w, h = self:GetSize()
		if w and w > 0 then
			Timer_OnSizeChanged(t, w, h)
		end
		t.nextUpdate = 0
	end)

	self.timer = timer
	return timer
end

local function Timer_Start(self, start, duration)
	if self:GetName() and find(self:GetName(), "ChargeCooldown") then return end
	if self.noOCC or self.noCooldownCount then return end

	-- Like KkthnxUI OverrideWA: leave WeakAuras cooldowns to WeakAuras itself
	if C.Cooldown.IgnoreWeakAuras then
		local name = self.GetName and self:GetName()
		if name and find(name, "WeakAuras") then self.noOCC = true return end
		local parent = self:GetParent()
		for _ = 1, 3 do
			if not parent then break end
			if parent.regionType then self.noOCC = true return end
			local pname = parent.GetName and parent:GetName()
			if pname and find(pname, "WeakAuras") then self.noOCC = true return end
			parent = parent:GetParent()
		end
	end

	if start and duration and start > 0 and duration > MIN_DURATION then
		local timer = self.timer or Timer_Create(self)
		timer.start = start
		timer.duration = duration
		if C.Cooldown.Enable == true then
			timer.enabled = true
			timer.nextUpdate = 0
			timer:Show()
		else
			timer.enabled = nil
			timer:Hide()
		end
	else
		local timer = self.timer
		if timer then
			Timer_Stop(timer)
		end
	end
end
hooksecurefunc(getmetatable(_G["ActionButton1Cooldown"]).__index, "SetCooldown", Timer_Start)

-- Action bars do not always push SetCooldown through the hook (UI reload with the
-- ability already on cooldown, page flip, bonus bar swap), so re-read the state
-- from the action whenever the bars say something changed.
local BARS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
	"MultiBarRightButton", "MultiBarLeftButton", "BonusActionButton" }

local function SyncBars()
	if not GetActionCooldown then return end
	for b = 1, #BARS do
		local prefix = BARS[b]
		for index = 1, 12 do
			local button = _G[prefix..index]
			if button and button:IsShown() then
				local action = button.action or 0
				if action > 0 then
					local cooldown = _G[button:GetName().."Cooldown"]
					if cooldown then
						Timer_Start(cooldown, GetActionCooldown(action))
					end
				end
			end
		end
	end
end

local sync = CreateFrame("Frame")
sync:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
sync:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
sync:RegisterEvent("PLAYER_ENTERING_WORLD")
sync:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
sync:SetScript("OnEvent", SyncBars)

-- Config page hook: re-apply sizes and enable/disable live.
K.CooldownText_Refresh = function()
	local enabled = C.Cooldown.Enable == true
	if enabled then SyncBars() end
	for cd in pairs(tracked) do
		local timer = cd.timer
		if timer then
			if enabled then
				timer.fontScale = nil
				Timer_OnSizeChanged(timer, cd:GetWidth(), cd:GetHeight())
				if timer.start and timer.duration and timer.start > 0 and timer.duration > MIN_DURATION then
					timer.enabled = true
					timer.nextUpdate = 0
					timer:Show()
					Timer_OnUpdate(timer, 0)
				else
					Timer_Stop(timer)
				end
			else
				Timer_Stop(timer)
			end
		end
	end
end

if K.RegisterConfigLive then
	K.RegisterConfigLive("Cooldown", function()
		if K.CooldownText_Refresh then K.CooldownText_Refresh() end
	end)
end
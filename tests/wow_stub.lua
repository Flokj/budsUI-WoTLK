-- Test-only WoW API surface for real Lua 5.1 module smoke tests.
Test = {
	now = 100,
	locale = "enUS",
	playerGUID = "0x0000000000000001",
	health = 2000,
	healthMax = 10000,
	instanceType = "pvp",
	messages = {},
	frames = {},
	refCalls = 0,
}

local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in pairs(value) do result[key] = copy(item) end
	return result
end
CopyTable = copy
wipe = function(value)
	for key in pairs(value) do value[key] = nil end
	return value
end
tinsert = table.insert
strtrim = function(value) return value:match("^%s*(.-)%s*$") end
strsplit = function(separator, value)
	local first, rest = value:match("^(.-)" .. separator .. "(.*)$")
	return first or value, rest
end
bit = { band = function(a, b)
	local result, place = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then result = result + place end
		a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
	end
	return result
end }
bit.bor = function(a, b)
	local result, place = 0, 1
	while a > 0 or b > 0 do
		if a % 2 == 1 or b % 2 == 1 then result = result + place end
		a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
	end
	return result
end

local Frame = {}
local function makeRegion(kind, name, parent)
	local object = setmetatable({
		kind = kind, name = name, parent = parent, shown = true,
		scripts = {}, events = {}, points = {}, width = 0, height = 0,
		color = { 1, 1, 1, 1 }, lines = {},
	}, { __index = Frame })
	if name then _G[name] = object end
	return object
end
function CreateFrame(kind, name, parent, template)
	local object = makeRegion(kind, name, parent)
	object.template = template
	Test.frames[#Test.frames + 1] = object
	if template == "FauxScrollFrameTemplate" then
		makeRegion("Slider", name .. "ScrollBar", object)
	end
	return object
end
function Frame:GetName() return self.name end
local function pack(...) return { n = select("#", ...), ... } end

function hooksecurefunc(target, key, callback)
	if type(key) == "function" then
		callback, key = key, nil
	end
	if type(target) == "string" then
		local original = _G[target]
		if type(original) ~= "function" then return end
		_G[target] = function(...)
			local result = pack(original(...))
			callback(...)
			return unpack(result, 1, result.n)
		end
	else
		local original = target[key]
		target[key] = function(...)
			local result = pack(original(...))
			callback(...)
			return unpack(result, 1, result.n)
		end
	end
end

function Frame:SetID(id) self.id = id end
function Frame:GetID() return self.id or 0 end
function Frame:GetParent() return self.parent end
function Frame:SetParent(parent) self.parent = parent end
function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:GetSize() return self.width, self.height end
function Frame:SetWidth(width) self.width = width end
function Frame:SetHeight(height) self.height = height end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
function Frame:ClearAllPoints() self.points = {} end
function Frame:SetPoint(...) self.points[#self.points + 1] = { ... } end
function Frame:GetPoint(index) return unpack(self.points[index or 1] or {}) end
function Frame:SetAllPoints(target) self.allPoints = target or self.parent end
function Frame:SetBackdrop(backdrop)
	self.backdrop = copy(backdrop)
	-- Client SetBackdrop resets the background tint; Border.lua invokes it.
	self.backdropColor = { 1, 1, 1, 1 }
end
function Frame:GetBackdrop() return copy(self.backdrop) end
function Frame:SetBackdropColor(...) self.backdropColor = { ... } end
function Frame:GetBackdropColor() return unpack(self.backdropColor or { 1, 1, 1, 1 }) end
function Frame:SetBackdropBorderColor(...) self.borderColor = { ... } end
function Frame:SetVertexColor(...) self.color = { ... } end
function Frame:GetVertexColor() return unpack(self.color) end
function Frame:SetAlpha(value) self.alpha = value end
function Frame:SetTexture(value) self.texture = value end
function Frame:GetTexture() return self.texture end
function Frame:SetDrawLayer(layer) self.drawLayer = layer end
function Frame:GetDrawLayer() return self.drawLayer end
function Frame:SetTexCoord(...) self.texCoord = { ... } end
function Frame:CreateTexture(name, layer)
	local object = makeRegion("Texture", name, self)
	object.drawLayer = layer
	return object
end
function Frame:CreateFontString(name, layer)
	return makeRegion("FontString", name, self)
end
function Frame:SetFont(...) self.font = { ... } end
function Frame:SetFontObject(value) self.fontObject = value end
function Frame:SetText(value) self.text = value end
function Frame:GetText() return self.text or "" end
function Frame:GetStringHeight() return 12 end
function Frame:GetStringWidth() return #(self.text or "") * 6 end
function Frame:SetFormattedText(pattern, ...) self.text = string.format(pattern, ...) end
function Frame:SetTextColor(...) self.textColor = { ... } end
function Frame:SetHighlightTexture(value)
	self.highlight = makeRegion("Texture", nil, self)
	self.highlight:SetTexture(value)
end
function Frame:GetHighlightTexture() return self.highlight end
function Frame:SetFrameStrata(value) self.strata = value end
function Frame:GetFrameStrata() return self.strata or "MEDIUM" end
function Frame:GetObjectType() return self.kind end
function Frame:GetNumChildren() return 0 end
function Frame:GetNumRegions() return 0 end
function Frame:SetFrameLevel(value) self.frameLevel = value end
function Frame:SetToplevel(value) self.toplevel = value end
function Frame:CreateAnimationGroup()
	local group = {}
	function group:SetLooping() end
	function group:Play() end
	function group:Stop() end
	function group:Finish() end
	function group:SetScript(event, callback) group[event] = callback end
	function group:CreateAnimation()
		local animation = {}
		function animation:SetDuration() end
		function animation:SetOrder() end
		function animation:SetOffset() end
		function animation:SetChange() end
		function animation:SetFromAlpha() end
		function animation:SetToAlpha() end
		function animation:SetSmoothing() end
		function animation:SetScript(event, callback) animation[event] = callback end
		return animation
	end
	return group
end
function Frame:Raise() end
function Frame:Lower() end
function Frame:GetFrameLevel() return self.frameLevel or 1 end
function Frame:SetScript(event, callback) self.scripts[event] = callback end
function Frame:GetScript(event) return self.scripts[event] end
function Frame:HookScript(event, callback)
	local previous = self.scripts[event]
	self.scripts[event] = function(...)
		if previous then previous(...) end
		callback(...)
	end
end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:UnregisterEvent(event) self.events[event] = nil end
function Frame:UnregisterAllEvents()
	for event in pairs(self.events) do self.events[event] = nil end
end
function Frame:IsEventRegistered(event) return self.events[event] == true end
function Frame:IsProtected() return false end
function Frame:Show()
	if self.shown then return end
	self.shown = true
	if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Frame:Hide()
	if not self.shown then return end
	self.shown = false
	if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Frame:IsShown() return self.shown end
function Frame:IsMouseOver() return Test.mouseover == true end
function Frame:SetValue(value) self.__barValue = value end
function Frame:SetCooldown(start, duration) self.cooldownStart = start; self.cooldownDuration = duration; self.shown = true end
function Frame:SetReverse(value) self.reverse = value end
function Frame:SetMinMaxValues(min, max) self.minMax = { min, max } end
function Frame:SetValueStep(step) self.valueStep = step end
function Frame:SetOrientation(orientation) self.orientation = orientation end
function Frame:SetVerticalScroll(value) self.verticalScroll = value end
function Frame:GetVerticalScroll() return self.verticalScroll or 0 end
function Frame:UpdateScrollChildRect() end
function Frame:SetScrollChild(child) self.scrollChild = child end
function Frame:GetScrollChild() return self.scrollChild end
function Frame:GetThumbTexture() return self.thumbTexture end
function Frame:GetMinMaxValues() return unpack(self.minMax or { 0, 1 }) end
function Frame:GetChildren() end
function Frame:SetMaxLines(value) self.maxLines = value end
function Frame:GetMaxLines() return self.maxLines end
function Frame:SetFading(value) self.fading = value end
function Frame:SetFadeDuration(value) self.fadeDuration = value end
function Frame:SetTimeVisible(value) self.timeVisible = value end
function Frame:SetSpacing(value) self.spacing = value end
function Frame:SetShadowColor(...) self.shadowColor = { ... } end
function Frame:EnableMouseWheel(value) self.mouseWheel = value end
function Frame:ScrollUp() end
function Frame:ScrollDown() end
function Frame:GetFont()
	local font = self.font or {}
	return font[1], font[2], font[3]
end
function Frame:Clear() self.messages = {} end
function Frame:AddMessage(text, r, g, b)
	self.messages = self.messages or {}
	self.messages[#self.messages + 1] = { text = text, r = r, g = g, b = b }
end
function Frame:SetStatusBarTexture(value) self.statusTexture = value end
function Frame:SetStatusBarColor(...) self.statusColor = { ... } end
function Frame:SetFocus() self.focused = true end
function Frame:ClearFocus() self.focused = false end
function Frame:HighlightText() self.highlightedText = true end
function Frame:SetMaxLetters(value) self.maxLetters = value end
function Frame:SetOwner(...) self.owner = { ... }; self.lines = {} end
function Frame:SetJustifyH(value) self.justifyH = value end
function Frame:AddLine(...) self.lines[#self.lines + 1] = { ... } end
function Frame:AddDoubleLine(left, right, ...) self.lines[#self.lines + 1] = { left, right, ... } end
function Frame:IsOwned(owner) return self.owner ~= nil and self.owner[1] == owner end
function Frame:ClearLines() self.lines = {} end
function Frame:SetHyperlink(link) self.lastLink = link end
for _, name in ipairs({
	"SetClampedToScreen", "EnableMouse", "SetMovable", "RegisterForDrag",
	"SetWordWrap", "SetAutoFocus", "SetMultiLine", "SetTextInsets",
	"SetHitRectInsets", "SetBlendMode", "SetAttribute", "StartMoving", "StopMovingOrSizing",
	"SetShadowOffset", "SetScale", "SetTextHeight", "SetNonSpaceWrap",
	"SetGradientAlpha", "RegisterForClicks", "SetClampRectInsets",
}) do
	Frame[name] = function() end
end
function Frame:SetDesaturated(value) self.desaturated = value end
Frame.GetEffectiveScale = function() return 1 end
Frame.GetScale = function() return 1 end
Frame.GetAlpha = function(self) return self.alpha or 1 end
Frame.GetValue = function(self) return self.__barValue or 0 end
Frame.GetStatusBarColor = function() return 0.5, 0.5, 0.5 end

UIParent = CreateFrame("Frame", "UIParent")
WorldFrame = CreateFrame("Frame", "WorldFrame")
ChatFrame1 = CreateFrame("Frame", "ChatFrame1", UIParent)
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip", UIParent)
SlashCmdList, UISpecialFrames, StaticPopupDialogs = {}, {}, {}
CLOSE, OKAY, INTERRUPTED = "Close", "Okay", "Interrupted"
YES, NO = "Yes", "No"
BreakUpLargeNumbers = function(value)
	local s = tostring(value)
	if #s <= 3 then return s end
	local out, count = {}, 0
	for i = 1, #s do
		count = count + 1
		out[#out + 1] = s:sub(i, i)
		if count < #s and (#s - i) % 3 == 0 then
			out[#out + 1] = ","
		end
	end
	return table.concat(out)
end
GameFontHighlightSmall, GameFontHighlight = "SmallFont", "HighlightFont"
IsModifiedClick = function() return false end
IsControlKeyDown = function() return Test.ctrl == true end
ShowUIPanel = function(frame) frame:Show() end
HideUIPanel = function(frame) frame:Hide() end
GetLocale = function() return Test.locale end
InCombatLockdown = function() return Test.combat == true end
IsLoggedIn = function() return Test.loggedIn ~= false end
GetTime = function() return Test.now end
UnitGUID = function(unit)
	if Test.unitGUIDs and Test.unitGUIDs[unit] then return Test.unitGUIDs[unit] end
	return unit == "player" and Test.playerGUID or nil
end
UnitName = function(unit) return unit == "player" and (Test.playerName or "Player") or Test.npcName end
UnitHealth = function(unit)
	if Test.unitHealth and Test.unitHealth[unit] then return Test.unitHealth[unit] end
	return Test.health
end
UnitHealthMax = function(unit)
	if Test.unitHealthMax and Test.unitHealthMax[unit] then return Test.unitHealthMax[unit] end
	return Test.healthMax
end
IsInInstance = function() return Test.instanceType ~= "none", Test.instanceType end
GetItemInfo = function() return nil end
GetSpellTexture = function() return nil end
GetSpellName = function() return nil end
GetSpellInfo = function(id)
	if type(id) ~= "number" then return nil end
	return "Spell " .. id, "", "Icon " .. id
end
GetPlayerInfoByGUID = function() return "Mage", "MAGE" end
UnitIsUnit = function(a, b) return a == b end
UnitIsPlayer = function(unit)
	local data = Test.units and Test.units[unit]
	return data and data.player == true or false
end
UnitIsEnemy = function(a, b)
	local data = Test.units and Test.units[a]
	if data then return data.enemy == true end
	return true
end
COMBATLOG_OBJECT_CONTROL_PLAYER = 0x100
COMBATLOG_OBJECT_REACTION_HOSTILE = 0x40
FauxScrollFrame_GetOffset = function(frame) return frame.offset or 0 end
FauxScrollFrame_SetOffset = function(frame, value) frame.offset = value end
FauxScrollFrame_Update = function(frame, count, visible, height)
	frame.count, frame.visible, frame.rowHeight = count, visible, height
end
FauxScrollFrame_OnVerticalScroll = function(frame, value, height, callback)
	frame.offset = math.floor(value / height)
	callback()
end
function SetItemRef(...)
	Test.refCalls = Test.refCalls + 1
	Test.refArgs = { n = select("#", ...), ... }
	return "standard-ref"
end
function StaticPopup_Show(key)
	local dialog = assert(StaticPopupDialogs[key], "Unknown popup")
	local popup = _G.TestPopup or CreateFrame("Frame", "TestPopup", UIParent)
	if not _G.TestPopupEditBox then CreateFrame("EditBox", "TestPopupEditBox", popup) end
	if dialog.OnShow then dialog.OnShow(popup) end
	Test.lastPopupKey = key
	return popup
end
ChatFrame_AddMessageEventFilter = function(event, filter)
	Test.chatFilters = Test.chatFilters or {}
	Test.chatFilters[event] = Test.chatFilters[event] or {}
	Test.chatFilters[event][#Test.chatFilters[event] + 1] = filter
end
ChatFrame_GetMessageEventFilters = function(event)
	return Test.chatFilters and Test.chatFilters[event] or nil
end
ChatEdit_ChooseBoxForSend = function() error("URL copying must not touch the chat draft") end
ChatEdit_ActivateChat = function() error("URL copying must not activate the chat input") end

K = { Directory = "budsUI-0.7.1", Name = "Player", Realm = "Realm", Class = "MAGE" }
C = {
	Media = {
		Font = "NormalFont", Font_Style = "OUTLINE",
		Backdrop_Color = { 0.02, 0.02, 0.02, 0.9 }, Border_Color = { 0.5, 0.5, 0.5, 1 },
	},
	Chat = { Enable = true },
	Tooltip = { Enable = true },
	Misc = { DeathRecap = true, DeathRecapAutoOpen = true, DeathRecapHeals = true, DeathRecapArenaDeaths = true, DeathRecapEntries = 10 },
}
K.Backdrop = { bgFile = "Blank", edgeFile = "Border", insets = { left = 2, right = 2, top = 2, bottom = 2 } }
K.Print = function(...)
	-- The real engine (Core/Functions.lua) prefixes every message with the addon name.
	Test.messages[#Test.messages + 1] = "|cff388bdbbudsUI|r: " .. table.concat({ ... }, " ")
end
K.GetActiveProfile = function() return "Default" end
K.CreateMover = function(frame, key, label, point, width, height)
	local mover = CreateFrame("Frame", "budsUI_Mover_" .. key, UIParent)
	mover:SetSize(width, height)
	frame.budsUI_Mover = mover
	return mover
end
Engine = { K, C, {}, {} }
function Engine:unpack() return self[1], self[2], self[3], self[4] end
budsUI = Engine
budsUIData = { Profiles = { Default = {} }, ActiveProfiles = { ["Realm-Player"] = "Default" } }
configNS = {}

function Fire(event, ...)
	local count = #Test.frames
	for index = 1, count do
		local frame = Test.frames[index]
		if frame.events[event] and frame.scripts.OnEvent then
			frame.scripts.OnEvent(frame, event, ...)
		end
	end
end

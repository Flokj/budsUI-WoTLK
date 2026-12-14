local K, C, L, _ = select(2, ...):unpack()

-- FrostAtomUI macro manager port: the module framework and helpers that the
-- ported files expect on their `ns` table (they call it K.Macros here).
local ns = {}
K.Macros = ns

-- Slash aliases are registered here; /macro itself is taken over by Window.lua.
_G.SLASH_MACROS1 = "/macros"
_G.SLASH_MACROS2 = "/budmacros"

-- The donor's locale table falls back to the English key itself.
ns.L = setmetatable({}, {
	__index = function(_, key)
		return key
	end,
})

ns.Media = {
	questionMark = "Interface\\Icons\\INV_Misc_QuestionMark",
}

function ns.Mixin(object, ...)
	for i = 1, select("#", ...) do
		local source = select(i, ...)
		for key, value in pairs(source) do
			if object[key] == nil then
				object[key] = value
			end
		end
	end
	return object
end

function ns.SafeCall(func, ...)
	local ok, err = pcall(func, ...)
	if not ok and C.General and C.General.DeveloperMode then
		print("|cffff5555budsUI macros|r", err)
	end
	return ok
end

local function setShown(frame, shown)
	if shown then
		frame:Show()
	else
		frame:Hide()
	end
end
ns.SetShown = setShown

function ns.CreateGlyph(parent, name, size, layer, outline)
	return K.CreateGlyph(parent, name, size, layer, outline)
end

function ns.SetGlyph(region, name, size, outline)
	return K.SetGlyph(region, name, size, outline)
end

ns.Character = {
	Key = function()
		return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?")
	end,
}

-- Storage.Claim(group, ...) returns a slot bound to C[group] in the profile.
ns.Storage = {}

function ns.Storage.Claim(group)
	local slot = {}
	function slot:Get()
		return C.Macros[group]
	end
	function slot:Set(value)
		C.Macros[group] = value
	end
	slot:Set(C.Macros[group])
	return slot
end

-- Events: one frame dispatches registered handlers as handler(module, ...).
ns.E = {
	MACROS_CHANGED = "Buds_MacrosChanged",
}

local modules, order = {}, {}
local listeners = {}
local registered = {}

local dispatcher = CreateFrame("Frame")
dispatcher:SetScript("OnEvent", function(_, event, ...)
	local list = listeners[event]
	if not list then
		return
	end
	for i = 1, #list do
		local entry = list[i]
		local ok, err = pcall(entry.handler, entry.module, ...)
		if not ok then
			geterrorhandler()(err)
		end
	end
end)

local function register(event, module, handler)
	local list = listeners[event]
	if not list then
		list = {}
		listeners[event] = list
	end
	list[#list + 1] = { module = module, handler = handler }
	if not registered[event] then
		registered[event] = true
		dispatcher:RegisterEvent(event)
	end
end

function ns:NewModule(name, configKey)
	local module = { name = name, configKey = configKey, handlers = {}, initializers = {} }
	order[#order + 1] = module
	modules[name] = module

	function module:RegisterEvent(event, handler)
		register(event, self, handler)
	end

	function module:RegisterUnitEvent(event, unit, handler)
		local wrapped = function(self_, ...)
			if select(1, ...) == unit then
				return handler(self_, ...)
			end
		end
		register(event, self, wrapped)
	end

	function module:OnInitialize(func)
		self.initializers[#self.initializers + 1] = func
	end

	function module:Initialize()
		local initializers = self.initializers
		self.initializers = {}
		if self.Initialize ~= nil and self.Initialize ~= module.Initialize then
			self.Initialize(self)
		end
		for i = 1, #initializers do
			initializers[i](self)
		end
	end

	return module
end

function ns:GetModule(name)
	return modules[name]
end

function ns:IterateModules()
	local index = 0
	return function()
		index = index + 1
		return order[index]
	end
end

function ns:Fire(event, ...)
	local list = listeners[event]
	if not list then
		return
	end
	for i = 1, #list do
		local entry = list[i]
		pcall(entry.handler, entry.module, ...)
	end
end

function ns.OnLocaleReady(func)
	func(ns.L)
end

function ns.InitializeModules()
	for i = 1, #order do
		local module = order[i]
		local key = module.configKey
		local section = key == "macros" and C.Macros or (key and C[key])
		if not (section and section.enabled == false) then
			module.initialized = true
			module:Initialize()
		end
	end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	ns.InitializeModules()
end)

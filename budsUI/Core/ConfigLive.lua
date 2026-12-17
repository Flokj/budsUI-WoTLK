-- budsUI :: Core/ConfigLive.lua — live config change dispatcher

local K, C, L, _ = select(2, ...):unpack()

local handlers = {}
local tokens = {}
local reloadOptions = {}

function K.OnConfigChange(group, handler)
	local list = handlers[group]
	if not list then
		list = {}
		handlers[group] = list
	end
	list[#list + 1] = handler
end

function K.HasConfigHandler(group)
	local list = handlers[group]
	return list ~= nil and #list > 0
end

-- Returns true when at least one handler applied the change live.
function K.NotifyConfigChange(group, option, key, value)
	local list = handlers[group]
	if not list or #list == 0 then return false end
	if reloadOptions[group] and reloadOptions[group][option] then return false end
	local applied = false
	for i = 1, #list do
		local ok, result = pcall(list[i], group, option, key, value)
		if ok then
			if result ~= false then
				applied = true
			end
		elseif C.General and C.General.DeveloperMode and K.Print then
			K.Print("config apply error (" .. tostring(group) .. "):", tostring(result))
		end
	end
	return applied
end

-- Debounced per-key apply (config drags/typing collapse into one call).
function K.ScheduleConfigApply(key, delay, fn)
	local token = (tokens[key] or 0) + 1
	tokens[key] = token
	K.Scheduler.After(delay or 0.1, function()
		if tokens[key] ~= token then return end
		tokens[key] = nil
		fn()
		if K.RefreshMoversVisibility then K.RefreshMoversVisibility() end
	end)
end
-- Registers a debounced live-apply handler for a config group.
-- opts.reload[option] = true keeps that option reload-only.
local liveSeq = 0
function K.RegisterConfigLive(group, apply, opts)
	if not apply then return end
	opts = opts or {}
	local reload = opts.reload or {}
	local only = opts.options
	local delay = opts.delay or 0.05
	for option in pairs(reload) do
		reloadOptions[group] = reloadOptions[group] or {}
		reloadOptions[group][option] = true
	end
	liveSeq = liveSeq + 1
	local key = opts.key or (group .. "Config" .. liveSeq)
	local pending, pendingOption = false, nil
	local runner = CreateFrame("Frame")
	runner:RegisterEvent("PLAYER_REGEN_ENABLED")
	runner:SetScript("OnEvent", function()
		if pending and not InCombatLockdown() then
			pending = false
			apply(pendingOption)
			if K.RefreshMoversVisibility then K.RefreshMoversVisibility() end
		end
	end)
	local function run(option)
		if not opts.immediate and InCombatLockdown and InCombatLockdown() then
			pending = true
			pendingOption = option
		else
			apply(option)
		end
	end
	K.OnConfigChange(group, function(_, option)
		if only and not only[option] then return false end
		if reload[option] then return false end
		if K.ScheduleConfigApply then
			K.ScheduleConfigApply(key, delay, function() run(option) end)
		else
			run(option)
		end
		return true
	end)
end

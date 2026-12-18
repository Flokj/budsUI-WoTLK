local K, C, L, _ = select(2, ...):unpack()

local function Init()

local _G = _G
local select = select
local pairs = pairs
local GetName, GetItem = GetName, GetItem
local GetItemInfo = GetItemInfo
local GetSpellInfo = GetSpellInfo

-- WoW 3.3.5: GetItemIcon doesn't exist, use GetItemInfo instead
local function GetItemIcon(link)
	local _, _, _, _, _, _, _, _, _, icon = GetItemInfo(link)
	return icon
end

-- Adds item icons to tooltips(Tipachu by Tuller)
local function setTooltipIcon(self, icon)
	local title = icon and _G[self:GetName().."TextLeft1"]
	if title then
		local text = title:GetText()
		if text then
			title:SetFormattedText("|T%s:30:30:0:0:64:64:5:59:5:59:%d|t %s", icon, 30, text)
		end
	end
end

local function newTooltipHooker(method, func)
	return function(tooltip)
		local modified = false

		tooltip:HookScript("OnTooltipCleared", function(self, ...)
			modified = false
		end)

		tooltip:HookScript(method, function(self, ...)
			if not modified then
				modified = true
				func(self, ...)
			end
		end)
	end
end

local hookItem = newTooltipHooker("OnTooltipSetItem", function(self, ...)
	if C.Tooltip.Enable ~= true or C.Tooltip.ItemIcon ~= true then return end
	local _, link = self:GetItem()
	if link then
		setTooltipIcon(self, GetItemIcon(link))
	end
end)

local hookSpell = newTooltipHooker("OnTooltipSetSpell", function(self, ...)
	if C.Tooltip.Enable ~= true or C.Tooltip.ItemIcon ~= true then return end
	local _, _, id = self:GetSpell()
	if id then
		setTooltipIcon(self, select(3, K.GetSpellInfo(id)))
	end
end)

for _, tooltip in pairs{GameTooltip, ItemRefTooltip, ItemRefShoppingTooltip1, ItemRefShoppingTooltip2, ShoppingTooltip1, ShoppingTooltip2} do
	hookItem(tooltip)
	hookSpell(tooltip)
end
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

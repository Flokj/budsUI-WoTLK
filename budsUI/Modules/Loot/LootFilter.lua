local K, C, L, _ = select(2, ...):unpack()

local function Init()

local select = select
local find = string.find
local GetItemInfo = GetItemInfo

-- Better loot filter
-- 0 = Poor, 1 = Common, 2 = Uncommon, 3 = Rare, 4 = Epic, 5 = Legendary, 6 = Artifact, 7 = Heirloom
function LootFilter(self, event, msg)
	if C.Loot.LootFilter ~= true then return false end
	local minRarity = C.Loot.FilterRarity or 3
	local itemID = select(3, find(msg, "item:(%d+):"))
	if not itemID then return false end
	local itemRarity = select(3, GetItemInfo(itemID))

	if (itemRarity and itemRarity < minRarity) and (find(msg, "receives") or find(msg, "gets") or find(msg, "creates")) then
		return true
	else
		return false
	end
end
ChatFrame_AddMessageEventFilter("CHAT_MSG_LOOT", LootFilter)
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

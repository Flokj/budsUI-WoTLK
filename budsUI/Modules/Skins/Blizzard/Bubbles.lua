local K, C, L, _ = select(2, ...):unpack()


local function Init()
if IsAddOnLoaded("BossEncounter2") then return end

local function dbg(...)
	if C.General and C.General.DeveloperMode then
		print("|cffff7d0abudsUI Bubbles:|r", ...)
	end
end

local BubbleLayer = K.BubbleLayer
if not BubbleLayer then
	dbg("K.BubbleLayer missing (load order!), aborting")
	return
end

dbg("consumer enabled (BubbleLayer + WorldChildren architecture)")

local find, gsub, sub, lower, match = string.find, string.gsub, string.sub, string.lower, string.match
local min, max = math.min, math.max

local GetPlayerInfoByGUID = GetPlayerInfoByGUID

local ICON_TAG_LIST = ICON_TAG_LIST
local ICON_LIST = ICON_LIST

local BACKDROP = {
	bgFile = C.Media.Blank,
	edgeFile = C.Media.Blizz,
	edgeSize = 14,
	insets = { left = 2.5, right = 2.5, top = 2.5, bottom = 2.5 }
}
local PADDING = 4
local BORDER_INSET = 2.5
local SENDER_GAP = 2

local function HideClientBubbleArt(info)
	if info.background then
		info.background:SetTexture(nil)
		info.background:Hide()
	end
	if info.edges then
		for i = 1, #info.edges do
			local region = info.edges[i]
			region:SetTexture(nil)
			region:Hide()
		end
	end
end

local function iconTagToTexture(tag)
	local index = ICON_TAG_LIST[lower(sub(tag, 2, -2))]
	return index and ICON_LIST[index] and (ICON_LIST[index] .. "0|t") or tag
end

local byte = string.byte
local GUID_PLAYER_BYTE = 48 -- ASCII '0'; exact donor value (FrostAtomUI PlateLayer.lua:16)

local function IsPlayerGUID(guid)
	-- Player guids carry type byte '0' (ASCII 48) at index 3; empty ("") returns nil so
	-- no invalid GetPlayerInfoByGUID call (monster bubbles carry guid="", would error).
	return guid ~= nil and byte(guid, 3) == GUID_PLAYER_BYTE
end

local function senderColor(info)
	-- Player-bubble sender name in class color; monsters/NPCs use bubble text color.
	local guid = info.guid
	if guid and IsPlayerGUID(guid) then
		local _, class = GetPlayerInfoByGUID(guid)
		if class then
			local color = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class]
			if color then
				return color.r, color.g, color.b
			end
		end
	end
	return info.r, info.g, info.b
end

local function layout(bubble, info)
	local text, sender = bubble.text, bubble.sender
	if not text then
		return
	end
	local r, g, b = info.r, info.g, info.b

	text:SetFont(C.Media.Font, C.General.BubbleFontSize or C.Media.Font_Size, C.Media.Font_Style)
	text:SetTextColor(r, g, b)

	local senderWidth, senderHeight = 0, 0
	if C.Chat.BubbleShowSender and info.sender then
		sender:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
		sender:SetText(match(info.sender, "^[^%-]+"))
		sender:SetTextColor(senderColor(info))
		sender:Show()
		senderWidth, senderHeight = sender:GetStringWidth(), sender:GetStringHeight() + SENDER_GAP
	else
		sender:Hide()
	end

	text:SetWidth(0)
	text:SetWidth(max(min(text:GetStringWidth(), C.Chat.BubbleMaxWidth or 300), senderWidth))

	local inset = PADDING + BORDER_INSET
	-- 3.3.5: the client sets the bubble's points only once and afterwards moves just the text
	bubble:ClearAllPoints()
	bubble:SetPoint("BOTTOMLEFT", text, -inset, -inset)
	bubble:SetPoint("TOPRIGHT", text, inset, inset + senderHeight)

	local noBackdrop = C.General.BubbleBackdrop == true
	if noBackdrop then
		HideClientBubbleArt(info)
	end
	if not noBackdrop then
		local backdropColor = C.Media.Backdrop_Color
		bubble:SetBackdropColor(backdropColor[1], backdropColor[2], backdropColor[3], backdropColor[4])
		if C.Chat.BubbleTypeBorder then
			bubble:SetBackdropBorderColor(r, g, b)
		else
			local borderColor = C.Media.Border_Color
			bubble:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4])
		end
	end
end

local function onShown(bubble, info)
	if C.Skins.ChatBubble ~= true then return end
	if not bubble.sender then
		return
	end
	-- NOTE: takePending already ran in BubbleLayer.onShow; do NOT takePending again
	-- here -- the text may be rewritten below and would no longer match.
	local text = bubble.text
	local message = text:GetText() or ""
	if find(message, "{", 1, true) then
		text:SetText((gsub(message, "%b{}", iconTagToTexture)))
	end
	dbg("onShown:", "sender =", tostring(info.sender), "text =", (text:GetText() or ""):sub(1, 40))
	layout(bubble, info)
end

local function setupBubble(bubble, info)
	if C.Skins.ChatBubble ~= true then return end
	local text = info.text
	if not text then
		dbg("setupBubble skipped: no FontString")
		return
	end
	dbg("setupBubble, text =", (text:GetText() or ""):sub(1, 40))
	if info.tail then
		info.tail:SetTexture(nil)
		info.tail:Hide()
	end
	HideClientBubbleArt(info)
	-- 3.3.5: SetBackdrop destroys the client's backdrop regions; info.background and info.edges die
	if C.General.BubbleBackdrop == true then
		bubble:SetBackdrop(nil)
		bubble.__budsNoBackdrop = true
	else
		bubble:SetBackdrop(BACKDROP)
		bubble.__budsNoBackdrop = false
	end

	text:SetShadowColor(0, 0, 0, 1)
	text:SetShadowOffset(1, -1)
	text:SetJustifyH("LEFT")

	local sender = bubble:CreateFontString(nil, "OVERLAY")
	sender:SetPoint("BOTTOMLEFT", text, "TOPLEFT", 0, SENDER_GAP)
	sender:SetJustifyH("LEFT")
	sender:SetWordWrap(false)
	sender:Hide()

	bubble.text = text
	bubble.sender = sender
end

local function relayout()
	if C.Skins.ChatBubble ~= true then return end
	local bubbles = BubbleLayer.bubbles
	for i = 1, #bubbles do
		local bubble = bubbles[i]
		local info = BubbleLayer.GetInfo(bubble)
		if bubble.sender and info and info.shown then
			layout(bubble, info)
		end
	end
end

K.BubbleRelayout = relayout

BubbleLayer.Register({ created = setupBubble, shown = onShown })

local configWatch = CreateFrame("Frame")
configWatch:RegisterEvent("CVAR_UPDATE")
configWatch:SetScript("OnEvent", function(_, _, cvar)
	if cvar == "chatBubbles" or cvar == "chatBubblesParty" then
		relayout()
	end
end)
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

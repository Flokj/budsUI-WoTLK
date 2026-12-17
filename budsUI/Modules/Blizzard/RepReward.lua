local K, C, L, _ = select(2, ...):unpack()

local function Init()

local pairs = pairs
local floor = math.floor
local CreateFrame = CreateFrame
local UnitRace = UnitRace
local GetFactionInfo = GetFactionInfo
local GetQuestLogSelection = GetQuestLogSelection
local GetQuestLogTitle = GetQuestLogTitle
local GetNumQuestLogRewardFactions = GetNumQuestLogRewardFactions
local GetTitleText = GetTitleText
local GetQuestLogRewardFactionInfo = GetQuestLogRewardFactionInfo
local GetFactionInfoByID = GetFactionInfoByID
local GetNumFactions = GetNumFactions

local questIndex, questName, numRewFactions
local updateInterval = 1.0
local timeSinceLastUpdate = 0

function CalcBonusRep(factionName)
	local bonusRep = 0
	local buffs = {
		-- setting the defaults to false so that you can start out assuming the player doesn't have the buff
		["Spirit of Sharing"] = {faction = "all", bonusAmt = 0.1},
		["Grim Visage"] = {faction = "all", bonusAmt = 0.1},
		["Nazgrel's Fervor"] = {faction = "Thrallmar", bonusAmt = 0.10},
		["Trollbane's Command"] = {faction = "Honor Hold", bonusAmt = 0.10},
		["A'dal's Song of Battle"] = {faction = "Sha'tar", bonusAmt = 0.10},
		["WHEE!"] = {faction = "all", bonusAmt = 0.10},
	}

	for buff, buffInfo in pairs(buffs) do
		if UnitBuff("player", buff) then
			if buffInfo.faction == "all" or buffInfo.faction == factionName then
				bonusRep = bonusRep + buffInfo.bonusAmt
			end
		end
	end

	local _, raceEn = UnitRace("player")
	if raceEn == "Human" then
		bonusRep = bonusRep + 0.1
	end
	return bonusRep
end

local factionCommendationCache = {}
local function UpdateCommendationCache()
	for i = 1, GetNumFactions() do
		local name, _, _, _, _, _, _, _, _, _, _, _, _, _, hasBonusRepGain = GetFactionInfo(i)
		if name then
			factionCommendationCache[name] = hasBonusRepGain and 2 or 1
		end
	end
end

function CalcBonusRepCommendation(factionName)
	return factionCommendationCache[factionName] or 1
end

function ShowReputations()
	local stringRep
	local numRewFactions = 0
	if QuestLogFrame:IsVisible() or QuestLogDetailFrame:IsVisible() then
		questIndex = GetQuestLogSelection()
		questName = GetQuestLogTitle(questIndex)
		numRewFactions = GetNumQuestLogRewardFactions()
	elseif QuestFrameDetailPanel:IsVisible() or QuestFrameRewardPanel:IsVisible() then
		questIndex = nil
		questName = GetTitleText()
		numRewFactions = GetNumQuestLogRewardFactions()
	end
	if questName then
		local foundRep = false
		local factionId, amtRep, factionName, isHeader, hasRep, bonusRep, bonusRepCommendation, amtBonus, amtBase, stringRepColor1, stringRepColor2, stringRepLine
		for i = 1, numRewFactions do
			factionId, amtBase = GetQuestLogRewardFactionInfo(i)
			if factionId and amtBase then
				factionName, _, _, _, _, _, _, _, isHeader, _, hasRep = GetFactionInfoByID(factionId)
				if factionName and (not isHeader or hasRep) then
					foundRep = true
					amtBase = floor(amtBase / 100)
					bonusRep = CalcBonusRep(factionName)
					bonusRepCommendation = CalcBonusRepCommendation(factionName)
					if factionName == "Cenarion Circle" or factionName == "Timbermaw Hold" or factionName == "Argent Dawn" then
						amtBase = amtBase * 2
					elseif factionName == "Thorium Brotherhood" then
						amtBase = amtBase * 4
					end
					amtRep = floor((amtBase * (1 + bonusRep)) * bonusRepCommendation)
					amtBonus = amtRep - amtBase
					if amtBase < 0 then
						stringRepColor1 = "|cff621a00"
						stringRepColor2 = "|r"
					else
						stringRepColor1 = ""
						stringRepColor2 = ""
					end

					stringRepLine = factionName..": "..stringRepColor1..amtRep..stringRepColor2
					if amtBonus ~= 0 then
						stringRepLine = stringRepLine.."\n"..stringRepColor1.." ("..amtBase.." base + "..amtBonus.." bonus)"..stringRepColor2
					end
					if stringRep then
						stringRep = stringRep.."\n\n"..stringRepLine
					else
						stringRep = stringRepLine
					end
					stringRepLine = nil
				end
			end
		end
		if not foundRep then
			stringRep = "No Reputations Reward"
		end
	end
	return stringRep, numRewFactions
end

local ReputationsTitleFrame = CreateFrame("Frame")
ReputationsTitleFrame:SetSize(288, 20)
ReputationsTitleFrame.text = ReputationsTitleFrame:CreateFontString(nil, "ARTWORK", "QuestFont_Shadow_Huge")
ReputationsTitleFrame.text:SetAllPoints(true)
ReputationsTitleFrame.text:SetJustifyH("LEFT")
ReputationsTitleFrame.text:SetJustifyV("TOP")
ReputationsTitleFrame.text:SetTextColor(0, 0, 0, 1)

local ReputationsDetailFrame = CreateFrame("Frame")
ReputationsDetailFrame:SetSize(288, 200)
ReputationsDetailFrame.text = ReputationsDetailFrame:CreateFontString(nil, "ARTWORK", "QuestFontNormalSmall")
ReputationsDetailFrame.text:SetAllPoints(true)
ReputationsDetailFrame.text:SetJustifyH("LEFT")
ReputationsDetailFrame.text:SetJustifyV("TOP")
ReputationsDetailFrame.text:SetTextColor(0, 0, 0, 1)

local function Reputations_ShowTitle()
	if QuestInfoRewardsHeader then
		local r, g, b = QuestInfoRewardsHeader:GetTextColor()
		if r and g and b then
			ReputationsTitleFrame.text:SetTextColor(r, g, b)
		end
	end
	ReputationsTitleFrame.text:SetText("Reputations")
	return ReputationsTitleFrame
end

ReputationsTitleFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
ReputationsTitleFrame:RegisterEvent("UPDATE_FACTION")
ReputationsTitleFrame:SetScript("OnEvent", UpdateCommendationCache)
UpdateCommendationCache()

local function Reputations_ShowDetail()
	local stringRep, numRepFactions = ShowReputations()
	local windowSize
	if QuestInfoDescriptionText then
		local r, g, b = QuestInfoDescriptionText:GetTextColor()
		if r and g and b then
			ReputationsDetailFrame.text:SetTextColor(r, g, b)
		end
	end
	if numRepFactions then
		windowSize = numRepFactions * 30 + 20
		ReputationsDetailFrame:SetSize(288, windowSize)
	end
	ReputationsDetailFrame.text:SetText(stringRep or "")
	return ReputationsDetailFrame
end

local TEMPLATES = { QUEST_TEMPLATE_LOG, QUEST_TEMPLATE_DETAIL2, QUEST_TEMPLATE_REWARD }

local function ApplyRepReward()
	local enabled = C.Blizzard.Reputations == true
	for t = 1, #TEMPLATES do
		local elements = TEMPLATES[t] and TEMPLATES[t].elements
		if elements then
			local titleIdx
			for idx = 1, #elements do
				if elements[idx] == Reputations_ShowTitle then
					titleIdx = idx
					break
				end
			end
			if enabled then
				if not titleIdx then
					local posSpacer = 0
					for idx = #elements - 2, 1, -3 do
						if elements[idx] == QuestInfo_ShowSpacer then
							posSpacer = idx
							break
						end
					end
					local pos = posSpacer > 0 and posSpacer or (#elements + 1)
					table.insert(elements, pos, Reputations_ShowTitle)
					table.insert(elements, pos + 1, 0)
					table.insert(elements, pos + 2, -10)
					table.insert(elements, pos + 3, Reputations_ShowDetail)
					table.insert(elements, pos + 4, 0)
					table.insert(elements, pos + 5, -5)
				end
			elseif titleIdx then
				for k = 1, 6 do
					table.remove(elements, titleIdx)
				end
			end
		end
	end
end
K.RepReward_Apply = ApplyRepReward
if K.RegisterConfigLive then
	K.RegisterConfigLive("Blizzard", function()
		if K.RepReward_Apply then K.RepReward_Apply() end
	end, { options = { Reputations = true } })
end
ApplyRepReward()
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

local K, C, L, _ = select(2, ...):unpack()

local GossipCards = K.GossipCards
if not GossipCards then return end

local ClassIcons = K.ClassIcons
local GetRealmName, UnitName = GetRealmName, UnitName
local ipairs, tonumber, wipe = ipairs, tonumber, wipe
local max, min = math.max, math.min
local format = string.format
local tinsert, tremove, tsort = table.insert, table.remove, table.sort

local NPC_NAME = "Arena Spectator"
local INK = GossipCards.INK
local DIM_ALPHA = GossipCards.DIM_ALPHA
local ICON_TRIM = ClassIcons.TRIM
local createText = GossipCards.CreateText

local function SetShown(region, shown)
	if shown then
		region:Show()
	else
		region:Hide()
	end
end

local function trim(text)
	return text:match("^%s*(.-)%s*$")
end

local WARMANE_REALMS = {
	Blackrock = true,
	Frostmourne = true,
	Icecrown = true,
	Lordaeron = true,
	Onyxia = true,
}
local realm = (GetRealmName() or ""):match("^%S+") or ""

-- WoWCircle layout: bracket rows, then one row per live match with class icons
local CIRCLE_ICON_SIZE = 17
local CIRCLE_ICON_GAP = 1
local CIRCLE_VS_GAP = 6
local CIRCLE_BRACKET_HEIGHT = 44
local CIRCLE_BRACKET_GAP = 8
local CIRCLE_BRACKET_LABEL_SIZE = 17
local CIRCLE_BRACKET_COUNT_SIZE = 12
local CIRCLE_BRACKET_COUNT_X = 8
local CIRCLE_BRACKET_COUNT_Y = 6
local CIRCLE_MATCH_HEIGHT = 27
local CIRCLE_MATCH_GAP = 4
local CIRCLE_MATCH_PADDING = 8
local CIRCLE_MATCH_RATING_SIZE = 14
local CIRCLE_MATCH_VS_SIZE = 11
local CIRCLE_BRACKET_PATTERN = "^%s*(.-)%s*%-%s*Spectators count:%s*(%d+)%s*$"
local CIRCLE_NAV_ORDER = { Back = 1, Refresh = 2 }

local CLASS_SUFFIXES = {
	warrior = "WARRIOR",
	paladin = "PALADIN",
	pala = "PALADIN",
	hunter = "HUNTER",
	hunt = "HUNTER",
	rogue = "ROGUE",
	priest = "PRIEST",
	deathknight = "DEATHKNIGHT",
	dk = "DEATHKNIGHT",
	shaman = "SHAMAN",
	mage = "MAGE",
	warlock = "WARLOCK",
	lock = "WARLOCK",
	druid = "DRUID",
}

local SPEC_NAMES = {
	DEATHKNIGHT = { "blood", "frost", "unholy" },
	DRUID = { "balance", "feral", "restoration" },
	HUNTER = { "beastmastery", "marksmanship", "survival" },
	MAGE = { "arcane", "fire", "frost" },
	PALADIN = { "holy", "protection", "retribution" },
	PRIEST = { "discipline", "holy", "shadow" },
	ROGUE = { "assassination", "combat", "subtlety" },
	SHAMAN = { "elemental", "enhancement", "restoration" },
	WARLOCK = { "affliction", "demonology", "destruction" },
	WARRIOR = { "arms", "fury", "protection" },
}

local SPEC_ALIASES = {
	HUNTER = { bm = 1, mm = 2, sv = 3 },
}

local HEALER_SPECS = {
	DRUID = { [3] = true },
	PALADIN = { [1] = true },
	PRIEST = { [1] = true, [2] = true },
	SHAMAN = { [3] = true },
}

local suffixes = {}
for suffix in pairs(CLASS_SUFFIXES) do
	tinsert(suffixes, suffix)
end
tsort(suffixes, function(a, b)
	return #a > #b
end)

local function parseSpec(class, prefix)
	if prefix == "" then
		return nil
	end
	local aliases = SPEC_ALIASES[class]
	if aliases and aliases[prefix] then
		return aliases[prefix]
	end
	for index, name in ipairs(SPEC_NAMES[class]) do
		if name:sub(1, #prefix) == prefix then
			return index
		end
	end
end

local function parsePlayer(token)
	local lower = token:lower()
	for _, suffix in ipairs(suffixes) do
		if #lower > #suffix and lower:sub(-#suffix) == suffix or lower == suffix then
			local class = CLASS_SUFFIXES[suffix]
			local spec = parseSpec(class, lower:sub(1, -#suffix - 1))
			local healers = HEALER_SPECS[class]
			return {
				class = class,
				spec = spec,
				specName = spec and SPEC_NAMES[class][spec],
				healer = spec and healers and healers[spec] or false,
			}
		end
	end
end

local function comparePlayers(a, b)
	if a.healer ~= b.healer then
		return b.healer
	end
	if a.class ~= b.class then
		return a.class < b.class
	end
	if not a.specName or not b.specName then
		return a.specName ~= nil and b.specName == nil
	end
	return a.specName < b.specName
end

local function parseTeam(text)
	local team = {}
	for token in text:gmatch("%S+") do
		local player = parsePlayer(token)
		if not player then
			return nil
		end
		tinsert(team, player)
	end
	if #team == 0 then
		return nil
	end
	tsort(team, comparePlayers)
	return team
end

local function parseCircleMatch(text)
	local players1, rating1, players2, rating2 = text:match("^%s*(.-)%s*%[(%d+)%]%s*%-%s*(.-)%s*%[(%d+)%]%s*$")
	if not players1 then
		return nil
	end
	local team1, team2 = parseTeam(players1), parseTeam(players2)
	if team1 and team2 then
		rating1, rating2 = tonumber(rating1), tonumber(rating2)
		if rating2 > rating1 then
			return team2, rating2, team1, rating1
		end
		return team1, rating1, team2, rating2
	end
end

local function compareCircleMatches(a, b)
	if a.spectatorRating ~= b.spectatorRating then
		return a.spectatorRating > b.spectatorRating
	end
	if a.spectatorRatingLow ~= b.spectatorRatingLow then
		return a.spectatorRatingLow > b.spectatorRatingLow
	end
	return a:GetID() < b:GetID()
end

local function createCircleBracket(bracket)
	bracket.label = createText(bracket, CIRCLE_BRACKET_LABEL_SIZE)
	bracket.label:SetPoint("CENTER")
	bracket.count = createText(bracket, CIRCLE_BRACKET_COUNT_SIZE, DIM_ALPHA)
	bracket.count:SetPoint("BOTTOMRIGHT", -CIRCLE_BRACKET_COUNT_X, CIRCLE_BRACKET_COUNT_Y)
end

local function createCircleMatch(match)
	match.left = createText(match, CIRCLE_MATCH_RATING_SIZE)
	match.left:SetPoint("LEFT", CIRCLE_MATCH_PADDING, 0)
	match.right = createText(match, CIRCLE_MATCH_RATING_SIZE)
	match.right:SetPoint("RIGHT", -CIRCLE_MATCH_PADDING, 0)
	match.vs = createText(match, CIRCLE_MATCH_VS_SIZE, DIM_ALPHA)
	match.vs:SetPoint("CENTER")
	match.vs:SetText("vs")
	match.icons = {}
end

local function getCircleIcon(match, index)
	local icon = match.icons[index]
	if not icon then
		icon = match:CreateTexture(nil, "ARTWORK")
		icon:SetSize(CIRCLE_ICON_SIZE, CIRCLE_ICON_SIZE)
		match.icons[index] = icon
	end
	return icon
end

local function setCircleIcon(icon, player)
	ClassIcons.SetClassTexture(icon, player.class, player.spec)
	if player.spec then
		icon:SetTexCoord(ICON_TRIM, 1 - ICON_TRIM, ICON_TRIM, 1 - ICON_TRIM)
	end
	icon:Show()
end

local function layoutCircleTeam(match, team, first, point, relativePoint, direction)
	local anchor = match.vs
	local count = #team
	for i = 1, count do
		local icon = getCircleIcon(match, first + i - 1)
		setCircleIcon(icon, team[direction > 0 and i or count - i + 1])
		icon:ClearAllPoints()
		icon:SetPoint(point, anchor, relativePoint, direction * (i == 1 and CIRCLE_VS_GAP or CIRCLE_ICON_GAP), 0)
		anchor = icon
	end
end

local function showCircleMatch(button, team1, rating1, team2, rating2)
	local match = GossipCards.ShowCard(button, createCircleMatch, CIRCLE_MATCH_HEIGHT, CIRCLE_MATCH_GAP)
	match.left:SetText(rating1)
	match.right:SetText(rating2)
	layoutCircleTeam(match, team1, 1, "RIGHT", "LEFT", -1)
	layoutCircleTeam(match, team2, #team1 + 1, "LEFT", "RIGHT", 1)
	for i = #team1 + #team2 + 1, #match.icons do
		match.icons[i]:Hide()
	end
end

local function showCircleBracket(button, name, count)
	local bracket = GossipCards.ShowCard(button, createCircleBracket, CIRCLE_BRACKET_HEIGHT, CIRCLE_BRACKET_GAP)
	bracket.label:SetText(name)
	bracket.count:SetText(count)
end

local circleRows, circleMatchRows, circleMatchSlots = {}, {}, {}

local function circleSchema(buttons)
	wipe(circleRows)
	wipe(circleMatchRows)
	wipe(circleMatchSlots)
	for _, button in ipairs(buttons) do
		local text = button.type == "Gossip" and button:GetText() or ""
		if CIRCLE_NAV_ORDER[text] then
			GossipCards.AddNav(button, text, CIRCLE_NAV_ORDER[text])
		else
			tinsert(circleRows, button)
			local bracket, count = text:match(CIRCLE_BRACKET_PATTERN)
			if bracket then
				showCircleBracket(button, bracket, count)
			else
				local team1, rating1, team2, rating2 = parseCircleMatch(text)
				if team1 then
					showCircleMatch(button, team1, rating1, team2, rating2)
					button.spectatorRating = rating1
					button.spectatorRatingLow = rating2
					tinsert(circleMatchRows, button)
					tinsert(circleMatchSlots, #circleRows)
				end
			end
		end
	end

	tsort(circleMatchRows, compareCircleMatches)
	for i, slot in ipairs(circleMatchSlots) do
		circleRows[slot] = circleMatchRows[i]
	end
	return circleRows
end

-- Warmane layout: live/replay grids, then live matches and replay entries
local LIVE_INK = { 0.62, 0.1, 0.05 }
local GRID_COLUMNS = 2
local GRID_HEIGHT = 30
local GRID_GAP = 6
local GRID_LABEL_SIZE = 15
local GRID_DOT_SIZE = 7
local GRID_DOT_GAP = 7
local GRID_NOTE_SIZE = 10
local GRID_NOTE_X = 6
local GRID_NOTE_Y = 4
local ACTION_HEIGHT = 26
local ACTION_GAP = 6
local ACTION_PADDING = 12
local ACTION_TEXT_X = 34
local ACTION_TEXT_SIZE = 13
local ACTION_GLYPH_SIZE = 13
local MATCH_GAP = 4
local MATCH_PADDING = 8
local MATCH_RATING_SIZE = 14
local MATCH_REALM_SIZE = 9
local MATCH_REALM_GAP = 1
local MATCH_VS_SIZE = 11
local MATCH_VS_GAP = 12
local MATCH_NAMES_X = 46
local MATCH_NAME_SIZE = 11
local LIVE_LINE_HEIGHT = 13
local LIVE_PADDING = 7
local LIVE_MAX_NAMES = 5
local REPLAY_HEIGHT = 27
local REPLAY_RATING_SIZE = 13
local EMPTY_HEIGHT = 44
local EMPTY_SIZE = 13
local LIVE_PATTERN = "^%((%d+)%)%s*(.-)%s+%-VS%-%s+(.-)%s*%((%d+)%)$"
local REPLAY_PATTERN = "^%((%d+)%)%s*'(.*)'%s+VS%s+'(.*)'%s*%((%d+)%)$"
local LIVE_BRACKET_PATTERN = "^Spectate live (.+)$"
local TOP_BRACKET_PATTERN = "^Replay top (.-) of the last (%d+) hours$"

local WM_SECTION_LIVE, WM_SECTION_REPLAYS = 1, 2

local WM_NAVS = {
	Back = { BACK, 1 },
	["Previous Page"] = { PREV, 2 },
	["Next Page"] = { NEXT, 3 },
}
local WM_PAGE_STEPS = { ["Previous Page"] = -1, ["Next Page"] = 1 }

local WM_ACTIONS = {
	["Spectate live games by Player Name"] = {
		kind = "live",
		byName = true,
		section = WM_SECTION_LIVE,
		order = 1,
		label = L_GOSSIP_FIND_BY_NAME or "Find by player name",
		glyph = "magnifying-glass",
	},
	["Replay list by Player Name"] = {
		kind = "replays",
		byName = true,
		section = WM_SECTION_REPLAYS,
		order = 1,
		label = L_GOSSIP_FIND_BY_NAME or "Find by player name",
		glyph = "magnifying-glass",
	},
	["Replay a Match ID"] = {
		kind = "replay",
		section = WM_SECTION_REPLAYS,
		order = 2,
		label = L_GOSSIP_OPEN_BY_ID or "Open by match ID",
		glyph = "play",
	},
}

local WM_BRACKET_LABELS = {
	["2vs2"] = "2v2",
	["3vs3"] = "3v3",
	["5vs5"] = "5v5",
	["Solo Queue"] = "SoloQ",
	["Rated Battlegrounds"] = "RBG",
}

local WM_SECTION_TITLES = {
	[WM_SECTION_LIVE] = L_GOSSIP_LIVE_GAMES or "Live games",
	[WM_SECTION_REPLAYS] = L_GOSSIP_REPLAYS or "Replays",
}

local REALMS = {
	Blackrock = true,
	Frostmourne = true,
	Icecrown = true,
	Lordaeron = true,
	Onyxia = true,
}
REALMS[realm] = true

local function bracketLabel(text)
	text = text:gsub("%s+games$", "")
	return WM_BRACKET_LABELS[text] or text
end

local function parseOption(text)
	local action = WM_ACTIONS[text]
	if action then
		return action
	end
	local bracket = text:match(LIVE_BRACKET_PATTERN)
	if bracket then
		return { kind = "live", section = WM_SECTION_LIVE, order = 0, label = bracketLabel(bracket), grid = true }
	end
	local hours
	bracket, hours = text:match(TOP_BRACKET_PATTERN)
	if bracket then
		return {
			kind = "top",
			section = WM_SECTION_REPLAYS,
			order = 0,
			label = bracketLabel(bracket),
			hours = tonumber(hours),
			grid = true,
		}
	end
end

local function parseSide(text)
	local side = { names = {} }
	for word in text:gmatch("%S+") do
		tinsert(side.names, word)
	end
	if #side.names > 1 and REALMS[side.names[1]] then
		side.realm = tremove(side.names, 1)
	end
	return side
end

local function parseLive(text)
	local rating1, side1, side2, rating2 = text:match(LIVE_PATTERN)
	if not rating1 then
		return nil
	end
	side1, side2 = parseSide(side1), parseSide(side2)
	side1.rating, side2.rating = tonumber(rating1), tonumber(rating2)
	if #side1.names == 0 or #side2.names == 0 then
		return nil
	end
	if side2.rating > side1.rating then
		return side2, side1
	end
	return side1, side2
end

local function createGrid(grid)
	grid.label = createText(grid, GRID_LABEL_SIZE)
	grid.dot = K.CreateGlyph(grid, "circle", GRID_DOT_SIZE)
	grid.dot:SetTextColor(LIVE_INK[1], LIVE_INK[2], LIVE_INK[3])
	grid.dot:SetPoint("RIGHT", grid.label, "LEFT", -GRID_DOT_GAP, 0)
	grid.note = createText(grid, GRID_NOTE_SIZE, DIM_ALPHA)
	grid.note:SetPoint("BOTTOMRIGHT", -GRID_NOTE_X, GRID_NOTE_Y)
end

local function createAction(action)
	action.glyph = K.CreateGlyph(action, "angle-right", ACTION_GLYPH_SIZE)
	action.glyph:SetTextColor(INK[1], INK[2], INK[3])
	action.glyph:SetPoint("CENTER", action, "LEFT", ACTION_PADDING + ACTION_GLYPH_SIZE / 2, 0)
	action.label = createText(action, ACTION_TEXT_SIZE)
	action.label:SetPoint("LEFT", ACTION_TEXT_X, 0)
	action.label:SetPoint("RIGHT", -ACTION_PADDING, 0)
	action.label:SetJustifyH("LEFT")
	action.label:SetWordWrap(false)
end

local function showGrid(button, option)
	local grid = GossipCards.ShowCard(button, createGrid, GRID_HEIGHT, GRID_GAP)
	local live = option.kind == "live"
	grid.label:SetText(option.label)
	grid.label:ClearAllPoints()
	grid.label:SetPoint("CENTER", live and (GRID_DOT_SIZE + GRID_DOT_GAP) / 2 or 0, 0)
	SetShown(grid.dot, live)
	grid.note:SetText(option.hours and format(L_GOSSIP_HOURS or "%d h", option.hours) or "")
	GossipCards.SetColumns(button, GRID_COLUMNS)
end

local function showAction(button, label, glyph, gap)
	local action = GossipCards.ShowCard(button, createAction, ACTION_HEIGHT, gap or ACTION_GAP)
	K.SetGlyph(action.glyph, glyph or "angle-right")
	action.label:SetText(label)
end

local function createSide(view, point, sign)
	local side = { point = point, sign = sign, texts = {} }
	side.rating = createText(view, MATCH_RATING_SIZE)
	side.realm = createText(view, MATCH_REALM_SIZE, DIM_ALPHA)
	side.realm:SetPoint("TOP" .. point, side.rating, "BOTTOM" .. point, 0, -MATCH_REALM_GAP)
	return side
end

local function createVs(view)
	view.vs = createText(view, MATCH_VS_SIZE, DIM_ALPHA)
	view.vs:SetPoint("CENTER")
	view.vs:SetText("vs")
end

local function createLive(live)
	createVs(live)
	live.sides = { createSide(live, "LEFT", 1), createSide(live, "RIGHT", -1) }
end

local function getName(view, side, index)
	local name = side.texts[index]
	if not name then
		name = createText(view, MATCH_NAME_SIZE)
		name:SetJustifyH(side.sign > 0 and "RIGHT" or "LEFT")
		name:SetWordWrap(false)
		side.texts[index] = name
	end
	return name
end

local function layoutSide(view, side, data, lines)
	local dataRealm = data.realm
	side.rating:ClearAllPoints()
	side.rating:SetPoint(side.point, MATCH_PADDING * side.sign, dataRealm and (MATCH_REALM_SIZE + MATCH_REALM_GAP) / 2 or 0)
	side.rating:SetText(data.rating > 0 and data.rating or "")
	side.realm:SetText(dataRealm or "")
	SetShown(side.realm, dataRealm)

	local count = #data.names
	local visible = min(count, lines)
	local shown = count > lines and lines - 1 or count
	local inner = side.sign > 0 and "RIGHT" or "LEFT"
	for i = 1, max(visible, #side.texts) do
		local name = getName(view, side, i)
		if i <= visible then
			local y = ((visible + 1) / 2 - i) * LIVE_LINE_HEIGHT
			name:ClearAllPoints()
			name:SetPoint(inner, view, "CENTER", -MATCH_VS_GAP * side.sign, y)
			name:SetPoint(side.point, view, side.point, MATCH_NAMES_X * side.sign, y)
			if i <= shown then
				name:SetText(data.names[i])
				name:SetAlpha(1)
			else
				name:SetText("+" .. (count - shown))
				name:SetAlpha(DIM_ALPHA)
			end
			name:Show()
		else
			name:Hide()
		end
	end
end

local function showLive(button, side1, side2)
	local lines = min(max(#side1.names, #side2.names), LIVE_MAX_NAMES)
	local height = lines * LIVE_LINE_HEIGHT + LIVE_PADDING * 2
	local live = GossipCards.ShowCard(button, createLive, height, MATCH_GAP)
	layoutSide(live, live.sides[1], side1, lines)
	layoutSide(live, live.sides[2], side2, lines)
end

local function createReplay(replay)
	createVs(replay)
	replay.sides = {}
	for i, point in ipairs({ "LEFT", "RIGHT" }) do
		local sign = i == 1 and 1 or -1
		local side = {}
		side.rating = createText(replay, REPLAY_RATING_SIZE)
		side.rating:SetPoint(point, MATCH_PADDING * sign, 0)
		side.team = createText(replay, MATCH_NAME_SIZE)
		side.team:SetPoint(point, MATCH_NAMES_X * sign, 0)
		side.team:SetPoint(sign > 0 and "RIGHT" or "LEFT", replay, "CENTER", -MATCH_VS_GAP * sign, 0)
		side.team:SetJustifyH(sign > 0 and "RIGHT" or "LEFT")
		side.team:SetWordWrap(false)
		replay.sides[i] = side
	end
end

local function showReplay(button, rating1, team1, rating2, team2)
	local replay = GossipCards.ShowCard(button, createReplay, REPLAY_HEIGHT, MATCH_GAP)
	replay.sides[1].rating:SetText(rating1 ~= "0" and rating1 or "")
	replay.sides[1].team:SetText(team1)
	replay.sides[2].rating:SetText(rating2 ~= "0" and rating2 or "")
	replay.sides[2].team:SetText(team2)
end

local function createEmpty(empty)
	empty.label = createText(empty, EMPTY_SIZE, DIM_ALPHA)
	empty.label:SetPoint("CENTER")
end

local function showEmpty(button, text)
	local empty = GossipCards.ShowCard(button, createEmpty, EMPTY_HEIGHT, MATCH_GAP, true)
	empty.label:SetText(text)
end

local wmOptions = {}
local wmPageSteps = {}
local wmContext, wmSearched
local wmPage = 1

hooksecurefunc("SelectGossipOption", function(index, code)
	if UnitName("npc") ~= NPC_NAME then
		return
	end
	local option = wmOptions[index]
	if option then
		wmContext, wmSearched, wmPage = option, code, 1
	elseif wmPageSteps[index] then
		wmPage = max(1, wmPage + wmPageSteps[index])
	end
end)

local function listTitle()
	if not wmContext then
		return nil
	end
	local kind = wmContext.kind
	if wmContext.byName then
		if not wmSearched or wmSearched == "" then
			return nil
		end
		return format(kind == "live" and (L_GOSSIP_LIVE_TITLE or "Live: %s") or (L_GOSSIP_REPLAYS_TITLE or "Replays: %s"), wmSearched)
	elseif kind == "live" then
		return format(L_GOSSIP_LIVE_TITLE or "Live: %s", wmContext.label)
	elseif kind == "top" then
		return format(L_GOSSIP_TOP_REPLAYS or "Top replays: %s", wmContext.label)
	end
end

local wmRows, wmEntries, wmMatches, wmOthers = {}, {}, {}, {}

local function compareEntries(a, b)
	if a.option.section ~= b.option.section then
		return a.option.section < b.option.section
	end
	if a.option.order ~= b.option.order then
		return a.option.order < b.option.order
	end
	return a.index < b.index
end

local function compareLiveMatches(a, b)
	if a.high ~= b.high then
		return a.high > b.high
	end
	if a.low ~= b.low then
		return a.low > b.low
	end
	return a.button:GetID() < b.button:GetID()
end

local function showRoot()
	tsort(wmEntries, compareEntries)
	local section
	for _, entry in ipairs(wmEntries) do
		local option, button = entry.option, entry.button
		if option.grid then
			showGrid(button, option)
		else
			showAction(button, option.label, option.glyph)
		end
		if option.section ~= section then
			section = option.section
			GossipCards.SetSection(button, WM_SECTION_TITLES[section])
		end
		tinsert(wmRows, button)
	end
	for _, button in ipairs(wmOthers) do
		tinsert(wmRows, button)
	end
end

local function showList()
	tsort(wmMatches, compareLiveMatches)
	for _, match in ipairs(wmMatches) do
		tinsert(wmRows, match.button)
	end
	for _, button in ipairs(wmOthers) do
		tinsert(wmRows, button)
	end
	local title = listTitle()
	if title then
		GossipCards.SetTitle(title, wmPage > 1 and format(L_GOSSIP_PAGE or "page %d", wmPage) or nil)
	end
end

local function warmaneSchema(buttons)
	wipe(wmRows)
	wipe(wmEntries)
	wipe(wmMatches)
	wipe(wmOthers)
	wipe(wmOptions)
	wipe(wmPageSteps)
	local back
	for index, button in ipairs(buttons) do
		local text = button.type == "Gossip" and trim(button:GetText() or "") or ""
		local option = parseOption(text)
		if option then
			wmOptions[button:GetID()] = option
			tinsert(wmEntries, { option = option, button = button, index = index })
		elseif WM_NAVS[text] then
			wmPageSteps[button:GetID()] = WM_PAGE_STEPS[text]
			if text == "Back" then
				back = button
			else
				GossipCards.AddNav(button, WM_NAVS[text][1], WM_NAVS[text][2])
			end
		else
			local side1, side2 = parseLive(text)
			if side1 then
				showLive(button, side1, side2)
				tinsert(wmMatches, { button = button, high = side1.rating, low = side2.rating })
			else
				local rating1, team1, team2, rating2 = text:match(REPLAY_PATTERN)
				if rating1 then
					showReplay(button, rating1, team1, rating2, team2)
				else
					showAction(button, text, nil, MATCH_GAP)
				end
				tinsert(wmOthers, button)
			end
		end
	end

	if #wmEntries > 0 then
		showRoot()
	else
		showList()
	end

	if back then
		local empty = #wmRows == 0
		GossipCards.AddNav(back, WM_NAVS.Back[1], WM_NAVS.Back[2], empty)
		if empty then
			showEmpty(back, wmContext and wmContext.kind == "live" and (L_GOSSIP_NO_LIVE or "No live games right now") or (L_GOSSIP_NO_GAMES or "No games found"))
			tinsert(wmRows, back)
		end
	end
	return wmRows
end

local warmane = K.IsWarmane or (not K.IsWowCircle and WARMANE_REALMS[realm])
GossipCards.Register(NPC_NAME, warmane and warmaneSchema or circleSchema)

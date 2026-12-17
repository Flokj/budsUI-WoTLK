local K, C, L, _ = select(2, ...):unpack()

local function Init()

local _G = _G
local unpack = unpack
local select = select
local hooksecurefunc = hooksecurefunc
local CreateFrame, UIParent = CreateFrame, UIParent

-- Holder (ElvUI-style): bars anchor to it, it moves via /moveui,
-- position is saved by Core/Movers.lua into C.MoverPositions (+ profile)
local holder = CreateFrame("Frame", "CaptureBarAnchor", UIParent)
holder:SetSize(172, 16)
holder:SetPoint(unpack(C.Position.CaptureBar))

-- Skin (kept from old implementation)
local function SkinBar(bar, barname)
	if bar.skinned then return end

	local left = _G[barname.."LeftBar"]
	local right = _G[barname.."RightBar"]
	local middle = _G[barname.."MiddleBar"]
	if not left or not right or not middle then return end

	if not bar.__budsCaptureOrig then
		local rows = {}
		for _, name in ipairs({barname.."LeftLine", barname.."RightLine", barname.."LeftIconHighlight", barname.."RightIconHighlight"}) do
			local tex = _G[name]
			if tex then rows[name] = tex:GetAlpha() end
		end
		bar.__budsCaptureOrig = {
			leftTex = left:GetTexture(),
			rightTex = right:GetTexture(),
			middleTex = middle:GetTexture(),
			leftColor = { left:GetVertexColor() },
			rightColor = { right:GetVertexColor() },
			middleColor = { middle:GetVertexColor() },
			lineAlpha = rows,
			region = select(4, bar:GetRegions()),
		}
	end

	local region = select(4, bar:GetRegions())
	if region then region:Hide() end

	for _, name in ipairs({barname.."LeftLine", barname.."RightLine", barname.."LeftIconHighlight", barname.."RightIconHighlight"}) do
		local tex = _G[name]
		if tex then tex:SetAlpha(0) end
	end

	left:SetTexture(C.Media.Texture)
	right:SetTexture(C.Media.Texture)
	middle:SetTexture(C.Media.Texture)

	left:SetVertexColor(0.2, 0.6, 1)
	right:SetVertexColor(0.9, 0.2, 0.2)
	middle:SetVertexColor(0.8, 0.8, 0.8)

	if not bar.shadow then
		bar.shadow = CreateFrame("Frame", nil, bar)
		bar.shadow:SetFrameLevel(0)
		bar.shadow:SetBackdrop(K.ShadowBackdrop)
		bar.shadow:SetPoint("TOPLEFT", left, -2, 2)
		bar.shadow:SetPoint("BOTTOMRIGHT", right, 2, -2)
		bar.shadow:SetBackdropBorderColor(0, 0, 0, 1)
	end

	bar.skinned = true
end

-- Stack bars on the holder via a secure SetPoint hook (FrostAtomUI pattern)
local hookedBars = {}
local stacking = false

local restoringBars = false

local function RestoreBar(bar, barname)
	local orig = bar.__budsCaptureOrig
	if not orig then return end
	local points = bar.__budsCapturePoints
	bar.__budsCaptureOrig = nil
	bar.__budsCapturePoints = nil
	bar.skinned = nil
	local left = _G[barname.."LeftBar"]
	local right = _G[barname.."RightBar"]
	local middle = _G[barname.."MiddleBar"]
	if left then
		left:SetTexture(orig.leftTex)
		left:SetVertexColor(unpack(orig.leftColor))
	end
	if right then
		right:SetTexture(orig.rightTex)
		right:SetVertexColor(unpack(orig.rightColor))
	end
	if middle then
		middle:SetTexture(orig.middleTex)
		middle:SetVertexColor(unpack(orig.middleColor))
	end
	if orig.region then orig.region:Show() end
	for name, alpha in pairs(orig.lineAlpha) do
		local tex = _G[name]
		if tex then tex:SetAlpha(alpha) end
	end
	if bar.shadow then bar.shadow:Hide() end
	if points then
		bar:ClearAllPoints()
		for p = 1, #points do
			local point = points[p]
			if point[1] then bar:SetPoint(point[1], point[2], point[3], point[4], point[5]) end
		end
	end
end

local function CaptureUpdateAll()
	if C.Blizzard.CaptureBar ~= true then
		if restoringBars then return end
		restoringBars = true
		for bar in pairs(hookedBars) do
			local name = bar:GetName()
			if name then RestoreBar(bar, name) end
		end
		restoringBars = false
		return
	end
	if stacking then return end
	stacking = true
	local y = 0
	for i = 1, NUM_EXTENDED_UI_FRAMES or 0 do
		local bar = _G["WorldStateCaptureBar"..i]
		if bar then
			if not hookedBars[bar] then
				hookedBars[bar] = true
				hooksecurefunc(bar, "SetPoint", CaptureUpdateAll)
			end
			if bar:IsShown() then
				if not bar.__budsCapturePoints then
					local points = {}
					for p = 1, bar:GetNumPoints() do
						points[p] = { bar:GetPoint(p) }
					end
					bar.__budsCapturePoints = points
				end
				SkinBar(bar, "WorldStateCaptureBar"..i)
				bar:ClearAllPoints()
				bar:SetPoint("TOP", holder, "TOP", 0, y)
				y = y - bar:GetHeight()
			end
		end
	end
	stacking = false
end
K.CaptureBar_Apply = CaptureUpdateAll
if K.RegisterConfigLive then
	K.RegisterConfigLive("Blizzard", function()
		if K.CaptureBar_Apply then K.CaptureBar_Apply() end
	end, { options = { CaptureBar = true } })
end

-- 3.3.5 path: Blizzard repositions capture bars inside this update
hooksecurefunc("WorldStateAlwaysUpFrame_Update", CaptureUpdateAll)

-- Newer clients path (ElvUI-style): hook bar creation directly when available
if _G.ExtendedUI and _G.ExtendedUI["CAPTUREPOINT"] then
	hooksecurefunc(_G.ExtendedUI["CAPTUREPOINT"], "create", CaptureUpdateAll)
end

-- Initial pass for bars that already exist at load
CaptureUpdateAll()
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	Init()
end)

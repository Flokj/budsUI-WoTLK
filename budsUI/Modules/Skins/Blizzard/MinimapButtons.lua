local K, C, L, _ = select(2, ...):unpack()

local match = string.match
local select = select
local find = string.find
local unpack = unpack

-- Skin addons icons on minimap
local buttons = {
	"Archy",
	"GatherMatePin",
	"GatherNote",
	"HandyNotesPin",
	"HelpOpenTicketButton",
	"MiniMapBattlefieldFrame",
	"MiniMapMailFrame",
	"MiniMapTrackingButton",
	"Minimap",
	"QuestMapPOI",
	"Spy_MapNoteList_mini",
	"TimeManagerClockButton",
	"WorldMapPOIFrame",
	"ZGVMarker",
	"poiWorldMapPOIFrame",
}

local skinnedButtons = {}

local function CopyBackdrop(backdrop)
	if type(backdrop) ~= "table" then return nil end
	local copy = {}
	for k, v in pairs(backdrop) do
		if k == "insets" and type(v) == "table" then
			copy.insets = {}
			for ik, iv in pairs(v) do copy.insets[ik] = iv end
		else
			copy[k] = v
		end
	end
	return copy
end

local function UnskinButton(f)
	local orig = f and f.__budsOrig
	if not orig then return end
	f:SetSize(orig.width, orig.height)
	f:SetPushedTexture(orig.pushed)
	f:SetHighlightTexture(orig.highlight)
	f:SetDisabledTexture(orig.disabled)
	if f.BorderTextures then
		for _, tex in pairs(f.BorderTextures) do
			tex:Hide()
			tex:SetTexture(nil)
		end
	end
	f.BorderTextures = orig.borderTextures
	if orig.backdrop then
		f:SetBackdrop(orig.backdrop)
		if orig.backdropColor then f:SetBackdropColor(unpack(orig.backdropColor)) end
	else
		f:SetBackdrop(nil)
	end
	for _, rec in ipairs(orig.regions) do
		local region = rec.region
		if rec.texture then region:SetTexture(rec.texture) end
		region:ClearAllPoints()
		for p = 1, #rec.points do
			local point = rec.points[p]
			if point[1] then region:SetPoint(point[1], point[2], point[3], point[4], point[5]) end
		end
		if rec.texcoord and rec.texcoord[1] then
			region:SetTexCoord(rec.texcoord[1], rec.texcoord[2], rec.texcoord[3], rec.texcoord[4],
				rec.texcoord[5], rec.texcoord[6], rec.texcoord[7], rec.texcoord[8])
		end
		if rec.drawLayer and rec.drawLayer[1] then
			region:SetDrawLayer(rec.drawLayer[1], rec.drawLayer[2])
		end
		if rec.setPoint then region.SetPoint = rec.setPoint end
	end
	f.isSkinned = nil
	f.__budsOrig = nil
end

local function UnskinAllButtons()
	for i = #skinnedButtons, 1, -1 do
		local f = skinnedButtons[i]
		skinnedButtons[i] = nil
		UnskinButton(f)
	end
end

local function SkinButton(f)
	if C.Skins.MinimapButtons ~= true then return end
	if not f or f:GetObjectType() ~= "Button" or f.isSkinned then return end

	local name = f:GetName()
	if name then
		for _, blacklist in pairs(buttons) do
			if name:match(blacklist) then return end
		end
	end

	local orig = {
		width = f:GetWidth(),
		height = f:GetHeight(),
		backdrop = CopyBackdrop(f.GetBackdrop and f:GetBackdrop()),
		backdropColor = { f.GetBackdropColor and f:GetBackdropColor() or 1, 1, 1, 1 },
		borderTextures = f.BorderTextures,
		regions = {},
	}
	local pushed = f.GetPushedTexture and f:GetPushedTexture()
	if pushed then orig.pushed = pushed:GetTexture() end
	local highlight = f.GetHighlightTexture and f:GetHighlightTexture()
	if highlight then orig.highlight = highlight:GetTexture() end
	local disabled = f.GetDisabledTexture and f:GetDisabledTexture()
	if disabled then orig.disabled = disabled:GetTexture() end

	f:SetPushedTexture(nil)
	f:SetHighlightTexture(nil)
	f:SetDisabledTexture(nil)
	f:SetSize(19, 19)

	for i = 1, f:GetNumRegions() do
		local region = select(i, f:GetRegions())
		if region and region:GetObjectType() == "Texture" and (region:IsVisible() or region:IsShown()) then
			local tex = tostring(region:GetTexture())
			local rec = {
				region = region,
				texture = region:GetTexture(),
				texcoord = { region:GetTexCoord() },
				drawLayer = { region:GetDrawLayer() },
				points = {},
				setPoint = region.SetPoint,
			}
			for p = 1, region:GetNumPoints() do
				rec.points[p] = { region:GetPoint(p) }
			end
			orig.regions[#orig.regions + 1] = rec

			if tex and (tex:find("Border") or tex:find("Background") or tex:find("AlphaMask")) then
				region:SetTexture(nil)
			else
				region:ClearAllPoints()
				region:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
				region:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
				region:SetTexCoord(0.1, 0.9, 0.1, 0.9)
				region:SetDrawLayer("ARTWORK")
				if name == "PS_MinimapButton" then
					region.SetPoint = K.Noop
				end
			end
		end
	end

	K.CreateBorder(f, 10)
	f:SetBackdrop(K.BorderBackdrop)
	f:SetBackdropColor(unpack(C.Media.Backdrop_Color))

	f.__budsOrig = orig
	f.isSkinned = true
	skinnedButtons[#skinnedButtons + 1] = f
end

local function SkinLibDBIcon()
	local LibDBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
	if LibDBIcon then
		if LibDBIcon.objects then
			for _, button in pairs(LibDBIcon.objects) do
				SkinButton(button)
			end
		end

		if not LibDBIcon.__skinHooked then
			hooksecurefunc(LibDBIcon, "Register", function(self, name)
				if C.Skins.MinimapButtons ~= true then return end
				local button = (self.GetMinimapButton and self:GetMinimapButton(name)) or (self.objects and self.objects[name])
				if button then
					SkinButton(button)
				end
			end)
			LibDBIcon.__skinHooked = true
		end
	end
end

local function ApplyMinimapButtons()
	if C.Skins.MinimapButtons ~= true or C.Minimap.Enable ~= true then
		UnskinAllButtons()
		return
	end
	for i = 1, Minimap:GetNumChildren() do
		SkinButton(select(i, Minimap:GetChildren()))
	end

	SkinLibDBIcon()

	if WIM3MinimapButton and WIM3MinimapButton:GetNumRegions() < 9 then
		SkinButton(WIM3MinimapButton)
	end
end
K.MinimapButtons_Apply = ApplyMinimapButtons

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	ApplyMinimapButtons()
end)
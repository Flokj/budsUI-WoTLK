local K, C, L, _ = select(2, ...):unpack()
if C.ActionBar.Enable ~= true then return end

-- By Tukz
local _G = _G
local match = string.match
local gsub = string.gsub
local ipairs = ipairs
local tostring = tostring
local NUM_PET_ACTION_SLOTS = NUM_PET_ACTION_SLOTS
local hooksecurefunc = hooksecurefunc

local function StyleNormalButton(self)
	local name = self:GetName()
	if name:match("MultiCast") then return end
	local button = self
	local icon = _G[name.."Icon"]
	local count = _G[name.."Count"]
	local flash = _G[name.."Flash"]
	local hotkey = _G[name.."HotKey"]
	local border = _G[name.."Border"]
	local macroName = _G[name.."Name"]
	local normal = _G[name.."NormalTexture"]
	local float = _G[name.."FloatingBG"]

	flash:SetTexture("")
	button:SetNormalTexture("")

	if (float) then
		float:Kill()
	end

	count:ClearAllPoints()
	count:SetPoint("BOTTOMRIGHT", 0, 2)
	count:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)

	hotkey:ClearAllPoints()
	hotkey:SetPoint("TOPRIGHT", 0, -2)

	if macroName then
		if C.ActionBar.Macro == true then
			macroName.Show = nil
			macroName:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
			macroName:ClearAllPoints()
			macroName:SetPoint("BOTTOM", 1, 1)
			macroName:SetVertexColor(1, 0.82, 0, 1)
			macroName:Show()
		else
			macroName:SetText("")
			macroName:Hide()
		end
	end

	if hotkey then
		if C.ActionBar.Hotkey then
			hotkey.Show = nil
			hotkey:SetFont(C.Media.Font, C.Media.Font_Size, C.Media.Font_Style)
			hotkey:ClearAllPoints()
			hotkey:SetPoint("TOPRIGHT", 0, -2)
			hotkey.ClearAllPoints = K.Noop
			hotkey.SetPoint = K.Noop
			hotkey:Show()
		else
			hotkey:SetText("")
			hotkey:Hide()
		end
	end

	if not InCombatLockdown() and self:GetHeight() ~= C.ActionBar.ButtonSize then
		self:SetSize(C.ActionBar.ButtonSize, C.ActionBar.ButtonSize)
	end

	if not button.isSkinned then
		button:CreateBackdrop()
		button.backdrop:SetOutside()

		icon:SetTexCoord(unpack(K.TexCoords))
		icon:SetInside()
		icon:SetDrawLayer("BORDER", 7) -- ??

		button.isSkinned = true
	end

	if border and button.isSkinned then
		border:SetTexture("")
		if border:IsShown() and C.ActionBar.EquipBorder then
			button.backdrop:SetBackdropBorderColor(.08, .70, 0)
		else
			button.backdrop:SetBackdropBorderColor(unpack(C.Media.Border_Color))
		end
	end

	if not button.shadow and button.isSkinned then
		button:CreateBlizzShadow(5)
	end

	if normal then
		normal:ClearAllPoints()
		normal:SetPoint("TOPLEFT")
		normal:SetPoint("BOTTOMRIGHT")
	end
end

local function StyleSmallButton(normal, button, icon, name, pet)
	if InCombatLockdown() then return end
	if not button then return end

	local flash = _G[name.."Flash"]
	button:SetNormalTexture("")
	button.SetNormalTexture = K.Noop

	flash:SetTexture(204/255, 204/255, 204/255, 0.5)
	flash:SetInside()

	local size = C.ActionBar.ButtonSize
	if button:GetHeight() ~= size then
		button:SetSize(size, size)
	end
	if pet then
		local autocast = _G[name.."AutoCastable"]
		autocast:SetSize((size * 2) - 10, (size * 2) - 10)
		autocast:ClearAllPoints()
		autocast:SetPoint("CENTER", button, 0, 0)

		local shine = _G[name.."Shine"]
		shine:SetSize(size, size)

		local cooldown = _G[name.."Cooldown"]
		cooldown:SetSize(size - 2, size - 2)
	end

	if not button.isSkinned then
		button:CreateBackdrop()
		button.backdrop:SetOutside()

		icon:SetTexCoord(unpack(K.TexCoords))
		icon:SetInside()
		icon:SetDrawLayer("BORDER", 7)

		button.isSkinned = true
	end

	if not button.shadow then
		button:CreateBlizzShadow(5)
	end

	if normal then
		normal:ClearAllPoints()
		normal:SetOutside()
	end
end

function K.StyleShift()
	for i = 1, NUM_SHAPESHIFT_SLOTS do
		local name = "ShapeshiftButton"..i
		local button = _G[name]
		local icon = _G[name.."Icon"]
		local normal = _G[name.."NormalTexture"]
		StyleSmallButton(normal, button, icon, name)
	end
end

function K.StylePet()
	for i = 1, NUM_PET_ACTION_SLOTS do
		local name = "PetActionButton"..i
		local button = _G[name]
		local icon = _G[name.."Icon"]
		local normal = _G[name.."NormalTexture2"]
		StyleSmallButton(normal, button, icon, name, true)
	end
end

local function UpdateHotkey(button, type)
	local hotkey = _G[button:GetName() .. "HotKey"]
	if not hotkey then return end
	if C.ActionBar.Hotkey ~= true then
		hotkey:SetText("")
		hotkey:Hide()
		return
	end
	local text = hotkey:GetText()
	local indicator = _G["RANGE_INDICATOR"]

	if (not text) then
		return
	end

	text = gsub(text, "(s%-)", "S")
	text = gsub(text, "(a%-)", "A")
	text = gsub(text, "(c%-)", "C")
	text = gsub(text, KEY_MOUSEWHEELDOWN , "MDn")
    text = gsub(text, KEY_MOUSEWHEELUP , "MUp")
	text = gsub(text, KEY_BUTTON3, "M3")
	text = gsub(text, KEY_BUTTON4, "M4")
	text = gsub(text, KEY_BUTTON5, "M5")
	text = gsub(text, KEY_MOUSEWHEELUP, "MU")
	text = gsub(text, KEY_MOUSEWHEELDOWN, "MD")
	text = gsub(text, KEY_NUMPAD0, "N0")
    text = gsub(text, KEY_NUMPAD1, "N1")
    text = gsub(text, KEY_NUMPAD2, "N2")
    text = gsub(text, KEY_NUMPAD3, "N3")
    text = gsub(text, KEY_NUMPAD4, "N4")
    text = gsub(text, KEY_NUMPAD5, "N5")
    text = gsub(text, KEY_NUMPAD6, "N6")
    text = gsub(text, KEY_NUMPAD7, "N7")
    text = gsub(text, KEY_NUMPAD8, "N8")
    text = gsub(text, KEY_NUMPAD9, "N9")
    text = gsub(text, KEY_NUMPADDECIMAL, "N.")
    text = gsub(text, KEY_NUMPADDIVIDE, "N/")
    text = gsub(text, KEY_NUMPADMINUS, "N-")
    text = gsub(text, KEY_NUMPADMULTIPLY, "N*")
    text = gsub(text, KEY_NUMPADPLUS, "N+")
	text = gsub(text, KEY_PAGEUP, "PU")
	text = gsub(text, KEY_PAGEDOWN, "PD")
	text = gsub(text, KEY_SPACE, "SpB")
	text = gsub(text, KEY_INSERT, "Ins")
	text = gsub(text, KEY_HOME, "Hm")
	text = gsub(text, KEY_DELETE, "Del")
	text = gsub(text, KEY_INSERT_MAC, "Hlp") -- mac

	if hotkey:GetText() == indicator then
		hotkey:SetText("")
	else
		hotkey:SetText(text)
	end
end

-- Rescale cooldown spiral to fix texture
local buttonNames = {
	"ActionButton",
	"MultiBarBottomLeftButton",
	"MultiBarBottomRightButton",
	"MultiBarLeftButton",
	"MultiBarRightButton",
	"ShapeshiftButton",
	"PetActionButton",
	"MultiCastActionButton"
}

for _, name in ipairs(buttonNames) do
	for index = 1, 12 do
		local buttonName = name..tostring(index)
		local button = _G[buttonName]
		local cooldown = _G[buttonName.."Cooldown"]

		if (button == nil or cooldown == nil) then
			break
		end

		cooldown:ClearAllPoints()
		cooldown:SetInside()
	end
end

do
	for i = 1, 12 do
		_G["ActionButton"..i]:StyleButton(true)
		_G["BonusActionButton"..i]:StyleButton(true)
		_G["MultiBarBottomLeftButton"..i]:StyleButton(true)
		_G["MultiBarBottomRightButton"..i]:StyleButton(true)
		_G["MultiBarLeftButton"..i]:StyleButton(true)
		_G["MultiBarRightButton"..i]:StyleButton(true)
	end

	for i = 1, 10 do
		_G["ShapeshiftButton"..i]:StyleButton(true)
		_G["PetActionButton"..i]:StyleButton(true)
	end
end

hooksecurefunc("ActionButton_Update", StyleNormalButton)
hooksecurefunc("ActionButton_UpdateHotkeys", UpdateHotkey)

local restyleNames = {
	"ActionButton",
	"BonusActionButton",
	"MultiBarBottomLeftButton",
	"MultiBarBottomRightButton",
	"MultiBarLeftButton",
	"MultiBarRightButton",
}

function K.ActionBarRestyle()
	for _, base in ipairs(restyleNames) do
		for i = 1, 12 do
			local button = _G[base..i]
			if button then
				StyleNormalButton(button)
			end
		end
	end
	K.StyleShift()
	K.StylePet()
end

function K.ActionBarRelabel()
	for _, base in ipairs(restyleNames) do
		for i = 1, 12 do
			local button = _G[base..i]
			if button then
				if ActionButton_Update then
					ActionButton_Update(button)
				end
				if ActionButton_UpdateHotkeys then
					ActionButton_UpdateHotkeys(button, button.buttonType)
				end
			end
		end
	end
	for i = 1, 10 do
		local pet = _G["PetActionButton"..i]
		if pet and PetActionBar_Update then
			PetActionBar_Update()
			break
		end
	end
	if ShiftBarUpdate then
		ShiftBarUpdate()
	end
end
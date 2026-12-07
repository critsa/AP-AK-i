--[[ AP-AK-i - Options pages (Esc > Interface > AddOns > AP-AK-i) and slash commands

One main page and three sub-pages, each in one column. A setting that depends on another one is indented under it and
greyed out while that one is off. ]]

local addonName, ns = ...

local ROOT = "AP-AK-i"
local LEFT, INDENT, SECOND = 16, 24, 300 -- left margin, one step of indent, second column

local mainPanel
local controls = {}

local function Apply()
	ns:Layout() -- re-lays out and refreshes (deferred until after combat if needed)
end

local function RefreshControls()
	for _, c in ipairs(controls) do
		c:RefreshValue()
		if c.enabledWhen then c:SetOn(c.enabledWhen() and true or false) end
	end
end

function ns:RefreshOptions()
	RefreshControls()
end

---------------------------------------------------------------------------
-- Widget factories
---------------------------------------------------------------------------
local function EnableWhen(control, fn)
	control.enabledWhen = fn
	return control
end

local function SetTip(frame, title, tip)
	frame:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 1, 1)
		GameTooltip:AddLine(tip, nil, nil, nil, true)
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Header(parent, text, x, y)
	local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fs:SetPoint("TOPLEFT", x, y)
	fs:SetText(text)
	local line = parent:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 0.82, 0, 0.25)
	line:SetHeight(1)
	line:SetPoint("LEFT", fs, "RIGHT", 6, 0)
	line:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
end

-- get / set are optional: without them the checkbox reads and writes ns.db[key]
local function Checkbox(parent, key, label, tip, x, y, get, set)
	local name = "APAKiOpt_" .. key
	local cb = CreateFrame("CheckButton", name, parent, "InterfaceOptionsCheckButtonTemplate")
	cb:SetPoint("TOPLEFT", x, y)
	local text = _G[name .. "Text"]
	text:SetText(label)
	text:SetWidth(420)
	text:SetJustifyH("LEFT")
	cb.tooltipText = label
	cb.tooltipRequirement = tip
	cb:SetScript("OnClick", function(self)
		local value = self:GetChecked() and true or false
		if set then set(value) else ns.db[key] = value end
		Apply()
		RefreshControls() -- dependent settings may become (un)available
	end)
	cb.RefreshValue = function(self)
		if get then self:SetChecked(get()) else self:SetChecked(ns.db[key]) end
	end
	cb.SetOn = function(self, on)
		if on then self:Enable() else self:Disable() end
		local v = on and 1 or 0.5
		text:SetTextColor(v, v, v)
	end
	controls[#controls + 1] = cb
	return cb
end

-- y is the top of the row: the title sits there, the slider under it
local function Slider(parent, key, label, tip, minV, maxV, unit, x, y)
	local name = "APAKiOpt_" .. key
	local s = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
	s:SetPoint("TOPLEFT", x, y - 14)
	s:SetWidth(220)
	s:SetMinMaxValues(minV, maxV)
	s:SetValueStep(1)
	if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
	local low, high, title = _G[name .. "Low"], _G[name .. "High"], _G[name .. "Text"]
	low:SetText(minV)
	high:SetText(maxV)
	title:SetText(label)
	if tip then SetTip(s, label, tip) end
	s.valueText = s:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	s.valueText:SetPoint("TOP", s, "BOTTOM", 0, 2)
	s:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v + 0.5)
		self.valueText:SetText(v .. unit)
		if self.refreshing then return end
		if ns.db[key] ~= v then
			ns.db[key] = v
			Apply()
		end
	end)
	s.RefreshValue = function(self)
		self.refreshing = true
		self:SetValue(ns.db[key])
		self.valueText:SetText(ns.db[key] .. unit)
		self.refreshing = false
	end
	s.SetOn = function(self, on)
		if on then self:Enable() else self:Disable() end
		local v = on and 1 or 0.5
		title:SetVertexColor(v, on and 0.82 or v, on and 0 or v)
		low:SetVertexColor(v, v, v)
		high:SetVertexColor(v, v, v)
		self.valueText:SetVertexColor(v, v, v)
	end
	controls[#controls + 1] = s
	return s
end

local function Dropdown(parent, id, label, tip, x, y, getOptions, get, set)
	local dd = CreateFrame("Frame", "APAKiOpt_" .. id, parent, "UIDropDownMenuTemplate")
	dd:SetPoint("TOPLEFT", x - 16, y - 14)
	local lbl = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	lbl:SetPoint("BOTTOMLEFT", dd, "TOPLEFT", 16, 3)
	lbl:SetText(label)
	UIDropDownMenu_SetWidth(dd, 220)
	if tip then
		dd:EnableMouse(true)
		SetTip(dd, label, tip)
	end

	local function TextFor(value)
		for _, o in ipairs(getOptions()) do
			if o.value == value then return o.text end
		end
		return tostring(value):match("([^\\/]+)$") or "?"
	end

	local function AddChoice(o, level)
		local info = UIDropDownMenu_CreateInfo()
		info.text = o.text
		info.value = o.value
		info.checked = (get() == o.value)
		info.func = function()
			set(o.value)
			UIDropDownMenu_SetText(dd, o.text)
			CloseDropDownMenus()
			Apply()
			RefreshControls() -- dependent settings may become (un)available
		end
		UIDropDownMenu_AddButton(info, level)
	end

	-- Long lists (SharedMedia) are split into sub-menus of PAGE entries so they fit on screen
	local PAGE = 20
	UIDropDownMenu_Initialize(dd, function(self, level, menuList)
		level = level or 1
		if menuList then
			for _, o in ipairs(menuList) do AddChoice(o, level) end
			return
		end
		local options = getOptions()
		if #options <= PAGE + 5 then
			for _, o in ipairs(options) do AddChoice(o, level) end
			return
		end
		for first = 1, #options, PAGE do
			local last = math.min(first + PAGE - 1, #options)
			local chunk, selected = {}, false
			for i = first, last do
				chunk[#chunk + 1] = options[i]
				if options[i].value == get() then selected = true end
			end
			local info = UIDropDownMenu_CreateInfo()
			info.text = format("%s  ...  %s", options[first].text, options[last].text)
			info.hasArrow = true
			info.notCheckable = true
			info.menuList = chunk
			if selected then info.colorCode = "|cff00ff00" end
			UIDropDownMenu_AddButton(info, level)
		end
	end)

	dd.RefreshValue = function()
		UIDropDownMenu_SetText(dd, TextFor(get()))
	end
	dd.SetOn = function(_, on)
		if on then
			UIDropDownMenu_EnableDropDown(dd)
			lbl:SetFontObject("GameFontNormalSmall")
		else
			UIDropDownMenu_DisableDropDown(dd)
			lbl:SetFontObject("GameFontDisableSmall")
		end
	end
	controls[#controls + 1] = dd
	return dd
end

local function Button(parent, text, x, y, width, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetPoint("TOPLEFT", x, y)
	b:SetSize(width, 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end

---------------------------------------------------------------------------
-- Option lists
---------------------------------------------------------------------------
local function OrientationOptions()
	return {
		{ text = "Vertical (specs stacked)", value = "VERTICAL" },
		{ text = "Horizontal (specs side by side)", value = "HORIZONTAL" },
	}
end

local function AnchorOptions()
	return {
		{ text = "Top (extra specs grow downwards)", value = "TOP" },
		{ text = "Bottom (extra specs grow upwards)", value = "BOTTOM" },
	}
end

local function GrowHOptions()
	return {
		{ text = "Left (extra specs grow to the right)", value = "RIGHT" },
		{ text = "Right (extra specs grow to the left)", value = "LEFT" },
	}
end

local function APPositionOptions()
	return {
		{ text = "Left of the spec icons", value = "LEFT" },
		{ text = "Right of the spec icons", value = "RIGHT" },
		{ text = "Above the spec icons", value = "TOP" },
		{ text = "Below the spec icons", value = "BOTTOM" },
	}
end

local function FontOptions()
	local list = {}
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	if LSM then
		for _, fontName in ipairs(LSM:List("font")) do
			list[#list + 1] = { text = fontName, value = LSM:Fetch("font", fontName) }
		end
	else
		list = {
			{ text = "Friz Quadrata (default)", value = "Fonts\\FRIZQT__.TTF" },
			{ text = "Arial Narrow", value = "Fonts\\ARIALN.TTF" },
			{ text = "Skurri", value = "Fonts\\skurri.ttf" },
			{ text = "Morpheus", value = "Fonts\\MORPHEUS.ttf" },
		}
	end
	return list
end

local function TextureOptions()
	local list = {}
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	if LSM then
		for _, texName in ipairs(LSM:List("statusbar")) do
			list[#list + 1] = { text = texName, value = LSM:Fetch("statusbar", texName) }
		end
	end
	local builtin = {
		{ text = "Blizzard (default)", value = "Interface\\TargetingFrame\\UI-StatusBar" },
		{ text = "Blizzard Skills (TotalAP)", value = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
		{ text = "Blizzard Raid", value = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
		{ text = "Flat", value = "Interface\\Buttons\\WHITE8X8" },
	}
	for _, b in ipairs(builtin) do
		local found = false
		for _, o in ipairs(list) do if o.value == b.value then found = true break end end
		if not found then table.insert(list, 1, b) end
	end
	return list
end

local function OutlineOptions()
	return {
		{ text = "None", value = "NONE" },
		{ text = "Outline", value = "OUTLINE" },
		{ text = "Thick outline", value = "THICKOUTLINE" },
	}
end

local function NumberFormatOptions()
	return {
		{ text = "Short (4.1m / 100k)", value = false },
		{ text = "Your game client's language", value = true },
	}
end

---------------------------------------------------------------------------
-- Reading and writing settings
---------------------------------------------------------------------------
local function Get(key)
	return function() return ns.db[key] end
end

local function Set(key)
	return function(value) ns.db[key] = value end
end

-- Layout changes keep the frame where it is and just change which corner stays fixed
local function SetLayoutKey(key)
	return function(value)
		ns.db[key] = value
		ns:SavePosition()
	end
end

local function IsHorizontal()
	return ns.db.orientation == "HORIZONTAL"
end

---------------------------------------------------------------------------
-- Reset all (asks first)
---------------------------------------------------------------------------
local function ResetAll()
	ns:ResetSettings()
	ns:ResetPosition()
	ns:SetMinimapButton(true)
	RefreshControls()
	Apply()
	ns.Print("settings reset to defaults.")
end

StaticPopupDialogs["APAKI_RESET_ALL"] = {
	text = "AP-AK-i: put all settings and the position back to default?",
	button1 = YES,
	button2 = CANCEL,
	OnAccept = ResetAll,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
	preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
-- One options page. keys = the settings its "Defaults" puts back; alsoDefault = anything else it owns.
local function NewPage(id, name, parentName, intro, keys, alsoDefault)
	local panel = CreateFrame("Frame", "APAKiOptions" .. id, InterfaceOptionsFramePanelContainer)
	panel.name, panel.parent = name, parentName
	panel:Hide()

	-- (the scroll is a safety net for small screens: the pages are meant to fit)
	local scroll = CreateFrame("ScrollFrame", "APAKiOptionsScroll" .. id, panel, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, -6)
	scroll:SetPoint("BOTTOMRIGHT", -28, 6)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(580, 100)
	scroll:SetScrollChild(content)

	local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", LEFT, -8)
	title:SetText(parentName and (parentName .. ": " .. name) or name)
	local sub = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	sub:SetText(intro)

	panel.refresh = RefreshControls
	panel.default = function()
		for _, key in ipairs(keys) do ns.db[key] = ns.defaults[key] end
		if alsoDefault then alsoDefault() end
		RefreshControls()
		Apply()
	end
	panel:SetScript("OnShow", RefreshControls)

	local y = -44
	local page = { panel = panel, content = content }
	-- Takes the next row of the page and returns its top
	function page:Row(height)
		local top = y
		y = y - height
		content:SetHeight(-y + 10)
		return top
	end
	function page:Section(text)
		Header(content, text, LEFT, self:Row(28) - 8)
	end
	function page:Check(key, label, tip, level, get, set)
		return Checkbox(content, key, label, tip, LEFT + (level or 0) * INDENT, self:Row(24), get, set)
	end

	InterfaceOptions_AddCategory(panel)
	return page
end

local function GeneralPage()
	local page = NewPage("Panel", ROOT, nil, "More settings: click the + next to AP-AK-i in the list on the left.",
		{ "enabled", "autoHide", "showLoginMessage", "orientation", "anchor", "growH", "spacing", "includeBank", "gearFix" },
		function()
			ns:SetMinimapButton(true)
			ns:ResetPosition()
		end)
	local c = page.content

	page:Section("Display")
	page:Check("enabled", "Show AP-AK-i")
	page:Check("autoHide", "Hide in combat, vehicles, pet battles and taxis")
	page:Check("minimapButton", "Show the minimap button", "Also: /apaki minimap.", 0,
		function() return not (APAKiDB.minimap and APAKiDB.minimap.hideButton) end,
		function(value) ns:SetMinimapButton(value) end)
	page:Check("showLoginMessage", "Show a message at login")

	page:Section("Position")
	local y = page:Row(32)
	local text = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	text:SetPoint("TOPLEFT", LEFT, y - 2)
	text:SetWidth(400)
	text:SetJustifyH("LEFT")
	text:SetText("Hold |cffffd100Alt|r and drag a spec icon or the AP icon.\nNot possible during combat.")
	Button(c, "Reset position", LEFT + 420, y - 4, 120, function() ns:ResetPosition() end)

	page:Section("Layout")
	y = page:Row(50)
	Dropdown(c, "orientation", "Orientation", nil, LEFT, y, OrientationOptions, Get("orientation"), SetLayoutKey("orientation"))
	-- one dropdown for both: vertical keeps its choice in "anchor", horizontal in "growH"
	Dropdown(c, "anchorPoint", "Anchor point", "The end that stays where it is when there are more specs.", SECOND, y,
		function() if IsHorizontal() then return GrowHOptions() end return AnchorOptions() end,
		function() return ns.db[IsHorizontal() and "growH" or "anchor"] end,
		function(value) SetLayoutKey(IsHorizontal() and "growH" or "anchor")(value) end)
	Slider(c, "spacing", "Spacing", "Space between icons, bars and rows.", 0, 20, " px", LEFT, page:Row(50))

	page:Section("Counting")
	page:Check("includeBank", "Count AP items stored in the bank",
		"Affects the AP icon, the glows, the bars and the tooltips. The bank is remembered after each visit.")

	page:Section("Specialization change")
	page:Check("gearFix", "Fix the legendary swap order",
		"Takes off the old legendaries first, so the equipment set of the new spec is not blocked. Needs sets assigned to their specs, up to two free bag slots and no combat.")

	Button(c, "Reset all", LEFT, page:Row(34) - 8, 120, function() StaticPopup_Show("APAKI_RESET_ALL") end)
	return page.panel
end

local function IconPage()
	local page = NewPage("Icon", "AP item icon", ROOT, "The button that uses the Artifact Power item in your bags.",
		{ "showAPButton", "apPosition", "apIconSize", "showAPText", "apTextTotal", "apGlow" })
	local c = page.content
	local function Shown() return ns.db.showAPButton end

	page:Section("Icon")
	page:Check("showAPButton", "Show the AP item icon")
	local y = page:Row(50)
	EnableWhen(Dropdown(c, "apPosition", "Position", nil, LEFT + INDENT, y, APPositionOptions, Get("apPosition"), SetLayoutKey("apPosition")), Shown)
	EnableWhen(Slider(c, "apIconSize", "Size", nil, 16, 100, " px", SECOND + INDENT, y), Shown)
	EnableWhen(page:Check("showAPText", "Show the AP amount under the icon", nil, 1), Shown)
	EnableWhen(page:Check("apTextTotal", "Show the total in your bags instead", "Instead of what the shown item gives.", 2),
		function() return ns.db.showAPButton and ns.db.showAPText end)
	EnableWhen(page:Check("apGlow", "Glow when a new trait can be bought", "For the current spec's artifact.", 1), Shown)
end

local function RowsPage()
	local page = NewPage("Rows", "Spec rows & bars", ROOT, "One row per specialization: its icon, bars and numbers.",
		{ "specIconSize", "specGlow", "showBars", "barWidth", "barHeight", "barTexture", "showSecondaryBar",
			"secondaryBarHeight", "showNumbers", "alwaysShowRanks", "barTooltip" })
	local c = page.content
	local function Bars() return ns.db.showBars end
	local function Secondary() return ns.db.showBars and ns.db.showSecondaryBar end

	page:Section("Spec icons")
	Slider(c, "specIconSize", "Size", nil, 12, 64, " px", LEFT, page:Row(50))
	page:Check("specGlow", "Glow the icons that can buy a trait")

	page:Section("Bars")
	page:Check("showBars", "Show progress bars", "Turn off to keep only the numbers.")
	local y = page:Row(50)
	EnableWhen(Slider(c, "barWidth", "Length", nil, 40, 400, " px", LEFT + INDENT, y), Bars)
	EnableWhen(Slider(c, "barHeight", "Height", nil, 4, 40, " px", SECOND + INDENT, y), Bars)
	EnableWhen(Dropdown(c, "barTexture", "Texture", nil, LEFT + INDENT, page:Row(50), TextureOptions, Get("barTexture"), Set("barTexture")), Bars)
	EnableWhen(page:Check("showSecondaryBar", "Show the secondary bar", "Progress towards the rank after all the ones you can buy now.", 1), Bars)
	EnableWhen(Slider(c, "secondaryBarHeight", "Secondary bar height", nil, 1, 20, " px", LEFT + 2 * INDENT, page:Row(50)), Secondary)

	page:Section("Numbers")
	page:Check("showNumbers", "Show numbers ([ranks] % or x N)")
	EnableWhen(page:Check("alwaysShowRanks", "Keep [ranks] next to x N", nil, 1), function() return ns.db.showNumbers end)

	page:Section("Mouse-over")
	EnableWhen(page:Check("barTooltip", "Show a tooltip on the bars and numbers", "Artifact ranks and Artifact Knowledge."),
		function() return ns.db.showBars or ns.db.showNumbers end)
end

local function TextPage()
	local page = NewPage("Text", "Text & tooltips", ROOT, "Font and numbers of the display, and what is added to item tooltips.",
		{ "font", "fontOutline", "fontSize", "localizedNumbers", "tooltipEnabled", "tooltipShowCounter", "tooltipShowProgress" })
	local c = page.content
	local function Summary() return ns.db.tooltipEnabled end

	page:Section("Font")
	local y = page:Row(50)
	Dropdown(c, "font", "Font", nil, LEFT, y, FontOptions, Get("font"), Set("font"))
	Dropdown(c, "fontOutline", "Outline", nil, SECOND, y, OutlineOptions, Get("fontOutline"), Set("fontOutline"))
	Slider(c, "fontSize", "Size", nil, 6, 32, "", LEFT, page:Row(50))

	page:Section("Numbers")
	Dropdown(c, "localizedNumbers", "Number format", nil, LEFT, page:Row(50), NumberFormatOptions,
		Get("localizedNumbers"), Set("localizedNumbers"))

	page:Section("AP item tooltips (bags)")
	page:Check("tooltipEnabled", "Add an AP summary to AP item tooltips")
	EnableWhen(page:Check("tooltipShowCounter", "Show the AP total and item counter", nil, 1), Summary)
	EnableWhen(page:Check("tooltipShowProgress", "Show the progress report", nil, 1), Summary)
end

function ns:CreateOptions()
	mainPanel = GeneralPage() -- first: the sub-pages look for it by name
	IconPage()
	RowsPage()
	TextPage()
	self.optionsPanel = mainPanel
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
SLASH_APAKI1 = "/apaki"
SLASH_APAKI2 = "/apak"
SlashCmdList.APAKI = function(msg)
	msg = (msg or ""):lower():match("^%s*(%S*)")
	if msg == "reset" then
		StaticPopup_Show("APAKI_RESET_ALL")
	elseif msg == "pos" or msg == "position" then
		ns:ResetPosition()
		ns.Print("position reset.")
	elseif msg == "toggle" then
		ns.db.enabled = not ns.db.enabled
		Apply()
		RefreshControls()
		ns.Print(ns.db.enabled and "shown." or "hidden.")
	elseif msg == "minimap" then
		ns:ToggleMinimapButton()
	elseif msg == "help" then
		ns.Print("/apaki - options,  /apaki toggle,  /apaki minimap (button),  /apaki pos (reset position),  /apaki reset (defaults)")
	else
		-- Called twice: known Blizzard bug where the first call doesn't scroll to the category
		InterfaceOptionsFrame_OpenToCategory(mainPanel)
		InterfaceOptionsFrame_OpenToCategory(mainPanel)
	end
end

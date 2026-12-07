--[[ AP-AK-i - Display
	[AP item]  [spec icon][main bar............] [24] 90%
	           [spec icon][main bar............] x3
	           [spec icon][main bar............] [26] 58%
	Root frame contains a secure button, so all positioning/showing is done out of combat only.
]]

local addonName, ns = ...

local root, apButton, apText
local rows = {}
local numRows = 0

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BAR_TEXTURE = "Interface\\TargetingFrame\\UI-StatusBar"
local LOOT_ICON = "Interface\\GroupFrame\\UI-Group-MasterLooter"

local COLOR_UNSPENT = { 0.20, 0.59, 0.98 }
local COLOR_BAGS    = { 0.20, 0.37, 0.59 }
local COLOR_FULL    = { 0.20, 0.59, 0.98 }
local COLOR_MAXED   = { 0.94, 0.90, 0.69 }
local COLOR_SECOND  = { 1.00, 0.85, 0.10 }

local function SetBorder(frame, r, g, b, size)
	frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = size or 1 })
	frame:SetBackdropColor(0, 0, 0, 0.6)
	frame:SetBackdropBorderColor(r or 0, g or 0, b or 0, 1)
end

local function ApplyFont(fs)
	local db = ns.db
	local outline = (db.fontOutline ~= "NONE" and db.fontOutline) or ""
	fs:SetFont(STANDARD_TEXT_FONT, db.fontSize, outline) -- fallback if the chosen file is invalid
	fs:SetFont(db.font, db.fontSize, outline)
end

---------------------------------------------------------------------------
-- Moving (Alt + left mouse button)
---------------------------------------------------------------------------
--- The corner of the frame that stays fixed on screen, so extra specs grow away from it
-- Vertical: TOP (grow down) or BOTTOM (grow up). Horizontal: LEFT (grow right) or RIGHT (grow left).
function ns:GetFixedCorner()
	local db = self.db
	local horizontal = (db.orientation == "HORIZONTAL")
	local isTop = horizontal or db.anchor ~= "BOTTOM"
	local isLeft = not horizontal or db.growH ~= "LEFT"
	return (isTop and "TOP" or "BOTTOM") .. (isLeft and "LEFT" or "RIGHT"), isTop, isLeft
end

function ns:SavePosition()
	if not root or not root:GetLeft() then return end
	local _, isTop, isLeft = self:GetFixedCorner()
	self.db.x = isLeft and root:GetLeft() or root:GetRight()
	self.db.y = isTop and root:GetTop() or root:GetBottom()
end

function ns:ApplyPosition()
	if InCombatLockdown() then self.pendingLayout = true return end
	local db = self.db
	local corner, isTop, isLeft = self:GetFixedCorner()
	if not db.x then -- first run / reset: centre of the screen
		local w, h = root:GetWidth(), root:GetHeight()
		db.x = math.floor(UIParent:GetWidth() / 2 + (isLeft and -w / 2 or w / 2))
		db.y = math.floor(UIParent:GetHeight() / 2 + (isTop and h / 2 or -h / 2))
	end
	root:ClearAllPoints()
	root:SetPoint(corner, UIParent, "BOTTOMLEFT", db.x, db.y)
end

function ns:ResetPosition()
	self.db.x, self.db.y = nil, nil
	self:ApplyPosition()
end

local function StartMove(_, button)
	if button == "LeftButton" and IsAltKeyDown() and not InCombatLockdown() then
		root.isMoving = true
		root:StartMoving()
	end
end

local function StopMove()
	if root.isMoving then
		root.isMoving = false
		root:StopMovingOrSizing()
		ns:SavePosition()
		ns:ApplyPosition() -- re-anchor to TOPLEFT/BOTTOMLEFT per the anchor setting
	end
end

---------------------------------------------------------------------------
-- Bar tooltip (artifact + Artifact Knowledge, from TotalAP)
---------------------------------------------------------------------------
local function BarTooltip(self)
	if not ns.db.barTooltip then return end
	local spec = self.spec
	local p = ns:GetSpecProgress(spec)
	local classID = select(3, UnitClass("player"))
	local entry = ns.DB.artifacts[classID] and ns.DB.artifacts[classID][spec]
	local artifactName = entry and entry.itemID and GetItemInfo(entry.itemID)
	local _, specName = GetSpecializationInfo(spec)

	GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
	GameTooltip:AddLine(artifactName or specName or "?", 230 / 255, 204 / 255, 128 / 255)

	if not p then
		GameTooltip:AddLine("No data yet - equip this spec's artifact once to scan it.", 1, 1, 1, true)
	else
		GameTooltip:AddLine(format("Total Ranks Purchased: %d", p.ranks), 1, 1, 1)
		if p.maxed then
			GameTooltip:AddLine("Maximum number of traits unlocked", 0, 1, 0)
		else
			if p.available > 0 then
				GameTooltip:AddLine(format("%d new trait%s available", p.available, p.available > 1 and "s" or ""), 0, 1, 0)
				GameTooltip:AddLine(format("%.2f%% towards Rank %d", p.pctNext, p.ranks + p.available + 1))
			else
				GameTooltip:AddLine(format("%.2f%% towards Rank %d", p.pctTotal, p.ranks + 1))
			end
			GameTooltip:AddDoubleLine("Applied to artifact:", ns.FormatShort(p.unspent), 0.8, 0.8, 0.8, 1, 1, 1)
			GameTooltip:AddDoubleLine("In bags:", ns.FormatShort(ns.bags.ap), 0.8, 0.8, 0.8, 1, 1, 1)
			if ns.db.includeBank then
				GameTooltip:AddDoubleLine("In bank:", ns.FormatShort(ns.char.bank.ap), 0.8, 0.8, 0.8, 1, 1, 1)
			end
			GameTooltip:AddDoubleLine("Next rank costs:", ns.FormatShort(p.cost), 0.8, 0.8, 0.8, 1, 1, 1)
		end
	end

	-- Artifact Knowledge
	local ak = ns.char.akLevel or 0
	local maxAK = C_ArtifactUI.GetMaxArtifactKnowledgeLevel and C_ArtifactUI.GetMaxArtifactKnowledgeLevel() or 0
	if ak > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(format("Artifact Knowledge Level: %d", ak), 1, 1, 1)
	end
	local timeLeftString = ns.GetResearchInfo()
	if maxAK > 0 and ak >= maxAK then
		GameTooltip:AddLine("No further research necessary", 0, 1, 0)
	elseif timeLeftString then
		GameTooltip:AddLine(format("Next in: %s", timeLeftString))
	end
	GameTooltip:Show()

	if C_Garrison and C_Garrison.RequestLandingPageShipmentInfo then
		C_Garrison.RequestLandingPageShipmentInfo()
	end
end

---------------------------------------------------------------------------
-- Creation
---------------------------------------------------------------------------
local function CreateRow(i)
	local row = {}

	-- Spec icon
	local b = CreateFrame("Button", "APAKiSpecButton" .. i, root)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	SetBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b.loot = b:CreateTexture(nil, "OVERLAY")
	b.loot:SetTexture(LOOT_ICON)
	b.loot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", -2, -2)
	b:SetScript("OnMouseDown", StartMove)
	b:SetScript("OnMouseUp", StopMove)
	b:SetScript("OnClick", function(self, button)
		if IsAltKeyDown() then return end
		local specID = GetSpecializationInfo(i)
		if button == "LeftButton" then
			if i ~= GetSpecialization() and UnitLevel("player") >= 10 then
				ns:SwitchSpec(i) -- (Gear.lua: takes off the legendaries that would block the new set)
			end
		elseif button == "RightButton" and specID then
			if GetLootSpecialization() == specID then
				SetLootSpecialization(0) -- back to "current specialization"
			else
				SetLootSpecialization(specID)
			end
		end
	end)
	row.button = b

	-- Main bar
	local bar = CreateFrame("Frame", "APAKiBar" .. i, root)
	SetBorder(bar)
	bar:EnableMouse(true)
	bar.spec = i
	bar.unspent = bar:CreateTexture(nil, "ARTWORK")
	bar.unspent:SetTexture(BAR_TEXTURE)
	bar.bags = bar:CreateTexture(nil, "ARTWORK")
	bar.bags:SetTexture(BAR_TEXTURE)
	bar:SetScript("OnEnter", BarTooltip)
	bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.bar = bar

	-- Secondary bar
	local bar2 = CreateFrame("Frame", "APAKiSecondaryBar" .. i, root)
	SetBorder(bar2)
	bar2:EnableMouse(true)
	bar2.spec = i
	bar2.fill = bar2:CreateTexture(nil, "ARTWORK")
	bar2.fill:SetTexture(BAR_TEXTURE)
	bar2.fill:SetVertexColor(unpack(COLOR_SECOND))
	bar2:SetScript("OnEnter", BarTooltip)
	bar2:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.bar2 = bar2

	-- Numbers, with an invisible hover area so the tooltip also works when the bars are hidden
	local hit = CreateFrame("Frame", "APAKiText" .. i, root)
	hit:EnableMouse(true)
	hit.spec = i
	hit:SetScript("OnEnter", BarTooltip)
	hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.hit = hit
	row.text = hit:CreateFontString(nil, "OVERLAY")
	row.text:SetAllPoints(hit)

	return row
end

function ns:CreateDisplay()
	root = CreateFrame("Frame", "APAKiFrame", UIParent)
	root:SetSize(100, 50)
	root:SetMovable(true)
	root:SetClampedToScreen(true)
	root:SetFrameStrata("MEDIUM")
	self.root = root

	-- AP item button (secure: clicking uses the item)
	apButton = CreateFrame("Button", "APAKiAPButton", root, "SecureActionButtonTemplate")
	apButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	apButton:SetAttribute("type", "item")
	apButton:SetAttribute("alt-type1", "apakinone") -- Alt+click is reserved for moving
	apButton:SetAttribute("alt-type2", "apakinone")
	SetBorder(apButton)
	apButton.icon = apButton:CreateTexture(nil, "ARTWORK")
	apButton.icon:SetPoint("TOPLEFT", 1, -1)
	apButton.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	apButton.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	apButton.cooldown = CreateFrame("Cooldown", "APAKiAPButtonCooldown", apButton, "CooldownFrameTemplate")
	apButton.cooldown:SetAllPoints(apButton.icon)
	apButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	apButton:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
	apButton:SetScript("OnMouseDown", StartMove)
	apButton:SetScript("OnMouseUp", StopMove)
	self.apButton = apButton

	apText = root:CreateFontString(nil, "OVERLAY")
	apText:SetJustifyH("CENTER")
	apText:SetPoint("TOP", apButton, "BOTTOM", 0, -2)

	numRows = GetNumSpecializations() or 0
	for i = 1, numRows do rows[i] = CreateRow(i) end

	self:Layout()
end

---------------------------------------------------------------------------
-- Layout (sizes / positions) - out of combat only
---------------------------------------------------------------------------
function ns:Layout()
	if not root then return end
	if InCombatLockdown() then self.pendingLayout = true return end
	self.pendingLayout = false

	-- Spec count can be 0 very early during login
	local n = GetNumSpecializations() or 0
	if n > numRows then
		for i = numRows + 1, n do rows[i] = CreateRow(i) end
		numRows = n
	end

	local db = self.db
	local A, S, W = db.apIconSize, db.specIconSize, db.barWidth
	local H1 = db.barHeight
	local gap = db.spacing
	local showBars = db.showBars
	local showNumbers = db.showNumbers
	local H2 = (showBars and db.showSecondaryBar) and db.secondaryBarHeight or 0
	local horizontal = (db.orientation == "HORIZONTAL")
	local _, isTop, isLeft = self:GetFixedCorner()

	ApplyFont(apText)
	local apTextH = db.showAPText and (db.fontSize + 4) or 0
	local numH = db.fontSize + 4
	local numW = math.ceil(db.fontSize * 6)
	local barBlock = H1 + ((H2 > 0) and (H2 + 1) or 0)

	-- 1) One spec "cell" and the positions inside it (offsets from the cell's top-left, y downwards)
	local cellW, cellH, iconX, iconY, barX, barY, numX, numY
	local textW, textH = numW, numH -- size of the numbers area
	if not horizontal then
		-- [icon][bar] numbers   (all on one line)
		cellH = math.max(S, showBars and barBlock or 0, showNumbers and numH or 0)
		iconX, iconY = 0, (cellH - S) / 2
		barX, barY = S + gap, (cellH - barBlock) / 2
		numX = S + gap + (showBars and (W + gap) or 0)
		numY = (cellH - numH) / 2
		cellW = numX + (showNumbers and numW or 0)
		if not showNumbers then cellW = showBars and (barX + W) or S end
	else
		-- icon / bar / numbers   (stacked, centred)
		-- Column width comes from the icon and bar only, so icons touch at spacing 0;
		-- numbers wider than the column wrap onto two lines ("[44]" over "90%")
		cellW = math.max(S, showBars and W or 0)
		iconX, iconY = (cellW - S) / 2, 0
		barX, barY = (cellW - W) / 2, S + gap
		textW = cellW
		textH = (numW > cellW) and (2 * (db.fontSize + 2) + 2) or numH
		numX = 0
		numY = S + gap + (showBars and (barBlock + gap) or 0)
		cellH = showNumbers and (numY + textH) or (showBars and (barY + barBlock) or S)
	end

	-- 2) The block of all spec cells (spec 1 first: top, or left)
	local blockW = horizontal and (n * cellW + math.max(n - 1, 0) * gap) or cellW
	local blockH = horizontal and cellH or (n * cellH + math.max(n - 1, 0) * gap)

	-- 3) Place AP block relative to the spec block; align both to the fixed corner so the
	--    AP icon doesn't move when a character has more or fewer specs
	local hasAP = db.showAPButton
	local apW, apH = hasAP and A or 0, hasAP and (A + apTextH) or 0
	local apGap = hasAP and gap * 2 or 0
	local pos = db.apPosition
	local frameW, frameH, apX, apY, blockX, blockY

	-- The AP icon is centred on the spec block along the side it is attached to
	-- (its amount text hangs below the icon and is not part of the centring)
	if pos == "TOP" or pos == "BOTTOM" then
		local x = math.floor((blockW - apW) / 2 + 0.5) -- whole pixels keep the icon edges sharp
		local left, right = math.min(0, x), math.max(blockW, x + apW)
		apX, blockX = x - left, -left
		frameW, frameH = right - left, apH + apGap + blockH
		if pos == "TOP" then apY, blockY = 0, apH + apGap else blockY, apY = 0, blockH + apGap end
	else
		local y = math.floor((blockH - apW) / 2 + 0.5) -- apW == icon height
		local top, bottom = math.min(0, y), math.max(blockH, y + apH)
		apY, blockY = y - top, -top
		frameW, frameH = apW + apGap + blockW, bottom - top
		if pos == "RIGHT" then blockX, apX = 0, blockW + apGap else apX, blockX = 0, apW + apGap end
	end
	root:SetSize(math.max(frameW, 1), math.max(frameH, 1))

	local function Put(frame, x, y)
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", root, "TOPLEFT", x, -y)
	end

	apButton:SetSize(A, A)
	Put(apButton, apX, apY)
	apText:SetWidth(A + gap * 2)

	-- 4) Spec cells
	for i = 1, numRows do
		local row = rows[i]
		local used = (i <= n)
		local cx = blockX + (horizontal and (i - 1) * (cellW + gap) or 0)
		local cy = blockY + (horizontal and 0 or (i - 1) * (cellH + gap))

		local b = row.button
		b:SetSize(S, S)
		Put(b, cx + iconX, cy + iconY)
		b.loot:SetSize(math.max(8, S * 0.5), math.max(8, S * 0.5))
		b.icon:SetTexture(select(4, GetSpecializationInfo(i)))
		b:SetShown(used)

		local bar, bar2 = row.bar, row.bar2
		bar:SetSize(W, H1)
		Put(bar, cx + barX, cy + barY)
		bar:SetShown(used and showBars)

		bar.unspent:SetTexture(db.barTexture)
		bar.bags:SetTexture(db.barTexture)
		bar2.fill:SetTexture(db.barTexture)

		bar2:SetSize(W, math.max(H2, 1))
		bar2:ClearAllPoints()
		bar2:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 1) -- share the 1px border
		bar2:SetShown(used and showBars and H2 > 0)

		ApplyFont(row.text)
		row.text:SetJustifyH(horizontal and "CENTER" or "LEFT")
		row.text:SetJustifyV(horizontal and "TOP" or "MIDDLE")
		row.text:SetWordWrap(horizontal)
		row.hit:SetSize(textW, textH)
		Put(row.hit, cx + numX, cy + numY)
		row.hit:SetShown(used and showNumbers)
	end

	self:ApplyPosition()
	self:UpdateVisibility()
	self:Refresh()
end

---------------------------------------------------------------------------
-- Visibility (state driver so it also works in combat)
---------------------------------------------------------------------------
function ns:UpdateVisibility()
	if not root then return end
	if InCombatLockdown() then self.pendingLayout = true return end
	local db = self.db
	local driver
	if not db.enabled or UnitLevel("player") < 10 then
		driver = "hide"
	elseif db.autoHide then
		driver = UnitOnTaxi("player") and "hide" or "[petbattle][vehicleui][combat] hide; show"
	else
		driver = "show"
	end
	RegisterStateDriver(root, "visibility", driver)
end

---------------------------------------------------------------------------
-- Refresh (values only; safe in combat)
---------------------------------------------------------------------------
local function SetGlow(frame, on)
	if not ns.LBG then return end
	if on then ns.LBG.ShowOverlayGlow(frame) else ns.LBG.HideOverlayGlow(frame) end
end

function ns:UpdateCooldown()
	local item = self.bags.item
	if apButton and item then
		local start, duration, enable = GetItemCooldown(item.id)
		CooldownFrame_Set(apButton.cooldown, start or 0, duration or 0, enable or 0)
	end
end

local function UpdateAPButton()
	local db = ns.db
	local item = ns.bags.item
	local visible = db.showAPButton and item ~= nil

	if not InCombatLockdown() then
		if visible then
			apButton:SetAttribute("item", item.bag .. " " .. item.slot)
		else
			apButton:SetAttribute("item", nil)
		end
		apButton:SetShown(visible)
		apButton:SetAlpha(1)
	else
		-- Can't hide/retarget a secure button in combat: fade it and fix it afterwards
		if not visible then apButton:SetAlpha(0) end
		ns.pendingLayout = true
	end

	if not visible then
		apText:SetText("")
		SetGlow(apButton, false)
		return
	end

	apButton.icon:SetTexture(item.texture)
	ns:UpdateCooldown()

	if db.showAPText then
		apText:SetText(ns.FormatShort(db.apTextTotal and ns:GetUsableAP() or item.value))
	else
		apText:SetText("")
	end

	-- Glow only if using all available AP gets the current spec a new trait
	local p = ns:GetSpecProgress(GetSpecialization() or 0)
	SetGlow(apButton, db.apGlow and p and not p.maxed and p.available > 0)
end

local function UpdateRow(i)
	local db = ns.db
	local row = rows[i]
	local b, bar, bar2 = row.button, row.bar, row.bar2
	local specID = GetSpecializationInfo(i)

	-- Active spec highlight
	if i == GetSpecialization() then
		b:SetBackdropBorderColor(1, 0.82, 0, 1)
	else
		b:SetBackdropBorderColor(0, 0, 0, 1)
	end
	b:SetAlpha(UnitLevel("player") < 10 and 0.5 or 1)

	-- Loot spec indicator ("pouch"): solid = explicitly set, faded = following the current spec
	local loot = GetLootSpecialization()
	if loot ~= 0 and loot == specID then
		b.loot:SetAlpha(1)
		b.loot:Show()
	elseif loot == 0 and i == GetSpecialization() then
		b.loot:SetAlpha(0.45)
		b.loot:Show()
	else
		b.loot:Hide()
	end

	local p = ns:GetSpecProgress(i)
	SetGlow(b, db.specGlow and p and not p.maxed and p.available > 0)

	local W = bar:GetWidth() - 2
	local H = bar:GetHeight() - 2
	local function Fill(tex, x, pct, color)
		local w = W * math.max(0, math.min(100, pct)) / 100
		if w < 0.5 then tex:Hide() return end
		tex:ClearAllPoints()
		tex:SetPoint("TOPLEFT", bar, "TOPLEFT", 1 + x, -1)
		tex:SetSize(w, H)
		tex:SetVertexColor(unpack(color))
		tex:Show()
		return w
	end

	local text
	if not p then
		bar.unspent:Hide()
		bar.bags:Hide()
		bar2.fill:Hide()
		text = "[?]"
	elseif p.maxed then
		Fill(bar.unspent, 0, 100, COLOR_MAXED)
		bar.bags:Hide()
		bar2.fill:Hide()
		text = format("[%d] MAX", p.ranks)
	elseif p.available > 0 then
		-- Next rank is (or will be) reached: main bar stays full, secondary bar shows progress beyond it
		Fill(bar.unspent, 0, 100, COLOR_FULL)
		bar.bags:Hide()
		local w2 = (bar2:GetWidth() - 2) * math.min(100, p.pctNext) / 100
		if w2 >= 0.5 then
			bar2.fill:ClearAllPoints()
			bar2.fill:SetPoint("TOPLEFT", bar2, "TOPLEFT", 1, -1)
			bar2.fill:SetSize(w2, math.max(1, bar2:GetHeight() - 2))
			bar2.fill:Show()
		else
			bar2.fill:Hide()
		end
		text = format("x%d", p.available)
		if db.alwaysShowRanks then text = format("[%d] %s", p.ranks, text) end
	else
		local w = Fill(bar.unspent, 0, p.pctUnspent, COLOR_UNSPENT) or 0
		Fill(bar.bags, w, p.pctBags, COLOR_BAGS)
		bar2.fill:Hide()
		text = format("[%d] %d%%", p.ranks, math.floor(p.pctTotal))
	end
	row.text:SetText(text)
end

function ns:Refresh()
	if not root then return end
	UpdateAPButton()
	local n = math.min(numRows, GetNumSpecializations() or 0)
	for i = 1, n do UpdateRow(i) end
end

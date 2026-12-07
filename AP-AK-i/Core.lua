--[[ AP-AK-i - Core
	Settings, per-character artifact cache, bag/bank scanning and artifact rank maths.
	Rank maths, AP item database and spell-description parsing are derived from TotalAP (GPL3).
]]

local addonName, ns = ...

ns.LBG = LibStub and LibStub("LibButtonGlow-1.0", true)

---------------------------------------------------------------------------
-- Defaults
---------------------------------------------------------------------------
ns.defaults = {
	-- General
	enabled = true,
	autoHide = false,            -- hide while in combat / vehicle / pet battle / on a taxi
	showLoginMessage = true,
	gearFix = true,              -- spec change: the old legendaries come off first (Gear.lua)
	orientation = "VERTICAL",    -- "VERTICAL": specs stacked, "HORIZONTAL": specs side by side
	anchor = "TOP",              -- vertical:   "TOP" = extra specs grow downwards, "BOTTOM" = upwards
	growH = "RIGHT",             -- horizontal: "RIGHT" = extra specs grow to the right, "LEFT" = to the left
	apPosition = "LEFT",         -- AP icon relative to the spec icons: LEFT / RIGHT / TOP / BOTTOM
	x = nil, y = nil,            -- position (offset from UIParent BOTTOMLEFT to our TOPLEFT/BOTTOMLEFT)

	-- AP item button
	showAPButton = true,
	showAPText = true,
	apTextTotal = false,         -- show total AP in bags instead of the shown item's value
	apGlow = true,
	includeBank = false,         -- count AP items stored in the bank

	-- Spec icons / bars
	specGlow = false,
	showBars = true,
	showNumbers = true,          -- "[44] 90%" / "x3" (independent of the bars)
	showSecondaryBar = true,
	alwaysShowRanks = false,     -- keep "[ranks]" in front of "x N"
	barTooltip = true,

	-- Numbers
	localizedNumbers = false,    -- false: 4.1m / 100k, true: client-locale format (4.1M, 4,1 Mio. ...)

	-- AP item tooltips (bags)
	tooltipEnabled = true,
	tooltipShowCounter = true,
	tooltipShowProgress = true,

	-- Sizes (pixels)
	apIconSize = 44,
	specIconSize = 22,
	barWidth = 120,
	barHeight = 14,
	secondaryBarHeight = 3,
	spacing = 4,
	barTexture = "Interface\\TargetingFrame\\UI-StatusBar",

	-- Font
	font = "Fonts\\FRIZQT__.TTF",
	fontSize = 11,
	fontOutline = "OUTLINE",
}

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local CHAT_PREFIX = "|cff3296faAP-AK-i|r: "
function ns.Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage(CHAT_PREFIX .. tostring(msg))
end

local function FQCN()
	return format("%s - %s", UnitName("player"), GetRealmName())
end

local function CopyDefaults(src, dst)
	for k, v in pairs(src) do
		if dst[k] == nil or (v ~= nil and type(dst[k]) ~= type(v)) then
			dst[k] = v
		end
	end
	return dst
end

---------------------------------------------------------------------------
-- Saved variables
---------------------------------------------------------------------------
function ns:InitDB()
	APAKiDB = APAKiDB or {}
	APAKiDB.profile = CopyDefaults(self.defaults, APAKiDB.profile or {})
	APAKiDB.chars = APAKiDB.chars or {}

	local key = FQCN()
	local char = APAKiDB.chars[key] or {}
	char.specs = char.specs or {}
	char.bank = char.bank or { ap = 0, items = 0 }
	char.akLevel = char.akLevel or 0
	APAKiDB.chars[key] = char

	self.db = APAKiDB.profile
	self.char = char

	-- One-time import of TotalAP's cache (only available while TotalAP is still enabled)
	local tap = _G.TotalArtifactPowerCache
	if type(tap) == "table" and type(tap[key]) == "table" then
		for spec = 1, 4 do
			local e = tap[key][spec]
			if type(e) == "table" and not char.specs[spec]
				and type(e.numTraitsPurchased) == "number" and type(e.thisLevelUnspentAP) == "number" then
				char.specs[spec] = { ranks = e.numTraitsPurchased, unspent = e.thisLevelUnspentAP, tier = e.artifactTier or 2 }
			end
		end
	end
end

function ns:ResetSettings()
	wipe(APAKiDB.profile)
	CopyDefaults(self.defaults, APAKiDB.profile)
	self.db = APAKiDB.profile
end

---------------------------------------------------------------------------
-- Number formatting (TotalAP's FormatShort)
---------------------------------------------------------------------------
local function NumberFormat(locale)
	return ns.GetLocaleNumberFormat(locale) or ns.GetLocaleNumberFormat("enUS")
end

function ns.FormatShort(value)
	if type(value) ~= "number" then return "" end
	local fmt, decimalSeparator, unitsPattern = "%d", ".", "[k|m|b]"

	if not ns.db.localizedNumbers then
		if value >= 1e9 then fmt, value = "%.1fb", value / 1e9
		elseif value >= 1e7 then fmt, value = "%.1fm", value / 1e6
		elseif value >= 1e6 then fmt, value = "%.2fm", value / 1e6
		elseif value >= 1e5 then fmt, value = "%.0fk", value / 1e3
		elseif value >= 1e4 then fmt, value = "%.1fk", value / 1e3
		else fmt, value = "%d", math.floor(value + 0.5) end
	else
		value = math.floor(value + 0.5)
		local formatTable = NumberFormat(GetLocale())
		for _, v in ipairs(formatTable.unitsShort) do
			if value >= v.divisor then
				fmt = "%." .. v.numDigits .. "f" .. v.unitString
				value = value / v.divisor
				decimalSeparator = formatTable.decimalSeparator
				unitsPattern = v.unitString:gsub(" ", "%%s"):gsub("%.", "%%.")
				break
			end
		end
	end

	local s = fmt:format(value)
	local int, frac, unit = s:match("^(%d+)%.([1-9]?)0*(" .. unitsPattern .. ")")
	if int and unit then
		if frac and frac ~= "" then return int .. decimalSeparator .. frac .. unit end
		return int .. unit
	end
	return s
end

---------------------------------------------------------------------------
-- AP item scanning
---------------------------------------------------------------------------
local function ClassEscape(c)
	if c == "." or c == "%" or c == "-" or c == "]" or c == "^" then return "%" .. c end
	if c == " " then return "%s" end
	return c
end

local function PatternEscape(s)
	return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

--- Extracts the AP amount from an "Empowering" spell description (any client locale)
function ns.ParseAP(desc)
	if type(desc) ~= "string" or desc == "" then return end
	local f = NumberFormat(GetLocale())
	local ts, ds = f.thousandsSeparator or ",", f.decimalSeparator or "."
	local raw = desc:match("(%d[%d" .. ClassEscape(ts) .. ClassEscape(ds) .. "]*)")
	if not raw then return end
	raw = raw:gsub("[^%d]+$", "")                     -- drop trailing separators/punctuation
	raw = raw:gsub(PatternEscape(ts), "")             -- thousands separators
	raw = raw:gsub(PatternEscape(ds), ".")            -- decimal separator -> "."
	local n = tonumber(raw)
	if not n then return end
	if f.unitsTable then
		for _, entry in ipairs(f.unitsTable) do
			for word, mult in pairs(entry) do
				if desc:find(word, 1, true) then return math.floor(n * mult + 0.5) end
			end
		end
	end
	return n
end

--- Returns the AP value of an item (nil if not an AP item, false if the value couldn't be read yet)
function ns.GetItemAP(itemID)
	local spellID = itemID and ns.DB.itemEffects[itemID]
	if not spellID then return nil end
	return ns.ParseAP(GetSpellDescription(spellID)) or false
end

ns.bags = { ap = 0, items = 0, item = nil }

local retryPending = false
local function ScheduleRetry()
	if retryPending then return end
	retryPending = true
	C_Timer.After(2, function()
		retryPending = false
		ns:ScanBags()
		ns:Refresh()
	end)
end

local function ScanContainers(bagList)
	local total, count, first, unreadable = 0, 0, nil, false
	for _, bag in ipairs(bagList) do
		for slot = 1, GetContainerNumSlots(bag) do
			local itemID = GetContainerItemID(bag, slot)
			if itemID and ns.DB.itemEffects[itemID] then
				local value = ns.GetItemAP(itemID)
				local stack = select(2, GetContainerItemInfo(bag, slot)) or 1
				count = count + stack
				if value then
					total = total + value * stack
				else
					unreadable = true
				end
				if not first then
					first = { id = itemID, bag = bag, slot = slot, value = value or 0, texture = GetItemIcon(itemID) }
				end
			end
		end
	end
	return total, count, first, unreadable
end

function ns:ScanBags()
	local list = {}
	for bag = BACKPACK_CONTAINER, NUM_BAG_SLOTS do list[#list + 1] = bag end
	local total, count, first, unreadable = ScanContainers(list)
	self.bags.ap, self.bags.items, self.bags.item = total, count, first
	if unreadable then ScheduleRetry() end
end

function ns:ScanBank()
	local list = { BANK_CONTAINER }
	for bag = NUM_BAG_SLOTS + 1, NUM_BAG_SLOTS + NUM_BANKBAGSLOTS do list[#list + 1] = bag end
	local total, count = ScanContainers(list)
	self.char.bank.ap, self.char.bank.items = total, count
end

---------------------------------------------------------------------------
-- Artifact scanning
---------------------------------------------------------------------------
--- Returns the spec number whose artifact weapon is currently equipped (nil if none)
function ns:GetEquippedArtifactSpec()
	if not (C_ArtifactUI and HasArtifactEquipped and HasArtifactEquipped()) then return end
	local classID = select(3, UnitClass("player"))
	local classDB = ns.DB.artifacts and ns.DB.artifacts[classID]
	if not classDB then return end
	for spec = 1, GetNumSpecializations() do
		local e = classDB[spec]
		if e and e.itemID and IsEquippedItem(e.itemID) then return spec end
	end
end

function ns:ScanArtifact()
	local spec = self:GetEquippedArtifactSpec()
	if not spec then return end
	local _, _, _, _, unspent, ranks, _, _, _, _, _, _, tier = C_ArtifactUI.GetEquippedArtifactInfo()
	if type(unspent) ~= "number" or type(ranks) ~= "number" then return end
	if type(tier) ~= "number" or tier < 1 or tier > 2 then
		-- Invalid value from the API: keep what we knew, otherwise assume tier 1 while within its 54-rank range
		local old = self.char.specs[spec]
		tier = (old and (old.tier == 1 or old.tier == 2) and old.tier) or ((ranks <= 54) and 1 or 2)
	end
	self.char.specs[spec] = { ranks = ranks, unspent = unspent, tier = tier }

	local ak = C_ArtifactUI.GetArtifactKnowledgeLevel and C_ArtifactUI.GetArtifactKnowledgeLevel()
	if type(ak) == "number" and ak > 0 then self.char.akLevel = ak end
end

local rescanPending = false
function ns:ScheduleArtifactRescan()
	if rescanPending then return end
	rescanPending = true
	C_Timer.After(1, function()
		rescanPending = false
		ns:ScanArtifact()
		ns:Refresh()
	end)
end

---------------------------------------------------------------------------
-- Rank maths
---------------------------------------------------------------------------
local TIER1_MAX = 54

-- Costs must use the artifact's real tier: from rank 35 on, tier 2 uses a far steeper cost curve than tier 1
local function Cost(rank, tier)
	return C_ArtifactUI.GetCostForPointAtRank(rank, tier or 1) or 0
end

--- Number of ranks purchasable with the given AP; also returns leftover AP and cost of the following rank
function ns.Purchasable(ranks, ap, tier)
	local n, cost = 0, Cost(ranks, tier)
	while cost > 0 and ap >= cost and n < 300 do
		if tier == 1 and ranks + n >= TIER1_MAX then break end
		ap = ap - cost
		n = n + 1
		cost = Cost(ranks + n, tier)
	end
	if tier == 1 then
		n = math.min(n, math.max(0, TIER1_MAX - ranks))
	end
	return n, ap, cost
end

function ns:GetUsableAP()
	return self.bags.ap + ((self.db.includeBank and self.char.bank.ap) or 0)
end

--- Computes everything the display needs for one spec (nil if the spec was never scanned)
function ns:GetSpecProgress(spec)
	local d = self.char.specs[spec]
	if not (d and d.ranks and d.unspent) then return end

	local p = { ranks = d.ranks, unspent = d.unspent, tier = d.tier }
	local extra = self:GetUsableAP()
	p.cost = Cost(d.ranks, d.tier)
	p.maxed = (p.cost <= 0) or (d.tier == 1 and d.ranks >= TIER1_MAX)
	if p.maxed then
		p.available, p.pctUnspent, p.pctBags, p.pctNext = 0, 100, 0, 0
		return p
	end

	p.available, p.leftover, p.nextCost = ns.Purchasable(d.ranks, d.unspent + extra, d.tier)
	p.pctUnspent = math.min(100, d.unspent / p.cost * 100)
	p.pctBags = math.min(100 - p.pctUnspent, extra / p.cost * 100)
	p.pctTotal = (d.unspent + extra) / p.cost * 100
	p.pctNext = (p.available > 0 and p.nextCost and p.nextCost > 0) and (p.leftover / p.nextCost * 100) or 0
	return p
end

---------------------------------------------------------------------------
-- Artifact research (AK) shipment info (from TotalAP)
---------------------------------------------------------------------------
function ns.GetResearchInfo()
	if not (C_Garrison and C_Garrison.GetLooseShipments) then return end
	local shipments = C_Garrison.GetLooseShipments(LE_GARRISON_TYPE_7_0)
	if not shipments then return end
	for i = 1, #shipments do
		local name, texture, _, ready, total, creationTime, duration, timeLeftString = C_Garrison.GetLandingPageShipmentInfoByContainerID(shipments[i])
		if name and texture == 237446 then -- Artifact Research Notes
			return timeLeftString, ready or 0, total or 0
		end
	end
end

---------------------------------------------------------------------------
-- Item tooltip additions for AP items (from TotalAP)
---------------------------------------------------------------------------
local GOLD = { 230 / 255, 204 / 255, 128 / 255 }

local function OnTooltipSetItem(tt)
	local db = ns.db
	if not (db and db.tooltipEnabled) then return end
	local _, link = tt:GetItem()
	local itemID = link and GetItemInfoInstant(link)
	if not (itemID and ns.DB.itemEffects[itemID]) then return end

	if db.tooltipShowCounter and ns.bags.items > 0 then
		tt:AddLine(" ")
		tt:AddLine(format("%s Artifact Power in bags (%d items)", ns.FormatShort(ns.bags.ap), ns.bags.items), unpack(GOLD))
		if db.includeBank and ns.char.bank.items > 0 then
			tt:AddLine(format("%s Artifact Power in bank (%d items)", ns.FormatShort(ns.char.bank.ap), ns.char.bank.items), unpack(GOLD))
		end
	end

	if db.tooltipShowProgress then
		local p = ns:GetSpecProgress(GetSpecialization() or 0)
		if p and not p.maxed then
			if p.available > 1 then
				tt:AddLine(format("%d new traits available - use AP now to level up!", p.available), 0, 1, 0)
			elseif p.available == 1 then
				tt:AddLine("New trait available - use AP now to level up!", 0, 1, 0)
			else
				tt:AddLine(format("Progress towards next trait: %d%%", p.pctTotal))
				local value = ns.GetItemAP(itemID)
				if value and p.cost > 0 then
					local pct = value / p.cost * 100
					tt:AddLine(format("This item will add: %s%d%%", pct > 100 and ">" or "", math.min(100, math.floor(pct + 0.5))))
				end
			end
		elseif p and p.maxed then
			tt:AddLine("Maximum number of traits unlocked", 0, 1, 0)
		end
	end
	tt:Show()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
ns.state = { bankOpen = false }

local function OnEvent(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 ~= addonName then return end
		ns:InitDB()
		GameTooltip:HookScript("OnTooltipSetItem", OnTooltipSetItem)
		if ns.CreateOptions then ns:CreateOptions() end
		events:UnregisterEvent("ADDON_LOADED")
		return

	elseif event == "PLAYER_LOGIN" then
		ns:CreateDisplay()
		if ns.db.showLoginMessage then
			ns.Print("loaded. Type |cffffd100/apaki|r for options. Alt+drag to move.")
		end
		if C_Garrison and C_Garrison.RequestLandingPageShipmentInfo then
			C_Garrison.RequestLandingPageShipmentInfo()
		end
		return

	elseif event == "PLAYER_ENTERING_WORLD" then
		ns:ScanBags()
		ns:ScanArtifact()
		ns:Layout()

	elseif event == "BAG_UPDATE_DELAYED" then
		ns:ScanBags()
		if ns.state.bankOpen then ns:ScanBank() end
		-- Using an AP item changes the bags and the artifact at (almost) the same time:
		-- re-read the artifact now and once more shortly after, in case its XP arrives later
		ns:ScanArtifact()
		ns:ScheduleArtifactRescan()

	elseif event == "ARTIFACT_XP_UPDATE" or event == "ARTIFACT_XP" or event == "ARTIFACT_UPDATE" or event == "PLAYER_EQUIPMENT_CHANGED" then
		ns:ScanArtifact()

	elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
		if event == "PLAYER_SPECIALIZATION_CHANGED" and arg1 and arg1 ~= "player" then return end
		ns:ScanArtifact()

	elseif event == "BANKFRAME_OPENED" then
		ns.state.bankOpen = true
		ns:ScanBank()

	elseif event == "BANKFRAME_CLOSED" then
		ns.state.bankOpen = false
		return

	elseif event == "PLAYERBANKSLOTS_CHANGED" then
		if ns.state.bankOpen then ns:ScanBank() end

	elseif event == "PLAYER_REGEN_ENABLED" then
		if ns.pendingLayout then ns:Layout() return end

	elseif event == "PLAYER_CONTROL_LOST" or event == "PLAYER_CONTROL_GAINED" or event == "PLAYER_LEVEL_UP" then
		ns:UpdateVisibility()

	elseif event == "BAG_UPDATE_COOLDOWN" then
		if ns.UpdateCooldown then ns:UpdateCooldown() end
		return
	end

	ns:Refresh()
end

events:SetScript("OnEvent", OnEvent)
for _, e in ipairs({
	"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD",
	"BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN",
	"ARTIFACT_XP_UPDATE", "ARTIFACT_XP", "ARTIFACT_UPDATE", "PLAYER_EQUIPMENT_CHANGED",
	"PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_LOOT_SPEC_UPDATED",
	"BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
	"PLAYER_REGEN_ENABLED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_LEVEL_UP",
}) do
	pcall(events.RegisterEvent, events, e) -- tolerate event names this client doesn't know
end

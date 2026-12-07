--[[ AP-AK-i - Gear: the legendary swap order on a spec change.

	The game equips the set assigned to the new spec piece by piece. When the legendaries of the two sets sit in different
	slots, it may put a new one on before an old one came off, the limit of two is passed and that swap is refused.

	This is not an equipment manager: the sets stay the game's. Only the old legendaries that are leaving go to the bags
	  1. before a spec change started from our spec icons (and back on, if the change is cancelled);
	  2. after any other equipment set swap that ended up incomplete, and then the same set is equipped once more.
]]

local addonName, ns = ...

local LEGENDARY = 5
local LAST_ARMOR_SLOT = 15 -- 1..15: armor, rings, trinkets, cloak (16 and up are weapons: artifacts)

local pending       -- the spec change we started with gear taken off: { spec, removed, idle }
local waiting       -- a set to repair after combat
local repairing     -- true while we equip a set ourselves
local checks = 0    -- the newest scheduled check (older ones do nothing)

local function SetOfSpec(spec)
	if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then return end
	for _, setID in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
		if C_EquipmentSet.GetEquipmentSetAssignedSpec(setID) == spec then return setID end
	end
end

local function IsLegendaryID(itemID)
	return select(3, GetItemInfo(itemID)) == LEGENDARY
end

--- What stands in the way of a set: the slots whose legendary is leaving, and how many legendaries the set still has to put
-- on a slot that holds none.
local function Conflicts(setID)
	local wanted = C_EquipmentSet.GetItemIDs(setID) or {}
	local ignored = C_EquipmentSet.GetIgnoredSlots(setID) or {}
	local leaving, incoming = {}, 0
	for slot = 1, LAST_ARMOR_SLOT do
		if not ignored[slot] then
			local worn = GetInventoryItemID("player", slot)
			local want = wanted[slot]
			want = (want and want > 1) and want or nil -- (0 / 1: nothing there)
			if worn ~= want then
				local wornLegendary = worn and GetInventoryItemQuality("player", slot) == LEGENDARY
				local wantLegendary = want and IsLegendaryID(want)
				if wornLegendary and not wantLegendary then
					leaving[#leaving + 1] = { slot = slot, id = worn }
				elseif wantLegendary and not wornLegendary then
					incoming = incoming + 1
				end
			end
		end
	end
	return leaving, incoming
end

--- Empty places in the ordinary bags (not the profession bags).
local function FreePlaces(needed)
	local places = {}
	for bag = BACKPACK_CONTAINER, NUM_BAG_SLOTS do
		local _, family = GetContainerNumFreeSlots(bag)
		if family == 0 then
			for _, slot in ipairs(GetContainerFreeSlots(bag) or {}) do
				places[#places + 1] = { bag = bag, slot = slot }
				if #places >= needed then return places end
			end
		end
	end
end

--- Moves the leaving legendaries to the bags. Returns the ones that moved, or nil when nothing could be done.
local function TakeOff(leaving)
	if GetCursorInfo() then return end -- (something is on the cursor: leave it alone)
	local places = FreePlaces(#leaving)
	if not places then
		ns.Print(format("free %d bag slot(s) so the old legendaries can come off first.", #leaving))
		return
	end
	local removed = {}
	for i, item in ipairs(leaving) do
		if not IsInventoryItemLocked(item.slot) then
			PickupInventoryItem(item.slot)
			if CursorHasItem() then
				PickupContainerItem(places[i].bag, places[i].slot)
				ClearCursor() -- (if the bag did not take it, it goes back where it was)
				removed[#removed + 1] = item
			end
		end
	end
	return removed
end

local function Busy()
	return InCombatLockdown() or UnitIsDeadOrGhost("player")
end

---------------------------------------------------------------------------
-- 2. The safety net: a set that ended up incomplete
---------------------------------------------------------------------------
local function Equipped(setID)
	return select(4, C_EquipmentSet.GetEquipmentSetInfo(setID))
end

local function Repair(setID)
	if not ns.db.gearFix then return end
	if Busy() then waiting = setID return end
	if Equipped(setID) then return end
	local leaving, incoming = Conflicts(setID)
	if incoming == 0 then return end -- (incomplete for some other reason: not ours to solve)
	if #leaving > 0 then
		local removed = TakeOff(leaving)
		if not removed or #removed == 0 then return end
	end
	C_Timer.After(0.5, function()
		if Busy() then waiting = setID return end
		repairing = true
		C_EquipmentSet.UseEquipmentSet(setID)
		repairing = false
	end)
end

--- One check, a moment after the last swap that asked for it (so a retry of ours never asks for another).
local function CheckLater(setID)
	checks = checks + 1
	local mine = checks
	C_Timer.After(1.5, function()
		if mine == checks and not pending then Repair(setID) end
	end)
end

---------------------------------------------------------------------------
-- 1. A spec change from our icons
---------------------------------------------------------------------------
local function PutBack(removed)
	for _, item in ipairs(removed) do
		EquipItemByName(item.id, item.slot)
	end
end

-- Follows the cast: done when the spec changed; cancelled when twice in a row nothing is being cast and it did not.
local function Follow(change)
	C_Timer.After(1, function()
		if pending ~= change then return end
		if GetSpecialization() == change.spec then
			pending = nil
			local setID = SetOfSpec(change.spec)
			if setID then CheckLater(setID) end
			return
		end
		change.idle = UnitCastingInfo("player") and 0 or change.idle + 1
		if change.idle < 2 then
			Follow(change)
		elseif not InCombatLockdown() then
			pending = nil
			PutBack(change.removed)
		else
			pending = nil
			ns.Print("the spec change did not happen; equip your legendaries again after combat.")
		end
	end)
end

function ns:SwitchSpec(spec)
	local removed
	if self.db.gearFix and not pending and not Busy() and not UnitCastingInfo("player") then
		local setID = SetOfSpec(spec)
		if setID then
			local leaving, incoming = Conflicts(setID)
			if incoming > 0 and #leaving > 0 then
				removed = TakeOff(leaving)
			end
		end
	end
	if removed and #removed > 0 then
		pending = { spec = spec, removed = removed, idle = 0 }
		Follow(pending)
	end
	SetSpecialization(spec)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
if C_EquipmentSet and C_EquipmentSet.UseEquipmentSet then
	hooksecurefunc(C_EquipmentSet, "UseEquipmentSet", function(setID)
		if ns.db and ns.db.gearFix and not repairing then CheckLater(setID) end
	end)
end

local lastSpec -- (the game also sends the event without a change of spec: your gear is left alone then)
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, unit)
	if event == "PLAYER_LOGIN" then lastSpec = GetSpecialization() return end
	if not (ns.db and ns.db.gearFix) then return end
	if event == "PLAYER_SPECIALIZATION_CHANGED" then
		if unit and unit ~= "player" then return end
		local spec = GetSpecialization()
		if spec == lastSpec then return end
		lastSpec = spec
		local setID = spec and SetOfSpec(spec)
		if pending and pending.spec == spec then pending = nil end
		if setID then CheckLater(setID) end
	elseif waiting then
		local setID = waiting
		waiting = nil
		CheckLater(setID)
	end
end)

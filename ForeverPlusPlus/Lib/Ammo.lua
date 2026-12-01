-- Ammo: whether the player's ranged weapon fires ammo, how much of the ammo in their ammo slot
-- they carry, for Low Ammo Warning, and the plain decision of when a warning is due.
--
-- Forever keeps Classic's ammo slot (inventory slot 0, INVSLOT_AMMO): its paper doll has
-- CharacterAmmoSlot, shown while UnitUsesAmmo("player"), which holds an item only while
-- GetInventoryItemTexture("player", 0) has one, and then shows GetInventoryItemCount("player", 0),
-- the bags' total of the ammo put there (Gethe/wow-ui-source
-- `forever` branch, Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua, read 2026-12-01). Counts
-- of the player's own items aren't among the values the client makes secret, but each is checked
-- with ns.IsNumber first, so one that ever comes back secret counts as unknown.
local _, ns = ...

local GetInventoryItemCount, GetInventoryItemID = GetInventoryItemCount, GetInventoryItemID
local GetInventoryItemTexture, GetInventorySlotInfo = GetInventoryItemTexture, GetInventorySlotInfo
local UnitUsesAmmo, C_Item, C_PaperDollInfo = UnitUsesAmmo, C_Item, C_PaperDollInfo
local select, pcall, tostring = select, pcall, tostring

local Ammo = {
    SLOT = 0, -- INVSLOT_AMMO
    RANGED_SLOT = 18, -- INVSLOT_RANGED
}
ns.Ammo = Ammo

-- The ranged weapons that fire ammo, by Enum.ItemWeaponSubclass: Bows, Guns, and Crossbows.
-- Only read when the client has no UnitUsesAmmo.
local FIRES_AMMO = { [2] = true, [3] = true, [18] = true }
local WEAPON = 2 -- Enum.ItemClass.Weapon

-- Whether the ranged slot holds a bow, gun, or crossbow; nil when it can't be told.
local function firesAmmo()
    local itemID = GetInventoryItemID("player", Ammo.RANGED_SLOT)
    if not ns.IsNumber(itemID) then
        return false
    end
    if not (C_Item and C_Item.GetItemInfoInstant) then
        return nil
    end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    if not (ns.IsNumber(classID) and ns.IsNumber(subclassID)) then
        return nil
    end
    return classID == WEAPON and FIRES_AMMO[subclassID] == true
end

---Whether the player's ranged weapon needs ammo to fire: the client's own UnitUsesAmmo, which
---Blizzard's paper doll shows the ammo slot by, and a bow, gun, or crossbow in the ranged slot.
---Both, since UnitUsesAmmo alone was true for a Rogue with a thrown weapon, who then got "1 shot
---left" at every login (a player's report, 2026-12-01). Without UnitUsesAmmo the weapon decides.
---False when the client has no ammo at all (C_PaperDollInfo.AmmoNeeded).
---@return boolean
function Ammo.UsesAmmo()
    if C_PaperDollInfo and C_PaperDollInfo.AmmoNeeded and not ns.IsTrue(C_PaperDollInfo.AmmoNeeded()) then
        return false
    end
    local fires = firesAmmo()
    if UnitUsesAmmo then
        -- A weapon whose type can't be read leaves it to the client.
        return ns.IsTrue(UnitUsesAmmo("player")) and fires ~= false
    end
    return fires == true
end

local PROJECTILE = 6 -- Enum.ItemClass.Projectile: arrows and bullets

---The ammo in the ammo slot: how many the bags hold, and its item ID. 0 and nil when the slot is
---empty; a count of nil when it can't be read.
---
---Empty is what Blizzard's paper doll calls empty: no texture (PaperDollItemSlotButton_Update shows
---a count only when GetInventoryItemTexture has one, and 0 otherwise). An item ID alone isn't
---enough: a Warrior with an empty ammo slot was told "1 shot left" (a player's report,
---2026-12-01), so on this client the slot answered an item ID and GetInventoryItemCount 1 with
---nothing in it, as Classic's GetInventoryItemCount does for an empty slot. Something in the slot
---that the client says isn't a projectile is empty too. The count is the lower of the slot's and
---the bags' total of its item, so one that answers 1 for nothing can't hide the other's 0.
---@return number? count
---@return number? itemID
function Ammo.Count()
    if GetInventoryItemTexture then
        local texture = GetInventoryItemTexture("player", Ammo.SLOT)
        if ns.IsReadable(texture) and not texture then
            return 0, nil
        end
    end
    local itemID = GetInventoryItemID("player", Ammo.SLOT)
    if not ns.IsNumber(itemID) then
        return 0, nil
    end
    if C_Item and C_Item.GetItemInfoInstant then
        local classID = select(6, C_Item.GetItemInfoInstant(itemID))
        if ns.IsNumber(classID) and classID ~= PROJECTILE then
            return 0, nil
        end
    end
    local slotCount = GetInventoryItemCount("player", Ammo.SLOT)
    local bagCount = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID)
    slotCount = ns.IsNumber(slotCount) and slotCount or nil
    bagCount = ns.IsNumber(bagCount) and bagCount or nil
    if slotCount and bagCount then
        return math.min(slotCount, bagCount), itemID
    end
    return slotCount or bagCount, itemID
end

---What each ammo API answers now, for Low Ammo Warning's Debug page: the ranged slot's item, the
---ammo slot's ID, texture, item ID, and count, the bags' count of that item, its item class, and
---UnitUsesAmmo and C_PaperDollInfo.AmmoNeeded, each as tostring gives it.
---@return table
function Ammo.Probe()
    local function call(fn, ...)
        if not fn then
            return "none"
        end
        local ok, a = pcall(fn, ...)
        if not ok then
            return "error"
        end
        return ns.IsReadable(a) and tostring(a) or "secret"
    end
    local itemID = GetInventoryItemID("player", Ammo.SLOT)
    local readableID = ns.IsNumber(itemID) and itemID or nil
    local instant = C_Item and C_Item.GetItemInfoInstant
    return {
        ranged = call(GetInventoryItemID, "player", Ammo.RANGED_SLOT),
        slot = Ammo.SLOT,
        slotByName = call(GetInventorySlotInfo, "AmmoSlot"),
        texture = call(GetInventoryItemTexture, "player", Ammo.SLOT),
        itemID = call(GetInventoryItemID, "player", Ammo.SLOT),
        slotCount = call(GetInventoryItemCount, "player", Ammo.SLOT),
        bagCount = readableID and call(C_Item and C_Item.GetItemCount, readableID) or "none",
        class = readableID and instant and call(function(id)
            return select(6, instant(id))
        end, readableID) or "none",
        usesAmmo = call(UnitUsesAmmo, "player"),
        ammoNeeded = call(C_PaperDollInfo and C_PaperDollInfo.AmmoNeeded),
        count = tostring((Ammo.Count())),
        uses = tostring(Ammo.UsesAmmo()),
    }
end

-- The warning levels, from least to most urgent.
local RANK = { ok = 0, low = 1, out = 2 }

---The warning level of `count`: "out" at 0 (when `out` is true; otherwise it is only "low"),
---"low" below `threshold`, and "ok" at or above it or when the count is unknown.
---@param count number?
---@param threshold number
---@param out boolean? whether running out is a level of its own
---@return string level "ok", "low", or "out"
function Ammo.Level(count, threshold, out)
    if not count then
        return "ok"
    end
    if count <= 0 and out then
        return "out"
    end
    if count < threshold or count <= 0 then
        return "low"
    end
    return "ok"
end

---Whether going from level `last` to `now` should warn: only when it gets worse, so a warning
---comes once per drop below the threshold (and once more on running out), and again only after
---restocking has brought it back up. `last` nil is "ok".
---@param last string?
---@param now string
---@return boolean
function Ammo.ShouldWarn(last, now)
    return (RANK[now] or 0) > (RANK[last or "ok"] or 0)
end

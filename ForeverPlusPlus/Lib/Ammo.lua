-- Ammo: whether the player's ranged weapon fires ammo, how much of the ammo in their ammo slot
-- they carry, for Low Ammo Warning, and the plain decision of when a warning is due.
--
-- Forever keeps Classic's ammo slot (inventory slot 0, INVSLOT_AMMO): its paper doll has
-- CharacterAmmoSlot, shown while UnitUsesAmmo("player"), whose count is
-- GetInventoryItemCount("player", 0), the bags' total of the ammo put there (Gethe/wow-ui-source
-- `forever` branch, Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua, read 2026-12-01). Counts
-- of the player's own items aren't among the values the client makes secret, but each is checked
-- with ns.IsNumber first, so one that ever comes back secret counts as unknown.
local _, ns = ...

local GetInventoryItemCount, GetInventoryItemID = GetInventoryItemCount, GetInventoryItemID
local UnitUsesAmmo, C_Item, C_PaperDollInfo = UnitUsesAmmo, C_Item, C_PaperDollInfo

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

---The ammo in the ammo slot: how many the bags hold, and its item ID. 0 and nil when the slot is
---empty; a count of nil when it can't be read.
---@return number? count
---@return number? itemID
function Ammo.Count()
    local itemID = GetInventoryItemID("player", Ammo.SLOT)
    if not ns.IsNumber(itemID) then
        return 0, nil
    end
    local count = GetInventoryItemCount("player", Ammo.SLOT)
    if not ns.IsNumber(count) and C_Item and C_Item.GetItemCount then
        count = C_Item.GetItemCount(itemID)
    end
    return ns.IsNumber(count) and count or nil, itemID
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

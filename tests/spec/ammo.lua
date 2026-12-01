-- Ammo: whether the ranged weapon fires ammo, how much is carried, the warning level, and when a
-- warning is due.
local T = ...
local ns, eq, game = T.ns, T.eq, T.game

local wornIDs = {} -- GetInventoryItemID: slot -> item ID
local counts = {} -- GetInventoryItemCount: slot -> count
local bagCounts = {} -- C_Item.GetItemCount: item ID -> count
local usesAmmo -- UnitUsesAmmo's answer
local ammoNeeded = true -- C_PaperDollInfo.AmmoNeeded's answer

GetInventoryItemID = function(_, slot)
    return wornIDs[slot]
end
GetInventoryItemCount = function(_, slot)
    return counts[slot]
end
local textures = {} -- GetInventoryItemTexture: slot -> texture
GetInventoryItemTexture = function(_, slot)
    return textures[slot]
end
UnitUsesAmmo = function()
    return usesAmmo
end
C_PaperDollInfo = {
    AmmoNeeded = function()
        return ammoNeeded
    end,
}
C_Item = C_Item or {}
C_Item.GetItemCount = function(itemID)
    return bagCounts[itemID]
end
C_Item.GetItemInfoInstant = function(itemID)
    if itemID == 100 then
        return itemID, nil, nil, nil, nil, 2, 2 -- a bow
    elseif itemID == 101 then
        return itemID, nil, nil, nil, nil, 2, 16 -- a thrown weapon
    elseif itemID == 2512 then
        return itemID, nil, nil, nil, nil, 6, 2 -- arrows
    elseif itemID == 4500 then
        return itemID, nil, nil, nil, nil, 1, 0 -- a bag
    end
end
T.load("Lib/Ammo") -- it caches these at load
local A = ns.Ammo

eq(A.UsesAmmo(), false, "uses: not while the client says no")
usesAmmo = true
eq(A.UsesAmmo(), false, "uses: not with nothing in the ranged slot")
wornIDs[18] = 100
eq(A.UsesAmmo(), true, "uses: as the client says, with a bow")
wornIDs[18] = 101
eq(A.UsesAmmo(), false, "uses: not a thrown weapon, whatever the client says")
wornIDs[18] = 102
eq(A.UsesAmmo(), true, "uses: a weapon whose type can't be read leaves it to the client")
wornIDs[18] = 100
ammoNeeded = false
eq(A.UsesAmmo(), false, "uses: never on a client without ammo")
ammoNeeded = true
wornIDs[18] = nil

eq(select(1, A.Count()), 0, "count: an empty ammo slot is none")
eq(select(2, A.Count()), nil, "count: and no item")
-- A Warrior's empty ammo slot read "1 shot left" (2026-12-01): the slot answered an item ID and
-- a count of 1 with nothing in it. No texture is empty, as Blizzard's paper doll has it.
wornIDs[0], counts[0] = 2512, 1
eq(select(1, A.Count()), 0, "count: no texture is an empty slot, whatever else it answers")
eq(select(2, A.Count()), nil, "count: and no item")
textures[0] = 132382
wornIDs[0], counts[0] = 4500, 1
eq(select(1, A.Count()), 0, "count: something that isn't a projectile is no ammo")
wornIDs[0] = 2512
counts[0] = 150
local count, itemID = A.Count()
eq(count, 150, "count: the ammo slot's count")
eq(itemID, 2512, "count: and its item")
counts[0] = 1
bagCounts[2512] = 0
eq(A.Count(), 0, "count: a slot answering 1 doesn't hide the bags' 0")
counts[0] = 150
bagCounts[2512] = 151
eq(A.Count(), 150, "count: the lower of the two")
counts[0] = nil
bagCounts[2512] = 80
eq(A.Count(), 80, "count: the bags' count when the slot doesn't say")
game.secret = 80
eq(A.Count(), nil, "count: a secret count is unknown")
game.secret = nil
GetInventoryItemTexture = nil
T.load("Lib/Ammo")
A = ns.Ammo
eq(A.Count(), 80, "count: a client without textures goes by the item")
eq(type(A.Probe().count), "string", "probe: answers without a texture API")
textures[0] = nil
wornIDs[0], counts[0], bagCounts[2512] = nil, nil, nil

eq(A.Level(nil, 200, true), "ok", "level: an unknown count")
eq(A.Level(400, 200, true), "ok", "level: above the threshold")
eq(A.Level(200, 200, true), "ok", "level: at the threshold")
eq(A.Level(199, 200, true), "low", "level: below the threshold")
eq(A.Level(0, 200, true), "out", "level: out")
eq(A.Level(0, 200, false), "low", "level: out is only low without Warn when Out")

eq(A.ShouldWarn(nil, "ok"), false, "warn: not while fine")
eq(A.ShouldWarn(nil, "low"), true, "warn: the first look finds it low")
eq(A.ShouldWarn("ok", "low"), true, "warn: dropping below")
eq(A.ShouldWarn("low", "low"), false, "warn: once per drop")
eq(A.ShouldWarn("low", "out"), true, "warn: again when it runs out")
eq(A.ShouldWarn("out", "out"), false, "warn: once when out")
eq(A.ShouldWarn("out", "low"), false, "warn: not on buying a few")
eq(A.ShouldWarn("low", "ok"), false, "warn: not after restocking")

-- A client without UnitUsesAmmo: the ranged slot's weapon type decides.
UnitUsesAmmo = nil
T.load("Lib/Ammo")
A = ns.Ammo
eq(A.UsesAmmo(), false, "fallback: nothing in the ranged slot")
wornIDs[18] = 100
eq(A.UsesAmmo(), true, "fallback: a bow fires ammo")
wornIDs[18] = 101
eq(A.UsesAmmo(), false, "fallback: a thrown weapon doesn't")

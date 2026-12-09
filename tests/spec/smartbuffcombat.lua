-- Smart Buff in combat: which buff a press in combat casts, a rage buff always or, with Recast In
-- Combat, one that drops mid-fight, and what's known there of the rage buff on the Reminder Button
-- (unseen while it's up, back once it's gone). The module's own rules file is loaded onto a
-- stand-in Macros module, so these are its real rules.
local T = ...
local ns, eq, game = T.ns, T.eq, T.game

local internal = {}
ns.modules = { Macros = { internal = internal } }
T.load("Modules/Character/Macros/SmartBuffCombat", ns)
local pick = internal.CombatBuff
local huge = math.huge

local SHOUT = { id = 6673, combat = true, power = "Rage" }
local SHIELD = { id = 324, combat = true }
local ARMOR = { id = 706 }

-- Recast In Combat on.
eq(pick({}, true), nil, "combat: nothing known, nothing")
eq(pick({ { entry = ARMOR, left = 10 } }, true), nil, "combat: a buff that doesn't drop mid-fight isn't recast")
eq(pick({ { entry = SHOUT, left = 120 } }, true).entry, SHOUT, "combat: the one combat buff")
eq(pick({ { entry = SHOUT, left = 120 }, { entry = SHIELD, left = 30 } }, true).entry, SHIELD,
    "combat: the least time left goes first")
eq(pick({ { entry = SHOUT }, { entry = SHIELD, left = 300 } }, true).entry, SHIELD,
    "combat: an unread time counts as the most")
eq(pick({ { entry = SHOUT }, { entry = SHIELD } }, true).entry, SHOUT, "combat: a tie keeps the class's order")
eq(pick({ { entry = ARMOR, left = 1 }, { entry = SHOUT, left = 170 } }, true).entry, SHOUT,
    "combat: others are passed over whatever their time")
eq(pick({ { entry = SHIELD, left = 30 }, { entry = SHOUT, missing = true } }, true).entry, SHOUT,
    "combat: a missing buff goes before one still up")

-- Recast In Combat off: only a buff paid for with rage, missing or not.
eq(pick({ { entry = SHIELD, left = 30 } }), nil, "combat: off, a buff that drops mid-fight isn't recast")
eq(pick({ { entry = SHOUT, left = 120 } }).entry, SHOUT,
    "combat: a rage buff still up is held for when it drops mid-fight")
eq(pick({ { entry = SHOUT, missing = true } }).entry, SHOUT, "combat: a missing rage buff is cast in combat")
eq(pick({ { entry = SHIELD, missing = true } }), nil, "combat: off, a missing buff that isn't rage's isn't")

-- The rage buff on the Reminder Button in combat: a 180-second shout cast at 1000 is gone at 1180.
local function fight(fields)
    local f = { ends = 0, length = 180, spells = { [6673] = true, [25289] = true } }
    for key, value in pairs(fields or {}) do
        f[key] = value
    end
    return f
end

local f = fight()
internal.FightCast(f, 1000)
eq(f.ends, 1180, "fight: a cast is up for its length")
eq(f.castAt, 1000, "fight: the cast's time is kept")
f = fight({ length = false })
internal.FightCast(f, 1000)
eq(f.ends, huge, "fight: no length known, up for the rest of the fight")

f = fight({ ends = 1180, instance = 7 })
internal.FightRead(f, false, 1010)
eq(f.ends .. "/" .. tostring(f.instance), "0/nil", "fight read: gone is missing now")
f = fight({ ends = 1180, castAt = 1000 })
internal.FightRead(f, false, 1000.1)
eq(f.ends, 1180, "fight read: gone right after the cast is the aura not landed yet")
f = fight({ ends = 1180, castAt = 1000 })
internal.FightRead(f, false, 1005)
eq(f.ends, 0, "fight read: gone a while after the cast is gone")
f = fight({ ends = 1180 })
internal.FightRead(f, nil, 1010)
eq(f.ends, 1180, "fight read: unread learns nothing")
f = fight({ ends = 1180 })
internal.FightRead(f, { auraInstanceID = 12, expirationTime = 1200, duration = 200 }, 1010)
eq(f.ends .. "/" .. f.instance .. "/" .. f.length, "1200/12/200", "fight read: its end, instance, and length")
game.secret = "secret"
f = fight({ ends = 1180 })
internal.FightRead(f, { auraInstanceID = "secret", expirationTime = "secret", duration = "secret" }, 1010)
eq(f.ends .. "/" .. tostring(f.instance) .. "/" .. f.length, "1180/nil/180", "fight read: secret fields learn nothing")
game.secret = nil

-- UNIT_AURA's update info.
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 3, 7 } }, 1010)
eq(f.ends .. "/" .. tostring(f.instance), "0/nil", "fight auras: its instance removed, missing now")
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 3 } }, 1010)
eq(f.ends .. "/" .. f.instance, "1180/7", "fight auras: another removed, still up")
f = fight({ ends = 1180 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 7 } }, 1010)
eq(f.ends, 1180, "fight auras: no instance known, a removal says nothing")
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, { isFullUpdate = true }, 1010)
eq(f.instance, nil, "fight auras: a full update forgets the instance")
f = fight({ ends = 0 })
internal.FightAuras(f, { addedAuras = { { spellId = 1459, auraInstanceID = 4 }, { spellId = 25289, auraInstanceID = 9 } } },
    1010)
eq(f.instance .. "/" .. f.ends, "9/1190", "fight auras: one of its ranks added by someone else is it, up again")
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 7 }, addedAuras = { { spellId = 6673, auraInstanceID = 8 } } },
    1050)
eq(f.instance .. "/" .. f.ends, "8/1230", "fight auras: removed and put on again in one update, still up")
f = fight({ ends = 1180, castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = 6673, auraInstanceID = 8 } } }, 1000.2)
eq(f.instance .. "/" .. f.ends, "8/1180", "fight auras: your own cast landing keeps the cast's clock")
game.secret = "secret"
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = 11 } } }, 1000.2)
eq(f.instance, 11, "fight auras: the one secret aura added as you cast it is taken for it")
f = fight({ ends = 1180, instance = 7, castAt = 1000 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 7 }, addedAuras = { { spellId = "secret", auraInstanceID = 11 } } },
    1000.2)
eq(f.instance .. "/" .. f.ends, "11/1180", "fight auras: your recast swapping its instance keeps it up")
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = 11 },
    { spellId = "secret", auraInstanceID = 12 } } }, 1000.2)
eq(f.instance, nil, "fight auras: two secret auras added, neither is guessed")
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = 11 } } }, 1005)
eq(f.instance, nil, "fight auras: long after the cast, a secret aura isn't guessed")
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 7 }, addedAuras = { { spellId = "secret", auraInstanceID = 11 } } },
    1050)
eq(f.ends .. "/" .. tostring(f.instance), "0/nil", "fight auras: removed, with an unknown aura added long after a cast, gone")
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = "secret" } } }, 1000.2)
eq(f.instance, nil, "fight auras: a secret instance ID is never kept")
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, "secret", 1010)
eq(f.ends .. "/" .. f.instance, "1180/7", "fight auras: secret update info learns nothing")
f = fight({ ends = 1180, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = "secret" }, 1010)
eq(f.ends .. "/" .. f.instance, "1180/7", "fight auras: a secret removed list is never a removal")
game.secret = nil

-- Reading its aura: any rank up is the aura; every rank gone is missing only where no rank can be
-- withheld; a read that errors or comes back secret, or a rank that may be withheld, is unknown.
local shout = { auraInstanceID = 5 }
local never = function() return false end
local maybe = function(id) return id == 25289 end
f = fight()
eq(internal.ReadFightAura(f, function(id) return id == 25289 and shout or nil end, never), shout,
    "read aura: a rank that's up is the aura")
eq(internal.ReadFightAura(f, function() return nil end, never), false,
    "read aura: every rank gone and none withheld, missing")
eq(internal.ReadFightAura(f, function() return nil end, maybe), nil,
    "read aura: nothing found where a rank may be withheld, unknown")
eq(internal.ReadFightAura(f, function() return nil end), nil, "read aura: nothing found, no way to ask, unknown")
eq(internal.ReadFightAura(f, function() return nil end, function() error("refused") end), nil,
    "read aura: an asking that errors is unknown")
eq(internal.ReadFightAura(f, function() error("secret") end, never), nil, "read aura: a refused read is unknown")
eq(internal.ReadFightAura(f, nil, never), nil, "read aura: no way to read, unknown")
game.secret = "secret"
eq(internal.ReadFightAura(f, function(id) return id == 6673 and "secret" or nil end, never), nil,
    "read aura: a secret answer is unknown, never missing")
game.secret = nil

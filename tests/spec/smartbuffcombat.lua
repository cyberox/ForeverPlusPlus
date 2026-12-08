-- Smart Buff in combat: which buff a press in combat casts, a rage buff always or, with Recast In
-- Combat, one that drops mid-fight, and what's known there of the rage buff on the Reminder Button
-- (unseen while it's up, back once it's missing or running low). The module's own rules file is
-- loaded onto a stand-in Macros module, so these are its real rules.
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

-- The rage buff on the Reminder Button in combat. Recast At 50%: a 180-second shout runs low 90
-- seconds after it's cast.
local function fight(fields)
    local f = { low = 0, length = 180, spells = { [6673] = true, [25289] = true } }
    for key, value in pairs(fields or {}) do
        f[key] = value
    end
    return f
end

eq(internal.FightMargin(180, 50), 90, "fight: Recast At's share of the length")
eq(internal.FightMargin(nil, 50), 0, "fight: no length, no margin")

local f = fight()
internal.FightCast(f, 1000, 50)
eq(f.low, 1090, "fight: a cast is up until it runs low by its length")
eq(f.castAt, 1000, "fight: the cast's time is kept")
f = fight({ length = false })
internal.FightCast(f, 1000, 50)
eq(f.low, huge, "fight: no length known, up for the rest of the fight")

f = fight({ low = 1090, instance = 7 })
internal.FightRead(f, false, 50)
eq(f.low .. "/" .. tostring(f.instance), "0/nil", "fight read: gone is missing now")
f = fight({ low = 1090 })
internal.FightRead(f, nil, 50)
eq(f.low, 1090, "fight read: unread learns nothing")
f = fight({ low = 1090 })
internal.FightRead(f, { auraInstanceID = 12, expirationTime = 1200, duration = 200 }, 50)
eq(f.low .. "/" .. f.instance, "1100/12", "fight read: its end and its own length")
f = fight({ low = 1090 })
internal.FightRead(f, { auraInstanceID = 12, expirationTime = 1200 }, 50)
eq(f.low, 1110, "fight read: its end, with the known length")
game.secret = "secret"
f = fight({ low = 1090 })
internal.FightRead(f, { auraInstanceID = "secret", expirationTime = "secret" }, 50)
eq(f.low .. "/" .. tostring(f.instance), "1090/nil", "fight read: secret fields learn nothing")
game.secret = nil

-- UNIT_AURA's update info.
f = fight({ low = 1090, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 3, 7 } }, 1010)
eq(f.low .. "/" .. tostring(f.instance), "0/nil", "fight auras: its instance removed, missing now")
f = fight({ low = 1090, instance = 7 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 3 } }, 1010)
eq(f.low .. "/" .. f.instance, "1090/7", "fight auras: another removed, still up")
f = fight({ low = 1090 })
internal.FightAuras(f, { removedAuraInstanceIDs = { 7 } }, 1010)
eq(f.low, 1090, "fight auras: no instance known, a removal says nothing")
f = fight({ low = 1090, instance = 7 })
internal.FightAuras(f, { isFullUpdate = true }, 1010)
eq(f.instance, nil, "fight auras: a full update forgets the instance")
f = fight()
internal.FightAuras(f, { addedAuras = { { spellId = 1459, auraInstanceID = 4 }, { spellId = 25289, auraInstanceID = 9 } } },
    1010)
eq(f.instance, 9, "fight auras: an added aura of one of its ranks is its instance")
game.secret = "secret"
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = 11 } } }, 1000.2)
eq(f.instance, 11, "fight auras: the one secret aura added as you cast it is taken for it")
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = 11 },
    { spellId = "secret", auraInstanceID = 12 } } }, 1000.2)
eq(f.instance, nil, "fight auras: two secret auras added, neither is guessed")
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = 11 } } }, 1005)
eq(f.instance, nil, "fight auras: long after the cast, a secret aura isn't guessed")
f = fight({ castAt = 1000 })
internal.FightAuras(f, { addedAuras = { { spellId = "secret", auraInstanceID = "secret" } } }, 1000.2)
eq(f.instance, nil, "fight auras: a secret instance ID is never kept")
f = fight({ low = 1090, instance = 7 })
internal.FightAuras(f, "secret", 1010)
eq(f.low .. "/" .. f.instance, "1090/7", "fight auras: secret update info learns nothing")
game.secret = nil

-- Reading its aura: any rank up is the aura, every rank readable and gone is missing, and a read
-- that errors or comes back secret leaves it unknown.
local shout = { auraInstanceID = 5 }
f = fight()
eq(internal.ReadFightAura(f, function(id) return id == 25289 and shout or nil end), shout,
    "read aura: a rank that's up is the aura")
eq(internal.ReadFightAura(f, function() return nil end), false, "read aura: every rank gone, missing")
eq(internal.ReadFightAura(f, function() error("secret") end), nil, "read aura: a refused read is unknown")
eq(internal.ReadFightAura(f, nil), nil, "read aura: no way to read, unknown")
game.secret = "secret"
eq(internal.ReadFightAura(f, function(id) return id == 6673 and "secret" or nil end), nil,
    "read aura: a secret answer is unknown, never missing")
game.secret = nil

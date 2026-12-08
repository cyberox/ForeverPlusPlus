-- Smart Buff in combat: which buff a press in combat casts, a rage buff missing as the fight
-- begins or, with Recast In Combat, one that drops mid-fight. The module's own rules file is
-- loaded onto a stand-in Macros module, so these are its real rules.
local T = ...
local ns, eq = T.ns, T.eq

local internal = {}
ns.modules = { Macros = { internal = internal } }
T.load("Modules/Character/Macros/SmartBuffCombat", ns)
local pick = internal.CombatBuff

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

-- Recast In Combat off: only a buff paid for with rage, and only while it's missing.
eq(pick({ { entry = SHIELD, left = 30 } }), nil, "combat: off, a buff that drops mid-fight isn't recast")
eq(pick({ { entry = SHOUT, left = 120 } }), nil, "combat: off, a rage buff still up waits")
eq(pick({ { entry = SHOUT, missing = true } }).entry, SHOUT, "combat: a missing rage buff is cast in combat")
eq(pick({ { entry = SHIELD, missing = true } }), nil, "combat: off, a missing buff that isn't rage's isn't")

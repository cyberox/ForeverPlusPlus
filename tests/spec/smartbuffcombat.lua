-- Smart Buff's Recast In Combat: which buff a press in combat casts again. The module's own rules
-- file is loaded onto a stand-in Macros module, so these are its real rules.
local T = ...
local ns, eq = T.ns, T.eq

local internal = {}
ns.modules = { Macros = { internal = internal } }
T.load("Modules/Character/Macros/SmartBuffCombat", ns)
local pick = internal.CombatBuff

local SHOUT = { id = 6673, combat = true }
local SHIELD = { id = 324, combat = true }
local ARMOR = { id = 706 }

eq(pick({}), nil, "combat: nothing known, nothing")
eq(pick({ { entry = ARMOR, left = 10 } }), nil, "combat: a buff that doesn't drop mid-fight isn't recast")
eq(pick({ { entry = SHOUT, left = 120 } }).entry, SHOUT, "combat: the one combat buff")
eq(pick({ { entry = SHOUT, left = 120 }, { entry = SHIELD, left = 30 } }).entry, SHIELD,
    "combat: the least time left goes first")
eq(pick({ { entry = SHOUT }, { entry = SHIELD, left = 300 } }).entry, SHIELD,
    "combat: an unread time counts as the most")
eq(pick({ { entry = SHOUT }, { entry = SHIELD } }).entry, SHOUT, "combat: a tie keeps the class's order")
eq(pick({ { entry = ARMOR, left = 1 }, { entry = SHOUT, left = 170 } }).entry, SHOUT,
    "combat: others are passed over whatever their time")

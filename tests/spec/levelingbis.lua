-- LevelingBiS: the Forever Leveling BiS addon read through its public API (ForeverLevelingBiS_API,
-- its API.md version 5): its stat weights in our keys, whether its own bag arrows are on, and its
-- OnChanged passed on only when the weights changed, all against a stand-in for the API.
local T = ...
local ns, eq, same, near = T.ns, T.eq, T.same, T.near

T.load("Lib/LevelingBiS")
local LevelingBiS, OtherAddons = ns.LevelingBiS, ns.OtherAddons

-- Its keys as ours: attack power and spell power split so each of our stats adds up as its own.
local caster = LevelingBiS.Ours({ str = 0.1, int = 0.4, spi = 0.2, splpwr = 1.02, spldmg = 1, splheal = 0.02,
    critPct = 7, hitPct = 10, manargn = 0.5, firsplpwr = 0.4, splpen = 0.3, speed = -1, speedRef = 2.4 })
eq(caster.SP, 1, "ours: spell damage")
near(caster.HEAL, 0.02, "ours: healing is the rest of its spell power")
eq(caster.CRIT, 7, "ours: its one crit is our crit, which an item's crit gives spells too")
eq(caster.HIT, 10, "ours: and its one hit")
eq(caster.MP5, 0.5, "ours: mana per 5")
eq(caster.STR .. caster.INT .. caster.SPI, "0.10.40.2", "ours: the attributes")
eq(caster.SPELLCRIT, nil, "ours: no spell crit apart, or an item's crit would count twice")
same({ caster.SP_FIRE, caster.SPELLPEN }, { 0.4, 0.3 }, "ours: one school's spell power, and spell penetration")
same({ caster.firsplpwr, caster.splpen, caster.speed, caster.speedRef }, {}, "ours: nothing we have no key for")
local healer = LevelingBiS.Ours({ splheal = 1, splpwr = 1, spldmg = 0 })
same({ healer.SP, healer.HEAL }, { nil, 1 }, "ours: a healer's spell power is all healing")
eq(LevelingBiS.Ours({ splheal = 0.5 }).HEAL, 0.5, "ours: healing alone, without its spell power")
local hunter = LevelingBiS.Ours({ agi = 2, atkpwr = 1.05, rgdatkpwr = 1, rangedDps = 9, dps = 0.5, ohDps = 0.2 })
eq(hunter.RAP, 1, "ours: ranged attack power")
near(hunter.AP, 0.05, "ours: attack power is the rest, as an item's gives both of ours")
same({ hunter.DPS_RANGED, hunter.DPS, hunter.DPS_OFF }, { 9, 0.5, 0.2 }, "ours: each weapon's DPS")
local warrior = LevelingBiS.Ours({ str = 2, atkpwr = 1, defrtng = 1.5, block = 0.3, blockPct = 3, dodgePct = 8,
    parryPct = 7, expPct = 6, armor = 0.04, armorbonus = 0.3, healthrgn = 0.2 })
same({ warrior.AP, warrior.RAP }, { 1, nil }, "ours: melee attack power, no ranged")
same({ warrior.DEF, warrior.BLOCKVALUE, warrior.BLOCK, warrior.DODGE, warrior.PARRY, warrior.EXPERTISE,
    warrior.ARMOR, warrior.HP5 }, { 1.5, 0.3, 3, 8, 7, 6, 0.04, 0.2 }, "ours: a tank's stats")

-- Without the API: nothing, and no error.
eq(LevelingBiS.Installed(), false, "installed: not without its API")
eq(LevelingBiS.ShowsArrows(), false, "arrows: not without its API")
eq(LevelingBiS.Weights(), nil, "weights: none without its API")

-- Its bag arrows: GetBagSettings, version 5 on.
local bag = { arrows = true, later = false }
local weights = { str = 2, atkpwr = 1 }
local heard = {} -- its OnChanged's listeners: ours, once
ForeverLevelingBiS_API = {
    version = 4,
    GetBagSettings = function() return bag end,
    GetWeights = function() return weights end,
    OnChanged = function(fn) heard[#heard + 1] = fn end,
}
eq(LevelingBiS.Installed(), true, "installed: its API is there")
eq(LevelingBiS.ShowsArrows(), false, "arrows: not before version 5")
ForeverLevelingBiS_API.version = 5
eq(LevelingBiS.ShowsArrows(), true, "arrows: its Bag upgrades on")
bag.arrows = false
eq(LevelingBiS.ShowsArrows(), false, "arrows: its Bag upgrades off")
ForeverLevelingBiS_API.GetBagSettings = function() error("changed under us") end
eq(LevelingBiS.ShowsArrows(), false, "arrows: an error reads as off")
ForeverLevelingBiS_API.version = nil
eq(LevelingBiS.ShowsArrows(), false, "arrows: a table with no version is its first")
ForeverLevelingBiS_API.version = 5

-- Weights only while Compatible Addons' Forever Leveling BiS is on.
eq(LevelingBiS.Weights(), nil, "weights: none before login, where the part is off")
eq(#heard, 0, "weights: and not listening while it's off")
local db = { enabled = true, levelingBiS = true }
ns.modules = { CompatibleAddons = { db = db } }
ns.PartOn = function(module, key)
    return module.db[key]
end
OtherAddons.Ready()
-- At our login it may not know the character yet, and answer nothing: we listen all the same, and
-- hear from it once it can answer (a tester's arrows stayed on our weights until they turned the
-- part off and on again).
local ready = 0
LevelingBiS.OnChanged(function() ready = ready + 1 end)
ForeverLevelingBiS_API.GetWeights = function() return nil end
eq(LevelingBiS.Weights(), nil, "weights: none before it knows the character")
eq(#heard, 1, "weights: listening to its OnChanged from the first ask, answered or not")
ForeverLevelingBiS_API.GetWeights = function() return weights end
heard[1]()
eq(ready, 1, "changed: told once it can answer")
same(LevelingBiS.Weights(), { STR = 2, AP = 1 }, "weights: its weights in our keys, while the part is on")
eq(#heard, 1, "weights: and listening only once")
db.levelingBiS = false
eq(LevelingBiS.Weights(), nil, "weights: none while the part is off")
db.levelingBiS = true
ForeverLevelingBiS_API.GetWeights = function() return nil end
eq(LevelingBiS.Weights(), nil, "weights: none while it can't answer (before its login)")
ForeverLevelingBiS_API.GetWeights = function() error("no class") end
eq(LevelingBiS.Weights(), nil, "weights: an error reads as none")
ForeverLevelingBiS_API.GetWeights = function() return weights end

-- Its OnChanged goes on only when the weights in our keys changed.
local told = 0
LevelingBiS.OnChanged(function()
    told = told + 1
    LevelingBiS.Weights() -- as Upgrade Arrows reads them again
end)
LevelingBiS.Weights()
heard[1]()
eq(told, 0, "changed: not for its other news (gear, bags, items loading)")
weights = { str = 2, atkpwr = 1.2 }
heard[1]()
eq(told, 1, "changed: its weights changed")
heard[1]()
eq(told, 1, "changed: and not again for the same weights")
weights = { str = 2, atkpwr = 1.2, speed = 5 }
heard[1]()
eq(told, 1, "changed: not for a weight we have no key for")
db.levelingBiS = false
heard[1]()
eq(told, 1, "changed: not while the part is off, which OtherAddons.OnChanged tells of")
OtherAddons.Reset()

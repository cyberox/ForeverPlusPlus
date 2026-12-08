-- The one place we read the Forever Leveling BiS addon, through its public API: the global
-- ForeverLevelingBiS_API, as its API.md (version 5, the addon's v1.13.0, read 2026-12-06) documents
-- it. Its terms let any addon call it; we keep none of its data, reading it at run time.
--   GetBagSettings (v5)  whether its own green arrow marks upgrades in the bags (Bag upgrades),
--                        for the notice on Upgrade Arrows (Data/Overlaps.lua);
--   GetWeights (v2)      its stat weights for the player's main spec, level, and weapon setup,
--                        which Upgrade Arrows judges gear by in place of its own while Compatible
--                        Addons' Forever Leveling BiS is on, so the two addons' arrows agree;
--   OnChanged (v1)       told when its answers may have changed: passed on only when the weights,
--                        in our keys, did.
-- Every call is guarded: an API that's missing, older, or erroring reads as nothing.
local _, ns = ...

local _G, type, pairs, ipairs, pcall = _G, type, pairs, ipairs, pcall

local LevelingBiS = {}
ns.LevelingBiS = LevelingBiS

local KEY = "levelingBiS" -- its part in the Compatible Addons module (ns.OtherAddons)
local GLOBAL = "ForeverLevelingBiS_API" -- by name, since wowlua-ls knows no other addon's globals

-- Its stat keys (API.md, Stat keys) and ours (Lib/ItemStats.lua). Both are per point of a stat,
-- and per 1% of a chance stat: Forever's gear has percents, which ItemStats reads ratings as. Our
-- one Hit and one Crit give melee and spell alike, as its hitPct and critPct are. Its spell
-- power of one school is our damage of that school, and its spell penetration ours. What we
-- have no key for is left out: feral attack power, weapon speed, hit past the cap. Attack power
-- and spell power are worked out apart (`Ours`). Bonus armor (`armorbonus`) is left out: our
-- Armor is an item's armor of either kind, weighed as base armor.
LevelingBiS.KEYS = {
    str = "STR", agi = "AGI", sta = "STA", int = "INT", spi = "SPI",
    arcsplpwr = "SP_ARCANE", firsplpwr = "SP_FIRE", frosplpwr = "SP_FROST", holsplpwr = "SP_HOLY",
    natsplpwr = "SP_NATURE", shasplpwr = "SP_SHADOW", splpen = "SPELLPEN",
    defrtng = "DEF", block = "BLOCKVALUE", armor = "ARMOR",
    manargn = "MP5", healthrgn = "HP5",
    dps = "DPS", ohDps = "DPS_OFF", rangedDps = "DPS_RANGED",
    critPct = "CRIT", hitPct = "HIT", expPct = "EXPERTISE",
    dodgePct = "DODGE", parryPct = "PARRY", blockPct = "BLOCK",
}

-- Its API when it's there and at least `least`; a table without a version is its first
-- (API.md's own check reads `FLB.version or 1`).
local function api(least)
    local flb = _G[GLOBAL]
    if type(flb) ~= "table" then
        return nil
    end
    local version = type(flb.version) == "number" and flb.version or 1
    return version >= least and flb or nil
end

-- One of its functions called safely: nil for one it hasn't or one that errors.
local function call(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, result = pcall(fn, ...)
    return ok and result or nil
end

local function number(value)
    return type(value) == "number" and value or 0
end

---Its weights as ours. Our Attack Power gives melee and ranged attack power alike (as an item's
---does, Lib/ItemStats.lua) and Spell Power damage and healing, so the parts of each are worked
---out to add up as its own: ranged attack power is `rgdatkpwr` and attack power the rest of
---`atkpwr`; spell damage is `spldmg` and healing the rest of its spell power `splpwr` (else
---`splheal`). A weight of 0 is left out.
---@param theirs table its stat key -> weight
---@return table ours our stat key -> weight
function LevelingBiS.Ours(theirs)
    local ours = {}
    local function put(key, value)
        if value ~= 0 then
            ours[key] = value
        end
    end
    for key, value in pairs(theirs) do
        local own = LevelingBiS.KEYS[key]
        if own and type(value) == "number" then
            put(own, value)
        end
    end
    local ranged = number(theirs.rgdatkpwr)
    put("RAP", ranged)
    put("AP", number(theirs.atkpwr) - ranged)
    local damage = number(theirs.spldmg)
    put("SP", damage)
    put("HEAL", type(theirs.splpwr) == "number" and theirs.splpwr - damage or number(theirs.splheal))
    return ours
end

---Whether the addon's API is there.
---@return boolean
function LevelingBiS.Installed()
    return api(1) ~= nil
end

---Its API's version, or nil when it isn't there (for Self Test).
---@return number?
function LevelingBiS.Version()
    local flb = api(1)
    return flb and (type(flb.version) == "number" and flb.version or 1) or nil
end

---Whether its own green arrow marks upgrades in the bags: its Bag upgrades setting (API v5).
---@return boolean
function LevelingBiS.ShowsArrows()
    local flb = api(5)
    local settings = flb and call(flb.GetBagSettings)
    return type(settings) == "table" and settings.arrows == true
end

-- Its weights in our keys now, or nil.
local function read()
    if not ns.OtherAddons.On(KEY) then
        return nil
    end
    local flb = api(2)
    local theirs = flb and call(flb.GetWeights)
    return type(theirs) == "table" and LevelingBiS.Ours(theirs) or nil
end

local listeners = {}
local listening = false -- our handler is in its OnChanged list (which never lets one go)
local last -- the weights last handed out, to tell a change of them from its other news

-- Two sets of weights alike, nil being none.
local function same(a, b)
    if a == nil or b == nil then
        return a == b
    end
    for key, value in pairs(a) do
        if b[key] ~= value then
            return false
        end
    end
    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end
    return true
end

-- Its OnChanged fires for gear, bags, level, spec, weapon setup, weights, and item data loading:
-- only a change of the weights goes on. The part turned off is ns.OtherAddons.OnChanged's.
local function changed()
    if not ns.OtherAddons.On(KEY) or same(read(), last) then
        return
    end
    for _, fn in ipairs(listeners) do
        fn()
    end
end

---Its weights for the player's main spec, level, and weapon setup, as it judges gear (API v2), in
---our stat keys: a new table each time. Nil while Compatible Addons' Forever Leveling BiS is off,
---the addon isn't there, or it can't answer yet (before its login, or a class it doesn't know).
---@return table? weights our stat key -> weight
function LevelingBiS.Weights()
    local weights = read()
    last = weights
    -- Listening from the first ask while the part is on, whether it answered or not: it answers
    -- nothing until it knows the character (its charDB, set at its own PLAYER_LOGIN or seconds
    -- later, once the name and realm come: its Core.lua ResolveChar), which can be after Upgrade
    -- Arrows first asks at ours. Its OnChanged is how we hear it can answer now; waiting for a
    -- first answer to listen left the arrows on our own weights until the part was turned off
    -- and on again.
    local flb = not listening and ns.OtherAddons.On(KEY) and api(1)
    if flb and type(flb.OnChanged) == "function" then
        listening = pcall(flb.OnChanged, changed)
    end
    return weights
end

---Calls `fn()` when the weights `Weights` gives may be different now: the addon's changed, as
---far as they go. Never taken away: a listener that belongs to a module checks that it's on.
---Compatible Addons' part turned on or off is `ns.OtherAddons.OnChanged`'s, as for any addon.
---@param fn fun()
function LevelingBiS.OnChanged(fn)
    listeners[#listeners + 1] = fn
end

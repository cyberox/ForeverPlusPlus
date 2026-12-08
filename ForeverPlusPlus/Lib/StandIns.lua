-- Standing in for another addon that isn't installed: the globals a module sets so addons made
-- to read that addon (Pawn's stat weights, Auctionator's prices, TomTom's waypoints) use ours
-- instead, and what the Pawn and Auctionator stand-ins share that has no frames in it: our stat
-- weights and an item's stats in Pawn's stat names, a price's age as Auctionator counts it, and a
-- small event bus shaped as Auctionator's. A global is only ever set where nothing is, and only
-- taken away while it's still the value we set, so the real addon is never written over. API
-- Compatibility's three parts, Auctionator, Pawn, and TomTom, are what use it.
local _, ns = ...

local _G, pairs, ipairs, type, floor = _G, pairs, ipairs, type, math.floor

local StandIns = {}
ns.StandIns = StandIns

-- Globals -----------------------------------------------------------------------------------------

local owned = {} -- global name -> the value we set there

---Sets a global to `value` when nothing is there, or it's already ours. Never writes over
---another addon's.
---@param name string
---@param value any
---@return boolean claimed
function StandIns.Claim(name, value)
    local now = _G[name]
    if now ~= nil and now ~= owned[name] then
        return false
    end
    owned[name] = value
    _G[name] = value
    return true
end

---Takes a global away again, when it's still the value we set.
---@param name string
function StandIns.Release(name)
    local value = owned[name]
    if value == nil then
        return
    end
    owned[name] = nil
    if _G[name] == value then
        _G[name] = nil
    end
end

---Whether a global is one we set and nobody replaced since.
---@param name string
---@return boolean
function StandIns.Owns(name)
    return owned[name] ~= nil and _G[name] == owned[name]
end

---Whether a global is set by someone else: the real addon is here (or another stand-in for it),
---so there's nothing for us to stand in for.
---@param name string
---@return boolean
function StandIns.Taken(name)
    return _G[name] ~= nil and _G[name] ~= owned[name]
end

-- Pawn's stat names -------------------------------------------------------------------------------
-- Our stat key and Pawn's name for the same stat, as Pawn's Classic scales name them (Pawn 2.14.13,
-- TooltipParsing.lua and Pawn.lua). Each of ours has one name, so a weight is never counted twice
-- by an addon that adds up the names it knows (Cheap Upgrades adds SpellPower to SpellDamage).
-- Pawn's plain "Dps" is left out: MeleeDps, RangedDps, and OffHandDps are our three DPS keys.
StandIns.PAWN_KEYS = {
    STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit",
    HEALTH = "Health", MANA = "Mana",
    AP = "Ap", RAP = "Rap", HIT = "HitRating", CRIT = "CritRating", HASTE = "HasteRating",
    EXPERTISE = "ExpertiseRating", ARMORPEN = "ArmorPenetration",
    SP = "SpellDamage", HEAL = "Healing", SPELLHIT = "SpellHitRating", SPELLCRIT = "SpellCritRating",
    SP_ARCANE = "ArcaneSpellDamage", SP_FIRE = "FireSpellDamage", SP_FROST = "FrostSpellDamage",
    SP_HOLY = "HolySpellDamage", SP_NATURE = "NatureSpellDamage", SP_SHADOW = "ShadowSpellDamage",
    SPELLPEN = "SpellPenetration", MP5 = "Mp5", HP5 = "Hp5",
    ARMOR = "Armor", DEF = "DefenseRating", DODGE = "DodgeRating", PARRY = "ParryRating",
    BLOCK = "BlockRating", BLOCKVALUE = "BlockValue",
    DPS = "MeleeDps", DPS_OFF = "OffHandDps", DPS_RANGED = "RangedDps",
    RES_FIRE = "FireResist", RES_NATURE = "NatureResist", RES_FROST = "FrostResist",
    RES_SHADOW = "ShadowResist", RES_ARCANE = "ArcaneResist",
}

-- A table of ours by our keys as one by Pawn's names; a key Pawn has no name for is left out.
local function inPawnNames(values)
    local out = {}
    for key, value in pairs(values) do
        local name = StandIns.PAWN_KEYS[key]
        if name and type(value) == "number" and value ~= 0 then
            out[name] = value
        end
    end
    return out
end

---A set of our stat weights as a Pawn scale's Values. The units are ours: a percent stat (hit,
---crit, dodge) is weighed per 1%, as StandIns.PawnStats gives an item's.
---@param weights table our key -> weight
---@return table values Pawn's name -> weight
function StandIns.PawnValues(weights)
    return inPawnNames(weights)
end

---An item's stats (ItemStats.Get's) as Pawn's stat table, a weapon's DPS under the name its slot
---is weighed by. Times StandIns.PawnValues' weights, it adds up to the score ItemStats.Score
---gives (StandIns.PawnValue).
---@param stats table our key -> value
---@param slot string INVTYPE_*
---@return table stats Pawn's name -> value
function StandIns.PawnStats(stats, slot)
    return inPawnNames(ns.ItemStats.Slotted(stats, slot))
end

---What a Pawn stat table is worth by a scale's Values: each stat times its value, added up, as
---PawnGetItemValue counts without normalization. A stat that isn't a number counts nothing.
---@param stats table Pawn's name -> value
---@param values table Pawn's name -> weight
---@return number
function StandIns.PawnValue(stats, values)
    local total = 0
    for name, amount in pairs(stats) do
        local weight = values[name]
        if type(amount) == "number" and type(weight) == "number" then
            total = total + amount * weight
        end
    end
    return total
end

-- Auctionator's shapes ----------------------------------------------------------------------------

local DAY = 86400
StandIns.MAX_AGE_DAYS = 21 -- Auctionator says nothing of a price older than this

---A price's age as Auctionator's GetAuctionAge gives it: whole days since it was seen, 0 for
---today, nil for one never seen or seen more than 21 days ago.
---@param seenAt number|nil time() the price was seen
---@param now number time()
---@return number|nil days
function StandIns.AuctionAge(seenAt, now)
    if type(seenAt) ~= "number" or seenAt <= 0 then
        return nil
    end
    local days = floor((now - seenAt) / DAY)
    if days < 0 then
        days = 0
    end
    if days > StandIns.MAX_AGE_DAYS then
        return nil
    end
    return days
end

---An event bus with the two methods of Auctionator's that other addons call: `Register(listener,
---eventNames)`, where a listener is told through its `ReceiveEvent(eventName, ...)`, and
---`Unregister(listener, eventNames)`. `Fire(eventName, ...)` is ours, for the module that owns
---it; a listener that errors is reported and the others still hear.
---@return table bus
function StandIns.NewBus()
    local listeners = {} -- event name -> list of listeners
    local bus = {}

    function bus:Register(listener, eventNames)
        if type(listener) ~= "table" or type(listener.ReceiveEvent) ~= "function" then
            return self
        end
        for _, name in ipairs(type(eventNames) == "table" and eventNames or {}) do
            local list = listeners[name] or {}
            listeners[name] = list
            local known = false
            for _, each in ipairs(list) do
                known = known or each == listener
            end
            if not known then
                list[#list + 1] = listener
            end
        end
        return self
    end

    function bus:Unregister(listener, eventNames)
        for _, name in ipairs(type(eventNames) == "table" and eventNames or {}) do
            local list = listeners[name] or {}
            for index = #list, 1, -1 do
                if list[index] == listener then
                    table.remove(list, index)
                end
            end
        end
        return self
    end

    function bus:Fire(eventName, ...)
        local list = listeners[eventName]
        if not list then
            return self
        end
        -- A copy: a listener may unregister itself as it hears.
        local now = {}
        for index, listener in ipairs(list) do
            now[index] = listener
        end
        for _, listener in ipairs(now) do
            ns.Call(listener.ReceiveEvent, listener, eventName, ...)
        end
        return self
    end

    ---Whether anything listens for an event, so its owner can skip the work of gathering it.
    function bus:Heard(eventName)
        local list = listeners[eventName]
        return list ~= nil and #list > 0
    end

    return bus
end

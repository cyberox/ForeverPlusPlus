-- Macros' Smart Buff in combat: which of your buffs a press in combat casts. Only the rule, with
-- no frames and no calls to the game, so the offline tests run it; SmartBuff.lua reads your buffs
-- and the spellbook and hands them here.
--
-- The macro can't be rewritten in combat, and auras can't be read there, so what a press casts in
-- combat is set before it starts, behind `[combat]`. Two kinds of buff go there:
--   - One paid for with a power that only builds in combat (Data/Buffs.lua's `power`: Battle
--     Shout's rage), always, even while it's still up as the fight begins: it can run out or be
--     removed mid-fight, which the macro, written before the fight, can't know. Out of combat it's
--     never offered: there's nothing to pay with.
--   - With Recast In Combat, one that runs out or is used up mid-fight (Data/Buffs.lua's `combat`:
--     Battle Shout's 3 minutes, Lightning Shield's and Inner Fire's charges), even while it's still
--     up, so a press casts it again.
-- Of several, the one with the least time left goes first, as the likeliest to drop; a missing one
-- has none left.
local _, ns = ...

local ipairs, pairs, type, pcall, huge = ipairs, pairs, type, pcall, math.huge

local internal = ns.modules.Macros.internal

---The buff a press in combat casts, of those you know.
---@param candidates table a list of { entry = Data/Buffs.lua's entry, left = seconds left or nil
---when not read, missing = true when it's missing or running low }, in the class's order
---@param recast? boolean Recast In Combat is on
---@return table? candidate the one with the least time left, the first of a tie, or nil with none
function internal.CombatBuff(candidates, recast)
    local best, bestLeft
    for _, candidate in ipairs(candidates) do
        local entry = candidate.entry
        if entry and (recast and entry.combat or entry.power) then
            local left = candidate.missing and 0 or candidate.left or huge
            if not best or left < bestLeft then
                best, bestLeft = candidate, left
            end
        end
    end
    return best
end

-- The rage buff on the Reminder Button in combat ---------------------------------------------------
-- What's known of it there, as SmartBuff.lua's `fightShown`: `low`, the GetTime() it counts as
-- missing from (0 now, math.huge never), `length`, how long a cast lasts, `instance`, its aura
-- instance ID when known, `spells`, each rank's spell ID as a set, and `castAt`, when you last cast
-- it. These rules change only those; reading the game is SmartBuff.lua's. A value read from the
-- game can be secret, so each is checked before it's compared.

local isNumber, isReadable = ns.IsNumber, ns.IsReadable

-- How long after your cast an aura added whose spell can't be read is taken for the rage buff.
local CAST_WINDOW = 1

---Recast At's share of a buff's length, in seconds: how long before it runs out it counts as low.
---@param length? number
---@param percent number Recast At, 0 to 100
---@return number
function internal.FightMargin(length, percent)
    return length and length * percent / 100 or 0
end

---You cast it at `now`: it's up until it runs low by its length, or for the rest of the fight with
---no length known.
---@param fight table
---@param now number
---@param percent number Recast At, 0 to 100
function internal.FightCast(fight, now, percent)
    fight.castAt = now
    fight.low = fight.length and now + fight.length - internal.FightMargin(fight.length, percent) or huge
end

---Its aura on you, read with `get` (C_UnitAuras.GetPlayerAuraBySpellID) for each rank's spell ID:
---the aura, false when every rank reads as gone, or nil when one can't be read (or there's no
---`get`). A secret aura's read throws while our code is tainted, so each goes through pcall, and a
---result that is itself secret counts as unknown.
---@param fight table
---@param get? fun(spellID: number): table?
---@return table|false|nil
function internal.ReadFightAura(fight, get)
    if not get then
        return nil
    end
    local known = true
    for id in pairs(fight.spells or {}) do
        local ok, aura = pcall(get, id)
        if not (ok and isReadable(aura)) then
            known = false
        elseif type(aura) == "table" then
            return aura
        end
    end
    if known then
        return false
    end
    return nil
end

---What a read of its aura in combat says: `aura` false when every rank reads as gone (missing
---now), nil when it can't be read (nothing learned), or the aura, whose instance ID and end, when
---they can be read, are kept.
---@param fight table
---@param aura table|false|nil
---@param percent number Recast At, 0 to 100
function internal.FightRead(fight, aura, percent)
    if aura == false then
        fight.low, fight.instance = 0, nil
    elseif aura then
        local instance, expires, length = aura.auraInstanceID, aura.expirationTime, aura.duration
        if isNumber(instance) then
            fight.instance = instance
        end
        if isNumber(expires) and expires > 0 then
            length = isNumber(length) and length > 0 and length or fight.length
            fight.low = expires - internal.FightMargin(length, percent)
        end
    end
end

---Your auras changed in combat (UNIT_AURA's `info`): its aura instance removed (right clicked off,
---or run out) makes it missing. Its instance is the one read before the fight or in it, else one
---added now whose spell ID reads as one of its ranks, else, within a moment of your cast, the one
---aura added whose spell ID is secret but whose instance ID isn't. A full update forgets the
---instance, since every instance ID is new.
---@param fight table
---@param info any
---@param now number
function internal.FightAuras(fight, info, now)
    if not (isReadable(info) and type(info) == "table") then
        return
    end
    if ns.IsTrue(info.isFullUpdate) then
        fight.instance = nil
    end
    local removed = fight.instance and info.removedAuraInstanceIDs
    if isReadable(removed) and type(removed) == "table" then
        for _, id in ipairs(removed) do
            if isNumber(id) and id == fight.instance then
                fight.low, fight.instance = 0, nil
            end
        end
    end
    local added = info.addedAuras
    if not (isReadable(added) and type(added) == "table") then
        return
    end
    local recent = fight.castAt and now - fight.castAt <= CAST_WINDOW
    local match, guess, guesses = nil, nil, 0
    for _, aura in ipairs(added) do
        if isReadable(aura) and type(aura) == "table" then
            local id, instance = aura.spellId, aura.auraInstanceID
            if isNumber(instance) then
                if isNumber(id) then
                    if fight.spells and fight.spells[id] then
                        match = instance
                    end
                elseif recent then
                    guess, guesses = instance, guesses + 1
                end
            end
        end
    end
    fight.instance = match or guesses == 1 and guess or fight.instance
end

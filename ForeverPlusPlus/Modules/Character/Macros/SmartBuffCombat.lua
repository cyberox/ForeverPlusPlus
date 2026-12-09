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
-- What's known of it there, as SmartBuff.lua's `fightShown`: `ends`, the GetTime() it's gone at (0
-- now, math.huge never), `length`, how long a cast lasts, `instance`, its aura instance ID when
-- known, `spells`, each rank's spell ID as a set, and `castAt`, when you last cast it. These rules
-- change only those; reading the game is SmartBuff.lua's.
--
-- In combat the game withholds your auras from addons: a read of one by spell ID throws, or finds
-- nothing, whether it's on you or not. So, as a buff reminder has to, it's kept as a record: read
-- before the fight, started again by your cast for its known length, and ended by the clock or by
-- UNIT_AURA naming its instance as removed. A read is believed only where the client says it
-- isn't withheld. A value read from the game can be secret, so each is checked before it's
-- compared. The button shows only once the buff is gone, never while it's merely running low:
-- recasting a shout mid-fight with time left on it would spend rage for nothing.

local isNumber, isReadable = ns.IsNumber, ns.IsReadable

-- How long after your cast an aura added whose spell can't be read is taken for the rage buff, and
-- a read that finds it missing is put down to the aura not having landed yet.
local CAST_WINDOW = 1

---You cast it at `now` (or a cast of it reached you): it's up for its length, or for the rest of
---the fight with no length known.
---@param fight table
---@param now number
function internal.FightCast(fight, now)
    fight.castAt = now
    fight.ends = fight.length and now + fight.length or huge
end

---Its aura on you, read with `get` (C_UnitAuras.GetPlayerAuraBySpellID) for each rank's spell ID:
---the aura, false when every rank reads as gone and `maybeSecret` (ns.AuraMaybeSecret) says none
---of them can be withheld, or nil when that's not sure (a read refused or secret, a rank that may
---be withheld, or no `get`). A secret aura's read throws while our code is tainted, so each goes
---through pcall.
---@param fight table
---@param get? fun(spellID: number): table?
---@param maybeSecret? fun(spellID: number): boolean without it, finding nothing is never "gone"
---@return table|false|nil
function internal.ReadFightAura(fight, get, maybeSecret)
    if not get then
        return nil
    end
    local known = maybeSecret ~= nil
    for id in pairs(fight.spells or {}) do
        local ok, aura = pcall(get, id)
        if not (ok and isReadable(aura)) then
            known = false
        elseif type(aura) == "table" then
            return aura
        elseif known then
            local asked, hidden = pcall(maybeSecret, id)
            known = asked and hidden == false
        end
    end
    if known then
        return false
    end
    return nil
end

---What a read of its aura says at `now`: `aura` false when it's surely gone (missing now, unless
---you cast it a moment ago and it hasn't landed yet), nil when it can't be read (nothing learned),
---or the aura, whose instance ID, end, and length, when they can be read, are kept.
---@param fight table
---@param aura table|false|nil
---@param now number
function internal.FightRead(fight, aura, now)
    if aura == false then
        if not (fight.castAt and now - fight.castAt <= CAST_WINDOW) then
            fight.ends, fight.instance = 0, nil
        end
    elseif aura then
        local instance, expires, length = aura.auraInstanceID, aura.expirationTime, aura.duration
        if isNumber(instance) then
            fight.instance = instance
        end
        if isNumber(length) and length > 0 then
            fight.length = length
        end
        if isNumber(expires) and expires > 0 then
            fight.ends = expires
        end
    end
end

---Your auras changed in combat (UNIT_AURA's `info`). An added aura whose spell ID reads as one of
---its ranks is it, put on again (by you or another of your class): up for its length, with that
---instance. Else, within a moment of your cast, the one aura added whose spell ID is secret but
---whose instance ID isn't is taken for its instance. Its instance removed (right clicked off,
---dispelled, or run out) makes it missing, unless the same update put it on again. A full update
---forgets the instance, since every instance ID is new.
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
    local match, guess, guesses = nil, nil, 0
    local recent = fight.castAt and now - fight.castAt <= CAST_WINDOW
    local added = info.addedAuras
    if isReadable(added) and type(added) == "table" then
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
    end
    local new = match or guesses == 1 and guess or nil
    local removed = fight.instance and info.removedAuraInstanceIDs
    if isReadable(removed) and type(removed) == "table" then
        for _, id in ipairs(removed) do
            if isNumber(id) and id == fight.instance and not new then
                fight.ends, fight.instance = 0, nil
            end
        end
    end
    -- Put on by someone else (your own cast already started the clock).
    if match and not recent then
        fight.ends = fight.length and now + fight.length or huge
    end
    fight.instance = new or fight.instance
end

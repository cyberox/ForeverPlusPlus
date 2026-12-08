-- Macros' Smart Buff in combat: which of your buffs a press in combat casts. Only the rule, with
-- no frames and no calls to the game, so the offline tests run it; SmartBuff.lua reads your buffs
-- and the spellbook and hands them here.
--
-- The macro can't be rewritten in combat, and auras can't be read there, so what a press casts in
-- combat is set before it starts, behind `[combat]`. Two kinds of buff go there:
--   - One paid for with a power that only builds in combat (Data/Buffs.lua's `power`: Battle
--     Shout's rage), when it's missing or running low as the fight begins. Out of combat it's never
--     offered: there's nothing to pay with.
--   - With Recast In Combat, one that runs out or is used up mid-fight (Data/Buffs.lua's `combat`:
--     Battle Shout's 3 minutes, Lightning Shield's and Inner Fire's charges), even while it's still
--     up, so a press casts it again.
-- Of several, the one with the least time left goes first, as the likeliest to drop; a missing one
-- has none left.
local _, ns = ...

local ipairs, huge = ipairs, math.huge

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
        if entry and (recast and entry.combat or entry.power and candidate.missing) then
            local left = candidate.missing and 0 or candidate.left or huge
            if not best or left < bestLeft then
                best, bestLeft = candidate, left
            end
        end
    end
    return best
end

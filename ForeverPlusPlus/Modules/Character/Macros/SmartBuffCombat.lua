-- Macros' Smart Buff with Recast In Combat on: which of your buffs a press in combat recasts when
-- nothing was missing as the fight began. Only the rule, with no frames and no calls to the game,
-- so the offline tests run it; SmartBuff.lua reads your buffs and the spellbook and hands them here.
--
-- The macro can't be rewritten in combat, and auras can't be read there, so what a press casts in
-- combat is set before it starts. A buff that runs out or is used up mid-fight (Data/Buffs.lua's
-- `combat`: Battle Shout's 3 minutes, Lightning Shield's and Inner Fire's charges) is left in the
-- macro behind `[combat]`, so a press there casts it again, even while it's still up. Of several,
-- the one with the least time left goes first, as the likeliest to drop.
local _, ns = ...

local ipairs, huge = ipairs, math.huge

local internal = ns.modules.Macros.internal

---The buff a press in combat recasts, of those you know that can run out mid-fight.
---@param candidates table a list of { entry = Data/Buffs.lua's entry, left = seconds left or nil
---when not read }, in the class's order
---@return table? candidate the one with the least time left, the first of a tie, or nil with none
function internal.CombatBuff(candidates)
    local best, bestLeft
    for _, candidate in ipairs(candidates) do
        if candidate.entry and candidate.entry.combat then
            local left = candidate.left or huge
            if not best or left < bestLeft then
                best, bestLeft = candidate, left
            end
        end
    end
    return best
end

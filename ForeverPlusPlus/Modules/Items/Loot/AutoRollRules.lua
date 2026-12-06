-- Loot's Auto Roll rules: which roll to make on group loot, from plain values in and out, with no
-- calls to the game, so the offline tests run them; AutoRoll.lua reads the roll and the item and
-- hands them here.
local _, ns = ...

local internal = ns.modules.Loot.internal.autoRoll

-- The roll types RollOnLoot takes, as Blizzard's own roll buttons pass them (GroupLootFrame.xml
-- and .lua, Gethe/wow-ui-source `forever`, 2026-12-06): Pass 0, Need 1, Greed 2, Disenchant 3,
-- Transmog 4. Auto Roll makes only these two: never Need, which is the player's call.
internal.PASS = 0
internal.GREED = 2

local UNCOMMON = 2 -- Enum.ItemQuality.Uncommon, a green item

---Which roll to make, and why, or nil to leave the roll to the player. Nothing is rolled on an item
---that binds when picked up (the game asks the player to confirm that roll) or that isn't known not
---to; in a raid group while Not in Raids is on; or while the Skip Key is held. Gear the character
---can't use goes by `unusable` first; a green item that binds when equipped then goes by `greens`.
---Greed only where the roll allows it.
---`item` is the roll and its item: `bindOnPickUp`, `canGreed`, `quality` (Enum.ItemQuality), `gear`
---(armor or a weapon), `usable` (false for gear the character can't use, whatever their level),
---and `bindsOnEquip`. `rules` are the options: `unusable` ("greed", "pass", or "off"), `greens`
---("greed" or "off"), and `notInRaids`. `state` is now: `inRaid` (in a raid group) and `skip`
---(the Skip Key is held).
---@param item table
---@param rules table
---@param state table
---@return number? rollType internal.GREED or internal.PASS
---@return string? why "unusable" or "greens"
function internal.Decide(item, rules, state)
    if item.bindOnPickUp ~= false or state.skip or (rules.notInRaids and state.inRaid) then
        return nil
    end
    local canGreed = item.canGreed == true
    if item.gear and item.usable == false then
        if rules.unusable == "pass" then
            return internal.PASS, "unusable"
        elseif rules.unusable == "greed" and canGreed then
            return internal.GREED, "unusable"
        end
    end
    if rules.greens == "greed" and canGreed and item.quality == UNCOMMON
        and item.bindsOnEquip == true then
        return internal.GREED, "greens"
    end
    return nil
end

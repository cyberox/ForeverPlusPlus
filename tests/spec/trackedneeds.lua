-- Professions' tracked recipes: the reagent slots the tracked recipes need, as Blizzard's recipe
-- tracker reads them, and the shopping list of what's still short, added up across recipes.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

local Professions = ns.Professions

-- Two tracked recipes sharing Light Leather; one slot takes either of two items; a modifying
-- slot, an optional one, and a variable one are left out, as the tracker leaves them.
C_TradeSkillUI = {
    GetRecipesTracked = function(isRecraft)
        return isRecraft and {} or { 100, 200 }
    end,
    GetRecipeSchematic = function(recipeID)
        if recipeID == 100 then
            return { name = "Light Armor Kit", reagentSlotSchematics = {
                { required = true, reagentType = 1, quantityRequired = 4, variableQuantities = {},
                    reagents = { { itemID = 2318 } } },
                { required = false, reagentType = 1, quantityRequired = 1, variableQuantities = {},
                    reagents = { { itemID = 9999 } } },
            } }
        end
        return { name = "Handstitched Boots", reagentSlotSchematics = {
            { required = true, reagentType = 1, quantityRequired = 2, variableQuantities = {},
                reagents = { { itemID = 2318 } } },
            { required = true, reagentType = 1, quantityRequired = 1, variableQuantities = {},
                reagents = { { itemID = 2320 }, { itemID = 2321 } } },
            { required = true, reagentType = 0, quantityRequired = 1, variableQuantities = {},
                reagents = { { itemID = 5555 } } },
            { required = true, reagentType = 1, quantityRequired = 1,
                variableQuantities = { { quantity = 2 } }, reagents = { { itemID = 6666 } } },
            { required = true, reagentType = 1, quantityRequired = 1, variableQuantities = {},
                reagents = { { currencyID = 7 } } },
        } }
    end,
}

local slots = Professions.TrackedReagents()
eq(#slots, 3, "trackedneeds: required basic item slots only")
same(slots[1], { itemIDs = { 2318 }, quantity = 4, recipe = "Light Armor Kit" }, "trackedneeds: a slot")
same(slots[3].itemIDs, { 2320, 2321 }, "trackedneeds: every item a slot takes")

local owned = { [2318] = 1, [2321] = 1 }
local list = Professions.Missing(slots, function(itemID)
    return owned[itemID] or 0
end)
eq(#list, 1, "trackedneeds: what a variant already covers isn't listed")
same(list[1], { itemID = 2318, required = 6, have = 1, need = 5,
    recipes = { "Light Armor Kit", "Handstitched Boots" } }, "trackedneeds: added up across recipes")

owned = {}
list = Professions.Missing(slots, function(itemID)
    return owned[itemID] or 0
end)
eq(#list, 2, "trackedneeds: both short")
eq(list[2].itemID, 2320, "trackedneeds: a slot's first item is the one to buy")

C_TradeSkillUI = nil
eq(#Professions.TrackedReagents(), 0, "trackedneeds: nothing without the API")

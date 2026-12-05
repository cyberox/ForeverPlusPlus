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

-- How many crafts of each recipe to shop for: the slots scale, and the shortfall with them.
eq(Professions.CraftCount(nil), nil, "trackedneeds: no count is one craft")
eq(Professions.CraftCount("abc"), nil, "trackedneeds: text that isn't a number is one craft")
eq(Professions.CraftCount(0), 1, "trackedneeds: at least one craft")
eq(Professions.CraftCount("3"), 3, "trackedneeds: a typed count")
eq(Professions.CraftCount(2.7), 2, "trackedneeds: whole crafts")
eq(Professions.CraftCount(5000), Professions.MAX_CRAFTS, "trackedneeds: at most MAX_CRAFTS")

slots = Professions.TrackedReagents({ [100] = 3 })
eq(slots[1].quantity, 12, "trackedneeds: a slot for three crafts")
eq(slots[2].quantity, 2, "trackedneeds: another recipe stays at one craft")
owned = { [2318] = 14, [2321] = 1 }
list = Professions.Missing(slots, function(itemID)
    return owned[itemID] or 0
end)
eq(#list, 0, "trackedneeds: enough for three crafts")
list = Professions.Missing(slots, function(itemID)
    return owned[itemID] or 0
end, true)
eq(#list, 2, "trackedneeds: all lists what the player has enough of too")
same({ list[1].itemID, list[1].required, list[1].have, list[1].need }, { 2318, 14, 14, 0 },
    "trackedneeds: one the player has enough of needs none")
slots = Professions.TrackedReagents({ [100] = 4, [200] = 2 })
list = Professions.Missing(slots, function(itemID)
    return owned[itemID] or 0
end)
same(list[1], { itemID = 2318, required = 20, have = 14, need = 6,
    recipes = { "Light Armor Kit", "Handstitched Boots" } }, "trackedneeds: more crafts, more to buy")
eq(list[2].need, 1, "trackedneeds: two crafts of a slot the player has one for")

local recipes = Professions.TrackedRecipes()
eq(#recipes, 2, "trackedneeds: each tracked recipe")
eq(recipes[1].recipeID, 100, "trackedneeds: in the tracker's order")
eq(recipes[1].name, "Light Armor Kit", "trackedneeds: a recipe's name")

local crafts = { [100] = 3, [300] = 5 }
Professions.ForgetUntracked(crafts, recipes)
same(crafts, { [100] = 3 }, "trackedneeds: an untracked recipe's count goes")

C_TradeSkillUI = nil
eq(#Professions.TrackedReagents(), 0, "trackedneeds: nothing without the API")
eq(#Professions.TrackedRecipes(), 0, "trackedneeds: no recipes without the API")

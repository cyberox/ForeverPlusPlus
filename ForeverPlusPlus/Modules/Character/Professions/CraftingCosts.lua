-- Professions' Crafting Costs: in the professions window, under the recipe's description, what its
-- reagents cost in all (each one's price times the count the recipe takes), what the crafted items
-- are worth, the profit after the auction house's cut, and how old the oldest auction price in
-- them is; and, with Profit in Recipe List, each recipe's profit on its row. Sort Recipe List
-- orders each category of the recipe list by that profit, by the cost, or by kind, and Hide
-- Outdated Ranks leaves out the ranks a stronger known one outclasses, each from Settings or the
-- window's Filter menu. On tooltips: what a recipe item's recipe costs to craft, and what filling a
-- Craftsman's Writ costs.
--
-- Auction prices come through ns.Prices (Item Tooltips' Auction Prices, or Auctionator through
-- it). A reagent a merchant sells costs the merchant's price when that's lower than the auction's;
-- those prices are learned at merchants while this part is on. A crafted item with no auction
-- price is worth what a merchant pays for it. Our own frame on Blizzard's recipe form; only the
-- reagents' anchor is changed, to move them down under it, and put back when it goes. (Prices
-- inside Blizzard's reagent slots didn't fit, and a row per reagent was too much.)
local _, ns = ...

local ipairs, pairs, format, time, floor, ceil = ipairs, pairs, string.format, time, math.floor, math.ceil
local CreateFrame, select, tostring, wipe = CreateFrame, select, tostring, wipe
local C_Item, C_TradeSkillUI, Enum = C_Item, C_TradeSkillUI, Enum
local GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR

local L = ns.L
local Professions = ns.Professions -- ours; Blizzard's global of the same name is _G.Professions

local professions = ns.modules.Professions
local internal = professions.internal
local module = professions:NewPart({
    key = "crafting", name = L.PROFESSIONS_CRAFTING, description = L.PROFESSIONS_CRAFTING_DESC,
    section = L.PROFESSIONS_CRAFTING,
}, {
    craftingRows = true, -- each recipe's profit on its row of the recipe list
    -- The recipe list's order in each category: "off" (Blizzard's), "profit" (highest first),
    -- "cost" (lowest first), or "kind" (recipes that do the same thing together, strongest first).
    craftingSort = "off",
    craftingFlat = false, -- sorted as one list, without Blizzard's categories
    craftingOutdated = false, -- the recipe list leaves out a gray rank a stronger known one outclasses
    craftingTooltip = true, -- a recipe item's tooltip says what crafting it costs
    craftingWrits = true, -- a Craftsman's Writ's tooltip says what filling it costs
    -- Where the crafted item is sold: "auction" (a merchant only when it has no auction price),
    -- "vendor", or "best" (whichever pays more after the auction house's cut).
    craftingSell = "auction",
    -- Data, not settings: what merchants charge for one of an item, { [itemID] = copper },
    -- learned at each visit.
    vendor = {},
})

-- Sort Recipe List's choices, for its Settings dropdown and the Filter menu alike.
local SORT_CHOICES = {
    { "off", L.PROFESSIONS_CRAFTING_SORT_DEFAULT },
    { "profit", L.PROFESSIONS_CRAFT_PROFIT },
    { "cost", L.PROFESSIONS_CRAFT_COST },
    { "kind", L.PROFESSIONS_CRAFTING_SORT_KIND },
}

module:AddOptions({
    {
        key = "craftingRows", name = L.PROFESSIONS_CRAFTING_ROWS, description = L.PROFESSIONS_CRAFTING_ROWS_DESC,
        added = "1.5.0",
    },
    {
        key = "craftingSort", name = L.PROFESSIONS_CRAFTING_SORT, description = L.PROFESSIONS_CRAFTING_SORT_DESC,
        added = "1.10.0", changed = "2.0.0", choices = SORT_CHOICES,
    },
    {
        key = "craftingFlat", name = L.PROFESSIONS_CRAFTING_FLAT, description = L.PROFESSIONS_CRAFTING_FLAT_DESC,
        added = "1.10.0", requires = "craftingSort",
    },
    {
        key = "craftingOutdated", name = L.PROFESSIONS_OUTDATED, description = L.PROFESSIONS_OUTDATED_DESC,
        added = "2.0.0",
    },
    {
        key = "craftingTooltip", name = L.PROFESSIONS_CRAFTING_TOOLTIP,
        description = L.PROFESSIONS_CRAFTING_TOOLTIP_DESC, added = "1.9.0",
    },
    {
        key = "craftingWrits", name = L.PROFESSIONS_CRAFTING_WRITS,
        description = L.PROFESSIONS_CRAFTING_WRITS_DESC, added = "1.9.0",
    },
    {
        key = "craftingSell", name = L.PROFESSIONS_CRAFTING_SELL, description = L.PROFESSIONS_CRAFTING_SELL_DESC,
        added = "1.7.0",
        choices = {
            { "auction", L.PROFESSIONS_CRAFTING_SELL_AUCTION },
            { "vendor", L.PROFESSIONS_CRAFTING_SELL_VENDOR },
            { "best", L.PROFESSIONS_CRAFTING_SELL_BEST },
        },
    },
})

local auctionPrice = ns.Prices.Auction

-- The recipe list's sums, kept by recipe ID while it scrolls and sorts (see Profit in the recipe
-- list below), and forgotten whenever a price they're made of may have changed.
local sumsOf = {} -- recipeID -> craftSums' table, or false for none

-- Merchants ----------------------------------------------------------------------------------------

-- A merchant's item: its price, how many that price buys, how many are left (-1: unlimited),
-- and whether it costs something besides money. Probe: C_MerchantFrame.GetItemInfo is newer
-- Mainline; GetMerchantItemInfo the older one.
local function merchantItem(index)
    local C_MerchantFrame = _G.C_MerchantFrame
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(index)
        if info then
            return info.price, info.stackCount, info.numAvailable, info.hasExtendedCost
        end
    elseif _G.GetMerchantItemInfo then
        local _, _, price, stack, available, _, _, extended = _G.GetMerchantItemInfo(index)
        return price, stack, available, extended
    end
end

-- Remembers what the open merchant charges for one of each item it always has, for money only.
local function recordMerchant()
    local count = _G.GetMerchantNumItems and _G.GetMerchantNumItems() or 0
    local getID = _G.GetMerchantItemID
    if not getID then
        return
    end
    local vendor = module.db.vendor
    for i = 1, count do
        local id = getID(i)
        local price, stack, available, extended = merchantItem(i)
        if id and price and price > 0 and available == -1 and not extended then
            vendor[id] = price / ((stack and stack > 0) and stack or 1)
        end
    end
    wipe(sumsOf) -- a reagent's merchant price may be new
end

-- Sums ---------------------------------------------------------------------------------------------

-- What one of a reagent costs: the lower of its auction and merchant prices, or nil. Then when
-- the auction price was seen, when that's the one used.
local function reagentCost(itemID)
    local auction, seenAt = auctionPrice(itemID)
    local vendor = module.db.vendor[itemID]
    if auction and (not vendor or auction < vendor) then
        return auction, seenAt
    end
    return vendor
end

local AUCTION_CUT = ns.Prices.CUT -- the auction house's cut of a sale

-- What one crafted item is worth where Sell At says it's sold: its auction price, or what a
-- merchant pays (and true). An item with no auction price is a merchant's whatever was picked.
-- Then when the auction price was seen, and what a merchant pays when the auction's is the one
-- used.
local function craftedValue(itemID)
    local sell = ns.Prices.Vendor(itemID)
    if not (sell and sell > 0) then
        sell = nil
    end
    local mode = module.db.craftingSell
    if mode == "vendor" then
        return sell, true
    end
    local price, seenAt = auctionPrice(itemID)
    if price and not (mode == "best" and sell and sell >= price * (1 - AUCTION_CUT)) then
        return price, false, seenAt, sell
    end
    return sell, true
end

-- A reagent slot every craft uses (not an optional or finishing one): its item and how many, or
-- nil. Probe: reagentType and its enum are Mainline's; without them, whether it's required.
local function basicReagent(slot)
    local basic = Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
    local isBasic
    if basic and slot.reagentType ~= nil then
        isBasic = slot.reagentType == basic
    else
        isBasic = slot.required
    end
    local reagent = slot.reagents and slot.reagents[1]
    if isBasic and reagent and reagent.itemID and (slot.quantityRequired or 0) > 0 then
        return reagent.itemID, slot.quantityRequired
    end
end

-- The reagents every craft uses: { itemID, count } each.
local function basicReagents(schematic)
    local list = {}
    for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
        local itemID, count = basicReagent(slot)
        if itemID then
            list[#list + 1] = { itemID, count }
        end
    end
    return list
end

local GRAY, WHITE = GRAY_FONT_COLOR, HIGHLIGHT_FONT_COLOR
local GREEN, RED = GREEN_FONT_COLOR, RED_FONT_COLOR

-- Copper as coins, with a minus sign when it's negative.
local function coins(amount)
    amount = floor(amount + 0.5)
    if amount < 0 then
        return "-" .. ns.Money(-amount)
    end
    return ns.Money(amount)
end

-- Green for a profit, red for a loss, white for even: on the totals and the recipe list alike.
local function profitColor(profit)
    return profit > 0 and GREEN or profit < 0 and RED or WHITE
end

-- What one craft of a recipe costs and makes: the one sum both the selected recipe's totals and the
-- recipe list's rows show, so they can't disagree. Nil for a recipe with no reagents every craft
-- uses. Otherwise { cost (copper), missing (a reagent has no price), oldest (when the oldest auction
-- price used was seen), output (the itemID made; nil for an enchant, which has no value or profit),
-- low and high (how many it makes), value (of all it makes, or nil with no price), fromVendor,
-- vendor (what a merchant pays for all it makes, beside an auction value), profit (after the
-- auction house's cut; nil without a value or a reagent's price), loading (the output's item data
-- hasn't come yet, so a merchant's price for it can't be read) }.
local function craftSums(recipeID)
    local schematic = recipeID and C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic
        and C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
    local reagents = schematic and basicReagents(schematic)
    if not (reagents and #reagents > 0) then
        return nil
    end
    local cost, missing, oldest = 0, false, nil
    for _, reagent in ipairs(reagents) do
        local unit, seenAt = reagentCost(reagent[1])
        if unit then
            cost = cost + unit * reagent[2]
        else
            missing = true
        end
        if seenAt and (not oldest or seenAt < oldest) then
            oldest = seenAt
        end
    end
    local sums = { cost = cost, missing = missing }
    local output = schematic.outputItemID
    if output then
        sums.output = output
        local low, high = schematic.quantityMin or 1, schematic.quantityMax or 1
        sums.low, sums.high = low, high
        local unit, fromVendor, seenAt, sell = craftedValue(output)
        if seenAt and (not oldest or seenAt < oldest) then
            oldest = seenAt
        end
        if unit then
            local count = (low + high) / 2 -- some recipes make a random number: count the middle
            local value = unit * count
            sums.value, sums.fromVendor = value, fromVendor
            sums.vendor = sell and sell * count -- beside an auction value, to compare
            if not missing then
                -- Selling at auction loses the house's cut; a merchant pays in full.
                sums.profit = (fromVendor and value or value * (1 - AUCTION_CUT)) - cost
            end
        elseif C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(output) then
            sums.loading = true -- probe: IsItemDataCachedByID is Mainline's
        end
    end
    sums.oldest = oldest
    return sums
end

-- Recipe tooltips ----------------------------------------------------------------------------------
-- A recipe item (a Plans, Pattern, Formula...) says what crafting its recipe costs, known or not:
-- the same reagent sum as the window's Total Cost. The item is found in the generated recipe table,
-- which names the item that teaches each recipe.

local recipeOfItem -- teaching item ID -> recipe spell ID, made the first time a tooltip asks

local function recipeSpell(itemID)
    if not recipeOfItem then
        recipeOfItem = {}
        for _, recipe in pairs(professions.internal.recipes or {}) do
            if recipe[5] and recipe[4] then
                recipeOfItem[recipe[5]] = recipe[4]
            end
        end
    end
    return recipeOfItem[itemID]
end

local function addRecipeCost(tooltip, data)
    if not (module.enabled and module.db.craftingTooltip and ns.Prices.Available()) then
        return
    end
    local itemID = ns.ItemTooltip.ItemID(data)
    local spell = itemID and recipeSpell(itemID)
    local sums = spell and craftSums(spell)
    if not sums then
        return
    end
    local text
    if not sums.missing then
        text = coins(sums.cost)
    elseif sums.cost > 0 then
        -- Some reagents have no price yet: what the rest cost, said to be short.
        text = format(L.PROFESSIONS_CRAFT_EACH, coins(sums.cost),
            GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_PARTIAL))
    else
        text = GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
    end
    ns.ItemTooltip.AddInfo(tooltip, L.PROFESSIONS_CRAFT_TOOLTIP, text,
        ns.Prices.Inline() and "inline" or "right", "white")
end

-- Craftsman's Writs --------------------------------------------------------------------------------
-- A Craftsman's Writ (a supply faction's order for one crafted item) says what filling it costs:
-- crafting the item, and buying it at auction. The generated writ table names each writ's item, the
-- recipe that makes it, and its quest. How many it asks for isn't in the game's tables: it's read
-- from the quest's objectives when the game gives them (the writ's quest in the log, at least),
-- and is one otherwise. **Unverified** in game: that the objectives are given before the quest is
-- taken, and how the objective's text names the item.

-- How many of its item a writ asks for: from its quest's objective that names the item, or 1.
local function writCount(writ)
    local getObjectives = _G.C_QuestLog and _G.C_QuestLog.GetQuestObjectives
    local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(writ.item)
    local objectives = getObjectives and ns.IsText(name) and getObjectives(writ.quest)
    for _, objective in ipairs(objectives or {}) do
        local text, count = objective.text, objective.numRequired
        if ns.IsText(text) and ns.IsNumber(count) and count > 1 and text:find(name, 1, true) then
            return count
        end
    end
    return 1
end

-- Coins, then how many they're for when it's more than one.
local function forCount(text, count)
    if count > 1 then
        return format(L.PROFESSIONS_CRAFT_EACH, text,
            GRAY:WrapTextInColorCode(format(L.PROFESSIONS_WRIT_COUNT, count)))
    end
    return text
end

local function addWritCost(tooltip, data)
    if not (module.enabled and module.db.craftingWrits and ns.Prices.Available()) then
        return
    end
    local itemID = ns.ItemTooltip.ItemID(data)
    local writ = itemID and (professions.internal.writs or {})[itemID]
    if not writ then
        return
    end
    local count = writCount(writ)
    local align = ns.Prices.Inline() and "inline" or "right"
    local sums = writ.spell and craftSums(writ.spell)
    if sums then
        -- A craft may make several (Crafted Solid Shot): as many crafts as fill the order.
        local made = sums.low and (sums.low + sums.high) / 2 or 1
        local crafts = ceil(count / (made > 0 and made or 1))
        local text
        if not sums.missing then
            text = coins(sums.cost * crafts)
        elseif sums.cost > 0 then
            text = format(L.PROFESSIONS_CRAFT_EACH, coins(sums.cost * crafts),
                GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_PARTIAL))
        else
            text = GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
        end
        ns.ItemTooltip.AddInfo(tooltip, L.PROFESSIONS_CRAFT_TOOLTIP, forCount(text, count), align, "white")
    end
    local price = auctionPrice(writ.item)
    local text = price and coins(price * count) or GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
    ns.ItemTooltip.AddInfo(tooltip, L.PROFESSIONS_WRIT_BUY, forCount(text, count), align, "white")
end

-- The totals ---------------------------------------------------------------------------------------

local CRAFT_WIDTH, ROW_HEIGHT = 280, 14

local panel -- our frame for the totals, made the first time a recipe shows
local reagentsAnchor -- Blizzard's anchor for the reagents, which our totals take over

local function getPanel(form)
    if not panel then
        panel = CreateFrame("Frame", nil, form)
        panel:SetSize(CRAFT_WIDTH, ROW_HEIGHT)
        panel.rows = {}
    end
    return panel
end

-- The totals go where Blizzard put the reagents, under the description, and the reagents move
-- down under them. Only for a reagents frame with one TOPLEFT anchor, as Mainline's has; false
-- otherwise. Blizzard may anchor the reagents again for each recipe, so the anchor is read again
-- each time unless it's still ours.
local function placeAtTop(form)
    local reagents = form.Reagents
    if not (reagents and reagents:GetNumPoints() == 1) then
        return false
    end
    local point, relativeTo, relativePoint, x, y = reagents:GetPoint(1)
    if relativeTo ~= panel then
        if point ~= "TOPLEFT" then
            return false
        end
        reagentsAnchor = { relativeTo or form, relativePoint, x, y }
    elseif not reagentsAnchor then
        return false
    end
    local anchor = reagentsAnchor
    panel:ClearAllPoints()
    -- A recipe with no description still keeps its empty line's space: the totals take it.
    local description = form.Description
    local text = description and description.GetText and description:GetText()
    if anchor[1] == description and (text == nil or text == "") then
        panel:SetPoint("TOPLEFT", description, "TOPLEFT", anchor[3], 0)
    else
        panel:SetPoint("TOPLEFT", anchor[1], anchor[2], anchor[3], anchor[4] / 2)
    end
    reagents:ClearAllPoints()
    reagents:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -14)
    return true
end

-- Puts the reagents back where Blizzard had them, when our totals go.
local function restoreReagents(form)
    local reagents = form.Reagents
    if not (reagentsAnchor and reagents) then
        return
    end
    local _, relativeTo = reagents:GetPoint(1)
    if relativeTo == panel then
        local anchor = reagentsAnchor
        reagents:ClearAllPoints()
        reagents:SetPoint("TOPLEFT", anchor[1], anchor[2], anchor[3], anchor[4])
    end
end

-- Row `i` at `y`: a label on the left and a value at the right edge.
local function setRow(i, y, label, value)
    local row = panel.rows[i]
    if not row then
        row = {
            left = internal.StyleText(panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")),
            right = internal.StyleText(panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")),
        }
        row.left:SetJustifyH("LEFT")
        row.left:SetWordWrap(false)
        row.right:SetJustifyH("RIGHT")
        panel.rows[i] = row
    end
    row.right:ClearAllPoints()
    row.right:SetPoint("TOPRIGHT", 0, y)
    row.left:ClearAllPoints()
    row.left:SetPoint("TOPLEFT", 0, y)
    row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
    row.left:SetText(label)
    row.right:SetText(value)
    row.left:Show()
    row.right:Show()
end

local function noPrice()
    return GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_NO_PRICE)
end

local function refreshCrafting(recipeInfo)
    local form = Professions.RecipeForm()
    if not form then
        return
    end
    recipeInfo = recipeInfo or (form.GetRecipeInfo and form:GetRecipeInfo())
    local recipeID = module.enabled and recipeInfo and recipeInfo.recipeID
    local sums = recipeID and craftSums(recipeID)
    if not (sums and form.Reagents) then
        if panel then
            panel:Hide()
            restoreReagents(form)
        end
        return
    end
    getPanel(form)
    if not placeAtTop(form) then
        -- Not the layout we know: under the reagents instead, moving nothing of Blizzard's.
        restoreReagents(form)
        local below = form.OptionalReagents
        if not (below and below:IsShown()) then
            below = form.Reagents
        end
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -12)
    end

    local i, y = 0, 0
    -- How old the oldest auction price in these totals is, colored like the tooltip's age (as
    -- Auction Prices' Scan Age Color has it), for how much to trust them.
    if sums.oldest then
        local age = time() - sums.oldest
        local text = ns.ItemTooltip.ColorText(ns.Prices.AgeText(age), ns.Prices.AgeColor(age))
        i = i + 1
        setRow(i, y, L.PROFESSIONS_CRAFT_AGE, text)
        y = y - ROW_HEIGHT
    end

    i = i + 1
    setRow(i, y, L.PROFESSIONS_CRAFT_COST, sums.missing and noPrice() or coins(sums.cost))
    y = y - ROW_HEIGHT

    if sums.output then
        local low, high = sums.low, sums.high
        local label = L.PROFESSIONS_CRAFT_VALUE
        if high > 1 then
            local amount = low == high and tostring(low) or format(L.PROFESSIONS_CRAFT_RANGE, low, high)
            label = format(L.PROFESSIONS_CRAFT_VALUE_COUNT, amount)
        end
        local valueText = noPrice()
        if sums.value then
            valueText = coins(sums.value)
            if sums.fromVendor then
                valueText = format(L.PROFESSIONS_CRAFT_EACH, valueText,
                    GRAY:WrapTextInColorCode(L.PROFESSIONS_CRAFT_VENDOR))
            end
        end
        i = i + 1
        setRow(i, y, label, valueText)
        y = y - ROW_HEIGHT

        -- Under an auction value, what a merchant would pay for the same items.
        if sums.vendor then
            i = i + 1
            setRow(i, y, L.PROFESSIONS_CRAFT_VENDOR_VALUE, GRAY:WrapTextInColorCode(coins(sums.vendor)))
            y = y - ROW_HEIGHT
        end

        local profit = sums.profit
        local profitText = noPrice()
        if profit then
            profitText = profitColor(profit):WrapTextInColorCode(coins(profit))
        end
        i = i + 1
        setRow(i, y, L.PROFESSIONS_CRAFT_PROFIT, profitText)
        y = y - ROW_HEIGHT
    end

    for j = i + 1, #panel.rows do
        panel.rows[j].left:Hide()
        panel.rows[j].right:Hide()
    end
    panel:SetHeight(-y)
    panel:Show()
end

local function onRecipeInit(_, recipeInfo)
    refreshCrafting(recipeInfo)
end

-- Profit in the recipe list -------------------------------------------------------------------
-- Each recipe's Estimated Profit, from the same sum as the totals, at the right end of its row,
-- in the totals' colors. Nothing on a category header, an enchant, or a recipe missing a price.
-- It has a column of its own (Professions.NewRowColumn), left of Appearance Icons' mark and Skill-
-- Ups Left's number while those are in use and further right while they aren't; a long name is cut
-- short before it, and a row too narrow for both shows no profit. Rows are built again as the list
-- scrolls, so the sums are kept by recipe. While Sort Recipe List sorts by profit the column shows
-- the profit even with Profit in Recipe List off, and while it sorts by cost it shows each recipe's
-- Total Cost in white instead, so the order can be read off the rows.

local profitColumn = Professions.NewRowColumn(30, 0, 4) -- as wide as each row's text

local rowTexts = ns.ItemButtons.Overlays(function(row)
    local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetJustifyH("RIGHT")
    return internal.StyleText(text)
end)

local waiting = {} -- itemIDs made by a recipe whose item data is loading: { [itemID] = true }

-- What the list is sorted by: "profit", "cost", "kind", or nil for Blizzard's order. `on` is
-- whether the part draws, for a Settings preview; it's `module.enabled` when not given.
local function ordering(on)
    if on == nil then
        on = module.enabled
    end
    local by = on and module.db.craftingSort
    return (by == "profit" or by == "cost" or by == "kind") and by or nil
end

-- The number the list is sorted by, which the rows then show: "profit", "cost", or nil.
local function sorting(on)
    local by = ordering(on)
    return by ~= "kind" and by or nil
end

local function rowsOn(on)
    if on == nil then
        on = module.enabled
    end
    return on and (module.db.craftingRows or sorting(on) ~= nil)
end

-- A recipe's sums, or nil. Not kept while the item it makes is still loading, since its merchant
-- price may come with it.
local function rowSums(recipeID)
    local sums = sumsOf[recipeID]
    if sums == nil then
        sums = craftSums(recipeID) or false
        if sums and sums.loading then
            waiting[sums.output] = true
            return sums
        end
        sumsOf[recipeID] = sums
    end
    return sums or nil
end

local function profitOf(recipeID)
    local sums = rowSums(recipeID)
    return sums and sums.profit
end

-- What a craft costs, or nil while a reagent has no price.
local function costOf(recipeID)
    local sums = rowSums(recipeID)
    return sums and not sums.missing and sums.cost or nil
end

-- The value a row shows and the list sorts by, for a recipe at the rank its row stands for. Not for
-- a recipe the player doesn't know (Unlearned Recipes' rows): it can't be made yet. `costs` and
-- `profits` give a recipe's, by its ID: costOf and profitOf when not given.
local function rowValue(info, by, costs, profits)
    if not (info and info.learned and info.recipeID) then
        return nil
    end
    if by == "cost" then
        return (costs or costOf)(info.recipeID)
    end
    return (profits or profitOf)(info.recipeID)
end

-- Draws `value` (nil for none), the profit or the cost as `by` says, in the row's column, which is
-- in use or not (`used`). `sample` is a Settings preview's row, whose column is its own.
local function drawValue(row, value, by, used, sample)
    profitColumn:Use(used, sample and row or nil)
    local text = rowTexts:Set(row, value)
    if text then
        local color = by == "cost" and WHITE or profitColor(value)
        text:SetText(color:WrapTextInColorCode(ns.MoneyShort(value)))
    end
    profitColumn:Place(row, text, text and text:GetStringWidth())
end

local function profitRow(row, node)
    if not (row and row.Label) then
        return
    end
    local by, value = sorting(), nil
    if rowsOn() then
        value = rowValue(Professions.RowRecipe(row, node), by)
    end
    drawValue(row, value, by, rowsOn())
end

-- Its preview, on the sample recipe list (internal.Preview): each known row's made-up profit, or
-- its cost while the list is sorted by cost. The sample isn't sorted.
module.preview = internal.Preview(function(stage, on)
    local by, shown = sorting(on), rowsOn(on)
    for _, row in ipairs(stage.rows) do
        local spec = row.spec
        local value = shown and rowValue(row.info, by, function()
            return spec.cost
        end, function()
            return spec.profit
        end) or nil
        drawValue(row, value, by, shown, true)
    end
end)

-- Sort Recipe List ----------------------------------------------------------------------------------
-- Each category's recipes by profit (highest first) or cost (lowest first), the same numbers the
-- rows show, through RecipeList.lua, which gives Blizzard's list a copy of its own tree in that
-- order: the categories, Favorites, and collapsed headers stay as Blizzard has them. A recipe
-- without a number (a price missing, an enchant's profit, an unlearned recipe) goes after those
-- with one, in Blizzard's order. By kind, the recipes that do the same thing stand together
-- (Professions.KindOrder, from the game's tables), each group where its first recipe was in
-- Blizzard's order, and a recipe like no other stays where it was. Kinds have no headers: a name
-- for each group would need a list of names kept by hand in every language.

local List = professions.internal.RecipeList

-- A ranked recipe's group: the list holds its first rank, and its row shows the best rank known.
local function kindOf(info)
    return Professions.RecipeKind(Professions.BestRank(info).recipeID)
end

List.order = function(recipes)
    local by = ordering()
    if not by then
        return nil
    elseif by == "kind" then
        return Professions.KindOrder(recipes, kindOf)
    end
    return Professions.RecipeOrder(function(info)
        return rowValue(Professions.BestRank(info), by)
    end, by == "profit")
end

-- Without Categories: one list of every recipe, Favorites among them, so the best is at the top.
List.flat = function()
    return ordering() ~= nil and module.db.craftingFlat
end

-- Hide Outdated Ranks ----------------------------------------------------------------------------
-- A recipe that can't raise the skill any more, once the player knows a stronger one of its kind
-- (Professions.IsOutdatedRank, from the game's tables): Minor Mana Potion, gray, once Lesser Mana
-- Potion is known. A potion and an elixir of one effect aren't ranks of each other, nor are Fire
-- and Frost Protection, a recipe stronger but shorter outclasses nothing, and a favorite shows.

local function hiding()
    return module.enabled and module.db.craftingOutdated
end

-- Whether the player knows a recipe, asked once each per build of the list. Probe: GetRecipeInfo
-- is Mainline's; on Forever it gives `learned` for any recipe of the open profession (Unlearned
-- Recipes reads it the same way).
local function knownCheck()
    local known = {}
    return function(recipeID)
        local is = known[recipeID]
        if is == nil then
            local T = C_TradeSkillUI
            local info = T and T.GetRecipeInfo and T.GetRecipeInfo(recipeID)
            is = type(info) == "table" and info.learned == true
            known[recipeID] = is
        end
        return is
    end
end

List.hide = function()
    if not hiding() then
        return nil
    end
    local known = knownCheck()
    return function(info)
        return Professions.IsOutdatedRank(Professions.BestRank(info), known)
    end
end

local ROW_HOOKS = { Init = profitRow }

local function redrawRows()
    profitColumn:Use(rowsOn())
    Professions.EachRecipeRow(profitRow)
end

-- The totals, the rows, and the sorted list again, once for a burst: prices change many times a
-- second while the auction house is browsed.
local redrawSoon = ns.Frames.Coalesce(function()
    refreshCrafting()
    redrawRows()
    if sorting() then
        List.Refresh()
    end
end, 0.5, module)

-- The rows' mixin and the list are in Blizzard's load-on-demand professions addons: hooked once
-- they're there, and only once an option needs them. A row hook does nothing while the part is
-- off, and the list's adds nothing of this part's then.
local function hookRows()
    if rowsOn() then
        Professions.HookRecipeRows(module, ROW_HOOKS)
    end
    if ordering() or hiding() then
        List.Hook()
    end
end

-- Registered once; does nothing while the part is off but forget what it kept. Also how a change
-- of price source (Use Auctionator's Prices, Auction Prices turned on or off) reaches the totals.
ns.Prices.OnChanged(function()
    wipe(sumsOf)
    if module.enabled then
        redrawSoon()
    end
end)

-- Auctionator's prices change without telling us, so each time the window opens they're read again.
local function onTradeSkillShow()
    wipe(sumsOf)
    hookRows()
    redrawSoon()
end

local function onItemInfo(_, itemID)
    if itemID and waiting[itemID] then
        waiting[itemID] = nil
        redrawSoon()
    end
end

module:OnWhile(function(db)
    return db.craftingRows or db.craftingSort ~= "off" or db.craftingOutdated
end, {
    TRADE_SKILL_SHOW = onTradeSkillShow,
    GET_ITEM_INFO_RECEIVED = onItemInfo,
})

-- The Filter menu ------------------------------------------------------------------------------------
-- Sort Recipe List at the bottom of the window's Filter menu, under a divider, as a submenu of the
-- same choices as its Settings dropdown, and Hide Outdated Ranks after it, with how many recipes it
-- hides while it's on. Only on the crafting page's own list of one of the player's professions;
-- the crafting orders page's filter menu has the same tag.

local TAG = "MENU_PROFESSIONS_FILTER" -- Professions.SetupFilterMenu, Camelot/Blizzard_Professions.lua

local function addSort(owner, root)
    local page = module.enabled and List.Page()
    if not (page and page.RecipeList and owner == page.RecipeList.FilterDropdown and List.OwnList()) then
        return
    end
    root:CreateDivider()
    local menu = root:CreateButton(L.PROFESSIONS_CRAFTING_SORT)
    for _, choice in ipairs(SORT_CHOICES) do
        local value = choice[1]
        menu:CreateRadio(choice[2], function()
            return module.db.craftingSort == value
        end, function()
            -- Through Core, as the Modules page sets options: OnOptionChanged sorts the list.
            ns.SetOption(module.name, "craftingSort", value)
        end)
    end
    menu:CreateDivider()
    local flat = menu:CreateCheckbox(L.PROFESSIONS_CRAFTING_FLAT, function()
        return module.db.craftingFlat
    end, function()
        ns.SetOption(module.name, "craftingFlat", not module.db.craftingFlat)
    end)
    flat:SetEnabled(function()
        return ordering() ~= nil
    end)
    local label = L.PROFESSIONS_OUTDATED
    if hiding() and List.hidden > 0 then
        label = format(L.PROFESSIONS_OUTDATED_COUNT, List.hidden)
    end
    root:CreateCheckbox(label, function()
        return module.db.craftingOutdated
    end, function()
        ns.SetOption(module.name, "craftingOutdated", not module.db.craftingOutdated)
    end)
end

-- Added once at load: Blizzard's menus can't take an addition back, so the entries check whether
-- the part is on each time the menu opens. Probe: Menu.ModifyMenu is Mainline's.
if Menu and Menu.ModifyMenu then
    Menu.ModifyMenu(TAG, addSort)
end

-- Blizzard_Professions is load-on-demand: hook its recipe form once it has loaded. Init runs each
-- time a recipe is picked.
local function hookProfessions()
    local form = Professions.RecipeForm()
    if form then
        module:Hook(form, "Init", onRecipeInit)
        refreshCrafting()
    end
    hookRows()
    redrawRows()
end

function module:OnEnable()
    self:On("MERCHANT_SHOW", recordMerchant)
    self:On("MERCHANT_UPDATE", recordMerchant)
    ns.AddOns.WhenLoaded("Blizzard_Professions", hookProfessions)
    -- The hook can't be removed; addRecipeCost checks the part is on instead.
    ns.ItemTooltip.OnPrices(addRecipeCost, module)
    ns.ItemTooltip.OnPrices(addWritCost, module)
end

function module:OnDisable()
    ns.AddOns.Cancel("Blizzard_Professions", hookProfessions)
    if panel then
        panel:Hide()
    end
    local form = Professions.RecipeForm()
    if form then
        restoreReagents(form)
    end
    rowTexts:HideAll()
    profitColumn:Use(false)
    wipe(sumsOf)
    wipe(waiting)
    List.Refresh() -- the list in Blizzard's order again
end

function module:OnOptionChanged(key)
    if key == "craftingRows" then
        wipe(sumsOf)
        wipe(waiting)
        hookRows()
        redrawRows() -- hides every row's profit when they're off
    elseif key == "craftingSort" or key == "craftingFlat" or key == "craftingOutdated" then
        hookRows()
        List.Refresh() -- sorted, or in Blizzard's order again
        redrawRows() -- the rows show what the list is sorted by
    elseif key == "craftingSell" then
        wipe(sumsOf)
        refreshCrafting()
        redrawRows()
        if sorting() then
            List.Refresh()
        end
    end
end

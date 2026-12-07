-- Item Tooltips: lines in item tooltips, each with its own checkbox: the vendor price of the whole
-- stack (SellPrice.lua), what damaged gear costs to repair (RepairCost.lua), how many you own
-- (ItemCount.lua), what disenchanting gives (Disenchant.lua); which quests an item is for, from
-- QuestieDB (ItemQuests.lua); each stat line in its stat's color (StatColors.lua); and Blizzard's
-- comparison on a bag recipe for gear (CraftedCompare.lua). This file has the settings every
-- line shares; each line is a part of the module (`module:NewPart`) with its own. The auction
-- price line was a part here up to 1.10.0 and is Auction House's now (layout 40); it still
-- follows the two settings here, through ns.ItemTooltip.Style.
local _, ns = ...

local L = ns.L

local module = ns.NewModule("ItemTooltips", L.ITEMTOOLTIPS_DESC, {
    enabled = true,
    -- Every price line
    mode = "stack", -- "stack" (Shift for one) or "one" (Shift for the stack)
    align = "right", -- "right" (at the tooltip's edge) or "inline" (after the label), counts too
})
module.title = L.ITEMTOOLTIPS_TITLE
module.group = "items"
-- A real item's tooltip, which every part's lines go on as on any other (Lib/Previews.lua),
-- starting on a green weapon: gear, with a disenchant that's known.
module.preview = { stage = "itemtooltip", start = { item = ns.Previews.ITEM.green } }
-- Quests without the ones already done.
module.presets = { developer = { options = { questsDone = false } } }
-- Every price line counts and sits as these two say, Auction House's too, whether this is on or
-- not.
ns.ItemTooltip.SetStyle(function()
    local db = module.db -- nil before login
    return db and db.mode, db and db.align
end)

-- Before 0.8.0, Sell Price, Item Count, and Auction Prices were modules of their own. Item
-- Tooltips is on if any of them was, and each keeps its own checkbox, options, and data.
ns.Migrate(1, function(db)
    local saved = db.modules or {}
    local sell, count, auction = saved.SellPrice, saved.ItemCount, saved.AuctionPrices
    if not (sell or count or auction) then
        return
    end
    local db = saved.ItemTooltips or {}
    saved.ItemTooltips = db
    db.enabled = false
    -- The price options are shared now; Sell Price's win, since it's the line most players see.
    for _, name in ipairs({ "AuctionPrices", "ItemCount", "SellPrice" }) do
        local old = saved[name]
        if old then
            ns.MoveSettings(old, db, { "mode", "align" })
            db.enabled = db.enabled or old.enabled ~= false
        end
    end
    if sell then
        ns.MoveSettings(sell, db, { sellPrice = "enabled", sellPriceColor = "color" })
    end
    if count then
        ns.MoveSettings(count, db, { itemCount = "enabled", "bank", "labels", "banks" })
    end
    if auction then
        ns.MoveSettings(auction, db, { auction = "enabled", auctionColor = "color", "scanAge",
            "scanAgeColor", "scanAgeRedHours", "crafting", "scanOnOpen", "chat", "vendor", "houses" })
    end
    saved.SellPrice, saved.ItemCount, saved.AuctionPrices = nil, nil, nil
end)

-- The settings every line shares first; each part with options of its own (Sell Price, Item
-- Count, Disenchant, Short Stat Text, Quests, in the TOC's order) adds its section
-- after them. The parts with none (Repair Cost, Pair Short Lines, Color Stats, New in Forever,
-- Compare Crafted Gear) are one row each under More Lines, which Settings draws after the rest.
module.options = {
    {
        key = "mode", name = L.PRICE_MODE, description = L.PRICE_MODE_DESC,
        section = L.ITEMTOOLTIPS_SECTION_GENERAL,
        choices = { { "stack", L.PRICE_MODE_STACK }, { "one", L.PRICE_MODE_ONE } },
    },
    ns.ItemTooltip.AlignOption("align", {
        description = L.PRICE_ALIGN_DESC, section = L.ITEMTOOLTIPS_SECTION_GENERAL,
    }),
}

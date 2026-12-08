-- Auction House: what's added to the auction house, in parts: Auction Prices (a scan when it opens,
-- the lowest buyout in item tooltips, and the prices every other module reads through ns.Prices;
-- AuctionPrices.lua and Scan.lua), Auction Totals, Quick Post, Recipe Shopping, and for Waylaid
-- Crates, Bundle Costs (each bundle's cost in a crate's tooltip) and Auction House Category (a
-- category listing what the crates still need). The last two are dropdowns, the rest checkboxes.
-- Each part is a file in this folder, written as the module or part it was; Crates.lua reads a
-- crate's bundles for the two crate parts, and Scan.lua shares Auction Prices' part.
--
-- Up to 1.10.0, Auction Prices was a part of Item Tooltips, Auction Totals, Quick Post, and Recipe
-- Shopping were modules, and the two crate parts were the Waylaid Crates module's. The move below
-- (layout 40) gives each its part here with its settings and data.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("AuctionHouse", L.AUCTIONHOUSE_DESC, {
    enabled = true,
})
module.title = L.AUCTIONHOUSE_TITLE
module.group = "items"
-- A stack of Linen Cloth's tooltip, for Auction Prices' line: what most of the page is about. A
-- crate is in the item dropdown for Bundle Costs' prices beside each bundle. Only a few lines, so
-- over the options and not in a column beside them (`side = false`).
module.preview = { stage = "itemtooltip", side = false, start = { item = ns.Previews.ITEM.cloth } }
-- No `added`: its parts are older than it.

-- What the files of this folder share: `auction` (AuctionPrices.lua, for Scan.lua) and `crates`
-- (Crates.lua, for BundleCosts.lua and CrateCategory.lua).
module.internal = {}

-- Before 0.9.0, Bundle Costs was Item Tooltips' Waylaid Crate Costs option. It went to the
-- Waylaid Crates module then, which layout 40 below takes from.
ns.Migrate(1, function(db)
    local saved = db.modules or {}
    local old = saved.ItemTooltips
    if not (old and old.crates ~= nil) then
        return
    end
    local crates = saved.WaylaidCrates or {}
    saved.WaylaidCrates = crates
    ns.MoveSettings(old, crates, { costs = "crates" })
    old.crates = nil
end)

-- Layout 40. Item Tooltips stays and only its Auction Prices part leaves, on when Item Tooltips
-- and the part both were, with its settings and the saved prices (`houses`); its Chat Messages
-- is `scanChat` here. Auction Totals was on by default, Quick Post and Recipe Shopping off and on
-- in Developer's Defaults. Waylaid Crates (on by default) opens out into its two dropdowns, each
-- with the choice it had, or Off when the module was off. Quick Post's and Recipe Shopping's
-- settings take a prefix, since their names said nothing outside their own modules.
Store.Move(40, function(root, db)
    Store.MergeParts(root, "AuctionHouse", {
        { old = "ItemTooltips", stays = true, opens = { { part = "auctionPrices", was = "auction" } },
            keys = { "auctionColor", "hideJunk", "scanAge", "scanAgeColor", "scanAgeRedHours", "scanOnOpen",
                "scanInterval", "scanButton", "auctionator", "houses", scanChat = "chat" } },
        { old = "AuctionTotals", part = "auctionTotals" },
        { old = "QuickPost", part = "quickPost", default = false, presets = { developer = true },
            keys = { postPrice = "price" } },
        { old = "RecipeShopping", part = "recipeShopping", default = false, presets = { developer = true },
            keys = { shopVendor = "vendor" } },
        { old = "WaylaidCrates", part = "bundleCosts", opens = {
            { part = "bundleCosts", was = "costs", choice = true, default = "beside" },
            { part = "crateList", was = "list", choice = true, default = "bottom" },
        } },
    }, db)
end)
-- Layout 49: Bundle Costs and Crate List, dropdown parts since layout 40, become checkbox parts
-- with their Position dropdown under each. Off was the part off.
Store.Move(49, function(root)
    Store.ChoiceToCheckbox(root, "AuctionHouse", "bundleCosts", "bundleCostsPosition")
    Store.ChoiceToCheckbox(root, "AuctionHouse", "crateList", "crateListPosition")
end)
-- What each character kept off Quick Post's and Recipe Shopping's lists.
ns.MigrateCharacter(40, function(char)
    Store.MoveCharacterData(char, "QuickPost", "AuctionHouse", { postHidden = "hidden" })
    Store.MoveCharacterData(char, "RecipeShopping", "AuctionHouse", { shopHidden = "hidden" })
end)

for old, new in pairs({ auction = "auctionPrices", auctionColor = "auctionColor", hideJunk = "hideJunk",
    scanAge = "scanAge", scanAgeColor = "scanAgeColor", scanAgeRedHours = "scanAgeRedHours",
    scanOnOpen = "scanOnOpen", scanInterval = "scanInterval", scanButton = "scanButton",
    auctionator = "auctionator", chat = "scanChat" }) do
    Store.OptionMoved("ItemTooltips", old, "AuctionHouse", new)
end
-- 1.10.0's Auction Totals had no options.
Store.ModuleMoved("AuctionTotals", { module = "AuctionHouse", part = "auctionTotals",
    title = "AUCTIONTOTALS_TITLE", description = "AUCTIONTOTALS_DESC" })
Store.ModuleMoved("QuickPost", { module = "AuctionHouse", part = "quickPost",
    title = "QUICKPOST_TITLE", description = "QUICKPOST_DESC", options = { price = "postPrice" } })
Store.ModuleMoved("RecipeShopping", { module = "AuctionHouse", part = "recipeShopping",
    title = "RECIPESHOPPING_TITLE", description = "RECIPESHOPPING_DESC",
    options = { vendor = "shopVendor" } })
Store.ModuleMoved("WaylaidCrates", { module = "AuctionHouse", part = "bundleCosts",
    title = "WAYLAIDCRATES_TITLE", description = "WAYLAIDCRATES_DESC",
    options = { costs = "bundleCosts", list = "crateList" } })

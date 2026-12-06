-- Vendors: what the addon does at a vendor, in parts: Auto Repair, Auto Sell Junk, Auto Restock
-- (ammo and reagents, new in 2.0.0), Bulk Buy (a bigger buying popup), and Wide Vendor Window (20
-- items to a page). Each part is a file in this folder, the older ones written as the module each was.
--
-- Up to 1.10.0 these were four modules: AutoRepair, AutoSellJunk, BulkBuy, and WideVendor. The move
-- below (layout 19) gives each old module's on/off to its part and its settings to this module.
-- Auto Repair's and Auto Sell Junk's Skip Key and Chat Messages had the same keys, so each has its
-- part's name in front now.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Vendors", L.VENDORS_DESC, {
    enabled = true,
})
module.title = L.VENDORS_TITLE
module.group = "items"
-- No `added`: its parts are older than it, and the newest two carry their own marks.

-- Layout 19: the four modules become this one's parts. The module is on when any of them was, and
-- each part is on as its old module was, so nothing the player had off turns on.
Store.Move(19, function(root, db)
    Store.MergeParts(root, "Vendors", {
        { old = "AutoRepair", part = "repair",
            keys = { "funds", "minCost", repairSkipKey = "skipKey", repairChat = "chat" } },
        { old = "AutoSellJunk", part = "sellJunk", default = false, presets = { developer = true },
            keys = { "buybackOnly", sellJunkSkipKey = "skipKey", sellJunkChat = "chat" } },
        { old = "BulkBuy", part = "bulkBuy" },
        { old = "WideVendor", part = "wideWindow", default = false },
    }, db)
end)
Store.ModuleMoved("AutoRepair", { module = "Vendors", part = "repair",
    title = "AUTOREPAIR_TITLE", description = "AUTOREPAIR_DESC",
    options = { funds = "funds", minCost = "minCost", skipKey = "repairSkipKey", chat = "repairChat" } })
Store.ModuleMoved("AutoSellJunk", { module = "Vendors", part = "sellJunk",
    title = "AUTOSELLJUNK_TITLE", description = "AUTOSELLJUNK_DESC",
    options = { buybackOnly = "buybackOnly", skipKey = "sellJunkSkipKey", chat = "sellJunkChat" } })
Store.ModuleMoved("BulkBuy", { module = "Vendors", part = "bulkBuy",
    title = "BULKBUY_TITLE", description = "BULKBUY_DESC" })
Store.ModuleMoved("WideVendor", { module = "Vendors", part = "wideWindow",
    title = "WIDEVENDOR_TITLE", description = "WIDEVENDOR_DESC" })

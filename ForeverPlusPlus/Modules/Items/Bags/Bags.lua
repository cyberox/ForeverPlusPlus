-- Bags: what the addon does with the bags and the items in them, in parts: Bag Slot Counter (free
-- slots on the bag buttons), Auto Open Containers, Easy Delete (DELETE typed for you), Delete Junk
-- for Loot (a button on the loot window), Auto Weapon Buff (a right click puts a stone, oil, or
-- poison on the weapon), and Comprehend Scrolls (a Mage's right click on a scroll). Each part is a
-- file in this folder, written as the module it was; they share nothing but this page.
--
-- Up to 1.10.0 these were six modules, BagSlotCounter, AutoOpen, EasyDelete, JunkDelete,
-- AutoWeaponBuff, and ComprehendScrolls. The move below (layout 36) gives each old module's on/off
-- to its part and its settings to this module.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Bags", L.BAGS_DESC, {
    enabled = true,
})
module.title = L.BAGS_TITLE
module.category = "items"
-- No `added`: its parts are older than it.

-- Layout 36: the six modules become this one's parts. Bag Slot Counter and Comprehend Scrolls were
-- on by default; the rest off, and Easy Delete, Delete Junk for Loot, and Auto Weapon Buff on in
-- Developer's Defaults, as their parts are. Bag Slot Counter and Auto Open Containers both had a
-- `special`, and Auto Open Containers and Delete Junk for Loot a `chat`, so those take their part's
-- name.
Store.Move(36, function(root, db)
    Store.MergeParts(root, "Bags", {
        { old = "BagSlotCounter", part = "bagSlotCounter",
            keys = { "show", "reagent", "size", "position", "color", "lowSlots", "controller",
                "x", "y", "scale", countSpecial = "special" } },
        { old = "AutoOpen", part = "autoOpen", default = false,
            keys = { "freeSlots", "pickLocks", openSpecial = "special", autoOpenChat = "chat" } },
        { old = "EasyDelete", part = "easyDelete", default = false, presets = { developer = true } },
        { old = "JunkDelete", part = "junkDelete", default = false, presets = { developer = true },
            keys = { "common", "confirm", "place", "onButton", junkDeleteChat = "chat" } },
        { old = "AutoWeaponBuff", part = "autoWeaponBuff", default = false, presets = { developer = true },
            keys = { "warnNoFit", "printSteps" } },
        { old = "ComprehendScrolls", part = "comprehendScrolls" },
    }, db)
end)
Store.ModuleMoved("BagSlotCounter", { module = "Bags", part = "bagSlotCounter",
    title = "BAGSLOTCOUNTER_TITLE", description = "BAGSLOTCOUNTER_DESC",
    options = { show = "show", special = "countSpecial", reagent = "reagent", size = "size",
        position = "position", color = "color", lowSlots = "lowSlots", controller = "controller" } })
Store.ModuleMoved("AutoOpen", { module = "Bags", part = "autoOpen",
    title = "AUTOOPEN_TITLE", description = "AUTOOPEN_DESC",
    options = { freeSlots = "freeSlots", special = "openSpecial", pickLocks = "pickLocks",
        chat = "autoOpenChat" } })
Store.ModuleMoved("EasyDelete", { module = "Bags", part = "easyDelete",
    title = "EASYDELETE_TITLE", description = "EASYDELETE_DESC" })
Store.ModuleMoved("JunkDelete", { module = "Bags", part = "junkDelete",
    title = "DELETEJUNK_TITLE", description = "JUNKDELETE_DESC",
    options = { common = "common", confirm = "confirm", place = "place", onButton = "onButton",
        chat = "junkDeleteChat" } })
Store.ModuleMoved("AutoWeaponBuff", { module = "Bags", part = "autoWeaponBuff",
    title = "AUTOWEAPONBUFF_TITLE", description = "AUTOWEAPONBUFF_DESC",
    options = { warnNoFit = "warnNoFit", printSteps = "printSteps" } })
Store.ModuleMoved("ComprehendScrolls", { module = "Bags", part = "comprehendScrolls",
    title = "COMPREHENDSCROLLS_TITLE", description = "COMPREHENDSCROLLS_DESC" })

-- Enchanting: help for enchanters, in parts: Quick Disenchant (one key disenchants the item under
-- the mouse) and Auto Confirm (answers the popups an enchant asks before it goes on). Each part is
-- a file in this folder, written as the module it was. Both are off by default, so the module does
-- nothing until one is ticked.
--
-- Up to 1.10.0 Auto Confirm was a module of its own (AutoConfirm); the move below (layout 24)
-- gives its on/off and settings to its part. Quick Disenchant was never released as a module, so
-- nothing of it moves.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Enchanting", L.ENCHANTING_DESC, {
    enabled = true,
})
module.title = L.ENCHANTING_TITLE
module.category = "professions"
-- No `added`: Auto Confirm is older than it, and Quick Disenchant carries its own mark.

-- Layout 24: Auto Confirm becomes this module's part.
Store.Move(24, function(root, db)
    Store.MergeParts(root, "Enchanting", {
        { old = "AutoConfirm", part = "autoConfirm", default = false,
            keys = { "replace", "bind", "tradeBind", "equipBind" } },
    }, db)
end)
Store.ModuleMoved("AutoConfirm", { module = "Enchanting", part = "autoConfirm",
    title = "AUTOCONFIRM_TITLE", description = "AUTOCONFIRM_DESC",
    options = { replace = "replace", bind = "bind", tradeBind = "tradeBind", equipBind = "equipBind" } })

-- Edit Mode: what Forever++ adds to Blizzard's Edit Mode, in parts: Dim Edit Mode Boxes, Shared
-- Edit Mode Layout, and Movable Framerate. Each part is a file in this folder, written as the
-- module it was. The frames of ours that Edit Mode moves are Lib/EditMode.lua's work, not this
-- module's: they're there whether it's on or off.
--
-- Up to 1.10.0 two of these were modules, EditModeGlow (Edit Mode Glow, titled Dim Edit Mode
-- Boxes in 2.0.0) and MovableFramerate. The move below (layout 32) gives each old module's on/off
-- to its part and its settings to this module. Shared Edit Mode Layout is new in 2.0.0 and was
-- never a module in a release, so nothing moves for it.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("EditMode", L.EDITMODE_DESC, {
    enabled = true,
})
module.title = L.EDITMODE_TITLE
module.category = "interface"
-- No `added`: its parts are older than it.

-- Layout 32: the two modules become this one's parts, both off by default as they were.
-- Developer's Defaults never turned either on; it only set the boxes' opacity, as the part's
-- preset still does.
Store.Move(32, function(root, db)
    Store.MergeParts(root, "EditMode", {
        { old = "EditModeGlow", part = "dimBoxes", default = false, keys = { "opacity", "panel" } },
        { old = "MovableFramerate", part = "framerate", default = false,
            keys = { "moved", "x", "y", "scale" } },
    }, db)
end)
Store.ModuleMoved("EditModeGlow", { module = "EditMode", part = "dimBoxes",
    title = "DIMEDITMODE_TITLE", description = "EDITMODEGLOW_DESC",
    options = { opacity = "opacity", panel = "panel" } })
-- Its Scale was Edit Mode's slider only up to 1.10.0; Outline and Smooth Text are 2.0.0's.
Store.ModuleMoved("MovableFramerate", { module = "EditMode", part = "framerate",
    title = "MOVABLEFRAMERATE_TITLE", description = "MOVABLEFRAMERATE_DESC" })

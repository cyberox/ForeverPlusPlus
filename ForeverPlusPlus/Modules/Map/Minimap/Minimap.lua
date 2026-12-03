-- Minimap: changes to Blizzard's minimap, in parts: Square Minimap and Hide Minimap Buttons. Each
-- part is a file in this folder, written as the module it was. Both are off by default, so the
-- module does nothing until one is ticked.
--
-- Up to 1.10.0 these were two modules, SquareMinimap and HideMinimapButtons. The move below
-- (layout 21) gives each old module's on/off to its part and its settings and data to this module.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Minimap", L.MINIMAP_DESC, {
    enabled = true,
})
module.title = L.MINIMAP_TITLE
module.category = "map"
-- No `added`: its parts are older than it.

-- Layout 21: the two modules become this one's parts. `sun` is where the player dragged the day
-- and night indicator on the square map.
Store.Move(21, function(root, db)
    Store.MergeParts(root, "Minimap", {
        { old = "SquareMinimap", part = "square", default = false, presets = { developer = true },
            keys = { "border", "borderScale", "gap", "headerScale", "sunKey", "mail", "sun" } },
        { old = "HideMinimapButtons", part = "hideButtons", default = false, presets = { developer = true },
            keys = { "blizzard", "own" } },
    }, db)
end)
Store.ModuleMoved("SquareMinimap", { module = "Minimap", part = "square",
    title = "SQUAREMINIMAP_TITLE", description = "SQUAREMINIMAP_DESC",
    options = { border = "border", borderScale = "borderScale", gap = "gap", sunKey = "sunKey", mail = "mail" } })
Store.ModuleMoved("HideMinimapButtons", { module = "Minimap", part = "hideButtons",
    title = "HIDEMINIMAPBUTTONS_TITLE", description = "HIDEMINIMAPBUTTONS_DESC",
    options = { blizzard = "blizzard", own = "own" } })

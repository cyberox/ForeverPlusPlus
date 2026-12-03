-- Action Bars: what Forever++ adds to Blizzard's action buttons, in parts: Spell Ranks, Action Bar
-- Colors, Keybind Text, and Cooldown Numbers. Each part is a file in this folder, written as the
-- module it was, and each draws on the buttons through Lib/ActionButtons.lua, so none knows of
-- another.
--
-- Up to 1.10.0 three of these were modules, SpellRanks, ActionBarColors, and ShortKeybinds
-- (Short Keybinds, which became Keybind Text in 2.0.0). The move below (layout 31) gives each old
-- module's on/off to its part and its settings to this module. Cooldown Numbers is new in 2.0.0
-- and was never a module in a release, so nothing moves for it.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("ActionBars", L.ACTIONBARS_DESC, {
    enabled = true,
})
module.title = L.CATEGORY_ACTIONBARS -- the game's own name for them, as its group on the Modules page
module.category = "actionbars"
-- No `added`: its parts are older than it.

-- Layout 31: the three modules become this one's parts. Action Bar Colors and Short Keybinds were
-- off by default and on in Developer's Defaults, as their parts are. Spell Ranks' Badge Size was
-- `size`, and its Chat Messages `chat`.
Store.Move(31, function(root, db)
    Store.MergeParts(root, "ActionBars", {
        { old = "SpellRanks", part = "spellRanks",
            keys = { "style", "corner", "padding", "tooltip", "replace", rankSize = "size",
                spellRanksChat = "chat" } },
        { old = "ActionBarColors", part = "colors", default = false, presets = { developer = true },
            keys = { "range", "resource" } },
        { old = "ShortKeybinds", part = "keybindText", default = false, presets = { developer = true },
            keys = { "short" } },
    }, db)
end)
Store.ModuleMoved("SpellRanks", { module = "ActionBars", part = "spellRanks",
    title = "SPELLRANKS_TITLE", description = "SPELLRANKS_DESC",
    options = { style = "style", corner = "corner", size = "rankSize", padding = "padding",
        tooltip = "tooltip", replace = "replace", chat = "spellRanksChat" } })
Store.ModuleMoved("ActionBarColors", { module = "ActionBars", part = "colors",
    title = "ACTIONBARCOLORS_TITLE", description = "ACTIONBARCOLORS_DESC",
    options = { range = "range", resource = "resource" } })
-- 1.10.0's Short Keybinds had no options: Short Keybinds the option, the size, and the look are
-- 2.0.0's.
Store.ModuleMoved("ShortKeybinds", { module = "ActionBars", part = "keybindText",
    title = "KEYBINDTEXT_TITLE", description = "KEYBINDTEXT_DESC" })

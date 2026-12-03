-- Windows: what Forever++ adds to Blizzard's own windows, in parts: Movable Windows (drag and
-- resize them), AddOns List (a plainer list, and AddOn sets), Local Time in Calendar (the
-- calendar's times in the player's own), and Macro Icon Search (a search box in the macro icon
-- picker). Each part is a file in this folder, written as the module it was.
--
-- Up to 1.10.0 these were four modules, MovableWindows, AddOnsList, LocalTime, and
-- MacroIconSearch. The move below (layout 33) gives each old module's on/off to its part and its
-- settings and data to this module, each profile's window places and sizes among them.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Windows", L.WINDOWS_DESC, {
    enabled = true,
})
module.title = L.WINDOWS_TITLE
module.category = "interface"
-- No `added`: its parts are older than it.

-- Layout 33: the four modules become this one's parts. Movable Windows was off by default and on
-- in Developer's Defaults, as its part is; the other three were on. AddOns List's Chat Messages
-- was `chat`. Local Time's one option is the game's own setting, so nothing of it was saved.
Store.Move(33, function(root, db)
    Store.MergeParts(root, "Windows", {
        { old = "MovableWindows", part = "movableWindows", default = false, presets = { developer = true },
            keys = { "moveKey", "area", "remember", "resetKey", "resetClick", "scaleKey", "positions",
                "scales" } },
        { old = "AddOnsList", part = "addonsList",
            keys = { "enabledFirst", "ungroup", "notes", "showSets", "sets", addonsListChat = "chat" } },
        { old = "LocalTime", part = "localCalendar" },
        { old = "MacroIconSearch", part = "macroIconSearch" },
    }, db)
end)
Store.ModuleMoved("MovableWindows", { module = "Windows", part = "movableWindows",
    title = "MOVABLEWINDOWS_TITLE", description = "MOVABLEWINDOWS_DESC",
    options = { moveKey = "moveKey", area = "area", remember = "remember", resetKey = "resetKey",
        resetClick = "resetClick", scaleKey = "scaleKey" } })
Store.ModuleMoved("AddOnsList", { module = "Windows", part = "addonsList",
    title = "ADDONSLIST_TITLE", description = "ADDONSLIST_DESC",
    options = { enabledFirst = "enabledFirst", ungroup = "ungroup", notes = "notes",
        showSets = "showSets", chat = "addonsListChat" } })
Store.ModuleMoved("LocalTime", { module = "Windows", part = "localCalendar",
    title = "LOCALCALENDAR_TITLE", description = "LOCALTIME_DESC", options = { localTime = "localTime" } })
Store.ModuleMoved("MacroIconSearch", { module = "Windows", part = "macroIconSearch",
    title = "MACROICONSEARCH_TITLE", description = "MACROICONSEARCH_DESC", options = {} })

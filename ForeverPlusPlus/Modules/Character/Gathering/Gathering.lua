-- Gathering: help for herbs, ore, skins, and locks, in parts: Keep Tracking On (Find Minerals and
-- Find Herbs kept on, and swapped) and Gathering Skill Tooltips (the skill a node or lock needs,
-- in its tooltip). Each part is a file in this folder, written as the module it was. Gathering
-- Map, with its own data and pages, stays a module of its own.
--
-- Up to 1.10.0 these were two modules, GatheringTracking and ProfessionTooltips. The move below
-- (layout 25) gives each old module's on/off to its part and its settings and data to this module.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Gathering", L.GATHERING_DESC, {
    enabled = true,
})
module.title = L.GATHERING_TITLE
module.category = "professions"
-- No `added`: its parts are older than it.

-- Layout 25: the two modules become this one's parts. `saved` holds the player's own sound
-- effects setting while a swap has it off, so it goes along for the part to put back.
Store.Move(25, function(root, db)
    Store.MergeParts(root, "Gathering", {
        { old = "GatheringTracking", part = "keepTracking",
            keys = { "track", "treasure", "reapply", "swap", "swapEvery", "muteSwap", "announce", "chat", "saved" } },
        { old = "ProfessionTooltips", part = "skillTooltips",
            keys = { "show", "herbalism", "mining", "skinning", "lockpicking", "blacksmithing", "items" } },
    }, db)
end)
Store.ModuleMoved("GatheringTracking", { module = "Gathering", part = "keepTracking",
    title = "KEEPTRACKING_TITLE", description = "GATHERINGTRACKING_DESC",
    options = { track = "track", treasure = "treasure", reapply = "reapply", swap = "swap",
        swapEvery = "swapEvery", muteSwap = "muteSwap", announce = "announce", chat = "chat" } })
Store.ModuleMoved("ProfessionTooltips", { module = "Gathering", part = "skillTooltips",
    title = "PROFTOOLTIPS_TITLE", description = "PROFTOOLTIPS_DESC",
    options = { show = "show", herbalism = "herbalism", mining = "mining", skinning = "skinning",
        lockpicking = "lockpicking", blacksmithing = "blacksmithing", items = "items" } })

-- Quest Details: what a quest's name, details, and rewards show, in parts: Forever Quest Icons (an
-- icon after the name of a quest new to Forever), Quest Levels (the level before a name), Gray
-- Quest Icons (a gray ? for a quest taken but not finished), Best Quest Reward (a coin on the
-- reward worth most), Quest Reputation (the reputation a quest gives), and Quest Item Sparkles
-- (the sparkle on quest items in the world). Each part is a file in this folder, written as the
-- module it was; they share nothing but this page.
--
-- Up to 1.10.0 five of these were modules, ForeverQuestIcons, QuestLevels, BestQuestReward,
-- QuestReputation, and QuestItemSparkles; Gray Quest Icons is new in 2.0.0. Two moves bring them
-- here. Layout 18 made Quest Levels a part of ForeverQuestIcons, then titled Quest Names, a module
-- of parts that was never released. Layout 37 opens that out: its three parts become parts of
-- this module beside the other three, each on when Quest Names and that part of it both were.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("QuestDetails", L.QUESTDETAILS_DESC, {
    enabled = true,
})
module.title = L.QUESTDETAILS_TITLE
module.group = "quests"
-- No `added`: its parts are older than it.

-- Layout 18: Forever Quest Icons and Quest Levels become parts of ForeverQuestIcons, which is on
-- when either was. Both had a `color`, a dropdown in Forever Quest Icons and a checkbox in Quest
-- Levels, so Quest Levels' is `levelColor`. That module is gone now, so each value is written
-- whatever it is, for layout 37 to read.
Store.Move(18, function(root, db)
    local icons = Store.Was(root, "ForeverQuestIcons", "enabled", true, { off = false })
    local levels = Store.Was(root, "QuestLevels", "enabled", true, { off = false })
    local on = icons or levels
    Store.Put(root, "ForeverQuestIcons", "enabled", on and true or false)
    if on then
        Store.Put(root, "ForeverQuestIcons", "foreverIcons", icons and true or false)
        Store.Put(root, "ForeverQuestIcons", "questLevels", levels and true or false)
    end
    -- Its entry in a table kept by module name goes to its own part, for layout 37 to take along.
    Store.Rekey(root, "QuestLevels", "ForeverQuestIcons:questLevels")
    Store.MoveModule(root, "QuestLevels", "ForeverQuestIcons", { levelColor = "color" }, db)
end)

-- Layout 37: Quest Names opens out, and the three other modules become parts. Forever Quest Icons,
-- Quest Levels, and Best Quest Reward were on by default; Gray Quest Icons, Quest Reputation, and
-- Quest Item Sparkles off, the last two on in Developer's Defaults, as their parts are. Forever
-- Quest Icons and Quest Reputation both had an `icon`, so those take their part's name. What Quest
-- Item Sparkles kept of the player's own setting (`saved`) goes along.
Store.Move(37, function(root, db)
    Store.MergeParts(root, "QuestDetails", {
        { old = "ForeverQuestIcons", part = "foreverIcons",
            opens = {
                { part = "foreverIcons" },
                { part = "questLevels" },
                { part = "grayIcons", default = false },
            },
            keys = { "log", "tracker", "givers", "details", "color", "logSize", "trackerSize",
                "giversSize", "detailsSize", "levelColor", foreverIcon = "icon" } },
        { old = "BestQuestReward", part = "bestQuestReward", keys = { "corner" } },
        { old = "QuestReputation", part = "questReputation", default = false, presets = { developer = true },
            keys = { "show", reputationIcon = "icon" } },
        { old = "QuestItemSparkles", part = "questItemSparkles", default = false,
            presets = { developer = true }, keys = { "saved" } },
    }, db)
end)
Store.ModuleMoved("ForeverQuestIcons", { module = "QuestDetails", part = "foreverIcons",
    title = "FOREVERQUESTICONS_TITLE", description = "FOREVERQUESTICONS_DESC",
    options = { log = "log", tracker = "tracker", givers = "givers", details = "details",
        icon = "foreverIcon", color = "color", logSize = "logSize", trackerSize = "trackerSize",
        giversSize = "giversSize", detailsSize = "detailsSize" } })
Store.ModuleMoved("QuestLevels", { module = "QuestDetails", part = "questLevels",
    title = "QUESTLEVELS_TITLE", description = "QUESTLEVELS_DESC", options = { color = "levelColor" } })
Store.ModuleMoved("BestQuestReward", { module = "QuestDetails", part = "bestQuestReward",
    title = "BESTQUESTREWARD_TITLE", description = "BESTQUESTREWARD_DESC",
    options = { corner = "corner" } })
Store.ModuleMoved("QuestReputation", { module = "QuestDetails", part = "questReputation",
    title = "QUESTREPUTATION_TITLE", description = "QUESTREPUTATION_DESC",
    options = { show = "show", icon = "reputationIcon" } })
-- 1.10.0's Quest Item Sparkles had no options.
Store.ModuleMoved("QuestItemSparkles", { module = "QuestDetails", part = "questItemSparkles",
    title = "QUESTITEMSPARKLES_TITLE", description = "QUESTITEMSPARKLES_DESC" })

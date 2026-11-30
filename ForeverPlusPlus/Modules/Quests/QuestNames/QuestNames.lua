-- Quest Names: what quest titles and quest givers' lists show, in parts: Forever Quest Icons (an
-- icon after the name of a quest new to Forever), Quest Levels (the level before a name), and Gray
-- Quest Icons (a gray ? for a quest taken but not finished). Each part is a file in this folder.
--
-- Up to 1.10.0 Forever Quest Icons (this module's internal name, ForeverQuestIcons, kept so its
-- settings stay put) and Quest Levels were modules of their own; Gray Quest Icons was new in 1.11.0
-- and never released alone. The move below (layout 18) gives each old module's on/off to its part.
-- Both had a `color`, a dropdown in Forever Quest Icons and a checkbox in Quest Levels, so Quest
-- Levels' is `levelColor` here.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("ForeverQuestIcons", L.QUESTNAMES_DESC, {
    enabled = true,
})
module.title = L.QUESTNAMES_TITLE
module.category = "quests"
-- No `added`: Forever Quest Icons, the oldest, came before modules were marked new.

-- Layout 18: the two modules become this one's parts. The module is on when either was, and each
-- part is on as its old module was, so nothing the player had off turns on.
Store.Move(18, function(root, db)
    local icons = Store.Was(root, "ForeverQuestIcons", "enabled", true, { off = false })
    local levels = Store.Was(root, "QuestLevels", "enabled", true, { off = false })
    local on = icons or levels
    Store.Put(root, "ForeverQuestIcons", "enabled", on and true or false)
    if on then
        Store.Put(root, "ForeverQuestIcons", "foreverIcons", icons and true or false)
        Store.Put(root, "ForeverQuestIcons", "questLevels", levels and true or false)
    end
    Store.MoveModule(root, "QuestLevels", "ForeverQuestIcons", { levelColor = "color" }, db)
end)
Store.ModuleMoved("QuestLevels", { module = "ForeverQuestIcons", part = "questLevels",
    title = "QUESTLEVELS_TITLE", description = "QUESTLEVELS_DESC", options = { color = "levelColor" } })

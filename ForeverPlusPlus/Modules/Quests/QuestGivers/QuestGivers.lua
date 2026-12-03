-- Quest Givers: talking to NPCs, in parts: Auto Quest (accepts and turns in quests) and Auto
-- Gossip (picks an NPC's only option). Each part is a file in this folder, written as the module
-- it was. Both are off by default, so the module does nothing until one is ticked.
--
-- Up to 1.10.0 these were two modules, AutoQuest and AutoGossip. The move below (layout 22) gives
-- each old module's on/off to its part and its settings to this module.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("QuestGivers", L.QUESTGIVERS_DESC, {
    enabled = true,
})
module.title = L.QUESTGIVERS_TITLE
module.category = "quests"
-- No `added`: its parts are older than it.

-- Layout 22: the two modules become this one's parts.
Store.Move(22, function(root, db)
    Store.MergeParts(root, "QuestGivers", {
        { old = "AutoQuest", part = "autoQuest", default = false, presets = { developer = true },
            keys = { "accept", "repeatable", "trivial", "shared", "turnIn", "leavePaid", "pauseKey" } },
        { old = "AutoGossip", part = "autoGossip", default = false, presets = { developer = true },
            keys = { "banker", "vendor", "trainer", "taxi", "stable", "other", "skipKey", "printOptions" } },
    }, db)
end)
Store.ModuleMoved("AutoQuest", { module = "QuestGivers", part = "autoQuest",
    title = "AUTOQUEST_TITLE", description = "AUTOQUEST_DESC",
    options = { accept = "accept", repeatable = "repeatable", trivial = "trivial", shared = "shared",
        turnIn = "turnIn", leavePaid = "leavePaid", pauseKey = "pauseKey" } })
Store.ModuleMoved("AutoGossip", { module = "QuestGivers", part = "autoGossip",
    title = "AUTOGOSSIP_TITLE", description = "AUTOGOSSIP_DESC",
    options = { banker = "banker", vendor = "vendor", trainer = "trainer", taxi = "taxi", stable = "stable",
        other = "other", skipKey = "skipKey", printOptions = "printOptions" } })

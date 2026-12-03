-- Trainers: what the addon does about trainers, in parts: Trainer Spells (the class spells a
-- trainer teaches, in a panel beside the spellbook) and Train All (a button in the trainer window).
-- Each part is a file in this folder, written as the module it was; Trainer Spells has its panel
-- in a second file. Both are off by default, so the module does nothing until one is ticked.
--
-- Up to 1.10.0 Train All was a module of its own (TrainAll); the move below (layout 23) gives its
-- on/off to its part. Trainer Spells was never released as a module, so nothing of it moves.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Trainers", L.TRAINERS_DESC, {
    enabled = true,
})
module.title = L.TRAINERS_TITLE
module.category = "character"
-- No `added`: Train All is older than it, and Trainer Spells carries its own mark.

-- Layout 23: Train All becomes this module's part.
Store.Move(23, function(root, db)
    Store.MergeParts(root, "Trainers", {
        { old = "TrainAll", part = "trainAll", default = false },
    }, db)
end)
Store.ModuleMoved("TrainAll", { module = "Trainers", part = "trainAll",
    title = "TRAINALL_TITLE", description = "TRAINALL_DESC" })

-- Gear Warnings: a word before worn gear lets the player down, in parts: Durability Warning (gear
-- about to break), Low Ammo Warning (ammo about to run out), and Low Reagents Warning (a spell's
-- reagent about to run out). Each part is a file in this folder, written as the module it was, and
-- says its warning the same ways: a chat line, the game's red line on screen, and a sound.
--
-- Up to 1.10.0 Durability Warning was a module of its own, DurabilityWarning. The move below
-- (layout 26) gives its on/off to its part and its settings to this module. Low Ammo Warning and
-- Low Reagents Warning are new in 2.0.0, so they have nothing to move.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("GearWarnings", L.GEARWARNINGS_DESC, {
    enabled = true,
})
module.title = L.GEARWARNINGS_TITLE
module.group = "character"
-- No `added`: its first part is older than it.

-- Layout 26: Durability Warning becomes this module's part. Its settings that Low Ammo Warning
-- has too take the part's name.
Store.Move(26, function(root, db)
    Store.MergeParts(root, "GearWarnings", {
        { old = "DurabilityWarning", part = "durability",
            keys = { "broken", durabilityThreshold = "threshold", durabilityAlert = "alert",
                durabilitySound = "sound", durabilityChat = "chat" } },
    }, db)
end)
Store.ModuleMoved("DurabilityWarning", { module = "GearWarnings", part = "durability",
    title = "DURABILITYWARNING_TITLE", description = "DURABILITYWARNING_DESC",
    options = { threshold = "durabilityThreshold", broken = "broken", alert = "durabilityAlert",
        sound = "durabilitySound", chat = "durabilityChat" } })

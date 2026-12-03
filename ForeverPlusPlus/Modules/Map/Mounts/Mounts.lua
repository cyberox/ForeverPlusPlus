-- Mounts: getting on and off a mount, in parts: Auto Dismount (off the mount, or standing up, when
-- something fails for it) and Mount Speed Gear (the gear that makes the mount faster, put on while
-- mounted). Each part is a file in this folder, written as the module it was.
--
-- Up to 1.10.0 these were two modules, AutoDismount and MountGear. The move below (layout 20)
-- gives each old module's on/off to its part and its settings and data to this module.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Mounts", L.MOUNTS_DESC, {
    enabled = true,
})
module.title = L.MOUNTS_TITLE
module.category = "map"
-- No `added`: Auto Dismount is older than it, and Mount Speed Gear carries its own mark.

-- Layout 20: the two modules become this one's parts. `saved` holds the player's own values of the
-- CVars Auto Dismount turns on, so it goes along for the part to put back.
Store.Move(20, function(root, db)
    Store.MergeParts(root, "Mounts", {
        { old = "AutoDismount", part = "autoDismount", keys = { "dismount", "stand", "unshift", "saved" } },
        { old = "MountGear", part = "mountGear", default = false,
            keys = { "trinket", "trinketSlot", "trinketNoUse", "gloves", "boots", "instances", "chat" } },
    }, db)
end)
-- What Mount Speed Gear put on is each character's own.
ns.MigrateCharacter(20, function(char)
    Store.MoveCharacterData(char, "MountGear", "Mounts", { "worn" })
end)
Store.ModuleMoved("AutoDismount", { module = "Mounts", part = "autoDismount",
    title = "AUTODISMOUNT_TITLE", description = "AUTODISMOUNT_DESC",
    options = { dismount = "dismount", stand = "stand", unshift = "unshift" } })
Store.ModuleMoved("MountGear", { module = "Mounts", part = "mountGear",
    title = "MOUNTGEAR_TITLE", description = "MOUNTGEAR_DESC",
    options = { trinket = "trinket", trinketSlot = "trinketSlot", trinketNoUse = "trinketNoUse",
        gloves = "gloves", boots = "boots", instances = "instances", chat = "chat" } })

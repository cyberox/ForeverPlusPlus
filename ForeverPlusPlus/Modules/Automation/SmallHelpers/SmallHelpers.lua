-- Small Helpers: small things the addon does by itself, each too small for a module of its own,
-- in parts: Auto Stow (weapons put away), Auto Release (in battlegrounds), Skip Cinematics, Auto
-- Summon Companion, Talent Gear Sets, and Follow Sound Device. Each part is a file in this folder, written as the
-- module it was; they share nothing but this page.
--
-- Up to 1.10.0 four of these were modules, AutoStow, AutoRelease, SkipCinematics, and
-- KeepAudioSynced (Keep Audio Synced, titled Follow Sound Device in 2.0.0). The move below (layout
-- 34) gives each old module's on/off to its part and its settings and data to this module. Auto
-- Summon Companion and Talent Gear Sets are new in 2.0.0 and were never modules in a release, so
-- nothing moves for them.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("SmallHelpers", L.SMALLHELPERS_DESC, {
    enabled = true,
})
module.title = L.SMALLHELPERS_TITLE
module.group = "system"
-- No `added`: its parts are older than it.

-- Layout 34: the four modules become this one's parts. Auto Stow and Keep Audio Synced were on by
-- default; Auto Release and Skip Cinematics off, and on in Developer's Defaults, as their parts
-- are. Auto Stow and Auto Release both had a `delay`, and Auto Release and Skip Cinematics a
-- `chat`, so those take their part's name. What Skip Cinematics has seen goes along.
Store.Move(34, function(root, db)
    Store.MergeParts(root, "SmallHelpers", {
        { old = "AutoStow", part = "autoStow",
            keys = { "outsideOnly", "logSheath", stowDelay = "delay" } },
        { old = "AutoRelease", part = "autoRelease", default = false, presets = { developer = true },
            keys = { "skipKey", releaseDelay = "delay", autoReleaseChat = "chat" } },
        { old = "SkipCinematics", part = "skipCinematics", default = false, presets = { developer = true },
            keys = { "skip", "watchKey", "noAsk", "printKeys", "seen", skipCinematicsChat = "chat" } },
        { old = "KeepAudioSynced", part = "followSoundDevice" },
    }, db)
end)
Store.ModuleMoved("AutoStow", { module = "SmallHelpers", part = "autoStow",
    title = "AUTOSTOW_TITLE", description = "AUTOSTOW_DESC",
    options = { delay = "stowDelay", outsideOnly = "outsideOnly", logSheath = "logSheath" } })
Store.ModuleMoved("AutoRelease", { module = "SmallHelpers", part = "autoRelease",
    title = "AUTORELEASE_TITLE", description = "AUTORELEASE_DESC",
    options = { delay = "releaseDelay", skipKey = "skipKey", chat = "autoReleaseChat" } })
Store.ModuleMoved("SkipCinematics", { module = "SmallHelpers", part = "skipCinematics",
    title = "SKIPCINEMATICS_TITLE", description = "SKIPCINEMATICS_DESC",
    options = { skip = "skip", watchKey = "watchKey", noAsk = "noAsk", chat = "skipCinematicsChat",
        printKeys = "printKeys" } })
-- 1.10.0's Keep Audio Synced had no options.
Store.ModuleMoved("KeepAudioSynced", { module = "SmallHelpers", part = "followSoundDevice",
    title = "FOLLOWSOUNDDEVICE_TITLE", description = "KEEPAUDIOSYNCED_DESC" })

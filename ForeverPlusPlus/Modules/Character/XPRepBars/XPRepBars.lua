-- XP and Reputation Bars: the numbers on Blizzard's two status bars, in parts: XP Bar Text and
-- Reputation Bar Text. Each part is a file in this folder, written as the module it was, with its
-- own text and bar options, since a player may want one bar's numbers always and the other's only
-- under the mouse.
--
-- Up to 1.10.0 these were two modules, XPBarText and RepBarText. The move below (layout 30) gives
-- each old module's on/off to its part and its settings to this module. Seven of their settings
-- had the same name in both, so those take their part's (`xpAlways`, `repAlways`, ...).
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("XPRepBars", L.XPREPBARS_DESC, {
    enabled = true,
})
module.title = L.XPREPBARS_TITLE
module.category = "character"
-- No `added`: its parts are older than it.

-- Layout 30: the two modules become this one's parts. Developer's Defaults had XP per Hour and
-- Solid Bar on for XP Bar Text, and Solid Bar for Reputation Bar Text; the parts' presets say the
-- same under the new names, so only what the player chose is saved.
Store.Move(30, function(root, db)
    Store.MergeParts(root, "XPRepBars", {
        { old = "XPBarText", part = "xpText",
            keys = { "rested", "quests", "questColor", "questBar", xpAlways = "always",
                xpPercent = "percent", xpRate = "rate", xpTooltip = "tooltip", xpSolid = "solid",
                xpOutline = "outline", xpSmooth = "smooth" } },
        { old = "RepBarText", part = "repText",
            keys = { "standing", "autoWatch", repAlways = "always", repPercent = "percent",
                repRate = "rate", repTooltip = "tooltip", repSolid = "solid", repOutline = "outline",
                repSmooth = "smooth" } },
    }, db)
end)
-- Outline and Smooth Text are new in 2.0.0, so the old names never had them.
Store.ModuleMoved("XPBarText", { module = "XPRepBars", part = "xpText",
    title = "XPBARTEXT_TITLE", description = "XPBARTEXT_DESC",
    options = { always = "xpAlways", percent = "xpPercent", rested = "rested", quests = "quests",
        questColor = "questColor", rate = "xpRate", questBar = "questBar", tooltip = "xpTooltip",
        solid = "xpSolid" } })
Store.ModuleMoved("RepBarText", { module = "XPRepBars", part = "repText",
    title = "REPBARTEXT_TITLE", description = "REPBARTEXT_DESC",
    options = { always = "repAlways", percent = "repPercent", standing = "standing", rate = "repRate",
        tooltip = "repTooltip", autoWatch = "autoWatch", solid = "repSolid" } })

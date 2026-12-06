-- Hide and Fade: what's taken off the screen, in parts: Hide Bag and Menu Bars, Hide Stance Bar,
-- Hide Unit Frames, Hide Damage Meter, Hide Swing Timer, Hide Zone Text, Hide Error Messages, Hide
-- Beta Feedback, Layout Visibility (what shows in each Edit Mode layout), and Fade Action Bars.
-- Each part is a file in this folder, written as the module it was. They share this page, and
-- Layout Visibility sets two of the others: Hide Bag and Menu Bars and Hide Unit Frames, by their
-- options, which as parts of one module it may. Layout Visibility and Fade Action Bars fade the
-- action bars through one fader, BarFader.lua, which isn't a part.
--
-- Up to 1.10.0 seven of these were modules: HideMenuBars, HideStanceBar, HideUnitFrames,
-- HideDamageMeter, HideZoneText, HideErrors, and HideBetaFeedback. Hide Swing Timer and Layout
-- Visibility are new in 2.0.0 and were never modules in a release, so nothing moves for them.
-- The move below (layout 42) gives each old module's on/off to its part and its settings to this
-- module.
local _, ns = ...

local ipairs = ipairs

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("HideAndFade", L.HIDEANDFADE_DESC, {
    enabled = true,
})
module.title = L.HIDEANDFADE_TITLE
module.group = "interface"
-- No `added`: its parts are older than it.

-- The page's preview: the sketch of the screen (Lib/PreviewScreen.lua), each frame on it hidden or
-- faded as the parts would the real one. A part draws its frames on it through its painter in
-- `internal.sketch`, by its key (`draw(stage, on)`, on while the part is), with the code that
-- decides for the real frame. Hide Unit Frames also has the unit frames under its band.
-- On this page only: on Edit Mode's, the sketch is the screen in Edit Mode, where every frame shows.
module.internal = { sketch = {} }
module.preview = {
    stage = "screen",
    situations = { "mouseover", "combat" },
    paint = function(stage, on)
        if stage.page ~= module then
            return
        end
        for _, part in ipairs(module.parts or {}) do
            local draw = module.internal.sketch[part.key]
            if draw then
                draw(stage, on and ns.PartOn(module, part.key))
            end
        end
    end,
}

-- A notice parts share, once: shown while the controller interface is on and any of them is.
local function shared(notice, ...)
    local keys = { ... }
    local controller = notice.shown
    notice.shown = function()
        if not controller() then
            return false
        end
        for _, key in ipairs(keys) do
            if ns.PartOn(module, key) then
                return true
            end
        end
        return false
    end
    return notice
end
module.notice = {
    -- Blizzard hides the bag bar, the micro menu, the stance bar, and the action bars itself then.
    shared(ns.Gamepad.HidesNotice(), "menuBars", "stanceBar", "fadeActionBars"),
    -- The unit frames and the damage meter come back for the mouse, which isn't there then.
    shared(ns.Gamepad.LimitedNotice(), "unitFrames", "damageMeter"),
}

-- Layout 42: the seven modules become this one's parts, all off by default as they were, Hide
-- Damage Meter and Hide Beta Feedback on in Developer's Defaults, as their parts are. Their
-- settings had plain names several of them shared (`mouseover`, `combat`, `player`), so each takes
-- its part's.
Store.Move(42, function(root, db)
    Store.MergeParts(root, "HideAndFade", {
        { old = "HideMenuBars", part = "menuBars", default = false,
            keys = { menuBags = "bags", menuMicro = "micro", menuMouseover = "mouseover" } },
        { old = "HideStanceBar", part = "stanceBar", default = false,
            keys = { stanceMouseover = "mouseover" } },
        { old = "HideUnitFrames", part = "unitFrames", default = false,
            keys = { unitPlayer = "player", unitTarget = "target", unitCombat = "combat", unitHurt = "hurt",
                unitPower = "power", unitAlpha = "alpha" } },
        { old = "HideDamageMeter", part = "damageMeter", default = false, presets = { developer = true },
            keys = { meterCombat = "combat" } },
        { old = "HideZoneText", part = "zoneText", default = false,
            keys = { textZone = "zone", textSubzone = "subzone", textPvp = "pvp" } },
        { old = "HideErrors", part = "errorMessages", default = false, keys = { errorsHide = "hide" } },
        { old = "HideBetaFeedback", part = "betaFeedback", default = false, presets = { developer = true },
            keys = { betaTooltip = "tooltip", betaButton = "button", betaQuest = "quest" } },
    }, db)
end)
Store.ModuleMoved("HideMenuBars", { module = "HideAndFade", part = "menuBars",
    title = "HIDEMENUBARS_TITLE", description = "HIDEMENUBARS_DESC",
    options = { bags = "menuBags", micro = "menuMicro", mouseover = "menuMouseover" } })
Store.ModuleMoved("HideStanceBar", { module = "HideAndFade", part = "stanceBar",
    title = "HIDESTANCEBAR_TITLE", description = "HIDESTANCEBAR_DESC",
    options = { mouseover = "stanceMouseover" } })
-- 1.10.0's Hide Player and Target Frames had no Show When Not Full (`power`).
Store.ModuleMoved("HideUnitFrames", { module = "HideAndFade", part = "unitFrames",
    title = "HIDEFRAMES_TITLE", description = "HIDEUNITFRAMES_DESC",
    options = { player = "unitPlayer", target = "unitTarget", combat = "unitCombat", hurt = "unitHurt",
        alpha = "unitAlpha" } })
Store.ModuleMoved("HideDamageMeter", { module = "HideAndFade", part = "damageMeter",
    title = "HIDEDAMAGEMETER_TITLE", description = "HIDEDAMAGEMETER_DESC",
    options = { combat = "meterCombat" } })
Store.ModuleMoved("HideZoneText", { module = "HideAndFade", part = "zoneText",
    title = "HIDEZONETEXT_TITLE", description = "HIDEZONETEXT_DESC",
    options = { zone = "textZone", subzone = "textSubzone", pvp = "textPvp" } })
Store.ModuleMoved("HideErrors", { module = "HideAndFade", part = "errorMessages",
    title = "HIDEERRORS_TITLE", description = "HIDEERRORS_DESC", options = { hide = "errorsHide" } })
Store.ModuleMoved("HideBetaFeedback", { module = "HideAndFade", part = "betaFeedback",
    title = "HIDEBETAFEEDBACK_TITLE", description = "HIDEBETAFEEDBACK_DESC",
    options = { tooltip = "betaTooltip", button = "betaButton", quest = "betaQuest" } })

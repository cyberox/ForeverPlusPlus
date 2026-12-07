-- Hide and Fade's Fade Action Bars: Blizzard's action bars and the pet bar faded out until they're
-- wanted, each bar by its own checkbox: while the mouse is over it (or, with Show All Together, over
-- any of them), all through a fight, and while there's a target, each as its option says, fading
-- again a moment after the last of those ends.
-- Faded Opacity is how much of a faded bar still shows. Edit Mode's Visible setting has Always, In
-- Combat, Out of Combat, and Hidden, and nothing for the mouse (Blizzard_EditMode's
-- EditModeSettingDisplayInfo.lua, the forever branch, read 2026-12-06). The stance bar is Hide
-- Stance Bar's.
--
-- Faded through Hide and Fade's action bar fader (BarFader.lua), Layout Visibility's too, which
-- says how: alpha only, so it works in combat and the keys in Key Bindings work as before; every
-- bar shows in Edit Mode, while something is dragged, while the spellbook is open, and while a
-- spell flyout from it is open. A bar faded out entirely with Show on Mouseover off stops taking
-- the mouse, so nothing invisible is clicked; with Show on Mouseover on it keeps it, to be found and
-- clicked. Where Layout Visibility fades Action Bar 1 too, the less solid of the two wins, so the
-- layout's Hidden and In Combat hold whatever the mouse does; a row under Action Bar 1 says so.
--
-- Where the mouse is gets checked a few times a second while the part is on, by each shown bar's
-- box (IsMouseOver), as Hide Unit Frames does.
local _, ns = ...

local ipairs, format = ipairs, string.format
local GetTime, InCombatLockdown, UnitExists = GetTime, InCombatLockdown, UnitExists

local L = ns.L

local parent = ns.modules.HideAndFade
local Fader = parent.internal.barFader

local HOLD = 1 -- seconds a bar stays after its last reason to show, as Hide Unit Frames' frames do

-- A bar's checkbox, by its key in the fader: `fadeBar1` to `fadeBar8`, and `fadePet`.
local function optionKey(bar)
    return "fade" .. bar.key:sub(1, 1):upper() .. bar.key:sub(2)
end

local defaults = {
    fadeActionBars = false,
    fadeMouseover = true, -- shown while the mouse is over it
    fadeTogether = false, -- every bar shown while the mouse is over any of them
    fadeCombat = true, -- shown all through a fight
    fadeTarget = false, -- shown while there's a target
    fadeAlpha = 0, -- percent of a faded bar that still shows
}
for _, bar in ipairs(Fader.BARS) do
    defaults[optionKey(bar)] = true
end

local module = parent:NewPart({
    key = "fadeActionBars", name = L.FADEACTIONBARS_TITLE, description = L.FADEACTIONBARS_DESC,
    section = L.FADEACTIONBARS_TITLE, added = "2.0.0",
}, defaults)

function module:IsAvailable()
    for _, bar in ipairs(Fader.BARS) do
        if Fader.Frame(bar) then
            return true
        end
    end
    return false
end

local options = {
    { key = "fadeMouseover", name = L.FADEACTIONBARS_MOUSEOVER, description = L.FADEACTIONBARS_MOUSEOVER_DESC },
    { key = "fadeTogether", name = L.FADEACTIONBARS_TOGETHER, description = L.FADEACTIONBARS_TOGETHER_DESC,
        requires = "fadeMouseover", added = "2.0.0" },
    { key = "fadeCombat", name = L.FADEACTIONBARS_COMBAT, description = L.FADEACTIONBARS_COMBAT_DESC },
    { key = "fadeTarget", name = L.FADEACTIONBARS_TARGET, description = L.FADEACTIONBARS_TARGET_DESC },
    ns.Frames.OpacityOption("fadeAlpha", { name = L.FADEACTIONBARS_ALPHA,
        description = L.FADEACTIONBARS_ALPHA_DESC, min = 0, max = 90 }),
}
for index, bar in ipairs(Fader.BARS) do
    local pet = bar.key == "pet"
    local option = {
        key = optionKey(bar), section = L.FADEACTIONBARS_SECTION_BARS,
        name = pet and L.FADEACTIONBARS_PET or format(L.LAYOUTVIS_ACTION_BAR, index),
        description = pet and L.FADEACTIONBARS_PET_DESC or L.FADEACTIONBARS_BAR_DESC,
        available = function() return Fader.Frame(bar) ~= nil end,
        needs = L.SETTINGS_NEEDS_CLIENT,
    }
    if bar.key == "bar1" then
        -- Layout Visibility's Action Bar 1, while it fades the bar in the layout in use.
        option.conflicts = { {
            key = "layoutBar1", text = L.FADEACTIONBARS_LAYOUT_CONFLICT,
            when = function(db)
                return db.fadeActionBars and db[option.key] and Fader.SharedBy(module, bar.key)
            end,
        } }
    end
    options[#options + 1] = option
end
module:AddOptions(options)

-- With nothing to bring a faded-out bar back by the mouse, it takes none.
module.notice = {
    text = L.FADEACTIONBARS_NO_MOUSE, description = L.FADEACTIONBARS_NO_MOUSE_DESC, option = "fadeMouseover",
    shown = function()
        local db = module.db
        return not db.fadeMouseover and (db.fadeAlpha or 0) <= 0
    end,
}

local fighting = false -- between PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED
local shownAt = {} -- a bar -> when it last had a reason to show (GetTime)

local function faded()
    return (module.db.fadeAlpha or 0) / 100
end

-- Whether a bar faded by this part shows, by the options and what's so: in combat, with a target,
-- the mouse over it. The real bars and Hide and Fade's sketch go by this.
local function shows(db, combat, target, mouse)
    return (db.fadeMouseover and mouse) or (db.fadeCombat and combat) or (db.fadeTarget and target)
        and true or false
end

local function mouseOver(frame)
    return ns.IsTrue(frame:IsVisible()) and ns.IsTrue(frame:IsMouseOver())
end

-- Whether the mouse is over any bar this part fades, for Show All Together: looked at once per
-- frame (GetTime holds still through one), not once for each bar the fader asks about.
local overAt, overAny = nil, false
local function overAnyBar(db, now)
    if overAt ~= now then
        overAt, overAny = now, false
        for _, each in ipairs(Fader.BARS) do
            local frame = db[optionKey(each)] and Fader.Frame(each)
            if frame and mouseOver(frame) then
                overAny = true
                break
            end
        end
    end
    return overAny
end

-- What this part wants of a bar, for the fader: nothing while its checkbox is off; shown while
-- it's wanted and a moment after; else faded, taking no mouse without Show on Mouseover. With
-- Show All Together, the mouse over any of them counts for each, so they show and fade as one.
local function alpha(bar)
    local db = module.db
    if not (module.enabled and db[optionKey(bar)]) then
        return nil
    end
    local frame = Fader.Frame(bar)
    local now = GetTime()
    local mouse = frame and (db.fadeTogether and overAnyBar(db, now) or mouseOver(frame))
    -- A target that may be there counts: the bar showing for nothing costs less than missing one.
    if frame and shows(db, fighting, ns.IsTrueOrSecret(UnitExists("target")), mouse) then
        shownAt[bar] = now
    end
    if shownAt[bar] and now - shownAt[bar] < HOLD then
        return 1
    end
    return faded(), not db.fadeMouseover
end

-- Action Bars 1 and 2 on Hide and Fade's sketch of the screen, the two it draws, by the same rule.
-- The sketch has no target.
parent.internal.sketch.fadeActionBars = function(stage, on)
    if not on then
        return
    end
    local db = module.db
    local keys = { "bar1", "bar2" }
    local any = false
    for _, key in ipairs(keys) do
        any = any or (db[optionKey(Fader.Bar(key))] and stage.Over(key) and true or false)
    end
    for _, key in ipairs(keys) do
        local over = db.fadeTogether and any or stage.Over(key)
        if db[optionKey(Fader.Bar(key))] and not shows(db, stage.situation.combat, false, over) then
            stage.Fade(key, faded())
        end
    end
end

local function onCombat(event)
    fighting = event == "PLAYER_REGEN_DISABLED"
    Fader.Update()
end

local function onTarget()
    Fader.Update()
end

function module:OnEnable()
    fighting = InCombatLockdown()
    shownAt = {}
    self:On("PLAYER_REGEN_DISABLED", onCombat)
    self:On("PLAYER_REGEN_ENABLED", onCombat)
    self:On("PLAYER_TARGET_CHANGED", onTarget)
    Fader.Hold(self, alpha)
end

function module:OnDisable()
    Fader.Release(self)
end

function module:OnOptionChanged()
    if self.enabled then
        shownAt, overAt = {}, nil
        Fader.Update(true)
    end
end

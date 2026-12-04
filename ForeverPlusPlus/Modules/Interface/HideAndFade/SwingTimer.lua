-- Hide and Fade's Hide Swing Timer: Forever's swing timer (Blizzard_SwingTimer, the showSwingTimer
-- setting) out of sight on a character that doesn't fight in melee, by its class, so one profile
-- suits every character on it. A Druid's is shown in Cat and Bear Form and hidden in the rest, as it shifts.
-- Which class and form count is ns.Units.WeaponStyle.
--
-- It's faded rather than hidden, and the setting is left alone. Hiding a bar runs Blizzard's
-- managed frame code (BottomManagedFrameContainer:Layout, over frames that can be secure) in our
-- call, which in combat could be blocked; and Druids shift in combat, when CVars wait. So we set
-- the alpha of each bar's own art (Background, Border, StatusBar) to 0 after Blizzard's
-- ApplyRangePresentation, the one place it sets them, which runs on every swing. The bar's own
-- alpha is Edit Mode's Opacity, and its place in the layout stays, so nothing moves as it hides.
-- In Edit Mode the bars show, so they can still be placed.
local _, ns = ...

local ipairs, UnitClass, UnitPowerType = ipairs, UnitClass, UnitPowerType

local L = ns.L

local module = ns.modules.HideAndFade:NewPart({
    key = "swingTimer", name = L.HIDESWINGTIMER_TITLE, description = L.HIDESWINGTIMER_DESC,
    section = L.HIDESWINGTIMER_TITLE, added = "2.0.0",
}, {
    swingTimer = false,
    swingHunters = false,
})
module.notice = ns.CVars.OffNotice(module, "showSwingTimer", L.HIDESWINGTIMER_OFF, L.HIDESWINGTIMER_OFF_DESC)

module:AddOptions({
    { key = "swingHunters", name = L.HIDESWINGTIMER_HUNTERS, description = L.HIDESWINGTIMER_HUNTERS_DESC },
})

-- Blizzard_SwingTimer's three bars: main hand, off hand, and ranged.
local function bars()
    return { SwingTimerMainHandFrame, SwingTimerOffHandFrame, SwingTimerRangedFrame }
end

function module:IsAvailable()
    return SwingTimerMainHandFrame ~= nil and SwingTimerMainHandFrame.ApplyRangePresentation ~= nil
end

local hidden = false -- whether this character's bars are faded now

local function wanted()
    local _, class = UnitClass("player")
    local style = ns.Units.WeaponStyle(class, UnitPowerType("player"))
    return style == nil or (style == "ranged" and module.db.swingHunters)
end

-- The swing timer on Hide and Fade's sketch of the screen, hidden as this character's would be:
-- it goes by the class the player is on now.
module.module.internal.sketch.swingTimer = function(stage, on)
    if on and wanted() then
        stage.Fade("swing", 0)
    end
end

-- Fades one bar's art, after Blizzard set it for range. Not in Edit Mode, where it's placed.
local function fade(bar)
    if hidden and module.enabled and not bar.isInEditMode then
        bar.Background:SetAlpha(0)
        bar.Border:SetAlpha(0)
        bar.StatusBar:SetAlpha(0)
    end
end

local function apply()
    local hide = module.enabled and wanted()
    if hide == hidden then
        return
    end
    hidden = hide
    for _, bar in ipairs(bars()) do
        if bar then
            if hide then
                fade(bar)
            else
                -- Blizzard's own alphas back: it only sets its regions' alpha and text color.
                bar:ApplyRangePresentation()
            end
        end
    end
end

function module:OnEnable()
    for _, bar in ipairs(bars()) do
        self:Hook(bar, "ApplyRangePresentation", fade)
    end
    local _, class = UnitClass("player")
    if class == "DRUID" then
        -- Shifting changes the power first or the form first; either way the last one tells.
        self:On("UPDATE_SHAPESHIFT_FORM", apply)
        self:OnUnit("UNIT_DISPLAYPOWER", { "player" }, apply)
    end
    apply()
end

function module:OnDisable()
    apply()
end

function module:OnOptionChanged()
    apply()
end

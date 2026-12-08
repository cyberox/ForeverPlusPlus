-- Minimap's Hide Minimap Buttons: the buttons other addons put around the minimap (LibDBIcon's and the rest)
-- can't be seen until the mouse is over the minimap or one of them, and fade in and out. With an
-- option, Blizzard's own buttons by the minimap fade too: the calendar, tracking, the addon
-- compartment, and the expansion button. With another, Forever's day and night indicator (the sun
-- or moon by the map) fades too. The mail and crafting order icons never do, since they
-- say something arrived. Forever++'s own button (Minimap Button offers it through ns.Providers)
-- stays, and the mouse over it brings the rest back, unless its option fades it with them.
--
-- An addon's button is a Button the addon gave the minimap, or the frame behind it
-- (MinimapBackdrop), whose middle sits on the minimap's edge or past it: where LibDBIcon and the
-- other button libraries put theirs. Icons on the map itself are left alone: the ones placed by
-- HereBeDragons, the library most map pin addons use, by its own list, and the rest since they sit
-- inside the edge (HereBeDragons keeps even a pin held on the edge at nine tenths of the way out).
-- The buttons are looked for again every second, so one an addon makes later joins the others.
--
-- Each button is faded with an alpha of its own, never hidden or moved, so it still takes clicks,
-- and the mouse over it brings them all back. The child buttons take the mouse from the minimap, so
-- where the mouse is gets checked a few times a second while the module is on. A LibDBIcon button
-- whose own addon fades it already (LibDBIcon's showOnMouseover) is left to it.
local _, ns = ...

local _G, ipairs, pairs, type, sqrt, max, abs = _G, ipairs, pairs, type, math.sqrt, math.max, math.abs
local setmetatable, CreateFrame = setmetatable, CreateFrame

local L = ns.L

-- A part of Minimap; a module of its own (HideMinimapButtons) in 1.10.0. Its day and night option
-- is `sunButton`: Square Minimap keeps where the sun was dragged under `sun`.
local module = ns.modules.Minimap:NewPart({
    key = "hideButtons", name = L.HIDEMINIMAPBUTTONS_TITLE, description = L.HIDEMINIMAPBUTTONS_DESC,
    section = L.HIDEMINIMAPBUTTONS_TITLE,
}, {
    hideButtons = false,
    blizzard = false, -- Blizzard's calendar, tracking, addon compartment, and expansion buttons too
    own = false, -- Forever++'s own minimap button too
    sunButton = "off", -- Forever's day and night indicator: "fade" with the buttons, or "hide" for good
})
module.presets = { developer = { enabled = true } }
module.added = "1.10.0"

module:AddOptions({
    {
        key = "blizzard",
        name = L.HIDEMINIMAPBUTTONS_BLIZZARD,
        description = L.HIDEMINIMAPBUTTONS_BLIZZARD_DESC,
    },
    {
        key = "sunButton",
        name = L.HIDEMINIMAPBUTTONS_SUN,
        description = L.HIDEMINIMAPBUTTONS_SUN_DESC,
        added = "2.0.0",
        choices = {
            { "off", L.HIDEMINIMAPBUTTONS_SUN_SHOW },
            { "fade", L.HIDEMINIMAPBUTTONS_SUN_FADE },
            { "hide", L.HIDEMINIMAPBUTTONS_SUN_HIDE },
        },
    },
    {
        key = "own",
        name = L.HIDEMINIMAPBUTTONS_OWN,
        description = L.HIDEMINIMAPBUTTONS_OWN_DESC,
    },
})

-- Seconds to fade in and out, and to wait after the mouse leaves: LibDBIcon's own fade (a fifth of
-- a second, after one).
local FADE_IN, FADE_OUT, HOLD = 0.15, 0.2, 1
local POLL = 0.1 -- seconds between looks at where the mouse is
local RESCAN = 1 -- seconds between looks for new buttons
-- How far inside the minimap's edge a button's middle may be and still count as on the edge.
local EDGE = 2

-- Blizzard's own frames in the minimap (Blizzard_Minimap's Minimap.xml, wow-ui-source's forever
-- branch): never taken for an addon's button.
local function blizzardChildren()
    local minimap = _G.Minimap
    return {
        [minimap.ZoomHitArea or false] = true,
        [minimap.ZoomIn or false] = true,
        [minimap.ZoomOut or false] = true,
        [_G.MinimapBackdrop or false] = true,
        [_G.ExpansionLandingPageMinimapButton or false] = true,
    }
end

-- Blizzard's buttons the option fades: the calendar (GameTimeFrame), tracking, the addon
-- compartment, and the expansion button. Blizzard never sets their alpha itself.
local function blizzardButtons()
    local cluster = _G.MinimapCluster
    return {
        _G.GameTimeFrame,
        cluster and cluster.Tracking,
        _G.AddonCompartmentFrame,
        _G.ExpansionLandingPageMinimapButton,
    }
end

-- Forever's day and night indicator: a frame Camelot's Diel.lua makes in the minimap's container
-- (MinimapCluster.DielFrame, wow-ui-source `forever` branch, checked 2026-12-01), so not a child the
-- scan finds. Blizzard never sets its alpha; Square Minimap only moves it.
local function sunFrame()
    local cluster = _G.MinimapCluster
    return cluster and cluster.DielFrame
end

local sunWas -- the sun's alpha before Always Hidden took it, while it's hidden

-- Gives the sun the alpha it had before Always Hidden.
local function showSun()
    local sun = sunFrame()
    if sun and sunWas then
        sun:SetAlpha(sunWas)
    end
    sunWas = nil
end

local watcher -- our Frames.Watcher, shown while the module is on
local fader -- our frame whose OnUpdate runs a fade; hidden between fades
local tracked = setmetatable({}, { __mode = "k" }) -- button -> its alpha before we faded it
local alpha, goal = 1, 1
local away = 0 -- seconds the mouse has been off the minimap and the buttons
local sinceScan = RESCAN

-- The pins HereBeDragons places on the minimap, by frame, or nil without it.
local function libraryPins()
    local LibStub = _G.LibStub
    -- A plain table to the checker, whose type for the library leaves out its minimapPins
    -- (HereBeDragons-Pins-2.0.lua declares it: pins.minimapPins = pins.minimapPins or {}).
    ---@type table|false|nil
    local pins = type(LibStub) == "table" and LibStub("HereBeDragons-Pins-2.0", true)
    return pins and type(pins.minimapPins) == "table" and pins.minimapPins or nil
end

-- Forever++'s own minimap button, or nil while it isn't on the minimap.
local function ownButton()
    local offered = ns.Providers.Get("minimapButton")
    return offered and offered.frame
end

-- Whether a frame's middle is on the minimap's edge or past it.
local function onEdge(frame)
    local minimap = _G.Minimap
    local fx, fy = frame:GetCenter()
    local mx, my = minimap:GetCenter()
    if not (fx and mx) then
        return false
    end
    local ratio = frame:GetEffectiveScale() / minimap:GetEffectiveScale()
    local dx, dy = fx * ratio - mx, fy * ratio - my
    local half = minimap:GetWidth() / 2
    if ns.MinimapPins.Square() then
        return max(abs(dx), abs(dy)) >= half - EDGE
    end
    return sqrt(dx * dx + dy * dy) >= half - EDGE
end

local function isAddonButton(frame, skip, pins)
    return not skip[frame] and not (pins and pins[frame])
        and frame:IsObjectType("Button") and frame:IsShown()
        and not frame.showOnMouseover -- LibDBIcon's own fade, read only
        and onEdge(frame)
end

local function track(button)
    if tracked[button] == nil then
        tracked[button] = button:GetAlpha()
        button:SetAlpha(alpha)
    end
end

local function release(button)
    local was = tracked[button]
    if was ~= nil then
        tracked[button] = nil
        button:SetAlpha(was)
    end
end

-- Whether a kind of button fades with the rest: another addon's (`addon`) always, Blizzard's
-- (`blizzard`) and Forever++'s own (`own`) by their options. The real buttons and the Settings
-- page's sample ones go by this.
local function fades(kind)
    if kind == "blizzard" then
        return module.db.blizzard and true or false
    elseif kind == "own" then
        return module.db.own and true or false
    end
    return true
end

-- The alpha the buttons fade to: all there while the mouse is over the minimap or one of them,
-- else none.
local function alphaFor(over)
    return over and 1 or 0
end

-- Looks for the buttons now. One that's gone from the edge (hidden, dragged onto the map) or out
-- of the choice gets its alpha back.
local function scan()
    local found = {}
    local skip, pins = blizzardChildren(), libraryPins()
    -- Ours is known by itself, not by where it is: the player can drag it onto the map. It
    -- fades with the rest only with the option, and otherwise stays to bring them back.
    local mine = ownButton()
    if mine then
        skip[mine] = true
        if fades("own") and mine:IsShown() then
            found[mine] = true
        end
    end
    for _, parent in ipairs({ _G.Minimap, _G.MinimapBackdrop }) do
        for _, child in ipairs({ parent:GetChildren() }) do
            if isAddonButton(child, skip, pins) then
                found[child] = true
            end
        end
    end
    if fades("blizzard") then
        for _, button in pairs(blizzardButtons()) do
            if button then
                found[button] = true
            end
        end
    end
    local sun, mode = sunFrame(), module.db.sunButton
    if sun and mode == "fade" then
        found[sun] = true
    end
    for button in pairs(tracked) do
        if not found[button] then
            release(button)
        end
    end
    -- Always Hidden: the sun alone, whatever the mouse is over. After the release above and
    -- before the tracking below, so each reads the alpha the other left.
    if sun and mode == "hide" then
        sunWas = sunWas or sun:GetAlpha()
        sun:SetAlpha(0)
    else
        showSun()
    end
    for button in pairs(found) do
        track(button)
    end
end

local function set(value)
    alpha = value
    for button in pairs(tracked) do
        button:SetAlpha(value)
    end
end

local function onFade(self, elapsed)
    local step = elapsed / (goal > alpha and FADE_IN or FADE_OUT)
    if goal > alpha then
        set(alpha + step < goal and alpha + step or goal)
    else
        set(alpha - step > goal and alpha - step or goal)
    end
    if alpha == goal then
        self:Hide()
    end
end

local function fadeTo(value)
    if goal ~= value then
        goal = value
        fader:SetShown(alpha ~= goal)
    end
end

local function mouseOver()
    local cluster = _G.MinimapCluster
    if (cluster and cluster:IsMouseOver()) or _G.Minimap:IsMouseOver() then
        return true
    end
    local mine = ownButton()
    if mine and mine:IsVisible() and mine:IsMouseOver() then
        return true
    end
    for button in pairs(tracked) do
        if button:IsVisible() and button:IsMouseOver() then
            return true
        end
    end
    return false
end

local function poll()
    sinceScan = sinceScan + POLL
    if sinceScan >= RESCAN then
        sinceScan = 0
        scan()
    end
    if mouseOver() then
        away = 0
        fadeTo(alphaFor(true))
    else
        away = away + POLL
        if away >= HOLD then
            fadeTo(alphaFor(false))
        end
    end
end

-- The sample minimap on the Settings page (Lib/PreviewMinimap.lua): its buttons faded as the real
-- ones are, by kind, all there in Mouse Over (or with the real mouse over it). The fade's timing
-- isn't shown. Forever's day and night indicator isn't on the sample.
module.preview = {
    stage = "minimap",
    situations = { "mouseover" },
    show = { mouseover = false }, -- picking the part shows the mouse away, where the buttons fade
    paint = function(stage, on)
        if not on then
            return
        end
        local alpha = alphaFor(stage.situation.mouseover)
        for kind, buttons in pairs(stage.buttons) do
            if fades(kind) then
                for _, button in ipairs(buttons) do
                    button:SetAlpha(alpha)
                end
            end
        end
    end,
}

function module:IsAvailable()
    return _G.Minimap ~= nil
end

function module:OnEnable()
    if not watcher then
        watcher = ns.Frames.Watcher(self, POLL, poll)
        fader = CreateFrame("Frame")
        fader:Hide()
        fader:SetScript("OnUpdate", ns.Profiler.Wrap(self, onFade))
    end
    alpha, goal, away, sinceScan = 0, 0, HOLD, 0
    scan()
    poll()
    watcher:Show()
end

function module:OnDisable()
    watcher:Hide()
    fader:Hide()
    local list = {}
    for button in pairs(tracked) do
        list[#list + 1] = button
    end
    for _, button in ipairs(list) do
        release(button)
    end
    showSun()
    alpha, goal = 1, 1
end

function module:OnOptionChanged(key)
    if (key == "blizzard" or key == "own" or key == "sunButton") and self.enabled then
        scan()
    end
end

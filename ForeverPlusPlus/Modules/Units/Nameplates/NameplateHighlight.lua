-- Nameplates' Nameplate Highlight (new in 2.0.0, and never a module of its own in a release): the health bar of the nameplate under the mouse a little brighter. A
-- player's request (xh43k, 2026-12-01).
--
-- Blizzard already does this, but only for the Classic nameplate style, which Forever's Options
-- don't offer (Camelot's GetNameplateStyleOptions lists Thin, the default, Large, Block, and Cast
-- Focus): CompactUnitFrame_UpdateSelectionHighlight shows the plate's `selectionHighlight` for the
-- target and the mouseover only while `displaySelectionHighlight` is on, which Blizzard_NamePlates
-- sets for Classic alone. So this draws that same texture of ours, on the same bar, the same way:
-- UI-TargetingFrame-BarFill added over the bar's fill in OVERLAY, white, at 25% by default as
-- Blizzard's is (Blizzard_NamePlates.xml; the `forever` UI source, read 2026-12-01). It brightens
-- whatever color the bar has, so the modules that color bars (Nameplate Colors, Class Colors,
-- Player Nameplates) are never touched. On the Classic style, set some other way, Blizzard's own
-- shows and ours stays out of its way. A plate showing only a name (Player and NPC Nameplates) has
-- no bar to light, so its name is brightened instead (ns.PlateLabel.Highlight).
--
-- Which plate the mouse is over: C_NamePlate.GetNamePlateForUnit("mouseover"), never
-- UnitIsUnit(unit, "mouseover"), which the API notes mark SecretWhenUnitComparisonRestricted. A
-- frame is compared with a frame, never a secret value. Forbidden plates (friendly ones in
-- instances) aren't returned, so they're never lit. The game says when the mouse comes onto a unit
-- (UPDATE_MOUSEOVER_UNIT) but not when it leaves, so while a plate is lit a watcher looks again ten
-- times a second; nothing runs while none is.
local _, ns = ...

local setmetatable, tonumber, C_NamePlate, C_CVar = setmetatable, tonumber, C_NamePlate, C_CVar

local L = ns.L

-- Its settings' prefix in Nameplates' (`highlightStrength`), read here by their plain names
-- through `settings` (ns.Prefixed).
local PREFIX = "highlight"

local module = ns.modules.Nameplates:NewPart({
    key = "highlight", name = L.NAMEPLATEHIGHLIGHT_TITLE, description = L.NAMEPLATEHIGHLIGHT_DESC,
    section = L.NAMEPLATEHIGHLIGHT_TITLE, added = "2.0.0",
}, ns.Prefixed.Defaults(PREFIX, {
    strength = 25, -- the highlight's alpha, a percent; Blizzard's own is 25
}, { highlight = false })) -- off by default
local settings = ns.Prefixed.View(module, PREFIX)
module.quickToggle = "nameplates"
module.notice = { text = L.NAMEPLATEHIGHLIGHT_NOTICE, description = L.NAMEPLATEHIGHLIGHT_NOTICE_DESC }

module:AddOptions(ns.Prefixed.Options(PREFIX, {
    ns.Frames.OpacityOption("strength", {
        name = L.NAMEPLATEHIGHLIGHT_STRENGTH, description = L.NAMEPLATEHIGHLIGHT_STRENGTH_DESC,
    }),
}))

local TEXTURE = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
-- The Classic style, whose plates Blizzard highlights itself (NamePlateConstantsDocumentation).
local CLASSIC_STYLE = Enum and Enum.NamePlateStyle and Enum.NamePlateStyle.Classic or 6
local INTERVAL = 0.1

local highlights = setmetatable({}, { __mode = "k" }) -- Blizzard UnitFrame -> our texture
local lit -- the UnitFrame lit now, or nil
local watcher -- made the first time the module turns on

-- Blizzard's health bar on a plate, or nil on a build without it.
local function barOf(frame)
    local container = ns.Nameplates.Parts(frame).container
    local bar = frame.healthBar or container and container.healthBar
    return bar and bar.GetStatusBarTexture and bar or nil
end

-- Whether Blizzard draws its own mouseover highlight: only with the Classic style.
local function blizzardHighlights()
    return C_CVar and tonumber(C_CVar.GetCVar("nameplateStyle")) == CLASSIC_STYLE
end

-- Our texture on a plate's bar, made the first time it's lit: a region of ours on Blizzard's bar,
-- over its fill as Blizzard's selectionHighlight is, so it covers the health there is.
local function highlightOf(frame)
    local texture = highlights[frame]
    if texture == nil then
        local bar = barOf(frame)
        local fill = bar and bar:GetStatusBarTexture()
        texture = false
        if fill then
            texture = bar:CreateTexture(nil, "OVERLAY")
            texture:SetTexture(TEXTURE)
            texture:SetBlendMode("ADD")
            texture:SetVertexColor(1, 1, 1)
            -- It fades with the bar, never by itself: a plate whose bar is faded out (Player and
            -- NPC Nameplates' name-only view, which fades the bar's container) has no highlight
            -- either, where one drawn at its own alpha was a white bar under a lone name.
            texture:SetPoint("TOPLEFT", fill, "TOPLEFT")
            texture:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
            texture:Hide()
        end
        highlights[frame] = texture
    end
    return texture or nil
end

local function light(frame)
    if lit == frame then
        return
    end
    if lit then
        if highlights[lit] then
            highlights[lit]:Hide()
        end
        ns.PlateLabel.Highlight(lit, nil)
    end
    lit = frame
    local texture = frame and highlightOf(frame)
    if texture then
        texture:SetAlpha(settings.strength / 100)
        texture:Show()
    end
    -- A plate showing only its name (Player and NPC Nameplates) has its name brightened instead:
    -- the label fades out as the bar fades in, so each view shows its own highlight.
    if frame then
        ns.PlateLabel.Highlight(frame, settings.strength / 100)
    end
    if watcher then
        watcher:SetShown(lit ~= nil)
    end
end

-- The sample plates (Lib/Previews.lua): the one under the mouse, or with the mouse on none the
-- one its sample puts there while Mouse Over is ticked, gets the same texture at the same strength. Not through `light`, which keeps the
-- one real plate that is lit.
module.preview = {
    stage = "nameplate",
    situations = { "mouseover" },
    paint = function(stage, on)
        for _, plate in ipairs(stage.plates) do
            -- Made only for a plate that is lit, or was.
            local hovered = on and ns.Previews.PlateHovered(stage, plate)
            local texture = (hovered or highlights[plate]) and highlightOf(plate)
            if texture then
                texture:SetAlpha(settings.strength / 100)
                texture:SetShown(hovered and true or false)
            end
        end
    end,
}

-- The plate of the unit under the mouse, lit, and any other one put out.
local function update()
    local frame
    if not blizzardHighlights() then
        local plate = C_NamePlate.GetNamePlateForUnit("mouseover")
        frame = plate and plate.UnitFrame or nil
    end
    light(frame)
end

function module:OnEnable()
    if not watcher then
        watcher = ns.Frames.Watcher(self, INTERVAL, update)
    end
    self:On("UPDATE_MOUSEOVER_UNIT", update)
    -- A plate going away may be the lit one, which goes back to Blizzard's pool for another unit.
    self:On("NAME_PLATE_UNIT_REMOVED", update)
    update()
end

function module:OnDisable()
    light(nil)
end

function module:OnOptionChanged()
    if lit and highlights[lit] then
        highlights[lit]:SetAlpha(settings.strength / 100)
    end
    if lit then
        ns.PlateLabel.Highlight(lit, settings.strength / 100)
    end
end

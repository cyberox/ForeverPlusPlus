-- Nameplates' Nameplate Combo Points (a module of its own, NameplateComboPoints, in 1.10.0): a Rogue's or a cat Druid's combo points on their target's nameplate,
-- above its name or below its health bar, and nothing at none. A feature request, issue #27.
--
-- Forever has no combo points on nameplates of its own: Blizzard_NamePlates' TOC leaves the Rogue
-- and Druid ClassNameplateBar files out of this client, so its combo points are only the dots on
-- the target frame (ComboFrame, build 1.60.1.70205). This is laid out as that bar is where the
-- game has it (ClassNameplateBarRogueFrame, Blizzard_ClassNameplateBar_Rogue.xml): 20 by 20
-- points, its own scale of 0.7 whatever the plate's (ignoreParentScale), and Blizzard's art for
-- them, which this client still has: the nameplates' own older points (ClassOverlay-ComboPoint)
-- and the Rogue bar's (uf-roguecp). The target frame's art (Interface\ComboFrame\ComboPoint) is a
-- 32 by 16 sheet made for one size: on a nameplate it was jagged and cut off however it was
-- drawn (in game, 2026-11-27), so it isn't offered.
--
-- The count may be secret (GetComboPoints is SecretWhenUnitPowerRestricted in the client's API
-- notes, and our own mana reads secret even out of combat), so it's never compared: the count
-- goes straight to status bars, one for each point, running from one point to the next, and a
-- bar's own drawing says whether its point shows. See Looks below.
local _, ns = ...

local select, ipairs, type, tostring, floor = select, ipairs, type, tostring, math.floor
local CreateFrame, UnitClass, UnitPowerMax, GetComboPoints = CreateFrame, UnitClass, UnitPowerMax, GetComboPoints
local GetTime = GetTime
local C_NamePlate, C_Texture = C_NamePlate, C_Texture

local L = ns.L
local HasAtlas = ns.Frames.HasAtlas

-- Looks -----------------------------------------------------------------------------------------
-- A plain look is one image, the bar's own texture: the round lights the game has always had.
-- A status bar crops its texture itself as it fills, so it has to be a whole image.
local PLAIN = {
    red = "Interface\\COMMON\\Indicator-Red",
    yellow = "Interface\\COMMON\\Indicator-Yellow",
    green = "Interface\\COMMON\\Indicator-Green",
}

-- A socketed look is Blizzard's own art in layers, each `{ atlas, x, y }` from the point's middle:
-- `empty` shows for every point once there's one (the socket), `full` over it for a point held.
local SOCKETED = {}
-- A red point in a dark socket, as the class bars had them before they were redrawn. The player
-- frame's pair first (ComboPoints-ComboPoint over ComboPoints-PointBg, 20 by 21): the nameplates'
-- own (ClassOverlay-ComboPoint, 20 by 20) is cut a row short of its circle at the top and bottom
-- in this client's atlas (in game, 2026-11-27), so it's only what's used without the other.
if HasAtlas("ComboPoints-ComboPoint") and HasAtlas("ComboPoints-PointBg") then
    SOCKETED.classic = {
        gap = 2,
        empty = { { "ComboPoints-PointBg" } },
        full = { { "ComboPoints-ComboPoint" } },
    }
elseif HasAtlas("ClassOverlay-ComboPoint") and HasAtlas("ClassOverlay-ComboPoint-Off") then
    SOCKETED.classic = {
        gap = 2,
        empty = { { "ClassOverlay-ComboPoint-Off" } },
        full = { { "ClassOverlay-ComboPoint" } },
    }
end
if HasAtlas("uf-roguecp-bg") and HasAtlas("uf-roguecp-bg-dis") then
    -- The Rogue bar's, as RogueComboPointTemplate lays them out (RogueComboPointBar.xml).
    local function rogue(icon)
        return {
            gap = 4,
            empty = { { "uf-roguecp-bg-shadow", 0, -4 }, { "uf-roguecp-bg-dis" } },
            full = { { "uf-roguecp-bg" }, { icon } },
        }
    end
    if HasAtlas("uf-roguecp-icon-red") then
        SOCKETED.rogue = rogue("uf-roguecp-icon-red")
    end
    if HasAtlas("uf-roguecp-icon-blue") then
        SOCKETED.rogueBlue = rogue("uf-roguecp-icon-blue")
    end
end

local ICON_CHOICES = {}
for _, choice in ipairs({
    { "classic", L.NAMEPLATECOMBO_ICON_CLASSIC },
    { "rogue", L.NAMEPLATECOMBO_ICON_ROGUE },
    { "rogueBlue", L.NAMEPLATECOMBO_ICON_ROGUE_BLUE },
    { "red", L.PLATES_COLOR_RED },
    { "yellow", L.PLATES_COLOR_YELLOW },
    { "green", L.PLATES_COLOR_GREEN },
}) do
    if SOCKETED[choice[1]] or PLAIN[choice[1]] then
        ICON_CHOICES[#ICON_CHOICES + 1] = choice
    end
end

-- Its settings' prefix in Nameplates' (`comboIcon`, `comboSize`), read here by their plain names
-- through `settings` (ns.Prefixed).
local PREFIX = "combo"

-- On by default: it draws only for Rogues and Druids, the classes with combo points here.
local module = ns.modules.Nameplates:NewPart({
    key = "comboPoints", name = L.NAMEPLATECOMBO_TITLE, description = L.NAMEPLATECOMBO_DESC,
    section = L.NAMEPLATECOMBO_TITLE, added = "1.10.0",
}, ns.Prefixed.Defaults(PREFIX, {
    icon = ICON_CHOICES[1][1], -- Blizzard's own points where the client has the art
    position = "below", -- above the name is where the plate's debuffs go
    size = 100, -- percent
    offset = 0, -- px further from the plate than the points sit by themselves (issue #84)
    preview = false, -- Debug: made-up points counting up, on any class
}))
local settings = ns.Prefixed.View(module, PREFIX)
module.quickToggle = "nameplates"

module:AddOptions(ns.Prefixed.Options(PREFIX, {
    { key = "icon", name = L.NAMEPLATECOMBO_ICON, description = L.NAMEPLATECOMBO_ICON_DESC, choices = ICON_CHOICES },
    {
        key = "position", name = L.NAMEPLATECOMBO_POSITION, description = L.NAMEPLATECOMBO_POSITION_DESC,
        choices = {
            { "above", L.NAMEPLATECOMBO_POSITION_ABOVE },
            { "below", L.NAMEPLATECOMBO_POSITION_BELOW },
        },
    },
    ns.Frames.ScaleOption("size", { name = L.NAMEPLATECOMBO_SIZE, description = L.NAMEPLATECOMBO_SIZE_DESC }),
    -- One slider for either Position: it always moves the points away from the plate, past the
    -- debuffs over the name or the cast bar under the health bar.
    {
        key = "offset", name = L.NAMEPLATECOMBO_OFFSET, description = L.NAMEPLATECOMBO_OFFSET_DESC,
        min = 0, max = 40, step = 2, format = L.ICONMARK_PIXELS, added = "2.0.0",
    },
    { key = "preview", name = L.NAMEPLATECOMBO_PREVIEW, description = L.NAMEPLATECOMBO_PREVIEW_DESC,
        debug = true, debugSection = L.DEBUG_SECTION_PREVIEWS },
}))

function module:IsAvailable()
    return GetComboPoints ~= nil and C_NamePlate ~= nil
end

-- Whether this character has combo points: a Rogue or a Druid. On every other class the part
-- stays in Settings, with a notice, and puts nothing on a real plate (Debug's preview aside).
local function hasPoints()
    local class = select(2, UnitClass("player"))
    return class == "ROGUE" or class == "DRUID"
end

module.notice = {
    {
        text = L.NAMEPLATECOMBO_CLASS,
        shown = function()
            return not hasPoints()
        end,
    },
}

-- The points' own scale at 100%, with the plate's ignored. ClassNameplateBarRogueFrame's is 0.7,
-- made for retail's bigger nameplates: beside Forever's it was too big (in game, 2026-11-27).
local BAR_SCALE = 0.5
local POINT = 20 -- a socketed point (RogueComboPointTemplate: 20 by 20)
local PLAIN_POINT, PLAIN_GAP = 14, 2 -- a plain light, and between two
local ROOM = 8 -- kept clear around the points for art that reaches past them (the shadow)
local DEFAULT_MAX = 5
local OFFSET = 2 -- between the points and the name over them
local OFFSET_BELOW = 6 -- and under the health bar, whose border and glow reach past its edge
local BLANK = "Interface\\Buttons\\WHITE8x8" -- a bar needs a texture to have a fill; never seen

local holder -- our frame, made the first time a target's plate is up
-- One for each point: { slot = where it is, dot = the plain look's bar, bar = the socketed looks'
-- unseen bar, empty = a frame for the socket's art, full = one for the held point's }.
local points = {}
local gate -- the unseen bar that fills from the first point on, which the sockets show with
local bars = {} -- every bar the count goes to

-- How many points the player can hold, or five when the client won't say.
local function maxPoints()
    local power = Enum and Enum.PowerType and Enum.PowerType.ComboPoints
    local most = power and UnitPowerMax("player", power)
    if ns.IsReadable(most) and type(most) == "number" and most > 0 and most <= 10 then
        return most
    end
    return DEFAULT_MAX
end

-- A bar the count goes to that draws nothing itself: only how wide its fill is matters.
local function unseenBar(from, to)
    local bar = CreateFrame("StatusBar", nil, holder)
    bar:SetStatusBarTexture(BLANK)
    bar:GetStatusBarTexture():SetAlpha(0)
    bar:SetMinMaxValues(from, to)
    bar:SetValue(from)
    bars[#bars + 1] = bar
    return bar
end

-- A frame stretched over `bar`'s fill, with room above and below, that hides whatever of its
-- children is outside it: nothing while the bar is empty, since the fill then has no width, and
-- everything once it's full. That is how art that isn't a bar's own texture follows a count
-- nothing may compare. The bar has its fill before this is anchored to it: over a bar with no
-- texture yet the frame was anchored to nothing, and every point showed (in game, 2026-11-27).
local function clipOver(bar)
    local fill = bar:GetStatusBarTexture()
    local clip = CreateFrame("Frame", nil, holder)
    clip:SetClipsChildren(true)
    clip:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, ROOM)
    clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, -ROOM)
    return clip
end

local function build()
    if holder then
        return
    end
    holder = CreateFrame("Frame")
    holder:Hide()
    -- As Blizzard's class nameplate bars: one size on screen, whatever the plate's scale.
    holder:SetIgnoreParentScale(true)
    -- Wider than the points by the room, so art past the first and last isn't cut off.
    gate = unseenBar(0, 1)
    gate:SetPoint("TOPLEFT", -ROOM, 0)
    gate:SetPoint("BOTTOMRIGHT", ROOM, 0)
    local sockets = clipOver(gate)
    for i = 1, maxPoints() do
        local slot = CreateFrame("Frame", nil, holder)
        -- Full from point i on, empty before it: the count is only ever handed to the bar.
        local dot = CreateFrame("StatusBar", nil, slot)
        dot:SetAllPoints(slot)
        dot:SetMinMaxValues(i - 1, i)
        dot:SetValue(0)
        bars[#bars + 1] = dot
        local bar = unseenBar(i - 1, i)
        bar:SetAllPoints(slot)
        local full = clipOver(bar)
        full:SetFrameLevel(sockets:GetFrameLevel() + 1)
        points[i] = { slot = slot, dot = dot, bar = bar, empty = sockets, full = full, art = {} }
    end
end

-- The art of one layer list on a point, in textures kept for it: each an atlas at its own size,
-- off the pixel grid as Blizzard's class bars set theirs (snapToPixelGrid false, texelSnappingBias
-- 0), since a nameplate doesn't sit on whole pixels. The art drawn at twice the size is used
-- where the client has it, at the plain one's size, so it stays sharp when Size makes it bigger.
local function dress(point, key, layers)
    local parent = point[key]
    for i, layer in ipairs(layers) do
        local name = key .. i
        local texture = point.art[name]
        if not texture then
            texture = parent:CreateTexture(nil, "ARTWORK", nil, i)
            if texture.SetSnapToPixelGrid then
                texture:SetSnapToPixelGrid(false)
                texture:SetTexelSnappingBias(0)
            end
            point.art[name] = texture
        end
        local atlas = layer[1]
        local info = C_Texture.GetAtlasInfo(atlas)
        texture:SetAtlas(HasAtlas(atlas .. "-2x") and atlas .. "-2x" or atlas)
        texture:SetSize(info and info.width or POINT, info and info.height or POINT)
        texture:ClearAllPoints()
        texture:SetPoint("CENTER", point.slot, "CENTER", layer[2] or 0, layer[3] or 0)
        texture:Show()
    end
end

-- The points as the look picked draws them, laid out in a row in the middle of the holder.
local function applyLook()
    local look = settings.icon
    local socketed = SOCKETED[look]
    local size = socketed and POINT or PLAIN_POINT
    local gap = socketed and socketed.gap or PLAIN_GAP
    holder:SetSize(#points * size + (#points - 1) * gap, size)
    for i, point in ipairs(points) do
        point.slot:SetSize(size, size)
        point.slot:ClearAllPoints()
        point.slot:SetPoint("LEFT", (i - 1) * (size + gap), 0)
        for _, texture in pairs(point.art) do
            texture:Hide()
        end
        if socketed then
            dress(point, "empty", socketed.empty)
            dress(point, "full", socketed.full)
        else
            point.dot:SetStatusBarTexture(PLAIN[look] or PLAIN.red)
        end
        point.dot:SetShown(not socketed)
        point.bar:SetShown(socketed ~= nil)
        point.full:SetShown(socketed ~= nil)
    end
    gate:SetShown(socketed ~= nil)
    points[1].empty:SetShown(socketed ~= nil)
    holder:SetScale(BAR_SCALE * settings.size / 100)
end

-- The points held on Settings' sample plate (module.preview), or nil on a real one.
local sampleCount
local SAMPLE_COUNT = 3

local function update()
    if not holder or not holder:IsShown() then
        return
    end
    local count
    if sampleCount then
        count = sampleCount
    elseif settings.preview then
        -- Debug's preview: none, then one more each second up to them all, and round again.
        count = floor(GetTime()) % (#points + 1)
    else
        count = GetComboPoints("player", "target")
    end
    for _, bar in ipairs(bars) do
        bar:SetValue(count)
    end
end

-- The preview's points change with the clock, not with an event.
local sinceTick = 0
local function onUpdate(_, elapsed)
    sinceTick = sinceTick + elapsed
    if sinceTick >= 0.25 then
        sinceTick = 0
        update()
    end
end

-- Puts the points on a plate's frame, by its health bar's `container` and its `name`.
local function place(frame, container, name)
    build()
    -- On the plate's own frame, beside its health bar: never the plate above it (Lib/Nameplates).
    holder:SetParent(frame)
    holder:ClearAllPoints()
    -- The holder's offsets are in its own scale, so Offset's pixels are divided by it to stay
    -- the same distance whatever Point Size is.
    local extra = settings.offset / (BAR_SCALE * settings.size / 100)
    if settings.position == "below" then
        holder:SetPoint("TOP", container, "BOTTOM", 0, -(OFFSET_BELOW + extra))
    else
        -- Over the name, which sits on the bar: straight on the bar they'd cover it.
        holder:SetPoint("BOTTOM", name or container, "TOP", 0, OFFSET + extra)
    end
    applyLook()
    holder:SetFrameLevel(frame:GetFrameLevel() + 5)
    holder:SetScript("OnUpdate", not sampleCount and settings.preview and onUpdate or nil)
    holder:Show()
    update()
end

-- Puts the points on the target's plate, or hides them without one (no target, a plate off
-- screen, or a friendly plate the game forbids addons).
local function attach()
    sampleCount = nil
    if not (hasPoints() or settings.preview) then
        if holder then
            holder:Hide()
        end
        return
    end
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    local frame = plate and plate.UnitFrame
    local parts = frame and ns.Nameplates.Parts(frame)
    local container = parts and parts.container
    if not container then
        if holder then
            holder:Hide()
        end
        return
    end
    place(frame, container, parts.name)
end

-- Settings' sample plates (Lib/Previews.lua): the one set of points moves to the targeted sample
-- with three held, and goes back to the real target's plate when the sample stops showing them.
local watched = setmetatable({}, { __mode = "k" }) -- stage frames whose hiding gives the points back
local function giveBack()
    if sampleCount then
        sampleCount = nil
        if module.enabled then
            attach()
        elseif holder then
            holder:Hide()
        end
    end
end
module.preview = {
    stage = "nameplate",
    situations = {},
    paint = function(stage, on)
        if not on then
            giveBack()
            return
        end
        if not watched[stage.frame] then
            watched[stage.frame] = true
            stage.frame:HookScript("OnHide", giveBack)
        end
        for _, plate in ipairs(stage.plates) do
            if plate == stage.target then
                sampleCount = SAMPLE_COUNT
                place(plate, plate.HealthBarsContainer, plate.name)
            end
        end
    end,
}

-- Debug's button: what the client gives for the target's combo points, and whether it can be read.
local function printPoints()
    local count = GetComboPoints("player", "target")
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    ns.Print(L.NAMEPLATECOMBO_PRINT_LINE:format(
        ns.IsReadable(count) and tostring(count) or "secret", maxPoints(),
        tostring(plate ~= nil and plate.UnitFrame ~= nil)))
end

module.debugActions = {
    {
        name = L.NAMEPLATECOMBO_PRINT, button = L.NAMEPLATECOMBO_PRINT_BUTTON,
        description = L.NAMEPLATECOMBO_PRINT_DESC, debugSection = L.DEBUG_SECTION_DIAGNOSTICS, fn = printPoints,
    },
}

local handlers = {
    -- The target's plate may come up after it was targeted, or go while it still is.
    OnAdded = attach,
    -- Plates are pooled: the points come off before this one shows another unit.
    OnRemoved = function(_, frame)
        if holder and holder:GetParent() == frame then
            holder:Hide()
        end
    end,
}

function module:OnEnable()
    ns.Nameplates.Register(self, handlers)
    self:On("PLAYER_TARGET_CHANGED", attach)
    self:OnUnit("UNIT_POWER_UPDATE", { "player" }, update)
    self:OnUnit("UNIT_POWER_FREQUENT", { "player" }, update)
    attach()
end

function module:OnDisable()
    ns.Nameplates.Unregister(self)
    if holder then
        holder:Hide()
    end
end

function module:OnOptionChanged()
    if self.enabled then
        attach()
    end
end

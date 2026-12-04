-- Minimap's Square Minimap: makes Blizzard's minimap square. Its round mask becomes a square one, its round
-- frame fades out, and a border of Blizzard's own frame art goes around it. While it's
-- on, the global GetMinimapShape answers "SQUARE": the convention minimap button libraries
-- (LibDBIcon) and Lib/MinimapPins.lua read, so buttons on the edge and our icons on the minimap
-- follow the square. The map moves up to the header row the round frame kept it from (or, with the
-- row underneath, to the frame's top with the row brought up under it), and the day and night
-- indicator drags anywhere with a key held. Turned off, the round mask and frame, the map's and
-- the row's places, and the sun's come back. An addon that already shapes the minimap (its own
-- GetMinimapShape) is left to it.
local _, ns = ...

local _G, type, ipairs, abs, floor, wipe = _G, type, ipairs, math.abs, math.floor, wipe
local CreateFrame, GetCursorPosition = CreateFrame, GetCursorPosition

local L = ns.L

-- A part of Minimap; a module of its own (SquareMinimap) up to 1.10.0.
local module = ns.modules.Minimap:NewPart({
    key = "square", name = L.SQUAREMINIMAP_TITLE, description = L.SQUAREMINIMAP_DESC,
    section = L.SQUAREMINIMAP_TITLE,
}, {
    square = false,
    border = "gold", -- a BORDERS key, or none; set below to one this client has
    borderScale = 100, -- the border art's size, in percent
    gap = 6, -- pixels between the map and the header row (zone name, tracking, calendar)
    headerScale = false, -- the header row grows with the map's Edit Mode size
    sunKey = "shift", -- the key held to drag the day and night indicator, or off
    mail = "topleft", -- the map's corner the mail icon sits in, or blizzard for Blizzard's place
    -- Data, not settings: where the player dragged the sun, from the map's middle, in its pixels.
    sun = {},
})
module.presets = { developer = { enabled = true } }
module.added = "1.4.0"

-- A plain white square: the minimap shows wherever its mask is opaque, so all of it.
local SQUARE_MASK = "Interface\\Buttons\\WHITE8X8"
-- Blizzard's round mask. Forever's minimap sets this atlas for both of Rotate Minimap's modes
-- (Blizzard_Minimap's Camelot Minimap.lua, MinimapClusterMixin:UpdateMinimapConfig, wow-ui-source
-- `forever` branch, checked 2026-11-09); Mainline's file is for a client without that atlas.
local ROUND_MASK_ATLAS = "ui-hud-minimap-frame-generic-mask"
local ROUND_MASK_FILE = "Interface\\Masks\\CircleMaskScalable"

-- The round frame's art (Blizzard_Minimap's Minimap.xml): the ring, and with Rotate Minimap, the
-- circle its pointer turns on. Faded rather than hidden, since Blizzard shows and hides the circle
-- as the setting changes.
local ART = { "MinimapCompassTexture", "MinimapCompassTextureUnderlay" }

-- The borders, in the order the dropdown lists them. Two kinds, both Blizzard's own art:
-- - `layout`: a frame from NineSliceLayouts (Blizzard_SharedXML/Mainline/NineSliceLayouts.lua,
--   `forever` branch, checked 2026-11-09), drawn by NineSliceUtil, so Forever's own art and its
--   offsets for it (Camelot/NineSliceLayoutOverrides.lua) come with it. (The windows' own frames,
--   ButtonFrameTemplateNoPortrait and SimplePanelTemplate, left a wide empty band inside the line
--   in game, so they aren't offered.) Faction is the Alliance or Horde mission table frame by the
--   player's side, and Wood for anyone else. `atlas` is one of its pieces, to check this client
--   has it. The frame's pieces lie inside it, so it sits `outset` of its edge's width past the
--   minimap, which puts the middle of the line on the minimap's edge.
-- - `file`: a backdrop edge file at an edge size that suits the minimap, `outset` pixels past it.
--   `backdrop` is the global Blizzard keeps it in, read first in case a patch moves the file.
local BORDERS = {
    { "gold", L.SQUAREMINIMAP_BORDER_GOLD, backdrop = "BACKDROP_GOLD_DIALOG_32_32",
        file = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", size = 16, outset = 5 },
    { "metal", L.SQUAREMINIMAP_BORDER_METAL, layout = "GenericMetal",
        atlas = "!UI-Frame-GenericMetal-EdgeLeft", outset = 0.5 },
    { "diamond", L.SQUAREMINIMAP_BORDER_DIAMOND, layout = "Dialog",
        atlas = "!UI-Frame-DiamondMetal-EdgeLeft", outset = 0.5 },
    { "wood", L.SQUAREMINIMAP_BORDER_WOOD, layout = "WoodenNeutralFrameTemplate",
        atlas = "!Neutral-NineSlice-EdgeLeft", outset = 0.5 },
    { "faction", L.SQUAREMINIMAP_BORDER_FACTION, faction = true, outset = 0.5 },
    { "dragon", L.SQUAREMINIMAP_BORDER_DRAGON, layout = "DragonflightMissionFrame",
        atlas = "!Dragonflight-NineSlice-EdgeLeft", outset = 0.5 },
    { "oribos", L.SQUAREMINIMAP_BORDER_ORIBOS, layout = "CovenantMissionFrame",
        atlas = "!Oribos-NineSlice-EdgeLeft", outset = 0.5 },
    { "dialog", L.SQUAREMINIMAP_BORDER_DIALOG, backdrop = "BACKDROP_DIALOG_32_32",
        file = "Interface\\DialogFrame\\UI-DialogBox-Border", size = 16, outset = 5 },
    { "achievement", L.SQUAREMINIMAP_BORDER_ACHIEVEMENT,
        file = "Interface\\AchievementFrame\\UI-Achievement-WoodBorder", size = 32, outset = 8 },
    { "tooltip", L.SQUAREMINIMAP_BORDER_TOOLTIP, backdrop = "BACKDROP_TOOLTIP_16_16_5555",
        file = "Interface\\Tooltips\\UI-Tooltip-Border", size = 16, outset = 4 },
}
local FACTION_LAYOUTS = {
    Alliance = { layout = "BFAMissionAlliance", atlas = "!AllianceFrameTile-Left" },
    Horde = { layout = "BFAMissionHorde", atlas = "!HordeFrameTile-Left" },
    Neutral = { layout = "WoodenNeutralFrameTemplate", atlas = "!Neutral-NineSlice-EdgeLeft" },
}

-- Whether this client can draw a border: its layout and art, or its file (when the client can say).
local function hasLayout(layout, atlas)
    return NineSliceUtil and NineSliceUtil.GetLayout and NineSliceUtil.GetLayout(layout) ~= nil
        and ns.Frames.HasAtlas(atlas)
end
local function available(style)
    if style.faction then
        return hasLayout(FACTION_LAYOUTS.Alliance.layout, FACTION_LAYOUTS.Alliance.atlas)
            and hasLayout(FACTION_LAYOUTS.Horde.layout, FACTION_LAYOUTS.Horde.atlas)
    elseif style.layout then
        return hasLayout(style.layout, style.atlas)
    end
    return not GetFileIDFromPath or GetFileIDFromPath(style.file) ~= nil
end

local STYLES, CHOICES = {}, {}
for _, style in ipairs(BORDERS) do
    if available(style) then
        STYLES[style[1]] = style
        CHOICES[#CHOICES + 1] = { style[1], style[2] }
    end
end
CHOICES[#CHOICES + 1] = { "none", L.SQUAREMINIMAP_BORDER_NONE }
-- Gold, or Stone without it, or none without either.
module.module.defaults.border = STYLES.gold and "gold" or STYLES.dialog and "dialog" or "none"

-- The keys that can drag the sun, and Off.
local SUN_KEYS = ns.Keys.Choices({ none = false, off = L.SQUAREMINIMAP_SUN_OFF })

module:AddOptions({
    {
        key = "border",
        name = L.SQUAREMINIMAP_BORDER,
        description = L.SQUAREMINIMAP_BORDER_DESC,
        choices = CHOICES,
    },
    {
        key = "borderScale",
        name = L.SQUAREMINIMAP_BORDER_SCALE,
        description = L.SQUAREMINIMAP_BORDER_SCALE_DESC,
        min = 50, max = 150, step = 10, format = "%d%%",
        shown = function(db) return db.border ~= "none" end,
    },
    {
        key = "gap",
        name = L.SQUAREMINIMAP_GAP,
        description = L.SQUAREMINIMAP_GAP_DESC,
        min = 0, max = 40, step = 1, format = L.ICONMARK_PIXELS,
    },
    {
        key = "headerScale",
        name = L.SQUAREMINIMAP_HEADER_SCALE,
        description = L.SQUAREMINIMAP_HEADER_SCALE_DESC,
        added = "2.0.0",
    },
    {
        key = "sunKey",
        name = L.SQUAREMINIMAP_SUN_KEY,
        description = L.SQUAREMINIMAP_SUN_KEY_DESC,
        choices = SUN_KEYS,
    },
    {
        key = "mail",
        name = L.SQUAREMINIMAP_MAIL,
        description = L.SQUAREMINIMAP_MAIL_DESC,
        choices = {
            { "topleft", L.POSITION_TOPLEFT },
            { "topright", L.POSITION_TOPRIGHT },
            { "bottomleft", L.POSITION_BOTTOMLEFT },
            { "bottomright", L.POSITION_BOTTOMRIGHT },
            { "blizzard", L.POSITION_DEFAULT },
        },
        added = "1.6.0",
    },
})

module.actions = {
    {
        name = L.SQUAREMINIMAP_SUN_RESET_NAME,
        button = L.POSITION_RESET,
        description = L.SQUAREMINIMAP_SUN_RESET_DESC,
        fn = function() module.internal.ResetSun() end,
    },
}
module.internal = {}

local squared = false -- whether the minimap is square because of us
-- Whether a farming HUD holds the minimap (Lib/MinimapPins.lua). Its mask, size, and place are the
-- HUD's until it lets go, so nothing here touches the map meanwhile, and the border, the sun, and
-- the mail icon, which would follow it to the middle of the screen, go back to Blizzard's.
local held = false
local reach = 0 -- how far the border drawn reaches past the map's edge, in the map's pixels

-- Whether the border, the sun, and the mail icon go by the square map now.
local function framed()
    return squared and not held
end

-- Ours, the global GetMinimapShape while the minimap is square because of us.
local function getShape()
    return "SQUARE"
end

-- Whether another addon defines GetMinimapShape: it shapes the minimap, so this leaves it be.
local function otherShape()
    local shape = _G.GetMinimapShape
    return shape ~= nil and shape ~= getShape
end

-- A gray row while another addon shapes the minimap, since then turning this on does nothing.
module.notice = {
    text = L.SQUAREMINIMAP_OTHER,
    description = L.SQUAREMINIMAP_OTHER_DESC,
    shown = function()
        return module.enabled and otherShape()
    end,
}

function module:IsAvailable()
    return Minimap and Minimap.SetMaskTexture and true or false
end

-- The round frame's textures there are.
local function realArt()
    local list = {}
    for _, name in ipairs(ART) do
        local texture = _G[name]
        if texture and texture.SetAlpha then
            list[#list + 1] = texture
        end
    end
    return list
end

-- Squares a map, or gives it Blizzard's round mask back: its mask, and its round frame's art
-- (`art`, a list of textures) faded or back. The real minimap's, and the Settings page's sample's
-- (Lib/PreviewMinimap.lua), which has a SetMaskTexture as the minimap does.
local function setShape(map, art, square)
    if square then
        map:SetMaskTexture(SQUARE_MASK)
    else
        map:SetMaskTexture(ns.Frames.HasAtlas(ROUND_MASK_ATLAS) and ROUND_MASK_ATLAS or ROUND_MASK_FILE)
    end
    for _, texture in ipairs(art) do
        texture:SetAlpha(square and 0 or 1)
    end
end

-- Our frames around a map, `frames.map`: one for a backdrop (`border`) and one for a nine-slice
-- frame (`slices`), since a frame keeps a layout's pieces once it has them, each made the first
-- time it's needed. Over the map, under the icons and buttons addons put on it (ours sit 4 and more
-- up). The real minimap has one set, and the Settings page's sample another.
local function newFrame(map, template)
    local frame = CreateFrame("Frame", nil, map, template)
    frame:SetFrameLevel(map:GetFrameLevel() + 2)
    return frame
end

-- The map with `outset` (in the frame's own scale) all round.
local function around(frame, map, outset)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", map, "TOPLEFT", -outset, outset)
    frame:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", outset, -outset)
end

-- Each returns how far the border reaches past the map's edge, in the map's pixels.
local function drawLayout(frames, layout, atlas, outset, scale)
    frames.slices = frames.slices or newFrame(frames.map)
    local slices = frames.slices
    slices:SetScale(scale)
    NineSliceUtil.ApplyLayout(slices, NineSliceUtil.GetLayout(layout))
    local info = C_Texture.GetAtlasInfo(atlas)
    local out = (info and info.width or 0) * outset
    around(slices, frames.map, out)
    slices:Show()
    return out * scale
end

local function drawBackdrop(frames, style, scale)
    frames.border = frames.border or newFrame(frames.map, "BackdropTemplate")
    local border = frames.border
    border:SetScale(scale)
    local backdrop = _G[style.backdrop or ""]
    border:SetBackdrop({
        edgeFile = type(backdrop) == "table" and backdrop.edgeFile or style.file,
        edgeSize = style.size,
    })
    around(border, frames.map, style.outset)
    border:Show()
    return style.outset * scale
end

-- Draws the border `key` names around a map at Border Size, or none (`key` nil, false, or none).
-- Returns how far it reaches past the map's edge, in the map's pixels.
local function drawBorderOn(frames, key)
    local style = key and STYLES[key]
    if frames.border then
        frames.border:Hide()
    end
    if frames.slices then
        frames.slices:Hide()
    end
    if not style then
        return 0
    end
    local scale = module.db.borderScale / 100
    if style.faction then
        local faction = FACTION_LAYOUTS[UnitFactionGroup("player") or ""] or FACTION_LAYOUTS.Neutral
        return drawLayout(frames, faction.layout, faction.atlas, style.outset, scale)
    elseif style.layout then
        return drawLayout(frames, style.layout, style.atlas, style.outset, scale)
    end
    return drawBackdrop(frames, style, scale)
end

local borders -- the real minimap's border frames, made the first time they're needed

local function drawBorder()
    borders = borders or { map = Minimap }
    reach = drawBorderOn(borders, framed() and module.db.border)
end

-- The header's size -----------------------------------------------------------------------------
-- Edit Mode's size for the minimap scales only the map's container (MinimapClusterMixin:
-- SetEditModeScale). Blizzard's own code can scale the zone name with it, by the map's scale but
-- never below its own, behind a flag Blizzard leaves off (`scaleMinimapHeader`, Mainline's
-- Minimap.xml and Minimap.lua, wow-ui-source `forever` branch, checked 2026-12-01). With Grow
-- Header With Map the row does so: the zone name and the buttons hung beside it too, which have
-- sizes of their own and would stay small. Each one's scale from before is kept to put back.

local headerScales = {} -- frame -> its scale before ours, while we scale it

local function rowFrames()
    local cluster = MinimapCluster
    return { cluster.ZoneTextButton or false, cluster.Tracking or false, _G.GameTimeFrame or false,
        _G.AddonCompartmentFrame or false }
end

local function scaleHeader()
    local container = MinimapCluster and MinimapCluster.MinimapContainer
    local scale = container and container:GetScale()
    local grow = squared and module.db.headerScale and ns.IsNumber(scale) and scale > 1 and scale
    for _, frame in ipairs(rowFrames()) do
        if frame and grow then
            headerScales[frame] = headerScales[frame] or frame:GetScale()
            frame:SetScale(headerScales[frame] * grow)
        elseif frame and headerScales[frame] then
            frame:SetScale(headerScales[frame])
            headerScales[frame] = nil
        end
    end
end

-- The map's place -------------------------------------------------------------------------------
-- Blizzard centers the minimap in a container the size of its round frame (Camelot Minimap.lua's
-- UpdateMinimapConfig), so with the frame faded a band of nothing sits between the map and the
-- header row above it. The map moves to `gap` pixels from that row instead: below it, or above it
-- with Edit Mode's Header Underneath. Read from where the row is, so Edit Mode's scale and header
-- setting are already in it.
--
-- With the row underneath, the band would be left above the map instead: between it and the
-- screen's top edge, where the minimap sits by default. So there the map goes up to the round
-- frame's top, its border's outer edge where the frame's was, and the row comes up to `gap` pixels
-- under it. The row is the zone name with the rest hung from it (the tracking button, the
-- calendar, and the addon compartment: Camelot's MinimapClusterMixin:SetHeaderUnderneath and
-- their templates, wow-ui-source `forever` branch, checked 2026-12-01), so only the zone name's
-- anchor moves, and Blizzard's goes back whenever the map's place is worked out again.

local mapMoved = false
local headerHome -- Blizzard's anchors for the zone name, while it's moved up under the map

-- The header row's frames: the zone name, the tracking button, and the calendar.
local function headerFrames()
    local cluster = MinimapCluster
    return { cluster.ZoneTextButton or false, cluster.Tracking or false, _G.GameTimeFrame or false }
end

-- Puts the zone name, and so the row, back where Blizzard put it.
local function dropHeader()
    local zone = MinimapCluster and MinimapCluster.ZoneTextButton
    if headerHome and zone then
        ns.Frames.SetPoints(zone, headerHome)
    end
    headerHome = nil
end

-- Moves the zone name, and so the row, `up` pixels on the screen above Blizzard's place for it.
local function liftHeader(zone, up)
    headerHome = headerHome or ns.Frames.GetPoints(zone)
    local scale = zone:GetEffectiveScale() -- an anchor's offsets are in the frame's own pixels
    zone:ClearAllPoints()
    for _, p in ipairs(headerHome) do
        zone:SetPoint(p[1], p[2], p[3], p[4], p[5] + up / scale)
    end
end

local function placeMap()
    local container = MinimapCluster and MinimapCluster.MinimapContainer
    if not container then
        return
    end
    -- Measured from Blizzard's place for the row, never from where it was last moved.
    dropHeader()
    local cTop, cBottom = container:GetTop(), container:GetBottom()
    local zone = MinimapCluster.ZoneTextButton
    local zoneTop = zone and zone:GetTop()
    if not (squared and cTop and cBottom and zoneTop) then
        if mapMoved then
            mapMoved = false
            Minimap:ClearAllPoints()
            Minimap:SetPoint("CENTER", container, "CENTER")
        end
        return
    end
    local cScale, mScale = container:GetEffectiveScale(), Minimap:GetEffectiveScale()
    local middle = (cTop + cBottom) / 2 * cScale
    local under = zoneTop * zone:GetEffectiveScale() < middle
    local edge -- the row's edge nearest the map, on the screen
    for _, frame in ipairs(headerFrames()) do
        if frame and frame:IsShown() then
            local y = under and frame:GetTop() or frame:GetBottom()
            if y then
                y = y * frame:GetEffectiveScale()
                -- One beside the map rather than in the row (an addon moved it) doesn't count.
                local inRow = (under and y < middle) or (not under and y > middle)
                if inRow and (not edge or (under and y > edge) or (not under and y < edge)) then
                    edge = y
                end
            end
        end
    end
    if not edge then
        return
    end
    local gap = module.db.gap * mScale
    mapMoved = true
    Minimap:ClearAllPoints()
    if under then
        -- How far the row comes up to sit `gap` under the map at the frame's top. With no room
        -- for that (a gap bigger than the band), the map sits `gap` above the row where it is.
        -- The top is the round frame's, or Edit Mode's box for the minimap when that is lower.
        -- The box (the system's Selection frame) is what Edit Mode keeps on the screen
        -- (EditModeSystemMixin:GetScaledSelectionSides) and can sit well inside the minimap's own
        -- frame, so the map and its border stay inside it, and its top is what reaches the
        -- screen's edge.
        local top = cTop * cScale
        local box = MinimapCluster.Selection
        local boxTop = box and box.GetTop and box:GetTop()
        if boxTop and boxTop * box:GetEffectiveScale() < top then
            top = boxTop * box:GetEffectiveScale()
        end
        local up = top - (reach + Minimap:GetHeight()) * mScale - gap - edge
        if up > 0 then
            Minimap:SetPoint("TOP", container, "TOP", 0, (top - cTop * cScale) / mScale - reach)
            liftHeader(zone, up)
            return
        end
        Minimap:SetPoint("BOTTOM", container, "BOTTOM", 0, (edge + gap - cBottom * cScale) / mScale)
    else
        Minimap:SetPoint("TOP", container, "TOP", 0, (edge - gap - cTop * cScale) / mScale)
    end
end

-- The sun -----------------------------------------------------------------------------------------
-- Camelot's day and night indicator (MinimapCluster.DielFrame, Camelot/Diel.lua) sits at a fixed
-- spot on the round frame, which a square one's edge doesn't reach, so it goes by the top right
-- corner instead. With its key held, it drags anywhere on or around the map, and stays there
-- (`sun`, from the map's middle); a right-click puts it back by the corner. Turned off, it goes
-- back to Blizzard's spot. Blizzard places it again when Edit Mode's scale changes, so that's
-- hooked.

-- Where Blizzard puts it: from its container's middle, times the container's scale (Diel.lua's
-- DielFrameData and SetDielFrameTransform, wow-ui-source `forever` branch, checked 2026-11-09).
local SUN_X, SUN_Y = 55, 86
local SUN_REACH = 40 -- how far past the map's edge it can go, in the map's pixels
-- Where it goes on the square map until dragged: just past the top right corner, beside the
-- calendar, from that corner in the map's pixels (where the player put it in game, 2026-11-09).
local CORNER_X, CORNER_Y = 11, 5

local sunMoved = false
local handle -- our frame over the sun that takes the drag
local grabX, grabY -- the cursor's offset from the sun's middle when the drag began
local placeSun

local function sunFrame()
    return MinimapCluster and MinimapCluster.DielFrame
end

local function sunKeyDown()
    local key = module.db.sunKey
    return key ~= "off" and ns.Keys.IsDown(key)
end

-- The cursor, from the map's middle, in the map's pixels.
local function cursorOnMap()
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local mx, my = Minimap:GetCenter()
    return x / scale - mx, y / scale - my
end

local function clamp(v, limit)
    return v < -limit and -limit or v > limit and limit or v
end

local function onDrag()
    local x, y = cursorOnMap()
    local limit = Minimap:GetWidth() / 2 + SUN_REACH
    local sun = module.db.sun
    sun.x = floor(clamp(x - grabX, limit) + 0.5)
    sun.y = floor(clamp(y - grabY, limit) + 0.5)
    placeSun()
end

local function stopDrag()
    if grabX then
        grabX, grabY = nil, nil
        handle:SetScript("OnUpdate", nil)
        placeSun()
    end
end

local function newHandle(sun)
    local frame = CreateFrame("Frame", nil, sun)
    frame:SetAllPoints(sun)
    frame:SetFrameLevel(sun:GetFrameLevel() + 1)
    frame:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and sunKeyDown() then
            local x, y = cursorOnMap()
            local sx, sy = sun:GetCenter()
            local ratio = sun:GetEffectiveScale() / Minimap:GetEffectiveScale()
            local mx, my = Minimap:GetCenter()
            grabX, grabY = x - (sx * ratio - mx), y - (sy * ratio - my)
            frame:SetScript("OnUpdate", onDrag)
            GameTooltip:Hide()
        end
    end)
    frame:SetScript("OnMouseUp", function(_, button)
        if grabX then
            stopDrag()
        elseif button == "RightButton" then
            module.internal.ResetSun()
        end
    end)
    frame:SetScript("OnHide", stopDrag)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L.SQUAREMINIMAP_SUN, 1, 1, 1)
        local green = GREEN_FONT_COLOR -- a click hint, green as Blizzard's instruction lines are
        GameTooltip:AddLine(L.SQUAREMINIMAP_SUN_HINT, green.r, green.g, green.b, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", GameTooltip_Hide)
    return frame
end

-- The handle takes the mouse only while the key is held (or a drag goes on), so the map under the
-- sun still pings the rest of the time.
local function updateHandle()
    local sun = sunFrame()
    if not (framed() and sun and module.db.sunKey ~= "off") then
        if handle then
            handle:Hide()
        end
        return
    end
    handle = handle or newHandle(sun)
    handle:Show()
    handle:EnableMouse(grabX ~= nil or sunKeyDown())
end

function placeSun()
    local sun = sunFrame()
    if not sun then
        return
    end
    local saved = module.db.sun
    if framed() then
        local half = Minimap:GetWidth() / 2
        local x, y = saved.x or half + CORNER_X, saved.y or half + CORNER_Y
        local ratio = Minimap:GetEffectiveScale() / sun:GetEffectiveScale()
        sunMoved = true
        sun:ClearAllPoints()
        sun:SetPoint("CENTER", Minimap, "CENTER", x * ratio, y * ratio)
    elseif sunMoved then
        sunMoved = false
        local scale = MinimapCluster.MinimapContainer:GetScale()
        sun:ClearAllPoints()
        sun:SetPoint("CENTER", SUN_X * scale, SUN_Y * scale)
    end
    updateHandle()
end

---Puts the sun back by the top right corner.
function module.internal.ResetSun()
    wipe(module.db.sun)
    placeSun()
end

module:OnWhile(function(db) return db.sunKey ~= "off" end, {
    MODIFIER_STATE_CHANGED = updateHandle,
})

-- The mail icon -----------------------------------------------------------------------------------
-- Blizzard hangs it under the zone name's left end (MinimapCluster.IndicatorFrame, a 32 by 24 row
-- with the icon at its top left: Camelot's MinimapIndicatorFrameTemplate.xml and
-- MinimapMailFrameTemplate.xml, wow-ui-source `forever` branch), which on the square map is over
-- its top edge. It goes in a corner of the map instead, clear of the border, and back to
-- Blizzard's place when the module or the option says so. Blizzard places it again with Edit
-- Mode's Header Underneath, so its place is read again after that.

local MAIL_INSET = 10 -- from the map's corner to the icon, in the indicator's pixels
local MAIL_CORNERS = { -- the option's value -> the point, and which way is in
    topleft = { "TOPLEFT", 1, -1 },
    topright = { "TOPRIGHT", -1, -1 },
    bottomleft = { "BOTTOMLEFT", 1, 1 },
    bottomright = { "BOTTOMRIGHT", -1, 1 },
}
local mailHome -- Blizzard's anchors for it, while it's in a corner

-- Puts a mail row (Blizzard's, or the sample's of the same shape) in a corner of `map`.
local function toCorner(frame, map, corner)
    -- The icon is at the row's top left, so the row's empty right and bottom hang past the corner.
    local icon = frame.MailFrame and frame.MailFrame.MailIcon
    local spareX = icon and frame:GetWidth() - icon:GetWidth() or 0
    local spareY = icon and frame:GetHeight() - icon:GetHeight() or 0
    local point, inX, inY = corner[1], corner[2], corner[3]
    frame:ClearAllPoints()
    frame:SetPoint(point, map, point, inX * MAIL_INSET + (inX < 0 and spareX or 0),
        inY * MAIL_INSET - (inY > 0 and spareY or 0))
end

local function placeMail()
    local frame = MinimapCluster and MinimapCluster.IndicatorFrame
    if not frame then
        return
    end
    local corner = framed() and MAIL_CORNERS[module.db.mail]
    if not corner then
        if mailHome then
            ns.Frames.SetPoints(frame, mailHome)
            mailHome = nil
        end
        return
    end
    mailHome = mailHome or ns.Frames.GetPoints(frame)
    toCorner(frame, Minimap, corner)
end

-- The sample minimap on the Settings page (Lib/PreviewMinimap.lua), squared, framed, and its mail
-- icon put in its corner by the code that does it to the real one. Its own border frames, on the
-- sample. The rest (the gap to the header, its size, the sun) is about where the real map sits on
-- the screen, which the sample doesn't show.
local sampleBorders -- the sample map's border frames
module.preview = {
    stage = "minimap",
    situations = {},
    paint = function(stage, on)
        sampleBorders = sampleBorders or { map = stage.minimap }
        -- As the real one: left to another addon that shapes the minimap.
        local square = on and not otherShape()
        if square then
            setShape(stage.minimap, stage.art, true)
            stage.shape = getShape()
            local corner = MAIL_CORNERS[module.db.mail]
            if corner then
                toCorner(stage.mail, stage.minimap, corner)
            end
        end
        drawBorderOn(sampleBorders, square and module.db.border)
    end,
}


-- Squares the minimap while the module is on (again after Blizzard set its own mask, as it does
-- when Rotate Minimap changes), or puts Blizzard's round mask and frame back. Another addon that
-- has taken over the shape is left to it.
local refresh

local function update()
    held = ns.MinimapPins.InHUD()
    if held then
        drawBorder()
        dropHeader()
        placeSun()
        placeMail()
        return
    end
    if not module.enabled then
        -- Turned off while a HUD held the map: watched till now, to put the round map back here.
        ns.MinimapPins.OnHUDChanged(refresh, false)
    end
    local other = otherShape()
    local want = module.enabled and not other
    local was = squared
    if want then
        setShape(Minimap, realArt(), true)
        _G.GetMinimapShape = getShape
    elseif was and not other then
        setShape(Minimap, realArt(), false)
        _G.GetMinimapShape = nil
    end
    squared = want
    drawBorder()
    scaleHeader() -- before the map's place, which goes by the row
    placeMap()
    placeSun()
    placeMail()
    if want ~= was then
        ns.MinimapPins.ShapeChanged()
    end
end

-- Nothing here is Blizzard's code or a secure frame, but the minimap is part of the HUD, so a
-- change waits out combat rather than risk it.
-- A second pass a moment later: the hooks run inside Blizzard's own change (the header's side,
-- Edit Mode's size), before the minimap's frame and Edit Mode's box have taken their new places,
-- which the map's place with the header underneath is measured from.
local settle = ns.Frames.Coalesce(function()
    ns.AfterCombat(update)
end, 0.1, module)

function refresh()
    ns.AfterCombat(update)
    settle()
end

-- After Blizzard put the header and the mail icon in their own places again
-- (SetHeaderUnderneath): those are their homes now.
local function onHeaderMoved()
    mailHome, headerHome = nil, nil
    refresh()
end

-- Blizzard pings only inside the round minimap (MinimapMixin:OnClick); a click in a corner, on
-- the map now too, pings there.
local function onMouseUp()
    if not framed() then
        return
    end
    local right, up = ns.MinimapPins.CursorOffset()
    local half = Minimap:GetWidth() / 2
    if right * right + up * up >= half * half and abs(right) < half and abs(up) < half then
        Minimap:PingLocation(right, up)
    end
end

function module:OnEnable()
    if MinimapCluster then
        -- Each puts Blizzard's mask, the map, or the sun back in place (Camelot Minimap.lua,
        -- Diel.lua).
        self:Hook(MinimapCluster, "UpdateMinimapConfig", refresh)
        self:Hook(MinimapCluster, "SetHeaderUnderneath", onHeaderMoved)
        self:Hook(MinimapCluster, "SetEditModeScale", refresh)
    end
    -- Edit Mode anchors its box for the minimap as it opens, and a layout picked there moves it.
    self:Hook(EditModeManagerFrame, "EnterEditMode", refresh)
    self:Hook(EditModeManagerFrame, "ExitEditMode", refresh)
    self:HookScript(Minimap, "OnMouseUp", onMouseUp)
    ns.MinimapPins.OnHUDChanged(refresh, true)
    refresh()
end

function module:OnDisable()
    refresh()
end

function module:OnOptionChanged(key)
    if key == "border" or key == "borderScale" then
        drawBorder()
        ns.AfterCombat(placeMap) -- with the header underneath, the map's place goes by the border
    elseif key == "gap" then
        ns.AfterCombat(placeMap)
    elseif key == "headerScale" then
        refresh()
    elseif key == "sunKey" then
        updateHandle()
    elseif key == "mail" then
        ns.AfterCombat(placeMail)
    end
end

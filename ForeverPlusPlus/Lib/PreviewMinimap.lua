-- The minimap stage of Lib/Previews.lua: a look-alike of Blizzard's minimap for the Settings pages
-- of the modules that change it, which their own code draws on. Its own file, since Previews.lua is
-- at Lua's limit of 200 locals.
--
-- Laid out as Forever's minimap is (Blizzard_Minimap's Mainline Minimap.xml with Camelot's
-- overrides, as docs/forever-api.md's Minimap shape has it): the round map in Blizzard's ring
-- (`UI-HUD-Minimap-Frame`), the header row over it, the zone's name with the tracking button at its
-- left and the calendar at its right, the mail icon hung under the zone name's left end, and the
-- zoom buttons at the map's bottom right, shown while the mouse is over it. Around the edge, where
-- LibDBIcon puts them, two addons' buttons and Forever++'s own, placed by LibDBIcon's own rule for
-- the map's shape. The sizes are Mainline's; that they match Forever's to the pixel is Unverified,
-- and the day and night indicator isn't drawn. The map is one of the game's own minimap tiles of
-- Elwynn Forest (TERRAIN), with the player's arrow in its middle; without it, a piece of the
-- zone's map art around Goldshire at about the minimap's zoom, and a client without that gets a
-- plain fill.
--
-- What our code draws on, shaped as the real thing is where it reaches in:
-- - `stage.minimap`, the map, 198 pixels across as Blizzard's: a frame with `SetMaskTexture`, as
--   the minimap has, a file or an atlas.
-- - `stage.art`, the round frame's textures (the ring), as Square Minimap's ART are.
-- - `stage.shape`, what GetMinimapShape answers for the sample ("ROUND" until a module says
--   otherwise), which the edge buttons are placed by once the modules have painted.
-- - `stage.mail`, the mail row (`MailFrame.MailIcon` in it, as Blizzard's IndicatorFrame), and
--   `stage.buttons`, the buttons by kind: `addon` (other addons'), `own` (Forever++'s), `blizzard`
--   (the calendar and tracking).
-- Mouse Over is the one situation, off at first; the real mouse over the minimap is Mouse Over too.
local _, ns = ...

local ipairs, pairs, ceil, floor, max, min = ipairs, pairs, math.ceil, math.floor, math.max, math.min
local cos, sin, rad, sqrt = math.cos, math.sin, math.rad, math.sqrt
local CreateFrame, C_Map, tonumber, date = CreateFrame, C_Map, tonumber, date

local L = ns.L
local Frames = ns.Frames

-- Tall enough for Forever's 253 pixel ring with the header row over it, at SCALE.
local WIDTH, HEIGHT = 400, 206
local SCALE = 0.72 -- the minimap at this share of its size on screen
local MAP = 198 -- Blizzard's minimap, across
-- Its round frame, as Mainline's XML sizes MinimapContainer and the ring. Forever's Camelot code
-- sizes both to the ring atlas's own size instead, centered on the map (UpdateMinimapConfig,
-- Gethe/wow-ui-source `forever`, Blizzard_Minimap/Camelot/Minimap.lua, read 2026-12-07), and so
-- does the sample (ringSize). Forever's art for that atlas is the Camelot one, 253 by 253 (its
-- `-c60` member, UiTextureAtlasMember, build 1.60.1.71139, wago.tools), so drawn at Mainline's
-- size its rim was squeezed in over the map (a tester's report, 2026-12-07).
local RING_W, RING_H = 215, 226
local HEADER, HEADER_GAP = 20, 4 -- the zone name's row, and the room under it
local ZONE_W = 140
local CLUSTER_PAD = 60 -- room at the left for the buttons on the edge
local RING_ATLAS = "UI-HUD-Minimap-Frame"
-- Blizzard's round mask (Square Minimap's ROUND_MASK_ATLAS), else Mainline's, else a plain circle.
local MASKS = { "ui-hud-minimap-frame-generic-mask", "ui-hud-minimap-frame-mask" }
local MASK_FILE = "Interface\\Masks\\CircleMaskScalable"
local FILL = { 0.27, 0.33, 0.2 } -- the map without its art: a grassy green
-- The map's art: Elwynn Forest, the world map stage's zone, around Goldshire (`ZOOM` art pixels
-- across, about what the minimap shows of a Classic zone at its first zoom).
local ZONE = ns.GameData.Map(1429, "Elwynn Forest")
local CENTER_X, CENTER_Y, ZOOM = 0.53, 0.72, 140
local TILE = 256
-- The minimap's own picture of the ground: one of the tiles the game draws the minimap from, of
-- Elwynn Forest west of Goldshire (world/minimaps/azeroth/map31_49.blp, 533 yards across, a little
-- more than the minimap shows at its first zoom). The file's ID is wago.tools' (2026-12-03), where
-- it is listed for Classic and Mainline; that Forever's client has it is Unverified, so the map
-- art stays as what's drawn when SetTexture says it didn't load.
local TERRAIN = 204454
-- LibDBIcon's radius past the map's edge, and the angles its buttons sit at here (degrees, from
-- the right going counterclockwise): two addons', and Forever++'s at LibDBIcon's default.
local EDGE_RADIUS = 5
local ADDON_ANGLES = { 150, 190 }
local OWN_ANGLE = 225
local ADDON_ICONS = { "Interface\\Icons\\INV_Misc_Book_09", "Interface\\Icons\\INV_Misc_Bag_10" }

local art = Frames.SetArt -- an atlas when the client has it, else a file

-- The art around Goldshire, cut from the zone's tiles into `map`, each piece under `mask`. Nothing
-- when the client won't say what the art is.
local function drawMapArt(map, mask)
    local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(ZONE)
    local layer = layers and layers[1]
    local files = layer and C_Map.GetMapArtLayerTextures and C_Map.GetMapArtLayerTextures(ZONE, 1)
    if not (files and #files > 0 and layer.layerWidth and layer.layerHeight) then
        return
    end
    local tw, th = layer.tileWidth or TILE, layer.tileHeight or TILE
    local columns = ceil(layer.layerWidth / tw)
    local x0 = layer.layerWidth * CENTER_X - ZOOM / 2
    local y0 = layer.layerHeight * CENTER_Y - ZOOM / 2
    local k = MAP / ZOOM
    for index, file in ipairs(files) do
        local row, column = floor((index - 1) / columns), (index - 1) % columns
        local cx, cy = column * tw, row * th
        local left, right = max(cx, x0), min(cx + tw, x0 + ZOOM)
        local top, bottom = max(cy, y0), min(cy + th, y0 + ZOOM)
        if right > left and bottom > top then
            local piece = map:CreateTexture(nil, "BACKGROUND", nil, 1)
            piece:SetTexture(file, nil, nil, "TRILINEAR")
            piece:SetTexCoord((left - cx) / tw, (right - cx) / tw, (top - cy) / th, (bottom - cy) / th)
            piece:SetSize((right - left) * k, (bottom - top) * k)
            piece:SetPoint("TOPLEFT", (left - x0) * k, -(top - y0) * k)
            piece:AddMaskTexture(mask)
        end
    end
end

-- A button on the edge as LibDBIcon makes one: its round background, the icon, and the gold ring.
local function newEdgeButton(map, icon)
    local button = CreateFrame("Button", nil, map)
    button:SetSize(31, 31)
    button:SetFrameLevel(map:GetFrameLevel() + 8)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(24, 24)
    background:SetPoint("CENTER")
    local picture = button:CreateTexture(nil, "ARTWORK")
    picture:SetTexture(icon)
    picture:SetSize(18, 18)
    picture:SetPoint("CENTER")
    picture:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT")
    return button
end

-- LibDBIcon's place for a button at `angle` degrees round a map of `shape`: on the circle, or, on
-- a square, pushed out to the square's edge (its updatePosition, with every quarter of a square
-- map square). A look-alike: the real buttons are the addons'.
local function placeOnEdge(button, map, angle, shape)
    local x, y = cos(rad(angle)), sin(rad(angle))
    local w = MAP / 2 + EDGE_RADIUS
    if shape == "SQUARE" then
        local diagonal = sqrt(2 * w * w) - 10
        x = max(-w, min(x * diagonal, w))
        y = max(-w, min(y * diagonal, w))
    else
        x, y = x * w, y * w
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", map, "CENTER", x, y)
end

-- A button of Blizzard's header row: its round dark back and its icon.
local function newHeaderButton(parent, atlas, w, h)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(w, h)
    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    if not art(back, "ui-hud-minimap-button") then
        back:SetColorTexture(0, 0, 0, 0.6)
    end
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    if art(icon, atlas) then
        icon:SetSize(w - 4, h - 4)
    end
    return button
end

-- The ring's size as Camelot's UpdateMinimapConfig gives it: the atlas's own, else Mainline's.
local function ringSize()
    local info = Frames.HasAtlas(RING_ATLAS) and C_Texture.GetAtlasInfo(RING_ATLAS)
    local w, h = info and tonumber(info.width), info and tonumber(info.height)
    if w and h and w > 0 and h > 0 then
        return w, h
    end
    return RING_W, RING_H
end

local function build(stage, frame)
    local ringW, ringH = ringSize()
    local cluster = CreateFrame("Frame", nil, frame)
    cluster:SetScale(SCALE)
    cluster:SetSize(ringW + CLUSTER_PAD, HEADER + HEADER_GAP + ringH)
    cluster:SetPoint("CENTER", frame, "CENTER", 0, 0)
    local base = cluster:GetFrameLevel()

    -- The map, the ring centered on it.
    local map = CreateFrame("Frame", nil, cluster)
    map:SetSize(MAP, MAP)
    map:SetFrameLevel(base + 1)
    map:SetPoint("CENTER", cluster, "TOPRIGHT", -ringW / 2, -(HEADER + HEADER_GAP + ringH / 2))
    local mask = map:CreateMaskTexture()
    mask:SetAllPoints()
    local fill = map:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(FILL[1], FILL[2], FILL[3])
    fill:AddMaskTexture(mask)
    -- The ground as the minimap itself draws it, where the client has the tile; else the zone's
    -- map art.
    local ground = map:CreateTexture(nil, "BACKGROUND", nil, 2)
    ground:SetAllPoints()
    if ground:SetTexture(TERRAIN, nil, nil, "TRILINEAR") then
        ground:AddMaskTexture(mask)
    else
        ground:Hide()
        drawMapArt(map, mask)
    end
    local arrow = map:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(24, 24)
    arrow:SetPoint("CENTER")
    art(arrow, "minimaparrow", "Interface\\Minimap\\MinimapArrow")
    ---Masks the sample map as Minimap:SetMaskTexture does: an atlas, or a file.
    ---@param name string
    function map.SetMaskTexture(_, name)
        if Frames.HasAtlas(name) then
            mask:SetAtlas(name)
        else
            mask:SetTexture(name, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        end
    end
    stage.minimap = map
    stage.roundMask = Frames.FirstAtlas(MASKS[1], MASKS[2]) or MASK_FILE

    local ringFrame = CreateFrame("Frame", nil, cluster)
    ringFrame:SetAllPoints(cluster)
    ringFrame:SetFrameLevel(base + 3)
    local ring = ringFrame:CreateTexture(nil, "ARTWORK")
    ring:SetSize(ringW, ringH)
    ring:SetPoint("CENTER", map, "CENTER")
    if not art(ring, RING_ATLAS) then
        -- A plain gold rim under the map's edge instead.
        ring:SetDrawLayer("BACKGROUND")
        ring:SetSize(MAP + 8, MAP + 8)
        ring:SetColorTexture(0.55, 0.45, 0.2)
        local rim = ringFrame:CreateMaskTexture()
        rim:SetAllPoints(ring)
        rim:SetTexture(MASK_FILE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        ring:AddMaskTexture(rim)
        ringFrame:SetFrameLevel(base)
    end
    stage.art = { ring }

    -- The header row: the zone's name with tracking at its left and the calendar at its right.
    local header = CreateFrame("Frame", nil, cluster)
    header:SetSize(ZONE_W, HEADER)
    header:SetFrameLevel(base + 5)
    header:SetPoint("TOP", map, "TOP", 0, (ringH - MAP) / 2 + HEADER_GAP + HEADER)
    local strip = header:CreateTexture(nil, "BACKGROUND")
    strip:SetAllPoints()
    strip:SetColorTexture(0, 0, 0, 0.55)
    local zone = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    zone:SetPoint("CENTER")
    zone:SetWidth(ZONE_W - 8)
    zone:SetWordWrap(false)
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(ZONE)
    zone:SetText(info and info.name or "")
    local tracking = newHeaderButton(header, "ui-hud-minimap-tracking-up", 20, 20)
    tracking:SetPoint("RIGHT", header, "LEFT", -2, 0)
    local day = tonumber(date("%d")) or 1
    local calendar = newHeaderButton(header, "ui-hud-calendar-" .. day .. "-up", 24, 22)
    calendar:SetPoint("LEFT", header, "RIGHT", 2, 0)

    -- The mail row, hung under the zone name's left end as Blizzard's is.
    local mail = CreateFrame("Frame", nil, cluster)
    mail:SetSize(32, 24)
    mail:SetFrameLevel(base + 6)
    mail.MailFrame = CreateFrame("Frame", nil, mail)
    mail.MailFrame:SetAllPoints()
    local icon = mail.MailFrame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 15)
    icon:SetPoint("TOPLEFT")
    if not art(icon, "ui-hud-minimap-mail-up") then
        icon:SetTexture("Interface\\Minimap\\Tracking\\Mailbox")
    end
    mail.MailFrame.MailIcon = icon
    stage.mail = mail
    stage.mailHome = function()
        mail:ClearAllPoints()
        mail:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 2, -2)
    end

    -- The zoom buttons, shown while the mouse is over the map.
    local zoom = CreateFrame("Frame", nil, map)
    zoom:SetSize(17, 28)
    zoom:SetFrameLevel(map:GetFrameLevel() + 6)
    zoom:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", -14, 14)
    local zoomIn = zoom:CreateTexture(nil, "ARTWORK")
    zoomIn:SetSize(17, 17)
    zoomIn:SetPoint("TOP")
    art(zoomIn, "ui-hud-minimap-zoom-in", "Interface\\Minimap\\UI-Minimap-ZoomInButton-Up")
    local zoomOut = zoom:CreateTexture(nil, "ARTWORK")
    zoomOut:SetSize(17, 9)
    zoomOut:SetPoint("BOTTOM")
    art(zoomOut, "ui-hud-minimap-zoom-out", "Interface\\Minimap\\UI-Minimap-ZoomOutButton-Up")
    stage.zoom = zoom

    local addon = {}
    for index, angle in ipairs(ADDON_ANGLES) do
        addon[index] = newEdgeButton(map, ADDON_ICONS[index])
        addon[index].angle = angle
    end
    local own = newEdgeButton(map, ns.icon)
    own.angle = OWN_ANGLE
    stage.buttons = { addon = addon, own = { own }, blizzard = { tracking, calendar } }
    stage.edge = { addon[1], addon[2], own }

    -- The mouse over the minimap (`stage.mouse`) is Mouse Over too: the buttons, which take the
    -- mouse themselves, are asked with it.
    ns.Previews.FollowMouse(stage, cluster)
end

-- The minimap as Blizzard draws it: round in its ring, the mail under the zone's name, every button
-- seen, Forever++'s while its Minimap Button is on, and the zoom buttons under the mouse.
local function reset(stage)
    stage.minimap:SetMaskTexture(stage.roundMask)
    for _, texture in ipairs(stage.art) do
        texture:SetAlpha(1)
    end
    stage.shape = "ROUND"
    stage.mailHome()
    for _, list in pairs(stage.buttons) do
        for _, button in ipairs(list) do
            button:SetAlpha(1)
        end
    end
    stage.buttons.own[1]:SetShown(ns.Providers.Get("minimapButton") ~= nil)
    stage.zoom:SetShown(stage.situation.mouseover and true or false)
end

-- The buttons on the edge, where LibDBIcon puts them for the shape the modules left.
local function after(stage)
    for _, button in ipairs(stage.edge) do
        placeOnEdge(button, stage.minimap, button.angle, stage.shape)
    end
end

ns.Previews.NewStage("minimap", {
    tab = ns.L.SECTION_MINIMAP,
    width = WIDTH,
    height = HEIGHT,
    situations = {
        { "mouseover", L.PREVIEW_MOUSEOVER, false },
    },
    build = build,
    reset = reset,
    after = after,
})

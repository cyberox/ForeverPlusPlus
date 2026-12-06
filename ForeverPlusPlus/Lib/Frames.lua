-- Small frame helpers modules share: probing for Blizzard art and templates, the box tooltips are
-- drawn in and a box of it whose border (the tooltip's, or the player frame's bronze rim), its
-- size, and background a player sets, our portrait windows and Escape closing them, Blizzard's panel button, saving and
-- putting back a frame's anchors, red text in the error frame, a line in the raid warning's look,
-- running something once after a burst of calls, a throttled OnUpdate, a timer that waits for one
-- run at a time, and whether the player is in combat or moving.
local _, ns = ...

local select, ipairs, tinsert, CreateFrame, C_Timer = select, ipairs, table.insert, CreateFrame, C_Timer
local pcall, UIParent, format = pcall, UIParent, string.format
local setmetatable, type, unpack, InCombatLockdown = setmetatable, type, unpack, InCombatLockdown
local min, max = math.min, math.max
local getmetatable, hooksecurefunc = getmetatable, hooksecurefunc

local L = ns.L

local Frames = {}
ns.Frames = Frames

---Whether this client has an atlas. Probe: atlas names change between builds.
---@param name string
---@return boolean
function Frames.HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) and true or false
end

---The first atlas in the list this client has, or nil.
---@param ... string atlas names, best first
---@return string?
function Frames.FirstAtlas(...)
    for i = 1, select("#", ...) do
        local name = select(i, ...)
        if Frames.HasAtlas(name) then
            return name
        end
    end
end

---Shows a texture as an atlas where this client has it, else as a file (when one is given).
---@param texture table
---@param atlas? string
---@param file? string|number
---@return boolean atlas whether the atlas was used
function Frames.SetArt(texture, atlas, file)
    if atlas and Frames.HasAtlas(atlas) then
        texture:SetAtlas(atlas)
        return true
    end
    if file then
        texture:SetTexture(file)
    end
    return false
end

---Whether this client has a Blizzard template (Mainline's).
---@param name string
---@return boolean
function Frames.HasTemplate(name)
    return C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo(name) and true
        or false
end

---A frame in one of Blizzard's box templates (a tooltip's, a dialog's border), or the older
---tooltip backdrop where this client doesn't have the template.
---@param parent table
---@param template string
---@return table
function Frames.TemplateBox(parent, template)
    local hasTemplate = Frames.HasTemplate(template)
    local box = CreateFrame("Frame", nil, parent, hasTemplate and template or "BackdropTemplate")
    if not hasTemplate and box.SetBackdrop and BACKDROP_TOOLTIP_16_16_5555 then
        box:SetBackdrop(BACKDROP_TOOLTIP_16_16_5555)
        box:SetBackdropColor(0, 0, 0, 0.8)
    end
    -- A border template comes pinned to every edge of its parent (NineSlicePanelTemplate's
    -- setAllPoints), which would stretch the box to the parent's far edges under the caller's points.
    box:ClearAllPoints()
    return box
end

---A frame in the box Blizzard draws tooltips in, or the older tooltip backdrop where this client
---doesn't have the template.
---@param parent table
---@return table
function Frames.TooltipBox(parent)
    return Frames.TemplateBox(parent, "TooltipBackdropTemplate")
end

-- A styled box's look: box -> { colors = { r, g, b, br, bg, bb } (its own colors, as its template
-- drew them or the caller gave), style, size (as StyleBox last set them) }.
local boxes = setmetatable({}, { __mode = "k" })

local fitBorder -- below, with the looks

---A box whose look a player can change live (`Frames.StyleBox`): the thin tooltip border and dark,
---partly see-through background of TooltipBorderedFrameTemplate. That template is
---TooltipBackdropTemplate, the box regular tooltips are drawn in, with its background at 80%
---instead of 100% (SharedTooltipTemplates.xml, forever branch): the same art, so one box covers
---both looks. Its border and background are the NineSlice's own pieces, recolored, never replaced.
---The Player Frame look draws its own rim and a black fill instead (`Frames.StyleBox`).
---`colors` gives the box other colors than the template's: `background` and `border`, each
---{ r, g, b }; a `background` given is the fill's color in either look.
---@param parent table
---@param colors? { background: number[]?, border: number[]? }
---@return table
function Frames.StyledBox(parent, colors)
    local box = Frames.TemplateBox(parent, "TooltipBorderedFrameTemplate")
    local r, g, b, br, bg, bb = 0, 0, 0, 1, 1, 1
    if box.GetBackdropColor then
        r, g, b = box:GetBackdropColor()
    end
    if box.GetBackdropBorderColor then
        br, bg, bb = box:GetBackdropBorderColor()
    end
    if colors and colors.background then
        r, g, b = unpack(colors.background)
    end
    if colors and colors.border then
        br, bg, bb = unpack(colors.border)
    end
    boxes[box] = {
        colors = { r or 0, g or 0, b or 0, br or 1, bg or 1, bb or 1 }, size = 100,
        ownBackground = colors and colors.background and true or false,
    }
    -- Border Size's pieces are fitted to the box's size, which a module may set after styling it.
    box:HookScript("OnSizeChanged", function(self)
        fitBorder(self)
    end)
    return box
end

-- The Player Frame look: Forever's own thin bronze rim, the one round its player frame's bars and
-- its cast bar, from the square `Professions-Slot-Frame` (art `profession-square-frame-c60`, 40x40,
-- atlas 4058, build 1.60.1.71139, wago.tools). An atlas is looked up by its element's name, not
-- its member's: GetAtlasInfo finds `Professions-Slot-Frame`, not `profession-square-frame-c60`.
-- That square is lit from the top left, a darker shadow inside its right and bottom, so stretched
-- whole round a wide box its right looked odd (a player's screenshot, 2026-11-30); the cast bar's
-- frame, tried next, is a flat line. So the rim is the square's top left quarter only: its corner
-- kept whole, its top and left edges stretched, and both mirrored for the other corners and edges,
-- eight pieces of the one file by texture coordinates. The background is a plain fill inside the
-- rim, so it never shows past the cut corners.
local HUD_RIM = "Professions-Slot-Frame"
local HUD_MARGIN = 8 -- the square's pixels kept whole at a corner: rim, shadow, and cut corner
-- The corners darkened to the edges' brightness: the top left corner is the square's lit one, its
-- rim about 230 bright where the middle of its top edge, which the edges stretch, is about 184.
local HUD_CORNER_SHADE = 0.8
-- The Player Frame look's background: black, what the player frame's bars sit on (its health bar's
-- own Background is BLACK_FONT_COLOR, PlayerFrame.xml, forever branch; GlobalColor 35, 0xFF000000,
-- wowf, wago.tools). The template's color is the tooltip's TOOLTIP_DEFAULT_BACKGROUND_COLOR
-- (GlobalColor 79, 0xFF171730: 0.09, 0.09, 0.19), a dark blue that never matched the player frame
-- however solid (a player's screenshot, 2026-12-01).
local HUD_BACKGROUND = { 0, 0, 0 }

---The background color of a styled box in a look: the caller's own when it gave one
---(`Frames.StyledBox`'s `colors.background`), else black in the Player Frame look ("hud") and the
---template's, the tooltip's dark blue, in the tooltip's.
---@param style string "hud" or "tooltip", the look drawn
---@param own boolean whether the caller gave the box its own background color
---@param r number the box's color: the caller's, or the template's
---@param g number
---@param b number
---@return number r, number g, number b
function Frames.BoxBackground(style, own, r, g, b)
    if style == "hud" and not own then
        return HUD_BACKGROUND[1], HUD_BACKGROUND[2], HUD_BACKGROUND[3]
    end
    return r, g, b
end

-- Border Size. In either look the border ends this far in from the box's edge: the rim's inner
-- edge, where the fill under it starts, and the tooltip's, whose Center starts 3 px in (its 7 px
-- corners less the 4 px Center reaches under them: TooltipDefaultLayout, NineSliceLayouts.lua,
-- forever branch). A size keeps that edge where it is, so a thicker border grows out from the box
-- and what a module put inside keeps its room, and 100% is the box as it always was.
local BORDER_EDGE = 3
local TOOLTIP_CORNER = 7 -- the tooltip's corner pieces, px (tooltip-nineslice-corner*, build 1.60.1.71139)

-- box -> { rim, fill, pieces, info } once made, or false where this client can't draw the look.
local hudArt = setmetatable({}, { __mode = "k" })

-- The rim's eight pieces on `rim` (a frame over the box), from the atlas `info`, placed; their
-- sizes and texture coordinates are layoutRim's.
local function buildRim(rim, info)
    local pieces = {}
    for _, name in ipairs({ "tl", "tr", "bl", "br", "top", "bottom", "left", "right" }) do
        local tex = rim:CreateTexture(nil, "BORDER")
        tex:SetTexture(info.file or info.filename)
        pieces[name] = tex
    end
    for _, corner in ipairs({ pieces.tl, pieces.tr, pieces.bl, pieces.br }) do
        corner:SetVertexColor(HUD_CORNER_SHADE, HUD_CORNER_SHADE, HUD_CORNER_SHADE)
    end
    pieces.tl:SetPoint("TOPLEFT")
    pieces.tr:SetPoint("TOPRIGHT")
    pieces.bl:SetPoint("BOTTOMLEFT")
    pieces.br:SetPoint("BOTTOMRIGHT")
    -- The edges run between the corners.
    pieces.top:SetPoint("TOPLEFT", pieces.tl, "TOPRIGHT")
    pieces.top:SetPoint("BOTTOMRIGHT", pieces.tr, "BOTTOMLEFT")
    pieces.bottom:SetPoint("TOPLEFT", pieces.bl, "TOPRIGHT")
    pieces.bottom:SetPoint("BOTTOMRIGHT", pieces.br, "BOTTOMLEFT")
    pieces.left:SetPoint("TOPLEFT", pieces.tl, "BOTTOMLEFT")
    pieces.left:SetPoint("BOTTOMRIGHT", pieces.bl, "TOPRIGHT")
    pieces.right:SetPoint("TOPLEFT", pieces.tr, "BOTTOMLEFT")
    pieces.right:SetPoint("BOTTOMRIGHT", pieces.br, "TOPRIGHT")
    return pieces
end

-- The rim at `scale` round `box`: its frame moved out so its inner edge stays BORDER_EDGE in, and
-- its corners HUD_MARGIN * scale square. Where the box is too short (or narrow) for two corners
-- that size, each is cut short on its inner side, the shadow and clear middle going first, as
-- Blizzard's NineSliceUtil.UpdateCornerCropping does for a short tooltip: the rim keeps its
-- thickness and the corners never overlap. At 100% on any box this is the rim as it always was.
local function layoutRim(art, box, scale)
    local out = BORDER_EDGE * (scale - 1)
    art.rim:ClearAllPoints()
    art.rim:SetPoint("TOPLEFT", box, "TOPLEFT", -out, out)
    art.rim:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", out, -out)
    local margin = HUD_MARGIN * scale
    local width, height = box:GetSize()
    local cw, ch = margin, margin
    if width and width > 0 then
        cw = max(0, min(margin, width / 2 + out))
    end
    if height and height > 0 then
        ch = max(0, min(margin, height / 2 + out))
    end
    local info, p = art.info, art.pieces
    local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    -- The corner's width and height in texture coordinates: the square's top left quarter's
    -- HUD_MARGIN pixels, or what's left of them when cut short.
    local cu = (r - l) * HUD_MARGIN / info.width * cw / margin
    local cv = (b - t) * HUD_MARGIN / info.height * ch / margin
    local mu, mv = (l + r) / 2, (t + b) / 2 -- the middle of the top and left edges
    -- The corners: the top left, and it mirrored (coordinates given right to left flip it).
    p.tl:SetTexCoord(l, l + cu, t, t + cv)
    p.tr:SetTexCoord(l + cu, l, t, t + cv)
    p.bl:SetTexCoord(l, l + cu, t + cv, t)
    p.br:SetTexCoord(l + cu, l, t + cv, t)
    for _, corner in ipairs({ p.tl, p.tr, p.bl, p.br }) do
        corner:SetSize(cw, ch)
    end
    -- The edges: a thin strip from the middle of the top and left edges, stretched.
    p.top:SetTexCoord(mu, mu, t, t + cv)
    p.bottom:SetTexCoord(mu, mu, t + cv, t)
    p.left:SetTexCoord(l, l + cu, mv, mv)
    p.right:SetTexCoord(l + cu, l, mv, mv)
end

local function hudParts(box)
    local art = hudArt[box]
    if art ~= nil then
        return art
    end
    hudArt[box] = false
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(HUD_RIM)
    if not (info and (info.file or info.filename) and info.width and info.width > 0) then
        return false
    end
    local rim = CreateFrame("Frame", nil, box)
    local fill = box:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", BORDER_EDGE, -BORDER_EDGE)
    fill:SetPoint("BOTTOMRIGHT", -BORDER_EDGE, BORDER_EDGE)
    art = { rim = rim, fill = fill, info = info, pieces = buildRim(rim, info) }
    hudArt[box] = art
    return art
end

-- The tooltip's border at `scale`: the box's own NineSlice (the template's child of our frame)
-- scaled, which sizes each piece by its atlas, and moved out so its inner edge stays BORDER_EDGE
-- in. Its pieces are Blizzard's, left as they are, so a box too short for two corners that size
-- gets the largest size that fits instead (never less than 100%).
local function layoutTooltip(box, scale)
    local slice = box.NineSlice
    if not (slice and slice.SetScale) then
        return -- the older backdrop, which has no pieces to scale
    end
    if scale > 1 then
        local width, height = box:GetSize()
        local least = min(width or 0, height or 0)
        if least > 0 then
            -- Two corners of TOOLTIP_CORNER * scale in the box grown by BORDER_EDGE * (scale - 1)
            -- each side.
            local fits = (least - 2 * BORDER_EDGE) / (2 * TOOLTIP_CORNER - 2 * BORDER_EDGE)
            scale = max(1, min(scale, fits))
        end
    end
    -- In the NineSlice's own units, which its scale divides.
    local out = BORDER_EDGE * (scale - 1) / scale
    slice:SetScale(scale)
    slice:ClearAllPoints()
    slice:SetPoint("TOPLEFT", box, "TOPLEFT", -out, out)
    slice:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", out, -out)
end

-- Fits the border in use to the box's size and Border Size, after StyleBox or a change of size.
function fitBorder(box)
    local state = boxes[box]
    if not state then
        return
    end
    local scale = (state.size or 100) / 100
    local art = state.style == "hud" and hudArt[box]
    if art then
        layoutRim(art, box, scale)
    else
        layoutTooltip(box, scale)
    end
end

---Shows a styled box's border or not, and its background at an opacity, in its template's colors.
---With `style` "hud" the border is the player frame's thin bronze rim instead of the tooltip's,
---on a black background (`Frames.BoxBackground`), where this client has the art; otherwise, and
---with any other style, the tooltip's. `size` makes
---the border thicker or thinner; it grows out from the box, so what's inside keeps its room.
---@param box table from Frames.StyledBox
---@param border boolean
---@param opacity number percent, 0 to 100
---@param style? string "hud" or "tooltip" (the default), from Frames.BorderStyleOption
---@param size? number percent, 100 (the default) the border as the art draws it, from Frames.BorderSizeOption
function Frames.StyleBox(box, border, opacity, style, size)
    local state = boxes[box]
    if not state then
        return
    end
    local colors = state.colors
    local hud = style == "hud" and hudParts(box)
    state.style = hud and "hud" or "tooltip"
    state.size = size or 100
    local made = hudArt[box]
    if made then
        made.rim:SetShown(hud and border and true or false)
        local r, g, b = Frames.BoxBackground("hud", state.ownBackground, colors[1], colors[2], colors[3])
        made.fill:SetColorTexture(r, g, b, opacity / 100)
        made.fill:SetShown(hud and true or false)
    end
    if box.SetBackdropColor then
        box:SetBackdropColor(colors[1], colors[2], colors[3], hud and 0 or opacity / 100)
    end
    if box.SetBackdropBorderColor then
        box:SetBackdropBorderColor(colors[4], colors[5], colors[6], not hud and border and 1 or 0)
    end
    fitBorder(box)
end

local withExtra = ns.OptionWith

-- Each option helper here takes the module's key and `extra`, fields laid over the option
-- (`section`, `requires`, `shown`, `added`, or a `name` or `description` of its own).

---A styled box's Border checkbox: its border, in the look Border Style picks, on or off. Default
---it to true.
---@param key string the module's option key
---@param extra? table
---@return table option
function Frames.BorderOption(key, extra)
    return withExtra({
        key = key, name = L.FRAMES_BORDER, description = L.FRAMES_BORDER_ANY_DESC,
    }, extra)
end

---A styled box's Border Style dropdown: "hud", the player frame's thin bronze rim, or "tooltip",
---the tooltip's thin border. Nest it under the Border checkbox.
---@param key string the module's option key
---@param extra? table
---@return table option
function Frames.BorderStyleOption(key, extra)
    return withExtra({
        key = key, name = L.FRAMES_BORDER_STYLE, description = L.FRAMES_BORDER_STYLE_DESC,
        choices = {
            { "hud", L.FRAMES_BORDER_STYLE_HUD },
            { "tooltip", L.FRAMES_BORDER_STYLE_TOOLTIP },
        },
        -- Greyed out where this client hasn't the rim's art, rather than both choices drawing
        -- the tooltip's border.
        available = function()
            return Frames.HasAtlas(HUD_RIM)
        end,
        needs = L.SETTINGS_NEEDS_CLIENT,
    }, extra)
end

---A styled box's Border Size slider: 50 to 200 percent, in steps of 10, as Edit Mode's scale.
---Default it to 100, the border as the art draws it, and nest it under the Border checkbox.
---@param key string the module's option key
---@param extra? table
---@return table option
function Frames.BorderSizeOption(key, extra)
    return withExtra(withExtra({
        key = key, name = L.FRAMES_BORDER_SIZE, description = L.FRAMES_BORDER_SIZE_DESC,
    }, Frames.SCALE), extra)
end

---A styled box's Background Opacity slider: 0 to 100 percent, in steps of 5. Default it to 80,
---TooltipBorderedFrameTemplate's own.
---@param key string the module's option key
---@param extra? table
---@return table option
function Frames.BackgroundOption(key, extra)
    return Frames.OpacityOption(key, withExtra({
        name = L.FRAMES_BACKGROUND, description = L.FRAMES_BACKGROUND_DESC, min = 0,
    }, extra))
end

-- A size that follows something the game or the player sizes (a nameplate part, a frame's scale,
-- text on Blizzard's frames): 50 to 200 percent in steps of 10, as AGENTS.md's slider table says,
-- in Settings and in Edit Mode alike (EditMode.Scale).
Frames.SCALE = { min = 50, max = 200, step = 10, format = "%d%%" }

---A percent size slider with `Frames.SCALE`'s range and step, named for what it sizes: give it a
---`name` and `description` in `extra`.
---@param key string the module's option key
---@param extra table its `name` and `description`, and more fields (`section`, `requires`, `added`)
---@return table option
function Frames.ScaleOption(key, extra)
    return withExtra(withExtra({ key = key }, Frames.SCALE), extra)
end

---An opacity slider: a percent in steps of 5, 10 to 100 unless `extra` gives its own `min` or `max`
---(each stops where the thing would vanish or look unchanged), named for what it fades: give it a
---`name` and `description` in `extra`.
---@param key string the module's option key
---@param extra table its `name` and `description`, and more fields (`section`, `requires`, `min`)
---@return table option
function Frames.OpacityOption(key, extra)
    return withExtra({ key = key, min = 10, max = 100, step = 5, format = "%d%%" }, extra)
end

-- The fields of BoxOptions' `extra` that are for one of its options, not all.
local BOX_OWN = { border = true, style = true, background = true }

---A styled box's look as one group for `ns.Options`, the same set and order on every box: Border,
---Border Style and Border Size nested under it, then Background Opacity. Keyed `border`,
---`borderStyle`, `borderSize`, and `background`, or `fooBorder`, `fooBorderStyle`,
---`fooBorderSize`, and `fooBackground` for the prefix "foo". Defaults: true, "tooltip" (or
---"hud"), 100, and 80. `extra`'s fields go on all of them (`section`, `requires`, `shown`,
---`added`), but Border Style and Border Size always require the Border. On one only:
---`extra.border` (the checkbox), `extra.style` (Border Style and Border Size, which go together),
---and `extra.background` (its own `key` or range), or `background = false` for a box whose
---background the module offers another way.
---@param prefix? string nil or "" for the plain keys
---@param extra? table
---@return table group
function Frames.BoxOptions(prefix, extra)
    extra = extra or {}
    local function keyOf(name)
        return ns.Prefixed.Key(prefix, name)
    end
    local all = ns.FieldsExcept(extra, BOX_OWN)
    local border = keyOf("border")
    local nested = withExtra(withExtra({}, all), { requires = border })
    local group = {
        withExtra(Frames.BorderOption(border, all), extra.border),
        withExtra(Frames.BorderStyleOption(keyOf("borderStyle"), nested), extra.style),
        withExtra(Frames.BorderSizeOption(keyOf("borderSize"), nested), extra.style),
    }
    if extra.background ~= false then
        group[#group + 1] = withExtra(Frames.BackgroundOption(keyOf("background"), all),
            extra.background)
    end
    return group
end

---Lets Escape close one of our windows, the way Blizzard's own windows close: its name goes in
---UISpecialFrames, which the game menu key hides first. Blizzard reads the list through
---securecall, so our entry taints nothing, and it skips hidden frames, so Escape still opens the
---game menu while the window is closed. The frame needs a global name.
---@param frame table a named frame
function Frames.CloseOnEscape(frame)
    local name = frame:GetName()
    if not (name and UISpecialFrames) then
        return
    end
    for _, special in ipairs(UISpecialFrames) do
        if special == name then
            return
        end
    end
    tinsert(UISpecialFrames, name)
end

-- Where the player left a window, and how big, into the table its module keeps for it.
local function saveWindow(frame, opts)
    -- Saved here, not in the game's layout cache, which a moved named frame would go into.
    if frame.SetUserPlaced then
        frame:SetUserPlaced(false)
    end
    local layout = opts.layout and opts.layout()
    if not layout then
        return
    end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    layout.point, layout.relativePoint, layout.x, layout.y = point, relativePoint, x, y
    if opts.resize then
        layout.width, layout.height = frame:GetWidth(), frame:GetHeight()
    end
end

---What a saved size comes back as: within the bounds, or the default when none was saved.
---@param saved number?
---@param default number
---@param least number?
---@param most number?
---@return number
function Frames.WindowSize(saved, default, least, most)
    if type(saved) ~= "number" then
        return default
    end
    if least and saved < least then
        return least
    end
    if most and saved > most then
        return most
    end
    return saved
end

-- Blizzard's resize grip in the bottom right corner. Probe: Mainline's template.
local function addResizeGrip(frame, opts)
    local minWidth, minHeight, maxWidth, maxHeight = unpack(opts.resize)
    frame:SetResizable(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    end
    if not Frames.HasTemplate("PanelResizeButtonTemplate") then
        return
    end
    local grip = CreateFrame("Button", nil, frame, "PanelResizeButtonTemplate")
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(frame:GetFrameLevel() + 10)
    if grip.Init then
        pcall(grip.Init, grip, frame, minWidth, minHeight, maxWidth, maxHeight)
    end
    grip:HookScript("OnMouseUp", function()
        saveWindow(frame, opts)
    end)
end

-- What every window of ours does alike: dragged by any part of it, kept on the screen, closed by
-- Escape, and back where the player left it.
local function setUpWindow(frame, opts)
    frame:SetFrameStrata(opts.strata or "DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetScript("OnMouseDown", frame.StartMoving)
    frame:SetScript("OnMouseUp", function(self)
        self:StopMovingOrSizing()
        saveWindow(self, opts)
    end)
    Frames.CloseOnEscape(frame)

    local layout = opts.layout and opts.layout() or {}
    frame:ClearAllPoints()
    if layout.point then
        frame:SetPoint(layout.point, UIParent, layout.relativePoint or layout.point, layout.x or 0,
            layout.y or 0)
    else
        frame:SetPoint("CENTER")
    end
    local bounds = opts.resize or {}
    frame:SetSize(Frames.WindowSize(layout.width, opts.width, bounds[1], bounds[3]),
        Frames.WindowSize(layout.height, opts.height, bounds[2], bounds[4]))
    if opts.resize then
        addResizeGrip(frame, opts)
    end
end

---The frame of a PortraitWindow alone, in `parent`: Blizzard's frame with the addon's icon as its
---portrait and the title after the addon's name, with none of what makes it a window (dragging,
---a place kept, Escape). For a second one of a window in a Settings preview, built with the
---window's own code; give no `name` there. PortraitWindow makes its windows with it.
---@param parent table
---@param title string
---@param name? string a global name
---@return table frame
function Frames.PortraitFrame(parent, title, name)
    local ok, f = pcall(CreateFrame, "Frame", name, parent, "ButtonFrameTemplate")
    if not (ok and f) then
        f = CreateFrame("Frame", name, parent, "BasicFrameTemplateWithInset")
    end
    if f.SetPortraitToAsset then
        pcall(f.SetPortraitToAsset, f, ns.icon)
        -- Blizzard's portrait is 62 pixels square. The icon's emblem is about 52 of its 64 pixels
        -- wide, centered 32 across and 30 down; show it 54 pixels wide, so the icon's dark square
        -- border falls outside the circle. Centered at 30.5 across and 29 down (from the round
        -- mask's insets), it sat about a pixel high and a quarter left of the ring in game
        -- (2026-10-15, measured on a screenshot), so it's centered at 30.75 across and 30 down.
        if f.SetPortraitTexCoord then
            local perPixel = 52 / 64 / 54
            local left, top = 32 / 64 - 30.75 * perPixel, 30.25 / 64 - 30 * perPixel
            pcall(f.SetPortraitTexCoord, f, left, left + 62 * perPixel, top, top + 62 * perPixel)
        end
    end
    -- The addon's name in gray before the title, so the window says whose it is.
    local gray = ns.Colors.GRAY
    title = format(ns.L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title
        .. "|r", title)
    if f.SetTitle then
        f:SetTitle(title)
    elseif f.TitleText then
        f.TitleText:SetText(title)
    end
    return f
end

---One of our windows in Blizzard's frame with a portrait (the addon's icon), a sunken box, and a
---strip for buttons at the bottom, as the game's own lists use. Probe: an older template if this
---client doesn't have it. Named, so Escape closes it. It's dragged by any part of it, stays on
---the screen, and comes back where the player left it when its module gives `layout`.
---
---`layout` is a function, not the table: the module's saved data mustn't be kept past a profile
---switch. Give the table a default of `{}` in the module's defaults, which makes it data.
---@param name string the window's global name
---@param title string
---@param opts { width: number, height: number, strata: string?, layout: (fun(): table)?, resize: number[]? } `resize` is the least width and height, then the most, and adds Blizzard's grip
---@return table frame
function Frames.PortraitWindow(name, title, opts)
    local f = Frames.PortraitFrame(UIParent, title, name)
    setUpWindow(f, opts)
    return f
end

---Blizzard's sunken box behind a list or text, or a plain frame where the template is missing.
---@param parent table
---@return table
function Frames.Inset(parent)
    local ok, inset = pcall(CreateFrame, "Frame", nil, parent, "InsetFrameTemplate")
    if ok and inset then
        return inset
    end
    return CreateFrame("Frame", nil, parent)
end

---A list row's highlight or selection: Blizzard's Settings list atlas where it exists, a plain
---tint where not.
---@param row table
---@param layer string
---@param atlas string such as "Options_List_Active" or "Options_List_Hover"
---@param r number
---@param g number
---@param b number
---@param a number
---@return table texture
function Frames.RowTexture(row, layer, atlas, r, g, b, a)
    local texture = row:CreateTexture(nil, layer)
    texture:SetAllPoints()
    if Frames.HasAtlas(atlas) then
        texture:SetAtlas(atlas)
    else
        texture:SetColorTexture(r, g, b, a)
    end
    return texture
end

---A frame's anchor points, each { point, relativeTo, relativePoint, x, y }, to put back later
---with Frames.SetPoints (such as a Blizzard frame's own place before a module moves it).
---@param frame table
---@return table[] points empty when it has none
function Frames.GetPoints(frame)
    local points = {}
    for i = 1, frame:GetNumPoints() do
        points[i] = { frame:GetPoint(i) }
    end
    return points
end

---Puts back the anchor points Frames.GetPoints read.
---@param frame table
---@param points table[]
function Frames.SetPoints(frame, points)
    frame:ClearAllPoints()
    for _, p in ipairs(points) do
        frame:SetPoint(p[1], p[2], p[3], p[4], p[5])
    end
end

---Blizzard's red panel button, 22 high. `onClick` is called with no arguments; a button that
---needs `self` sets its own OnClick instead.
---@param parent table
---@param text string? set later when it changes
---@param width number
---@param onClick? function
---@return table button
function Frames.Button(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    if text then
        button:SetText(text)
    end
    if onClick then
        button:SetScript("OnClick", function() onClick() end)
    end
    return button
end

---Yellow text in the middle of the screen, the way the game says "Enemy Nameplates Turned Off"
---after its own key (Blizzard_FrameXML's Bindings: UIErrorsFrame:AddMessage in YELLOW_FONT_COLOR).
---@param text string?
function Frames.InfoMessage(text)
    if not (text and UIErrorsFrame) then
        return
    end
    local color = YELLOW_FONT_COLOR
    UIErrorsFrame:AddMessage(text, color.r, color.g, color.b)
end

---Red text in the middle of the screen, the way the game says "Not enough rage".
---@param text string?
function Frames.ErrorMessage(text)
    if not (text and UIErrorsFrame) then
        return
    end
    if UIErrorsFrame.AddExternalErrorMessage then
        UIErrorsFrame:AddExternalErrorMessage(text)
    else
        UIErrorsFrame:AddMessage(text, 1, 0.1, 0.1)
    end
end

-- The raid warning's look, for a line of a module's own. Blizzard's RaidWarningFrame (build 1.60.1,
-- Blizzard_RaidWarning/RaidWarning.lua on the `forever` branch) shows a raid warning in
-- GameFontNormalHuge at the top middle of the screen, its text growing from 20 to 30 pixels high in
-- 0.2 seconds and back in 0.4, held for 10 seconds, and faded out over 3. Its AddMessage isn't
-- called from here: it writes the frame's own message counter and then moves the private aura
-- warning anchor (RaidWarningUtil.UpdateCenterScreenAnchors), so our call would taint the next real
-- raid warning and move a protected anchor in combat. This is a frame of ours in the same look, at
-- the top of Blizzard's frame (which follows its place in Edit Mode).
local WARNING_IN, WARNING_GROW, WARNING_SHRINK = 0.2, 0.2, 0.4
local WARNING_HOLD, WARNING_OUT = 10, 3
local WARNING_POP = 1.5 -- 30 pixels high at the top of the pop, from 20
local warning -- the one line Frames.RaidWarning shows, made the first time

---A frame showing one line in the raid warning's look, hidden, with nothing animating it: the one
---Frames.RaidWarning shows, or a second one for a Settings preview. Write on it with
---Frames.SetRaidWarning.
---@param parent table
---@return table frame with `text`
function Frames.NewRaidWarning(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(1, 1)
    f:SetFrameStrata("HIGH")
    f.text = f:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    f.text:SetPoint("CENTER")
    f:Hide()
    return f
end

---Writes a line on a frame from Frames.NewRaidWarning, in the raid warning's color (ChatTypeInfo's
---RAID_WARNING, the player's own pick in chat settings) unless given another, and fits the frame
---to it.
---@param f table
---@param text string
---@param color? table with r, g, b
function Frames.SetRaidWarning(f, text, color)
    color = color or (ChatTypeInfo and ChatTypeInfo.RAID_WARNING) or { r = 1, g = 0.28, b = 0 }
    f.text:SetText(text)
    f.text:SetTextColor(color.r, color.g, color.b)
    local width, height = f.text:GetStringWidth(), f.text:GetStringHeight()
    if ns.IsNumber(width) and ns.IsNumber(height) then
        f:SetSize(max(1, width), max(1, height))
    end
end

-- The pop, the hold, and the fade of Frames.RaidWarning's frame.
local function animateWarning(f)
    local group = f:CreateAnimationGroup()
    local fadeIn = group:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(WARNING_IN)
    fadeIn:SetOrder(1)
    local grow = group:CreateAnimation("Scale")
    local shrink = group:CreateAnimation("Scale")
    if grow.SetScaleFrom and grow.SetScaleTo then
        grow:SetScaleFrom(1, 1)
        grow:SetScaleTo(WARNING_POP, WARNING_POP)
        grow:SetDuration(WARNING_GROW)
        grow:SetOrder(1)
        shrink:SetScaleFrom(WARNING_POP, WARNING_POP)
        shrink:SetScaleTo(1, 1)
        shrink:SetDuration(WARNING_SHRINK)
        shrink:SetOrder(2)
    end
    local fadeOut = group:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0)
    fadeOut:SetStartDelay(WARNING_HOLD)
    fadeOut:SetDuration(WARNING_OUT)
    fadeOut:SetOrder(3)
    group:SetScript("OnFinished", function()
        f:Hide()
    end)
    return group
end

---Shows `text` where and as the game shows a raid warning, for 13 seconds, replacing the line this
---showed before. Nothing of Blizzard's is called or changed (see above). No sound: the caller plays
---its own.
---@param text string?
---@param color? table with r, g, b
function Frames.RaidWarning(text, color)
    if not text then
        return
    end
    if not warning then
        warning = Frames.NewRaidWarning(UIParent)
        warning.group = animateWarning(warning)
    end
    warning:ClearAllPoints()
    if RaidWarningFrame then
        warning:SetPoint("TOP", RaidWarningFrame, "TOP")
    else
        warning:SetPoint("TOP", UIParent, "TOP", 0, -182)
    end
    warning.group:Stop()
    Frames.SetRaidWarning(warning, text, color)
    warning:SetAlpha(1)
    warning:Show()
    warning.group:Play()
end

-- Puts a timer in `module.timers`, which Core cancels when the module (or part) turns off.
local function own(module, timer)
    if module then
        local timers = module.timers
        if not timers then
            timers = {}
            module.timers = timers
        end
        timers[#timers + 1] = timer
    end
end

---Runs `fn` once, `delay` seconds after the first call (the next frame by default), however often
---it's called before then. For events that come in bursts. Give the module (or part) whose work it
---is: the Profiler page charges the run to it, and a queued run is dropped when it turns off (and
---doesn't happen while it's off). Make one per module at file load, not in OnEnable.
---@param fn function
---@param delay? number
---@param module? table
---@return function queue call to run `fn` soon
---@return function cancel drops a queued run
function Frames.Coalesce(fn, delay, module)
    if module then
        fn = ns.Profiler.Wrap(module, fn, ns.Profiler.SOURCE_DELAYED)
    end
    local timer
    local function run()
        timer = nil
        if module and not module.enabled then
            return
        end
        fn()
    end
    local function queue()
        if not timer then
            timer = C_Timer.NewTimer(delay or 0, run)
        end
    end
    local function cancel()
        if timer then
            timer:Cancel()
            timer = nil
        end
    end
    own(module, { Cancel = cancel })
    return queue, cancel
end

---An OnUpdate script that calls `fn(frame)` at most every `interval` seconds: look a few times a
---second instead of every frame.
---@param interval number seconds
---@param fn fun(frame: table)
---@return fun(frame: table, delta: number)
function Frames.Throttled(interval, fn)
    local elapsed = 0
    return function(frame, delta)
        elapsed = elapsed + delta
        if elapsed >= interval then
            elapsed = 0
            fn(frame)
        end
    end
end

---A hidden frame that calls `fn()` every `interval` seconds while it's shown, charged to `module`
---on the Profiler page. Show it to start watching and hide it to stop.
---@param module table
---@param interval number seconds
---@param fn function
---@return table frame
function Frames.Watcher(module, interval, fn)
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    frame:SetScript("OnUpdate", Frames.Throttled(interval, ns.Profiler.Wrap(module, fn)))
    return frame
end

---What the player is busy with, for a window that fades while they play: "combat" in combat,
---"moving" while they move (or fall, or fly), or nil when they stand still. A speed the game
---hides counts as standing still.
---@return string?
function Frames.PlayerActivity()
    if InCombatLockdown() then
        return "combat"
    end
    local speed = GetUnitSpeed and GetUnitSpeed("player")
    if ns.IsNumber(speed) and speed > 0 then
        return "moving"
    end
    if IsFalling and ns.IsTrue(IsFalling()) then
        return "moving"
    end
end

local Timer = {}
Timer.__index = Timer

---Runs `fn` in `seconds`, in place of the run waiting, if any.
---@param seconds number
---@param fn function
function Timer:Start(seconds, fn)
    self:Cancel()
    local handle
    local owner = self.module
    handle = C_Timer.NewTimer(seconds, function()
        if self.handle == handle then
            self.handle = nil
        end
        if owner and not owner.enabled then
            return -- turned off before Core could cancel it
        end
        local profiler = ns.Profiler
        if owner and profiler.recording then
            profiler.CallFrom(owner, profiler.SOURCE_TIMER, fn)
        else
            fn()
        end
    end)
    self.handle = handle
end

---Drops the run waiting, if any.
function Timer:Cancel()
    if self.handle then
        self.handle:Cancel()
        self.handle = nil
    end
end

---Whether a run is waiting.
---@return boolean
function Timer:IsPending()
    return self.handle ~= nil
end

---A timer that waits for one run at a time: `Start(seconds, fn)` replaces the run waiting,
---`Cancel()` drops it, and `IsPending()` says whether one is waiting. `fn` can start it again.
---Give the module (or part) whose work it is: the Profiler page charges it, Core cancels it when
---that turns off, and `fn` doesn't run while it's off. Without one, `Cancel` it in OnDisable.
---Make one per module at file load, not in OnEnable.
---@param module? table
---@return table timer
function Frames.Timer(module)
    local timer = setmetatable({ module = module }, Timer)
    own(module, timer)
    return timer
end

-- An alpha held on a frame ----------------------------------------------------------------------
-- A frame kept at an alpha for a while (a window while it's dragged), whoever else sets its alpha
-- meanwhile: Blizzard's movement fader sets the world map's every frame it shows. The frame's
-- SetAlpha is followed (a hook, once for a frame), and the held alpha set again right after each
-- call, through the widget's own SetAlpha under the hook.

local held = setmetatable({}, { __mode = "k" }) -- frame -> the alpha held on it
local before = setmetatable({}, { __mode = "k" }) -- frame -> its alpha before the hold
local followed = setmetatable({}, { __mode = "k" }) -- frame -> its own SetAlpha, once hooked

---Keeps a frame at `alpha` until `ReleaseAlpha`, whatever else sets its alpha meanwhile.
---@param frame table
---@param alpha number 0 to 1
function Frames.HoldAlpha(frame, alpha)
    local raw = followed[frame]
    if not raw then
        local meta = getmetatable(frame)
        local methods = meta and meta.__index
        raw = type(methods) == "table" and methods.SetAlpha or nil
        if not raw then
            return
        end
        followed[frame] = raw
        hooksecurefunc(frame, "SetAlpha", function(self)
            local keep = held[self]
            if keep then
                raw(self, keep)
            end
        end)
    end
    if held[frame] == nil then
        before[frame] = frame:GetAlpha()
    end
    held[frame] = alpha
    raw(frame, alpha)
end

---Lets a frame held by `HoldAlpha` go, back at the alpha it had.
---@param frame table
function Frames.ReleaseAlpha(frame)
    if held[frame] == nil then
        return
    end
    held[frame] = nil
    followed[frame](frame, before[frame] or 1)
    before[frame] = nil
end

---The alpha held on a frame, or nil: for code that sets the frame's alpha itself, to stand back.
---@param frame table
---@return number?
function Frames.HeldAlpha(frame)
    return held[frame]
end

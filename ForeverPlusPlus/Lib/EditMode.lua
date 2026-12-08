-- Edit Mode for our own frames, made to look and work like Blizzard's own system frames: while
-- the player is in Blizzard's Edit Mode, a frame registered here gets the same blue selection box,
-- which turns gold when clicked. It drags and snaps as Blizzard's do while Enable Snap is checked
-- (to Blizzard's frames, to our others, to the screen's edges and middle, and to the grid), and
-- opens a small dialog and a right-click menu (scale and reset position) like Blizzard's; while
-- the dialog is up, the arrow keys nudge the frame a pixel (ten with Shift). Edit Mode only places
-- and scales a frame: every option of a module, its scale too (ScaleOption), is on its Settings
-- page, where the panel's search finds it, and the dialog's slider reads and writes the same saved
-- value. Edit Mode has no way for an addon to add a frame
-- to its layouts (that needs its protected system code), so the position is the module's, not
-- part of an Edit Mode layout.
-- Nothing is hooked until a module registers a frame.
local _, ns = ...

local pairs, ipairs, type, pcall, setmetatable = pairs, ipairs, type, pcall, setmetatable
local abs, min, max = math.abs, math.min, math.max
local format = string.format
local CreateFrame, UIParent, hooksecurefunc = CreateFrame, UIParent, hooksecurefunc
local GetCursorPosition, GetPhysicalScreenSize = GetCursorPosition, GetPhysicalScreenSize
local Screenshot, wipe = Screenshot, wipe
local InCombatLockdown = InCombatLockdown

local L = ns.L
local call = ns.Call

local EditMode = {}
ns.EditMode = EditMode

local GOLD = { NORMAL_FONT_COLOR:GetRGB() }

-- frame -> { label, onMove, onChange, scale, reset, selection, grab while dragged, and module and
-- apply for RegisterModule's }
local registered = {}
-- Frames taken off (Unregister) -> their info, so registering one again reuses its selection box
-- instead of making another each time its module turns on.
local unregistered = setmetatable({}, { __mode = "k" })
local hooked = false
local selected -- the frame of ours that is selected, if any

---Whether Edit Mode is open. Probe: EditModeManagerFrame is Mainline's.
---@return boolean
function EditMode.IsActive()
    return EditModeManagerFrame and EditModeManagerFrame:IsShown() or false
end

-- Positions ---------------------------------------------------------------------------------------

-- Keeps a frame's box on the screen.
local function clamp(center, length, size)
    return max(length / 2, min(size - length / 2, center))
end

---Puts `frame` at an offset from the center of the screen, in screen units, whatever its own
---scale is, kept inside the screen like Blizzard's own frames. Modules use this for a frame that
---takes its scale itself. The offset given isn't changed, so a window made smaller for a while
---doesn't lose where the player put the frame.
---@param frame table
---@param x number
---@param y number
function EditMode.Place(frame, x, y)
    local scale = frame:GetScale()
    local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    x = clamp(x + width / 2, frame:GetWidth() * ratio, width) - width / 2
    y = clamp(y + height / 2, frame:GetHeight() * ratio, height) - height / 2
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end

local FIT_PAD = 4 -- room around fitted text, in the frame's units

---The size `EditMode.FitText` gives a frame: the text's measured size at `ratio` (the text's scale
---over the frame's), with `pad` around it. Text measured before its font has loaded reads as 0 tall
---on Forever, so the height is floored at the font's size; an empty string still leaves a box.
---@param width number the string's width, in its own units
---@param height number the string's height, in its own units
---@param fontSize number? the font's size, the least height
---@param ratio number the text's effective scale over the frame's
---@param pad? number room on each side, FIT_PAD when nil
---@return number width
---@return number height
function EditMode.FitSize(width, height, fontSize, ratio, pad)
    pad = pad or FIT_PAD
    width = max(width or 0, 1)
    height = max(height or 0, fontSize or 12)
    return width * ratio + pad * 2, height * ratio + pad * 2
end

---Sizes `frame` to hug `text`, one of its font strings (in a scaled child or not), with a little
---room around it, as Blizzard's own text frames are boxed in Edit Mode: so the box is as big as
---what shows, in any language, at any scale. Call it after the text, its font, or the scale
---changes. A frame anchored by its CENTER stays where it is. Only for text of ours: a secret
---string can't be measured.
---@param frame table
---@param text table a FontString
---@param pad? number room on each side, 4 when nil
function EditMode.FitText(frame, text, pad)
    local ratio = text:GetEffectiveScale() / frame:GetEffectiveScale()
    local _, size = text:GetFont()
    frame:SetSize(EditMode.FitSize(text:GetStringWidth(), text:GetStringHeight(), size, ratio, pad))
end

-- A frame's box in screen units: center, width, and height. Nil until the frame has a place.
local function box(frame)
    local cx, cy = frame:GetCenter()
    if not cx then
        return
    end
    local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return cx * ratio, cy * ratio, frame:GetWidth() * ratio, frame:GetHeight() * ratio
end

-- Moves `frame` to a center in screen units and hands the offset to its module to save.
local function moveTo(frame, info, cx, cy)
    local ux, uy = UIParent:GetCenter()
    local x, y = cx - ux, cy - uy
    EditMode.Place(frame, x, y)
    info.onMove(x, y)
end

-- Snapping ------------------------------------------------------------------------------------------
-- Our frames snap as Blizzard's own do (EditModeMagnetismManager, Blizzard_EditMode's
-- EditModeUtil.lua): only while Edit Mode's Enable Snap is checked, the frame following the mouse
-- freely while red lines show where it would snap, and snapping when it's let go. It snaps edge to
-- edge against the frame beside it (Blizzard's frames and ours), to the screen's edges and middle,
-- and to the grid's lines while the grid shows. Blizzard's frames don't snap to ours: that needs
-- ours in the manager's own table, which would taint every frame it then moves (see
-- docs/forever-api.md). Everything of Blizzard's here is only read.

local MAGNET_RANGE = 8 -- Blizzard's magnetismRange, in the screen's pixels at UI scale 1
local GUIDE_PIXELS = 1.5 -- the thickness of Blizzard's MagnetismPreviewLineTemplate

-- The corners of a rect { left, right, bottom, top }: each as its x side and y side.
local CORNERS = { { 1, 4 }, { 2, 4 }, { 1, 3 }, { 2, 3 } }

-- The nearest of the screen's lines and the grid's on one axis to a frame from `low` to `high`: its
-- edges to the screen's, its edges and middle to the screen's middle, and its edges and middle to
-- a grid line. Returns how far to move and the line.
local function screenLine(low, high, size, gridLines)
    local mid, best, line = (low + high) / 2, nil, nil
    local function try(from, to)
        local off = to - from
        if not best or abs(off) < abs(best) then
            best, line = off, to
        end
    end
    try(low, 0)
    try(high, size)
    try(mid, size / 2)
    try(low, size / 2)
    try(high, size / 2)
    for _, at in pairs(gridLines or {}) do
        try(low, at)
        try(high, at)
        try(mid, at)
    end
    return best, line
end

-- The nearest frame beside `rect` on one axis (1 for x, 2 for y): one that overlaps it on the
-- other axis and not on this one. Returns how far to move to touch it, the edge touched, and the
-- frame's rect.
local function besideFrame(rect, frames, axis)
    local low, high = axis == 1 and 1 or 3, axis == 1 and 2 or 4
    local otherLow, otherHigh = axis == 1 and 3 or 1, axis == 1 and 4 or 2
    local best, line, target
    for _, other in ipairs(frames) do
        if rect[otherHigh] >= other[otherLow] and rect[otherLow] <= other[otherHigh] then
            local off, at
            if other[high] < rect[low] then
                off, at = other[high] - rect[low], other[high]
            elseif other[low] > rect[high] then
                off, at = other[low] - rect[high], other[low]
            end
            if off and (not best or abs(off) < abs(best)) then
                best, line, target = off, at, other
            end
        end
    end
    return best, line, target
end

-- A corner of `rect` on a corner of `other` within reach, never the two opposite ones: the move
-- and the target corner's x and y, and how far it is (squared).
local function cornerOn(rect, other, range)
    if not other then
        return
    end
    local best, dx, dy, x, y
    for _, mine in ipairs(CORNERS) do
        for _, theirs in ipairs(CORNERS) do
            if mine[1] == theirs[1] or mine[2] == theirs[2] then
                local offX, offY = other[theirs[1]] - rect[mine[1]], other[theirs[2]] - rect[mine[2]]
                local distance = offX * offX + offY * offY
                if distance <= 2 * range * range and (not best or distance < best) then
                    best, dx, dy, x, y = distance, offX, offY, other[theirs[1]], other[theirs[2]]
                end
            end
        end
    end
    return dx, dy, x, y, best
end

---Where a dragged frame snaps, by Blizzard's own rules (EditModeMagnetismManager's
---GetMagneticFrameInfos): on each axis the nearest within `range` of the screen's edges and
---middle, the grid's lines, and the edge of a frame beside it. A corner of the frame beside it
---within reach wins; else both axes snap when both are the screen's or the grid's lines, and
---otherwise only the nearer one. Pure: every rect is `{ left, right, bottom, top }` in the
---screen's units, with the screen from 0 to `width` and 0 to `height`.
---@param rect number[] the dragged frame
---@param frames number[][] the frames it can snap against
---@param width number
---@param height number
---@param range number how near a line pulls, in the same units
---@param grid? { vertical: number[]?, horizontal: number[]? } the grid's lines while it shows
---@return number dx
---@return number dy
---@return number? lineX where to draw the vertical line, when it snaps on x
---@return number? lineY where to draw the horizontal line, when it snaps on y
function EditMode.Magnet(rect, frames, width, height, range, grid)
    local screenX, screenLineX = screenLine(rect[1], rect[2], width, grid and grid.vertical)
    local screenY, screenLineY = screenLine(rect[3], rect[4], height, grid and grid.horizontal)
    local frameX, frameLineX, besideX = besideFrame(rect, frames, 1)
    local frameY, frameLineY, besideY = besideFrame(rect, frames, 2)
    if frameX and abs(frameX) > range then
        frameX, besideX = nil, nil
    end
    if frameY and abs(frameY) > range then
        frameY, besideY = nil, nil
    end
    -- A corner first, of the nearer of the frames beside it on each axis.
    local cdx, cdy, cx, cy, cd = cornerOn(rect, besideX, range)
    local vdx, vdy, vx, vy, vd = cornerOn(rect, besideY, range)
    if vd and (not cd or vd <= cd) then
        cdx, cdy, cx, cy = vdx, vdy, vx, vy
    end
    if cdx then
        return cdx, cdy, cx, cy
    end
    -- The screen's lines come first and a frame takes over only when strictly nearer, as Blizzard
    -- lists the screen first.
    local x, lineX, onScreenX = screenX, screenLineX, true
    if abs(x) > range then
        x, lineX, onScreenX = nil, nil, false
    end
    if frameX and (not x or abs(frameX) < abs(x)) then
        x, lineX, onScreenX = frameX, frameLineX, false
    end
    local y, lineY, onScreenY = screenY, screenLineY, true
    if abs(y) > range then
        y, lineY, onScreenY = nil, nil, false
    end
    if frameY and (not y or abs(frameY) < abs(y)) then
        y, lineY, onScreenY = frameY, frameLineY, false
    end
    if x and y and onScreenX and onScreenY then
        return x, y, lineX, lineY
    elseif x and (not y or abs(x) < abs(y)) then
        return x, 0, lineX, nil
    elseif y then
        return 0, y, nil, lineY
    end
    return 0, 0
end

-- Whether Edit Mode's Enable Snap is checked. Snapping stays on where the client has no such box.
local function snapOn()
    local manager = EditModeManagerFrame
    if manager and type(manager.IsSnapEnabled) == "function" then
        return manager:IsSnapEnabled() and true or false
    end
    return true
end

-- A field of Blizzard's EditModeMagnetismManager when it's there and of `kind`, read only: its
-- systems that can be snapped to now (`magneticFrames`), its reach in pixels (`magnetismRange`),
-- and the grid's lines while the grid shows (`magneticGridLines`, `{ vertical, horizontal }` of
-- coordinates in UIParent's units).
local function magnetField(key, kind)
    local magnet = EditModeMagnetismManager
    local value = type(magnet) == "table" and magnet[key]
    return type(value) == kind and value or nil
end

-- A region's rect in the screen's units, or nil until it has one.
local function rectOf(region)
    local left, bottom, width, height = region:GetRect()
    if not left then
        return
    end
    local ratio = region:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return { left * ratio, (left + width) * ratio, bottom * ratio, (bottom + height) * ratio }
end

-- Blizzard's system frames a frame can snap to now: the ones its magnetism manager lists (shown
-- and highlighted in Edit Mode), else every registered one that shows, by its selection box as
-- Blizzard measures them. Only read, never written.
local function blizzardRects(list)
    local systems = magnetField("magneticFrames", "table")
    if systems then
        for system in pairs(systems) do
            local selection = type(system) == "table" and system.Selection
            local ok, rect = pcall(rectOf, selection)
            if selection and ok and rect then
                list[#list + 1] = rect
            end
        end
        return
    end
    local registeredSystems = EditModeManagerFrame and EditModeManagerFrame.registeredSystemFrames
    if type(registeredSystems) ~= "table" then
        return
    end
    for _, system in ipairs(registeredSystems) do
        local selection = type(system) == "table" and system.Selection
        if selection and system:IsVisible() and selection:IsShown() then
            local ok, rect = pcall(rectOf, selection)
            if ok and rect then
                list[#list + 1] = rect
            end
        end
    end
end

-- Where `frame` would snap now: the move, and the lines to draw.
local function magnetFor(frame)
    local cx, cy, width, height = box(frame)
    if not cx then
        return 0, 0
    end
    local frames = {}
    blizzardRects(frames)
    for other in pairs(registered) do
        if other ~= frame and other:IsVisible() then
            local ox, oy, ow, oh = box(other)
            if ox then
                frames[#frames + 1] = { ox - ow / 2, ox + ow / 2, oy - oh / 2, oy + oh / 2 }
            end
        end
    end
    local reach = magnetField("magnetismRange", "number") or MAGNET_RANGE
    return EditMode.Magnet({ cx - width / 2, cx + width / 2, cy - height / 2, cy + height / 2 }, frames,
        UIParent:GetWidth(), UIParent:GetHeight(), reach / UIParent:GetEffectiveScale(),
        magnetField("magneticGridLines", "table"))
end

local guideLayer -- a frame of ours the lines draw in, over the frames Edit Mode moves
local guides -- the two lines drawn where a frame would snap: { vertical, horizontal }

local function guide(index)
    if not guideLayer then
        guideLayer = CreateFrame("Frame", nil, UIParent)
        guideLayer:SetAllPoints()
        guideLayer:SetFrameStrata("DIALOG")
        guides = {}
    end
    if not guides[index] then
        local line = guideLayer:CreateTexture(nil, "OVERLAY")
        line:SetColorTexture(1, 0, 0, 1) -- Blizzard's preview line is red
        line:Hide()
        guides[index] = line
    end
    return guides[index]
end

local function hideGuides()
    if guides then
        for _, line in pairs(guides) do
            line:Hide()
        end
    end
end

-- GUIDE_PIXELS of the screen in UIParent's units.
local function guideThickness()
    local _, physical = GetPhysicalScreenSize()
    local pixel = physical and physical > 0 and 768 / physical or 1
    return GUIDE_PIXELS * pixel / UIParent:GetEffectiveScale()
end

local function showGuides(vertical, horizontal)
    if vertical then
        local line = guide(1)
        line:ClearAllPoints()
        line:SetPoint("TOP", UIParent, "BOTTOMLEFT", vertical, UIParent:GetHeight())
        line:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", vertical, 0)
        line:SetWidth(guideThickness())
        line:Show()
    elseif guides and guides[1] then
        guides[1]:Hide()
    end
    if horizontal then
        local line = guide(2)
        line:ClearAllPoints()
        line:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, horizontal)
        line:SetPoint("RIGHT", UIParent, "BOTTOMRIGHT", 0, horizontal)
        line:SetHeight(guideThickness())
        line:Show()
    elseif guides and guides[2] then
        guides[2]:Hide()
    end
end

-- The drag: follows the cursor, keeping the spot that was grabbed under it, with the lines it
-- would snap to drawn as it goes.
local function dragUpdate(selection)
    local frame = selection:GetParent()
    local info = registered[frame]
    if not info or not info.grab then
        return
    end
    local mx, my = GetCursorPosition()
    local ratio = UIParent:GetEffectiveScale()
    local _, _, width, height = box(frame)
    if not width then
        return
    end
    moveTo(frame, info, clamp(mx / ratio + info.grab[1], width, UIParent:GetWidth()),
        clamp(my / ratio + info.grab[2], height, UIParent:GetHeight()))
    if snapOn() then
        local _, _, lineX, lineY = magnetFor(frame)
        showGuides(lineX, lineY)
    else
        hideGuides()
    end
end

local function dragStart(frame, info)
    local cx, cy = box(frame)
    if not cx then
        return
    end
    local mx, my = GetCursorPosition()
    local ratio = UIParent:GetEffectiveScale()
    info.grab = { cx - mx / ratio, cy - my / ratio }
    info.selection:SetScript("OnUpdate", dragUpdate)
end

-- Let go: snaps where the lines said, as Blizzard's frames do on their OnDragStop.
local function dragStop(frame, info)
    info.grab = nil
    info.selection:SetScript("OnUpdate", nil)
    hideGuides()
    if snapOn() then
        local dx, dy = magnetFor(frame)
        local cx, cy, width, height = box(frame)
        if cx and (dx ~= 0 or dy ~= 0) then
            moveTo(frame, info, clamp(cx + dx, width, UIParent:GetWidth()),
                clamp(cy + dy, height, UIParent:GetHeight()))
        end
    end
    EditMode.Refresh()
end

-- The selection box --------------------------------------------------------------------------------

-- Blizzard's two looks for a frame in Edit Mode: blue while it can be picked, gold once picked.
-- Its layout is a local in its own file, so the same pieces are laid out here, from its atlases
-- (named for the look). Without those atlases a plain tint stands in.
local KITS = { [false] = "editmode-actionbar-highlight", [true] = "editmode-actionbar-selected" }
local LAYOUT = {
    TopRightCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = 8, y = 8 },
    TopLeftCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = -8, y = 8 },
    BottomLeftCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = -8, y = -8 },
    BottomRightCorner = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = 8, y = -8 },
    TopEdge = { atlas = "_%s-NineSlice-EdgeTop" },
    BottomEdge = { atlas = "_%s-NineSlice-EdgeBottom" },
    LeftEdge = { atlas = "!%s-NineSlice-EdgeLeft" },
    RightEdge = { atlas = "!%s-NineSlice-EdgeRight" },
    Center = { layer = "BORDER", atlas = "%s-NineSlice-Center", x = -8, y = 8, x1 = 8, y1 = -8 },
}
local KIT_PARTS = { "Corner", "Center" }
local glow = 1 -- how strongly our boxes show, 0 to 1 (EditMode.SetGlow)

---Sets how strongly an Edit Mode box shows: the alpha of the nine pieces Blizzard's selection
---layout makes on `container`, which is one of ours or one of Blizzard's own (a system frame's
---`Selection`, or its `MouseOverHighlight`). Its label is left as it is, and so is the mouse: a box
---at 0 still picks and drags its frame. Pieces a box hasn't made yet (it makes them the first time
---it shows) are skipped. Only alpha is set, which none of Edit Mode's own code reads.
---@param container table?
---@param alpha number 0 to 1
function EditMode.DimBox(container, alpha)
    if type(container) ~= "table" then
        return
    end
    for piece in pairs(LAYOUT) do
        local texture = container[piece]
        if type(texture) == "table" and texture.SetAlpha then
            texture:SetAlpha(alpha)
        end
    end
end

-- Whether a look's atlases are there (the corners and the fill; the edges follow them).
local function hasKit(kit)
    if not (NineSliceUtil and NineSliceUtil.ApplyLayout) then
        return false
    end
    for _, part in pairs(KIT_PARTS) do
        if not ns.Frames.HasAtlas(kit .. "-NineSlice-" .. part) then
            return false
        end
    end
    return true
end

-- Blizzard's boxes say "Click To Edit" while the mouse is over them, and the frame's name for as
-- long as one is picked.
local function showHint(selection, isSelected)
    selection.hint:SetText(isSelected and selection.info.label or L.EDITMODE_CLICK_TO_EDIT)
    selection.hint:SetShown(selection.hovered or isSelected or false)
end

local function look(selection, isSelected)
    showHint(selection, isSelected)
    local kit = KITS[isSelected]
    if hasKit(kit) then
        NineSliceUtil.ApplyLayout(selection, LAYOUT, kit)
        selection.tint:Hide()
    else
        if isSelected then
            selection.tint:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.3)
        else
            selection.tint:SetColorTexture(0.2, 0.5, 1, 0.3)
        end
        selection.tint:Show()
    end
    -- A box's first layout makes its pieces, at full alpha.
    EditMode.DimBox(selection, glow)
    selection.tint:SetAlpha(glow)
end

---Sets how strongly the boxes of our own frames show while Edit Mode is open, 0 to 1 (1 is
---Blizzard's look). Their labels stay as they are.
---@param alpha number
function EditMode.SetGlow(alpha)
    glow = alpha
    for _, info in pairs(registered) do
        EditMode.DimBox(info.selection, alpha)
        info.selection.tint:SetAlpha(alpha)
    end
end

---Edit Mode's box over a frame of a sample (the Settings page's sketch of the screen), drawn by the
---code that draws our frames' boxes: blue, or gold while `selected`, its art at `scale` of its size
---so it suits a small frame. It takes no mouse and shows no label. Dim it with EditMode.DimBox.
---@param frame table
---@param selected boolean
---@param scale number
---@return table selection
function EditMode.SampleBox(frame, selected, scale)
    local selection = CreateFrame("Frame", nil, frame)
    selection:SetScale(scale)
    selection:SetAllPoints(frame)
    selection:SetFrameLevel(frame:GetFrameLevel() + 10)
    selection.info = { label = "" }
    selection.hint = selection:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    selection.tint = selection:CreateTexture(nil, "BACKGROUND")
    selection.tint:SetAllPoints()
    selection.tint:Hide()
    look(selection, selected)
    selection.hint:Hide()
    return selection
end

local pick, deselect, refreshDialog

local function newSelection(frame, info)
    local selection = CreateFrame("Frame", nil, frame)
    selection:SetAllPoints(frame)
    selection:SetFrameLevel(frame:GetFrameLevel() + 10)
    selection:EnableMouse(true)
    selection:RegisterForDrag("LeftButton")
    selection.info = info
    selection.hint = selection:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    selection.hint:SetPoint("CENTER")
    selection.tint = selection:CreateTexture(nil, "BACKGROUND")
    selection.tint:SetAllPoints()
    selection.tint:Hide()
    look(selection, false)
    -- Blizzard's Edit Mode loads after us, so its art isn't there yet when a module turns on: draw
    -- the box again each time it shows.
    selection:SetScript("OnShow", function(self)
        self.hovered = false
        look(self, selected == frame)
    end)
    selection:SetScript("OnEnter", function(self)
        self.hovered = true
        showHint(self, selected == frame)
    end)
    selection:SetScript("OnLeave", function(self)
        self.hovered = false
        showHint(self, selected == frame)
    end)
    selection:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then
            pick(frame)
        end
    end)
    -- Right-click, as on Blizzard's frames: a menu with the scale and reset.
    selection:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" and ns.Menus.Available() then
            pick(frame)
            ns.Menus.Open(self, function(_, root)
                root:CreateTitle(info.label)
                local scale = info.scale
                if scale then
                    local sub = root:CreateButton(L.EDITMODE_SCALE)
                    for value = scale.min, scale.max, scale.step do
                        sub:CreateRadio(format(scale.format or "%d%%", value),
                            function() return scale.get() == value end,
                            function()
                                scale.set(value)
                                EditMode.Refresh()
                            end)
                    end
                end
                if info.reset then
                    root:CreateButton(L.EDITMODE_RESET_POSITION, function() call(info.reset) end)
                end
            end)
        end
    end)
    selection:SetScript("OnDragStart", function() pick(frame) dragStart(frame, info) end)
    selection:SetScript("OnDragStop", function() dragStop(frame, info) end)
    selection:Hide()
    return selection
end

-- The settings dialog -----------------------------------------------------------------------------

local dialog

-- A change made with one of the dialog's own controls: saved, then the dialog redrawn as it stands.
-- While `adjusting`, the dialog isn't moved and its sliders aren't set up again: either would take
-- the slider out from under the mouse and change the value once more.
local adjusting = false
local function adjust(set, value)
    adjusting = true
    call(set, value)
    EditMode.Refresh()
    adjusting = false
end

-- The keys held while the dialog is up, for Shift: the dialog keeps every key, as Blizzard's does.
local downKeys = {}
local NUDGE = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }

-- An arrow key moves the selected frame a pixel, or ten with Shift, as Blizzard's frames do.
local function nudge(key)
    local frame = selected
    local info = frame and registered[frame]
    local step = NUDGE[key]
    if not (info and step) then
        return
    end
    local cx, cy, width, height = box(frame)
    if not cx then
        return
    end
    local amount = (downKeys.LSHIFT or downKeys.RSHIFT) and 10 or 1
    moveTo(frame, info, clamp(cx + step[1] * amount, width, UIParent:GetWidth()),
        clamp(cy + step[2] * amount, height, UIParent:GetHeight()))
end

local function newDialog()
    local frame = ns.Frames.TemplateBox(UIParent, "DialogBorderTranslucentTemplate")
    frame:SetFrameStrata("DIALOG")
    -- Wide enough for the slider's steppers and its value label at the right, with the same room
    -- at the right edge as the Scale label has at the left (20).
    frame:SetSize(380, 130)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    -- Like Blizzard's settings dialog, this one takes the keyboard while a frame is selected and
    -- keeps every key: the arrows nudge, Escape lets go, and Print Screen still takes a picture.
    -- No key goes on to the game, so nothing changes keyboard propagation.
    frame:EnableKeyboard(true)
    frame:SetScript("OnKeyDown", function(_, key)
        downKeys[key] = true
        if key == "PRINTSCREEN" then
            Screenshot()
        elseif key == "ESCAPE" then
            deselect()
        else
            nudge(key)
        end
    end)
    frame:SetScript("OnKeyUp", function(_, key)
        downKeys[key] = nil
    end)
    frame:SetScript("OnHide", function()
        wipe(downKeys)
    end)

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    frame.title:SetPoint("TOP", 0, -15)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() deselect() end)

    frame.scaleLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.scaleLabel:SetPoint("TOPLEFT", 20, -50)
    frame.scaleLabel:SetText(L.EDITMODE_SCALE)
    -- Set up for each frame selected (refreshDialog), with that frame's scale.
    frame.slider, frame.loadSlider = ns.SettingsKit.NewSlider(frame, 200, ns.Frames.SCALE, function()
        return 100
    end, function(value)
        local info = selected and registered[selected]
        if info and info.scale then
            -- A frame that changes size changes what it snaps against.
            adjust(info.scale.set, value)
        end
    end)
    if frame.slider then
        frame.slider:SetPoint("LEFT", frame.scaleLabel, "LEFT", 90, 0)
    end

    frame.reset = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.reset:SetSize(200, 24)
    frame.reset:SetText(L.EDITMODE_RESET_POSITION)
    frame.reset:SetScript("OnClick", function()
        local info = selected and registered[selected]
        if info and info.reset then
            call(info.reset)
        end
    end)
    frame:Hide()
    return frame
end

-- Sets the dialog up for the selected frame: its name, its scale slider if it has one, and a reset
-- button if it has one; and puts it beside the frame, on whichever side has more room.
function refreshDialog()
    local frame = selected
    local info = frame and registered[frame]
    if not info then
        if dialog then
            dialog:Hide()
        end
        return
    end
    dialog = dialog or newDialog()
    dialog.title:SetText(info.label)
    local height = 50
    local scale = info.scale
    local showSlider = scale and dialog.slider
    dialog.scaleLabel:SetShown(showSlider and true or false)
    if dialog.slider then
        dialog.slider:SetShown(showSlider and true or false)
    end
    if showSlider and adjusting then
        height = height + 40
    elseif showSlider then
        dialog.loadSlider(scale.get(), scale)
        height = height + 40
    end
    dialog.reset:SetShown(info.reset ~= nil)
    if info.reset then
        dialog.reset:ClearAllPoints()
        dialog.reset:SetPoint("TOP", 0, -height)
        height = height + 34
    end
    dialog:SetHeight(height + 20)
    -- A change made in the dialog leaves it where it is: the frame it changed may be a new size,
    -- and a dialog that followed would take the slider out from under the mouse.
    if adjusting and dialog:IsShown() then
        return
    end
    -- Beside the frame on the side of the screen with room, and above it when it fills the width.
    -- Placed on the screen, not anchored to the frame, so it stays put as the frame is scaled.
    local cx, cy, width, tall = box(frame)
    dialog:ClearAllPoints()
    if cx then
        local left = cx - width / 2
        local right = UIParent:GetWidth() - (cx + width / 2)
        if left >= dialog:GetWidth() + 10 or right >= dialog:GetWidth() + 10 then
            if right >= left then
                dialog:SetPoint("LEFT", UIParent, "BOTTOMLEFT", cx + width / 2 + 10, cy)
            else
                dialog:SetPoint("RIGHT", UIParent, "BOTTOMLEFT", cx - width / 2 - 10, cy)
            end
        elseif cy > UIParent:GetHeight() / 2 then
            dialog:SetPoint("TOP", UIParent, "BOTTOMLEFT", cx, cy - tall / 2 - 10)
        else
            dialog:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cx, cy + tall / 2 + 10)
        end
    else
        dialog:SetPoint("CENTER")
    end
    dialog:Show()
end

---Redraws the settings dialog for the selected frame, after its scale or place changed.
function EditMode.Refresh()
    if selected then
        refreshDialog()
    end
end

-- Selecting ---------------------------------------------------------------------------------------

local selecting = false -- true while we ask Blizzard's own dialog to close

function deselect()
    if selected then
        local info = registered[selected]
        selected = nil
        if info then
            info.selection:SetScript("OnUpdate", nil)
            look(info.selection, false)
        end
    end
    hideGuides()
    refreshDialog()
end

function pick(frame)
    if selected == frame then
        return
    end
    deselect()
    local info = registered[frame]
    if not info then
        return
    end
    selected = frame
    -- Only one frame is selected at a time, so Blizzard's own selection and dialog go. Never in
    -- combat: ClearSelectedSystem runs through a secure delegate only out of combat; in combat it
    -- clears and highlights Blizzard's frames in our (tainted) call, which the client blocks
    -- (PlayerFrame:SetClampRectInsets) and which leaves their Edit Mode state tainted after
    -- (Gethe `forever` branch, EditModeManager.lua:762, checked 2026-11-04). Blizzard's selection
    -- then stays until the player picks something else.
    if EditModeManagerFrame and EditModeManagerFrame.ClearSelectedSystem and not InCombatLockdown() then
        selecting = true
        pcall(EditModeManagerFrame.ClearSelectedSystem, EditModeManagerFrame)
        selecting = false
    end
    look(info.selection, true)
    refreshDialog()
end

-- Blizzard's Edit Mode window is in the DIALOG strata and the frames it moves are under it, in
-- MEDIUM. A frame of ours that lives in DIALOG or higher (Loot Rolls, Combat Alert) drew over the
-- window (seen in game 2026-11-16), so while Edit Mode is open it's in MEDIUM, as Blizzard's are,
-- and back in its own strata after.
local OVER_WINDOW = { DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }

local function layer(frame, info, active)
    if active then
        local strata = frame:GetFrameStrata()
        if OVER_WINDOW[strata] then
            info.strata = strata
            frame:SetFrameStrata("MEDIUM")
        end
    elseif info.strata then
        frame:SetFrameStrata(info.strata)
        info.strata = nil
    end
end

local function setActive(active)
    if not active then
        deselect()
    end
    for frame, info in pairs(registered) do
        layer(frame, info, active)
        info.selection:SetShown(active)
        if info.onChange then
            call(info.onChange, active)
        end
    end
end

local function install()
    if hooked or not EditModeManagerFrame then
        return
    end
    hooked = true
    hooksecurefunc(EditModeManagerFrame, "EnterEditMode", function() setActive(true) end)
    hooksecurefunc(EditModeManagerFrame, "ExitEditMode", function() setActive(false) end)
    -- Picking one of Blizzard's frames lets go of ours.
    for _, name in pairs({ "SelectSystem", "SetSelectedSystem" }) do
        if type(EditModeManagerFrame[name]) == "function" then
            hooksecurefunc(EditModeManagerFrame, name, function()
                if not selecting then
                    deselect()
                end
            end)
        end
    end
end

-- Registering -------------------------------------------------------------------------------------

-- An option changed on the Settings page (or by a command or a preset): a RegisterModule frame
-- whose `scale` it was is placed and sized again, and the open dialog shows the value now, so its
-- slider and Settings' never disagree. Listened for from the first frame registered.
local listening = false
local function listen()
    if listening then
        return
    end
    listening = true
    ns.OnModuleChanged(function(name, key)
        if key ~= nil then
            for _, info in pairs(registered) do
                if info.apply and info.module and info.module.name == name and info.scaleKey == key then
                    call(info.apply)
                end
            end
        end
        EditMode.Refresh()
    end)
end

---Makes `frame` selectable and draggable in Edit Mode, like Blizzard's own frames. It is placed
---from an offset from the center of the screen (`EditMode.Place`), and `onMove` gets the new offset
---when it moves.
---@param frame table
---@param label string the dialog's title and the right-click menu's
---@param onMove fun(x: number, y: number)
---@param options? { onChange: fun(active: boolean)?, scale: { min: number, max: number, step: number, format: string?, get: (fun(): number), set: fun(value: number) }?, reset: fun()? }
--- onChange is called when Edit Mode opens or closes, and now if it's open. scale gives the
--- dialog a scale slider (`EditMode.Scale`), whose value the module also offers in Settings
--- (`EditMode.ScaleOption`) and applies itself when Settings changes it; reset gives it a Reset
--- To Default Position button.
function EditMode.Register(frame, label, onMove, options)
    options = options or {}
    local wasRegistered = registered[frame] ~= nil
    local info = registered[frame] or unregistered[frame] or {}
    info.label, info.onMove, info.onChange = label, onMove, options.onChange
    info.scale, info.reset = options.scale, options.reset
    if wasRegistered then
        return
    end
    unregistered[frame] = nil
    -- Blizzard's Edit Mode frames stay on screen, also when the game window shrinks.
    frame:SetClampedToScreen(true)
    info.selection = info.selection or newSelection(frame, info)
    registered[frame] = info
    install()
    listen()
    if EditMode.IsActive() then
        layer(frame, info, true)
        info.selection:Show()
        if info.onChange then
            call(info.onChange, true)
        end
    end
end

---`EditMode.Register` for a module's frame placed from its own settings: the offset in
---`module.db.x` and `y`, Reset To Default Position back to the module's defaults, and a 50% to
---200% scale slider for `module.db.scale`, the same value as its Scale on the Settings page
---(`EditMode.ScaleOption()`). `apply` puts the frame where the settings now say, also when
---Settings changes the scale. A module with more than one such frame (two parts with a frame
---each) names each one's settings with `keys`: `{ x = "rollsX", y = "rollsY", scale =
---"rollsScale" }`, each `x`, `y`, and `scale` unless given.
---@param module table
---@param frame table
---@param label string
---@param apply fun()
---@param onChange? fun(active: boolean)
---@param keys? table<string, string>
function EditMode.RegisterModule(module, frame, label, apply, onChange, keys)
    local xKey, yKey = keys and keys.x or "x", keys and keys.y or "y"
    local scaleKey = keys and keys.scale or "scale"
    EditMode.Register(frame, label, function(x, y)
        module.db[xKey], module.db[yKey] = x, y
    end, {
        onChange = onChange,
        reset = function()
            module.db[xKey], module.db[yKey] = nil, nil -- forgotten: the default spot, today's or a later one
            apply()
        end,
        scale = EditMode.Scale(function() return module.db[scaleKey] end, function(value)
            module.db[scaleKey] = value
            apply()
        end),
    })
    local info = registered[frame]
    if info then
        info.module, info.apply, info.scaleKey = module, apply, scaleKey
    end
end

---A frame's Scale on its module's Settings page: `Frames.ScaleOption` named as the Edit Mode
---dialog's slider, on the key the dialog's slider writes (`scale`, RegisterModule's, unless
---given). Edit Mode only places and scales a frame, and every option, this one too, is on the
---Settings page, where the panel's search finds it. A module with more options for its frame
---puts them under `L.EDITMODE_SECTION` (`extra.section`), the Scale first.
---@param key? string the module's option key, "scale" when nil
---@param extra? table more fields (`section`, `requires`, `added`)
---@return table option
function EditMode.ScaleOption(key, extra)
    return ns.Frames.ScaleOption(key or "scale", ns.OptionWith({
        name = L.EDITMODE_SCALE, description = L.EDITMODE_SCALE_DESC,
    }, extra))
end

---The scale slider and menu entries for `EditMode.Register`: `Frames.SCALE`'s range and step, as
---every frame's in Edit Mode and every size slider in Settings.
---@param get fun(): number the scale now, a percent
---@param set fun(value: number)
---@return table scale
function EditMode.Scale(get, set)
    local scale = ns.Frames.SCALE
    return { min = scale.min, max = scale.max, step = scale.step, format = scale.format, get = get, set = set }
end

---Takes the selection box off a frame, for a module turning off.
---@param frame table
function EditMode.Unregister(frame)
    local info = registered[frame]
    if not info then
        return
    end
    if selected == frame then
        deselect()
    end
    registered[frame] = nil
    unregistered[frame] = info
    layer(frame, info, false)
    info.selection:Hide()
    if info.onChange then
        call(info.onChange, false)
    end
end

-- Blizzard's layouts -----------------------------------------------------------------------------
-- The layouts in Edit Mode's own dropdown, to see which is in use and pick another. The game
-- numbers them with its presets first, then the saved ones (EditModeManagerFrameMixin's
-- UpdateLayoutInfo), and on Forever each is for the controller interface or for keyboard and
-- mouse (`interfaceStyle`). A layout is known here by its kind and name, since its number moves
-- when another is made or deleted.

---Blizzard's Edit Mode layouts in the game's order, each `{ key, name, index, gamepad, shared }`
---(`gamepad` true for one made for the controller interface, `shared` true for one every
---character has: a preset or an Account layout, not a Character one), and the key of the one in
---use. Empty on a client without them.
---@return table[] layouts
---@return string? active
function EditMode.Layouts()
    local list = {}
    local C, presets = _G.C_EditMode, _G.EditModePresetLayoutManager
    if not (C and C.GetLayouts and presets and presets.GetCopyOfPresetLayouts) then
        return list, nil
    end
    -- Blizzard's own copy of its presets: it only copies a table, and the copy is ours.
    local preset = presets:GetCopyOfPresetLayouts()
    local saved = C.GetLayouts()
    if not (type(preset) == "table" and type(saved) == "table" and type(saved.layouts) == "table") then
        return list, nil
    end
    local styles = _G.Enum and _G.Enum.InputDeviceInterfaceType
    local types = _G.Enum and _G.Enum.EditModeLayoutType
    local function add(layouts)
        for _, layout in ipairs(layouts) do
            local name = layout.layoutName
            if type(name) == "string" then
                local index = #list + 1
                local kind = layout.layoutType
                list[index] = {
                    key = format("%s:%s", tostring(kind), name), name = name, index = index,
                    gamepad = styles ~= nil and styles.Gamepad ~= nil and layout.interfaceStyle == styles.Gamepad,
                    shared = types ~= nil and kind ~= nil and (kind == types.Preset or kind == types.Account),
                }
            else
                list[#list + 1] = { index = #list + 1 } -- keeps the numbers after it right
            end
        end
    end
    add(preset)
    add(saved.layouts)
    local active = list[saved.activeLayout]
    return list, active and active.key
end

-- The game's saved layouts and its presets, as the game numbers them (presets first), or nil on a
-- client without them: the saved table, the presets' copy, and the saved layout in use, which is
-- nil while a preset is.
local function savedLayouts()
    local C, presets = _G.C_EditMode, _G.EditModePresetLayoutManager
    if not (C and C.GetLayouts and presets and presets.GetCopyOfPresetLayouts) then
        return nil
    end
    local saved, preset = C.GetLayouts(), presets:GetCopyOfPresetLayouts()
    if not (type(saved) == "table" and type(saved.layouts) == "table" and type(preset) == "table"
        and type(saved.activeLayout) == "number") then
        return nil
    end
    return saved, preset, saved.layouts[saved.activeLayout - #preset]
end

---Whether the Edit Mode layout in use is one the player made, which `SaveSettings` can change:
---false for one of Blizzard's presets, nil on a client without layouts.
---@return boolean?
function EditMode.OwnLayout()
    local saved, _, layout = savedLayouts()
    if not saved then
        return nil
    end
    return layout ~= nil
end

-- A layout's entry for one of Blizzard's systems: the first of that system, or with `index` the
-- one of that number (an action bar, one of the Cooldown Manager's parts).
local function systemEntry(layout, system, index)
    for _, candidate in ipairs(type(layout) == "table" and type(layout.systems) == "table" and layout.systems or {}) do
        if candidate.system == system and (index == nil or candidate.systemIndex == index)
            and type(candidate.settings) == "table" then
            return candidate
        end
    end
end

---The Edit Mode layout in use as the game holds it, a copy that's ours to read, and whether it's
---one the player made, which `SaveSettings` can change. Nil on a client without layouts, or before
---the game has them.
---@return table? layout
---@return boolean? own
function EditMode.ActiveLayout()
    local saved, preset, layout = savedLayouts()
    if not saved then
        return nil
    end
    if layout then
        return layout, true
    end
    layout = preset[saved.activeLayout]
    if layout then
        return layout, false
    end
end

---The raw value a layout has for a setting of one of Blizzard's systems, or nil when it has no
---such system or setting.
---@param layout table? from EditMode.ActiveLayout
---@param system number an Enum.EditModeSystem
---@param index number? the system's number, for one there's more than one of
---@param setting number
---@return number?
function EditMode.Setting(layout, system, index, setting)
    local entry = systemEntry(layout, system, index)
    for _, info in ipairs(entry and entry.settings or {}) do
        if info.setting == setting then
            return info.value
        end
    end
end

---Writes settings of one of Blizzard's Edit Mode systems into the layout in use and saves it, as
---changing them in Edit Mode and pressing Save does. Through the game's own calls only
---(C_EditMode.SaveLayouts, then SetActiveLayout so Edit Mode reads the layout again from its own
---event), never through EditModeManagerFrame, whose code ours would taint. Out of combat and
---with Edit Mode closed. True when saved; false when it can't be now (combat, Edit Mode open) or
---the layout in use is one of Blizzard's presets; nil when the client or the layout hasn't the
---system or its settings, and then nothing is written.
---@param system number an Enum.EditModeSystem
---@param values table<number, number> setting -> raw value
---@param indices? number|number[] the system's number, or several to write the same into each
---@return boolean?
function EditMode.SaveSettings(system, values, indices)
    local C = _G.C_EditMode
    local saved, preset, layout = savedLayouts()
    if not (saved and C.SaveLayouts and C.SetActiveLayout) then
        return nil
    end
    if InCombatLockdown() or EditMode.IsActive() or not layout then
        return false
    end
    if type(indices) ~= "table" then
        indices = { indices } -- one, or none: the first of the system
    end
    local wanted = 0
    for _ in pairs(values) do
        wanted = wanted + 1
    end
    -- Found first, so a layout missing one of them is left as it was.
    local found = {}
    for i = 1, max(#indices, 1) do
        local entry = systemEntry(layout, system, indices[i])
        local has = 0
        for _, setting in ipairs(entry and entry.settings or {}) do
            if values[setting.setting] ~= nil then
                has = has + 1
            end
        end
        if not entry or has < wanted then
            return nil
        end
        found[i] = entry
    end
    for _, entry in ipairs(found) do
        for _, setting in ipairs(entry.settings) do
            local value = values[setting.setting]
            if value ~= nil then
                setting.value = value
            end
        end
    end
    -- The list as Blizzard saves it, its presets before the saved ones
    -- (EditModeManagerFrameMixin:UpdateLayoutInfo and SaveLayouts).
    local all = preset
    for _, own in ipairs(saved.layouts) do
        all[#all + 1] = own
    end
    saved.layouts = all
    C.SaveLayouts(saved)
    C.SetActiveLayout(saved.activeLayout)
    return true
end

---Makes one of Blizzard's Edit Mode layouts the one in use, as picking it in Edit Mode does, out
---of combat. True when it's in use already or is now, false when it waits for combat to end, nil
---when there's no such layout.
---@param key string from EditMode.Layouts
---@return boolean?
function EditMode.SetLayout(key)
    local layouts, active = EditMode.Layouts()
    if active == key then
        return true
    end
    local found
    for _, layout in ipairs(layouts) do
        if layout.key == key then
            found = layout
            break
        end
    end
    if not found then
        return nil
    end
    local now = not InCombatLockdown()
    ns.AfterCombat(function()
        -- Looked up again: the layouts may have changed while it waited.
        local list, current = EditMode.Layouts()
        for _, layout in ipairs(list) do
            if layout.key == key and current ~= key then
                _G.C_EditMode.SetActiveLayout(layout.index)
                break
            end
        end
    end)
    return now
end

-- One layout on every character -------------------------------------------------------------------
-- Which layout a character switches to so that all of them use the one picked last, worked out
-- from EditMode.Layouts' list alone so it can be tested offline. A choice is kept for each
-- interface ("gamepad" or "mkb"), since Blizzard offers a layout only on the one it was made for.

local function find(layouts, key)
    if key == nil then
        return nil
    end
    for _, layout in ipairs(layouts) do
        if layout.key == key then
            return layout
        end
    end
end

---The interface a layout is made for: "gamepad" or "mkb".
---@param layout table from EditMode.Layouts
---@return string
function EditMode.Style(layout)
    return layout.gamepad and "gamepad" or "mkb"
end

---The interface and key to remember for the layout in use, or nil when it can't be shared: a
---Character layout, which only the character that made it has, or none known.
---@param layouts table[] from EditMode.Layouts
---@param active string? the key of the layout in use
---@return string? style
---@return string? key
function EditMode.ToShare(layouts, active)
    local layout = find(layouts, active)
    if layout and layout.shared then
        return EditMode.Style(layout), layout.key
    end
end

---The key of the layout to switch to so this character uses the one shared for its interface, or
---nil to leave it: nothing shared yet, it's in use already, it's gone (deleted or renamed), or this
---character uses a Character layout, which is its own pick.
---@param layouts table[] from EditMode.Layouts
---@param active string? the key of the layout in use
---@param shared table<string, string> interface -> key
---@param style string the interface in use, "gamepad" or "mkb"
---@return string?
function EditMode.ToFollow(layouts, active, shared, style)
    local want = shared[style]
    if want == nil or want == active then
        return nil
    end
    local current = find(layouts, active)
    if current and not current.shared then
        return nil
    end
    local layout = find(layouts, want)
    if layout and layout.shared and EditMode.Style(layout) == style then
        return want
    end
end

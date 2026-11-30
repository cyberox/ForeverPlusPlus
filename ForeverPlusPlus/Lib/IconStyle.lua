-- How a module's own icon button is drawn: the Icon Style and Glow options each such module has,
-- and the textures they put on the button.
--
-- Blizzard's icon files have a thin gray border in the art. The action bars hide it under a
-- rounded mask and the bar's frame (Blizzard_ActionBar's Mainline/ActionButtonTemplate.xml and
-- ActionButtonOverrides.lua BaseActionButtonMixin:UpdateButtonArt, Gethe's `forever` branch, read
-- 2026-11-28): a 45 square button, the icon under a mask the size of the mask's atlas (64),
-- centered, and the frame, pressed frame, and mouseover glow at 46x45 from the top left. The frame
-- is the one the main action bar's buttons have now: on a bar with its art shown the IconFrame
-- (Forever's gold rim) at 46x45; with the art hidden (`hideBarArt`, Edit Mode's Hide Bar Art) the
-- AddRow frame (a thin dark rim) at 51x51, both from the top left. A smaller icon gets all of it
-- scaled to its size. Every atlas is in this client's UiTextureAtlasMember (1.60.1.71139).
--
-- Styles: "action" is that look, "cropped" the square icon with its border trimmed off
-- (SetTexCoord), "plain" the icon file as it is. A client without the action art draws "cropped".
--
-- Glows: "edge" is the action button's gold mouseover edge, lit (its CheckedTexture is the same
-- atlas, added); on a square icon, the older square one. "alert" is the spell alert an action
-- button gets when a proc makes its spell usable (ActionButtonSpellAlerts.xml, same branch): a
-- burst flipbook 150 square for a 45 button, then a looping flipbook over a frame 1.4 times the
-- button, both centered. It's drawn with our own frame, textures, and animations from the same
-- atlases, never through ActionButtonSpellAlertManager, whose functions would run in our call and
-- taint. Without the flipbook atlases or the FlipBook animation, it's the edge.
--
-- Everything here is our own textures and frames, so switching a style or glow is fine in
-- combat, even on a secure button. The child frames (the glow, and the frame above it for the
-- button's text) are made in New, which must run out of combat on a secure button.
local _, ns = ...

local _G, setmetatable, ipairs, pairs = _G, setmetatable, ipairs, pairs
local CreateFrame = CreateFrame

local L = ns.L
local Frames = ns.Frames

local IconStyle = {}
ns.IconStyle = IconStyle

local BUTTON = 45 -- the action button's size, which every size below is for
local MASK = 64
local ART_X, ART_Y = 46, 45
local ART_PLAIN = 51
local ATLAS_MASK = "UI-HUD-ActionBar-IconFrame-Mask"
local ATLAS_FRAME = "UI-HUD-ActionBar-IconFrame"
local ATLAS_DOWN = "UI-HUD-ActionBar-IconFrame-Down"
local ATLAS_EDGE = "UI-HUD-ActionBar-IconFrame-Mouseover"
local ATLAS_FRAME_PLAIN = "UI-HUD-ActionBar-IconFrame-AddRow"
local ATLAS_DOWN_PLAIN = "UI-HUD-ActionBar-IconFrame-AddRow-Down"
local ATLAS_PROC_START = "UI-HUD-ActionBar-Proc-Start-Flipbook"
local ATLAS_PROC_LOOP = "UI-HUD-ActionBar-Proc-Loop-Flipbook"
-- The square look's highlight and lit edge, as Classic's action buttons had them.
local SQUARE_HOVER = "Interface\\Buttons\\ButtonHilight-Square"
local SQUARE_EDGE = "Interface\\Buttons\\CheckButtonHilight"
-- How much of each side the icon art's own border takes, trimmed by "cropped".
local CROP = 0.07
-- The spell alert's sizes and timing, from ActionButtonSpellAlerts.xml and .lua.
local ALERT_SCALE = 1.4
local ALERT_START = 150
local START_TIME, LOOP_TIME = 0.7, 1
local FLIP_ROWS, FLIP_COLUMNS, FLIP_FRAMES = 6, 5, 30

---The Icon Style dropdown: "action" (the default), "cropped", or "plain".
---@param key string the module's option key
---@param section? string
---@param extra? table more fields for the option
---@return table option
function IconStyle.StyleOption(key, section, extra)
    local option = {
        key = key, name = L.ICONSTYLE_STYLE, description = L.ICONSTYLE_STYLE_DESC, section = section,
        choices = {
            { "action", L.ICONSTYLE_ACTION },
            { "cropped", L.ICONSTYLE_CROPPED },
            { "plain", L.ICONSTYLE_PLAIN },
        },
    }
    for field, value in pairs(extra or {}) do
        option[field] = value
    end
    return option
end

---The Glow dropdown: "none" (the default for most), "edge", or "alert". Its description says the
---glow shows while the button does; give another in `extra` when it shows for something else.
---@param key string the module's option key
---@param section? string
---@param extra? table more fields for the option
---@return table option
function IconStyle.GlowOption(key, section, extra)
    local option = {
        key = key, name = L.ICONSTYLE_GLOW, description = L.ICONSTYLE_GLOW_DESC, section = section,
        choices = {
            { "none", L.ICONSTYLE_GLOW_NONE },
            { "edge", L.ICONSTYLE_GLOW_EDGE },
            { "alert", L.ICONSTYLE_GLOW_ALERT },
        },
    }
    for field, value in pairs(extra or {}) do
        option[field] = value
    end
    return option
end

local has = Frames.HasAtlas

local function hasActionArt()
    return has(ATLAS_MASK) and has(ATLAS_FRAME) and has(ATLAS_EDGE)
end

-- Whether the main action bar draws its art now: then its buttons have the gold IconFrame,
-- otherwise the plain AddRow one (when this client has it).
local function plainFrame()
    local bar = _G.MainActionBar or _G.MainMenuBar
    return not (bar and bar.hideBarArt == false) and has(ATLAS_FRAME_PLAIN)
end

local Style = {}
Style.__index = Style

-- Lays a frame-sized texture over the icon as the template lays it: from the icon's top left, at
-- the action art's size scaled to the icon.
function Style:PlaceArt(texture, width, height)
    local scale = self.size / BUTTON
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", self.icon, "TOPLEFT", 0, 0)
    texture:SetSize(width * scale, height * scale)
end

-- The spell alert's frame, textures, and animations, made once with the style. Nil where the
-- client hasn't the atlases or the FlipBook animation.
local function buildAlert(style)
    if not (has(ATLAS_PROC_START) and has(ATLAS_PROC_LOOP)) then
        return nil
    end
    local frame = CreateFrame("Frame", nil, style.host)
    local size = style.size
    frame:SetSize(size * ALERT_SCALE, size * ALERT_SCALE)
    frame:SetPoint("CENTER", style.icon, "CENTER", 0, 0)
    frame:SetFrameLevel(style.host:GetFrameLevel() + 2)
    frame:EnableMouse(false)
    local start = frame:CreateTexture(nil, "ARTWORK")
    start:SetAtlas(ATLAS_PROC_START)
    start:SetSize(size * ALERT_START / BUTTON, size * ALERT_START / BUTTON)
    start:SetPoint("CENTER")
    -- Both stay unseen unless an animation shows them, so a stopped one never leaves the whole
    -- flipbook sheet drawn: an Alpha animation's value goes back when its group stops.
    start:SetAlpha(0)
    local loop = frame:CreateTexture(nil, "ARTWORK")
    loop:SetAtlas(ATLAS_PROC_LOOP)
    loop:SetAllPoints()
    loop:SetAlpha(0)

    local function flipbook(group, texture, duration, order)
        local fade = group:CreateAnimation("Alpha")
        fade:SetTarget(texture)
        fade:SetFromAlpha(1)
        fade:SetToAlpha(1)
        fade:SetDuration(0.001)
        fade:SetOrder(order)
        local flip = group:CreateAnimation("FlipBook")
        if not (flip and flip.SetFlipBookRows) then
            return false
        end
        flip:SetTarget(texture)
        flip:SetDuration(duration)
        flip:SetOrder(order + 1)
        flip:SetFlipBookRows(FLIP_ROWS)
        flip:SetFlipBookColumns(FLIP_COLUMNS)
        flip:SetFlipBookFrames(FLIP_FRAMES)
        flip:SetFlipBookFrameWidth(0)
        flip:SetFlipBookFrameHeight(0)
        return true
    end

    local startAnim = frame:CreateAnimationGroup()
    local loopAnim = frame:CreateAnimationGroup()
    loopAnim:SetLooping("REPEAT")
    if not (flipbook(startAnim, start, START_TIME, 1) and flipbook(loopAnim, loop, LOOP_TIME, 1)) then
        return nil
    end
    local alert = { frame = frame, start = startAnim, loop = loopAnim }
    startAnim:SetScript("OnFinished", function()
        loopAnim:Play()
    end)
    -- Hidden with the button, both stop; shown again, it loops without the burst (ShowGlow plays
    -- the burst itself when the glow turns on).
    frame:SetScript("OnShow", function()
        if not alert.bursting then
            loopAnim:Play()
        end
    end)
    frame:SetScript("OnHide", function()
        startAnim:Stop()
        loopAnim:Stop()
    end)
    frame:Hide()
    return alert
end

---Draws `icon`, a square texture of `size` on `host`, as a module's icon button. `host` is the
---frame the icon is on: a Button gets the frame, pressed frame, and highlight as its own normal,
---pushed, and highlight textures (the highlight left in its HIGHLIGHT layer, which shows it on
---mouseover; moved to OVERLAY, it drew all the time); any other frame gets a frame texture of
---ours, and a highlight the module shows with `SetHover`. Its child frames are made here, so on a
---secure host call it out of combat. Put the button's text (a key label, a count) on
---`style.text`, which is above the frame art and the glow.
---@param host table
---@param icon table the icon texture
---@param size number the icon's width and height
---@return table style with `Set(style, glow)`, `Glow(on)`, `SetHover(on)`, and `text`
function IconStyle.New(host, icon, size)
    local style = setmetatable({ host = host, icon = icon, size = size }, Style)
    style.button = host.SetNormalAtlas ~= nil and host.SetHighlightAtlas ~= nil
    local mask = host:CreateMaskTexture()
    mask:SetAtlas(ATLAS_MASK)
    mask:SetSize(MASK * size / BUTTON, MASK * size / BUTTON)
    mask:SetPoint("CENTER", icon, "CENTER", 0, 0)
    style.mask = mask
    if not style.button then
        style.frame = host:CreateTexture(nil, "OVERLAY", nil, 0)
        style.frame:Hide()
        style.hover = host:CreateTexture(nil, "OVERLAY", nil, 2)
        style.hover:SetBlendMode("ADD")
        style.hover:Hide()
    end
    style.edge = host:CreateTexture(nil, "OVERLAY", nil, 1)
    style.edge:SetBlendMode("ADD")
    style.edge:Hide()
    style.alert = buildAlert(style)
    -- As the template's TextOverlayContainer: above the art and the glow, so neither draws over
    -- the text.
    style.text = CreateFrame("Frame", nil, host)
    style.text:SetAllPoints(host)
    style.text:SetFrameLevel(host:GetFrameLevel() + 3)
    style.text:EnableMouse(false)
    return style
end

-- The frame art for "action": the gold frame or the plain one, as the main bar has now.
function Style:DrawFrame(plain)
    local frame = plain and ATLAS_FRAME_PLAIN or ATLAS_FRAME
    local width, height = ART_X, ART_Y
    if plain then
        width, height = ART_PLAIN, ART_PLAIN
    end
    if self.button then
        local host = self.host
        host:SetNormalAtlas(frame)
        local down = plain and ATLAS_DOWN_PLAIN or ATLAS_DOWN
        if has(down) then
            host:SetPushedAtlas(down)
        elseif host.ClearPushedTexture then
            host:ClearPushedTexture()
        end
        for _, texture in ipairs({ host:GetNormalTexture(), host:GetPushedTexture() }) do
            self:PlaceArt(texture, width, height)
            texture:SetDrawLayer("OVERLAY", 0)
        end
    else
        self.frame:SetAtlas(frame)
        self:PlaceArt(self.frame, width, height)
        self.frame:Show()
    end
end

-- Takes off whatever "action" put on: the mask and the frame art.
function Style:ClearFrame()
    if self.masked then
        self.icon:RemoveMaskTexture(self.mask)
        self.masked = false
    end
    if self.button then
        local host = self.host
        if host.ClearNormalTexture then
            host:ClearNormalTexture()
        end
        if host.ClearPushedTexture then
            host:ClearPushedTexture()
        end
    else
        self.frame:Hide()
    end
end

-- The highlight on mouseover and the lit edge, in the look that suits the style.
function Style:DrawHighlights(action)
    local edge = self.edge
    if action then
        edge:SetAtlas(ATLAS_EDGE)
        self:PlaceArt(edge, ART_X, ART_Y)
    else
        edge:SetTexture(SQUARE_EDGE)
        edge:ClearAllPoints()
        edge:SetAllPoints(self.icon)
    end
    edge:SetBlendMode("ADD")
    local hover
    if self.button then
        if action then
            self.host:SetHighlightAtlas(ATLAS_EDGE, "ADD")
        else
            self.host:SetHighlightTexture(SQUARE_HOVER, "ADD")
        end
        hover = self.host:GetHighlightTexture()
    else
        hover = self.hover
        if action then
            hover:SetAtlas(ATLAS_EDGE)
        else
            hover:SetTexture(SQUARE_HOVER)
        end
        hover:SetBlendMode("ADD")
    end
    if action then
        self:PlaceArt(hover, ART_X, ART_Y)
    else
        hover:ClearAllPoints()
        hover:SetAllPoints(self.icon)
    end
    if self.button then
        hover:SetDrawLayer("HIGHLIGHT")
    end
end

---Draws the icon in `look` ("action", "cropped", or "plain") with `glow` ("none", "edge", or
---"alert") for when Glow turns it on. Cheap when nothing changed, so call it each time the
---button is drawn: the action frame follows the main bar's Hide Bar Art.
---@param look string
---@param glow string
function Style:Set(look, glow)
    if look == "action" and not hasActionArt() then
        look = "cropped"
    end
    if glow == "alert" and not self.alert then
        glow = "edge"
    end
    local plain = look == "action" and plainFrame() or false
    if look ~= self.look or plain ~= self.plain then
        self:ClearFrame()
        if look == "action" then
            self.icon:AddMaskTexture(self.mask)
            self.masked = true
            self:DrawFrame(plain)
        end
        if look == "cropped" then
            self.icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
        else
            self.icon:SetTexCoord(0, 1, 0, 1)
        end
        if (look == "action") ~= (self.look == "action") or not self.look then
            self:DrawHighlights(look == "action")
        end
        self.look, self.plain = look, plain
    end
    if glow ~= self.glow then
        self.glow = glow
        self:ShowGlow()
    end
end

-- Shows the glow chosen, while Glow says it's on.
function Style:ShowGlow()
    local on = self.on and self.glow
    self.edge:SetShown(on == "edge")
    local alert = self.alert
    if alert then
        local show = on == "alert"
        if show and not alert.frame:IsShown() then
            -- The burst only where it's seen now; a hidden button's glow just loops once shown.
            local seen = self.host:IsVisible()
            alert.bursting = seen
            alert.frame:Show()
            alert.bursting = false
            if seen then
                alert.start:Play()
            end
        elseif not show then
            alert.frame:Hide()
        end
    end
end

---Turns the glow on or off; what it looks like is Set's `glow`. Turned on, the spell alert starts
---with its burst.
---@param on boolean
function Style:Glow(on)
    on = on and true or false
    if on ~= self.on then
        self.on = on
        self:ShowGlow()
    end
end

---Shows or hides the highlight on a host that isn't a Button, from the module's own OnEnter and
---OnLeave. A Button's shows by itself.
---@param on boolean
function Style:SetHover(on)
    if self.hover then
        self.hover:SetShown(on and true or false)
    end
end

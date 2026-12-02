-- Combat Alert: a line of text that floats up and fades above the middle of the screen when you
-- enter or leave combat, in the game's big title font, red going in and green coming out. The
-- combat log is closed to addons on Forever, so this follows the player's own combat state
-- (PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED), which is the same thing the log would say.
local _, ns = ...

local CreateFrame, UIParent, C_Timer = CreateFrame, UIParent, C_Timer

local L = ns.L
local Colors = ns.Colors

local module = ns.NewModule("CombatAlert", L.COMBATALERT_DESC, {
    enabled = false,
    entering = true,
    leaving = true,
    sound = false,
    -- Keys of ns.Sounds.CHOICES: the raid warning going in, a softer chime coming out.
    enterSound = "raidwarning",
    leaveSound = "whisper",
    scale = 100, -- percent
    duration = 2, -- seconds
    x = 0, -- the text's offset from the center of the screen
    y = 120,
    outline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the title font's own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.title = L.COMBATALERT_TITLE
module.category = "interface"
module.presets = { developer = { enabled = true } }

module.options = ns.Options({
    { key = "entering", name = L.COMBATALERT_ENTERING, description = L.COMBATALERT_ENTERING_DESC },
    { key = "leaving", name = L.COMBATALERT_LEAVING, description = L.COMBATALERT_LEAVING_DESC },
    {
        key = "duration",
        name = L.COMBATALERT_DURATION,
        description = L.COMBATALERT_DURATION_DESC,
        min = 1, max = 5, step = 1, format = ns.Text.Seconds,
    },
    { key = "sound", name = L.COMBATALERT_SOUND, description = L.COMBATALERT_SOUND_DESC,
        added = "0.9.0" },
    ns.Sounds.Option("enterSound", { name = L.COMBATALERT_ENTER_SOUND,
        description = L.COMBATALERT_ENTER_SOUND_DESC, requires = "sound", added = "1.6.0" }),
    ns.Sounds.Option("leaveSound", { name = L.COMBATALERT_LEAVE_SOUND,
        description = L.COMBATALERT_LEAVE_SOUND_DESC, requires = "sound", added = "1.6.0" }),
    -- The frame: its scale (Edit Mode's slider too) and its text's look.
    ns.EditMode.ScaleOption(nil, { section = L.EDITMODE_SECTION }),
    ns.Fonts.TextOptions(nil, { section = L.EDITMODE_SECTION, added = "1.11.0" }),
})

local RISE = 40 -- how far the text floats up, in pixels

local frame

-- The alert's frame, with `text`, `inner`, and its `group` of two animations, `rise` and `fade`.
local function newFrame(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(1, 1) -- fitted to the text (fit), so its Edit Mode box is as big as what shows
    f:SetFrameStrata("HIGH")
    -- The text sits in a child that takes the scale, so the frame's own size and position stay
    -- in screen units for Edit Mode.
    f.inner = CreateFrame("Frame", nil, f)
    f.inner:SetSize(1, 1)
    f.inner:SetPoint("CENTER") -- a scaled frame scales about its center, so keep it centered
    -- The big gold font Blizzard uses for zone names and the like.
    f.text = f.inner:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    f.text:SetPoint("CENTER")
    f.text:SetShadowOffset(1, -1)
    local group = f:CreateAnimationGroup()
    local rise = group:CreateAnimation("Translation")
    rise:SetOffset(0, RISE)
    rise:SetOrder(1)
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetOrder(1)
    f.rise, f.fade = rise, fade
    group:SetScript("OnFinished", function()
        if not ns.EditMode.IsActive() then
            f:Hide()
        end
    end)
    f.group = group
    f:Hide()
    return f
end

-- A frame hugs its text at the scale now; anchored by its center, so the text doesn't move.
local function fit(f)
    ns.EditMode.FitText(f, f.text)
end

local function place()
    frame.inner:SetScale(module.db.scale / 100)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", module.db.x, module.db.y)
    fit(frame)
end

-- A frame's text styled as Outline and Smooth Text say, set, colored, and the frame fitted to it.
local function draw(f, text, color)
    ns.Fonts.Apply(f.text, nil, nil, module.db.outline, module.db.smooth)
    f.text:SetText(text)
    f.text:SetTextColor(color[1], color[2], color[3])
    fit(f)
end

local function show(text, color)
    draw(frame, text, color)
end

-- The alert on the module's page, standing still: the entering one, or the leaving one when
-- that's the only one on.
module.preview = {
    stage = "frame",
    build = function(parent)
        return newFrame(parent)
    end,
    paint = function(stage)
        local sample, db = stage.sample, module.db
        sample.inner:SetScale(db.scale / 100)
        if db.leaving and not db.entering then
            draw(sample, L.COMBATALERT_LEAVE_TEXT, Colors.GUILD_GREEN)
        else
            draw(sample, L.COMBATALERT_ENTER_TEXT, Colors.RED)
        end
    end,
}

-- Shows `text` in a color, floating up for the set time and fading out over the second half,
-- with the sound picked for it when Play Sound is on.
local function alert(text, color, sound)
    if module.db.sound then
        ns.Sounds.Play(sound)
    end
    frame.group:Stop()
    -- Styled as each alert shows, so a change to these or to Text Style needs nothing else.
    show(text, color)
    local duration = module.db.duration
    frame.rise:SetDuration(duration)
    frame.fade:SetStartDelay(duration / 2)
    frame.fade:SetDuration(duration / 2)
    frame:SetAlpha(1)
    frame:Show()
    frame.group:Play()
end

local function entering()
    if module.db.entering then
        alert(L.COMBATALERT_ENTER_TEXT, Colors.RED, module.db.enterSound)
    end
end

local function leaving()
    if module.db.leaving then
        alert(L.COMBATALERT_LEAVE_TEXT, Colors.GUILD_GREEN, module.db.leaveSound)
    end
end

-- Debug's Test Alerts: the entering alert, then the leaving one once it has faded, out of combat.
module.debugActions = {
    {
        name = L.COMBATALERT_TEST, button = L.COMBATALERT_TEST_BUTTON,
        description = L.COMBATALERT_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS,
        fn = function()
            if not frame then
                return
            end
            entering()
            C_Timer.After(module.db.duration + 0.5, function()
                if module.enabled then
                    leaving()
                end
            end)
        end,
    },
}

-- Edit Mode -------------------------------------------------------------------------------------

-- In Edit Mode the text stays up, so it can be placed.
local function sample(active)
    frame.group:Stop()
    if active then
        show(L.COMBATALERT_ENTER_TEXT, Colors.RED)
        frame:SetAlpha(1)
        frame:Show()
    else
        frame:Hide()
    end
end

function module:OnEnable()
    frame = frame or newFrame(UIParent)
    place()
    self:On("PLAYER_REGEN_DISABLED", entering)
    self:On("PLAYER_REGEN_ENABLED", leaving)
    ns.EditMode.RegisterModule(self, frame, L.COMBATALERT_TITLE, place, sample)
end

function module:OnDisable()
    if frame then
        ns.EditMode.Unregister(frame)
        frame.group:Stop()
        frame:Hide()
    end
end

-- Picking a sound plays it, as every Sound dropdown's description says. A new look for the text
-- redraws Edit Mode's sample, and its box with it.
function module:OnOptionChanged(key)
    if key == "enterSound" or key == "leaveSound" then
        ns.Sounds.Play(self.db[key])
    elseif (key == "outline" or key == "smooth") and self.enabled and frame and ns.EditMode.IsActive() then
        sample(true)
    end
end

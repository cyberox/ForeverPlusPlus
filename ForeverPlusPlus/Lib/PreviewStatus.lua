-- The status bar stage of Lib/Previews.lua: sample experience and reputation bars, for the
-- Settings pages of the modules that draw on them. Its own file, since Previews.lua was at
-- Lua's limit of 200 locals.
local _, ns = ...

local ipairs, ceil, max, CreateFrame = ipairs, math.ceil, math.max, CreateFrame

local Frames, Previews = ns.Frames, ns.Previews
local hoverable = Previews.Hoverable

-- The status bar stage ----------------------------------------------------------------------------
-- Blizzard's experience and reputation bars, one over the other, with a made-up character's
-- numbers (`Previews.STATUS`): rested, with quests in the log, and partway into Honored with a
-- faction. Each is shaped as Blizzard's bar is where our modules reach into it: `StatusBar` (the
-- fill), `OverlayFrame` with Blizzard's `Text`, and `ShouldBarTextBeDisplayed`, true under the
-- mouse, as Blizzard's text shows only there. `bar.dividers` are the lines Solid Bar takes off,
-- and a module gives `bar.tooltip` what its tooltip for the bar is.

local STATUS_WIDTH, STATUS_HEIGHT, STATUS_GAP = 380, 11, 16
local STATUS_DIVIDERS = 19 -- the lines over a bar, as Blizzard's has

---The made-up numbers the status bar stage shows, for the modules that write their own text from
---them. Experience: `current` of `max`, `rested`, the quest XP `ready` to turn in and in `all`
---the log, and the XP per hour (`rate`). Reputation: `value` of `max` into standing `reaction`,
---`total` in all, and what the session `gained` and at what `rate`; `name` once the stage is up.
Previews.STATUS = {
    experience = { current = 41200, max = 98000, rested = 14700, ready = 6500, all = 15900, rate = 24600 },
    -- Honored (5) with Argent Dawn, faction 529 (Faction table, build 1.60.1.71139).
    reputation = { id = 529, reaction = 5, value = 4200, max = 12000, total = 13200, gained = 350,
        rate = 1400 },
}

local function statusAtlas(texture, atlas, r, g, b, a)
    if Frames.HasAtlas(atlas) then
        texture:SetAtlas(atlas)
    else
        texture:SetColorTexture(r, g, b, a or 1)
    end
end

local function statusTooltip(bar)
    if bar.tooltip then
        bar.tooltip(bar)
    end
end

local function newStatusBar(stage, parent, value, top, fillAtlas, r, g, b)
    ---@type table
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(STATUS_WIDTH, STATUS_HEIGHT)
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetPoint("TOPLEFT", -1, 1)
    back:SetPoint("BOTTOMRIGHT", 1, -1)
    back:SetColorTexture(0, 0, 0, 0.7)
    local status = CreateFrame("StatusBar", nil, bar)
    status:SetAllPoints()
    status:SetStatusBarTexture(Frames.HasAtlas(fillAtlas) and fillAtlas
        or "Interface\\TargetingFrame\\UI-StatusBar")
    if not Frames.HasAtlas(fillAtlas) then
        status:SetStatusBarColor(r, g, b)
    end
    status:SetMinMaxValues(0, top)
    status:SetValue(value)
    bar.StatusBar = status
    -- The lines, over the fill and anything a module fills on after it.
    local lines = CreateFrame("Frame", nil, bar)
    lines:SetAllPoints()
    lines:SetFrameLevel(status:GetFrameLevel() + 3)
    bar.dividers = {}
    for index = 1, STATUS_DIVIDERS do
        local line = lines:CreateTexture(nil, "OVERLAY")
        line:SetSize(2, STATUS_HEIGHT)
        line:SetPoint("CENTER", bar, "LEFT", index * STATUS_WIDTH / (STATUS_DIVIDERS + 1), 0)
        line:SetColorTexture(0, 0, 0, 0.55)
        bar.dividers[index] = line
    end
    local overlay = CreateFrame("Frame", nil, bar)
    overlay:SetAllPoints()
    overlay:SetFrameLevel(status:GetFrameLevel() + 4)
    overlay.Text = overlay:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
    overlay.Text:SetPoint("CENTER")
    bar.OverlayFrame = overlay
    function bar:ShouldBarTextBeDisplayed()
        return stage.hovered == self
    end
    hoverable(stage, bar, statusTooltip, true)
    return bar
end

-- The game's bars are wider than the page (571 to our 380), and a module's text can need all of
-- that. So the bars are as wide as the page until a module asks for more (`stage.Widen`), and a
-- wider pair slides slowly from end to end behind the stage's edges, at its real size: shrunk to
-- fit, the text couldn't be read, and broken in two it wasn't the bar's.
local STATUS_PAN = 12 -- seconds from one end to the other and back

-- Makes both bars `width` wide, with their lines and the rested XP to match.
local function sizeStatus(stage, width)
    stage.barWidth = width
    stage.strip:SetWidth(width)
    for _, bar in ipairs({ stage.reputation, stage.experience }) do
        bar:SetWidth(width)
        for index, line in ipairs(bar.dividers) do
            line:SetPoint("CENTER", bar, "LEFT", index * width / (STATUS_DIVIDERS + 1), 0)
        end
    end
    local xp = Previews.STATUS.experience
    stage.rested:SetWidth(width * xp.rested / xp.max)
end

local function buildStatus(stage, frame)
    local xp, rep = Previews.STATUS.experience, Previews.STATUS.reputation
    local reputation = _G.C_Reputation
    local data = reputation and reputation.GetFactionDataByID and reputation.GetFactionDataByID(rep.id)
    rep.name = data and ns.IsText(data.name, true) and data.name or _G.REPUTATION or ""

    -- The bars are on a strip that slides behind the stage's edges while it's wider than them.
    frame:SetClipsChildren(true)
    local strip = CreateFrame("Frame", nil, frame)
    strip:SetSize(STATUS_WIDTH, STATUS_HEIGHT * 2 + STATUS_GAP + 4)
    strip:SetPoint("TOPLEFT")
    stage.strip = strip
    stage.reputation = newStatusBar(stage, strip, rep.value, rep.max,
        "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Green", 0.1, 0.7, 0.1)
    stage.reputation:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, -2)
    stage.experience = newStatusBar(stage, strip, xp.current, xp.max,
        "UI-HUD-ExperienceBar-Fill-Rested", 0, 0.39, 0.88)
    stage.experience:SetPoint("TOPLEFT", stage.reputation, "BOTTOMLEFT", 0, -STATUS_GAP)
    -- Rested XP ahead of the fill, as Blizzard's bar shows it (ExhaustionLevelFillBar).
    local status = stage.experience.StatusBar
    local rested = status:CreateTexture(nil, "ARTWORK")
    statusAtlas(rested, "UI-HUD-ExperienceBar-Fill-Rested", 0, 0.39, 0.88)
    rested:SetAlpha(0.45)
    rested:SetPoint("TOPLEFT", status:GetStatusBarTexture(), "TOPRIGHT")
    rested:SetPoint("BOTTOMLEFT", status:GetStatusBarTexture(), "BOTTOMRIGHT")
    stage.rested = rested
    sizeStatus(stage, STATUS_WIDTH)

    ---Makes the bars at least `width` wide for this painting, for text that needs it. Returns
    ---whether they grew, for a module to draw again what it sized to the bar.
    ---@param width number
    ---@return boolean
    function stage.Widen(width)
        if ns.IsNumber(width) and width > stage.barWidth then
            sizeStatus(stage, ceil(width))
            return true
        end
        return false
    end

    -- Slides a wider strip from end to end, easing at each, and holds still under the mouse.
    local at = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        local over = stage.barWidth - STATUS_WIDTH
        local x = 0
        if over > 0 then
            if not stage.hovered then
                at = at + elapsed
            end
            x = over * (0.5 - 0.5 * math.cos(at / STATUS_PAN * 2 * math.pi))
        end
        strip:SetPoint("TOPLEFT", frame, "TOPLEFT", -x, 0)
    end)
end

-- Each bar as Blizzard draws it: its lines on, and its own text only under the mouse.
local function resetStatus(stage)
    sizeStatus(stage, STATUS_WIDTH)
    local xp, rep = Previews.STATUS.experience, Previews.STATUS.reputation
    local progress = _G.REPUTATION_PROGRESS_FORMAT or "%s / %s"
    stage.experience.OverlayFrame.Text:SetFormattedText(_G.XP_STATUS_BAR_TEXT or "XP: %d/%d",
        xp.current, xp.max)
    stage.reputation.OverlayFrame.Text:SetText(rep.name .. " " .. progress:format(rep.value, rep.max))
    for _, bar in ipairs({ stage.experience, stage.reputation }) do
        bar.tooltip = nil
        bar.OverlayFrame:Show()
        bar.OverlayFrame.Text:SetShown(stage.hovered == bar)
        for _, line in ipairs(bar.dividers) do
            line:SetAlpha(1)
        end
    end
end

Previews.NewStage("statusbar", {
    width = STATUS_WIDTH,
    height = STATUS_HEIGHT * 2 + STATUS_GAP + 4,
    build = buildStatus,
    reset = resetStatus,
})

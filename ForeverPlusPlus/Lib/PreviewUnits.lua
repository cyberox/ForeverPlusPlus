-- The nameplate and unit frames stages of Lib/Previews.lua: sample nameplates, and sample
-- player, target, and party frames, for the Settings pages of the modules that draw on them.
-- Their own file, since Previews.lua was at Lua's limit of 200 locals.
local _, ns = ...

local ipairs, floor, ceil, max = ipairs, math.floor, math.ceil, math.max
local CreateFrame, UnitLevel = CreateFrame, UnitLevel

local L = ns.L
local Frames, Previews = ns.Frames, ns.Previews
local hoverable = Previews.Hoverable
local SPEAKERS = Previews.SPEAKERS

-- The nameplate stage -------------------------------------------------------------------------------
-- Six enemy NPCs' plates and three friendly ones (`sample.friendly`: two players, one hurt, and
-- an NPC with a `title`), drawn as Forever's default nameplate style (Thin) draws one, from
-- Blizzard_NamePlates.xml, Blizzard_NamePlateUnitFrame.lua's UpdateAnchors, and Camelot's
-- Blizzard_NamePlateLevelFrame.xml (wow-ui-source's `forever` branch, read 2026-12-04): a bar 10
-- tall in the cooldown manager's bar art over its dark backing, the name centered over the bar and
-- the level box, the boxed level 5 past the bar's right end, an elite's, rare's, or boss's dragon
-- (20 by 20) at its left end, and the white border round the target's bar with the others'
-- darkened a little. Only the bar is shorter than a real one, so two plates fit across the page
-- with room beside each for what a module puts there.
--
-- Each is shaped as Blizzard's UnitFrame is where Nameplates.Parts and our modules look: `name`,
-- `HealthBarsContainer` with its `healthBar` (on the plate too), `classificationIndicator`,
-- `PlayerLevelDiffFrame` (the boxed level, which fades with the bar), and on a friendly one
-- `LevelFrame` with its `LevelText`, empty as it is outside the Classic style. `stage.target` is
-- the one targeted: the sample's `target` at first, then whichever the player clicks.
-- `stage.plates` lists them, each with `sample`: `classification` (as UnitClassification gives
-- it), `caster`, `level` (against the character's; false for a skull), `quest` ({ current,
-- needed, kind, percent }, an objective's progress), and `hover` (the one under the mouse while
-- Mouse Over is ticked). `Previews.PlateHovered` says whether a plate is under the mouse: the
-- real mouse, or else that one.

-- A mark a module sizes for a real plate (Quest Nameplates' icon and count) is drawn at
-- `stage.markScale` of that, or it's big beside these shorter bars; wider bars pushed the marks
-- out of the box.
local PLATE_WIDTH, PLATE_HEIGHT, PLATE_COLUMNS, PLATE_ROWS = 176, 46, 2, 5
local PLATE_BAR_WIDTH, PLATE_BAR_HEIGHT = 74, 10 -- SMALL_HEALTH_BAR_HEIGHT; a real bar is 173 wide
local PLATE_LEVEL_WIDTH, PLATE_LEVEL_GAP = 28, 5 -- LEVEL_INDICATOR_WIDTH, and the level box's anchor
local PLATE_DRAGON = 20 -- ClassificationFrame's size
-- The whole sample a little bigger than laid out, as far as the page has room: at its own size
-- the name-only friendly plates were hard to read. The marks stay the size they were on the page.
local PLATE_SCALE = 1.05
local PLATE_MARK_SCALE = 0.75 / PLATE_SCALE
local PLATE_BAR_FILE = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
local PLATE_BAR, PLATE_BAR_BACK = "UI-HUD-CoolDownManager-Bar", "UI-HUD-CoolDownManager-Bar-BG"
local PLATE_SELECTED = "UI-HUD-Nameplates-Selected" -- NamePlateConstants.SELECTED_BORDER_ATLAS
local PLATE_DESELECTED = "ui-hud-nameplates-deselected-overlay"
local PLATE_SKULL = "ui-hud-nameplates-levelindicator-skull"
local DRAGONS = { elite = "nameplates-icon-elite-gold", worldboss = "nameplates-icon-elite-gold",
    rare = "nameplates-icon-elite-silver" }

local PLATES = {
    { name = L.PREVIEW_PLATE_QUEST, health = 1, level = 0, quest = { 3, 8, "monster" } },
    { name = L.PREVIEW_PLATE_ENEMY, health = 0.7, level = -4, hover = true },
    { name = L.PREVIEW_PLATE_CASTER, health = 1, level = 1, caster = true, quest = { 8, 8, "done" } },
    { name = L.PREVIEW_PLATE_ELITE, health = 0.85, level = 3, classification = "elite", quest = { 5, 10, "item" } },
    { name = L.PREVIEW_PLATE_RARE, health = 1, level = 2, classification = "rare", target = true },
    { name = L.PREVIEW_PLATE_BOSS, health = 0.55, level = false, classification = "worldboss" },
    { name = L.PREVIEW_PLATE_PLAYER, health = 1, level = 0, friendly = "player" },
    { name = L.PREVIEW_PLATE_HURT, health = 0.6, level = 0, friendly = "player" },
    { name = L.PREVIEW_PLATE_NPC, health = 1, level = 0, friendly = "npc", title = L.TOWNSFOLK_INNKEEPER },
}
-- Blizzard's bar colors: a hostile NPC's red, a friendly player's blue, a friendly NPC's green.
local PLATE_COLORS = { player = { 0, 0, 1 }, npc = { 0, 1, 0 } }

-- The boxed level past a bar's right end (Camelot's NameplateLevelFrame), a child of the bar's
-- container so it fades with the bar on a plate showing only a name.
local function plateLevel(container, bar)
    local box = CreateFrame("Frame", nil, container)
    box:SetPoint("TOPLEFT", bar, "TOPRIGHT", PLATE_LEVEL_GAP, 3)
    box:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT", PLATE_LEVEL_GAP, -2)
    box:SetWidth(PLATE_LEVEL_WIDTH)
    local art = box:CreateTexture(nil, "BACKGROUND")
    art:SetAllPoints()
    -- Forever's own box first, then Mainline's. Probe: without either, a dark box.
    local atlas = Frames.FirstAtlas("ui-hud-nameplates-levelindicator-rectangle-c60",
        "ui-hud-nameplates-levelindicator")
    if atlas then
        art:SetAtlas(atlas)
    else
        art:SetColorTexture(0, 0, 0, 0.7)
    end
    box.playerLevelDiffIcon = art
    local text = box:CreateFontString(nil, "OVERLAY")
    text:SetFontObject(_G.SystemFont_NamePlateLevel or _G.GameFontNormalSmall)
    text:SetPoint("CENTER")
    box.playerLevelDiffText = text
    local skull = box:CreateTexture(nil, "OVERLAY")
    skull:SetSize(18, 18)
    skull:SetPoint("CENTER")
    if not Frames.SetArt(skull, PLATE_SKULL, "Interface\\TargetingFrame\\UI-TargetingFrame-Skull") then
        skull:SetSize(14, 14)
    end
    box.highLevelTexture = skull
    return box
end

local function buildPlates(stage, frame)
    stage.plates = {}
    stage.markScale = PLATE_MARK_SCALE
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetScale(PLATE_SCALE)
    holder:SetSize(PLATE_COLUMNS * PLATE_WIDTH, PLATE_ROWS * PLATE_HEIGHT)
    holder:SetPoint("TOPLEFT")
    frame = holder
    local border = _G.NAMEPLATE_BORDER_TARGET_COLOR
    for index, sample in ipairs(PLATES) do
        local plate = CreateFrame("Frame", nil, frame)
        plate:SetSize(PLATE_WIDTH, PLATE_HEIGHT)
        local column, row = (index - 1) % PLATE_COLUMNS, floor((index - 1) / PLATE_COLUMNS)
        plate:SetPoint("TOPLEFT", column * PLATE_WIDTH, -row * PLATE_HEIGHT)
        plate.sample = sample
        local container = CreateFrame("Frame", nil, plate)
        container:SetSize(PLATE_BAR_WIDTH, PLATE_BAR_HEIGHT)
        local dragon = DRAGONS[sample.classification]
        dragon = dragon and Frames.HasAtlas(dragon) and dragon
        -- The dragon, the bar, and the level box together sit in the middle of the cell.
        local content = (dragon and PLATE_DRAGON or 0) + PLATE_BAR_WIDTH + PLATE_LEVEL_GAP + PLATE_LEVEL_WIDTH
        container:SetPoint("CENTER", (dragon and PLATE_DRAGON or 0) + PLATE_BAR_WIDTH / 2 - content / 2, -7)
        local bar = CreateFrame("StatusBar", nil, container)
        bar:SetAllPoints()
        bar:SetStatusBarTexture(PLATE_BAR_FILE)
        Frames.SetArt(bar:GetStatusBarTexture(), PLATE_BAR)
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(sample.health)
        -- The backing reaches past the bar as Blizzard's does (UpdateAnchors). Probe: without the
        -- atlas, a dark edge round the bar.
        local back = bar:CreateTexture(nil, "BACKGROUND")
        if Frames.SetArt(back, PLATE_BAR_BACK) then
            back:SetPoint("TOPLEFT", -2, 3)
            back:SetPoint("BOTTOMRIGHT", 6, -6)
        else
            back:SetPoint("TOPLEFT", -1, 1)
            back:SetPoint("BOTTOMRIGHT", 1, -1)
            back:SetColorTexture(0, 0, 0, 0.7)
        end
        -- The target's border round the backing, and the overlay that darkens every other bar
        -- (NamePlateHealthBarMixin:UpdateSelectionBorder). Probe: neither without its atlas.
        if Frames.HasAtlas(PLATE_SELECTED) then
            local selected = bar:CreateTexture(nil, "OVERLAY")
            selected:SetAtlas(PLATE_SELECTED)
            selected:SetPoint("TOPLEFT", back, "TOPLEFT", -1, 1)
            selected:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", -3, 3)
            if border then
                selected:SetVertexColor(border.r, border.g, border.b)
            end
            bar.selectedBorder = selected
        end
        if Frames.HasAtlas(PLATE_DESELECTED) then
            local dimmed = bar:CreateTexture(nil, "OVERLAY")
            dimmed:SetAtlas(PLATE_DESELECTED)
            dimmed:SetPoint("TOPLEFT", 0, 1)
            dimmed:SetPoint("BOTTOMRIGHT", 0, -1)
            bar.deselectedOverlay = dimmed
        end
        container.healthBar = bar
        plate.healthBar = bar
        plate.HealthBarsContainer = container
        plate.PlayerLevelDiffFrame = plateLevel(container, bar)
        local name = plate:CreateFontString(nil, "OVERLAY")
        -- The family Blizzard's plates give a name on Forever (Lib/Nameplates.lua), centered over
        -- the bar and the level box (the Above Health Bar anchors, with Forever's justification).
        name:SetFontObject(ns.Nameplates.FONTS.OUTLINE)
        name:SetPoint("BOTTOM", container, "TOP", (PLATE_LEVEL_GAP + PLATE_LEVEL_WIDTH) / 2, 2)
        name:SetText(sample.name)
        plate.name = name
        if sample.friendly then
            -- The level in the bar's end with the Classic health bar only, so empty here; a
            -- friendly plate module draws its own level by the name from it.
            local level = CreateFrame("Frame", nil, plate)
            level:SetSize(15, 15)
            level:SetPoint("RIGHT", container, "RIGHT")
            level.LevelText = level:CreateFontString(nil, "OVERLAY")
            level.LevelText:SetFontObject(_G.SystemFont_NamePlateLevel or _G.GameFontNormalSmall)
            level.LevelText:SetPoint("CENTER")
            plate.LevelFrame = level
        end
        if dragon then
            local mark = container:CreateTexture(nil, "OVERLAY")
            mark:SetAtlas(dragon)
            mark:SetSize(PLATE_DRAGON, PLATE_DRAGON)
            mark:SetPoint("RIGHT", container, "LEFT")
            plate.classificationIndicator = mark
        end
        -- The plate under the real mouse is `stage.hovered`, and a click targets one.
        hoverable(stage, plate, nil, true)
        plate:SetScript("OnMouseUp", function(self)
            stage.target = self
            Previews.Paint(stage.name)
        end)
        if sample.target then
            stage.target = plate
        end
        stage.plates[index] = plate
    end
end

-- An enemy NPC's bar in Blizzard's hostile red, and its name white. A friendly one's in its own
-- color, without the label a plate module gave it. Every plate's level in its box, in the color
-- of how hard it is for the character, the target's bar bordered and the others' darkened.
local function resetPlates(stage)
    local own = UnitLevel("player")
    own = ns.IsNumber(own) and own or 1
    for _, plate in ipairs(stage.plates) do
        local sample = plate.sample
        local color = PLATE_COLORS[sample.friendly]
        plate.HealthBarsContainer:SetScale(1)
        if color then
            plate.healthBar:SetStatusBarColor(color[1], color[2], color[3])
            ns.PlateLabel.Clear(plate)
            plate.HealthBarsContainer:SetAlpha(1)
            plate.name:SetAlpha(1)
            plate.LevelFrame:SetAlpha(1)
        else
            plate.healthBar:SetStatusBarColor(1, 0, 0)
        end
        plate.name:SetTextColor(1, 1, 1)
        local box = plate.PlayerLevelDiffFrame
        local level = sample.level and max(own + sample.level, 1)
        box.highLevelTexture:SetShown(not level)
        box.playerLevelDiffText:SetText(level or "")
        local hard = level and not sample.friendly and ns.Colors.Difficulty(level)
        if hard then
            box.playerLevelDiffText:SetTextColor(hard.r, hard.g, hard.b)
        else
            box.playerLevelDiffText:SetTextColor(1, 0.82, 0)
        end
        local bar = plate.healthBar
        if bar.selectedBorder then
            bar.selectedBorder:SetShown(plate == stage.target)
        end
        if bar.deselectedOverlay then
            bar.deselectedOverlay:SetShown(plate ~= stage.target)
        end
    end
end

---Whether a sample plate is the one under the mouse: the one the real mouse is over, or with it
---on none of them the sample's own while Mouse Over is ticked.
---@param stage table the nameplate stage
---@param plate table one of `stage.plates`
---@return boolean
function Previews.PlateHovered(stage, plate)
    if stage.hovered then
        return stage.hovered == plate
    end
    return stage.situation.mouseover and plate.sample.hover or false
end

Previews.NewStage("nameplate", {
    tab = L.NAMEPLATES_TITLE,
    tall = true,
    width = ceil(PLATE_COLUMNS * PLATE_WIDTH * PLATE_SCALE),
    height = ceil(PLATE_ROWS * PLATE_HEIGHT * PLATE_SCALE),
    situations = {
        { "mouseover", L.PREVIEW_MOUSEOVER },
        { "dungeon", L.PREVIEW_DUNGEON },
    },
    build = buildPlates,
    reset = resetPlates,
})

-- The unit frames stage ---------------------------------------------------------------------------
-- Blizzard's player and target frames and two party members, at the sizes and places of
-- Blizzard_UnitFrame's Mainline/PlayerFrame.xml, TargetFrame.xml, and PartyFrameTemplates.xml with
-- Camelot's PlayerFrame.lua and TargetFrame.lua over them (wow-ui-source's `forever` branch, read
-- 2026-12-02), and with the parts our modules reach into under the names the real frames have:
--   * `stage.player`: `PlayerFrameContainer` (`PlayerPortrait`, `FrameTexture`) and
--     `PlayerFrameContent.PlayerFrameContentMain` (`LevelBackgroundCircle`, `LevelText`, which
--     the real frame has as the global PlayerLevelText, `HealthBarsContainer`, and
--     `ManaBarArea.ManaBar`).
--   * `stage.target`: `TargetFrameContainer` (`Portrait`, `FrameTexture`) and
--     `TargetFrameContent.TargetFrameContentMain` (`ReputationColor`, `Name`,
--     `LevelBackgroundCircle`, `LevelText`, `HealthBarsContainer`, `ManaBar`).
--   * `stage.party`, two members: `Portrait`, `Texture`, `Name`, `HealthBarContainer` and
--     `ManaBar`, each with `CenterText`, `LeftText`, and `RightText`.
-- Each also has what UnitFrame_Initialize gives a real one (`name`, `healthbar`, with the bar's
-- `unitFrame`), a `unit` that is nobody's, and `sample`: `part` (the frame it stands for:
-- "player", "target", "party"), `name`, `level`, and `class`, or for an NPC `reaction` ("hostile",
-- or none for a friendly one). `stage.frames` lists all four. The player is the character, and a
-- druid is in Cat Form, with `mana` and `manaMax` to show; the others are made up, the target
-- whichever the one situation picks: a player, an enemy, or a friendly NPC.
-- The bars' text follows the game's Status Text settings as Blizzard's does: always with it on,
-- else under the mouse (`stage.TextShown(frame)`).

local UNIT_SCALE = 0.85 -- of Blizzard's own size, so the player and target fit side by side
local UNIT_WIDTH, UNIT_HEIGHT = 232, 100 -- PlayerFrame's and TargetFrame's
local PARTY_WIDTH, PARTY_HEIGHT, PARTY_GAP = 120, 53, 12 -- a PartyMemberFrameTemplate's
local UNIT_ROW = 92 -- how far down the party members start: under the big frames' art
local UNIT_FILL = "Interface\\TargetingFrame\\UI-StatusBar" -- a bar's fill without its atlas
local UNIT_ART = "UI-HUD-UnitFrame-"
local UNIT_CIRCLE = "UI-HUD-UnitFrame-SmallCircle"
-- A power's fill art by name, and Blizzard's color for it (PowerBarColor) without the art.
local POWER = {
    MANA = { "Mana", 0, 0, 1 },
    RAGE = { "Rage", 1, 0, 0 },
    ENERGY = { "Energy", 1, 1, 0 },
}
-- The power a class's bar shows; a druid's as in Cat Form. Mana for the rest.
local CLASS_POWER = { WARRIOR = "RAGE", ROGUE = "ENERGY", DRUID = "ENERGY" }
-- UnitSelectionColor's, for the strip behind the target's name.
local SELECTION = { player = { 0, 0, 1 }, hostile = { 1, 0, 0 }, friendly = { 0, 1, 0 } }

-- Forever draws its unit frames from its own sheet, through the `-c60` atlases
-- (docs/forever-api.md, "Unit frames"); Mainline's are behind in case a patch drops one.
local function unitAtlas(name)
    return Frames.FirstAtlas((UNIT_ART .. name):lower() .. "-c60", UNIT_ART .. name)
end

local function unitArt(texture, name)
    local atlas = unitAtlas(name)
    if atlas then
        texture:SetAtlas(atlas, true)
    end
end

-- A bar with Blizzard's fill, or a plain one in its color on a client without the art.
local function newUnitBar(parent, width, height, art, r, g, b)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(width, height)
    local atlas = unitAtlas(art)
    bar:SetStatusBarTexture(atlas or UNIT_FILL)
    if not atlas then
        bar:SetStatusBarColor(r, g, b)
    end
    bar:SetMinMaxValues(0, 1)
    return bar
end

local function newPowerBar(parent, width, height, art, power)
    local info = POWER[power] or POWER.MANA
    return newUnitBar(parent, width, height, art .. "-Bar-" .. info[1], info[2], info[3], info[4])
end

-- Blizzard's mask over a bar's fill, which rounds its ends into the frame art.
local function maskUnitBar(bar, owner, art, anchor, x, y, width, height)
    local atlas = unitAtlas(art)
    if not atlas then
        return
    end
    local mask = owner:CreateMaskTexture()
    mask:SetAtlas(atlas, true)
    if width then
        mask:SetWidth(width)
    end
    if height then
        mask:SetHeight(height)
    end
    mask:SetPoint("TOPLEFT", anchor, "TOPLEFT", x, y)
    bar:GetStatusBarTexture():AddMaskTexture(mask)
end

-- A bar's three texts, named on `holder` as Blizzard's are (a health bar's container, a mana bar
-- itself) and placed on it, but made on the frame's overlay so they draw over the fill
-- (Blizzard's bars are at their parent's frame level, which gives the same), and listed for the
-- stage to write.
local function unitTexts(frame, bar, holder, keys, value, top, leftX, rightX, centerX)
    local texts = {}
    for index, point in ipairs({ "CENTER", "LEFT", "RIGHT" }) do
        local text = frame.overlay:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
        text:SetPoint(point, holder, point, index == 1 and (centerX or 0) or index == 2 and leftX or rightX, 0)
        holder[keys[index]] = text
        texts[index] = text
    end
    frame.bars[#frame.bars + 1] = { bar = bar, texts = texts, value = value, max = top }
    bar:SetValue(value / top)
end

local function newUnitPortrait(owner, size, point, x, y)
    local portrait = owner:CreateTexture(nil, "BACKGROUND", nil, 1)
    portrait:SetSize(size, size)
    portrait:SetPoint(point, x, y)
    local mask = owner:CreateMaskTexture()
    if Frames.HasAtlas("CircleMask") then
        mask:SetAtlas("CircleMask")
    else
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    end
    mask:SetAllPoints(portrait)
    portrait:AddMaskTexture(mask)
    return portrait
end

-- The character's own portrait, a made-up player's class icon, or the silhouette for an NPC.
local function setUnitPortrait(texture, sample)
    local icon = sample.class and "classicon-" .. sample.class:lower()
    texture:SetTexCoord(0, 1, 0, 1)
    if sample.unit then
        _G.SetPortraitTexture(texture, sample.unit)
    elseif icon and Frames.HasAtlas(icon) then
        texture:SetAtlas(icon)
    else
        texture:SetTexture("Interface\\CharacterFrame\\TempPortrait")
    end
end

local function newUnitFrame(stage, parent, width, height, sample)
    ---@type table
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(width, height)
    frame.sample, frame.unit, frame.bars = sample, "none", {}
    frame.overlay = CreateFrame("Frame", nil, frame)
    frame.overlay:SetAllPoints()
    frame.overlay:SetFrameLevel(frame:GetFrameLevel() + 6)
    -- The mouse over a frame shows its bars' text, as on Blizzard's.
    hoverable(stage, frame, nil, true)
    return frame
end

-- The two frames a big unit frame is made of: its art, and over it its content.
local function unitLayers(frame)
    local level = frame:GetFrameLevel()
    local container = CreateFrame("Frame", nil, frame)
    container:SetAllPoints()
    container:SetFrameLevel(level + 1)
    local content = CreateFrame("Frame", nil, frame)
    content:SetAllPoints()
    content:SetFrameLevel(level + 2)
    local main = CreateFrame("Frame", nil, content)
    main:SetAllPoints()
    main:SetFrameLevel(level + 3)
    return container, content, main
end

-- The level in its circle, as Camelot's PlayerFrame_OnLoad and TargetFrameMixin:OnLoad place it.
local function unitLevel(main, point, x, y)
    local circle = main:CreateTexture(nil, "OVERLAY", nil, 3)
    if Frames.HasAtlas(UNIT_CIRCLE) then
        circle:SetAtlas(UNIT_CIRCLE, true)
    else
        circle:SetSize(39, 39)
    end
    circle:SetPoint(point, x, y)
    main.LevelBackgroundCircle = circle
    local text = main:CreateFontString(nil, "OVERLAY",
        _G.WhiteLargeNumberFont and "WhiteLargeNumberFont" or "GameFontNormalSmall")
    text:SetDrawLayer("OVERLAY", 4)
    text:SetPoint("CENTER", circle, "CENTER", 0, -0.5)
    main.LevelText = text
end

local function buildPlayerFrame(stage, parent, sample)
    local frame = newUnitFrame(stage, parent, UNIT_WIDTH, UNIT_HEIGHT, sample)
    local container, content, main = unitLayers(frame)
    frame.PlayerFrameContainer, frame.PlayerFrameContent = container, content
    content.PlayerFrameContentMain = main
    container.PlayerPortrait = newUnitPortrait(container, 60, "TOPLEFT", 24, -19)
    container.FrameTexture = container:CreateTexture(nil, "BACKGROUND", nil, 2)
    container.FrameTexture:SetPoint("CENTER")
    unitArt(container.FrameTexture, "Player-PortraitOn")

    frame.name = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.name:SetSize(116, 12)
    frame.name:SetJustifyH("CENTER")
    frame.name:SetPoint("CENTER", main, "TOPLEFT", 149, -37)
    unitLevel(main, "BOTTOMLEFT", 13, 7)

    -- Camelot's PlayerFrame_UpdateHealthBarVisuals and PlayerFrame_UpdateManaBarVisuals.
    ---@type table
    local health = CreateFrame("Frame", nil, main)
    health:SetSize(124, 15)
    health:SetPoint("TOPLEFT", 87, -46)
    local bar = newUnitBar(health, 124, 20, "Player-PortraitOn-Bar-Health", 0, 1, 0)
    bar:SetPoint("TOPLEFT", health, "TOPLEFT", 0, 3)
    maskUnitBar(bar, health, "Player-PortraitOn-Bar-Health-Mask", bar, -2, 6, nil, 32)
    health.HealthBar, main.HealthBarsContainer = bar, health
    frame.healthbar, bar.unitFrame, bar.unit = bar, frame, frame.unit
    unitTexts(frame, bar, health,{ "HealthBarText", "LeftText", "RightText" },
        sample.health, sample.healthMax, 2, -2)
    ---@type table
    local mana = newPowerBar(main, 124, 10, "Player-PortraitOn", sample.power)
    mana:SetPoint("TOPLEFT", 87, -61)
    maskUnitBar(mana, mana, "Player-PortraitOn-Bar-Mana-Mask", mana, -2, 2, 128)
    main.ManaBarArea = { ManaBar = mana }
    unitTexts(frame, mana, mana, { "ManaBarText", "LeftText", "RightText" },
        sample.powerValue, sample.powerMax, 2, -2)
    return frame
end

local function buildTargetFrame(stage, parent, sample)
    local frame = newUnitFrame(stage, parent, UNIT_WIDTH, UNIT_HEIGHT, sample)
    local container, content, main = unitLayers(frame)
    frame.TargetFrameContainer, frame.TargetFrameContent = container, content
    content.TargetFrameContentMain, content.TargetFrameContentContextual = main, {}
    container.Portrait = newUnitPortrait(container, 58, "TOPRIGHT", -26, -19)
    container.FrameTexture = container:CreateTexture(nil, "BACKGROUND", nil, 2)
    container.FrameTexture:SetPoint("CENTER")
    unitArt(container.FrameTexture, "Target-PortraitOn")

    -- The strip behind the name, and the name on it, where Camelot's OnLoad moves them.
    local strip = main:CreateTexture(nil, "BACKGROUND")
    strip:SetPoint("TOPRIGHT", main, "TOPRIGHT", -82, -26)
    unitArt(strip, "Target-PortraitOn-Type")
    main.ReputationColor = strip
    main.Name = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    main.Name:SetSize(117, 12)
    main.Name:SetJustifyH("CENTER")
    main.Name:SetPoint("TOPLEFT", strip, "TOPRIGHT", -126, -4)
    frame.name = main.Name
    unitLevel(main, "BOTTOMRIGHT", -13, 7)

    -- Camelot's TargetFrameMixin:UpdateHealthBarVisuals and OnLoad.
    ---@type table
    local health = CreateFrame("Frame", nil, main)
    health:SetSize(126, 15)
    health:SetPoint("BOTTOMRIGHT", container, "LEFT", 147, -9)
    local bar = newUnitBar(health, 126, 20, "Target-PortraitOn-Bar-Health", 0, 1, 0)
    bar:SetPoint("TOPLEFT", health, "TOPLEFT", 0, 3)
    maskUnitBar(bar, health, "Target-PortraitOn-Bar-Health-Mask", health, -1, 9)
    health.HealthBar, main.HealthBarsContainer = bar, health
    frame.healthbar, bar.unitFrame, bar.unit = bar, frame, frame.unit
    unitTexts(frame, bar, health,{ "HealthBarText", "LeftText", "RightText" },
        sample.health, sample.healthMax, 2, -3)
    ---@type table
    local mana = newPowerBar(main, 134, 10, "Target-PortraitOn", "MANA")
    mana:SetPoint("TOPRIGHT", health, "BOTTOMRIGHT", 4, -1)
    maskUnitBar(mana, mana, "Target-PortraitOn-Bar-Mana-Mask", mana, -61, 3)
    main.ManaBar = mana
    unitTexts(frame, mana, mana, { "ManaBarText", "LeftText", "RightText" },
        sample.powerValue, sample.powerMax, 6, -7)
    return frame
end

-- PartyMemberFrameMixin.ArtLayoutInfo.Player's numbers.
local function buildPartyFrame(stage, parent, sample)
    local frame = newUnitFrame(stage, parent, PARTY_WIDTH, PARTY_HEIGHT, sample)
    frame.Portrait = newUnitPortrait(frame, 37, "TOPLEFT", 7, -6)
    frame.Texture = frame:CreateTexture(nil, "ARTWORK")
    frame.Texture:SetPoint("TOPLEFT", 1, -2)
    unitArt(frame.Texture, "Party-PortraitOn")
    frame.Name = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.Name:SetSize(57, 12)
    frame.Name:SetJustifyH("LEFT")
    frame.Name:SetPoint("TOPLEFT", 46, -6)
    frame.name = frame.Name

    ---@type table
    local health = CreateFrame("Frame", nil, frame)
    health:SetSize(70, 10)
    health:SetPoint("TOPLEFT", 45, -19)
    local bar = newUnitBar(health, 70, 10, "Party-PortraitOn-Bar-Health", 0, 1, 0)
    bar:SetPoint("TOPLEFT")
    maskUnitBar(bar, health, "Party-PortraitOn-Bar-Health-Mask", health, -29, 3)
    health.HealthBar, frame.HealthBarContainer = bar, health
    frame.healthbar, bar.unitFrame, bar.unit = bar, frame, frame.unit
    unitTexts(frame, bar, health,{ "CenterText", "LeftText", "RightText" },
        sample.health, sample.healthMax, 0, 0)
    ---@type table
    local mana = newPowerBar(frame, 74, 7, "Party-PortraitOn", sample.power)
    mana:SetPoint("TOPLEFT", 41, -30)
    maskUnitBar(mana, mana, "Party-PortraitOn-Bar-Mana-Mask", frame, 14, -26)
    frame.ManaBar = mana
    unitTexts(frame, mana, mana, { "CenterText", "LeftText", "RightText" },
        sample.powerValue, sample.powerMax, 4, 0, 2)
    return frame
end

-- The character as the player frame shows it, with made-up health and power.
local function playerSample()
    local name = _G.UnitName("player")
    local _, class = _G.UnitClass("player")
    local level = UnitLevel("player")
    class = ns.IsText(class, true) and class or "WARRIOR"
    local power = CLASS_POWER[class] or "MANA"
    return {
        part = "player", unit = "player", class = class,
        name = ns.IsText(name, true) and name or L.PREVIEW_PLATE_PLAYER,
        level = ns.IsNumber(level) and level or 60,
        health = 2840, healthMax = 3420,
        power = power,
        powerValue = power == "MANA" and 2140 or 85,
        powerMax = power == "MANA" and 3560 or 100,
        mana = 2140, manaMax = 3560,
    }
end

local function speakerSample(index, part, health, power)
    local speaker = SPEAKERS[index]
    power = power or CLASS_POWER[speaker.class] or "MANA"
    return {
        part = part, class = speaker.class, name = speaker.name, level = speaker.level,
        health = health, healthMax = 3100,
        power = power,
        powerValue = power == "MANA" and 1890 or 40,
        powerMax = power == "MANA" and 2700 or 100,
    }
end

local function buildUnits(stage, frame)
    ---@type table
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetScale(UNIT_SCALE)
    holder:SetSize(UNIT_WIDTH * 2, UNIT_ROW + PARTY_HEIGHT)
    holder:SetPoint("TOP")
    local level = ns.IsNumber(UnitLevel("player")) and UnitLevel("player") or 60
    -- The targets the one situation picks from: a druid out of form, and two NPCs with mana.
    stage.targets = {
        player = speakerSample(1, "target", 3100, "MANA"),
        enemy = { part = "target", reaction = "hostile", name = L.PREVIEW_PLATE_ENEMY, level = level,
            health = 1650, healthMax = 2300, powerValue = 900, powerMax = 1200 },
        friendly = { part = "target", name = L.PREVIEW_PLATE_NPC, level = level,
            health = 2300, healthMax = 2300, powerValue = 1200, powerMax = 1200 },
    }
    stage.player = buildPlayerFrame(stage, holder, playerSample())
    stage.player:SetPoint("TOPLEFT")
    stage.target = buildTargetFrame(stage, holder, stage.targets.player)
    stage.target:SetPoint("TOPRIGHT")
    stage.party = {
        buildPartyFrame(stage, holder, speakerSample(2, "party", 2480)),
        buildPartyFrame(stage, holder, speakerSample(4, "party", 1350)),
    }
    stage.party[1]:SetPoint("TOPRIGHT", holder, "TOP", -PARTY_GAP / 2, -UNIT_ROW)
    stage.party[2]:SetPoint("TOPLEFT", holder, "TOP", PARTY_GAP / 2, -UNIT_ROW)
    stage.frames = { stage.player, stage.target, stage.party[1], stage.party[2] }
    ---Whether a sample frame's bars show their text now, as Blizzard's Status Text decides.
    ---@param unitFrame table one of `stage.frames`
    ---@return boolean
    function stage.TextShown(unitFrame)
        return stage.hovered == unitFrame or C_CVar.GetCVar("statusText") == "1"
    end
end

local function unitPortraitOf(frame)
    return frame.Portrait or (frame.PlayerFrameContainer and frame.PlayerFrameContainer.PlayerPortrait)
        or frame.TargetFrameContainer.Portrait
end

-- A frame's level text and its circle, or nil for a party member, which has none.
local function unitLevelOf(frame)
    local content = frame.PlayerFrameContent or frame.TargetFrameContent
    local main = content and (content.PlayerFrameContentMain or content.TargetFrameContentMain)
    if main then
        return main.LevelText, main.LevelBackgroundCircle
    end
end

-- Each frame as Blizzard draws it: who it is, the level (the player's white, an enemy's yellow as
-- one of your level is, anyone else's gold), the strip behind the target's name in its
-- selection color, and the bars' text by the game's Status Text settings.
local function resetUnits(stage)
    local target = stage.targets[stage.situation.target] or stage.targets.player
    stage.target.sample = target
    for index, bar in ipairs(stage.target.bars) do
        bar.value = index == 1 and target.health or target.powerValue
        bar.max = index == 1 and target.healthMax or target.powerMax
        bar.bar:SetValue(bar.value / bar.max)
    end
    -- The player hurt and short of mana, or with both full (`stage.full`, for a module that
    -- draws by it).
    stage.full = stage.situation.full and true or false
    for _, bar in ipairs(stage.player.bars) do
        bar.base = bar.base or bar.value
        bar.value = stage.full and bar.max or bar.base
        bar.bar:SetValue(bar.value / bar.max)
    end
    for _, frame in ipairs(stage.frames) do
        frame:SetAlpha(1)
    end
    local selection = SELECTION[target.class and "player" or target.reaction or "friendly"]
    stage.target.TargetFrameContent.TargetFrameContentMain.ReputationColor:SetVertexColor(
        selection[1], selection[2], selection[3])

    local mode = C_CVar.GetCVar("statusTextDisplay")
    for _, frame in ipairs(stage.frames) do
        local sample = frame.sample
        frame.name:SetText(sample.name)
        setUnitPortrait(unitPortraitOf(frame), sample)
        local level, circle = unitLevelOf(frame)
        if level then
            level:SetText(sample.level)
            if sample.part == "player" then
                level:SetVertexColor(1, 1, 1)
            elseif sample.reaction == "hostile" then
                level:SetVertexColor(1, 1, 0)
            else
                level:SetVertexColor(NORMAL_FONT_COLOR:GetRGB())
            end
            level:SetAlpha(1)
            circle:SetAlpha(1)
        end
        local shown = stage.TextShown(frame)
        for _, bar in ipairs(frame.bars) do
            local middle, left, right = "", "", ""
            if shown then
                middle, left, right = ns.Text.StatusText(bar.value, bar.max, mode)
            end
            bar.texts[1]:SetText(middle)
            bar.texts[2]:SetText(left)
            bar.texts[3]:SetText(right)
        end
    end
end

local function unitTargets()
    return {
        { "player", L.PREVIEW_PLATE_PLAYER },
        { "enemy", L.PREVIEW_PLATE_ENEMY },
        { "friendly", L.PREVIEW_PLATE_NPC },
    }
end

Previews.NewStage("unitframes", {
    tab = L.UNITFRAMES_TITLE,
    tall = true,
    width = ceil(UNIT_WIDTH * 2 * UNIT_SCALE),
    height = ceil((UNIT_ROW + PARTY_HEIGHT) * UNIT_SCALE),
    situations = {
        { "target", choices = unitTargets, default = "player", width = 160 },
        { "combat", L.PREVIEW_COMBAT, false },
        { "full", L.PREVIEW_FULL },
    },
    build = buildUnits,
    reset = resetUnits,
    events = { "CVAR_UPDATE" }, -- Status Text turned on or off
})

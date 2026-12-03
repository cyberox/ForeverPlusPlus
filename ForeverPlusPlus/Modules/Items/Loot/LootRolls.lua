-- Loot's Loot Rolls (a module of its own, LootRolls, up to 1.10.0): the group loot rolls (Need,
-- Greed, Pass) where the player puts them in Edit Mode, stacking up, down, left, or right with the
-- gap they pick, and showing the seconds left to roll and how many in the group picked each roll,
-- and who, on each button's tooltip. Its place, scale, Grow, and text look are `rolls...` keys,
-- since Loot Log has a frame too.
--
-- Blizzard stacks the roll frames (GroupLootFrame1 to 4) up from GroupLootContainer's bottom, 100
-- apart (GroupLootContainer_Update, Blizzard_UIPanels_Game/Mainline/GroupLootFrame.lua, `forever`
-- branch). Right after it does, each roll frame is anchored to our own Edit Mode frame instead.
-- The container stays where Blizzard keeps it above the action bars (a managed frame Blizzard lays
-- out itself), so none of Blizzard's layout is touched, and the roll frames aren't protected, so
-- this works in combat too. The Edit Mode preview draws example rolls of our own from the same art:
-- Blizzard's roll template drops a frame without a real roll from the container when it shows.
local _, ns = ...

local ipairs, pairs, format, floor, type, setmetatable, pcall =
    ipairs, pairs, string.format, math.floor, type, setmetatable, pcall
local CreateFrame, UIParent = CreateFrame, UIParent

local L = ns.L
local readable = ns.IsReadable
local EditMode, ItemButtons = ns.EditMode, ns.ItemButtons

local module = ns.modules.Loot:NewPart({
    key = "lootRolls", name = L.LOOTROLLS_TITLE, description = L.LOOTROLLS_DESC,
    section = L.LOOTROLLS_TITLE,
}, {
    lootRolls = false,
    rollsX = 0, -- the first roll's offset from the center of the screen (Edit Mode)
    rollsY = -170,
    rollsScale = 100, -- percent
    rollsGrow = "up", -- a key of STEPS: which way more rolls stack
    spacing = 4, -- pixels between rolls
    preview = 1, -- example rolls shown in Edit Mode
    timer = true,
    counts = true,
    names = true,
    rollsOutline = "global", -- the seconds and counts: ns.Fonts.GLOBAL, Text Style's, else their own
    rollsSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.presets = { developer = { enabled = true } }
module.added = "1.4.0"

-- What each roll shows, then the frame: its scale (Edit Mode's slider too), the look of our text
-- on the rolls, and how the rolls stack.
module:AddOptions(ns.Options({
    { key = "timer", name = L.LOOTROLLS_TIMER, description = L.LOOTROLLS_TIMER_DESC },
    { key = "counts", name = L.LOOTROLLS_COUNTS, description = L.LOOTROLLS_COUNTS_DESC },
    { key = "names", name = L.LOOTROLLS_NAMES, description = L.LOOTROLLS_NAMES_DESC, added = "1.10.0" },
    ns.EditMode.ScaleOption("rollsScale", { section = L.EDITMODE_SECTION }),
    ns.Fonts.TextOptions("rolls", { section = L.EDITMODE_SECTION, added = "2.0.0" }),
    {
        key = "rollsGrow", name = L.LOOTROLLS_GROW, description = L.LOOTROLLS_GROW_DESC,
        section = L.EDITMODE_SECTION,
        choices = {
            { "up", L.LOOTROLLS_GROW_UP },
            { "down", L.LOOTROLLS_GROW_DOWN },
            { "left", L.LOOTROLLS_GROW_LEFT },
            { "right", L.LOOTROLLS_GROW_RIGHT },
        },
    },
    {
        key = "spacing", name = L.LOOTROLLS_SPACING, description = L.LOOTROLLS_SPACING_DESC,
        section = L.EDITMODE_SECTION, min = 0, max = 30, step = 2, format = L.ICONMARK_PIXELS,
    },
    {
        key = "preview", name = L.LOOTROLLS_PREVIEW, description = L.LOOTROLLS_PREVIEW_DESC,
        section = L.EDITMODE_SECTION, min = 1, max = 4, step = 1, format = "%d",
    },
}))

local ROLLS = _G.NUM_GROUP_LOOT_FRAMES or 4
local ROLL_WIDTH, ROLL_HEIGHT = 277, 67 -- GroupLootFrameBaseTemplate's size
-- Which way each next roll goes from the one before.
local STEPS = { up = { 0, 1 }, down = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }

local weak = { __mode = "k" }
local anchor -- our Edit Mode frame: where the first roll sits, one roll's size
local ownScale = setmetatable({}, weak) -- roll frame -> its scale before ours

local function rollFrame(i)
    return _G["GroupLootFrame" .. i]
end

local gamepad = ns.Gamepad.On

-- Places a roll (or an example of one) `k` rolls on from the first, at our scale.
local function put(frame, k)
    if ownScale[frame] == nil then
        ownScale[frame] = frame:GetScale()
    end
    frame:SetScale(module.db.rollsScale / 100)
    local step = STEPS[module.db.rollsGrow] or STEPS.up
    local gap = module.db.spacing
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", anchor, "CENTER", step[1] * k * (ROLL_WIDTH + gap), step[2] * k * (ROLL_HEIGHT + gap))
end

-- After Blizzard stacks the rolls: each one against our frame, in Blizzard's order, with no gaps
-- left by a roll that ended.
local function placeRolls()
    local container = GroupLootContainer
    if not (module.enabled and anchor and container and container.rollFrames) or gamepad() then
        return
    end
    local k = 0
    for i = 1, container.maxIndex or 0 do
        local frame = container.rollFrames[i]
        if frame then
            put(frame, k)
            k = k + 1
        end
    end
end

-- Turning off: each roll back where Blizzard stacks it, at its own scale.
local function giveBack()
    for frame, scale in pairs(ownScale) do
        if frame.IsForbidden == nil or not frame:IsForbidden() then
            frame:SetScale(scale)
        end
    end
    local container = GroupLootContainer
    if not (container and container.rollFrames) or gamepad() then
        return
    end
    for i = 1, container.maxIndex or 0 do
        local frame = container.rollFrames[i]
        if frame and ownScale[frame] then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", container, "BOTTOM", 0, (container.reservedSize or 100) * (i - 0.5))
        end
    end
end

-- Time left ------------------------------------------------------------------------------------------

local timers = setmetatable({}, weak) -- a timer bar -> our seconds beside it

-- Our text on a roll (its seconds and counts) in the module's Outline and Smooth Text.
local function style(text)
    ns.Fonts.Apply(text, nil, nil, module.db.rollsOutline, module.db.rollsSmooth)
end

-- True while the module's page draws its sample roll, which shows the seconds and counts as the
-- options say whether the module is on or off.
local sampling = false

local function timerText(bar)
    local text = timers[bar]
    if not text then
        -- Above the bar's right end, under the item's name: Greed's button is past the bar's end.
        text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 1)
        style(text)
        timers[bar] = text
    end
    return text
end

local function showSeconds(bar, seconds)
    local text = timerText(bar)
    if not ((module.enabled or sampling) and module.db.timer and seconds) then
        text:Hide()
        return
    end
    if text.seconds ~= seconds then
        text.seconds = seconds
        text:SetFormattedText(L.LOOTROLLS_TIMER_TEXT, seconds)
    end
    text:Show()
end

-- After Blizzard's own OnUpdate for a roll, which runs every frame while it shows.
local function onRollUpdate(frame)
    local bar, rollID = frame.Timer, frame.rollID
    if not bar then
        return
    end
    local left = rollID and GetLootRollTimeLeft and GetLootRollTimeLeft(rollID)
    showSeconds(bar, readable(left) and left and floor(left / 1000 + 0.5) or nil)
end

-- Roll counts and names ------------------------------------------------------------------------------

local tallies = setmetatable({}, weak) -- a roll's buttons' holder -> { need, greed, pass } texts
local picks = setmetatable({}, weak) -- a roll frame -> its drop's rollers by choice (sortRolls)
local rollOf = setmetatable({}, weak) -- a roll button -> the roll frame it's on
local choiceOf = setmetatable({}, weak) -- a roll button -> 1 (Need), 2 (Greed, Transmog), 3 (Pass)

local MAX_NAMES = 10 -- names on one button's tooltip before "and N more"

local function buttonsOf(frame)
    local holder = frame.LootButtonContainer or frame
    return holder, holder.NeedButton, holder.GreedButton, holder.PassButton
end

-- Whether anything on the rolls reads the loot history.
local function wantsHistory(db)
    return db.counts or db.names
end

-- Each count at its button's corner: a cosmetic roll shows Transmog where Greed is, and its count
-- goes there. The text is on a frame of ours over each button, a child of it so it always draws
-- above the button's art: on the holder, the buttons (its child frames) covered it.
local function countTexts(frame)
    local holder, need, greed, pass = buttonsOf(frame)
    local texts = tallies[holder]
    if not texts and need and greed and pass then
        texts = {}
        for i, button in ipairs({ need, greed, pass }) do
            local over = CreateFrame("Frame", nil, button)
            over:SetAllPoints(button)
            local text = over:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
            text:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
            style(text)
            texts[i] = text
        end
        tallies[holder] = texts
    end
    return texts
end

local function showCounts(frame, need, greed, pass)
    local texts = countTexts(frame)
    if not texts then
        return
    end
    local on = (module.enabled or sampling) and module.db.counts
    for i, count in ipairs({ need or 0, greed or 0, pass or 0 }) do
        texts[i]:SetText(count)
        texts[i]:SetShown(on and count > 0 or false)
    end
end

-- Who picked each, from a drop in the loot history, in its order: { need, greed, pass }, each a
-- list of its rollers (EncounterLootDropRollInfo). Need is main or off spec, Greed is Greed or
-- Transmog, and a roller still deciding (NoRoll) is in none (EncounterLootDropRollState,
-- LootHistoryDocumentation.lua). Nil when the states can't be read.
local function sortRolls(drop)
    local states = Enum and Enum.EncounterLootDropRollState or {}
    local rolls = drop.rollInfos
    if not readable(rolls) or type(rolls) ~= "table" then
        return nil
    end
    local lists = { {}, {}, {} }
    for _, roll in ipairs(rolls) do
        local state = roll.state
        if not readable(state) then
            return nil
        end
        local i
        if state == (states.NeedMainSpec or 0) or state == (states.NeedOffSpec or 1) then
            i = 1
        elseif state == (states.Greed or 3) or state == (states.Transmog or 2) then
            i = 2
        elseif state == (states.Pass or 5) then
            i = 3
        end
        if i then
            local list = lists[i]
            list[#list + 1] = roll
        end
    end
    return lists
end

local function countsOf(lists)
    if lists then
        return #lists[1], #lists[2], #lists[3]
    end
end

-- Roller names --------------------------------------------------------------------------------------

-- The rollers who picked a button's choice, under the button's own tooltip: one name to a line in
-- its class color, in the loot history's order, at most MAX_NAMES and then "and N more". A name
-- that may be secret (in an instance, in combat) is left out and counted in "and N more".
local function addNames(button)
    if not (module.enabled and module.db.names) then
        return
    end
    local frame = rollOf[button]
    local lists = frame and picks[frame]
    local list = lists and lists[choiceOf[button]]
    if not list then
        return
    end
    local shown, more = 0, 0
    local offSpec = Enum and Enum.EncounterLootDropRollState and Enum.EncounterLootDropRollState.NeedOffSpec
    for _, roll in ipairs(list) do
        local name = roll.playerName
        if shown < MAX_NAMES and ns.IsText(name, true) then
            local class = roll.playerClass
            local color = ns.IsText(class, true) and ns.Colors.ClassToken(class)
            -- An off spec Need is marked as the game's own loot history marks it, in the
            -- player's language: "Name (Off-Spec)", the mark gray (LOOT_HISTORY_OFF_SPEC_FMT).
            if roll.state == (offSpec or 1) and ns.IsText(LOOT_HISTORY_OFF_SPEC_FMT, true) then
                name = format(LOOT_HISTORY_OFF_SPEC_FMT, name)
            end
            if color then
                GameTooltip:AddLine(name, color.r, color.g, color.b)
            else
                GameTooltip:AddLine(name, 1, 1, 1)
            end
            shown = shown + 1
        else
            more = more + 1
        end
    end
    if shown == 0 then
        return -- nobody, or no name that can be read: the count on the button says how many
    end
    if more > 0 then
        local gray = GRAY_FONT_COLOR
        GameTooltip:AddLine(format(ns.Text.Plural(L.LOOTROLLS_NAMES_MORE, more), more),
            gray and gray.r or 0.5, gray and gray.g or 0.5, gray and gray.b or 0.5)
    end
    GameTooltip:Show()
end

-- After a button's own OnEnter, which made its tooltip: the names under it.
local function onButtonEnter(button)
    if GameTooltip:IsOwned(button) then
        addNames(button)
    end
end

-- A roll's choices changed while the mouse is on one of its buttons: that tooltip again, made as
-- the button's own OnEnter makes it (LootRollButtonTemplate, GroupLootFrame.xml), with the names
-- as they are now. Ours to make, so Blizzard's script isn't called from our code.
local function refreshTooltip(frame)
    if not GameTooltip:IsVisible() then
        return
    end
    local _, need, greed, pass = buttonsOf(frame)
    local transmog = (frame.LootButtonContainer or frame).TransmogButton
    for _, button in ipairs({ need or false, greed or false, transmog or false, pass or false }) do
        if button and GameTooltip:IsOwned(button) then
            local title = button.tooltipText
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
            local white = HIGHLIGHT_FONT_COLOR
            GameTooltip:SetText(ns.IsText(title) and title or "",
                white and white.r or 1, white and white.g or 1, white and white.b or 1, 1, true)
            local reason = button.reason
            if not button:IsEnabled() and ns.IsText(reason) then
                local red = RED_FONT_COLOR
                GameTooltip:AddLine(reason, red and red.r or 1, red and red.g or 0.1, red and red.b or 0.1, true)
            end
            GameTooltip:Show()
            addNames(button)
            return
        end
    end
end

-- Each of a roll's buttons, its tooltip given the names: Blizzard's four rolls, and the controller
-- interface's roll cards, which use the same button template.
local function hookButtons(frame)
    local holder, need, greed, pass = buttonsOf(frame)
    for choice, button in pairs({ [1] = need, [2] = greed, [3] = pass, [4] = holder.TransmogButton }) do
        if not rollOf[button] then
            rollOf[button] = frame
            choiceOf[button] = choice == 4 and 2 or choice
            module:HookScript(button, "OnEnter", onButtonEnter)
        end
    end
end

-- A roll's rollers, now: its counts and an open tooltip of its buttons.
local function setPicks(frame, lists)
    picks[frame] = lists
    showCounts(frame, countsOf(lists))
    refreshTooltip(frame)
end

-- Calls `fn(frame)` for each roll showing: Blizzard's four, and with the controller interface on,
-- the cards of its own roll list, which are laid out as the four are (Lib/ItemButtons.lua).
local function eachRoll(fn)
    for i = 1, ROLLS do
        local frame = rollFrame(i)
        if frame and frame:IsShown() then
            fn(frame)
        end
    end
    ItemButtons.EachPadRoll(fn)
end

-- The roll showing this item, matched by which item it is (ns.Equipment.ItemKey: the item, its
-- enchant, gems, and suffix), not the whole link, whose level field needn't agree between the
-- roll and the loot history.
local function rollFor(link)
    local key = ns.Equipment.ItemKey(link)
    if not key then
        return nil
    end
    local found
    eachRoll(function(frame)
        local rollID = frame.rollID
        local own = not found and rollID and GetLootRollItemLink and GetLootRollItemLink(rollID)
        if ns.IsText(own, true) and ns.Equipment.ItemKey(own) == key then
            found = frame
        end
    end)
    return found
end

-- Whether a drop's roll is over: won, or passed by all. The history keeps those, and the same item
-- can drop again, so an old drop's rollers mustn't show on a new roll of it.
local function finished(drop)
    local winner, allPassed = drop.winner, drop.allPassed
    return (readable(winner) and winner ~= nil) or (readable(allPassed) and allPassed == true)
end

local function countDrop(drop)
    if not drop or finished(drop) then
        return
    end
    local frame = rollFor(drop.itemHyperlink)
    if frame then
        setPicks(frame, sortRolls(drop))
    end
end

-- Someone picked: the loot history's drop again, for the counts and the names alike.
local function onDrop(_, encounterID, lootListKey)
    if C_LootHistory and C_LootHistory.GetSortedInfoForDrop then
        countDrop(C_LootHistory.GetSortedInfoForDrop(encounterID, lootListKey))
    end
end
module:OnWhile(wantsHistory, { LOOT_HISTORY_UPDATE_DROP = onDrop })

-- A roll that just showed, or a frame reused for another item: what the loot history already
-- knows of its item, in one pass for the counts and the names.
local function countFromHistory(frame)
    setPicks(frame, nil)
    if not (module.enabled and wantsHistory(module.db) and C_LootHistory and C_LootHistory.GetAllEncounterInfos) then
        return
    end
    for _, encounter in ipairs(C_LootHistory.GetAllEncounterInfos() or {}) do
        for _, drop in ipairs(C_LootHistory.GetSortedDropsForEncounter(encounter.encounterID) or {}) do
            if not finished(drop) and rollFor(drop.itemHyperlink) == frame then
                setPicks(frame, sortRolls(drop))
                return
            end
        end
    end
end

local function onRollShow(frame)
    hookButtons(frame)
    countFromHistory(frame)
end

-- The controller interface's roll list filled its cards again: each is a roll that just showed,
-- and a card not seen before gets the seconds left as Blizzard's four do. The list is Blizzard's
-- to place (it's dragged), so only what's on the rolls applies there.
local padCards = setmetatable({}, weak) -- card -> true once its OnUpdate is hooked

local function onPadRolls()
    ItemButtons.EachPadRoll(function(card)
        if not padCards[card] then
            padCards[card] = true
            module:HookScript(card, "OnUpdate", onRollUpdate)
        end
        onRollShow(card)
    end)
end

-- Preview --------------------------------------------------------------------------------------------

-- Example items for the preview, from the game: ids from the original game's loot that Forever
-- has in ItemSparse (build 1.60.1.71139, wago.tools). Brutality Blade and Ironfoe, here before,
-- aren't in it.
local EXAMPLES = {
    { id = ns.GameData.Item(19019, "Thunderfury, Blessed Blade of the Windseeker"), quality = 5 },
    { id = ns.GameData.Item(12784, "Arcanite Reaper"), quality = 3 }, -- rare on Forever
    { id = ns.GameData.Item(12640, "Lionheart Helm"), quality = 4 },
    { id = ns.GameData.Item(810, "Hammer of the Northern Wind"), quality = 4 },
}
local LOOT_TOAST = "Interface\\LootFrame\\LootToast"
local examples = {} -- our example roll frames, made when first shown

local function qualityBorder(quality)
    if ColorManager and ColorManager.GetAtlasDataForLootBorderItemQuality then
        local atlas = ColorManager.GetAtlasDataForLootBorderItemQuality(quality)
        if atlas then
            return atlas
        end
    end
    return quality >= 5 and "loottoast-itemborder-orange" or "loottoast-itemborder-purple"
end

-- One example roll, laid out as GroupLootFrameBaseTemplate and MKBGroupLootFrameTemplate lay
-- theirs, from their art, but a frame of our own with no roll behind it.
local function newExample(parent)
    parent = parent or UIParent
    local ok, frame = pcall(CreateFrame, "Frame", nil, parent, "DefaultDialogPanelTemplate")
    if not ok or not frame then
        frame = CreateFrame("Frame", nil, parent)
    end
    frame:SetSize(ROLL_WIDTH, ROLL_HEIGHT)
    -- Under Blizzard's Edit Mode window, as the frames it moves are: an example only shows there.
    frame:SetFrameStrata("MEDIUM")
    frame:Hide()
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetTexture(LOOT_TOAST)
    background:SetTexCoord(0.28222656, 0.55273438, 0.30859375, 0.57031250)
    background:SetAllPoints()
    local border = frame:CreateTexture(nil, "BORDER")
    border:SetTexture(LOOT_TOAST)
    border:SetTexCoord(0.00097656, 0.28027344, 0.43750000, 0.73437500)
    border:SetSize(286, 76)
    border:SetPoint("CENTER")
    frame.Name = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.Name:SetSize(125, 30)
    frame.Name:SetJustifyH("LEFT")
    frame.Name:SetPoint("TOPLEFT", 60, -15)
    frame.IconFrame = CreateFrame("Frame", nil, frame)
    frame.IconFrame:SetSize(34, 34)
    frame.IconFrame:SetPoint("TOPLEFT", 10, -11)
    frame.Icon = frame.IconFrame:CreateTexture(nil, "ARTWORK")
    frame.Icon:SetAllPoints()
    frame.IconBorder = frame.IconFrame:CreateTexture(nil, "OVERLAY")
    frame.IconBorder:SetSize(42, 42)
    frame.IconBorder:SetPoint("CENTER", 0, -2)
    frame.Timer = CreateFrame("StatusBar", nil, frame)
    frame.Timer:SetSize(190, 8)
    frame.Timer:SetPoint("BOTTOMLEFT", 3, 2)
    frame.Timer:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
    frame.Timer:SetStatusBarColor(1, 1, 0)
    frame.Timer:SetMinMaxValues(0, 60)
    frame.Timer:SetValue(42)
    local barBackground = frame.Timer:CreateTexture(nil, "BACKGROUND")
    barBackground:SetColorTexture(0, 0, 0)
    barBackground:SetAllPoints()
    -- The buttons, as pictures: Need, Pass beside it, Greed under it.
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetPoint("LEFT", frame.Name, "RIGHT", 3, 0)
    holder:SetPoint("TOP")
    holder:SetPoint("BOTTOMRIGHT")
    frame.LootButtonContainer = holder
    local function button(atlas)
        local b = CreateFrame("Frame", nil, holder)
        b:SetSize(32, 32)
        local art = b:CreateTexture(nil, "ARTWORK")
        art:SetAllPoints()
        art:SetAtlas(atlas)
        return b
    end
    holder.NeedButton = button("lootroll-toast-icon-need-up")
    holder.NeedButton:SetPoint("TOPLEFT", 14, -7)
    holder.PassButton = button("lootroll-toast-icon-pass-up")
    holder.PassButton:SetPoint("LEFT", holder.NeedButton, "RIGHT", 6, 2)
    holder.GreedButton = button("lootroll-toast-icon-greed-up")
    holder.GreedButton:SetPoint("TOP", holder.NeedButton, "BOTTOM", 0, 5)
    return frame
end

local function fillExample(frame, example)
    local id = example.id
    local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id) or example.quality
    if not readable(quality) or not quality then
        quality = example.quality
    end
    frame.Icon:SetTexture(C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or 134400)
    frame.IconBorder:SetAtlas(qualityBorder(quality))
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    frame.Name:SetText(readable(name) and name or "")
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color then
        frame.Name:SetTextColor(color.r, color.g, color.b)
    end
    local link = format("item:%d", id)
    showSeconds(frame.Timer, 42)
    showCounts(frame, 2, 1, 1)
    -- The marks Upgrade Arrows, Appearance Icons, and the others put on a real roll's icon.
    ItemButtons.MarkExampleRoll(frame.Icon, link)
end

-- The roll on the module's page: one example, with the seconds and counts the options show, at
-- the frame's scale. Where the rolls go and how they stack is Edit Mode's to show.
module.preview = {
    stage = "frame",
    side = true, -- a tall stack of rolls: beside the options where the page has the room
    build = newExample,
    paint = function(stage)
        stage.sample:SetScale(module.db.rollsScale / 100)
        sampling = true
        fillExample(stage.sample, EXAMPLES[1])
        sampling = false
    end,
}

local editing = false -- Edit Mode is open

-- The example rolls while Edit Mode is open: as many as Preview Rolls says, where rolls will go.
local function showPreview()
    local count = (module.enabled and editing) and module.db.preview or 0
    for k = 1, #EXAMPLES do
        local frame = examples[k]
        if k <= count then
            if not frame then
                frame = newExample()
                examples[k] = frame
            end
            fillExample(frame, EXAMPLES[k])
            put(frame, k - 1)
            frame:Show()
        elseif frame then
            frame:Hide()
        end
    end
end

local function onEditMode(active)
    editing = active
    showPreview()
end

-- Turning on and off ---------------------------------------------------------------------------------

local function apply()
    if not anchor then
        return
    end
    anchor:SetScale(module.db.rollsScale / 100)
    EditMode.Place(anchor, module.db.rollsX, module.db.rollsY)
    placeRolls()
    showPreview()
end

-- What's on the rolls showing now, after an option changed.
local function refreshRolls()
    eachRoll(onRollShow)
    for bar, text in pairs(timers) do
        if not (module.enabled and module.db.timer) then
            text:Hide()
        elseif bar:IsVisible() then
            text:Show()
        end
    end
end

-- Every text of ours on a roll, in the look set now.
local function restyle()
    for _, text in pairs(timers) do
        style(text)
    end
    for _, texts in pairs(tallies) do
        for _, text in ipairs(texts) do
            style(text)
        end
    end
end
ns.Fonts.Follow(module, restyle)

function module:OnEnable()
    restyle() -- what Text Style or a profile changed while it was off
    if not anchor then
        anchor = CreateFrame("Frame", nil, UIParent)
        anchor:SetSize(ROLL_WIDTH, ROLL_HEIGHT)
        anchor:SetFrameStrata("DIALOG")
    end
    anchor:Show()
    EditMode.RegisterModule(self, anchor, L.LOOTROLLS_TITLE, apply, onEditMode,
        { x = "rollsX", y = "rollsY", scale = "rollsScale" })
    self:Hook("GroupLootContainer_Update", placeRolls)
    for i = 1, ROLLS do
        -- The frames' scripts were set when they loaded, so their own functions can't be hooked by
        -- name: their scripts are.
        self:HookScript(rollFrame(i), "OnShow", onRollShow)
        self:HookScript(rollFrame(i), "OnUpdate", onRollUpdate)
    end
    ItemButtons.HookPadRolls(self, onPadRolls)
    onPadRolls()
    apply()
    refreshRolls()
end

function module:OnDisable()
    if anchor then
        EditMode.Unregister(anchor)
        anchor:Hide()
    end
    showPreview()
    giveBack()
    refreshRolls()
    for _, texts in pairs(tallies) do
        for _, text in ipairs(texts) do
            text:Hide()
        end
    end
end

function module:OnOptionChanged(key)
    if key == "rollsOutline" or key == "rollsSmooth" then
        restyle()
        return
    end
    apply()
    refreshRolls()
end

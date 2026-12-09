-- Nameplates' Quest Nameplates (a module of its own, QuestNameplates, up to 1.10.0): a quest icon
-- and what's left to do (3/8, or how many more) beside the health bar of a creature that's part of one of your quests. It reads the objective lines of the unit's
-- tooltip, which are the game's own word on which quest a creature belongs to and how far along
-- it is, and draws a small frame of our own on the plate's UnitFrame. In a party the tooltip also
-- lists members' progress, which the Party Progress option can add up or take the lowest of.
local _, ns = ...

local ipairs, pairs, setmetatable, tonumber, unpack, floor, max, min = ipairs, pairs, setmetatable,
    tonumber, unpack, math.floor, math.max, math.min
local _G, tostring, type = _G, tostring, type
local CreateFrame, C_TooltipInfo, C_QuestLog, UnitName = CreateFrame, C_TooltipInfo, C_QuestLog,
    UnitName
local UnitIsPlayer, UnitGUID = UnitIsPlayer, UnitGUID

local L = ns.L
local Nameplates = ns.Nameplates
local QuestieDB = ns.QuestieDB
local readable = ns.IsReadable

-- Its settings' prefix in Nameplates' (`questSize`, `questOutline`), read here by their plain
-- names through `settings` (ns.Prefixed).
local PREFIX = "quest"

local module = ns.modules.Nameplates:NewPart({
    key = "quests", name = L.QUESTNAMEPLATES_TITLE, description = L.QUESTNAMEPLATES_DESC,
    section = L.QUESTNAMEPLATES_TITLE,
}, ns.Prefixed.Defaults(PREFIX, {
    progress = "count", -- "count" (3/8), "remaining" (5), or "off" (just the icon)
    party = "combined", -- whose progress: "own", "combined" (the party's added up), or "lowest"
    completed = true, -- keep a green check on creatures whose objective is done
    completedCount = true, -- and its final count beside it
    drops = true, -- creatures that only drop a quest's item too, with QuestieDB
    icon = "type", -- "type" (an icon for the kind of objective) or "exclamation" (the quest mark)
    side = "left", -- which side of the bar: "left" or "right"
    size = 90, -- a percent, of ICON_SIZE; 90 since the icon grew with the nameplate size
    spacing = 8, -- px between the column and the bar (or the level badge beside it)
    color = "gold", -- the count's color: "gold" or "white"; a finished objective's is green either way
    -- the count's outline: ns.Fonts.GLOBAL (Text Style's, and the plate name's at its Default), or an
    -- ns.Fonts.OUTLINES key: "", "OUTLINE", or "THICKOUTLINE"
    outline = "global",
    smooth = "global", -- the count in Slug text: ns.Fonts.GLOBAL, "on", or "off"
    testIcons = false, -- debug: made-up progress on every creature's plate
}))
local settings = ns.Prefixed.View(module, PREFIX)
module.quickToggle = "nameplates"
ns.Fonts.Follow(module, function(self)
    self:OnOptionChanged("outline")
end)
-- Quest creatures are enemies (or neutral, which Blizzard shows with them), so with Blizzard's
-- enemy nameplates off there's no plate to put the icon on.
module.notice = ns.CVars.OffNotice(module, "nameplateShowEnemies", L.QUESTNAMEPLATES_BLIZZARD_OFF,
    L.QUESTNAMEPLATES_BLIZZARD_OFF_DESC)

-- Blizzard's quest atlases, the first this client has (probed: names change between builds).
-- `default` is the plain quest icon; the others are the cursor icons Blizzard shows over that
-- kind of target, by the objective type C_QuestLog.GetQuestObjectives reports. `exclamation` is
-- the Icon option's quest mark, which stands in for every kind but a finished one's check:
-- `QuestNormal` and `smallquestbang` are the minimap's object icons (UiTextureAtlas 647 in build
-- 1.60.1.71139's UiTextureAtlasMember, wago.tools).
local ATLASES = {
    default = { "QuestObjective", "QuestNormal", "quest-icon-exclamation" },
    monster = { "Crosshair_Attack_32", "worldquest-icon-pvp-ffa" },
    player = { "worldquest-icon-pvp-ffa", "Crosshair_Attack_32" },
    item = { "Crosshair_Pickup_32", "Crosshair_Take_32", "Crosshair_Loot_32" },
    object = { "Crosshair_Interact_32", "Crosshair_Gossip_32" },
    done = { "common-icon-checkmark", "UI-QuestTracker-Tracker-Check", "ui-questtracker-tracker-check" },
    exclamation = { "QuestNormal", "smallquestbang" },
}

-- The count's font, by the Outline option: the file and flags of one of Blizzard's nameplate font
-- families (ns.Nameplates.FONTS), with the plate name's own at Global's Default (countFamily), then Text
-- Style's font and Smooth Text on top. It's set with one SetFont of all three every time it's laid
-- out, never SetFontObject and then SetFont only for some choices: a player saw the count keep one
-- look whatever was picked, and a SetFontObject isn't known to clear an earlier SetFont's file and
-- flags (Smooth Text off set nothing, so a string that once had it could keep it). One file drops the family's other alphabets, but the count is
-- only digits, "/", and "%", which every font has. With Smooth Text, Thick's family draws thin
-- (ns.Fonts.Flags).
local FONTS = ns.Nameplates.FONTS

-- Count Color's choices (ns.Colors.Option).
local COLORS = {
    { "gold", L.QUESTNAMEPLATES_COLOR_GOLD, 1, 0.82, 0 },
    { "white", L.QUESTNAMEPLATES_COLOR_WHITE, 1, 1, 1 },
}

-- A dropdown's choices, leaving out any whose art or font this client hasn't got. The first is
-- today's look, which is always there.
local function iconChoices()
    local choices = { { "type", L.QUESTNAMEPLATES_ICON_TYPE } }
    if ns.Frames.FirstAtlas(unpack(ATLASES.exclamation)) then
        choices[#choices + 1] = { "exclamation", L.QUESTNAMEPLATES_ICON_EXCLAMATION }
    end
    return choices
end

local function outlineChoices()
    return ns.Fonts.WithGlobal(ns.Fonts.OutlineChoices(false, function(key)
        return key == "" or ns.Nameplates.HasOutlineFont(key)
    end))
end

local OBJECTIVES = L.QUESTNAMEPLATES_SECTION_PROGRESS

module:AddOptions(ns.Prefixed.Options(PREFIX, ns.Options({
    {
        key = "progress", name = L.QUESTNAMEPLATES_PROGRESS, description = L.QUESTNAMEPLATES_PROGRESS_DESC,
        section = OBJECTIVES,
        choices = {
            { "count", L.QUESTNAMEPLATES_PROGRESS_COUNT },
            { "remaining", L.QUESTNAMEPLATES_PROGRESS_REMAINING },
            { "off", L.QUESTNAMEPLATES_PROGRESS_OFF },
        },
    },
    {
        key = "party", name = L.QUESTNAMEPLATES_PARTY, description = L.QUESTNAMEPLATES_PARTY_DESC,
        section = OBJECTIVES,
        choices = {
            { "own", L.QUESTNAMEPLATES_PARTY_OWN },
            { "combined", L.QUESTNAMEPLATES_PARTY_COMBINED },
            { "lowest", L.QUESTNAMEPLATES_PARTY_LOWEST },
        },
    },
    {
        key = "completed", name = L.QUESTNAMEPLATES_COMPLETED, description = L.QUESTNAMEPLATES_COMPLETED_DESC,
        section = OBJECTIVES,
    },
    {
        key = "completedCount", name = L.QUESTNAMEPLATES_COMPLETEDCOUNT, description = L.QUESTNAMEPLATES_COMPLETEDCOUNT_DESC,
        section = OBJECTIVES, requires = "completed",
    },
    {
        key = "drops", name = L.QUESTNAMEPLATES_DROPS, description = L.QUESTNAMEPLATES_DROPS_DESC,
        section = OBJECTIVES, available = QuestieDB.IsAvailable,
        needs = L.SETTINGS_NEEDS_ADDON:format("QuestieDB"), added = "1.6.0",
    },
    {
        key = "icon", name = L.QUESTNAMEPLATES_ICON, description = L.QUESTNAMEPLATES_ICON_DESC,
        section = L.SECTION_ICONS, choices = iconChoices(), added = "1.10.0",
    },
    {
        key = "side", name = L.QUESTNAMEPLATES_SIDE, description = L.QUESTNAMEPLATES_SIDE_DESC,
        section = L.SECTION_ICONS,
        choices = { { "left", L.QUESTNAMEPLATES_SIDE_LEFT }, { "right", L.QUESTNAMEPLATES_SIDE_RIGHT } },
    },
    ns.Frames.ScaleOption("size", {
        name = L.QUESTNAMEPLATES_SIZE, description = L.QUESTNAMEPLATES_SIZE_DESC,
        section = L.SECTION_ICONS, changed = "1.2.0", -- 90% by default, not 100%
    }),
    {
        key = "spacing", name = L.QUESTNAMEPLATES_SPACING, description = L.QUESTNAMEPLATES_SPACING_DESC,
        section = L.SECTION_ICONS,
        min = 0, max = 10, step = 1, format = L.ICONMARK_PIXELS, added = "1.10.0",
    },
    ns.Colors.Option("color", COLORS, {
        name = L.QUESTNAMEPLATES_COLOR, description = L.QUESTNAMEPLATES_COLOR_DESC,
        section = L.SECTION_TEXT, added = "1.10.0",
    }),
    ns.Fonts.TextOptions(nil, {
        section = L.SECTION_TEXT, added = "2.0.0",
        outline = { description = L.QUESTNAMEPLATES_OUTLINE_DESC, choices = outlineChoices(), added = "1.10.0" },
    }),
    {
        key = "testIcons", name = L.QUESTNAMEPLATES_TEST, description = L.QUESTNAMEPLATES_TEST_DESC,
        debug = true, debugSection = L.DEBUG_SECTION_PREVIEWS,
    },
})))

local ICON_SIZE = 18 -- at 100%, on a plate at the game's default nameplate size
-- Forever doesn't scale a nameplate as a whole: it draws its parts bigger as the game's nameplate
-- size goes up. The name is 11.2 at the default size, 14 at 2x, and 17.5 at 3x (a /dump of
-- the target plate's name:GetFont(), 2026-11-06), so the column grows with the name's size.
local NAME_SIZE = 11.2
local TEXT_SIZE = 12
local GAP = 2 -- between the icon and the count
-- The Spacing option is the gap between the column and the health bar. The column is as wide as
-- the wider of the icon and its count, so a count wider than the icon puts the icon a little
-- further out than that.
local ELITE_PAD = 2 -- between the column and an elite's dragon, at most
local LIFT = 2 -- the column sits a little above the bar's middle, which looks centered

local indicators = setmetatable({}, { __mode = "k" }) -- Blizzard unit frame -> our indicator
local atlases = {} -- objective type -> the atlas found, or false

local function findAtlas(kind)
    kind = ATLASES[kind] and kind or "default"
    local found = atlases[kind]
    if found == nil then
        found = ns.Frames.FirstAtlas(unpack(ATLASES[kind])) or false
        atlases[kind] = found
    end
    return found or (kind ~= "default" and findAtlas("default"))
end

-- The tooltip's objective lines don't say what kind of objective they are, but the quest log
-- does, so its objectives are indexed by their text with the numbers and punctuation taken out.
local kinds -- normalized objective text -> objective type, nil until needed
local matched = {} -- normalized tooltip text -> objective type or false

local function normalize(text)
    return (text:lower():gsub("%d+", ""):gsub("[%p%s]+", " "):gsub("^ ", ""):gsub(" $", ""))
end

local function indexObjectives()
    kinds = {}
    matched = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo
        and C_QuestLog.GetQuestObjectives) then
        return
    end
    -- The ID alone where the client gives it (nil for a header): GetInfo makes a table per entry.
    local idFor = C_QuestLog.GetQuestIDForLogIndex
    for index = 1, (C_QuestLog.GetNumQuestLogEntries()) do
        local questID
        if idFor then
            questID = idFor(index)
        else
            local info = C_QuestLog.GetInfo(index)
            questID = info and not info.isHeader and info.questID
        end
        local objectives = ns.IsNumber(questID) and questID > 0 and C_QuestLog.GetQuestObjectives(questID)
        for _, objective in ipairs(objectives or {}) do
            local text, kind = objective.text, objective.type
            if ns.IsText(text) and ns.IsText(kind) then
                text = normalize(text)
                if #text >= 3 then
                    kinds[text] = kind
                end
            end
        end
    end
end

local function objectiveKind(text)
    if not kinds then
        indexObjectives()
    end
    text = normalize(text)
    local kind = matched[text]
    if kind == nil then
        kind = false
        if #text >= 3 then
            for key, objectiveType in pairs(kinds) do
                if key == text or key:find(text, 1, true) or text:find(key, 1, true) then
                    kind = objectiveType
                    break
                end
            end
        end
        matched[text] = kind
    end
    return kind
end

-- Whether a QuestPlayer line names the player. Forever's UnitName gives a surname second, so the
-- line may carry it after the name.
local function isMe(text, me)
    return me and (text == me or text:sub(1, #me + 1) == me .. " ")
end

-- One objective's progress as the `party` setting counts it: `current, needed`. Combined adds
-- everyone's counts up (percentages are averaged, so they stay out of 100); Lowest is the member
-- with the most left.
local function tally(objective, party)
    local members = objective.members
    if party == "combined" then
        local current, needed = 0, 0
        for _, member in ipairs(members) do
            current, needed = current + member[1], needed + member[2]
        end
        if objective.percent then
            return floor(current / #members), 100
        end
        return current, needed
    end
    local worst = members[1]
    for _, member in ipairs(members) do
        if member[2] - member[1] > worst[2] - worst[1] then
            worst = member
        end
    end
    return worst[1], worst[2]
end

-- The first objective of this unit's quests that isn't done, as `current, needed, kind, percent`
-- (`kind` is the quest log's objective type, or false when it can't be matched; `percent` when it's
-- a percentage, out of 100), or `current, needed, "done", percent` when all it lists are done,
-- `false` when it has none, or nil when the game won't say (secret values in combat or an
-- instance), so the plate keeps what it shows.
-- In a group the tooltip puts a QuestPlayer line with a name (the player's own too) before each
-- member's objectives; lines before any name are the player's.
local function scanTooltip(unit)
    -- No UnitIsRelatedToActiveQuest pre-filter: it probably says false once the objective is done,
    -- and the check for done objectives needs the tooltip's finished lines.
    if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then
        return false
    end
    local data = C_TooltipInfo.GetUnit(unit)
    if not (data and data.lines) then
        return false
    end
    local types = Enum and Enum.TooltipDataLineType
    local objectiveType, titleType, playerType = types and types.QuestObjective, types and types.QuestTitle,
        types and types.QuestPlayer
    local party = settings.party
    local me = UnitName("player")
    if not readable(me) then
        me = nil
    end
    local quest, mine, inQuest, unknown = 0, true, false, false
    local objectives, order = {}, {} -- quest and objective text -> its members' progress, in tooltip order
    for _, line in ipairs(data.lines) do
        local text, kind = line.leftText, line.type
        if not (ns.IsText(text) and readable(kind)) then
            unknown = true
        elseif titleType and kind == titleType then
            inQuest, mine, quest = true, true, quest + 1
        elseif playerType and kind == playerType then
            mine = isMe(text, me)
        elseif (mine or party ~= "own") and (inQuest or (objectiveType and kind == objectiveType)) then
            -- "0/8 Boars", "Boars: 0/8", and "Escort (45%)" read the same in every language.
            local current, needed = text:match("(%d+)%s*/%s*(%d+)")
            local percent = not current and text:match("(%d+)%%")
            if percent then
                current, needed = percent, 100
            end
            current, needed = tonumber(current), tonumber(needed)
            if current and needed then
                local key = quest .. ":" .. normalize(text)
                local objective = objectives[key]
                if not objective then
                    objective = { text = text, percent = percent and true, members = {} }
                    objectives[key] = objective
                    order[#order + 1] = objective
                end
                objective.members[#objective.members + 1] = { current, needed }
            end
        end
    end
    if unknown then
        return nil
    end
    local doneCurrent, doneNeeded, donePercent
    for _, objective in ipairs(order) do
        local current, needed = tally(objective, party)
        if current < needed then
            return current, needed, objectiveKind(objective.text), objective.percent
        end
        if not doneCurrent then
            doneCurrent, doneNeeded, donePercent = current, needed, objective.percent
        end
    end
    -- Every objective listed is done: show the check and the final count.
    if doneCurrent then
        return doneCurrent, doneNeeded, "done", donePercent
    end
    return false
end

-- Item Drops: the game's tooltip names a creature's quest only when the creature itself is the
-- objective, so one that just drops an item a quest asks for has no objective lines. QuestieDB
-- knows which creatures drop each quest's items, and the quest log how many the player has.
local dropQuests = {} -- quest ID -> QuestieDB.QuestDrops, or false; kept, since a quest's items don't change
local dropNpcs -- NPC ID -> a list of { questID, drop } for the quests in the log; nil until needed

local function indexDrops()
    dropNpcs = {}
    if not (QuestieDB.IsReady() and C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo
        and C_QuestLog.GetQuestObjectives) then
        return
    end
    for index = 1, (C_QuestLog.GetNumQuestLogEntries()) do
        local info = C_QuestLog.GetInfo(index)
        local questID = info and not info.isHeader and info.questID
        if type(questID) == "number" then
            local drops = dropQuests[questID]
            if drops == nil then
                drops = QuestieDB.QuestDrops(questID) or false
                dropQuests[questID] = drops
            end
            for _, drop in ipairs(drops or {}) do
                for npc in pairs(drop.npcs) do
                    local list = dropNpcs[npc]
                    if not list then
                        list = {}
                        dropNpcs[npc] = list
                    end
                    list[#list + 1] = { questID, drop }
                end
            end
        end
    end
end

-- How many of a quest's item the player has, as `current, needed`, from the quest log's own
-- objective: the one that names the item, or else the item objective in the same place as
-- QuestieDB's. Nil when the log has none to match.
local function dropProgress(questID, drop)
    local named, placed
    local place = 0
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
        if ns.IsText(objective.type) and objective.type == "item" then
            place = place + 1
            if place == drop.index then
                placed = objective
            end
            if not named and drop.name and ns.IsText(objective.text) and objective.text:find(drop.name, 1, true) then
                named = objective
            end
        end
    end
    local objective = named or placed
    if objective and ns.IsNumber(objective.numFulfilled) and ns.IsNumber(objective.numRequired)
        and objective.numRequired > 0 then
        return objective.numFulfilled, objective.numRequired
    end
    return nil
end

-- The first quest item this creature drops that the player still needs, as scanTooltip returns it:
-- nil while the game won't say which creature it is.
local function scanDrops(unit)
    local guid = UnitGUID(unit)
    if not ns.IsText(guid) then
        return nil
    end
    local id = ns.Units.NpcID(guid)
    if not id then
        return false
    end
    if not dropNpcs then
        indexDrops()
    end
    local doneCurrent, doneNeeded
    for _, entry in ipairs(dropNpcs[id] or {}) do
        local current, needed = dropProgress(entry[1], entry[2])
        if current then
            if current < needed then
                return current, needed, "item"
            end
            if not doneCurrent then
                doneCurrent, doneNeeded = current, needed
            end
        end
    end
    if doneCurrent then
        return doneCurrent, doneNeeded, "done"
    end
    return false
end

-- What a plate shows: the tooltip's objective, or with Item Drops on, a quest item the creature
-- drops when the tooltip has nothing left to do. A player's plate shows nothing, and isn't read:
-- every plate is scanned again after each quest event, and a tooltip's data is a new table of
-- tables each time, so in a crowd of players those scans were garbage for nothing (issue #62).
local function scan(unit)
    local player = UnitIsPlayer(unit)
    if readable(player) and player then
        return false
    end
    local current, needed, kind, percent = scanTooltip(unit)
    if current == nil or not settings.drops or (current and kind ~= "done") then
        return current, needed, kind, percent
    end
    local dropCurrent, dropNeeded, dropKind = scanDrops(unit)
    if dropCurrent == nil and not current then
        return nil -- can't tell: the plate keeps what it shows
    end
    if dropCurrent and (dropKind ~= "done" or not current) then
        return dropCurrent, dropNeeded, dropKind
    end
    return current, needed, kind, percent
end

local function create(frame)
    local box = CreateFrame("Frame", nil, frame)
    box:Hide()
    box.icon = box:CreateTexture(nil, "OVERLAY")
    box.text = box:CreateFontString(nil, "OVERLAY") -- its font is set as it's laid out
    return box
end

-- A plate part while it shows, or nil.
local function shownPart(part)
    local shown = part and part:IsVisible()
    return readable(shown) and shown and part or nil
end

-- The elite dragon at the bar's left end while it shows, or nil.
local function eliteMark(frame)
    return shownPart(Nameplates.Parts(frame).elite)
end

-- The boxed level beside the bar's right end while it shows, or nil. That's Forever's
-- PlayerLevelDiffFrame, which Blizzard anchors 5 to the right of the health bar and shrinks the bar
-- to make room for. Not LevelFrame: Blizzard clears its points on every layout and anchors it again
-- only with the Classic health bar, inside the bar's end (Blizzard_NamePlateUnitFrame.lua,
-- UpdateAnchors, the `forever` UI source), so anything anchored to it has nowhere to go.
local function levelBadge(frame)
    return shownPart(Nameplates.Parts(frame).levelDiff)
end

-- The buff row past the bar's left end while it shows, or nil. It's where the column goes, so the
-- column sits past it and a creature's buffs never cover the quest icon (xh43k's report). Blizzard
-- hangs it off the bar's left end, past the raid icon and the elite's dragon, each of which takes
-- no room while hidden: 5 from them, growing left an icon per buff, two at most, and 1 wide with
-- none (Blizzard_NamePlates.xml, RefreshList in Blizzard_NamePlateAuras.lua, and ResizeLayoutMixin,
-- the `forever` UI source). So the column anchored to its left end moves over by itself as buffs
-- come and go, with nothing read from the row but whether it shows. A row that's hidden keeps a
-- size it was never laid out to, so it's no anchor then.
local function buffRow(frame)
    return shownPart(Nameplates.Parts(frame).buffs)
end
-- How far an empty buff row's left end is past what it hangs off: taken out of the spacing, so a
-- creature with no buffs keeps the column where it was.
local BUFF_ROW_REACH = 6

-- The size the game draws a plate's name at, against its default: Blizzard shrinks a long name's
-- font to fit its plate, so the largest size seen is the plate's. A nameplate CVar change (the
-- nameplate size among them) measures it again.
local plateNameSize = 0

local function plateScale(parts)
    local name = parts.name
    if name and name.GetFont then
        local _, size = name:GetFont()
        if ns.IsNumber(size) and size > plateNameSize then
            plateNameSize = size
        end
    end
    return plateNameSize > 0 and plateNameSize / NAME_SIZE or 1
end

-- The family for the Outline choice. At Global with Text Style's Outline at Default (or Text Style
-- off), the count's own look is the plate's: the family Blizzard gave the name beside it, which on
-- Forever is the outlined one in every nameplate style (GetNamePlateFontObject in
-- Blizzard_NamePlateUnitFrame.lua, with the Camelot override useOutlinedFontWhenAboveHealthBar;
-- the `forever` UI source, build 71139). It was None's, the plain family, so the count was the one
-- text on the plate with no outline.
local function countFamily(db, name)
    local outline = ns.Fonts.Outline(db.outline)
    if outline == ns.Fonts.KEEP then
        local own = name and name.GetFontObject and name:GetFontObject()
        return own or _G[FONTS.OUTLINE] or _G[FONTS[""]]
    end
    return _G[FONTS[outline] or FONTS[""]] or _G[FONTS[""]]
end

-- The count's font at `height`, from the Outline, Smooth Text, and Text Style's font (see FONTS):
-- one SetFont that sets the file, height, and flags each time, so no earlier choice stays on it.
-- `name` is Blizzard's name on the plate, whose family is the count's at Default.
local function setCountFont(text, db, height, name)
    local family = countFamily(db, name)
    local file, _, flags
    if family and family.GetFont then
        file, _, flags = family:GetFont()
    end
    if not file then
        -- A family that reads back nothing: the family itself, sized as Blizzard's plates size it.
        text:SetFontObject(family or FONTS[""])
        if text.SetFontHeight then
            text:SetFontHeight(height)
        end
        return
    end
    local face = ns.Fonts.Face(ns.Fonts.GLOBAL)
    text:SetFont(face or file, height, ns.Fonts.Flags(flags, ns.Fonts.KEEP, db.smooth))
end

local function place(box, frame, current, needed, kind, percent)
    local db = settings
    local parts = Nameplates.Parts(frame)
    local anchor = parts.container
    if not anchor then
        return
    end
    -- The module's Size, on top of the game's nameplate size.
    local scale = db.size / 100 * plateScale(parts)
    local right = db.side == "right"
    local pad = db.spacing
    -- The level badge sits past the bar's right end and an elite's dragon at its left, so the box
    -- goes past them. The dragon's art already has room around it.
    if right then
        anchor = levelBadge(frame) or anchor
    else
        local mark, row = eliteMark(frame), buffRow(frame)
        if mark then
            pad = min(pad, ELITE_PAD)
        end
        if row then
            -- Past the buff row, which is already past the dragon and the raid icon.
            anchor, pad = row, max(pad - BUFF_ROW_REACH, 0)
        elseif mark then
            anchor = mark
        end
    end
    local size = floor(ICON_SIZE * scale + 0.5)
    local done = kind == "done"
    -- The quest mark stands in for the kind's icon, but a finished objective keeps its check.
    local name = findAtlas(db.icon == "exclamation" and not done and "exclamation" or kind)
    if name then
        box.icon:SetAtlas(name, false)
    else
        box.icon:SetTexture(nil)
    end
    box.icon:SetSize(size, size)
    local text = box.text
    setCountFont(text, db, TEXT_SIZE * scale, parts.name)
    local label
    if done then
        text:SetTextColor(0.1, 1, 0.1)
    else
        local r, g, b = ns.Colors.Read(COLORS, db.color)
        if r then
            text:SetTextColor(r, g, b)
        else
            text:SetTextColor(1, 0.82, 0)
        end
    end
    -- A finished objective has nothing remaining, so it shows its count either way.
    if db.progress == "count" or (done and db.progress == "remaining") then
        label = percent and current .. "%" or current .. "/" .. needed
    elseif db.progress == "remaining" then
        label = max(needed - current, 0) .. (percent and "%" or "")
    end
    if done and not db.completedCount then
        label = nil -- just the check
    end
    text:SetText(label or "")
    box.icon:ClearAllPoints()
    text:ClearAllPoints()
    box:ClearAllPoints()
    -- The icon sits above the count, both centered in a column as wide as the wider of the two.
    local lift = label and LIFT or 0 -- a lone icon sits on the bar's middle
    local textWidth = label and text:GetStringWidth() or 0
    local textHeight = label and text:GetStringHeight() or 0
    box:SetSize(max(size, textWidth), size + (label and (GAP + textHeight) or 0))
    box.icon:SetPoint("TOP", box, "TOP")
    text:SetPoint("TOP", box.icon, "BOTTOM", 0, -GAP)
    if right then
        box:SetPoint("LEFT", anchor, "RIGHT", pad, lift)
    else
        box:SetPoint("RIGHT", anchor, "LEFT", -pad, lift)
    end
    box:Show()
end

-- Reading tooltips gets its own row on the Profiler page. Profiler.Call keeps one result, so the
-- scan's four come back in a table.
local Profiler = ns.Profiler
local PART_SCAN = Profiler.Part(module, L.QUESTNAMEPLATES_PART_SCAN)
local scanned = {}

-- Debug's Test Icons: made-up progress on every creature's plate, a different kind on each, to see
-- (or record) the icons without the quests. The plate's number picks which.
local TEST_PROGRESS = {
    { 3, 8, "monster" }, { 5, 10, "item" }, { 8, 8, "done" }, { 1, 4, "object" }, { 45, 100, "monster", true },
}

local function testInto(unit)
    local player = UnitIsPlayer(unit)
    if not readable(player) or player then
        scanned[1], scanned[2], scanned[3], scanned[4] = false, nil, nil, nil
        return scanned
    end
    local number = tonumber(tostring(unit):match("%d+")) or 1
    local fake = TEST_PROGRESS[number % #TEST_PROGRESS + 1]
    scanned[1], scanned[2], scanned[3], scanned[4] = fake[1], fake[2], fake[3], fake[4]
    return scanned
end

local function scanInto(unit)
    if settings.testIcons then
        return testInto(unit)
    end
    scanned[1], scanned[2], scanned[3], scanned[4] = scan(unit)
    return scanned
end

-- A plate's indicator for an objective's progress, or none with `current` false.
local function show(frame, current, needed, kind, percent)
    local box = indicators[frame]
    if kind == "done" and not settings.completed then
        current = false
    end
    if not current then
        if box then
            box:Hide()
            box.shows = nil
        end
        return
    end
    if not box then
        box = create(frame)
        indicators[frame] = box
    end
    -- Quest events come often and mostly change nothing on a given plate: lay it out again only
    -- when what it shows changed.
    -- Plates are pooled, so whether this one has an elite's dragon, a level badge, or a buff row is
    -- part of it too. So is the plate's size, which follows the game's nameplate size.
    local shows = current .. "/" .. needed .. ":" .. tostring(kind) .. ":" .. tostring(percent)
        .. (eliteMark(frame) and ":elite" or "") .. (levelBadge(frame) and ":level" or "")
        .. (buffRow(frame) and ":buffs" or "")
        .. ":" .. plateScale(Nameplates.Parts(frame))
    if box.shows == shows then
        return
    end
    box.shows = shows
    place(box, frame, current, needed, kind, percent)
end

local function update(unit, frame)
    local read = Profiler.Call(PART_SCAN, scanInto, unit)
    if read[1] == nil then
        return
    end
    show(frame, read[1], read[2], read[3], read[4])
end

-- The sample plates (Lib/Previews.lua): the indicator the same way, with a sample's made-up
-- progress in place of a unit's quests. Laid out again each time, since an option changed.
module.preview = {
    stage = "nameplate",
    situations = {},
    paint = function(stage, on)
        for _, plate in ipairs(stage.plates) do
            local box = indicators[plate]
            if box then
                box.shows = nil
            end
            local quest = on and plate.sample.quest
            if quest then
                show(plate, quest[1], quest[2], quest[3], quest[4])
            else
                show(plate, false)
            end
            -- The sample plates are smaller than real ones, and the indicator with them.
            box = indicators[plate]
            if box then
                box:SetScale(stage.markScale)
            end
        end
    end,
}

-- Quest events come in bursts, so the plates are refreshed once after they settle.
local refreshSoon = ns.Frames.Coalesce(function()
    kinds = nil -- the quest log changed: index its objectives again
    dropNpcs = nil
    if module.enabled then
        Nameplates.ForEach(update)
    end
end, 0.2, module)

-- The game's nameplate size changed (or another nameplate CVar): measure the plates' names again.
local function onCVarUpdate(_, cvar)
    if type(cvar) == "string" and cvar:lower():find("^nameplate") then
        plateNameSize = 0
        refreshSoon()
    end
end

-- QuestieDB may load on demand: the plates are looked at again once it can be read.
local function wantDrops()
    if settings.drops then
        QuestieDB.OnReady(refreshSoon)
    end
end

function module:OnEnable()
    kinds = nil
    dropNpcs = nil
    wantDrops()
    Nameplates.Register(self, {
        OnAdded = update,
        OnRemoved = function(_, frame)
            local box = indicators[frame]
            if box then
                box:Hide()
                box.shows = nil
            end
        end,
    })
    self:On("QUEST_LOG_UPDATE", refreshSoon)
    self:On("UNIT_QUEST_LOG_CHANGED", refreshSoon)
    self:On("QUEST_WATCH_UPDATE", refreshSoon)
    self:On("GROUP_ROSTER_UPDATE", refreshSoon) -- party members' lines come and go
    -- A plate whose tooltip was secret in combat kept what it showed; look again now it's readable.
    self:On("PLAYER_REGEN_ENABLED", refreshSoon)
    self:On("CVAR_UPDATE", onCVarUpdate)
end

function module:OnDisable()
    Nameplates.Unregister(self)
    QuestieDB.Cancel(refreshSoon)
end

function module:OnOptionChanged(key)
    if self.enabled then
        if key == "questDrops" then
            wantDrops()
        end
        -- The look changed, so every plate is laid out again, not only those whose count did.
        for _, box in pairs(indicators) do
            box.shows = nil
        end
        Nameplates.ForEach(update)
    end
end

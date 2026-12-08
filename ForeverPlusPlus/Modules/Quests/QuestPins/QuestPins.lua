-- Quest Pins: a ! on the world map where each quest you can still take starts, colored by kind
-- (normal, repeatable, dungeon and raid, class, profession), a ? where each quest in the log that's
-- ready is handed in, with the quests an NPC offers or waits to hear back on its tooltip. Idea from ForeverQuestPins; the quests, their givers and where
-- those stand come from the QuestieDB addon at run time (Lib/QuestieDB.lua), never copied here.
-- Needs QuestieDB: without it the module is red and locked off in the list, saying to get it.
--
-- This file holds the module, its options, and what changes the pins. Index.lua reads QuestieDB
-- into a map-by-map list of givers, Rules.lua says which quests the player can take, TurnIns.lua
-- which quests in the log are ready and where they go, Map.lua draws both kinds of pin, Minimap.lua
-- draws them on the minimap too, and Tooltips.lua adds the NPC tooltip lines. They share
-- module.internal.
local _, ns = ...

local pairs, type, format, tonumber, tostring = pairs, type, string.format, tonumber, tostring
local sort = table.sort
local C_QuestLog = C_QuestLog

local L = ns.L
local QuestieDB = ns.QuestieDB

local module = ns.NewModule("QuestPins", L.QUESTPINS_DESC, {
    enabled = false,
    pins = true, -- the world map's filter menu switches this one
    worldMap = true, -- on world and continent maps too
    turnIns = true, -- a ? where a quest in the log that's ready is handed in; the filter menu's too
    turnInsWorldMap = true, -- the ? on continent maps too
    minimap = false, -- both kinds on the minimap too, past where the game marks quest givers (Minimap.lua)
    clusters = true, -- one pin for each group of nearby spawns of a giver
    clusterLimit = 6, -- the most pins one giver gets on a map
    size = 60, -- percent of PIN_PIXELS
    color = "kind", -- "kind", "difficulty", or "plain"
    alpha = 100, -- percent
    explored = false, -- only pins in the parts of a zone this character has explored
    fadeAlpha = 50, -- percent, for a pin of only upcoming or low-level quests
    holiday = false,
    upcoming = true, -- quests the player is upcomingLevels or fewer levels short of
    upcomingLevels = 3,
    tooltipGiver = true,
    tooltipDetails = true, -- each quest's objectives, who takes it back, and its next quest, with Shift
    detailsAlways = false, -- the details with no key held
    detailObjectives = true, -- what a quest asks
    detailTurnIn = true, -- who takes it back
    detailXP = false, --the experience it gives, and the quests after it together
    detailNext = true, -- the quest it leads to
    detailCount = 3, -- the most quests of one pin that get their details
    tooltipMax = 8, -- the most quests a pin's tooltip lists
    normal = true,
    repeatable = false,
    class = true,
    profession = true,
    dungeon = false,
    pvp = true,
    warEffort = false,
    warEffortAlways = false,
    low = "hide", -- quests lowGap or more levels below the player: "hide", "fade", or "off" (shown)
    lowGap = 6,
    reputation = true, -- leave out quests that need a reputation the player lacks
    hideHigh = true, -- quests highGap or more levels above the player
    highGap = 5,
    npcTooltips = true,
    chat = "global",
    debug = false,
    -- Quest ID -> true, for the pins the player hid with Shift+right-click. Data, for each character.
    hidden = {},
})
module.perCharacter = { hidden = true }
module.title = L.QUESTPINS_TITLE
module.group = "map"
module.presets = { developer = { enabled = true, options = { pvp = false, color = "difficulty" } } }
module.added = "1.6.0"
module.internal = {}
local internal = module.internal

-- Red and locked off without QuestieDB, red with a version we don't read, a notice saying which.
QuestieDB.Require(module)

-- Blizzard's own map marks the turn-in of a quest the game has map data for only while the
-- questPOI CVar is on (Blizzard_SharedMapDataProviders/QuestDataProvider.lua:122); the ? pins step
-- aside for those marks. A row with a button while Turn-In Pins is on and the CVar is off.
local questPOI = ns.CVars.OffNotice(module, "questPOI", L.QUESTPINS_BLIZZARD_OFF, L.QUESTPINS_BLIZZARD_OFF_DESC)
local questPOIShown = questPOI.shown
questPOI.shown = function()
    return module.db.turnIns and questPOIShown()
end
module.notice[#module.notice + 1] = questPOI

local PINS, KINDS, LEVELS, TOOLTIPS = L.QUESTPINS_SECTION_PINS, L.QUESTPINS_SECTION_KINDS,
    L.QUESTPINS_SECTION_LEVELS, L.SECTION_TOOLTIPS

module.options = ns.Options({
    -- The shared names, with descriptions that call them pins as the rest of the module does. Both
    -- layers follow the one Icon Size and Opacity, so those come first, under neither checkbox;
    -- each layer keeps its own On Continent Maps.
    ns.MapPins.SizeOption("size", { description = L.QUESTPINS_SIZE_DESC, section = PINS }),
    ns.MapPins.OpacityOption("alpha", { description = L.QUESTPINS_ALPHA_DESC, section = PINS }),
    ns.MapPins.LayerOptions({ key = "pins", name = L.QUESTPINS_PINS, description = L.QUESTPINS_PINS_DESC }, {
        section = PINS,
        continents = "worldMap",
    }),
    { key = "clusters", name = L.QUESTPINS_CLUSTERS, description = L.QUESTPINS_CLUSTERS_DESC,
        requires = "pins", section = PINS },
    { key = "clusterLimit", name = L.QUESTPINS_CLUSTER_LIMIT, description = L.QUESTPINS_CLUSTER_LIMIT_DESC,
        requires = "clusters", section = PINS, min = 1, max = 12, step = 1, format = "%d" },
    {
        key = "color", name = L.QUESTPINS_COLOR, description = L.QUESTPINS_COLOR_DESC, requires = "pins",
        choices = {
            { "kind", L.QUESTPINS_COLOR_KIND },
            { "difficulty", L.QUESTPINS_COLOR_DIFFICULTY },
            { "plain", L.QUESTPINS_COLOR_PLAIN },
        },
        section = PINS,
    },
    { key = "explored", name = L.QUESTPINS_EXPLORED, description = L.QUESTPINS_EXPLORED_DESC,
        requires = "pins", section = PINS, added = "1.9.0" },
    ns.MapPins.LayerOptions({ key = "turnIns", name = L.QUESTPINS_TURN_INS, description = L.QUESTPINS_TURN_INS_DESC }, {
        section = PINS, added = "1.10.0",
        continents = { key = "turnInsWorldMap", description = L.QUESTPINS_TURN_INS_CONTINENTS_DESC },
    }),
    { key = "minimap", name = L.MAPPINS_MINIMAP, description = L.QUESTPINS_MINIMAP_DESC, section = PINS,
        added = "2.0.0" },

    { key = "normal", name = L.QUESTPINS_NORMAL, description = L.QUESTPINS_NORMAL_DESC, requires = "pins",
        section = KINDS },
    { key = "repeatable", name = L.QUESTPINS_REPEATABLE, description = L.QUESTPINS_REPEATABLE_DESC,
        requires = "pins", section = KINDS },
    { key = "class", name = L.QUESTPINS_CLASS, description = L.QUESTPINS_CLASS_DESC, requires = "pins",
        section = KINDS },
    { key = "profession", name = L.QUESTPINS_PROFESSION, description = L.QUESTPINS_PROFESSION_DESC,
        requires = "pins", section = KINDS },
    { key = "dungeon", name = L.QUESTPINS_DUNGEON, description = L.QUESTPINS_DUNGEON_DESC,
        requires = "pins", section = KINDS },
    { key = "pvp", name = L.QUESTPINS_PVP, description = L.QUESTPINS_PVP_DESC, requires = "pins",
        section = KINDS, added = "1.8.0" },
    { key = "holiday", name = L.QUESTPINS_HOLIDAY, description = L.QUESTPINS_HOLIDAY_DESC,
        requires = "pins", section = KINDS },
    { key = "warEffort", name = L.QUESTPINS_WAR_EFFORT, description = L.QUESTPINS_WAR_EFFORT_DESC,
        requires = "pins", section = KINDS },
    { key = "warEffortAlways", name = L.QUESTPINS_WAR_EFFORT_ALWAYS,
        description = L.QUESTPINS_WAR_EFFORT_ALWAYS_DESC, requires = "warEffort", section = KINDS },
    { key = "reputation", name = L.QUESTPINS_REPUTATION, description = L.QUESTPINS_REPUTATION_DESC,
        section = KINDS },

    {
        key = "low", name = L.QUESTPINS_LOW, description = L.QUESTPINS_LOW_DESC,
        choices = {
            { "hide", L.QUESTPINS_LOW_HIDE },
            { "fade", L.QUESTPINS_LOW_FADE },
            { "off", L.QUESTPINS_LOW_SHOW },
        },
        section = LEVELS,
    },
    { key = "lowGap", name = L.QUESTPINS_LOW_GAP, description = L.QUESTPINS_LOW_GAP_DESC,
        requires = "low", section = LEVELS, min = 3, max = 15, step = 1, format = "%d" },
    { key = "hideHigh", name = L.QUESTPINS_HIDE_HIGH, description = L.QUESTPINS_HIDE_HIGH_DESC,
        slider = "highGap", section = LEVELS },
    { key = "highGap", name = L.QUESTPINS_HIGH_GAP, description = L.QUESTPINS_HIGH_GAP_DESC,
        requires = "hideHigh", section = LEVELS, min = 3, max = 14, step = 1, format = "%d" },
    { key = "upcoming", name = L.QUESTPINS_UPCOMING, description = L.QUESTPINS_UPCOMING_DESC,
        slider = "upcomingLevels", section = LEVELS },
    { key = "upcomingLevels", name = L.QUESTPINS_UPCOMING_LEVELS, description = L.QUESTPINS_UPCOMING_LEVELS_DESC,
        requires = "upcoming", section = LEVELS, min = 1, max = 10, step = 1, format = "%d" },
    ns.Frames.OpacityOption("fadeAlpha", { name = L.QUESTPINS_FADE_ALPHA, description = L.QUESTPINS_FADE_ALPHA_DESC,
        section = LEVELS, min = 20 }),

    { key = "npcTooltips", name = L.QUESTPINS_NPC_TOOLTIPS, description = L.QUESTPINS_NPC_TOOLTIPS_DESC,
        section = TOOLTIPS },
    { key = "tooltipGiver", name = L.QUESTPINS_TOOLTIP_GIVER, description = L.QUESTPINS_TOOLTIP_GIVER_DESC,
        section = TOOLTIPS },
    { key = "tooltipDetails", name = L.QUESTPINS_TOOLTIP_DETAILS, description = L.QUESTPINS_TOOLTIP_DETAILS_DESC,
        section = TOOLTIPS, added = "1.10.0" },
    { key = "detailsAlways", name = L.QUESTPINS_DETAILS_ALWAYS, description = L.QUESTPINS_DETAILS_ALWAYS_DESC,
        section = TOOLTIPS, added = "1.10.0", requires = "tooltipDetails" },
    { key = "detailObjectives", name = L.QUESTPINS_DETAILS_OBJECTIVES,
        description = L.QUESTPINS_DETAILS_OBJECTIVES_DESC,
        section = TOOLTIPS, added = "1.10.0", requires = "tooltipDetails" },
    { key = "detailTurnIn", name = L.QUESTPINS_DETAILS_TURN_IN, description = L.QUESTPINS_DETAILS_TURN_IN_DESC,
        section = TOOLTIPS, added = "1.10.0", requires = "tooltipDetails" },
    { key = "detailXP", name = L.QUESTPINS_DETAILS_XP, description = L.QUESTPINS_DETAILS_XP_DESC,
        section = TOOLTIPS, added = "2.0.0", requires = "tooltipDetails" },
    { key = "detailNext", name = L.QUESTPINS_DETAILS_NEXT, description = L.QUESTPINS_DETAILS_NEXT_DESC,
        section = TOOLTIPS, added = "1.10.0", requires = "tooltipDetails" },
    { key = "detailCount", name = L.QUESTPINS_DETAILS_COUNT, description = L.QUESTPINS_DETAILS_COUNT_DESC,
        section = TOOLTIPS, added = "1.10.0", requires = "tooltipDetails", min = 1, max = 10, step = 1,
        format = "%d" },
    { key = "tooltipMax", name = L.QUESTPINS_TOOLTIP_MAX, description = L.QUESTPINS_TOOLTIP_MAX_DESC,
        section = TOOLTIPS, min = 3, max = 20, step = 1, format = "%d" },
    ns.ChatOption({ description = L.QUESTPINS_CHAT_DESC, section = L.SECTION_CHAT }),
    { key = "debug", name = L.QUESTPINS_DEBUG, description = L.QUESTPINS_DEBUG_DESC, debug = true,
        debugSection = L.DEBUG_SECTION_DIAGNOSTICS },
})

-- Hidden pins ------------------------------------------------------------------------------------

local function hiddenCount()
    local count = 0
    for _ in pairs(module.db.hidden) do
        count = count + 1
    end
    return count
end

-- The line hiding pins says in chat.
local function hidText(count)
    return format(ns.Text.Plural(L.QUESTPINS_HID, count), count)
end

-- The Settings page's example: one pin hidden from its menu.
function module:example()
    return hidText(1)
end

---Hides quests' pins for this character, and says so in chat.
---@param ids number[]
function internal.Hide(ids)
    local count = 0
    for _, id in ipairs(ids) do
        if not module.db.hidden[id] then
            module.db.hidden[id] = true
            count = count + 1
        end
    end
    if count > 0 then
        module:Print(hidText(count))
        internal.Changed()
    end
end

local function unhide(arg)
    arg = (arg or ""):lower()
    if arg == "all" then
        local count = hiddenCount()
        module.db.hidden = {}
        ns.Print(format(ns.Text.Plural(L.QUESTPINS_RESTORED, count), count))
        internal.Changed()
        return
    end
    local id = tonumber(arg)
    if not id then
        ns.Print(L.QUESTPINS_UNHIDE_USAGE)
    elseif module.db.hidden[id] then
        module.db.hidden[id] = nil
        ns.Print(format(L.QUESTPINS_RESTORED_ONE, id))
        internal.Changed()
    else
        ns.Print(format(L.QUESTPINS_NOT_HIDDEN, id))
    end
end

module.actions = {
    {
        name = L.QUESTPINS_RESET,
        button = L.QUESTPINS_RESET_BUTTON,
        description = L.QUESTPINS_RESET_DESC,
        confirm = L.QUESTPINS_RESET_CONFIRM,
        fn = function()
            unhide("all")
        end,
    },
}

-- What the player has done ------------------------------------------------------------------------
-- Forever's quest lists lag behind its events, so what the events say is kept for the session on
-- top of what the lists say.

local sessionDone, sessionInLog = {}, {}
local completed -- quest ID -> true from the game's list of completed quests, nil until read

local function readCompleted()
    completed = {}
    local list = C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs and C_QuestLog.GetAllCompletedQuestIDs()
    if type(list) == "table" then
        for key, value in pairs(list) do
            if value == true or value == 1 then
                completed[key] = true -- a set
            elseif type(value) == "number" then
                completed[value] = true -- a list
            end
        end
        completed.loaded = true
    end
end

---Whether the player has turned a quest in. The game's list of completed quests is the word of
---record, since an object-started quest is on it when IsQuestFlaggedCompleted misses it.
---@param id number
---@return boolean
function internal.Done(id)
    if sessionDone[id] then
        return true
    end
    if not completed then
        readCompleted()
    end
    if completed.loaded then
        return completed[id] == true
    end
    return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) or false
end

---Whether a quest is in the player's quest log.
---@param id number
---@return boolean
function internal.InLog(id)
    if sessionInLog[id] then
        return true
    end
    return C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id) or false
end

-- Redraws -----------------------------------------------------------------------------------------

local redraws = {} -- fn(), from the other files

---Has the other files call `fn()` when something that decides the pins changed.
---@param fn function
function internal.OnChanged(fn)
    redraws[#redraws + 1] = fn
end

---Calls every `fn` given to OnChanged: something that decides the pins changed.
function internal.Changed()
    for i = 1, #redraws do
        redraws[i]()
    end
end

local changedSoon = ns.Frames.Coalesce(internal.Changed, 0.2, module)

local function onAccepted(_, questID)
    questID = type(questID) == "number" and questID or nil
    if questID then
        sessionInLog[questID] = true
    end
    internal.NoteWarEffort()
    changedSoon()
end

local function onRemoved(_, questID)
    if type(questID) == "number" then
        sessionInLog[questID] = nil
    end
    changedSoon()
end

local function onTurnedIn(_, questID)
    if type(questID) == "number" then
        sessionDone[questID] = true
        sessionInLog[questID] = nil
        completed = nil
    end
    changedSoon()
end

local function onChanged()
    completed = nil
    changedSoon()
end

-- Heard while either layer is on: the ? pins follow the log's quests as they're finished.
module:OnWhile(function(db)
    return db.pins or db.turnIns
end, {
    QUEST_ACCEPTED = onAccepted,
    QUEST_REMOVED = onRemoved,
    QUEST_TURNED_IN = onTurnedIn,
    QUEST_LOG_UPDATE = onChanged,
    PLAYER_LEVEL_UP = onChanged,
    SKILL_LINES_CHANGED = onChanged,
})

-- A newly explored area shows its pins.
module:OnWhile(function(db)
    return db.pins and db.explored
end, { MAP_EXPLORATION_UPDATED = changedSoon })

-- Starting and stopping -----------------------------------------------------------------------------

local function start()
    if module.enabled then
        internal.Build()
    end
end

function module:OnEnable()
    sessionDone, sessionInLog, completed = {}, {}, nil
    internal.HookTooltips()
    QuestieDB.OnReady(start)
end

function module:OnDisable()
    QuestieDB.Cancel(start)
    internal.Reset()
    internal.MapOff()
end

function module:OnOptionChanged()
    internal.Changed()
end

-- Commands ----------------------------------------------------------------------------------------

local function command(rest)
    local word, arg = (rest or ""):match("^(%S*)%s*(.-)%s*$")
    word = word:lower()
    if word == "unhide" then
        unhide(arg)
    elseif word == "why" then
        internal.Why(tonumber(arg))
    elseif word == "hidden" or word == "" then
        local ids = {}
        for id in pairs(module.db.hidden) do
            ids[#ids + 1] = id
        end
        sort(ids)
        if #ids == 0 then
            ns.Print(L.QUESTPINS_NONE_HIDDEN)
            return
        end
        ns.Print(format(L.QUESTPINS_HIDDEN, #ids))
        for _, id in ipairs(ids) do
            local q = QuestieDB.Quest(id)
            ns.PrintLine(format("  %d %s", id, tostring(q and q.name or "")))
        end
    else
        ns.Print(L.QUESTPINS_USAGE)
    end
end

ns.AddCommand("questpins", "[hidden | unhide <id|all> | why <id>]", L.QUESTPINS_COMMAND, command, "QuestPins")

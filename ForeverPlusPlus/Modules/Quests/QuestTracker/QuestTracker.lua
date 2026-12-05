-- Quest Tracker: restyles Blizzard's own objective tracker instead of replacing it, so it keeps
-- its Edit Mode place, height, opacity and text size, its menus, quest items and clicks. It
-- changes the tracker's font objects (face, outline), draws a tooltip-style box that fits what the
-- tracker shows, can fade the tracker in combat, can sort tracked quests by level or zone, and can
-- show only the tracked quests of the current zone, or leave out the completed ones. On a quest's
-- lines it can dim the finished objectives and color the others by progress, and it can show the
-- quest's tooltip on its title. Header.lua adds the quest count, the zone menu, and the NPC Names
-- and Interact Key buttons to the Quests header, and declares those two game settings' toggles.
-- ZoneHeaders.lua puts each zone's quests under the zone's name, by anchoring the first quest of
-- each zone lower and the Quests section's frame taller (see it for why that's safe).
-- It never calls the tracker's update or layout itself: that would run Blizzard's layout as
-- addon code and could taint the quest item buttons. A font change the tracker has already laid
-- out settles at its next update (any quest progress, or collapsing and expanding it).
-- The one exception is At Login's collapse, off by default, which has no other way (see it below).
-- It writes no field on Blizzard's frames either: what it changes there is a font string's or the
-- header's alpha and color, through the widget's own setters, which quests are tracked, through
-- C_QuestLog, and with Zone Headers a quest block's anchor and the Quests section's height.
local _, ns = ...

local pairs, ipairs, next, type, min, max = pairs, ipairs, next, type, math.min, math.max
local setmetatable, sort, select, huge, wipe = setmetatable, table.sort, select, math.huge, wipe
local InCombatLockdown, C_Timer, C_QuestLog, C_Map = InCombatLockdown, C_Timer, C_QuestLog, C_Map
local C_CVar, GameTooltip, GetQuestLink, EventRegistry = C_CVar, GameTooltip, GetQuestLink, EventRegistry
local GetRealZoneText, GetTime = GetRealZoneText, GetTime
local GetQuestUiMapID, Enum = GetQuestUiMapID, Enum

local L = ns.L
local Quests = ns.Quests

local module = ns.NewModule("QuestTracker", L.QUESTTRACKER_DESC, {
    enabled = true,
    font = "global", -- ns.Fonts.GLOBAL: Text Style's, else Blizzard's own ("default")
    outline = "global", -- ns.Fonts.GLOBAL: Text Style's, else Blizzard's own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    background = true,
    opacity = 40, -- percent
    border = false,
    borderStyle = "tooltip", -- the border's look: a tooltip's, or "hud", the player frame's bronze rim
    borderSize = 100, -- percent: its thickness, the art's own at 100
    padding = 10,
    fade = false,
    fadeOpacity = 30, -- percent: the tracker's alpha in combat with Fade in Combat
    sort = "off", -- or "low" / "high": which level comes first
    zone = false,
    zoneHeaders = false, -- the Quests section's quests under a header per quest log zone (ZoneHeaders.lua)
    zoneSize = 110, -- percent of the quests' text size a zone's name is drawn at
    zoneLone = false, -- no header while every tracked quest is under the same one
    zoneColor = "gold", -- or "white" / "gray": the name and its line
    zoneAlign = "left", -- or "quest" (in line with the quest names) / "center"
    zoneLine = true, -- a thin line beside the name, across the tracker
    zoneCount = "name", -- how many of the zone's quests are tracked: "off", after its "name", or at the "right"
    -- A click on a zone's header hides its quests, and shows them again: "off", or the side of
    -- the header its button is drawn at, "left" or "right".
    zoneCollapse = "right",
    zoneOutline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the tracker text's own
    zoneSmooth = "global",
    -- Data, not settings: [zone's name] = true for each zone collapsed, per character.
    zoneCollapsed = {},
    zoneSpace = 2, -- pixels above a zone's name, past Blizzard's own space between two quests
    zoneBelow = 5, -- pixels under a zone's name, down to its first quest's map button
    completed = false, -- untrack quests once they're ready to turn in
    dim = false, -- fade the text of finished objectives
    dimOpacity = 40, -- percent: how visible a finished objective stays with Dim Finished Objectives
    progress = false, -- color a counted objective's text by how far along it is
    difficulty = false, -- Blizzard's own CVar, shown here; nothing of ours is saved
    tooltip = false, -- the quest's tooltip while the mouse is on its title
    -- How the tracker starts at login and after a reload: "off" (open, as the game starts it),
    -- "collapse", or "remember" (as the player last left it on this character, in `state`).
    login = "off",
    buttonOnly = false, -- a collapsed tracker shows only its expand button
    count = false, -- the quest log's count on the Quests header (Header.lua)
    zones = false, -- a click on the Quests header opens a menu of the quest log's zones (Header.lua)
    npcNames = false, -- a button on the Quests header that switches the game's NPC Names (Header.lua)
    interactKey = false, -- one that turns the game's Enable Interact Key on and off (Header.lua)
    waypointStyle = false, -- one that hides Waypoints' arrow and marker, or switches between them (Header.lua)
    -- Each button's click and right click the other way round (Header.lua).
    npcNamesSwap = false,
    interactKeySwap = false,
    waypointStyleSwap = false,
    hidden = {}, -- [questID] = true: quests Current Zone Only untracked on this character
    -- [questID] = true: quests Hide Completed Quests untracked on this character; false: one the
    -- player tracked again by hand, to leave alone
    done = {},
    -- collapsed = true: the player last collapsed the tracker with its button, on this character
    state = {},
})
module.title = L.QUESTTRACKER_TITLE
module.group = "quests"
module.presets = { developer = { options = {
    sort = "low", completed = true, count = true, dimOpacity = 80, progress = true, tooltip = true, zones = true,
} } }
module.perCharacter = { hidden = true, done = true, state = true, zoneCollapsed = true }
module.internal = {} -- what this folder's files share
local internal = module.internal

-- Zone Color's choices (ns.Colors.Option), for ZoneHeaders.lua: Blizzard's white and gold text,
-- and a gray between the objectives' two grays, so it reads as neither.
internal.ZONE_COLORS = {
    { "white", L.QUESTTRACKER_ZONE_COLOR_WHITE, rgb = function()
        local color = _G.HIGHLIGHT_FONT_COLOR
        if color then
            return color.r, color.g, color.b
        end
        return 1, 1, 1
    end },
    { "gold", L.QUESTTRACKER_ZONE_COLOR_GOLD, rgb = function()
        local color = _G.NORMAL_FONT_COLOR
        if color then
            return color.r, color.g, color.b
        end
        return 1, 0.82, 0
    end },
    { "gray", L.QUESTTRACKER_ZONE_COLOR_GRAY, 0.7, 0.7, 0.7 },
}
ns.Fonts.MigrateSmooth("QuestTracker", "smooth")
ns.Fonts.Follow(module, function(self)
    self:OnOptionChanged("font")
end)

-- With the controller interface on, At Login, Only the Button when Collapsed, and the Quests
-- header's Zone Menu do nothing, and the header's NPC Names button isn't shown (its key binding
-- still works). And always: tracking and the game settings the header's buttons switch can't
-- change in combat, so those wait for it to end.
module.notice = {
    ns.Gamepad.LimitedNotice(),
    { text = L.QUESTTRACKER_NOTICE, description = L.QUESTTRACKER_NOTICE_DESC },
    -- Blizzard counts what fits without them (ZoneHeaders.lua).
    {
        text = L.QUESTTRACKER_ZONE_HEADERS_NOTICE,
        description = L.QUESTTRACKER_ZONE_HEADERS_NOTICE_DESC,
        option = "zoneHeaders",
    },
}

-- 0.8.x saved every default as if the player chose it, so a 30% background from then is 0.8.4's
-- default, not a choice: let it take today's.
ns.Migrate(1, function(db)
    local saved = db.modules and db.modules.QuestTracker
    if saved and saved.opacity == 30 then
        saved.opacity = nil
    end
end)

-- 1.8.0 to 1.9.1 had a Collapse at Login checkbox; it's now At Login's Collapsed, in every profile.
ns.Migrate(9, function(db)
    for _, root in ipairs(ns.Store.Roots(db)) do
        local saved = type(root.settings) == "table" and root.settings.QuestTracker
        if type(saved) == "table" then
            if saved.collapse == true and saved.login == nil then
                saved.login = "collapse"
            end
            saved.collapse = nil
        end
    end
end)

-- Which quests and in what order, the Quests header, then the text, the box behind it, and combat.
local QUESTS, TEXT, BOX, COMBAT = L.QUESTTRACKER_SECTION_QUESTS, L.SECTION_TEXT,
    L.QUESTTRACKER_SECTION_BOX, L.QUESTTRACKER_SECTION_COMBAT
local HEADER, OBJECTIVES = L.QUESTTRACKER_SECTION_HEADER, L.QUESTTRACKER_SECTION_OBJECTIVES
local ZONES = L.QUESTTRACKER_ZONE_HEADERS -- headed by the checkbox's own name
local DIFFICULTY_CVAR = "showQuestDifficultyColor"
module.options = ns.Options({
    {
        key = "sort",
        name = L.QUESTTRACKER_SORT,
        description = L.QUESTTRACKER_SORT_DESC,
        section = QUESTS,
        added = "0.8.2",
        changed = "1.9.0",
        choices = {
            { "off", L.QUESTTRACKER_SORT_OFF },
            { "low", L.QUESTTRACKER_SORT_LOW },
            { "high", L.QUESTTRACKER_SORT_HIGH },
            { "zone", L.QUESTTRACKER_SORT_ZONE },
        },
    },
    {
        key = "zone",
        name = L.QUESTTRACKER_ZONE,
        description = L.QUESTTRACKER_ZONE_DESC,
        section = QUESTS,
        added = "0.9.0",
    },
    {
        key = "completed",
        name = L.QUESTTRACKER_COMPLETED,
        description = L.QUESTTRACKER_COMPLETED_DESC,
        section = QUESTS,
        added = "1.9.0",
    },
    {
        -- Blizzard's own setting, which Forever's tracker and quest log read for a quest's title
        -- (QuestUtilsOverrides.GetQuestTitleDifficultyColor and ObjectiveTrackerBlockMixin's
        -- UpdateHighlight, on the forever branch). Titles change at the tracker's next update.
        key = "difficulty",
        name = L.QUESTTRACKER_DIFFICULTY,
        description = L.QUESTTRACKER_DIFFICULTY_DESC,
        section = QUESTS,
        cvar = DIFFICULTY_CVAR,
        available = function() return C_CVar.GetCVar(DIFFICULTY_CVAR) ~= nil end,
        needs = L.SETTINGS_NEEDS_CLIENT,
        added = "1.9.0",
    },
    {
        key = "tooltip",
        name = L.QUESTTRACKER_TOOLTIP,
        description = L.QUESTTRACKER_TOOLTIP_DESC,
        section = QUESTS,
        added = "1.9.0",
    },
    {
        key = "login",
        name = L.QUESTTRACKER_LOGIN,
        description = L.QUESTTRACKER_LOGIN_DESC,
        section = QUESTS,
        added = "1.8.0",
        changed = "1.10.0",
        choices = {
            { "off", L.QUESTTRACKER_LOGIN_OFF },
            { "collapse", L.QUESTTRACKER_LOGIN_COLLAPSE },
            { "remember", L.QUESTTRACKER_LOGIN_REMEMBER },
        },
    },
    {
        key = "buttonOnly",
        name = L.QUESTTRACKER_BUTTON_ONLY,
        description = L.QUESTTRACKER_BUTTON_ONLY_DESC,
        section = QUESTS,
        added = "1.10.0",
    },
    -- Zone Headers (ZoneHeaders.lua): the checkbox under a header of its own name, then what the
    -- headers do, how they're placed, and their text.
    {
        key = "zoneHeaders",
        name = L.QUESTTRACKER_ZONE_HEADERS,
        description = L.QUESTTRACKER_ZONE_HEADERS_DESC,
        section = ZONES,
        added = "2.0.0",
    },
    {
        key = "zoneLone",
        name = L.QUESTTRACKER_ZONE_LONE,
        description = L.QUESTTRACKER_ZONE_LONE_DESC,
        section = ZONES,
        requires = "zoneHeaders",
    },
    {
        key = "zoneCollapse",
        name = L.QUESTTRACKER_ZONE_COLLAPSE,
        description = L.QUESTTRACKER_ZONE_COLLAPSE_DESC,
        section = ZONES,
        requires = "zoneHeaders",
        choices = {
            { "off", L.QUESTTRACKER_SORT_OFF },
            { "left", L.POSITION_LEFT },
            { "right", L.POSITION_RIGHT },
        },
    },
    {
        key = "zoneCount",
        name = L.QUESTTRACKER_ZONE_COUNT,
        description = L.QUESTTRACKER_ZONE_COUNT_DESC,
        section = ZONES,
        requires = "zoneHeaders",
        choices = {
            { "off", L.QUESTTRACKER_SORT_OFF },
            { "before", L.QUESTTRACKER_ZONE_COUNT_BEFORE },
            { "name", L.QUESTTRACKER_ZONE_COUNT_NAME },
            { "right", L.POSITION_RIGHT },
        },
    },
    {
        key = "zoneAlign",
        name = L.QUESTTRACKER_ZONE_ALIGN,
        description = L.QUESTTRACKER_ZONE_ALIGN_DESC,
        section = ZONES,
        requires = "zoneHeaders",
        choices = {
            { "left", L.POSITION_LEFT },
            { "quest", L.QUESTTRACKER_ZONE_ALIGN_QUEST },
            { "center", L.POSITION_CENTER },
        },
    },
    {
        key = "zoneLine",
        name = L.QUESTTRACKER_ZONE_LINE,
        description = L.QUESTTRACKER_ZONE_LINE_DESC,
        section = ZONES,
        requires = "zoneHeaders",
    },
    {
        key = "zoneSpace",
        name = L.QUESTTRACKER_ZONE_SPACE,
        description = L.QUESTTRACKER_ZONE_SPACE_DESC,
        section = ZONES,
        requires = "zoneHeaders",
        min = 0, max = 20, step = 1, format = L.ICONMARK_PIXELS,
    },
    {
        key = "zoneBelow",
        name = L.QUESTTRACKER_ZONE_BELOW,
        description = L.QUESTTRACKER_ZONE_BELOW_DESC,
        section = ZONES,
        requires = "zoneHeaders",
        min = 0, max = 20, step = 1, format = L.ICONMARK_PIXELS,
    },
    ns.Frames.ScaleOption("zoneSize", {
        name = L.QUESTTRACKER_ZONE_SIZE,
        description = L.QUESTTRACKER_ZONE_SIZE_DESC,
        section = ZONES,
        requires = "zoneHeaders",
    }),
    ns.Colors.Option("zoneColor", internal.ZONE_COLORS, {
        name = L.QUESTTRACKER_ZONE_COLOR,
        description = L.QUESTTRACKER_ZONE_COLOR_DESC,
        section = ZONES,
        requires = "zoneHeaders",
    }),
    -- Global follows the tracker's own Outline and Smooth Text, which its font already carries.
    ns.Fonts.TextOptions("zone", { section = ZONES, requires = "zoneHeaders" }),
    {
        key = "progress",
        name = L.QUESTTRACKER_PROGRESS,
        description = L.QUESTTRACKER_PROGRESS_DESC,
        section = OBJECTIVES,
        added = "1.9.0",
    },
    {
        key = "dim",
        name = L.QUESTTRACKER_DIM,
        description = L.QUESTTRACKER_DIM_DESC,
        section = OBJECTIVES,
        slider = "dimOpacity",
        added = "1.9.0",
    },
    ns.Frames.OpacityOption("dimOpacity", {
        name = L.QUESTTRACKER_DIM_OPACITY,
        description = L.QUESTTRACKER_DIM_OPACITY_DESC,
        section = OBJECTIVES,
        requires = "dim",
        added = "1.9.0",
        max = 80,
    }),
    {
        key = "count",
        name = L.QUESTTRACKER_COUNT,
        description = L.QUESTTRACKER_COUNT_DESC,
        section = HEADER,
        added = "1.9.0",
    },
    {
        key = "zones",
        name = L.QUESTTRACKER_ZONES,
        description = L.QUESTTRACKER_ZONES_DESC,
        section = HEADER,
        added = "1.9.0",
        changed = "1.10.0",
    },
    {
        key = "npcNames",
        name = L.QUESTTRACKER_NPCNAMES,
        description = L.QUESTTRACKER_NPCNAMES_DESC,
        section = HEADER,
        added = "1.10.0",
    },
    {
        key = "npcNamesSwap",
        name = L.SWAP_CLICKS,
        description = L.QUESTTRACKER_SWAP_ONE_DESC,
        section = HEADER,
        requires = "npcNames",
        added = "1.10.0",
    },
    {
        key = "interactKey",
        name = L.QUESTTRACKER_INTERACT,
        description = L.QUESTTRACKER_INTERACT_DESC,
        section = HEADER,
        added = "1.10.0",
    },
    {
        key = "interactKeySwap",
        name = L.SWAP_CLICKS,
        description = L.QUESTTRACKER_SWAP_ONE_DESC,
        section = HEADER,
        requires = "interactKey",
        added = "1.10.0",
    },
    {
        key = "waypointStyle",
        name = L.QUESTTRACKER_WAYPOINTS,
        description = L.QUESTTRACKER_WAYPOINTS_DESC,
        section = HEADER,
        added = "1.10.0",
        -- Waypoints declares the toggle, and it works while Waypoints and its arrow are on.
        available = function()
            local toggle = ns.GameToggles.Get("waypoints")
            return toggle ~= nil and toggle:Usable()
        end,
        needs = L.SETTINGS_NEEDS_MODULE:format(L.WAYPOINTS_TITLE),
    },
    {
        key = "waypointStyleSwap",
        name = L.SWAP_CLICKS,
        description = L.QUESTTRACKER_SWAP_WAYPOINTS_DESC,
        section = HEADER,
        requires = "waypointStyle",
        added = "1.10.0",
        available = function()
            local toggle = ns.GameToggles.Get("waypoints")
            return toggle ~= nil and toggle:Usable()
        end,
        needs = L.SETTINGS_NEEDS_MODULE:format(L.WAYPOINTS_TITLE),
    },
    {
        key = "font",
        name = L.QUESTTRACKER_FONT,
        description = L.QUESTTRACKER_FONT_DESC,
        section = TEXT,
        choices = ns.Fonts.WithGlobal(ns.Fonts.ChoicesAfter({ "default", L.QUESTTRACKER_DEFAULT })),
    },
    ns.Fonts.TextOptions(nil, { section = TEXT, smooth = { added = "1.10.0" } }),
    {
        key = "background",
        name = L.QUESTTRACKER_BACKGROUND,
        description = L.QUESTTRACKER_BACKGROUND_DESC,
        section = BOX,
        slider = "opacity",
    },
    -- As every styled box's background, but never fully clear: the Background checkbox does that.
    ns.Frames.BackgroundOption("opacity", { section = BOX, requires = "background", min = 10 }),
    -- Its background is the Background checkbox and its Opacity slider, above.
    ns.Frames.BoxOptions(nil, { section = BOX, requires = "background", style = { added = "2.0.0" },
        background = false }),
    {
        key = "padding",
        name = L.QUESTTRACKER_PADDING,
        description = L.QUESTTRACKER_PADDING_DESC,
        section = BOX,
        requires = "background",
        min = 0, max = 24, step = 2, format = L.ICONMARK_PIXELS,
    },
    {
        key = "fade",
        name = L.QUESTTRACKER_FADE,
        description = L.QUESTTRACKER_FADE_DESC,
        section = COMBAT,
        slider = "fadeOpacity",
    },
    ns.Frames.OpacityOption("fadeOpacity", {
        name = L.QUESTTRACKER_FADE_OPACITY,
        description = L.QUESTTRACKER_FADE_OPACITY_DESC,
        section = COMBAT,
        requires = "fade",
        added = "0.9.0",
        min = 0, max = 80,
    }),
})

-- Font objects the tracker is known to use, set before its first layout when they exist. The
-- tracker's text is searched for more as it updates.
-- Every size Edit Mode's Text Size can give the lines (12 to 20) and the header (two more), since
-- it points the line and header fonts at another of these (ObjectiveTrackerManager:SetTextSize).
local KNOWN_FONTS = { "ObjectiveTrackerHeaderFont", "ObjectiveTrackerLineFont", "ObjectiveTrackerFont12",
    "ObjectiveTrackerFont13", "ObjectiveTrackerFont14", "ObjectiveTrackerFont15", "ObjectiveTrackerFont16",
    "ObjectiveTrackerFont17", "ObjectiveTrackerFont18", "ObjectiveTrackerFont19", "ObjectiveTrackerFont20",
    "ObjectiveTrackerFont21", "ObjectiveTrackerFont22" }

local original = setmetatable({}, { __mode = "k" }) -- font object -> { file, size, flags } before us
local box -- the background, made the first time it's needed
local faded = false -- we set the tracker's alpha for combat

local function tracker()
    return ObjectiveTrackerFrame
end

-- Fonts -------------------------------------------------------------------------------------------

---Sets one of the tracker's font objects to the chosen face and outline, from its own. Its size
---stays Blizzard's, which Edit Mode's Text Size sets.
---@param font table
local function applyFont(font)
    local saved = original[font]
    if not saved then
        local file, size, flags = font:GetFont()
        if not file then
            return
        end
        saved = { file, size, flags }
        original[font] = saved
    end
    local db = module.db
    -- Clients whose alphabets need the game's fallbacks keep Blizzard's face (ns.Fonts.CanChange)
    -- and only get the outline.
    local file = ns.Fonts.Face(db.font) or saved[1]
    local flags = ns.Fonts.Flags(saved[3], db.outline, db.smooth)
    -- The size it has now: Edit Mode's Text Size may have changed it since we first saw it.
    local _, size = font:GetFont()
    font:SetFont(file, size or saved[2], flags)
end

---Whether a font object is one of the tracker's own, not a shared one like GameFontNormal.
---@param font table?
---@return boolean
local function isTrackerFont(font)
    if type(font) ~= "table" or not font.GetName then
        return false
    end
    local name = font:GetName()
    return type(name) == "string" and name:find("^ObjectiveTracker") ~= nil
end

-- Finds the tracker's font objects in its text, a few frames deep, and styles any new ones.
local function findFonts(frame, depth)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region.GetFontObject then
            local font = region:GetFontObject()
            if font and not original[font] and isTrackerFont(font) then
                applyFont(font)
            end
        end
    end
    if depth > 0 then
        for _, child in ipairs({ frame:GetChildren() }) do
            findFonts(child, depth - 1)
        end
    end
end

-- Whether the font or outline isn't Blizzard's, so the tracker's fonts need styling at all.
local function styled()
    local db = module.db
    return ns.Fonts.Changes(db.font, db.outline, db.smooth)
end

local function applyFonts()
    for _, name in ipairs(KNOWN_FONTS) do
        local font = _G[name]
        if isTrackerFont(font) then
            applyFont(font)
        end
    end
    for font in pairs(original) do
        applyFont(font)
    end
end

local function restoreFonts()
    for font, saved in pairs(original) do
        local _, size = font:GetFont() -- keep Edit Mode's Text Size
        font:SetFont(saved[1], size or saved[2], saved[3])
        original[font] = nil
    end
end

-- Background --------------------------------------------------------------------------------------

---@param frame table the tracker, or a preview's sample of it
local function newBox(frame)
    -- The same box Blizzard draws tooltips in, behind the tracker's own frames, in black with a
    -- tooltip's border color, as it always was.
    local border = { 1, 1, 1 }
    if TOOLTIP_DEFAULT_COLOR then
        border = { TOOLTIP_DEFAULT_COLOR:GetRGB() }
    end
    local b = ns.Frames.StyledBox(frame, { background = { 0, 0, 0 }, border = border })
    b:SetFrameLevel(max(0, frame:GetFrameLevel() - 1))
    b:Hide()
    return b
end

-- How far the header art and the quests' map buttons reach past the tracker's left edge (about
-- 5 pixels in game), so the padding on the left measures from them whether sections are open or
-- not. Measured from what's drawn, the buttons' glow made it jump.
local OVERHANG = 6

---Puts a box around `frame` from its top down to `drop` pixels under it, past both by Padding,
---in the look Opacity, Border, Border Style, and Border Size say.
---@param b table from newBox
---@param frame table the tracker, or a preview's sample of it
---@param drop number how far under the frame's top the last thing it draws ends
local function drawBox(b, frame, drop)
    local db = module.db
    local pad = db.padding -- how far the box reaches past what the tracker shows
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", frame, "TOPLEFT", -OVERHANG - pad, pad)
    b:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", pad, -drop - pad)
    ns.Frames.StyleBox(b, db.border, db.opacity, db.borderStyle, db.borderSize)
    b:Show()
end

---Whether a texture or font string is drawn now: shown, not see-through, not a mouseover
---highlight, and for text, not empty.
---@param region table
---@return boolean
local function isDrawn(region)
    if not (region.IsVisible and region:IsVisible()) or region:GetAlpha() <= 0 then
        return false
    end
    if region.GetDrawLayer and region:GetDrawLayer() == "HIGHLIGHT" then
        return false
    end
    if region.GetText then
        local text = region:GetText()
        return text ~= nil and text ~= ""
    end
    return true
end

local fitBox
local SETTLE = 0.2 -- seconds; when to fit once more after a change
-- Its parts' own rows on the Profiler page: styling fonts, fitting the box, and sorting.
local Profiler = ns.Profiler
local PART_FONTS = Profiler.Part(module, L.QUESTTRACKER_PART_FONTS)
local PART_FIT = Profiler.Part(module, L.QUESTTRACKER_PART_FIT)
local PART_SORT = Profiler.Part(module, L.QUESTTRACKER_PART_SORT)

local fitSoon = ns.Frames.Coalesce(function() Profiler.Call(PART_FIT, fitBox) end)
local fitSettled = ns.Frames.Coalesce(function() Profiler.Call(PART_FIT, fitBox) end, SETTLE)

-- Fits the box on the next frame, once, however many of the tracker's frames changed. Opening a
-- section shows its quests a moment before Blizzard has moved them all into place, which fires
-- nothing we can hear, so it fits once more a little later too.
local function requestFit()
    if not module.enabled then
        return
    end
    fitSoon()
    fitSettled()
end
internal.requestFit = requestFit

-- Collapsing a section, or a quest coming or going, shows, hides or resizes one of the tracker's
-- frames without always going through an update we can hook, so every frame measured refits the
-- box when that happens to it.
local function watch(frame)
    module:HookScript(frame, "OnShow", requestFit)
    module:HookScript(frame, "OnHide", requestFit)
    module:HookScript(frame, "OnSizeChanged", requestFit)
end

-- One reused list per walk depth (regions and children apart), so a walk makes no tables. Each
-- depth's lists are done with before a deeper level's could be filled again.
local buffers = {}
local function pack(key, ...)
    local list = buffers[key]
    if not list then
        list = {}
        buffers[key] = list
    end
    local n = select("#", ...)
    for i = 1, n do
        list[i] = select(i, ...)
    end
    for i = n + 1, #list do
        list[i] = nil
    end
    return list, n
end

-- Lowers `bounds.bottom` to the lowest thing a frame and its children draw: header art and text,
-- quest lines, map and item buttons. Only what's drawn counts, not frame sizes, since a
-- collapsed section can keep its full height.
local function measure(frame, bounds, depth)
    watch(frame)
    if not frame:IsVisible() or frame:GetEffectiveAlpha() <= 0 then
        return
    end
    local regions, count = pack(depth * 2, frame:GetRegions())
    for i = 1, count do
        local region = regions[i]
        if isDrawn(region) then
            local _, bottom, width, height = region:GetRect()
            if bottom and width > 1 and height > 1 then
                bounds.bottom = min(bounds.bottom or bottom, bottom)
            end
        end
    end
    if depth > 0 then
        local children, total = pack(depth * 2 + 1, frame:GetChildren())
        for i = 1, total do
            measure(children[i], bounds, depth - 1)
        end
    end
end

-- Fits the box to the tracker's width (Edit Mode's) and down to the last thing it draws, so a
-- collapsed tracker or section takes a short box. Blizzard's own background (Edit Mode's
-- Opacity) fills the whole height instead. None while a collapsed tracker shows only its button.
function fitBox()
    local frame = tracker()
    if not (module.enabled and module.db.background) or not frame:IsVisible() or internal.buttonOnly() then
        if box then
            box:Hide()
        end
        return
    end
    box = box or newBox(frame)
    local bounds = {}
    for _, child in ipairs({ frame:GetChildren() }) do
        if child ~= box and child ~= frame.NineSlice and child ~= frame.Selection then
            measure(child, bounds, 5)
        end
    end
    local _, frameBottom, _, frameHeight = frame:GetRect()
    if not (bounds.bottom and frameBottom) then
        box:Hide()
        return
    end
    drawBox(box, frame, frameBottom + frameHeight - bounds.bottom)
end

-- Dim finished objectives -------------------------------------------------------------------------
-- Hiding a finished objective would leave a gap (see Completed quests below), so this only fades
-- its text: an alpha on the line's own font string, which the tracker never sets or reads for
-- layout.
--
-- When: after each update of the two quest sections (QuestObjectiveTracker and
-- CampaignQuestObjectiveTracker), by a hook on each one's own Update. A hook on
-- ObjectiveTrackerFrame.Update misses nearly all of them: the tracker's updates after a quest
-- event go through a closure its OnLoad made of the function itself
-- (ObjectiveTrackerContainerMixin:OnLoad, SetDirtyMethod(GenerateClosure(self.Update, ...))), so
-- they never look up the frame's Update key a hook replaces. Only a direct call (collapsing the
-- tracker, Edit Mode's text size) reaches it. The container calls each section as
-- module:Update(...), which a hook on the section does hear.
--
-- Which: a line of a numbered objective (its objectiveKey, the index DoQuestObjectives gives it)
-- whose objective the quest log calls finished. The line's own state (ObjectiveTrackerAnimLineState,
-- Blizzard_ObjectiveTrackerAnimTemplates.lua on the forever branch) is the fallback: Completing and
-- Completed are a finished objective, Fading one already on its way out.
--
-- Lines are pooled and reused for other objectives, so every line a pass doesn't dim goes back to
-- full, the ones the section has let go of too.

--
-- Color Objectives by Progress rides the same pass. It colors the text of an objective that
-- counts ("3/8 Prowler slain") by how far along it is: Blizzard's own gray until it's started,
-- toward yellow at half, toward green as it nears done. A color changes no size, so the layout
-- is untouched. Two things of Blizzard's to work with (Blizzard_ObjectiveTrackerBlock.lua):
-- SetStringText only sets a color when the line's colorStyle changes, so ours stays until we put
-- the style's color back ourselves, and UpdateHighlight sets every line's color as the mouse
-- enters and leaves the quest's title, so a block is colored again after the mouse leaves it and
-- left white (Blizzard's highlight) while the mouse is on it.

local dimmed = setmetatable({}, { __mode = "k" }) -- font string -> the section whose line we faded
local colored = setmetatable({}, { __mode = "k" }) -- font string -> the section whose line we colored
local seen = {} -- font string -> true: the lines of the pass under way

local function finishedLine(line, objective)
    if objective then
        return ns.IsTrue(objective.finished)
    end
    local states = ObjectiveTrackerAnimLineState
    local state = line.state
    return states ~= nil and state ~= nil and (state == states.Completing or state == states.Completed
        or state == states.Fading)
end

-- Blizzard's color for the line's style, which it won't set again by itself.
local function restoreColor(text)
    local style = text.colorStyle
    if type(style) == "table" and style.r then
        text:SetTextColor(style.r, style.g, style.b)
    end
end

local function undim()
    for text in pairs(dimmed) do
        text:SetAlpha(1)
        dimmed[text] = nil
    end
end

local function uncolor()
    for text in pairs(colored) do
        restoreColor(text)
        colored[text] = nil
    end
end

-- The tracker's own text gray (OBJECTIVE_TRACKER_COLOR.Normal), then Blizzard's yellow and green.
local PROGRESS_START = { r = 0.8, g = 0.8, b = 0.8 }
local PROGRESS_HALF = NORMAL_FONT_COLOR or { r = 1, g = 0.82, b = 0 }
local PROGRESS_DONE = GREEN_FONT_COLOR or { r = 0.1, g = 1, b = 0.1 }

---The color of a counted objective that's under way, or nil for one to leave Blizzard's: not
---started, counting to 1, or with numbers that can't be read.
---@param objective table one of C_QuestLog.GetQuestObjectives
---@return number? r
---@return number? g
---@return number? b
local function progressColor(objective)
    local have, need = objective.numFulfilled, objective.numRequired
    if not (ns.IsNumber(have) and ns.IsNumber(need)) or need <= 1 or have <= 0 then
        return nil
    end
    local part = min(have / need, 1) * 2
    local from, to = PROGRESS_START, PROGRESS_HALF
    if part > 1 then
        from, to, part = PROGRESS_HALF, PROGRESS_DONE, part - 1
    end
    return from.r + (to.r - from.r) * part, from.g + (to.g - from.g) * part, from.b + (to.b - from.b) * part
end

local QUEST_TRACKERS = { "QuestObjectiveTracker", "CampaignQuestObjectiveTracker" }

---Dims and colors the objective lines of one quest, each as its option says, and notes them in
---`seen`.
---@param block table one of a quest section's blocks
---@param section table the section it's in
---@param sample? table the quest's objectives, in place of the quest log's (a preview's)
local function styleBlock(block, section, sample)
    local lines = block.usedLines
    if type(lines) ~= "table" then
        return
    end
    local db = module.db
    local alpha = db.dim and db.dimOpacity / 100 or nil
    -- Blizzard's highlight has the lines while the mouse is on the quest's title.
    local color = db.progress and not block.isHighlighted
    local questID = block.id
    local objectives = sample or type(questID) == "number" and C_QuestLog.GetQuestObjectives
        and C_QuestLog.GetQuestObjectives(questID) or nil
    for _, line in pairs(lines) do
        local text = line.Text
        if text and text.SetAlpha then
            seen[text] = true
            local key = line.objectiveKey
            local objective = objectives and type(key) == "number" and objectives[key] or nil
            if type(objective) ~= "table" then
                objective = nil
            end
            local finished = finishedLine(line, objective)
            if alpha and finished then
                text:SetAlpha(alpha)
                dimmed[text] = section
            elseif dimmed[text] then
                text:SetAlpha(1)
                dimmed[text] = nil
            end
            local r, g, b
            if color and objective and not finished then
                r, g, b = progressColor(objective)
            end
            if r then
                text:SetTextColor(r, g, b)
                colored[text] = section
            elseif colored[text] then
                colored[text] = nil
                if not block.isHighlighted then
                    restoreColor(text)
                end
            end
        end
    end
end

local function clearSeen()
    for text in pairs(seen) do
        seen[text] = nil
    end
end

-- After the mouse leaves a quest's title: Blizzard has just set its lines back to their styles.
local function onBlockLeave(button)
    local block = button:GetParent()
    if module.db.progress and block and type(block.parentModule) == "table" then
        styleBlock(block, block.parentModule)
        clearSeen()
    end
end

---Styles the objective lines of one quest section, and puts back the lines it no longer shows.
---@param section table QuestObjectiveTracker or CampaignQuestObjectiveTracker
local function styleSection(section)
    if not section.EnumerateActiveBlocks then
        return
    end
    local watchLeave = module.db.progress
    section:EnumerateActiveBlocks(function(block)
        styleBlock(block, section)
        if watchLeave then
            module:HookScript(block.HeaderButton, "OnLeave", onBlockLeave)
        end
    end)
    -- A line the section freed keeps our alpha and color until something else uses it.
    for text, owner in pairs(dimmed) do
        if owner == section and not seen[text] then
            text:SetAlpha(1)
            dimmed[text] = nil
        end
    end
    for text, owner in pairs(colored) do
        if owner == section and not seen[text] then
            restoreColor(text)
            colored[text] = nil
        end
    end
    clearSeen()
end

-- Whether any option that styles objective lines is on.
local function stylesLines()
    return module.db.dim or module.db.progress
end

local function styleLines()
    if not module.db.dim and next(dimmed) ~= nil then
        undim()
    end
    if not module.db.progress and next(colored) ~= nil then
        uncolor()
    end
    if not stylesLines() then
        return
    end
    for _, name in ipairs(QUEST_TRACKERS) do
        local section = _G[name]
        if type(section) == "table" then
            styleSection(section)
        end
    end
end

-- The pass after a section's update is the main one, but it isn't always the last word: a burst of
-- quests tracked and untracked (Zone Menu, the sort, a zone's filter) hands pooled lines from one
-- quest to another over several updates, and a line's animation ends between them. So both
-- sections are styled once more on the next frame and again as the tracker settles, and after the
-- quest log or the watch list changes.
local styleSoon = ns.Frames.Coalesce(styleLines, nil, module)
local styleSettled = ns.Frames.Coalesce(styleLines, SETTLE, module)

local function requestStyle()
    styleSoon()
    styleSettled()
end

module:OnWhile(function(db) return db.dim or db.progress end, {
    QUEST_LOG_UPDATE = requestStyle,
    QUEST_WATCH_LIST_CHANGED = requestStyle,
})

-- After a quest section's own update (see above), with the section as `self`.
local function onSectionUpdate(section)
    if stylesLines() then
        styleSection(section)
        requestStyle()
    end
end

-- After a tracker update called directly (collapsing it, Edit Mode's text size), and when the
-- module turns on: style fonts it has started using, and fit the box. At Blizzard's font and
-- outline there's nothing to style, so its text isn't searched. The box is fitted now, so it
-- never trails a frame behind, and once more as the tracker settles, but not next frame as well
-- (as requestFit would), since nothing has moved since. The updates a quest event causes don't
-- come through here (see Dim finished objectives); the frames `measure` watches refit the box then.
local function onUpdate()
    if styled() then
        Profiler.Call(PART_FONTS, findFonts, tracker(), 4)
    end
    styleLines()
    Profiler.Call(PART_FIT, fitBox)
    fitSettled()
end

-- Fading ------------------------------------------------------------------------------------------

local function setFaded(on)
    on = on and module.db.fade
    if on == faded then
        return
    end
    faded = on
    tracker():SetAlpha(on and module.db.fadeOpacity / 100 or 1)
end

-- The followed quest ------------------------------------------------------------------------------
-- Untracking a quest drops it as the quest the map and arrow follow (the super-tracked one):
-- Blizzard's SuperTrackEventMixin clears it on QUEST_WATCH_LIST_CHANGED with tracked false
-- (Blizzard_FrameXMLUtil/Mainline/Blizzard_QuestSuperTracking.lua, forever branch). That event can
-- arrive after RemoveQuestWatch returns, so a check right after the call can miss it. A quest the
-- game had just followed by itself on accepting it (QuestUtil.CheckAutoSuperTrackQuest, which
-- does so only while nothing is followed) then lost the arrow as soon as Sort Quests moved it.
-- So the quest is held for a moment: put back at once if it's gone, and again the frame after the
-- game clears it, while nothing else is followed and the quest is still in the log. Turning it in
-- lets it go, as Blizzard means it to.

local HOLD = 1 -- seconds after our untracking that a clear of the followed quest is undone
local held, heldUntil -- the quest followed when our untracking began, and until when it's held

-- Whether the game follows nothing at all: no quest, map pin, or anything else.
local function followingNothing()
    if C_SuperTrack.IsSuperTrackingAnything then
        return not ns.IsTrueOrSecret(C_SuperTrack.IsSuperTrackingAnything())
    end
    return Quests.Selected() == nil
end

local function restoreHeld()
    if not held then
        return
    end
    if GetTime() > heldUntil or not C_QuestLog.GetLogIndexForQuestID(held) then
        held = nil
        return
    end
    if followingNothing() then
        C_SuperTrack.SetSuperTrackedQuestID(held)
    end
end

local restoreHeldSoon = ns.Frames.Coalesce(restoreHeld, nil, module)

---Call after untracking quests that began while `questID` was followed (Quests.Selected): puts
---it back now if it was dropped, and keeps it for a moment against the game dropping it later.
---@param questID number?
local function keepFollowed(questID)
    if not (questID and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then
        return
    end
    held, heldUntil = questID, GetTime() + HOLD
    restoreHeld()
end
internal.keepFollowed = keepFollowed

local function onSuperTrackingChanged()
    if held and followingNothing() then
        restoreHeldSoon() -- the next frame, after QUEST_TURNED_IN has had its say
    end
end

local function onQuestTurnedIn(_, questID)
    if questID == held then
        held = nil
    end
end

-- Sorting -----------------------------------------------------------------------------------------
-- The tracker lists quests in watch list order (after callings and quests that set their own
-- place) and has no sort of its own, and the comparison is a local in its code. So Sort Quests
-- reorders the watch list: it untracks the quests out of place and tracks them again in level
-- order. These are plain C_QuestLog calls, not the tracker's code; the tracker only marks itself
-- dirty on QUEST_WATCH_LIST_CHANGED and redraws on its own next frame, and since the blocks still
-- exist then, it plays no "quest added" fanfare. Out of combat only, to keep well away from the
-- quest item buttons.
-- On Forever, tracking a quest again puts it at the top of the list, not the end (seen when Lowest
-- First came out highest first), so the first sort checks which end it goes to and learns.
-- A sort waits while a section keeps a block whose quest was just turned in, for its turn-in
-- animation (a cached block, ObjectiveTrackerModuleMixin:AddBlockToCache), and that quest is
-- still on the watch list. Its next layout puts that block back where it last was, just before
-- the block that followed it, and then lays out the quests in watch order. If a reorder moved
-- that next block above the turned-in quest, the tracker reaches the turned-in quest after it and
-- anchors the two blocks to each other: "Cannot anchor to a region dependent on it" in
-- AnchorBlock (issues #54 and #63), and every layout after fails the same way until the block
-- goes. So a sort that still finds one after LEAVING_WAIT is skipped, never forced, and a
-- turned-in quest still on the watch list is untracked (Turned-in quests, below), which leaves
-- the block to the cache alone and makes any order safe, Blizzard's own SortQuestWatches too.

local SORT_DELAY = 0.2 -- seconds; one sort after a burst of quest log events
local LEAVING_WAIT = 3 -- seconds a sort waits at most for those blocks to go (their animation is under one)
local leavingSince -- when a sort first found such a block, while it waits
local sortAfterCombat = false
local sortGaveUp = false -- the client kept neither order, so stop trying until turned on again
local addsToTop = true -- AddQuestWatch puts the quest first rather than last
local addEndKnown = false -- a sort has shown which end it goes to

-- Whether the watch list holds exactly `ids`, in that order.
local function watchesMatch(ids)
    if C_QuestLog.GetNumQuestWatches() ~= #ids then
        return false
    end
    for i = 1, #ids do
        if C_QuestLog.GetQuestIDForQuestWatchIndex(i) ~= ids[i] then
            return false
        end
    end
    return true
end

-- The watch list as questID -> true.
local function watchedQuests()
    local watched = {}
    for i = 1, C_QuestLog.GetNumQuestWatches() do
        local questID = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
        if questID then
            watched[questID] = true
        end
    end
    return watched
end
internal.watchedQuests = watchedQuests

-- Whether a quest section still keeps a leaving block whose quest is on the watch list (see
-- above). Reads Blizzard's own count and flag (Blizzard_ObjectiveTrackerModule.lua,
-- numCachedBlocks and a block's cached), counts any cached block when the blocks can't be walked,
-- and says no when a client has neither.
local function blocksLeaving()
    local watched, found
    local function check(block)
        if block.cached and watched[block.id] then
            found = true
        end
    end
    for _, name in ipairs(QUEST_TRACKERS) do
        local section = _G[name]
        local count = type(section) == "table" and section.numCachedBlocks
        if type(count) == "number" and count > 0 then
            if not section.EnumerateActiveBlocks then
                return true
            end
            watched = watched or watchedQuests()
            section:EnumerateActiveBlocks(check)
            if found then
                return true
            end
        end
    end
    return false
end

local requestSort

-- Whether the watch list is kept in order at all: Sort Quests, or Zone Headers, which keeps each
-- zone's quests together so one header can stand above them.
local function sorting(db)
    return db.sort ~= "off" or db.zoneHeaders and true or false
end

---The group a quest sorts in, from its quest log header: 0 for the zone the character is in (or
---with no grouping at all), the other zones in the quest log's order, and last a quest under none.
---@param headers table<number, string>? each quest's header, nil for no grouping
---@param zoneOrder table<string, number>? each header's place
---@param here string? the zone the character is in, lowercase, for Current Zone First
---@param questID number
---@return number
local function groupOf(headers, zoneOrder, here, questID)
    if not headers then
        return 0
    end
    local header = headers[questID]
    if not header then
        return huge
    elseif header:lower() ~= here then
        return zoneOrder[header] or huge
    end
    return 0
end

---Sorts a list of { id, level, index, group } as Sort Quests' choice says: by group, then by
---level for "low" and "high". Same level keeps the order they were tracked in, and so does a
---zone's quests with Sort Quests off.
---@param sorted table[]
---@param order string the Sort Quests choice
local function sortQuests(sorted, order)
    local highFirst = order == "high"
    local byLevel = order ~= "off"
    sort(sorted, function(a, b)
        if a.group ~= b.group then
            return a.group < b.group
        end
        if byLevel and a.level ~= b.level then
            if highFirst then
                return a.level > b.level
            end
            return a.level < b.level
        end
        return a.index < b.index
    end)
end

local function sortWatches()
    local order = module.db.sort
    local grouped = module.db.zoneHeaders
    if not module.enabled or not sorting(module.db) or sortGaveUp then
        return
    end
    if InCombatLockdown() then
        sortAfterCombat = true
        leavingSince = nil
        return
    end
    if blocksLeaving() then
        local now = GetTime()
        leavingSince = leavingSince or now
        if now - leavingSince < LEAVING_WAIT then
            requestSort()
        else
            leavingSince = nil -- skipped; the next quest log or watch list change sorts again
        end
        return
    end
    leavingSince = nil
    -- Current Zone First: each quest's zone is its quest log header, as Current Zone Only reads
    -- it. The zone you're in is group 0, the rest follow in the quest log's order, and a quest
    -- under no header (or a collapsed one) goes last. Zone Headers groups the same way, the zones
    -- in the quest log's order, with the zone you're in first only under Current Zone First.
    local headers, zoneOrder, here
    if order == "zone" or grouped then
        headers, zoneOrder = Quests.LogHeaders()
    end
    if order == "zone" then
        here = GetRealZoneText()
        here = type(here) == "string" and here:lower() or nil
    end
    local watched = {}
    for i = 1, C_QuestLog.GetNumQuestWatches() do
        local questID = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
        local level = Quests.Level(questID)
        if not level then
            return -- the quest log isn't ready; its next update sorts again
        end
        watched[i] = { id = questID, level = level, index = i,
            group = groupOf(headers, zoneOrder, here, questID) }
    end
    local sorted = {}
    for i, quest in ipairs(watched) do
        sorted[i] = quest
    end
    sortQuests(sorted, order)
    -- The quests already in place at the end they're added at stay; the rest are tracked again.
    -- Adding to the top, they go in from the last out of place to the first.
    local from, to, step
    if addsToTop then
        for i = #sorted, 1, -1 do
            if sorted[i] ~= watched[i] then
                from, to, step = i, 1, -1
                break
            end
        end
    else
        for i = 1, #sorted do
            if sorted[i] ~= watched[i] then
                from, to, step = i, #sorted, 1
                break
            end
        end
    end
    if not from then
        return
    end
    local ids = {}
    for i, quest in ipairs(sorted) do
        ids[i] = quest.id
    end
    -- Untracking a quest can drop it as the quest the map and arrow follow, so keep that one.
    local super = ns.Quests.Selected()
    for i = from, to, step do
        C_QuestLog.RemoveQuestWatch(ids[i])
    end
    for i = from, to, step do
        C_QuestLog.AddQuestWatch(ids[i])
    end
    keepFollowed(super)
    -- Check the order once the client has it. Wrong the first time means quests go to the other
    -- end, so sort again that way; wrong after that, and this client keeps its own order.
    C_Timer.After(0, function()
        if watchesMatch(ids) then
            addEndKnown = true
        elseif not addEndKnown then
            addEndKnown = true
            addsToTop = not addsToTop
            requestSort()
        else
            sortGaveUp = true
        end
    end)
end

requestSort = ns.Frames.Coalesce(function() Profiler.Call(PART_SORT, sortWatches) end, SORT_DELAY)

local function onCombatEnd()
    if sortAfterCombat then
        sortAfterCombat = false
        requestSort()
    end
end

-- Listens for new quests and tracking only while Sort Quests or Zone Headers is on. A new zone
-- matters to Current Zone First, and Blizzard's tracker reorders the watch list itself then
-- (ObjectiveTrackerFrameMixin:OnEvent, C_QuestLog.SortQuestWatches).
module:OnWhile(sorting, {
    QUEST_WATCH_LIST_CHANGED = requestSort,
    QUEST_LOG_UPDATE = requestSort,
    ZONE_CHANGED_NEW_AREA = requestSort,
    PLAYER_REGEN_ENABLED = onCombatEnd,
})

local function setSorting(on)
    if on then
        sortGaveUp = false
        requestSort()
    else
        sortAfterCombat = false
    end
end

-- Turned-in quests --------------------------------------------------------------------------------
-- On Forever a turned-in quest stays on the watch list for a while after QUEST_TURNED_IN: the
-- tracker still asked for its block by quest ID while the block played its turn-in animation
-- (issue #63's error). Then any reorder of the watch list while the block leaves anchors two
-- blocks to each other (see Sorting above), whoever reorders: Sort Quests, or the game's own
-- C_QuestLog.SortQuestWatches on a new zone or map. So the frame after a turn-in, a quest still
-- on the watch list is untracked. Its block is cached by then (Blizzard's QUEST_TURNED_IN handler
-- runs in the same event), so it still shows leaving, laid out from the cache alone, which no
-- order can break; and if a layout already broke, the next one, which the untracking causes,
-- works again. Untracking it changes nothing else: the quest is done, and the game has already
-- stopped following it (SuperTrackEventMixin:OnQuestTurnedIn). Out of combat only, like the rest
-- of the watch list's changes here; nothing of ours reorders in combat either.

local TURNED_IN_HOLD = 10 -- seconds a turned-in quest is looked for on the watch list at most
local turnedIn = {} -- questID -> when it was turned in, until it's off the watch list

local function untrackTurnedIn()
    if next(turnedIn) == nil or InCombatLockdown() then
        return -- in combat, PLAYER_REGEN_ENABLED tries again
    end
    local now = GetTime()
    local watched = watchedQuests()
    for questID, at in pairs(turnedIn) do
        if not watched[questID] or now - at > TURNED_IN_HOLD then
            turnedIn[questID] = nil
        else
            C_QuestLog.RemoveQuestWatch(questID) -- kept, so the next change checks it went
        end
    end
end

local untrackTurnedInSoon = ns.Frames.Coalesce(untrackTurnedIn, nil, module)

local function onTurnedIn(_, questID)
    if type(questID) == "number" then
        turnedIn[questID] = GetTime()
        untrackTurnedInSoon()
    end
end

-- A repeatable quest taken again right away is a new quest to track, not the one turned in.
local function onAccepted(_, questID)
    if type(questID) == "number" then
        turnedIn[questID] = nil
    end
end

-- A quest log or watch list change while a turned-in quest is still held looks again, in case it
-- was still on the watch list after the first try.
local function onTurnedInChange()
    if next(turnedIn) ~= nil then
        untrackTurnedInSoon()
    end
end

-- Current zone ------------------------------------------------------------------------------------
-- Current Zone Only works on the watch list too: it untracks the tracked quests of other zones and
-- tracks them again once you're there, remembering which it untracked (per character, so a reload
-- or logout keeps them). A quest's zone is its quest log header, as the log groups them. A header
-- that names no map or instance (a class, a profession, a holiday) goes by the zone of the quest's
-- objective on the map instead, and shows when the map doesn't know it. The quest the map and
-- arrow follow always shows. It filters once each time you arrive in a zone, so a quest tracked
-- by hand stays until you leave. Out of combat only, like sorting; Sort Quests then sorts
-- what's left as the watch list changes.

local AZEROTH = ns.WorldMap.AZEROTH -- Forever's Azeroth map, over every zone and instance
local mapNames -- lowercase name -> true for every map under Azeroth, made when first needed
local filteredZone -- the zone the watch list was last filtered for
local zoneAfterCombat = false

-- The quests Current Zone Only untracked on this character (saved per character), or nil when it
-- untracked none, unless `create` asks for the table anyway.
local function hiddenQuests(create)
    local hidden = module.db.hidden
    if next(hidden) == nil and not create then
        return nil
    end
    return hidden
end

---Whether a quest log header names a place: a map under Azeroth, or a dungeon or raid.
---@param header string
---@return boolean
local function isPlace(header)
    if not mapNames then
        mapNames = {}
        if C_Map and C_Map.GetMapChildrenInfo then
            for _, info in ipairs(C_Map.GetMapChildrenInfo(AZEROTH, nil, true) or {}) do
                if type(info.name) == "string" then
                    mapNames[info.name:lower()] = true
                end
            end
        end
    end
    -- Without the map list, every header counts as a place rather than none.
    return next(mapNames) == nil or mapNames[header:lower()] or ns.Instances.ByName(header) ~= nil
end

local ZONE_MAP = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3

---The zone a map is in: the map itself, or the zone over a dungeon, building, or cave in it. Nil
---for a continent or the world, or no map (GetQuestUiMapID gives 0 when it doesn't know).
---@param mapID number?
---@return number?
local function zoneMap(mapID)
    local info = mapID and mapID ~= 0 and C_Map.GetMapInfo(mapID)
    while info and info.mapType and info.mapType > ZONE_MAP do
        local parent = info.parentMapID and info.parentMapID ~= 0 and C_Map.GetMapInfo(info.parentMapID)
        if not (parent and parent.mapType and parent.mapType >= ZONE_MAP) then
            return info.mapID -- a dungeon right under a continent counts as its own zone
        end
        info = parent
    end
    return info and info.mapType == ZONE_MAP and info.mapID or nil
end

-- Whether a quest in the log is ready to turn in.
local function questComplete(questID)
    return C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) and true or false
end

-- Drops every quest that's tracked again from the hidden list: one the player tracks again by hand
-- is theirs to keep, and one filterZone tracked again in its zone is no longer hidden.
local function onWatchListChanged()
    local hidden = hiddenQuests()
    if not hidden then
        return
    end
    local watched = watchedQuests()
    for questID in pairs(hidden) do
        if watched[questID] then
            hidden[questID] = nil
        end
    end
end

local function filterZone()
    if not (module.enabled and module.db.zone) then
        return
    end
    local zone = GetRealZoneText()
    if type(zone) ~= "string" or zone == "" or zone == filteredZone then
        return
    end
    if InCombatLockdown() then
        zoneAfterCombat = true
        return
    end
    if (C_QuestLog.GetNumQuestLogEntries()) == 0 then
        return -- the quest log isn't ready (or is empty); its next update filters
    end
    filteredZone = zone
    zone = zone:lower()
    local headers = Quests.LogHeaders()
    local super = ns.Quests.Selected()
    -- A quest not under any header (or under a collapsed one) shows, rather than going unseen.
    local here = C_Map and C_Map.GetBestMapForUnit and zoneMap(C_Map.GetBestMapForUnit("player"))
    local function belongs(questID)
        local header = headers[questID]
        if questID == super or not header or header:lower() == zone then
            return true
        end
        -- Where its objective is, when the map knows.
        local there = here and GetQuestUiMapID and zoneMap(GetQuestUiMapID(questID, true))
        if isPlace(header) then
            -- A dungeon's quest sits under the zone that gave it, but belongs inside the dungeon.
            if there and there == here then
                return true
            end
            return C_QuestLog.IsOnMap and (C_QuestLog.IsOnMap(questID)) and true or false
        end
        -- A class or profession quest goes by where its objective is.
        return not there or there == here
    end
    -- Untrack first, so the quests tracked again here have room under the watch limit.
    local leaving = {}
    for questID in pairs(watchedQuests()) do
        if not belongs(questID) then
            leaving[#leaving + 1] = questID
        end
    end
    local hidden = hiddenQuests(#leaving > 0)
    for _, questID in ipairs(leaving) do
        C_QuestLog.RemoveQuestWatch(questID)
        hidden[questID] = true
    end
    if not hidden then
        return
    end
    local holdDone = module.db.completed
    for questID in pairs(hidden) do
        if not C_QuestLog.GetLogIndexForQuestID(questID) then
            hidden[questID] = nil -- turned in or abandoned
        elseif holdDone and questComplete(questID) then
            -- Left hidden: Hide Completed Quests takes it over at its next pass.
        elseif belongs(questID) then
            C_QuestLog.AddQuestWatch(questID)
        end
    end
    -- One the watch limit kept out stays hidden, to try again in the next zone.
    onWatchListChanged()
end

local function onZoneCombatEnd()
    if zoneAfterCombat then
        zoneAfterCombat = false
        filterZone()
    end
end

-- Tracks every quest Current Zone Only untracked on this character again.
local function restoreHidden()
    ns.AfterCombat(function()
        local hidden = hiddenQuests()
        if not hidden then
            return
        end
        for questID in pairs(hidden) do
            C_QuestLog.AddQuestWatch(questID)
        end
        module.db.hidden = {}
    end)
end

module:OnWhile("zone", {
    ZONE_CHANGED_NEW_AREA = filterZone,
    PLAYER_ENTERING_WORLD = filterZone,
    -- Only acts on a new zone, so this just catches the quest log becoming ready.
    QUEST_LOG_UPDATE = filterZone,
    QUEST_WATCH_LIST_CHANGED = onWatchListChanged,
    PLAYER_REGEN_ENABLED = onZoneCombatEnd,
})

local function setZoneFilter(on)
    filteredZone = nil
    zoneAfterCombat = false
    if on then
        filterZone()
    else
        restoreHidden()
    end
end

-- Completed quests --------------------------------------------------------------------------------
-- Hide Completed Quests untracks a tracked quest once it's ready to turn in, and remembers it per
-- character, as Current Zone Only does. The two never track again a quest the other still hides:
-- a quest Current Zone Only hid that is completed moves to this list, and one this list gives back
-- while Current Zone Only is on goes to that list, for it to place. A quest the player tracks
-- again by hand is theirs to keep. Out of combat only. The quest the map and arrow follow keeps
-- being followed after it leaves the tracker.
-- Hiding a quest's finished objectives instead isn't offered: the tracker's block adds up its own
-- height line by line as it lays out (Blizzard_ObjectiveTrackerBlock.lua, AddObjective), so a
-- line can only leave without a gap by changing that sum, a field of Blizzard's that the
-- tracker's layout of the quest item buttons reads. Dim Finished Objectives fades them instead.

local DONE_DELAY = 0.5 -- seconds; one pass after a burst of quest log events
local doneAfterCombat = false

-- Gives back a quest Hide Completed Quests untracked: to Current Zone Only when `toZone`, else
-- tracked again. Returns whether it went to Current Zone Only, which then has to filter again.
local function giveBack(questID, toZone)
    if toZone then
        module.db.hidden[questID] = true
        return true
    end
    C_QuestLog.AddQuestWatch(questID)
    return false
end

local function refilterZone()
    filteredZone = nil
    filterZone()
end

local function hideCompleted()
    if not (module.enabled and module.db.completed) then
        return
    end
    if InCombatLockdown() then
        doneAfterCombat = true
        return
    end
    if (C_QuestLog.GetNumQuestLogEntries()) == 0 or not C_QuestLog.IsComplete then
        return -- the quest log isn't ready (or is empty); its next update looks again
    end
    local done, hidden = module.db.done, module.db.hidden
    local toZone = module.db.zone and true or false
    local refilter = false
    for questID, untracked in pairs(done) do
        if not C_QuestLog.GetLogIndexForQuestID(questID) then
            done[questID] = nil -- turned in or abandoned
        elseif not questComplete(questID) then
            done[questID] = nil -- some objectives can be undone, like an item sold
            if untracked and giveBack(questID, toZone) then
                refilter = true
            end
        end
    end
    for questID in pairs(hidden) do
        if questComplete(questID) then
            hidden[questID] = nil
            if done[questID] == nil then
                done[questID] = true
            end
        end
    end
    -- One already on the list (or kept by hand) and tracked stays.
    local super = ns.Quests.Selected()
    local removed = false
    for questID in pairs(watchedQuests()) do
        if done[questID] == nil and questComplete(questID) then
            C_QuestLog.RemoveQuestWatch(questID)
            done[questID] = true
            removed = true
        end
    end
    if removed then
        keepFollowed(super)
    end
    if refilter then
        refilterZone()
    end
end

local requestDone = ns.Frames.Coalesce(hideCompleted, DONE_DELAY, module)

-- A quest on the list that's tracked again was tracked by hand: this list never tracks one, and
-- Current Zone Only never gets one back while it's on the list.
local function onDoneWatchListChanged()
    local done = module.db.done
    if next(done) ~= nil then
        local watched = watchedQuests()
        for questID, untracked in pairs(done) do
            if untracked and watched[questID] then
                done[questID] = false
            end
        end
    end
    requestDone()
end

local function onDoneCombatEnd()
    if doneAfterCombat then
        doneAfterCombat = false
        requestDone()
    end
end

-- Gives back every quest Hide Completed Quests untracked on this character: to Current Zone Only
-- when `toZone`, else tracked again.
local function restoreDone(toZone)
    ns.AfterCombat(function()
        local done = module.db.done
        if next(done) == nil then
            return
        end
        module.db.done = {}
        local refilter = false
        for questID, untracked in pairs(done) do
            if untracked and giveBack(questID, toZone) then
                refilter = true
            end
        end
        if refilter then
            refilterZone()
        end
    end)
end

module:OnWhile("completed", {
    QUEST_LOG_UPDATE = requestDone,
    QUEST_WATCH_LIST_CHANGED = onDoneWatchListChanged,
    PLAYER_REGEN_ENABLED = onDoneCombatEnd,
})

local function setDoneFilter(on)
    doneAfterCombat = false
    if on then
        requestDone()
    else
        restoreDone(module.db.zone and true or false)
    end
end

-- At login ----------------------------------------------------------------------------------------
-- The tracker starts every session expanded and keeps no setting for it (the container's
-- `isCollapsed` is a plain field, false as it loads, and no CVar or saved variable holds it), so
-- the only way to start collapsed is its own SetCollapsed, as its header button calls and as other
-- addons do (Quest Log Collapse, MinimizeAllObjectives). That runs one tracker update as addon
-- code, the thing the rest of this file avoids, so it's off by default, runs only at login and
-- after a reload (not on other loading screens), and waits out combat. Idea from afrayedknot1337
-- on CurseForge; As You Left It from a player on Discord, who collapses it while a leveling guide
-- addon shows the way.
-- As You Left It saves what the player's own clicks on the collapse button leave it at, heard on
-- the button's OnClick (which the controller's Minimize also clicks). Everything else that opens
-- or closes the tracker goes through SetCollapsed without a click (a scenario's ForceExpand, this
-- module at login, another addon), so none of it is saved.

---Whether the tracker should start collapsed, by At Login.
---@return boolean
local function startCollapsed()
    local db = module.db
    if db.login == "collapse" then
        return true
    end
    return db.login == "remember" and db.state.collapsed == true
end

local function collapseAtLogin(_, isLogin, isReload)
    -- Not with the controller interface on: the tracker's update also steers the controller's
    -- cursor then (Blizzard_ObjectiveTracker.lua), which refuses a call from addon code.
    if not (isLogin or isReload) or ns.Gamepad.On() or not startCollapsed() then
        return
    end
    ns.AfterCombat(function()
        local frame = tracker()
        if module.enabled and startCollapsed() and frame.SetCollapsed and frame.IsCollapsed
            and not frame:IsCollapsed() then
            frame:SetCollapsed(true)
        end
    end)
end

module:OnWhile(function(db) return db.login ~= "off" end, { PLAYER_ENTERING_WORLD = collapseAtLogin })

-- The container's collapse button, or nil on a client whose tracker isn't built this way.
local function minimizeButton()
    local header = tracker().Header
    local button = type(header) == "table" and header.MinimizeButton
    return type(button) == "table" and button.HookScript and button or nil
end

-- Saves where the player's click left the tracker, on this character.
local function onMinimizeClick()
    local frame = tracker()
    if module.db.login == "remember" and frame.IsCollapsed then
        module.db.state.collapsed = frame:IsCollapsed() and true or nil
    end
end

-- Listens for the button's clicks once As You Left It is first chosen. With `chosen` (the player
-- just picked it) it also saves the state the tracker is in now, so choosing it keeps the tracker
-- as it is. Never as the module turns on at login: the tracker always starts the session expanded,
-- and saving that would forget the collapse At Login is about to put back.
---@param chosen boolean?
local function setRemember(chosen)
    local button = minimizeButton()
    if module.db.login ~= "remember" or not button then
        return
    end
    module:HookScript(button, "OnClick", onMinimizeClick)
    if chosen then
        onMinimizeClick()
    end
end

-- Only the button when collapsed --------------------------------------------------------------------
-- The collapsed container's header is the "All Objectives" title (Header.Text), the bar behind it
-- (Header.Background, the atlas ui-questtracker-primary-objective-header), and the expand button
-- with its own frame (Header.MinimizeButton) (ObjectiveTrackerContainerHeaderTemplate on the
-- forever branch). This fades the first two to nothing while it's collapsed, through the regions'
-- own SetAlpha, and puts them back at full when it opens; neither is shown, hidden, or moved, and
-- Blizzard sets no alpha of its own on them. The button stays as it is. The sections, and with them
-- the Quests header's buttons of Header.lua, are hidden by the tracker itself while it's collapsed
-- (ObjectiveTrackerModuleMixin:EndLayout). Every collapse and expand, by a click or not, goes
-- through the container's SetCollapsed, hooked once the option is first on. Not with the controller
-- interface on, which hides that button (InitializeGamepad).

local faint = setmetatable({}, { __mode = "k" }) -- header region -> true while we hold it at 0
local buttonOnly = false -- what updateButtonOnly last did: only the button shows

---Whether only the button shows now.
---@return boolean
function internal.buttonOnly()
    return buttonOnly
end

local function updateButtonOnly()
    local frame = tracker()
    local header = frame.Header
    local on = module.enabled and module.db.buttonOnly and not ns.Gamepad.On() and frame.IsCollapsed
        and frame:IsCollapsed() and type(header) == "table" or false
    buttonOnly = on and true or false
    if type(header) ~= "table" then
        return
    end
    for _, region in ipairs({ header.Text, header.Background }) do
        if type(region) == "table" and region.SetAlpha then
            if buttonOnly then
                faint[region] = true
                region:SetAlpha(0)
            elseif faint[region] then
                faint[region] = nil
                region:SetAlpha(1)
            end
        end
    end
    requestFit()
end

local function setButtonOnly()
    local frame = tracker()
    if module.enabled and module.db.buttonOnly and frame.SetCollapsed then
        module:Hook(frame, "SetCollapsed", updateButtonOnly)
    end
    updateButtonOnly()
end

-- Quest tooltip -----------------------------------------------------------------------------------
-- Quest Tooltip on Mouseover shows the quest's own tooltip (its link's: the title, what it asks,
-- and what's done) while the mouse is on its title in the tracker. Blizzard shows one there only
-- in a group (the party's progress, QuestObjectiveTrackerMixin:OnBlockHeaderEnter), and that one
-- stays. Either way it says the mouse came with EventRegistry's "OnQuestBlockHeader.OnEnter",
-- the last thing its handler does, which is what this hears; its OnBlockHeaderLeave hides
-- GameTooltip for us too.

local TOOLTIP_GAP = 30 -- pixels left of the title, clear of the quest's map button
local tooltipHeard = false -- the callback is registered; it can't be taken back per module

local function onBlockEnter(_, block, questID, inGroup)
    if not (module.enabled and module.db.tooltip) or inGroup or type(block) ~= "table" then
        return
    end
    local link = type(questID) == "number" and GetQuestLink and GetQuestLink(questID)
    if not ns.IsText(link, true) then
        return
    end
    GameTooltip:SetOwner(block, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("TOPRIGHT", block, "TOPLEFT", -TOOLTIP_GAP, 0)
    GameTooltip:SetHyperlink(link)
    GameTooltip:Show()
end

local function setTooltip()
    if module.db.tooltip and not tooltipHeard and EventRegistry and EventRegistry.RegisterCallback then
        tooltipHeard = true
        EventRegistry:RegisterCallback("OnQuestBlockHeader.OnEnter", onBlockEnter, module)
    end
end

-- Preview -----------------------------------------------------------------------------------------
-- The sample tracker on the Settings page (Lib/Previews.lua's questtracker stage) is shaped as
-- Blizzard's Quests section, so what draws on the real one draws on it: the box, the objective
-- lines' dimming and colors, the zone headers (ZoneHeaders.lua), and the quest count (Header.lua).
-- Which quests it lists, and in what order, is worked out here from the sample's quests with the
-- sort's own comparison, since the real ones are tracked and untracked on the watch list. Its
-- texts are in the tracker's own font objects, which are ours while the module is on.

local sampleBoxes = setmetatable({}, { __mode = "k" }) -- a sample section -> its box

module.preview = {
    stage = "questtracker",
    paint = function(stage, on)
        local section, db = stage.section, module.db
        if on then
            -- Current Zone Only and Hide Completed Quests untrack theirs, and the rest are sorted.
            local grouped = db.sort == "zone" or db.zoneHeaders
            local here = db.sort == "zone" and stage.here:lower() or nil
            local list = {}
            for index, block in ipairs(stage.blocks) do
                local sample = block.sample
                if not (db.zone and sample.zone ~= stage.here) and not (db.completed and sample.complete) then
                    list[#list + 1] = { id = block.id, level = sample.level, index = index, block = block,
                        group = groupOf(grouped and stage.headers or nil, stage.zoneOrder, here, block.id) }
                end
            end
            if sorting(db) then
                sortQuests(list, db.sort)
            end
            local blocks = {}
            for index, quest in ipairs(list) do
                blocks[index] = quest.block
            end
            stage.Arrange(blocks)
        else
            -- Shown without us while the module is on: each text in the font its object had.
            for _, text in ipairs(stage.texts) do
                local saved = original[_G[text.font]]
                if saved then
                    local _, size = text:GetFont()
                    text:SetFont(saved[1], size or saved[2], saved[3])
                end
            end
        end
        internal.previewZoneHeaders(section, stage.headers, on, function()
            ns.Previews.Paint(stage.name)
        end)
        internal.previewHeader(section.Header, on)
        if on and stylesLines() then
            for _, block in ipairs(stage.blocks) do
                styleBlock(block, section, block.sample.objectives)
            end
            clearSeen()
        end
        local sampleBox = sampleBoxes[section]
        if on and db.background then
            if not sampleBox then
                sampleBox = newBox(section)
                sampleBoxes[section] = sampleBox
            end
            drawBox(sampleBox, section, section:GetHeight())
        elseif sampleBox then
            sampleBox:Hide()
        end
        -- Fade in Combat, while the stage's In Combat is ticked.
        if on and db.fade and stage.situation.combat then
            section:SetAlpha(db.fadeOpacity / 100)
        end
    end,
}

-- Module ------------------------------------------------------------------------------------------

function module:IsAvailable()
    return ObjectiveTrackerFrame ~= nil
end

local updateLater = ns.Frames.Coalesce(onUpdate, nil, module)

function module:OnEnable()
    local frame = tracker()
    if styled() then
        applyFonts() -- at Blizzard's font and outline its fonts are left alone
    end
    -- Edit Mode's Text Size, set as a layout is applied (after this, at a first login), points the
    -- line and header fonts at another size's font, which takes ours off them.
    self:Hook(_G.ObjectiveTrackerManager, "SetTextSize", function()
        if styled() then
            applyFonts()
        end
    end)
    if frame.Update then
        self:Hook(frame, "Update", onUpdate)
    else
        -- Mainline's tracker has Update; this covers a client where it doesn't.
        self:On("QUEST_LOG_UPDATE", updateLater)
        self:On("QUEST_WATCH_LIST_CHANGED", updateLater)
    end
    for _, name in ipairs(QUEST_TRACKERS) do
        self:Hook(_G[name], "Update", onSectionUpdate)
    end
    -- The header's collapse and Edit Mode's height change what shows without always updating.
    self:HookScript(frame, "OnSizeChanged", requestFit)
    self:HookScript(frame, "OnShow", requestFit)
    self:On("PLAYER_REGEN_DISABLED", function() setFaded(true) end)
    self:On("PLAYER_REGEN_ENABLED", function() setFaded(false) end)
    self:On("SUPER_TRACKING_CHANGED", onSuperTrackingChanged)
    self:On("QUEST_TURNED_IN", onQuestTurnedIn)
    self:On("QUEST_TURNED_IN", onTurnedIn)
    self:On("QUEST_ACCEPTED", onAccepted)
    self:On("QUEST_LOG_UPDATE", onTurnedInChange)
    self:On("QUEST_WATCH_LIST_CHANGED", onTurnedInChange)
    self:On("PLAYER_REGEN_ENABLED", onTurnedInChange)
    setFaded(InCombatLockdown())
    setSorting(sorting(self.db))
    setZoneFilter(self.db.zone)
    setDoneFilter(self.db.completed)
    internal.updateHeader()
    internal.updateZoneHeaders()
    setTooltip()
    setRemember()
    setButtonOnly()
    onUpdate()
end

function module:OnDisable()
    internal.updateHeader()
    internal.updateZoneHeaders()
    updateButtonOnly()
    wipe(turnedIn)
    restoreFonts()
    undim()
    uncolor()
    restoreHidden()
    restoreDone(false)
    if box then
        box:Hide()
    end
    if faded then
        faded = false
        tracker():SetAlpha(1)
    end
end

function module:OnOptionChanged(key)
    if not self.enabled then
        return
    end
    if key == "count" or key == "zones" or key == "npcNames" or key == "interactKey"
        or key == "waypointStyle" or key == "npcNamesSwap" or key == "interactKeySwap"
        or key == "waypointStyleSwap" then
        internal.updateHeader()
    elseif key == "tooltip" then
        setTooltip()
    elseif key == "login" then
        setRemember(true)
    elseif key == "buttonOnly" then
        setButtonOnly()
    elseif key == "font" or key == "outline" or key == "smooth" then
        if styled() then
            applyFonts()
        else
            restoreFonts()
        end
        fitBox()
        internal.updateZoneHeaders() -- drawn in the same font
    elseif key == "fade" then
        setFaded(InCombatLockdown())
    elseif key == "fadeOpacity" then
        if faded then
            tracker():SetAlpha(self.db.fadeOpacity / 100)
        end
    elseif key == "sort" then
        setSorting(sorting(self.db))
    elseif key == "zoneHeaders" then
        setSorting(sorting(self.db))
        internal.updateZoneHeaders()
    elseif key:find("^zone%u") then -- the headers' look
        internal.updateZoneHeaders()
    elseif key == "zone" then
        setZoneFilter(self.db.zone)
    elseif key == "completed" then
        setDoneFilter(self.db.completed)
    elseif key == "dim" or key == "dimOpacity" or key == "progress" then
        styleLines()
    else
        fitBox()
    end
end

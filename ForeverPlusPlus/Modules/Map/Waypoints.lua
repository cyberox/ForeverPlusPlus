-- Waypoints: /way puts Blizzard's own map pin (the user waypoint) on a spot and tracks it, so the
-- game draws its pin and its marker in the world; a command another addon already has (TomTom's
-- /way) is left to that addon (Lib/Slash). The Arrow option adds a small arrow on screen that
-- turns toward the waypoint as you turn, with the distance under it, for the pin set by /way or
-- by clicking the map, or with Follow Selected Quest, for the quest selected on the map, or with
-- Point to Corpse, for the player's corpse while they're a ghost. It reads only the player's own
-- position and facing, never another unit's. Clear Pin on Arrival takes the pin away once the
-- player is within its distance (5 to 100 yards, 10 by default), where the arrow and the marker
-- go too. Time to Arrive adds the time left after the distance,
-- from how fast the distance is closing (Lib/Arrival). Text after /way's coordinates is the pin's
-- note, shown under the arrow, and /way share puts the pin's link in the chat box.
-- Show As Marker in the World swaps the arrow for a marker over the spot itself, where the game
-- puts its own navigation marker (C_Navigation), sized by Marker Size, with the same lines under
-- it; it follows what the game tracks, and the game's own marker is made see-through meanwhile.
-- Show As Arrow and Marker shows the two together: the arrow as it always shows, with the lines,
-- and the marker over the spot while it's on what the arrow points to.
-- Right Click to Dismiss (off by default): a right click on the arrow dismisses it, and the marker
-- with it, for Dismiss For's minutes, as a right click on Smart Buff's button hides its buff: never
-- saved, and a new map pin brings them back at once, since that's where the player means to go
-- now. Its tooltip, which says so, has a checkbox of its own. Off, the arrow takes no mouse.
-- Hide Waypoints, a click on Quest Tracker's Waypoint Style Button or its own key, hides the
-- arrow and the marker until it's clicked again, for while another addon leads the way (a
-- leveling guide's arrow): saved per character, as Quick Post's hidden items are, so it lasts
-- through a reload, and nothing but that click or key ends it. It wins over the dismissal, and
-- ending it ends a dismissal too, so the arrow shows at once.
local _, ns = ...

local tonumber, format, floor, min, huge = tonumber, string.format, math.floor, math.min, math.huge
local sqrt, atan2, ipairs, type = math.sqrt, math.atan2, ipairs, type
local tconcat = table.concat
local CreateFrame, UIParent, WorldFrame, C_Map, C_QuestLog = CreateFrame, UIParent, WorldFrame, C_Map, C_QuestLog
local GetPlayerFacing, GetTime, UnitIsGhost = GetPlayerFacing, GetTime, UnitIsGhost
local C_Timer, C_Navigation, C_SuperTrack = C_Timer, C_Navigation, C_SuperTrack

local L = ns.L
local WorldMap = ns.WorldMap

local module = ns.NewModule("Waypoints", L.WAYPOINTS_DESC, {
    enabled = true,
    way = true,
    arrow = true,
    quest = true,
    questName = true,
    corpse = true,
    clearOnArrival = true,
    arriveYards = 10, -- Clear Pin on Arrival's distance: closer than this the pin is reached
    eta = false,
    style = "arrow", -- "arrow" on screen, a marker "world" over the spot, or "both"
    markerScale = 100, -- percent, the marker in the world's
    scale = 100, -- percent
    x = 0, -- the arrow's offset from the center of the screen
    y = 296, -- near the top, under the Compass Bar's spot
    dismiss = false, -- a right click on the arrow hides it for a while
    dismissFor = 5, -- minutes, or DISMISS_RELOAD for the rest of the session
    dismissTooltip = true, -- pointing at the arrow says what a right click does
    hideGame = true, -- while ours are hidden, the game's own marker too
    outline = "global", -- the distance and note's: ns.Fonts.GLOBAL, Text Style's, else their own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    hidden = {}, -- `on` while Hide Waypoints hides the arrow and the marker
})

local DISMISS_RELOAD = 31 -- Dismiss For's last step: hidden until the reload, not for 31 minutes
module.perCharacter = { hidden = true }
module.title = L.WAYPOINTS_TITLE
module.presets = { developer = { options = { eta = true } } } -- Time to Arrive
module.group = "map"
module.added = "0.8.0"

-- 0.8.x saved every default as if the player chose it, so an arrow at (0, 530) is 0.8.4's
-- default, not a place the player picked: let it take today's.
ns.Migrate(1, function(db)
    local saved = db.modules and db.modules.Waypoints
    if saved and saved.y == 530 and (saved.x or 0) == 0 then
        saved.y = nil
    end
end)

-- Whether this client has the game's navigation marker to put ours where it goes.
local function canMarker()
    return C_Navigation and C_Navigation.GetFrame and C_Navigation.GetDistance
        and C_Navigation.WasClampedToScreen and C_Navigation.HasValidScreenPosition and true or false
end

-- Whether the arrow is on and shown as the marker in the world, in the arrow's place.
local function worldStyle()
    return module.db.arrow and module.db.style == "world" and canMarker()
end

-- Whether the arrow is on and shown as the arrow and the marker together.
local function bothStyle()
    return module.db.arrow and module.db.style == "both" and canMarker()
end

-- Whether the marker in the world is in use, alone or with the arrow.
local function markerStyle()
    return worldStyle() or bothStyle()
end

-- Whether Hide Waypoints (the Waypoint Style Button's click) hides the arrow and the
-- marker. False until the settings load at login, since Quest Tracker's button may ask first.
local function isHidden()
    local hidden = module.db and module.db.hidden
    return type(hidden) == "table" and hidden.on == true
end

-- Show As in order, for the quick toggle's click to go through them.
local STYLES = { "arrow", "world", "both" }

module.options = ns.Options({
    { key = "way", name = L.WAYPOINTS_WAY, description = L.WAYPOINTS_WAY_DESC },
    { key = "arrow", name = L.WAYPOINTS_ARROW, description = L.WAYPOINTS_ARROW_DESC },
    -- Whether the way is shown by the arrow, a marker in the world, or both, and the marker's size.
    { key = "style", name = L.WAYPOINTS_STYLE, description = L.WAYPOINTS_STYLE_DESC,
        requires = "arrow", section = L.WAYPOINTS_SECTION_MARKER, added = "1.10.0", available = canMarker,
        needs = L.SETTINGS_NEEDS_CLIENT,
        choices = {
            { "arrow", L.WAYPOINTS_STYLE_ARROW },
            { "world", L.WAYPOINTS_STYLE_WORLD },
            { "both", L.WAYPOINTS_STYLE_BOTH },
        } },
    ns.Frames.ScaleOption("markerScale", {
        name = L.WAYPOINTS_MARKER_SIZE, description = L.WAYPOINTS_MARKER_SIZE_DESC, requires = "arrow",
        section = L.WAYPOINTS_SECTION_MARKER, added = "1.10.0",
        shown = function(db) return db.style ~= "arrow" end }),
    -- These steer the arrow, which also shows in the marker's place where the game gives no spot.
    { key = "quest", name = L.WAYPOINTS_QUEST, description = L.WAYPOINTS_QUEST_DESC,
        requires = "arrow", section = L.WAYPOINTS_SECTION_ARROW, added = "0.9.0" },
    { key = "questName", name = L.WAYPOINTS_QUEST_NAME, description = L.WAYPOINTS_QUEST_NAME_DESC,
        requires = "quest", section = L.WAYPOINTS_SECTION_ARROW, added = "0.9.0" },
    { key = "corpse", name = L.WAYPOINTS_CORPSE, description = L.WAYPOINTS_CORPSE_DESC,
        requires = "arrow", section = L.WAYPOINTS_SECTION_ARROW, added = "0.9.0" },
    { key = "eta", name = L.WAYPOINTS_ETA, description = L.WAYPOINTS_ETA_DESC,
        requires = "arrow", section = L.WAYPOINTS_SECTION_ARROW, added = "1.9.0" },
    { key = "clearOnArrival", name = L.WAYPOINTS_CLEAR_ON_ARRIVAL,
        description = L.WAYPOINTS_CLEAR_ON_ARRIVAL_DESC, requires = "arrow",
        section = L.WAYPOINTS_SECTION_ARROW, added = "0.9.0", changed = "1.1.0", -- on by default
        slider = "arriveYards" },
    -- 5 yards at the least: the player's spot is read every twentieth of a second while moving
    -- (Lib/WorldMap), under a yard at a mount's speed, so even the smallest circle can't be skipped
    -- between reads; smaller is only harder to steer into.
    { key = "arriveYards", name = L.WAYPOINTS_ARRIVE_YARDS, description = L.WAYPOINTS_ARRIVE_YARDS_DESC,
        requires = "clearOnArrival", section = L.WAYPOINTS_SECTION_ARROW, added = "2.0.0",
        min = 5, max = 100, step = 5, format = L.SLIDER_YARDS },
    -- Hiding the arrow and the marker for a while.
    { key = "dismiss", name = L.WAYPOINTS_DISMISS, description = L.WAYPOINTS_DISMISS_DESC,
        requires = "arrow", section = L.WAYPOINTS_SECTION_HIDING, added = "1.10.0",
        slider = "dismissFor" },
    { key = "dismissFor", name = L.WAYPOINTS_DISMISS_FOR, description = L.WAYPOINTS_DISMISS_FOR_DESC,
        requires = "dismiss", section = L.WAYPOINTS_SECTION_HIDING, added = "1.10.0", changed = "2.0.0",
        -- One step past 30 minutes: until the reload (or a new map pin), as long as the session lasts.
        min = 1, max = DISMISS_RELOAD, step = 1,
        format = function(minutes)
            return minutes >= DISMISS_RELOAD and L.WAYPOINTS_DISMISS_RELOAD or ns.Text.Minutes(minutes)
        end },
    { key = "dismissTooltip", name = L.WAYPOINTS_DISMISS_TOOLTIP,
        description = L.WAYPOINTS_DISMISS_TOOLTIP_DESC, requires = "dismiss",
        section = L.WAYPOINTS_SECTION_HIDING, added = "1.10.0" },
    { key = "hideGame", name = L.WAYPOINTS_HIDE_GAME, description = L.WAYPOINTS_HIDE_GAME_DESC,
        requires = "arrow", section = L.WAYPOINTS_SECTION_HIDING, added = "1.10.0" },
    -- The arrow's frame: its scale (Edit Mode's slider too) and its text's look.
    ns.EditMode.ScaleOption(nil, { requires = "arrow", section = L.EDITMODE_SECTION }),
    ns.Fonts.TextOptions(nil, { requires = "arrow", section = L.EDITMODE_SECTION, added = "2.0.0" }),
})

-- Whether the arrow is showing in the marker's place now, because the game gives no spot in the
-- world for what's followed (set by update below). Said in Settings, so a marker that doesn't
-- show isn't a mystery. Mainline's In Game Navigation setting (showInGameNavigation) would turn
-- the game's navigation off, but Forever has no such CVar (docs/forever-api.md), so there's no
-- setting to point the player to. Only for Marker in the World: with Arrow and Marker the arrow
-- shows anyway, so a marker that doesn't is no stand-in to explain, and its description says when
-- the marker shows.
local markerMissing = false
module.notice = {
    text = L.WAYPOINTS_MARKER_MISSING,
    description = L.WAYPOINTS_MARKER_MISSING_DESC,
    shown = function()
        return markerMissing and module.enabled and worldStyle()
    end,
}

-- /way ----------------------------------------------------------------------------------------

local function mapName(mapID)
    return WorldMap.MapName(mapID, "#" .. mapID)
end

-- The words typed, with commas as spaces so "45.2, 67.8" reads like "45.2 67.8", and where each
-- ends in `text`, so the note after the coordinates keeps its own commas.
local function words(text)
    local list, ends = {}, {}
    for word, last in text:gsub(",", " "):gmatch("(%S+)()") do
        list[#list + 1] = word
        ends[#ends + 1] = last
    end
    return list, ends
end

local CLEAR = { clear = true, reset = true, off = true, remove = true }

-- The note typed after /way's coordinates is the pin's name (WorldMap.SetWaypoint's text), kept
-- by Lib/WorldMap with the names pins get from a Ctrl+click on a map icon: Blizzard's pin has no
-- label, so it's shown with the arrow while that pin stays.

-- Blizzard's link for the map pin, put in the chat edit box the way a shift-click on the pin does
-- (WaypointLocationPinMixin, wow-ui-source `forever`), or the box opened with it when none is.
-- After a frame: the box /way was typed in closes once the command returns. Unverified on Forever.
local function share()
    if not C_Map.GetUserWaypointHyperlink then
        ns.Print(L.WAYPOINTS_SHARE_UNAVAILABLE)
        return
    end
    local link = not (C_Map.HasUserWaypoint and not C_Map.HasUserWaypoint())
        and C_Map.GetUserWaypointHyperlink()
    if not link or link == "" then
        ns.Print(L.WAYPOINTS_SHARE_NONE)
        return
    end
    C_Timer.After(0, function()
        local util = ChatFrameUtil
        local insert = util and util.InsertLink or ChatEdit_InsertLink
        if insert and insert(link) then
            return
        end
        local open = util and util.OpenChat or ChatFrame_OpenChat
        if open then
            open(link)
        else
            ns.Print(L.WAYPOINTS_SHARE_UNAVAILABLE)
        end
    end)
end

---@param message string
local function way(message)
    if not (module.enabled and module.db.way) then
        return -- chat cached the command before it was turned off, on a client we couldn't clear
    end
    if not WorldMap.CanWaypoint() then
        ns.Print(L.WAYPOINTS_UNAVAILABLE)
        return
    end
    message = message or ""
    local list, ends = words(message)
    if #list == 1 and CLEAR[list[1]:lower()] then
        C_Map.ClearUserWaypoint()
        ns.Print(L.WAYPOINTS_CLEARED)
        return
    end
    if #list == 1 and list[1]:lower() == "share" then
        share()
        return
    end
    -- [zone] x y [note]
    local at
    for i = 1, #list - 1 do
        if tonumber(list[i]) and tonumber(list[i + 1]) then
            at = i
            break
        end
    end
    if not at then
        ns.Print(L.WAYPOINTS_USAGE)
        return
    end
    local x, y = tonumber(list[at]), tonumber(list[at + 1])
    if x < 0 or x > 100 or y < 0 or y > 100 then
        ns.Print(L.WAYPOINTS_RANGE)
        return
    end
    local mapID
    if at > 1 then
        local name = tconcat(list, " ", 1, at - 1)
        mapID = WorldMap.FindMap(name)
        if not mapID then
            ns.Print(format(L.WAYPOINTS_NO_ZONE, name))
            return
        end
    else
        mapID = C_Map.GetBestMapForUnit("player")
        if not mapID then
            ns.Print(L.WAYPOINTS_NO_MAP)
            return
        end
    end
    local text = message:sub(ends[at + 1]):match("^[%s,]*(.-)%s*$")
    if not WorldMap.SetWaypoint(mapID, x / 100, y / 100, text) then
        ns.Print(format(L.WAYPOINTS_NOT_HERE, mapName(mapID)))
        return
    end
    if text ~= "" then
        ns.Print(format(L.WAYPOINTS_SET_NOTE, text, mapName(mapID), x, y))
    else
        ns.Print(format(L.WAYPOINTS_SET, mapName(mapID), x, y))
    end
end

local WAY_KEY, WAY_SLASH = "FOREVERPLUSPLUS_WAY", "/way"

local function syncWay()
    if module.enabled and module.db.way then
        ns.Slash.Add(WAY_KEY, WAY_SLASH, way,
            { usage = "[zone] x y [note]", description = L.WAYPOINTS_WAY_HELP, owner = "Waypoints" })
    else
        ns.Slash.Remove(WAY_KEY, WAY_SLASH)
    end
end

-- Where the waypoint is ----------------------------------------------------------------------

local ARRIVED = 10 -- yards; closer than this the arrow goes away. 5 was easy to ride past.
local QUEST_INTERVAL = 1 -- seconds between looking up where the selected quest is

-- How close counts as there for `kind` ("pin", "quest", "corpse"): the map pin with Clear Pin on
-- Arrival on is reached at its own distance, so the arrow and the marker go when the pin does, not
-- before; anything else at ARRIVED.
---@param kind string?
---@return number
local function arrivedAt(kind)
    if kind == "pin" and module.db.clearOnArrival then
        return module.db.arriveYards
    end
    return ARRIVED
end

-- The quest selected on the map (the super-tracked one) while Follow Selected Quest is on.
local function selectedQuest()
    return module.db.quest and ns.Quests.Selected() or nil
end

-- Whether the arrow should point to the corpse: a ghost with Point to Corpse on.
local function followCorpse()
    return module.db.corpse and UnitIsGhost("player") and true or false
end

-- The quest point and the corpse (Lib/WorldMap) are looked up again each QUEST_INTERVAL, not every
-- turn of the arrow, and the map pin once each time it changes (refresh).
local cachedQuest, cachedPoint, cachedTitle, checkedAt = nil, nil, nil, 0
local cachedCorpse, corpseCheckedAt = nil, nil
local cachedWaypoint, cachedNote, waypointRead = nil, nil, false

-- The map pin and its note, read once each time it changes.
local function readPin()
    if not waypointRead then
        waypointRead = true
        cachedWaypoint = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
        cachedNote = WorldMap.WaypointNote(cachedWaypoint)
    end
    return cachedWaypoint, cachedNote
end

-- What the arrow points at: the corpse while following it, then the selected quest when it has a
-- spot, otherwise the map pin. The second value is the line to show under the distance, if any
-- (the quest's name, or the pin's note from /way), and the third what it is: "corpse", "quest",
-- or "pin" (nil with no point).
local function destination()
    if followCorpse() then
        local now = GetTime()
        if not corpseCheckedAt or now - corpseCheckedAt >= QUEST_INTERVAL then
            cachedCorpse, corpseCheckedAt = WorldMap.CorpsePoint(), now
        end
        if cachedCorpse then
            return cachedCorpse, L.WAYPOINTS_CORPSE_LABEL, "corpse"
        end
    end
    local questID = selectedQuest()
    if questID then
        local now = GetTime()
        if questID ~= cachedQuest or now - checkedAt >= QUEST_INTERVAL then
            -- The same spot keeps the old point, so its route (built per point) isn't built again.
            local point = WorldMap.QuestPoint(questID)
            if not (point and cachedPoint and questID == cachedQuest
                and point.uiMapID == cachedPoint.uiMapID
                and point.position.x == cachedPoint.position.x
                and point.position.y == cachedPoint.position.y) then
                cachedPoint = point
            end
            cachedQuest, checkedAt = questID, now
            cachedTitle = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
        end
        if cachedPoint then
            return cachedPoint, module.db.questName and cachedTitle or nil, "quest"
        end
    end
    local pin, note = readPin()
    return pin, note, pin and "pin" or nil
end

-- How far `point` is from the player in yards and its direction counter-clockwise from north,
-- or nil when the game can't say (Lib/WorldMap).
local toward = WorldMap.FromPlayer

-- The arrow -----------------------------------------------------------------------------------

local ARROW_ATLAS = "Navigation-Tracked-Arrow" -- the arrow of Blizzard's own waypoint marker
local ARROW_TEXTURE = "Interface\\Minimap\\MiniMap-QuestArrow" -- older art, if the atlas is gone
local SIZE = 48
-- Every frame: the arrow's turn and the marker's place at the screen's edge are what the eye
-- follows, and at 0.03 seconds (about 33 a second) they stepped behind a UI drawn at 100 or more,
-- most of all the clamped marker, which the game's region doesn't carry. What each turn reads is
-- cheap and kept where it isn't (the player's spot in Lib/WorldMap, the quest's and the corpse's
-- each QUEST_INTERVAL, the pin once per change), and the text is set only when it changes.
local INTERVAL = 0

local frame, watcher

-- The GetTime() a right click on the arrow dismissed it and the marker until, or 0.
local dismissedUntil = 0
local dismissTimer = ns.Frames.Timer(module)

local function dismissed()
    return GetTime() < dismissedUntil
end

-- Whether the game's own marker is kept see-through too, while ours are hidden either way.
local function hidesGame()
    return module.enabled and module.db.arrow and module.db.hideGame
        and (isHidden() or dismissed()) or false
end

local onArrowClick, onArrowEnter -- with the dismissal, below

-- "120 yds", like Blizzard's own marker.
local distanceText = ns.Text.Yards

-- The arrow with its two lines of text: the one on screen, and a second on the module's page.
local function newFrame(parent)
    ---@type table
    local f = CreateFrame("Frame", nil, parent or UIParent)
    f:SetSize(SIZE, SIZE)
    -- Takes the mouse only with Right Click to Dismiss on (syncMouse).
    f:SetScript("OnMouseUp", function(self, button) onArrowClick(self, button) end)
    f:SetScript("OnEnter", function(self) onArrowEnter(self) end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.arrow = f:CreateTexture(nil, "ARTWORK")
    f.arrow:SetPoint("CENTER")
    if ns.Frames.HasAtlas(ARROW_ATLAS) then
        f.arrow:SetAtlas(ARROW_ATLAS)
    else
        f.arrow:SetTexture(ARROW_TEXTURE)
    end
    f.arrow:SetSize(SIZE * 0.6, SIZE * 0.6)
    f.distance = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.distance:SetPoint("TOP", f, "BOTTOM", 0, 4)
    f.quest = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.quest:SetPoint("TOP", f.distance, "BOTTOM", 0, -2)
    f:Hide()
    return f
end

local function place()
    frame:SetScale(module.db.scale / 100)
    ns.EditMode.Place(frame, module.db.x, module.db.y)
end

-- Time to Arrive: the time left at the rate the distance is closing (Lib/Arrival), after the
-- distance, "120 yds, 0:45". Nothing while there's no steady rate to go by.
local arrival = ns.Arrival.New()

-- The distance line: the yards, with the seconds left after them when there's an estimate.
local function distanceLine(yards, seconds)
    if seconds then
        return format(L.WAYPOINTS_ETA_FORMAT, distanceText(yards), ns.Text.Clock(seconds))
    end
    return distanceText(yards)
end

-- What the arrow's two lines say now, so they're only set when that changes.
local shownYards, shownSeconds, shownTitle

-- Whether the arrow has pointed to the map pin from farther than its arrival distance since it was
-- set, so Clear Pin on Arrival doesn't take away a pin dropped where the player stands.
local headedToPin = false

-- Clear Pin on Arrival, from how far the map pin is when it's what's being followed.
local function checkArrival(yards)
    if yards >= arrivedAt("pin") then
        headedToPin = true
    elseif headedToPin and module.db.clearOnArrival then
        headedToPin = false
        C_Map.ClearUserWaypoint() -- USER_WAYPOINT_UPDATED refreshes the arrow
    end
end

-- The marker in the world -----------------------------------------------------------------------
-- The game keeps a region of its own (C_Navigation.GetFrame) where the thing it tracks is on
-- screen, clamped to the screen's edge when it's off it, and Blizzard's SuperTrackedFrame
-- (Blizzard_QuestNavigation, forever branch) draws its marker there. Ours goes to the same spot and
-- works the same way: centered on that region while it's on screen; at the edge, on the ellipse
-- Blizzard's uses, with an arrow pointing out, while it's clamped; faded while the spot is out of
-- sight. On top of that, it's sized by Marker Size and has the arrow's lines under it. It never
-- moves or sizes the game's region or Blizzard's frame: scaling Blizzard's would put its edge
-- arrow wrong (it mixes its own scaled center with the screen's), so Blizzard's art is made
-- see-through instead, only while ours shows, and put back the moment it doesn't, so a marker
-- of ours that fails never leaves the player with neither.
-- Where the game has no spot (no region, a state it draws nothing in, no screen position: the
-- In Game Navigation setting off, a quest it can't lead to, a map pin it isn't tracking, places
-- its navigation doesn't reach), the arrow on screen shows in the marker's place, following what
-- it always follows, so Show As never shows less than the arrow would. It never sets the map pin
-- or what the game tracks to make a spot: tracking a pin would drop the quest the player follows.
-- With Arrow and Marker the arrow shows as it does alone, with the lines, and the marker shows
-- only its icon (and its edge arrow), and only while what the game tracks is what the arrow points
-- to: the arrow follows the player's own options (Follow Selected Quest, Point to Corpse), which
-- may pick something other than the game's first, and the two never point to different things.
-- While the arrow points to nothing, the marker shows alone, with its lines, as Marker in the
-- World's does.

local MARKER_SIZE = 100 -- SuperTrackedFrame's size
local ELLIPSE_X, ELLIPSE_Y = 500, 200 -- SuperTrackedFrame:SetEllipticalRadii, in UI units
local FADE_RATE = 10 -- how fast the alpha follows its target, per second
local CHANGE_HIDE = 0.2 -- seconds hidden after the target changes, as Blizzard's (no jump)

-- Enum.SuperTrackingType and Enum.NavigationState, from the forever API docs.
local TRACKING = Enum and Enum.SuperTrackingType or {}
local NAV_STATE = Enum and Enum.NavigationState or {}

-- The icon for what's tracked: SuperTrackedFrame's iconLookup.
local ICONS = {}
if TRACKING.Quest then ICONS[TRACKING.Quest] = "Navigation-Tracked-Icon" end
if TRACKING.UserWaypoint then ICONS[TRACKING.UserWaypoint] = "Waypoint-MapPin-Tracked" end
if TRACKING.Content then ICONS[TRACKING.Content] = "Waypoint-MapPin-Tracked" end
if TRACKING.Corpse then ICONS[TRACKING.Corpse] = "Navigation-Tombstone-Icon" end
local DEFAULT_ICON = "Navigation-Tracked-Icon"

-- What the arrow calls each kind (destination's third value), to tell whether the two agree.
-- Content, and a kind this client doesn't name, is nothing the arrow points to.
local KIND_NAMES = {}
if TRACKING.Quest then KIND_NAMES[TRACKING.Quest] = "quest" end
if TRACKING.UserWaypoint then KIND_NAMES[TRACKING.UserWaypoint] = "pin" end
if TRACKING.Corpse then KIND_NAMES[TRACKING.Corpse] = "corpse" end

-- How strongly it shows in each navigation state: SuperTrackedFrame's navStateToTargetAlpha, but
-- for Invalid. Forever reports Invalid for a tracked map pin in plain sight, with a valid screen
-- position and its distance (docs/forever-api.md), so Blizzard's marker never shows there; ours
-- goes by the screen position instead, and shows in full in that state.
local STATE_ALPHA = {}
if NAV_STATE.Occluded then STATE_ALPHA[NAV_STATE.Occluded] = 0.6 end
if NAV_STATE.InRange then STATE_ALPHA[NAV_STATE.InRange] = 1 end
if NAV_STATE.Disabled then STATE_ALPHA[NAV_STATE.Disabled] = 0 end

-- Blizzard's marker's parts, made see-through while ours shows. Blizzard's code shows, hides,
-- and fills them but never sets their alpha, so it stays as we leave it.
local BLIZZARD_PARTS = { "Icon", "Arrow", "DistanceText", "IconBorder" }
local blizzardHidden = false

local marker
local markerAlpha, fadedAt, hiddenUntil = 0, nil, 0

-- The marker: the one in the world, and a second on the module's page.
local function newMarker(parent)
    local f = CreateFrame("Frame", nil, parent or UIParent)
    f:SetFrameStrata("BACKGROUND") -- Blizzard's marker's: under every window, as a thing in the world
    f:SetSize(MARKER_SIZE, MARKER_SIZE)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("CENTER")
    f.arrow = f:CreateTexture(nil, "ARTWORK")
    f.arrow:SetAtlas(ARROW_ATLAS, true)
    f.arrow:Hide()
    f.distance = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.distance:SetPoint("TOP", f.icon, "BOTTOM", 0, -8)
    f.note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.note:SetPoint("TOP", f.distance, "BOTTOM", 0, -2)
    f.kind = false -- the tracking kind its icon shows; none yet, so the first update sets it
    -- What its two lines say now, its own so the arrow's never stand in for them.
    f.yards, f.seconds, f.title = nil, nil, nil
    f:SetAlpha(0)
    f:Hide()
    return f
end

---Makes Blizzard's own marker see-through, or puts it back.
---@param hide boolean
local function hideBlizzardMarker(hide)
    if hide == blizzardHidden then
        return
    end
    local blizzard = _G.SuperTrackedFrame
    if type(blizzard) ~= "table" then
        return
    end
    blizzardHidden = hide
    for _, key in ipairs(BLIZZARD_PARTS) do
        local region = blizzard[key]
        if type(region) == "table" and region.SetAlpha then
            region:SetAlpha(hide and 0 or 1)
        end
    end
end

local function hideMarker()
    if marker then
        marker:Hide()
        marker.nav, marker.clamped = nil, nil
    end
    markerAlpha, fadedAt = 0, nil
end

-- What the game tracks first, the kind its marker shows.
local function trackedKind()
    local kind = C_SuperTrack and C_SuperTrack.GetHighestPrioritySuperTrackingType
        and C_SuperTrack.GetHighestPrioritySuperTrackingType()
    return ns.IsNumber(kind) and kind or nil
end

-- The middle of the game's view, in UI units (SuperTrackedFrame's GetCenterScreenPoint).
local function screenCenter()
    local x, y = WorldFrame:GetCenter()
    local scale = UIParent:GetEffectiveScale()
    if not (ns.IsNumber(x) and ns.IsNumber(y) and ns.IsNumber(scale) and scale > 0) then
        return nil
    end
    return x / scale, y / scale
end

-- At the screen's edge: where the line from the middle to the game's region meets the ellipse,
-- with the arrow on the icon's rim pointing that way. False when there's no spot to go by.
local function placeClamped(nav)
    local navX, navY = nav:GetCenter()
    local centerX, centerY = screenCenter()
    if not (centerX and ns.IsNumber(navX) and ns.IsNumber(navY)) then
        return false
    end
    local dx, dy = navX - centerX, navY - centerY
    local across = sqrt(ELLIPSE_X * ELLIPSE_X * dy * dy + ELLIPSE_Y * ELLIPSE_Y * dx * dx)
    if across == 0 then
        return false
    end
    local ratio = ELLIPSE_X * ELLIPSE_Y / across
    local x, y = dx * ratio, dy * ratio
    local scale = marker:GetScale()
    marker:ClearAllPoints()
    marker:SetPoint("CENTER", WorldFrame, "CENTER", x / scale, y / scale) -- offsets in our scale
    local length = sqrt(x * x + y * y)
    local width, height = marker.icon:GetSize()
    local radius = (width > height and width or height)
    marker.arrow:ClearAllPoints()
    marker.arrow:SetPoint("CENTER", marker, "CENTER", x / length * radius, y / length * radius)
    marker.arrow:SetRotation(atan2(-x, y)) -- the atlas points up; turned toward (x, y)
    return true
end

-- Shows the marker where the game's region is, or takes it down once the player has arrived.
-- False when the game gives no spot to put it at, for the arrow to show in its place.
-- `arrowShows` is what the arrow shows beside it (Arrow and Marker), or nil: then the marker
-- shows only on that same thing (false while the game tracks another), and leaves the lines to
-- the arrow.
---@param arrowShows string?
---@return boolean
local function updateMarker(arrowShows)
    local nav = C_Navigation.GetFrame()
    local yards = C_Navigation.GetDistance()
    if not nav or not ns.IsNumber(yards) then
        return false
    end
    -- Disabled is a state Blizzard's draws nothing in (alpha 0); Invalid and an unknown one show.
    local state = C_Navigation.GetTargetState and C_Navigation.GetTargetState()
    local target = ns.IsNumber(state) and STATE_ALPHA[state] or 1
    if target <= 0 or not ns.IsTrue(C_Navigation.HasValidScreenPosition()) then
        return false
    end
    local kind = trackedKind()
    if arrowShows and arrowShows ~= (kind ~= nil and KIND_NAMES[kind] or nil) then
        return false
    end
    local isPin = kind ~= nil and kind == TRACKING.UserWaypoint
    if isPin then
        checkArrival(yards)
    end
    if yards < arrivedAt(isPin and "pin" or nil) then
        hideMarker()
        return true -- arrived: nothing shows, as the arrow shows nothing there
    end
    if kind ~= marker.kind then
        marker.kind = kind
        marker.icon:SetAtlas(kind and ICONS[kind] or DEFAULT_ICON, true)
    end
    local clamped = ns.IsTrue(C_Navigation.WasClampedToScreen())
    if clamped then
        if not placeClamped(nav) then
            return false
        end
    elseif marker.nav ~= nav or marker.clamped ~= false then
        -- Kept on the game's region, which the game moves with the camera every frame.
        marker:ClearAllPoints()
        marker:SetPoint("CENTER", nav, "CENTER")
    end
    marker.nav, marker.clamped = nav, clamped
    marker.arrow:SetShown(clamped)
    -- At the edge it's only a pointer: the lines show once the spot is on screen, and never twice,
    -- so not while the arrow beside it has them.
    local lines = not clamped and not arrowShows
    marker.distance:SetShown(lines)
    marker.note:SetShown(lines)
    if lines then
        local seconds
        if module.db.eta then
            arrival:Add(GetTime(), yards)
            seconds = arrival:Countdown(GetTime())
        end
        local rounded = floor(yards + 0.5)
        if rounded ~= marker.yards or seconds ~= marker.seconds then
            marker.yards, marker.seconds = rounded, seconds
            marker.distance:SetText(distanceLine(yards, seconds))
        end
        local _, note = readPin()
        local title = kind == TRACKING.UserWaypoint and note or ""
        if title ~= marker.title then
            marker.title = title
            marker.note:SetText(title)
        end
    end
    -- How strongly: by the game's navigation state, at full while clamped, eased toward it.
    if clamped then
        target = 1
    end
    local now = GetTime()
    if now < hiddenUntil then
        target = 0
    end
    local step = fadedAt and min(1, (now - fadedAt) * FADE_RATE) or 0 -- from nothing when it appears
    markerAlpha = markerAlpha + (target - markerAlpha) * step
    fadedAt = now
    marker:SetAlpha(markerAlpha)
    marker:Show()
    hideBlizzardMarker(true)
    return true
end

-- Turning the arrow -------------------------------------------------------------------------------

-- Turns the arrow toward the waypoint, or takes it down when there's no direction to give.
-- Returns what it shows ("corpse", "quest", or "pin"), or nil while it shows nothing.
---@return string?
local function updateArrow()
    if ns.EditMode.IsActive() then
        return nil -- the sample stays put while it's being placed
    end
    -- The target, the line to show under the distance, and what the target is.
    local point, title, kind = destination()
    local yards, angle = toward(point)
    if kind == "pin" and yards then
        checkArrival(yards)
    end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not yards or yards < arrivedAt(kind) or not (facing and ns.IsReadable(facing)) then
        frame:Hide()
        return nil
    end
    frame.arrow:SetRotation(angle - facing)
    local rounded = floor(yards + 0.5)
    -- Fed every turn; the estimator keeps a sample a few times a second and forgets the old ones
    -- by itself when the arrow was down a while or the target jumped.
    local seconds
    if module.db.eta then
        local now = GetTime()
        arrival:Add(now, yards)
        seconds = arrival:Countdown(now) -- whole seconds, counting down one at a time
    end
    if rounded ~= shownYards or seconds ~= shownSeconds then
        shownYards, shownSeconds = rounded, seconds
        frame.distance:SetText(distanceLine(yards, seconds))
    end
    title = title or ""
    if title ~= shownTitle then
        shownTitle = title
        frame.quest:SetText(title)
    end
    frame:Show()
    return kind
end

-- Notes whether the arrow is standing in for the marker, for the notice in Settings.
local function setMissing(missing)
    if missing == markerMissing then
        return
    end
    markerMissing = missing
    ns.RefreshSetting(module.name)
end

-- Whichever the arrow is shown as: the marker where the game gives a spot, the arrow otherwise;
-- with Arrow and Marker, the arrow, and the marker too where it's on the same thing.
local function update()
    if marker and bothStyle() then
        if not updateMarker(updateArrow()) then
            hideMarker()
            hideBlizzardMarker(false) -- only ever see-through while ours shows
        end
        setMissing(false) -- the arrow shows anyway: nothing to explain
        return
    end
    if marker and worldStyle() then
        if updateMarker() then
            setMissing(false)
            if not ns.EditMode.IsActive() then
                frame:Hide()
            end
            return
        end
        hideMarker()
        hideBlizzardMarker(false) -- it has no spot either, but never leave the player with neither
        setMissing(true)
    end
    updateArrow()
end

local function arrowWanted()
    if not (module.enabled and module.db.arrow) then
        return false
    end
    local pin = C_Map.HasUserWaypoint and C_Map.HasUserWaypoint()
    if followCorpse() or selectedQuest() ~= nil or pin then
        return true
    end
    if markerStyle() then
        -- Whatever the game tracks: its corpse and quests whatever Follow Selected Quest says.
        local tracking = C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything
            and ns.IsTrueOrSecret(C_SuperTrack.IsSuperTrackingAnything())
        return tracking or UnitIsGhost("player") or false
    end
    return false
end

-- Runs the watcher only while there is a corpse, a waypoint, or a selected quest to point at, and
-- not while a right click has dismissed the arrow or Hide Waypoints hides it: then nothing of ours
-- shows or turns, and with Hide the Game's Marker Too the game's marker is see-through as well.
-- The events stay, so the caches are fresh the moment they show again.
local function refresh()
    if not frame then
        return
    end
    cachedQuest = nil -- look the quest up again: the selection or the quest may have changed
    corpseCheckedAt = nil -- and the corpse
    waypointRead = false -- and the map pin
    shownYards, shownSeconds, shownTitle = nil, nil, nil
    arrival:Reset() -- what it points at may be somewhere else now
    if marker and markerStyle() then
        marker.yards, marker.seconds, marker.title = nil, nil, nil
        -- Gone for a moment, as Blizzard's goes, so it doesn't flash at the old spot.
        hiddenUntil = GetTime() + CHANGE_HIDE
        markerAlpha = 0
        marker:SetAlpha(0)
    else
        hideMarker()
    end
    if arrowWanted() and not dismissed() and not isHidden() then
        watcher:Show()
        update()
    else
        watcher:Hide()
        hideMarker()
        hideBlizzardMarker(hidesGame())
        setMissing(false)
        if not ns.EditMode.IsActive() then
            frame:Hide()
        end
    end
end

-- The marker needs the game to track the pin, and Blizzard's Ctrl+click on the map sets a pin
-- untracked (WaypointLocationDataProviderMixin:HandleClick calls SetSuperTrackedUserWaypoint(false)
-- right after SetUserWaypoint, forever branch), leaving it to a click on the pin. So in marker
-- mode a new pin is tracked, as /way's is: the pin the player just placed is what they want to
-- go to, so it takes over from a selected quest, as a click on the pin does. If the quest still
-- comes first after that, it's unselected (SetSuperTrackedQuestID(0)), since Forever's priority
-- between the two is unknown. The corpse is left first while the player is a ghost. After a
-- frame, so it comes after Blizzard's own false. Only for a new pin, so a player who clicks the
-- pin to stop tracking it isn't overruled.
-- Arrow and Marker does the same, for the marker to have a target, and also unselects a quest the
-- arrow follows (Follow Selected Quest) whichever comes first for the game: the arrow goes to the
-- selected quest before the pin, so it would stay there while the marker moved to the pin, and
-- the marker, shown only on what the arrow points to, would go. Unselected, the two go to the new
-- pin together, as Marker in the World's marker does. In Arrow on Screen nothing is changed.
-- The pin as text, to tell a new one from the one already there (the event may also come at
-- login, or when the world loads, for a pin kept from before), or nil for none.
local function pinKey()
    local pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
    local at = pin and pin.position
    if not (at and ns.IsNumber(pin.uiMapID) and ns.IsNumber(at.x) and ns.IsNumber(at.y)) then
        return nil
    end
    return format("%d:%.4f:%.4f", pin.uiMapID, at.x, at.y)
end
local knownPin -- pinKey() of the pin last seen, set as the arrow turns on and the world loads
local LOADING = 5 -- seconds after the world loads in which a pin is the one kept, never new
local enteredAt = -LOADING

---Tracks a new pin for the marker. Returns whether the pin is a new one.
---@return boolean
local function trackNewPin()
    local key = pinKey()
    local new = key ~= nil and key ~= knownPin and GetTime() - enteredAt >= LOADING
    knownPin = key
    if not (new and markerStyle() and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint
        and C_Map.HasUserWaypoint) then
        return new
    end
    C_Timer.After(0, function()
        if not (module.enabled and markerStyle() and ns.IsTrue(C_Map.HasUserWaypoint()))
            or UnitIsGhost("player") then
            return
        end
        C_SuperTrack.SetSuperTrackedUserWaypoint(true) -- SUPER_TRACKING_CHANGED refreshes
        local questFirst = TRACKING.Quest ~= nil and trackedKind() == TRACKING.Quest
        local arrowsQuest = bothStyle() and selectedQuest() ~= nil
        if (questFirst or arrowsQuest) and C_SuperTrack.SetSuperTrackedQuestID then
            C_SuperTrack.SetSuperTrackedQuestID(0)
        end
    end)
    return new
end

-- Dismissed: a right click on the arrow takes it and the marker down for Dismiss For's minutes,
-- whatever it points to, and they come back by themselves when the time is up (or, at its last
-- step, Until Reload, not until a new map pin). Kept only for the
-- session, as Smart Buff's dismissed buffs are, and forgotten when the arrow turns off.
local function forgetDismissed()
    dismissedUntil = 0
    dismissTimer:Cancel()
end

-- Whether the arrow takes a right click now.
local function dismissOn()
    return module.enabled and module.db.arrow and module.db.dismiss or false
end

-- The arrow takes the mouse only while Right Click to Dismiss is on, and then passes a left click
-- through to the world behind it, so clicking there still moves the camera. Passing a button
-- through is blocked for an addon in combat (Lib/MapPins), so the mouse waits for combat to end,
-- and what it should be is read then.
local function syncMouse()
    if not frame then
        return
    end
    ns.AfterCombat(function()
        local on = dismissOn()
        frame:EnableMouse(on)
        if on and frame.SetPassThroughButtons then
            frame:SetPassThroughButtons("LeftButton")
        end
    end)
end

function onArrowEnter(self)
    if ns.EditMode.IsActive() or not (dismissOn() and module.db.dismissTooltip) then
        return
    end
    local minutes = module.db.dismissFor
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip_SetTitle(GameTooltip, L.WAYPOINTS_TITLE)
    GameTooltip:AddLine(minutes >= DISMISS_RELOAD and L.WAYPOINTS_DISMISS_HINT_RELOAD
        or format(ns.Text.Plural(L.WAYPOINTS_DISMISS_HINT, minutes), minutes),
        GREEN_FONT_COLOR:GetRGB())
    GameTooltip:Show()
end

function onArrowClick(self, button)
    if button ~= "RightButton" or ns.EditMode.IsActive() or not dismissOn() then
        return
    end
    local minutes = module.db.dismissFor
    if minutes >= DISMISS_RELOAD then
        dismissedUntil = huge -- until the reload, a new map pin, or the arrow turning off
        dismissTimer:Cancel()
    else
        dismissedUntil = GetTime() + minutes * 60
        dismissTimer:Start(minutes * 60 + 0.1, refresh)
    end
    if GameTooltip:IsOwned(self) then
        GameTooltip:Hide()
    end
    refresh()
end

-- A new pin, or none: the player hasn't headed to it yet. A new one also ends a dismissal, since
-- it's where the player means to go now.
local function waypointChanged()
    headedToPin = false
    if trackNewPin() then
        forgetDismissed()
    end
    refresh()
end

-- Edit Mode -----------------------------------------------------------------------------------

-- In Edit Mode the arrow shows pointing ahead, so it can be placed.
local function sample(active)
    shownYards, shownSeconds, shownTitle = nil, nil, nil -- the sample's text replaces update's
    if active then
        frame.arrow:SetRotation(0)
        frame.distance:SetText(distanceLine(120, module.db.eta and 45 or nil))
        frame.quest:SetText(module.db.quest and module.db.questName and L.WAYPOINTS_QUEST_NAME_SAMPLE
            or "")
        frame:Show()
    else
        frame:Hide()
        refresh()
    end
end

-- What the arrow follows, listened to only while it's on. A new selection shows at once; a quest's
-- spot moving is caught by QUEST_INTERVAL. Releasing to a ghost is PLAYER_ALIVE; coming back to
-- life from one is PLAYER_UNGHOST.
module:OnWhile("arrow", {
    USER_WAYPOINT_UPDATED = waypointChanged,
    PLAYER_ENTERING_WORLD = function()
        knownPin, enteredAt = pinKey(), GetTime() -- the pin kept from before isn't a new one
        refresh()
    end,
})
-- The marker follows whatever the game tracks, so it hears every change of that.
module:OnWhile(function(db)
    return db.arrow and (db.quest or db.style ~= "arrow")
end, { SUPER_TRACKING_CHANGED = refresh })
module:OnWhile(function(db)
    return db.arrow and (db.corpse or db.style ~= "arrow")
end, { PLAYER_ALIVE = refresh, PLAYER_UNGHOST = refresh })

-- The arrow's and the marker's text, in Outline and Smooth Text (and Text Style's font).
local function styleText()
    local db = module.db
    for _, f in ipairs({ frame, marker }) do
        for _, text in ipairs({ f.distance, f.quest or f.note }) do
            ns.Fonts.Apply(text, nil, nil, db.outline, db.smooth)
        end
    end
end
ns.Fonts.Follow(module, function()
    if frame then
        styleText()
    end
end)

-- The arrow on the module's page: a second one, made by the function that makes the real one,
-- looking from side to side at a made-up quest that comes nearer, so the distance counts down,
-- with Time to Arrive the time does too, and the quest's name is under it as the options say.
-- Show As shows it, the marker, or both, as the real ones show: the marker made by newMarker, at
-- Marker Size, with the icon the game's own marker has for a quest (for the map pin with Follow
-- Selected Quest off), and the distance under it only while it shows alone, as updateMarker
-- leaves the lines to the arrow beside it. The marker stands still: in the world it sits over the
-- spot, which no sample has.
local SAMPLE_FAR, SAMPLE_NEAR = 320, 20 -- yards it comes in from and starts again at
local SAMPLE_SPEED = 7 -- yards a second: running
local SAMPLE_TURN, SAMPLE_TURN_SECONDS = 0.8, 6 -- radians to each side, and seconds there and back
local SAMPLE_BELOW = 34 -- room under the arrow for its two lines
local SAMPLE_GAP = 16 -- between the arrow and the marker, with both

local sampleArrow, sampleMarker
local sampleYards, sampleSeconds -- what the distance lines say now, so they're set only on a change

local function drawSample()
    local f, now = sampleArrow, GetTime()
    f.arrow:SetRotation(SAMPLE_TURN * math.sin(now / SAMPLE_TURN_SECONDS * 2 * math.pi))
    local yards = SAMPLE_FAR - (now * SAMPLE_SPEED) % (SAMPLE_FAR - SAMPLE_NEAR)
    local rounded = floor(yards + 0.5)
    local seconds = module.db.eta and floor(yards / SAMPLE_SPEED) or nil
    if rounded ~= sampleYards or seconds ~= sampleSeconds then
        sampleYards, sampleSeconds = rounded, seconds
        f.distance:SetText(distanceLine(yards, seconds))
        sampleMarker.distance:SetText(distanceLine(yards, seconds))
    end
end

module.preview = {
    stage = "frame",
    build = function(parent)
        local holder = CreateFrame("Frame", nil, parent)
        -- The arrow in a taller box, so its text has room on the page, and the marker in its own.
        holder.arrowBox = CreateFrame("Frame", nil, holder)
        holder.markerBox = CreateFrame("Frame", nil, holder)
        sampleArrow = newFrame(holder.arrowBox)
        sampleArrow:SetPoint("TOP")
        sampleArrow:EnableMouse(false) -- a click on the real one dismisses the waypoint
        sampleMarker = newMarker(holder.markerBox)
        sampleMarker:SetPoint("CENTER")
        sampleMarker:SetAlpha(1)
        -- Ours, and only while the page shows it.
        holder:SetScript("OnUpdate", drawSample)
        return holder
    end,
    paint = function(stage)
        local db, holder, f, m = module.db, stage.sample, sampleArrow, sampleMarker
        -- Without the game's marker on this client, only the arrow shows, whatever Show As says.
        local style = canMarker() and db.style or "arrow"
        local showArrow, showMarker = style ~= "world", db.arrow and style ~= "arrow"
        local arrowScale, markerScale = db.scale / 100, db.markerScale / 100
        f:SetScale(arrowScale)
        f:SetShown(db.arrow and showArrow)
        ns.Fonts.Apply(f.distance, nil, nil, db.outline, db.smooth)
        ns.Fonts.Apply(f.quest, nil, nil, db.outline, db.smooth)
        f.quest:SetText(db.quest and db.questName and L.WAYPOINTS_QUEST_NAME_SAMPLE or "")
        -- Kept above the page as the stage keeps the holder: the real marker's strata is the world's.
        m:SetFrameStrata(holder:GetFrameStrata())
        m:SetFrameLevel(holder:GetFrameLevel() + 2)
        m:SetScale(markerScale)
        m:SetShown(showMarker)
        local kind = db.quest and TRACKING.Quest or TRACKING.UserWaypoint
        m.icon:SetAtlas(kind and ICONS[kind] or DEFAULT_ICON, true)
        m.arrow:Hide() -- on the spot, not at the screen's edge
        local lines = not (db.arrow and showArrow)
        m.distance:SetShown(lines)
        m.note:SetShown(lines)
        m.note:SetText("")
        ns.Fonts.Apply(m.distance, nil, nil, db.outline, db.smooth)
        ns.Fonts.Apply(m.note, nil, nil, db.outline, db.smooth)
        -- The two boxes side by side, each as big as what it holds at its scale.
        local arrowWidth = showArrow and SIZE * 4 * arrowScale or 0
        local arrowHeight = showArrow and (SIZE + SAMPLE_BELOW) * arrowScale or 0
        local markerSide = showMarker and MARKER_SIZE * markerScale or 0
        holder.arrowBox:SetSize(arrowWidth > 0 and arrowWidth or 1, arrowHeight > 0 and arrowHeight or 1)
        holder.markerBox:SetSize(markerSide > 0 and markerSide or 1, markerSide > 0 and markerSide or 1)
        holder.arrowBox:ClearAllPoints()
        holder.arrowBox:SetPoint("LEFT")
        holder.markerBox:ClearAllPoints()
        holder.markerBox:SetPoint("LEFT", holder.arrowBox, "RIGHT", showArrow and showMarker and SAMPLE_GAP or 0, 0)
        local gap = showArrow and showMarker and SAMPLE_GAP or 0
        holder:SetSize(math.max(1, arrowWidth + gap + markerSide), math.max(1, arrowHeight, markerSide))
        sampleYards, sampleSeconds = nil, nil
        drawSample()
    end,
}

local function syncArrow()
    if module.enabled and module.db.arrow then
        if not frame then
            frame = newFrame()
            watcher = ns.Frames.Watcher(module, INTERVAL, update)
        end
        if markerStyle() then
            marker = marker or newMarker()
            marker:SetScale(module.db.markerScale / 100)
        end
        styleText()
        knownPin = pinKey() -- a pin already there when the arrow turns on isn't a new one
        -- The arrow is in Edit Mode whatever Show As says: it stands in for the marker where
        -- there's no spot, and shows beside it with Arrow and Marker.
        place()
        ns.EditMode.RegisterModule(module, frame, L.WAYPOINTS_ARROW, place, sample)
    else
        forgetDismissed()
        if frame then
            ns.EditMode.Unregister(frame)
        end
    end
    if not markerStyle() or not (module.enabled and module.db.arrow) then
        hideMarker()
        hideBlizzardMarker(false) -- update makes it see-through again once ours shows
    end
    if not worldStyle() or not module.enabled then
        setMissing(false)
    end
    syncMouse()
    refresh()
end

-- The quick toggles -----------------------------------------------------------------------------
-- Two, for a button on Quest Tracker's header (ns.GameToggles): Show Waypoints is its click, as
-- the header's other buttons turn their setting on and off, and Show As is its right click (the
-- first's `right`), each taking the next of Arrow on Screen, Marker in the World, and Arrow and
-- Marker. Neither is one of the game's settings, so the Minimap Button's Game Settings leave them
-- out (game = false), and both switch in combat too: they show and hide only frames of our own.

-- Each Show As: its name, the right click's hint to it, the game's own art for it (its marker's
-- diamond, the arrow, or the tracked map pin for the two together), and the click's hint to it,
-- for while the button's clicks are swapped.
local STYLE_LOOK = {
    arrow = { L.WAYPOINTS_STYLE_ARROW, L.WAYPOINTS_STYLE_TO_ARROW, ARROW_ATLAS,
        L.WAYPOINTS_STYLE_CLICK_ARROW },
    world = { L.WAYPOINTS_STYLE_WORLD, L.WAYPOINTS_STYLE_TO_WORLD, "Navigation-Tracked-Icon",
        L.WAYPOINTS_STYLE_CLICK_WORLD },
    both = { L.WAYPOINTS_STYLE_BOTH, L.WAYPOINTS_STYLE_TO_BOTH, "Waypoint-MapPin-Tracked",
        L.WAYPOINTS_STYLE_CLICK_BOTH },
}

-- Show As now, read as one of STYLES, and the one a click takes. The arrow until the settings
-- load at login, since another module's button may ask first.
local function currentStyle()
    local style = module.db and module.db.style
    return STYLE_LOOK[style] and style or "arrow"
end
local function nextStyle()
    local style = currentStyle()
    for i, name in ipairs(STYLES) do
        if name == style then
            return STYLES[i % #STYLES + 1]
        end
    end
    return STYLES[1]
end

-- Show Waypoints: on while the arrow and the marker show, off while hidden (Hide Waypoints), so
-- the button is gray while they're hidden, as the header's other buttons are while off. Its icon
-- is the art of the Show As in use. It has a key of its own in Key Bindings, so it works without
-- Quest Tracker's button too. It changes no option: hidden is data kept per character, so
-- Defaults never brings them back either.
local setHidden -- below
local showToggle = ns.GameToggles.New({
    key = "waypoints",
    text = L.WAYPOINTS_HIDE,
    game = false,
    inCombat = true, -- only frames of our own, and the game's marker's alpha
    IsOn = function()
        return not isHidden()
    end,
    Switch = function()
        setHidden(not isHidden())
    end,
    Available = function()
        return module.enabled and module.db.arrow or false
    end,
    Icon = function()
        return STYLE_LOOK[currentStyle()][3]
    end,
    button = "ForeverPlusPlusWaypointsButton", -- its key, in Bindings.xml
    binding = L.WAYPOINTS_HIDE_BINDING,
})

-- Show As, the button's right click. It's "on" for either with the marker, though nothing reads
-- that.
local styleToggle = ns.GameToggles.New({
    key = "waypointStyle",
    text = L.WAYPOINTS_STYLE,
    game = false,
    inCombat = true,
    IsOn = function()
        return currentStyle() ~= "arrow"
    end,
    Switch = function()
        ns.SetOption(module.name, "style", nextStyle())
    end,
    Available = function()
        return module.enabled and module.db.arrow and canMarker() or false
    end,
})
showToggle.right = styleToggle

---Hides the arrow and the marker, or shows them again, and tells whatever shows the toggle.
---Showing them ends a dismissal too, so the arrow is back at once.
---@param hidden boolean
function setHidden(hidden)
    local saved = module.db and module.db.hidden
    if type(saved) ~= "table" or hidden == isHidden() then
        return
    end
    saved.on = hidden or nil
    if not hidden then
        forgetDismissed()
    end
    refresh()
    showToggle:Changed()
end

-- The button's tooltip: the Show As in use, whether they're hidden, then the click's hint and the
-- right click's, each for what that click does now (Quest Tracker can swap them, ClickedBy).
function showToggle.Tooltip(tooltip)
    GameTooltip_SetTitle(tooltip, L.WAYPOINTS_TITLE)
    if not showToggle:Usable() then
        tooltip:AddLine(L.WAYPOINTS_STYLE_UNUSABLE, GRAY_FONT_COLOR:GetRGB())
        return
    end
    tooltip:AddLine(STYLE_LOOK[currentStyle()][1], HIGHLIGHT_FONT_COLOR:GetRGB())
    if isHidden() then
        tooltip:AddLine(L.WAYPOINTS_HIDDEN, GRAY_FONT_COLOR:GetRGB())
    end
    local showHint, styleHint
    if showToggle:IsClick("LeftButton") then
        showHint = isHidden() and L.WAYPOINTS_HINT_SHOW or L.WAYPOINTS_HINT_HIDE
        styleHint = STYLE_LOOK[nextStyle()][2]
    else
        showHint = isHidden() and L.WAYPOINTS_HINT_SHOW_RIGHT or L.WAYPOINTS_HINT_HIDE_RIGHT
        styleHint = STYLE_LOOK[nextStyle()][4]
    end
    if not styleToggle:Usable() then
        styleHint = nil
    end
    -- The click's hint first, as the game lists them.
    local first, second = showHint, styleHint
    if styleHint and not showToggle:IsClick("LeftButton") then
        first, second = styleHint, showHint
    end
    tooltip:AddLine(first, GREEN_FONT_COLOR:GetRGB())
    if second then
        tooltip:AddLine(second, GREEN_FONT_COLOR:GetRGB())
    end
end

-- What the public API (API.lua) reads while the module is on: where the arrow points, while it's
-- on (its events keep destination()'s cache fresh). It goes through destination() and toward()
-- like the arrow, so they share the route worked out per point.
local provider = {
    Target = function()
        if not module.db.arrow then
            return nil
        end
        local point, _, kind = destination()
        if not (point and point.uiMapID and point.position) then
            return nil
        end
        local yards = toward(point)
        return { mapID = point.uiMapID, x = point.position.x, y = point.position.y, kind = kind,
            title = kind == "quest" and cachedTitle or nil, yards = yards }
    end,
}

function module:OnEnable()
    ns.Providers.Set("waypoints", provider)
    syncWay()
    syncArrow()
end

function module:OnDisable()
    ns.Providers.Set("waypoints", nil)
    syncWay()
    syncArrow()
end

function module:OnOptionChanged(option)
    if option == "way" then
        syncWay()
    elseif option == "arrow" or option == "quest" or option == "corpse" or option == "style"
        or option == "markerScale" then
        syncArrow()
    elseif option == "hideGame" then
        refresh() -- the game's marker, while ours are hidden
    elseif (option == "outline" or option == "smooth") and frame then
        styleText()
    elseif option == "dismiss" then
        if not module.db.dismiss then
            forgetDismissed() -- shows them again
        end
        syncMouse()
        refresh()
    elseif option == "eta" and frame then
        if ns.EditMode.IsActive() then
            sample(true) -- the sample shows the time, or stops showing it
        else
            refresh()
        end
    end
end

-- API Compatibility's TomTom: off by default. Stands in for the TomTom addon while it isn't
-- installed, so an addon that sends its waypoints to TomTom puts Blizzard's map pin there instead,
-- with the waypoint's name, and Waypoints' arrow follows it as it follows any pin. It sets the
-- global `TomTom` (through Lib/StandIns.lua, never over the real one or another stand-in for it)
-- with the waypoint calls of TomTom's API that one pin can answer truthfully (TomTom
-- v4.3.8-release, TomTom.lua and TomTom_Waypoints.lua,
-- https://www.curseforge.com/wow/addons/tomtom/files/8560433, read 2026-12-06):
--   AddWaypoint(self, mapID, x, y, opts) and SetCustomWaypoint, the pin there, named opts.title
--   RemoveWaypoint(self, uid), the pin taken away while it's still that waypoint
--   SetCrazyArrow(self, uid, dist, title), the pin put back on that waypoint for the arrow
--   WaypointExists(self, mapID, x, y, title), IsValidWaypoint(self, uid)
--   GetDistanceToWaypoint(self, uid), yards from the player while the waypoint is the pin
-- A uid is shaped as TomTom's, `{ mapID, x, y, title = opts.title, from = opts.from or "?" }`
-- (x and y 0 to 1), but holds plain values only: Questie keeps it in its saved variables and
-- compares its fields after a reload, so it's matched by where it is, never as the same table.
-- It's that waypoint while the pin is at its spot and the pin's name, if it still has one (lost
-- at a /reload), is its title. TomTom keeps many waypoints; the game has one pin, so each new
-- one takes the last one's place. TomTom's list (TomTom.waypoints), its own arrow's and options'
-- functions, direction, the closest waypoint, and the old continent and zone calls (AddZWaypoint,
-- AddMFWaypoint) aren't ours to give, so they're absent, not answered wrongly.
--
-- Who calls it, read 2026-12-06:
--   Questie (master 56c70c9, https://github.com/Questie/Questie): TrackerUtils.IsTomTomAvailable
--     (TomTom.AddWaypoint there) offers "Set TomTom Target"; SetTomTomTarget calls
--     RemoveWaypoint(saved uid) then AddWaypoint(uiMapID, x, y, { title, crazy = true,
--     from = "Questie" }) and saves the uid in Questie.db.char. Ctrl+click on its map icons
--     (FramePool/QuestieFrame.lua) does the same, and adds nothing when the removed uid's
--     [1], [2], [3], title, and from are the icon's, so a second Ctrl+click takes it away.
--   Guidelime (max-ri/Guidelime 07d634a, Map.lua): its Use TomTom Arrow needs AddWaypoint and
--     SetCrazyArrow, then AddWaypoint and RemoveWaypoint as its step changes.
--   HandyNotes (Nevcairiel/HandyNotes 438a547) and Forever Leveling BiS (1.13.0, Waypoint.lua):
--     AddWaypoint only.
--   Not Polestar (fitzforge/polestar e3bc10a, Nav/Bridges.lua, read 2026-12-07): its TomTom options
--     (nav.tomtom, nav.useTomTomArrow) send to TomTom only while the TomTom addon itself is present
--     (C_AddOns), skipping any stand-in on purpose (another's would loop), so they do nothing
--     with ours, and Polestar's arrow stays. Its own TomTom stand-in (nav.answerTomTom, off by
--     default) takes the global only when no addon has one.
-- They look for TomTom when they use it, but Questie's option for the shortcut is built once, so
-- the global is set as this file loads when the saved file says the part is on, as Auctionator's.
--
-- /way stays Waypoints': Lib/Slash.lua leaves a slash to another addon by the commands it finds
-- registered, never by this global, and nothing here registers one.
local _, ns = ...

local type, error, setmetatable = type, error, setmetatable
local C_Map = C_Map

local L = ns.L
local StandIns, WorldMap = ns.StandIns, ns.WorldMap

local parent = ns.modules.APICompatibility
local KEY = "tomtom"
local module = parent:NewPart({
    key = KEY, name = L.TOMTOMCOMPAT_TITLE, description = L.TOMTOMCOMPAT_DESC,
    section = L.TOMTOMCOMPAT_TITLE,
}, {
    [KEY] = false,
})

local GLOBAL = "TomTom"

local function arrow()
    return ns.Providers.Get("waypoints")
end

-- The real TomTom (or another stand-in for it) is here, so there's nothing to stand in for; or
-- this client doesn't let addons set the map pin.
function module:Problem()
    return StandIns.Taken(GLOBAL) or not WorldMap.CanWaypoint()
end

module.notice = {
    {
        text = L.TOMTOMCOMPAT_INSTALLED,
        description = L.TOMTOMCOMPAT_INSTALLED_DESC,
        shown = function()
            return StandIns.Taken(GLOBAL)
        end,
    },
    {
        text = L.WAYPOINTS_UNAVAILABLE,
        shown = function()
            return not StandIns.Taken(GLOBAL) and not WorldMap.CanWaypoint()
        end,
    },
    {
        text = L.TOMTOMCOMPAT_NO_ARROW,
        description = L.TOMTOMCOMPAT_NO_ARROW_DESC,
        goTo = { module = "Waypoints", key = "arrow" },
        shown = function()
            return not StandIns.Taken(GLOBAL) and WorldMap.CanWaypoint() and arrow() == nil
        end,
    },
    { text = L.TOMTOMCOMPAT_LIMITS, description = L.TOMTOMCOMPAT_LIMITS_DESC },
}

-- The stand-in ------------------------------------------------------------------------------------
-- One table for the session, so an addon that kept it before a profile switch turned the part off
-- and on still reaches it. While the part is off every call does nothing and answers as TomTom
-- does with no waypoints.

local active = false

local function isSpot(mapID, x, y)
    return type(mapID) == "number" and type(x) == "number" and type(y) == "number"
end

local function textOr(value)
    return ns.IsText(value, true) and value or nil
end

-- Whether `uid` is the waypoint the pin is now: at its spot, with its title unless the pin has
-- lost its name.
local function isPin(uid)
    if not (active and type(uid) == "table" and isSpot(uid[1], uid[2], uid[3])) then
        return false
    end
    if not WorldMap.PinAt(uid[1], uid[2], uid[3]) then
        return false
    end
    local note = WorldMap.WaypointNote()
    return note == nil or note == textOr(uid.title)
end

-- Puts the pin on the spot with that name. True when the game took it.
local function place(mapID, x, y, title)
    return active and isSpot(mapID, x, y) and WorldMap.SetWaypoint(mapID, x, y, title) == true
end

-- TomTom raises an error for a uid that isn't a table, and so do we, so a caller's mistake shows
-- the same with either.
local function verify(uid, name)
    if type(uid) ~= "table" then
        error("TomTom:" .. name .. "(uid) UID is not a table.", 3)
    end
end

-- A point the shape of the game's pin for each uid asked about, kept while the uid is, so its
-- route (Lib/WorldMap's FromPlayer) is worked out once.
local points = setmetatable({}, { __mode = "k" })

local tomtom = {}

---Puts the map pin on `mapID` at x, y (0 to 1), named `opts.title`. The waypoint's uid, or nil
---when the pin can't go there (inside a dungeon, or off the map).
function tomtom:AddWaypoint(mapID, x, y, opts)
    opts = type(opts) == "table" and opts or {}
    local title = textOr(opts.title)
    if not place(mapID, x, y, title) then
        return nil
    end
    return { mapID, x, y, title = title, from = textOr(opts.from) or "?" }
end

-- TomTom's is AddWaypoint without saving the waypoint, and the pin isn't ours to save.
tomtom.SetCustomWaypoint = tomtom.AddWaypoint

function tomtom:RemoveWaypoint(uid)
    if uid == nil then
        return
    end
    verify(uid, "RemoveWaypoint")
    if isPin(uid) and C_Map.ClearUserWaypoint then
        C_Map.ClearUserWaypoint() -- USER_WAYPOINT_UPDATED takes Waypoints' arrow away
    end
end

function tomtom:SetCrazyArrow(uid, _, title)
    if type(uid) == "table" then
        place(uid[1], uid[2], uid[3], textOr(title) or textOr(uid.title))
    end
end

function tomtom:WaypointExists(mapID, x, y, title)
    return isSpot(mapID, x, y) and isPin({ mapID, x, y, title = title })
end

function tomtom:IsValidWaypoint(uid)
    verify(uid, "IsValidWaypoint")
    return isPin(uid)
end

---Yards from the player to the waypoint while it's the pin; nil otherwise, or where the game
---can't say (in an instance, on another continent).
function tomtom:GetDistanceToWaypoint(uid)
    if not isPin(uid) then
        return nil
    end
    local point = points[uid]
    if not point then
        point = { uiMapID = uid[1], position = { x = uid[2], y = uid[3] } }
        points[uid] = point
    end
    return (WorldMap.FromPlayer(point))
end

-- Telling Settings --------------------------------------------------------------------------------

local listening = false

local function listen()
    if listening then
        return
    end
    listening = true
    ns.Providers.OnChanged("waypoints", function()
        ns.RefreshSetting(parent.name) -- Waypoints turned on or off: its notice comes or goes
    end)
end

-- Lifecycle ---------------------------------------------------------------------------------------

-- Before login, for an addon that looks for TomTom at its own (see the top of the file). The saved
-- variables are loaded by now (the TOC's LoadSavedVariablesFirst).
if ns.Store.SavedOn(_G.ForeverPlusPlusDB, _G.ForeverPlusPlusCharDB, parent.name, KEY) then
    StandIns.Claim(GLOBAL, tomtom)
end

function module:OnLoad()
    if not (self.db.enabled and ns.PartOn(parent, KEY)) then
        StandIns.Release(GLOBAL) -- the saved file said on, and the profile in use says off
    end
end

function module:OnEnable()
    listen()
    active = StandIns.Claim(GLOBAL, tomtom)
end

function module:OnDisable()
    active = false
    StandIns.Release(GLOBAL)
end

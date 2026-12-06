-- API Compatibility's TomTom: the TomTom global as the map pin, driven by a caller shaped as
-- Questie's (TrackerUtils.SetTomTomTarget and Ctrl+click on its map icons) and Guidelime's. The
-- part's own file is loaded onto a stand-in API Compatibility module, so these are its real calls.
local T = ...
local ns, eq, ok, raises = T.ns, T.eq, T.ok, T.raises

-- The game's one map pin, and the maps it may go on.
local pin
local cleared = 0
C_Map = {
    SetUserWaypoint = function(point)
        pin = { uiMapID = point.uiMapID, position = { x = point.position.x, y = point.position.y } }
    end,
    GetUserWaypoint = function()
        return pin
    end,
    HasUserWaypoint = function()
        return pin ~= nil
    end,
    ClearUserWaypoint = function()
        pin = nil
        cleared = cleared + 1
    end,
    CanSetUserWaypointOnMap = function(mapID)
        return mapID ~= 999 -- a dungeon
    end,
}
UiMapPoint = {
    CreateFromCoordinates = function(mapID, x, y)
        return { uiMapID = mapID, position = { x = x, y = y } }
    end,
}

local part
local refreshed = 0
ns.RefreshSetting = function()
    refreshed = refreshed + 1
end
ns.modules = {
    APICompatibility = {
        name = "APICompatibility",
        NewPart = function(_, def, defaults)
            part = { def = def, defaults = defaults }
            return part
        end,
    },
}
T.load("Locales/enUS/System", ns)
T.load("Modules/System/APICompatibility/TomTom", ns)
local StandIns = ns.StandIns

eq(part.def.key, "tomtom", "tomtom: the part's key")
eq(part.defaults.tomtom, false, "tomtom: off by default")
eq(TomTom, nil, "tomtom: nothing set as it loads with nothing saved")

local function walk(value, path, seen)
    if type(value) == "function" or type(value) == "userdata" or type(value) == "thread" then
        return false, path
    end
    if type(value) ~= "table" then
        return true
    end
    if getmetatable(value) ~= nil or seen[value] then
        return false, path
    end
    seen[value] = true
    for key, inner in pairs(value) do
        local okKey, at = walk(key, path .. ".<key>", seen)
        if not okKey then
            return false, at
        end
        local okValue, where = walk(inner, path .. "." .. tostring(key), seen)
        if not okValue then
            return false, where
        end
    end
    return true
end

-- Whether a value is what saved variables can keep: plain tables, strings, numbers, booleans.
local function plain(value)
    return (walk(value, "uid", {}))
end

-- A copy as a saved variable comes back after a /reload: the same fields, a new table.
local function reloaded(value)
    local copy = {}
    for key, inner in pairs(value) do
        copy[key] = inner
    end
    return copy
end

-- Questie's calls, as its source makes them (see the top of the part's file). Its saved variable
-- is this table's waypoint field.
local questie = { char = {} }

local function setTarget(title, uiMapID, x, y)
    if TomTom ~= nil and TomTom.AddWaypoint ~= nil then
        if questie.char.waypoint and TomTom.RemoveWaypoint then
            TomTom:RemoveWaypoint(questie.char.waypoint)
        end
        questie.char.waypoint = TomTom:AddWaypoint(uiMapID, x / 100, y / 100,
            { title = title, crazy = true, from = "Questie" })
    end
end

local function ctrlClick(title, uiMapID, x, y)
    if TomTom and TomTom.AddWaypoint then
        x, y = x / 100, y / 100
        local add = true
        if questie.char.waypoint and TomTom.RemoveWaypoint then
            local waypoint = questie.char.waypoint
            TomTom:RemoveWaypoint(waypoint)
            add = (waypoint[1] ~= uiMapID or waypoint[2] ~= x or waypoint[3] ~= y
                or waypoint.title ~= title or waypoint.from ~= "Questie")
        end
        questie.char.waypoint = add and TomTom:AddWaypoint(uiMapID, x, y,
            { title = title, crazy = true, from = "Questie" })
    end
end

-- On: the global is ours, and Questie offers its TomTom shortcut.
part:OnEnable()
ok(StandIns.Owns("TomTom"), "tomtom: on, the global is ours")
eq(TomTom ~= nil and TomTom.AddWaypoint ~= nil, true, "tomtom: Questie's IsTomTomAvailable says yes")
eq(TomTom.SetCrazyArrow ~= nil, true, "tomtom: Guidelime's hasTomTomArrow says yes too")
for _, name in ipairs({ "AddZWaypoint", "AddMFWaypoint", "GetDirectionToWaypoint", "GetClosestWaypoint",
    "SetClosestWaypoint", "ClearAllWaypoints", "waypoints", "profile", "db" }) do
    eq(TomTom[name], nil, "tomtom: " .. name .. " is absent, not answered wrongly")
end

-- Set TomTom Target: the pin goes there with the name, and the uid is TomTom's shape, plain.
setTarget("Hogger", 1429, 25, 78.5)
eq(pin and pin.uiMapID, 1429, "questie: the pin is on the map")
eq(pin and pin.position.x, 0.25, "questie: at x (0 to 1)")
eq(pin and pin.position.y, 0.785, "questie: at y (0 to 1)")
eq(ns.WorldMap.WaypointNote(), "Hogger", "questie: named for Waypoints' arrow")
local uid = questie.char.waypoint
eq(type(uid), "table", "questie: a uid to save")
eq(uid[1], 1429, "uid: map first")
eq(uid[2], 0.25, "uid: then x")
eq(uid[3], 0.785, "uid: then y")
eq(uid.title, "Hogger", "uid: the title")
eq(uid.from, "Questie", "uid: who sent it")
ok(plain(uid), "uid: plain, so saved variables keep it")
eq(TomTom:IsValidWaypoint(uid), true, "uid: the pin is that waypoint")
eq(TomTom:WaypointExists(1429, 0.25, 0.785, "Hogger"), true, "exists: that spot and title")
eq(TomTom:WaypointExists(1429, 0.25, 0.785, "Someone else"), false, "exists: not with another title")
eq(TomTom:WaypointExists(1429, 0.5, 0.5, "Hogger"), false, "exists: not at another spot")

-- Another target: the old one is taken away first, then the new one set.
local before = cleared
setTarget("Princess", 1429, 41, 81)
eq(cleared, before + 1, "questie: the old waypoint's pin was taken away")
eq(pin.position.x, 0.41, "questie: the new one is the pin")
eq(TomTom:IsValidWaypoint(uid), false, "uid: the old one isn't the pin any more")
eq(TomTom:WaypointExists(1429, 0.25, 0.785, "Hogger"), false, "exists: the old one is gone")

-- After a /reload: Questie's saved copy is a new table, still that waypoint by where it is, and
-- the pin has lost its name.
questie.char.waypoint = reloaded(questie.char.waypoint)
pin = { uiMapID = pin.uiMapID, position = { x = pin.position.x, y = pin.position.y } }
eq(TomTom:IsValidWaypoint(questie.char.waypoint), true, "reload: the saved copy is still the pin")
before = cleared
setTarget("Hogger", 1429, 25, 78.5)
eq(cleared, before + 1, "reload: the saved copy's pin was taken away")
eq(ns.WorldMap.WaypointNote(), "Hogger", "reload: and the new one set")

-- Ctrl+click on the same map icon takes it away; on another one, moves the pin there.
before = cleared
ctrlClick("Hogger", 1429, 25, 78.5)
eq(cleared, before + 1, "ctrl click: the same icon takes the pin away")
eq(pin, nil, "ctrl click: no pin")
eq(questie.char.waypoint, false, "ctrl click: and Questie saves none")
ctrlClick("Hogger", 1429, 25, 78.5)
eq(pin and pin.position.x, 0.25, "ctrl click: again puts it back")
ctrlClick("Princess", 1429, 41, 81)
eq(pin and pin.position.x, 0.41, "ctrl click: another icon moves it")
ok(plain(questie.char.waypoint), "ctrl click: the uid is plain")

-- A pin the player moved since is theirs: removing the old waypoint leaves it.
local old = questie.char.waypoint
C_Map.SetUserWaypoint({ uiMapID = 1429, position = { x = 0.6, y = 0.6 } })
before = cleared
TomTom:RemoveWaypoint(old)
eq(cleared, before, "remove: a pin moved since stays")
eq(pin.position.x, 0.6, "remove: where the player put it")
-- And one put back at the same spot with another name is another waypoint.
TomTom:AddWaypoint(1429, 0.41, 0.81, { title = "Something else" })
TomTom:RemoveWaypoint(old)
eq(cleared, before, "remove: another waypoint at the same spot stays")

-- Where the pin can't go, there's no waypoint: nil, as Questie saves nothing.
local pinBefore = pin
eq(TomTom:AddWaypoint(999, 0.5, 0.5, { title = "Deadmines" }), nil, "add: no pin in a dungeon, no uid")
eq(TomTom:AddWaypoint(1429, 1.5, 0.5), nil, "add: off the map, no uid")
eq(TomTom:AddWaypoint(nil, 0.5, 0.5), nil, "add: no map, no uid")
eq(pin, pinBefore, "add: the pin stays where it was")

-- With no options, as HandyNotes and others may send: TomTom's "?" for who sent it.
local bare = TomTom:AddWaypoint(1429, 0.1, 0.2)
eq(bare.from, "?", "add: from unknown is TomTom's ?")
eq(bare.title, nil, "add: no title")
eq(ns.WorldMap.WaypointNote(), nil, "add: no name on the pin")
-- A caller's functions in opts (TomTom's callbacks) never reach the uid.
local fancy = TomTom:AddWaypoint(1429, 0.3, 0.3, { title = "Cb", callbacks = { distance = { [10] = print } },
    persistent = false, minimap = true })
ok(plain(fancy), "add: callbacks in opts stay out of the uid")
eq(TomTom:SetCustomWaypoint(1429, 0.35, 0.35, { title = "Custom" }) ~= nil, true, "custom: same as add")
eq(ns.WorldMap.WaypointNote(), "Custom", "custom: named")

-- Guidelime: SetCrazyArrow points the arrow at a waypoint, which here is putting the pin back on it.
local step = TomTom:AddWaypoint(1429, 0.7, 0.2, { title = "Step 4", from = "Guidelime", silent = true,
    minimap = false, world = false, crazy = true, arrivaldistance = 0 })
TomTom:AddWaypoint(1429, 0.1, 0.1, { title = "Elsewhere" })
TomTom:SetCrazyArrow(step, 10, "Step 4")
eq(pin.position.x, 0.7, "arrow: the pin is back on the waypoint")
eq(TomTom:IsValidWaypoint(step), true, "arrow: and it's that waypoint")
TomTom:RemoveWaypoint(step)
eq(pin, nil, "arrow: Guidelime's remove takes it away")

-- Distance: yards from the player while the waypoint is the pin, nil otherwise.
local asked
local fromPlayer = ns.WorldMap.FromPlayer
ns.WorldMap.FromPlayer = function(point)
    asked = point
    return 120, 1
end
local here = TomTom:AddWaypoint(1429, 0.5, 0.4, { title = "Here" })
eq(TomTom:GetDistanceToWaypoint(here), 120, "distance: in yards")
eq(asked.uiMapID, 1429, "distance: to the waypoint's map")
eq(asked.position.x, 0.5, "distance: at its x")
eq(asked.position.y, 0.4, "distance: at its y")
local first = asked
TomTom:GetDistanceToWaypoint(here)
eq(asked, first, "distance: the same point each time, so its route is worked out once")
eq(select("#", TomTom:GetDistanceToWaypoint(here)), 1, "distance: one value, as TomTom's")
eq(TomTom:GetDistanceToWaypoint(bare), nil, "distance: nil for a waypoint that isn't the pin")
eq(TomTom:GetDistanceToWaypoint(nil), nil, "distance: nil for nothing")
ns.WorldMap.FromPlayer = fromPlayer

-- A uid that isn't a table is an error, as TomTom's; nil to remove is nothing.
raises(function() TomTom:RemoveWaypoint("1429:0.5:0.4") end, "UID is not a table",
    "remove: a uid that isn't a table")
raises(function() TomTom:IsValidWaypoint(5) end, "UID is not a table", "valid: a uid that isn't a table")
eq(pcall(TomTom.RemoveWaypoint, TomTom, nil), true, "remove: nil is nothing")

-- /way stays Waypoints': Lib/Slash looks at the commands registered, not this global.
ns.On = function() end
SlashCmdList = {}
T.load("Lib/Slash", ns)
ns.Slash.Add("FOREVERPLUSPLUS_WAY", "/way", function() end)
eq(SLASH_FOREVERPLUSPLUS_WAY1, "/way", "slash: /way is still ours with our TomTom there")
ns.Slash.Remove("FOREVERPLUSPLUS_WAY", "/way")

-- Off: every call does nothing, and the global is taken away.
local kept = TomTom
part:OnDisable()
eq(TomTom, nil, "off: the global is gone")
pin = nil
eq(kept:AddWaypoint(1429, 0.5, 0.5, { title = "Late" }), nil, "off: a kept table adds nothing")
eq(pin, nil, "off: and sets no pin")
C_Map.SetUserWaypoint({ uiMapID = 1429, position = { x = 0.5, y = 0.4 } })
kept:RemoveWaypoint(here)
eq(pin ~= nil, true, "off: a kept table takes nothing away")
eq(kept:IsValidWaypoint(here), false, "off: no waypoint is ours")

-- The real TomTom, or another stand-in for it, is there: nothing of ours is set over it.
local real = { AddWaypoint = function() return "theirs" end }
TomTom = real
part:OnEnable()
eq(TomTom, real, "installed: theirs stays")
ok(StandIns.Taken("TomTom"), "installed: taken, for the notice")
ok(part:Problem(), "installed: the name shows red")
eq(kept:AddWaypoint(1429, 0.2, 0.2), nil, "installed: ours does nothing")
part:OnDisable()
eq(TomTom, real, "installed: turning off leaves theirs")
TomTom = nil

-- The notices: installed, and Waypoints off with a way to it.
local function shown(text)
    assert(text, "notice: no such string")
    for _, notice in ipairs(part.notice) do
        if notice.text == text then
            return notice.shown == nil or notice.shown() and true or false
        end
    end
end
part:OnEnable()
eq(shown(ns.L.TOMTOMCOMPAT_INSTALLED), false, "notice: not installed")
eq(shown(ns.L.TOMTOMCOMPAT_NO_ARROW), true, "notice: Waypoints is off")
local count = refreshed
ns.Providers.Set("waypoints", { Target = function() end })
eq(shown(ns.L.TOMTOMCOMPAT_NO_ARROW), false, "notice: Waypoints is on")
ok(refreshed > count, "notice: Settings is told when Waypoints turns on or off")
eq(part:Problem(), false, "notice: nothing wrong")
ns.Providers.Set("waypoints", nil)
for _, notice in ipairs(part.notice) do
    if notice.goTo then
        eq(notice.goTo.module, "Waypoints", "notice: goes to Waypoints")
        eq(notice.goTo.key, "arrow", "notice: at its arrow")
    end
end
part:OnDisable()

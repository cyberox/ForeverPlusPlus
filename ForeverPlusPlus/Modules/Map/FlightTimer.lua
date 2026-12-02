-- Flight Timer: how long a flight takes. The game doesn't say, so every flight you take is timed
-- and remembered by the game's flight point IDs (the same IDs Points of Interest uses), one time
-- for each pair of flight points. The next time, a bar shows the time left as you fly, and the
-- flight map's tooltip on a flight point shows how long it will take. Each pair is its own time:
-- flights differ each way, and a flight with stops is not the sum of its parts. Times are saved
-- for the whole account, since a flight is the same for every character. Before a route has been
-- flown, Estimated Times gives it the time the game's own flight paths say (ns.Taxi), marked "~".
local _, ns = ...

local ipairs, floor, format, max, min, tonumber = ipairs, math.floor, string.format, math.max, math.min, tonumber
local Enum, GetTime, UnitOnTaxi, UnitGUID, time, wipe = Enum, GetTime, UnitOnTaxi, UnitGUID, time, wipe
local GetNumRoutes, TaxiGetNodeSlot = GetNumRoutes, TaxiGetNodeSlot
local CreateFrame, UIParent, GameTooltip = CreateFrame, UIParent, GameTooltip

local L = ns.L

local module = ns.NewModule("FlightTimer", L.FLIGHTTIMER_DESC, {
    enabled = true,
    bar = true,
    tooltip = true,
    tooltipStyle = "double", -- "double" (label left, time right), "line", or "gray" (one line)
    estimates = true,
    landingSound = false,
    landingSoundKind = "readycheck", -- a key of ns.Sounds.CHOICES
    barColor = "gold", -- a key of BAR_COLORS, or "class" for the character's class color
    barBorder = true, -- the thin border around the bar
    barBorderStyle = "tooltip", -- that border's look: a tooltip's, or "hud", the player frame's bronze rim
    barBorderSize = 100, -- percent: its thickness, the art's own at 100
    barBackground = 80, -- percent: the box's background, TooltipBorderedFrameTemplate's own 80%
    outline = "global", -- the bar's text: ns.Fonts.GLOBAL, Text Style's, else its own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    scale = 100, -- percent
    x = 0, -- the bar's offset from the center of the screen
    y = 250,
    -- Seconds by "fromNodeID>toNodeID". Data, not a setting.
    times = {},
    -- The flight underway, for this character, so a reload mid-flight picks it up again:
    -- { from, to, total, estimated, rough, name, at (the clock at takeoff), aborted }.
    resume = {},
})
module.perCharacter = { resume = true }
module.title = L.FLIGHTTIMER_TITLE
module.category = "map"
-- Sound on Landing is for tabbing out on a long flight, which the game keeps quiet unless its
-- Sound in Background is on: a notice with its button while Sound on Landing is.
do
    local notice = ns.CVars.OffNotice(module, "Sound_EnableSoundWhenGameIsInBG", L.FLIGHTTIMER_BGSOUND_OFF,
        L.FLIGHTTIMER_BGSOUND_OFF_DESC)
    local shown = notice.shown
    notice.shown = function()
        return module.db.landingSound and shown()
    end
    module.notice = notice
end
module.presets = { developer = { options = { landingSound = true } } } -- Sound on Landing

module.options = ns.Options({
    { key = "bar", name = L.FLIGHTTIMER_BAR, description = L.FLIGHTTIMER_BAR_DESC },
    { key = "tooltip", name = L.FLIGHTTIMER_TOOLTIP, description = L.FLIGHTTIMER_TOOLTIP_DESC },
    {
        key = "tooltipStyle", name = L.FLIGHTTIMER_STYLE, description = L.FLIGHTTIMER_STYLE_DESC,
        requires = "tooltip", added = "0.9.0",
        choices = {
            { "double", L.FLIGHTTIMER_STYLE_DOUBLE },
            { "line", L.FLIGHTTIMER_STYLE_LINE },
            { "gray", L.FLIGHTTIMER_STYLE_GRAY },
        },
    },
    {
        key = "estimates", name = L.FLIGHTTIMER_ESTIMATES, description = L.FLIGHTTIMER_ESTIMATES_DESC,
        added = "1.6.0",
    },
    {
        key = "landingSound", name = L.FLIGHTTIMER_LANDING_SOUND,
        description = L.FLIGHTTIMER_LANDING_SOUND_DESC, added = "0.9.0", changed = "1.6.0",
    },
    ns.Sounds.Option("landingSoundKind", { description = L.FLIGHTTIMER_LANDING_SOUND_KIND_DESC,
        requires = "landingSound", added = "1.6.0" }),
    -- The bar: its scale (Edit Mode's slider too), text, color, and box.
    ns.EditMode.ScaleOption(nil, { section = L.EDITMODE_SECTION }),
    ns.Fonts.TextOptions(nil, { section = L.EDITMODE_SECTION, requires = "bar", added = "1.11.0" }),
    {
        key = "barColor", name = L.FLIGHTTIMER_COLOR, description = L.FLIGHTTIMER_COLOR_DESC,
        section = L.EDITMODE_SECTION, added = "1.6.1",
        choices = {
            { "gold", L.FLIGHTTIMER_COLOR_GOLD },
            { "class", L.FLIGHTTIMER_COLOR_CLASS },
            { "blue", L.FLIGHTTIMER_COLOR_BLUE },
            { "green", L.FLIGHTTIMER_COLOR_GREEN },
            { "red", L.FLIGHTTIMER_COLOR_RED },
            { "purple", L.FLIGHTTIMER_COLOR_PURPLE },
            { "gray", L.FLIGHTTIMER_COLOR_GRAY },
        },
    },
    ns.Frames.BoxOptions("bar", { section = L.EDITMODE_SECTION, added = "1.10.0", style = { added = "1.11.0" } }),
})

-- The bar's colors: gold is the cast bar's, the others near Blizzard's own bars (mana, health).
local BAR_COLORS = {
    gold = { 1, 0.7, 0 },
    blue = { 0.2, 0.5, 1 },
    green = { 0.1, 0.75, 0.1 },
    red = { 0.85, 0.15, 0.15 },
    purple = { 0.64, 0.3, 0.9 },
    gray = { 0.6, 0.6, 0.6 },
}

local WIDTH, HEIGHT = 208, 16 -- about Blizzard's cast bar
-- The dark band behind the bar's empty part, at its darkest with no background at all, so the bar
-- and its text still read over the world. It fades out as the background reaches its default.
local BAND, BAND_GONE = 0.5, 80
local MARK_DROP = -3 -- how far the "~" before an estimate sits below the line's middle
local TOO_SHORT = 3 -- seconds; anything shorter wasn't a flight
local WAIT = 10 -- seconds to wait for a flight to start after asking for it
local LANDING = 5 -- seconds before landing that Sound on Landing plays

local clock = ns.Text.Clock

-- The flight points ----------------------------------------------------------------------------

-- Mainline's flight master API, at a flight master: slots are what the old API counts by, node
-- IDs are the game's own. Filled when the flight map opens.
local nodeOfSlot, slotOfNode, nameOfNode = {}, {}, {}
local current -- the node ID the flight master is at

local function readNodes()
    nodeOfSlot, slotOfNode, nameOfNode, current = {}, {}, {}, nil
    for _, node in ipairs((ns.Taxi.Nodes())) do
        if node.nodeID then
            if node.slotIndex then
                nodeOfSlot[node.slotIndex] = node.nodeID
                slotOfNode[node.nodeID] = node.slotIndex
            end
            nameOfNode[node.nodeID] = node.name
            if Enum.FlightPathState and node.state == Enum.FlightPathState.Current then
                current = node.nodeID
            end
        end
    end
end

-- The times ------------------------------------------------------------------------------------

local function key(from, to)
    return from .. ">" .. to
end

-- How long the flight from one node to another takes, in seconds, if it has been flown.
local function timed(from, to)
    return module.db.times[key(from, to)]
end

-- The flight points a flight from the flight master to a slot passes, from, each stop, then to,
-- as the flight master routes it, or nil when it can't say.
local function routeOf(slot, to)
    if not (slot and current and GetNumRoutes and TaxiGetNodeSlot) then
        return nil
    end
    local count = tonumber(GetNumRoutes(slot))
    if not count or count < 1 then
        return nil
    end
    local hops = { current }
    for hop = 1, count do
        local node = nodeOfSlot[TaxiGetNodeSlot(slot, hop, false)]
        if not node then
            return nil
        end
        hops[#hops + 1] = node
    end
    if hops[#hops] ~= to then
        return nil
    end
    return hops
end

-- How long the flight from the flight master to a node takes: the player's own time once it has
-- been flown, else the estimate from its route (Estimated Times). Also whether it's an estimate,
-- and whether that estimate is the rougher kind, for a flight with stops.
---@param from number the flight point flown from
---@param to number the flight point flown to
---@param slot? number its slot on the open flight map, when there is one
local function flightTime(from, to, slot)
    local seconds = timed(from, to)
    if seconds then
        return seconds, false, false
    end
    if not module.db.estimates then
        return nil
    end
    -- Without the flight master's route, only a direct path can be assumed: the game takes one
    -- when there is one.
    local estimate, direct = ns.Taxi.FlightEstimate(routeOf(slot, to) or { from, to })
    if estimate then
        return estimate, true, not direct
    end
end

-- The flight underway ---------------------------------------------------------------------------

-- { from, to, total, estimated, rough, name, asked, started, aborted, warned }, once one is asked
-- for, and `test` for Preview Flight's. `total` is the player's time or, with `estimated`, the
-- estimate (`rough` for a flight with stops).
local flight
local lastFlight -- { from, to, seconds } of the flight that last landed, for the public API

local bar, watcher

local function newBar(parent)
    -- The box Smart Buff's Reminder Button is drawn in, with the fill inside it: Blizzard's
    -- tooltip-style frame with the thin border (a tooltip's or the player frame's rim) and the
    -- dark, partly see-through background, each as Border, Border Style, Border Size, and
    -- Background Opacity say (paint). The bar's size is the same with or without.
    local frame = ns.Frames.StyledBox(parent)
    frame:SetSize(WIDTH, HEIGHT)
    -- No strata of its own: MEDIUM like Blizzard's cast bar, so windows draw over it.
    local fill = CreateFrame("StatusBar", nil, frame)
    fill:SetPoint("TOPLEFT", 4, -4)
    fill:SetPoint("BOTTOMRIGHT", -4, 4)
    fill:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    fill:SetMinMaxValues(0, 1)
    frame.fill = fill
    frame.band = fill:CreateTexture(nil, "BACKGROUND")
    frame.band:SetAllPoints(fill)
    frame.name = fill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.name:SetPoint("LEFT", 4, 0)
    frame.name:SetPoint("RIGHT", -44, 0)
    frame.name:SetJustifyH("LEFT")
    frame.name:SetWordWrap(false)
    frame.time = fill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.time:SetPoint("RIGHT", -4, 0)
    -- An estimate's "~" is a string of its own: the game's font draws it at the top of the
    -- line, so it sits lower here, level with the middle of the digits.
    frame.mark = fill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.mark:SetPoint("RIGHT", frame.time, "LEFT", 0, MARK_DROP)
    frame.mark:SetText(L.FLIGHTTIMER_ESTIMATE_MARK)
    frame.mark:Hide()
    frame:Hide()
    return frame
end

-- A bar's color, box, and text as the options say: the real one's, or the sample's on the
-- module's page.
local function style(bar)
    local color = BAR_COLORS[module.db.barColor]
    if module.db.barColor == "class" then
        local class = ns.Colors.Class("player")
        color = class and { class.r, class.g, class.b }
    end
    color = color or BAR_COLORS.gold
    bar.fill:SetStatusBarColor(color[1], color[2], color[3])
    local background = module.db.barBackground
    ns.Frames.StyleBox(bar, module.db.barBorder, background, module.db.barBorderStyle,
        module.db.barBorderSize)
    local band = BAND * (1 - min(background, BAND_GONE) / BAND_GONE)
    bar.band:SetColorTexture(0, 0, 0, band)
    bar.band:SetShown(band > 0)
    for _, text in ipairs({ bar.name, bar.time, bar.mark }) do
        ns.Fonts.Apply(text, nil, nil, module.db.outline, module.db.smooth)
    end
end

-- A bar as it looks part way through a flight, for Edit Mode and the module's page.
local function fillSample(f)
    f.name:SetText(L.FLIGHTTIMER_TITLE)
    f.fill:SetValue(0.6)
    f.time:SetText(clock(45))
    f.mark:Hide()
end

local function paint()
    style(bar)
end

module.preview = {
    stage = "frame",
    build = newBar,
    paint = function(stage)
        local sample = stage.sample
        sample:SetScale(module.db.scale / 100)
        style(sample)
        fillSample(sample)
    end,
}
ns.Fonts.Follow(module, function()
    if bar then
        paint()
    end
end)

local function place()
    bar:SetScale(module.db.scale / 100)
    ns.EditMode.Place(bar, module.db.x, module.db.y)
    paint()
end

local function fillTo(fraction)
    bar.fill:SetValue(fraction)
end

-- Stops timing and takes the bar down, unless Edit Mode is showing it for placing.
local function cancel()
    flight = nil
    wipe(module.db.resume)
    if watcher then
        watcher:Hide()
    end
    if bar and not ns.EditMode.IsActive() then
        bar:Hide()
    end
end

local function showFlight()
    local elapsed = GetTime() - flight.started
    bar.name:SetText(flight.name or "")
    if flight.total and not (flight.estimated and elapsed > flight.total) then
        local left = max(flight.total - elapsed, 0)
        fillTo(min(elapsed / flight.total, 1))
        bar.time:SetText(clock(left))
        bar.mark:SetShown(flight.estimated and true or false)
    else
        -- A flight not flown before, without an estimate or past it: the time so far.
        fillTo(1)
        bar.time:SetText(clock(elapsed))
        bar.mark:Hide()
    end
end

local function finish()
    if flight.started and not flight.aborted then
        local elapsed = GetTime() - flight.started
        if elapsed >= TOO_SHORT and flight.from and flight.to then
            module.db.times[key(flight.from, flight.to)] = floor(elapsed + 0.5)
        end
    end
    local landed = flight.started and not flight.test
    if landed then
        lastFlight = { from = flight.from, to = flight.to,
            seconds = floor(GetTime() - flight.started + 0.5) }
    end
    cancel()
    -- Landed: the public API's FLIGHT_ENDED (Current is nil again).
    if landed then
        ns.Providers.Changed("flights")
    end
end

-- The sound picked (the ready check's by default) on the Master channel, so it's heard with sound
-- effects off and, when Sound in Background is on, while tabbed out.
local function playLanding()
    ns.Sounds.Play(module.db.landingSoundKind)
end

-- Sound on Landing: once, a few seconds before a flight of known length lands. A flight too short
-- for that would play it at takeoff, so it stays quiet, and so does a rough estimate, which can
-- be off by more than those few seconds.
local function checkLanding(now)
    if flight.warned or flight.rough or not (flight.total and module.db.landingSound) then
        return
    end
    if flight.total <= LANDING * 2 then
        flight.warned = true
    elseif flight.total - (now - flight.started) <= LANDING then
        flight.warned = true
        playLanding()
    end
end

local function tick()
    if not flight then
        cancel()
        return
    end
    local now = GetTime()
    if flight.test then
        -- A made-up flight (Debug's Preview Flight): no taxi to watch, and nothing learned from it.
        if now - flight.started >= flight.total then
            cancel()
        elseif bar:IsShown() then
            showFlight()
        end
        return
    end
    if not flight.started then
        if UnitOnTaxi("player") then
            flight.started = now
            local saved = module.db.resume
            saved.from, saved.to, saved.name = flight.from, flight.to, flight.name
            saved.total, saved.estimated, saved.rough = flight.total, flight.estimated, flight.rough
            saved.at = time()
            if module.db.bar then
                bar:Show()
            end
            -- Took off: the public API's FLIGHT_STARTED.
            ns.Providers.Changed("flights")
        elseif now - flight.asked > WAIT then
            cancel() -- never took off
        end
        return
    end
    if not UnitOnTaxi("player") then
        finish()
        return
    end
    checkLanding(now)
    if bar:IsShown() then
        showFlight()
    end
end

-- Asking a flight master to go to a slot: what the flight is, before it starts.
local function onTake(slot)
    local to = nodeOfSlot[slot]
    if not (to and current) then
        flight = nil
        return
    end
    local total, estimated, rough = flightTime(current, to, slot)
    flight = {
        from = current, to = to, total = total, estimated = estimated, rough = rough,
        name = nameOfNode[to], asked = GetTime(),
    }
    watcher:Show()
end

-- Flights an NPC starts from its gossip, with no flight map and no TakeTaxiNode: the druids'
-- flights out of Moonglade (Data/PointsOfInterest.lua). Any option picked at one of them is taken
-- as asking for its flight; one that doesn't take off is dropped after WAIT, as at a flight master.
local gossipFlights = ns.GameData.New("gossipFlights", ns.Data.gossipFlights, { label = "Gossip flights" })

local function onGossipOption()
    local npc = ns.Units.NpcID(UnitGUID("npc"))
    local route = npc and gossipFlights:Get(npc)
    if not route or UnitOnTaxi("player") then
        return
    end
    local total, estimated, rough = flightTime(route.from, route.to)
    flight = {
        from = route.from, to = route.to, total = total, estimated = estimated, rough = rough,
        name = L[route.place], asked = GetTime(),
    }
    watcher:Show()
end

local function onEarlyLanding()
    if flight then
        flight.aborted = true -- the time to somewhere else says nothing about this flight
        if flight.started and not flight.test then
            module.db.resume.aborted = true
        end
    end
end

-- A loading screen ends any timing, except a reload or login while still on the same flight:
-- that one goes on from the clock time it took off at, so the reload's own seconds count too.
local function onEnteringWorld()
    local saved = module.db.resume
    local from, to, name, at = saved.from, saved.to, saved.name, saved.at
    local total, estimated, rough, aborted = saved.total, saved.estimated, saved.rough, saved.aborted
    cancel()
    local elapsed = from and to and UnitOnTaxi("player") and ns.Taxi.ResumeElapsed(at, total, time())
    if not elapsed then
        return
    end
    flight = {
        from = from, to = to, name = name, total = total, estimated = estimated, rough = rough,
        aborted = aborted, started = GetTime() - elapsed,
        -- Past the landing sound's moment already: not again.
        warned = total and total - elapsed <= LANDING or nil,
    }
    saved.from, saved.to, saved.name, saved.at = from, to, name, at
    saved.total, saved.estimated, saved.rough, saved.aborted = total, estimated, rough, aborted
    if module.db.bar then
        bar:Show()
        showFlight()
    end
    watcher:Show()
    ns.Providers.Changed("flights")
end

-- The flight map's tooltip ---------------------------------------------------------------------

local adding -- so showing the tooltip again for the new line doesn't add it again

-- The node a tooltip over the flight map is about: the new map's pins carry their node data; the
-- old map's buttons are the slot they're for.
local function nodeOfOwner(owner)
    local data = owner.taxiNodeData
    if data and data.nodeID then
        return data.nodeID
    end
    if owner.nodeID then
        return owner.nodeID
    end
    -- Only the old map's own buttons, TaxiButtonN: a bag slot or action button has an ID too.
    -- Found by name, not by parent: Blizzard makes them on TaxiRouteMap, but their template's own
    -- parent (TaxiFrame) wins, so GetParent isn't the frame they were made on (seen in game, build
    -- 70938, 2026-11-15).
    if TaxiFrame and TaxiFrame:IsShown() and owner.GetID then
        local slot = owner:GetID()
        if slot and _G["TaxiButton" .. slot] == owner then
            return nodeOfSlot[slot]
        end
    end
end

local function onTooltipShow(tooltip)
    if adding or not module.db.tooltip or tooltip ~= GameTooltip then
        return
    end
    if not ((FlightMapFrame and FlightMapFrame:IsShown()) or (TaxiFrame and TaxiFrame:IsShown())) then
        return
    end
    local owner = tooltip:GetOwner()
    local to = owner and nodeOfOwner(owner)
    if not (to and current) or to == current then
        return
    end
    local time, estimated = flightTime(current, to, slotOfNode[to])
    if not time then
        return
    end
    -- An estimate is named in the label, not marked with the bar's "~": in the tooltip's font the
    -- mark sits high beside the digits, and a piece of a line can't be moved down.
    local text = clock(time)
    adding = true
    local style = module.db.tooltipStyle
    if style == "line" or style == "gray" then
        local shade = style == "gray" and 0.5 or 1
        local line = estimated and L.FLIGHTTIMER_ESTIMATED_LINE or L.FLIGHTTIMER_TIME_LINE
        tooltip:AddLine(format(line, text), shade, shade, shade)
    else
        local label = estimated and L.FLIGHTTIMER_ESTIMATED or L.FLIGHTTIMER_TIME
        tooltip:AddDoubleLine(label, text, 1, 1, 1, 1, 1, 1)
    end
    tooltip:Show() -- to fit the new line
    adding = false
end

-- Edit Mode -------------------------------------------------------------------------------------

-- In Edit Mode the bar shows even when nobody is flying, so it can be placed.
local function sample(active)
    if flight and flight.started then
        return
    end
    if active then
        fillSample(bar)
        bar:Show()
    else
        bar:Hide()
    end
end

module.actions = {
    {
        name = L.FLIGHTTIMER_RESET_TIMES,
        button = L.FLIGHTTIMER_RESET_TIMES_BUTTON,
        description = L.FLIGHTTIMER_RESET_TIMES_DESC,
        confirm = L.FLIGHTTIMER_RESET_TIMES_CONFIRM,
        fn = function()
            module.db.times = {}
            ns.Print(L.FLIGHTTIMER_RESET_TIMES_DONE)
        end,
    },
}

-- Debug's Preview Flight: the bar counting down a made-up flight, to see it (or record it) without
-- a flight master. Ignored while a real flight is under way.
local TEST_LENGTH = 45
module.debugActions = {
    {
        name = L.FLIGHTTIMER_TEST, button = L.FLIGHTTIMER_TEST_BUTTON,
        description = L.FLIGHTTIMER_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS,
        fn = function()
            if not (bar and watcher) or (flight and not flight.test) then
                return
            end
            flight = { test = true, name = L.FLIGHTTIMER_TEST_PLACE, total = TEST_LENGTH,
                started = GetTime() }
            bar:Show()
            showFlight()
            watcher:Show()
        end,
    },
    {
        name = L.FLIGHTTIMER_CHECK, button = L.FLIGHTTIMER_CHECK_BUTTON,
        description = L.FLIGHTTIMER_CHECK_DESC, debugSection = L.DEBUG_SECTION_TOOLS,
        fn = function()
            local check = ns.Taxi.CheckEstimates(module.db.times)
            if not check then
                ns.Print(L.FLIGHTTIMER_CHECK_NONE)
                return
            end
            ns.Print(format(L.FLIGHTTIMER_CHECK_RESULT, check.count, check.median, check.worst,
                check.worstRoute, check.speed, ns.Taxi.SPEED))
        end,
    },
}

-- What the public API (API.lua) reads while the module is on.
local provider = {
    -- Seconds the flight between two flight point IDs takes, once it has been flown.
    Time = function(from, to)
        return timed(from, to)
    end,
    -- The flight underway: from and to node IDs, its length in seconds (nil the first time it's
    -- flown), the estimate it's counted down by instead the first time (nil without one), and the
    -- seconds since it took off. Nil when not flying.
    Current = function()
        if not (flight and flight.started) or flight.test then
            return nil
        end
        return { from = flight.from, to = flight.to,
            total = not flight.estimated and flight.total or nil,
            estimate = flight.estimated and flight.total or nil,
            elapsed = GetTime() - flight.started }
    end,
    -- Every flight flown: "from>to" -> seconds.
    AllTimes = function()
        return module.db.times
    end,
    -- The flight that last landed: from, to, and its seconds, or nil.
    Last = function()
        return lastFlight
    end,
}

function module:OnEnable()
    ns.Providers.Set("flights", provider)
    if not bar then
        bar = newBar(UIParent)
        watcher = ns.Frames.Watcher(self, 0.1, tick)
    end
    place()
    self:On("TAXIMAP_OPENED", readNodes)
    self:Hook("TakeTaxiNode", onTake)
    self:Hook("TaxiRequestEarlyLanding", onEarlyLanding)
    self:Hook(C_GossipInfo, "SelectOption", onGossipOption)
    self:Hook(C_GossipInfo, "SelectOptionByIndex", onGossipOption)
    self:Hook(GameTooltip, "Show", onTooltipShow)
    self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
    ns.EditMode.RegisterModule(self, bar, L.FLIGHTTIMER_TITLE, place, sample)
end

function module:OnDisable()
    ns.Providers.Set("flights", nil)
    if bar then
        ns.EditMode.Unregister(bar)
        cancel()
        bar:Hide()
    end
end

function module:OnOptionChanged(option)
    if option == "landingSoundKind" then
        playLanding() -- hear the one picked
    end
    if (option == "barColor" or option == "barBorder" or option == "barBorderStyle"
        or option == "barBorderSize" or option == "barBackground" or option == "outline"
        or option == "smooth") and bar then
        paint()
    end
    if option == "bar" and bar and not ns.EditMode.IsActive() then
        -- Turned on mid-flight, the bar shows for the rest of it.
        bar:SetShown(self.db.bar and flight and flight.started and true or false)
    end
end

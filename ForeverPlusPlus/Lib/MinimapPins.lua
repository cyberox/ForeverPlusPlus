-- Our own icons on the minimap at spots on the zone map: what the minimap shows right now (the
-- player's spot, how far it sees, and how it's turned), and turning a spot on the map into a spot
-- on the minimap and back. Exact through moving, turning, and zooming, since it's worked out from
-- the player's own position rather than read from the minimap. And its shape: round, or square
-- while an addon says so, with word to whoever places buttons on its edge when that changes. Whether
-- a farming HUD (ForeverFarmHUD, FarmHud) has taken the minimap into the middle of the screen, with
-- word when it does and lets go. Also the tracking menu's entries and the gold ring around an icon.
-- And layers (NewLayer): a module's icons near the player, drawn from those spots each frame they
-- could have moved, in a pool of frames over the minimap that take no mouse. Nothing is listened
-- to, and no frame made, until a module first asks.
--
-- The names of the game's dots under the mouse aren't readable: since build 70959 the minimap's
-- mouseover (C_TooltipInfo.GetMinimapMouseover and the tooltip it fills) is secret.
local _, ns = ...

local sin, cos, pairs, ipairs, next, type = math.sin, math.cos, pairs, ipairs, next, type
local abs, max, sqrt, _G, sort, setmetatable = math.abs, math.max, math.sqrt, _G, table.sort, setmetatable
local Minimap, GetCVarBool, GetPlayerFacing, GetUnitSpeed = Minimap, GetCVarBool, GetPlayerFacing, GetUnitSpeed
local C_Minimap, GetCursorPosition, CreateFrame = C_Minimap, GetCursorPosition, CreateFrame

local readable = ns.IsReadable

local MinimapPins = {}
ns.MinimapPins = MinimapPins

local rotating -- the rotateMinimap setting, nil until read and again after a CVar changes
local listening = false

---Whether the minimap turns with the player (Blizzard's Rotate Minimap setting).
---@return boolean
function MinimapPins.Rotating()
    if not listening then
        listening = true
        ns.On("CVAR_UPDATE", function()
            rotating = nil
        end)
    end
    if rotating == nil then
        rotating = GetCVarBool("rotateMinimap") and true or false
    end
    return rotating
end

local view = {}

---What the minimap shows right now: `mapID` (the map the player is on) and `x`, `y` (their spot on
---it, 0 to 1), the map's `width` and `height` in yards, `half` (half the minimap's width), `scale`
---(minimap units per yard), and `angle` (what the minimap is turned by, 0 unless it rotates). Nil
---when any of it can't be read, as in an instance. With `mapID`, on that map (one the player is
---on, such as the zone above a district) instead of the one they're on. The same table every
---call, filled anew, so read it right away rather than keeping it.
---@param mapID? number
---@return table? view
function MinimapPins.View(mapID)
    local x, y
    mapID, x, y = ns.WorldMap.PlayerPosition(mapID)
    if not mapID then
        return nil
    end
    local width, height = ns.WorldMap.Size(mapID)
    if not width then
        return nil
    end
    local radius = C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
    if not (radius and ns.IsNumber(radius) and radius > 0) then
        return nil
    end
    local angle = 0
    if MinimapPins.Rotating() then
        angle = GetPlayerFacing and GetPlayerFacing()
        if not (angle and readable(angle)) then
            return nil
        end
    end
    view.mapID, view.x, view.y, view.width, view.height = mapID, x, y, width, height
    view.half = Minimap:GetWidth() / 2
    view.scale = view.half / radius
    view.angle = angle
    return view
end

---A spot on the view's map as minimap units right and up of the minimap's center.
---@param v table a view
---@param x number
---@param y number
---@return number right
---@return number up
function MinimapPins.ToMinimap(v, x, y)
    local east = (x - v.x) * v.width * v.scale
    local north = (v.y - y) * v.height * v.scale
    local c, s = cos(v.angle), sin(v.angle)
    return east * c + north * s, north * c - east * s
end

---How many yards a spot on the view's map is from the player.
---@param v table a view
---@param x number
---@param y number
---@return number yards
function MinimapPins.Yards(v, x, y)
    local east, south = (x - v.x) * v.width, (y - v.y) * v.height
    return sqrt(east * east + south * south)
end

---Minimap units right and up of the minimap's center as a spot on the view's map.
---@param v table a view
---@param right number
---@param up number
---@return number x
---@return number y
function MinimapPins.FromMinimap(v, right, up)
    local c, s = cos(v.angle), sin(v.angle)
    local east, north = right * c - up * s, right * s + up * c
    return v.x + east / (v.width * v.scale), v.y - north / (v.height * v.scale)
end

---Where the mouse is, as minimap units right and up of the minimap's center.
---@return number right
---@return number up
function MinimapPins.CursorOffset()
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = Minimap:GetCenter()
    return x / scale - (cx or 0), y / scale - (cy or 0)
end

---Whether the minimap is square: an addon that squares it (Square Minimap, or another) says so
---with the global GetMinimapShape, the convention minimap button libraries read; Blizzard's is
---round and defines none.
---@return boolean
function MinimapPins.Square()
    local shape = _G.GetMinimapShape and _G.GetMinimapShape()
    return shape == "SQUARE"
end
local square = MinimapPins.Square

local shapeListeners = {} -- fn -> true

---Calls `fn()` whenever the minimap's shape changes, as ShapeChanged says, while `on`.
---@param fn fun()
---@param on boolean
function MinimapPins.OnShapeChanged(fn, on)
    shapeListeners[fn] = on and true or nil
end

---Says the minimap's shape changed (GetMinimapShape answers something new): our listeners put
---their buttons on the new edge, and so does LibDBIcon, another addon's library for minimap
---buttons, which reads the shape only when a button moves. Setting its radius to what it is
---places every one of its buttons again.
function MinimapPins.ShapeChanged()
    for fn in pairs(shapeListeners) do
        fn()
    end
    local LibStub = _G.LibStub
    local icons = type(LibStub) == "table" and LibStub("LibDBIcon-1.0", true)
    if icons and icons.SetButtonRadius and ns.IsNumber(icons.radius) then
        icons:SetButtonRadius(icons.radius)
    end
end

---Whether a spot right and up of the minimap's center is on the minimap, at least `inset` units
---inside its edge: within its circle, or its square when an addon has made it square.
---@param right number
---@param up number
---@param inset? number
---@return boolean
function MinimapPins.Inside(right, up, inset)
    local radius = Minimap:GetWidth() / 2 - (inset or 0)
    if square() then
        return abs(right) <= radius and abs(up) <= radius
    end
    return right * right + up * up <= radius * radius
end

---The spot on the minimap's edge, `inset` units inside it, toward a spot right and up of its
---center that's past it: for a node kept at the edge.
---@param right number
---@param up number
---@param inset? number
---@return number right
---@return number up
function MinimapPins.ToEdge(right, up, inset)
    local radius = Minimap:GetWidth() / 2 - (inset or 0)
    if square() then
        local far = max(abs(right), abs(up))
        if far == 0 then
            return 0, 0
        end
        return right * radius / far, up * radius / far
    end
    local length = sqrt(right * right + up * up)
    if length == 0 then
        return 0, 0
    end
    return right * radius / length, up * radius / length
end

---Calls `fn(info, index)` for each entry of the minimap's tracking menu (Find Herbs, a hunter's
---tracks, the town filters): `info.spellID`, `info.active`, `info.type`. Nothing on a client
---without the list. GetTrackingInfo has no secret values.
---@param fn fun(info: table, index: number)
function MinimapPins.EachTracking(fn)
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then
        return
    end
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local info = C_Minimap.GetTrackingInfo(i)
        if type(info) == "table" then
            fn(info, i)
        end
    end
end

-- Farming HUDs -----------------------------------------------------------------------------------
-- ForeverFarmHUD and FarmHud take Blizzard's minimap itself into a big see-through map in the middle
-- of the screen while their HUD is on: they make it a child of their own frame, size and center it
-- there, and put it all back when it's turned off. Whatever is the minimap's child or anchored to
-- it goes along. Icons on the map (our gathering nodes) belong there; buttons on its edge and art
-- around it don't, and nothing of ours should move or mask the map while a HUD has it.
-- - ForeverFarmHUD (1.2.21, UI.lua): its frame is ForeverFarmHUD_HUD. It hides Blizzard's frames
--   around the map by name, and other addons' only with its "Hide third-party minimap overlays"
--   option (off by default), by their names (LibDBIcon10_*, and a few addons'). Ours have none.
-- - FarmHud (Hizuro's, which says it runs on Forever): its frame is FarmHud. It moves every other
--   child of the minimap to a stand-in frame left where the map was, so those stay at home.
-- Both call the minimap's methods from its metatable, so a hook on its SetParent never fires, but
-- both hide the map before moving it and show it after, each way, so OnShow and OnHide say when.
local HUDS = { "ForeverFarmHUD_HUD", "FarmHud" } -- the HUD frames' global names

---Whether a farming HUD holds the minimap now. With `frame`, only while that frame of ours is
---still the minimap's child, so goes with it into the HUD (FarmHud leaves the minimap's children at
---home instead).
---@param frame? table
---@return boolean
function MinimapPins.InHUD(frame)
    local parent = Minimap:GetParent()
    if not parent or (frame and frame:GetParent() ~= Minimap) then
        return false
    end
    for _, name in ipairs(HUDS) do
        local hud = _G[name]
        if hud and parent == hud then
            return true
        end
    end
    return false
end

local hudListeners = {} -- fn -> true
local inHUD = false
local hooked, checking = false, false

-- Whether a HUD took the minimap or let it go since the last look: word to the listeners if so.
function MinimapPins.CheckHUD()
    checking = false
    local now = MinimapPins.InHUD()
    if now ~= inHUD then
        inHUD = now
        for fn in pairs(hudListeners) do
            fn()
        end
    end
end

---Calls `fn()` whenever a farming HUD takes the minimap or lets it go, while `on`. The minimap is
---watched from the first call on; a hook can't come off, so it only checks while no one listens.
---@param fn fun()
---@param on boolean
function MinimapPins.OnHUDChanged(fn, on)
    if on and not next(hudListeners) then
        -- Read again, since nothing kept it up to date while no one listened.
        inHUD = MinimapPins.InHUD()
    end
    hudListeners[fn] = on and true or nil
    if on and not hooked then
        hooked = true
        -- A frame later, once the HUD has finished moving the map.
        local function changed()
            if next(hudListeners) and not checking then
                checking = true
                C_Timer.After(0, MinimapPins.CheckHUD)
            end
        end
        Minimap:HookScript("OnShow", changed)
        Minimap:HookScript("OnHide", changed)
    end
end

-- The ring ---------------------------------------------------------------------------------------
-- The gold ring of the minimap's tracking button, which Blizzard also puts around a 24 pixel spec
-- icon (ItemDisplay.xml): the 64 pixel file with the icon's center 19 right and 18 down of its
-- corner. Scaled to the icon it's around.
local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"
local RING_ICON, RING_FILE, RING_X, RING_Y = 24, 64, 19, 18

---A gold ring for an icon on `frame`, placed with PlaceRing.
---@param frame table
---@return table texture
function MinimapPins.NewRing(frame)
    local ring = frame:CreateTexture(nil, "OVERLAY")
    ring:SetTexture(RING)
    return ring
end

---Puts a ring around `icon`, an icon frame or texture `size` pixels across.
---@param ring table
---@param icon table
---@param size number
function MinimapPins.PlaceRing(ring, icon, size)
    local k = size / RING_ICON
    ring:SetSize(RING_FILE * k, RING_FILE * k)
    ring:ClearAllPoints()
    ring:SetPoint("TOPLEFT", icon, "CENTER", -RING_X * k, RING_Y * k)
end

---A function that says whether icons on the minimap could have moved since it was last called:
---the player is moving, or turning while the minimap rotates. While they stand still the icons
---stay where they were, so a module can skip drawing them. Each caller makes its own, since it
---remembers the facing it last saw. On a boat the speed reads 0, so it says no there.
---@return fun(): boolean
function MinimapPins.NewMotion()
    local lastFacing
    return function()
        local speed = GetUnitSpeed and GetUnitSpeed("player")
        if not (ns.IsNumber(speed) and speed == 0) then
            return true
        end
        if MinimapPins.Rotating() then
            local facing = GetPlayerFacing and GetPlayerFacing()
            -- A facing that can't be read isn't kept, so the next comparison is never with a secret.
            if not (facing and readable(facing)) then
                lastFacing = nil
                return true
            elseif facing ~= lastFacing then
                lastFacing = facing
                return true
            end
        end
        return false
    end
end

-- Layers -----------------------------------------------------------------------------------------
-- A module's icons on the minimap, each drawn from its spot on the zone map and the player's own,
-- so they're exact through moving, turning, and zooming. Which icons are near is worked out again
-- each second, after a zoom, a change of shape, a farming HUD taking the minimap or letting it go,
-- and when the module says so (Refresh); their spots on the minimap every frame while the player
-- moves or turns, and not at all while they stand still.
--
-- The icons take no mouse, so the mouse always reaches the minimap: its own tooltip, its clicks
-- and pings, and the game's dots (a node, a party member, a quest giver) under ours. A module
-- that wants a tooltip on its icons adds to the minimap's (Gathering Map's, by the cursor's spot).
--
-- Every layer's frame is a child of the minimap, so a farming HUD that takes the minimap takes our
-- icons with it, and its pins are anchored to the minimap itself, so they stay on it under a HUD
-- that leaves the minimap's children at home (FarmHud).

local NEAR = 1.5 -- icons this many minimap radii away are followed, so one walked toward appears
local REFRESH = 1 -- seconds between looks for the icons near the player
local OVERLAP = 0.75 -- icons closer than this share of their size overlap: only the first shows

local Layer = {}
Layer.__index = Layer

local function byFar(a, b)
    return a.far2 < b.far2
end

---Looks for the layer's icons near the player on view `v`, nearest first, so where icons overlap
---the one nearest the player is the one drawn. No frames: the tests call it.
---@param v table a view
function Layer:Find(v)
    local reach = v.half * (self.def.near or NEAR)
    self.reach2, self.v, self.count = reach * reach, v, 0
    self.def.find(v, self.add)
    local found = self.found
    for i = self.count + 1, #found do
        found[i] = nil
    end
    sort(found, byFar)
    self.mapID = v.mapID
end

-- Whether a spot is on an icon already placed this frame.
local function overlaps(spots, right, up, count, gap)
    for i = 1, count, 2 do
        local dr, du = spots[i] - right, spots[i + 1] - up
        if dr * dr + du * du < gap * gap then
            return true
        end
    end
    return false
end

---Calls `fn(item, right, up, state, i)` for each icon found that's drawn now on view `v`, nearest
---first, at `size` pixels: on the minimap (or where the layer's `place` puts it), and not on an
---icon placed before it, `i` counting them. Returns how many. No frames: the tests call it.
---@param v table a view
---@param size number
---@param fn fun(item: any, right: number, up: number, state: any, i: number)
---@return number count
function Layer:Each(v, size, fn)
    local def, spots = self.def, self.spots
    local place, inset = def.place, size / 2
    local gap = def.overlap ~= false and size * (def.overlap or OVERLAP)
    local shown, count = 0, 0
    for i = 1, #self.found do
        local entry = self.found[i]
        local right, up = MinimapPins.ToMinimap(v, entry.x, entry.y)
        local state
        if place then
            right, up, state = place(v, entry.item, entry.x, entry.y, right, up, size)
        elseif not MinimapPins.Inside(right, up, inset) then
            right = nil
        end
        if right and not (gap and overlaps(spots, right, up, count, gap)) then
            spots[count + 1], spots[count + 2] = right, up
            count = count + 2
            shown = shown + 1
            fn(entry.item, right, up, state, shown)
        end
    end
    return shown
end

local function hidePins(layer, from)
    local pins = layer.pins
    for i = from, #pins do
        local pin = pins[i]
        if pin.item ~= nil then
            pin.item = nil
            pin:Hide()
        end
    end
end

local function getPin(layer, i)
    local pin = layer.pins[i]
    if not pin then
        pin = CreateFrame("Frame", nil, layer.frame)
        pin:EnableMouse(false)
        -- A level of its own over a few, so each pin draws whole, its art and anything on it (a
        -- ring), over the one before: at one level the game draws every pin's art before every
        -- ring, and a neighbor's ring could land between a pin's icon and its ring (in game,
        -- 2026-11-07). Only a few, so many pins can't climb over the minimap's own buttons.
        pin:SetFrameLevel(layer.frame:GetFrameLevel() + 1 + (i - 1) % (layer.def.levels or 12))
        local texture = pin:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints()
        pin.texture = texture
        layer.pins[i] = pin
    end
    return pin
end

-- Draws an icon for each one found that's drawn now. A pin is styled again only when it shows
-- another item, its state changed, or the layer asked (`restyle`), and moved only when its spot
-- changed.
local function draw(layer, v)
    local def = layer.def
    if def.prepare then
        def.prepare(v)
    end
    local size, restyle = def.size(), layer.restyle
    local shown = layer:Each(v, size, function(item, right, up, state, i)
        local pin = getPin(layer, i)
        if restyle or pin.item ~= item or pin.state ~= state then
            pin.item, pin.state = item, state
            def.style(pin, item, state, size)
            pin:Show()
            pin.right = nil
        end
        if pin.right ~= right or pin.up ~= up then
            pin.right, pin.up = right, up
            pin:SetPoint("CENTER", Minimap, "CENTER", right, up)
        end
    end)
    hidePins(layer, shown + 1)
end

local function update(layer, elapsed)
    layer.sinceRefresh = layer.sinceRefresh + elapsed
    local due = layer.sinceRefresh >= REFRESH
    if not (due or layer.redraw or layer.moved()) then
        return
    end
    local v = MinimapPins.View(layer.def.mapID and layer.def.mapID())
    if not v then
        hidePins(layer, 1)
        return
    end
    if due or layer.redraw or v.mapID ~= layer.mapID then
        layer.sinceRefresh = 0
        layer:Find(v)
        -- What decides an icon's look can change with time (a node gathered lately fades): each
        -- look for icons styles them again.
        layer.restyle = true
    end
    draw(layer, v)
    layer.redraw, layer.restyle = false, false
end

---A layer of `module`'s icons on the minimap (see Layers above). It draws nothing until Enable,
---and turns off by itself when its module (or part) does. `def`:
--- - `find(v, add)`: calls `add(item, x, y)` for each icon there could be on view `v`'s map
---   (`v.mapID`), `x` and `y` its spot there (0 to 1). `item` is the module's own (a table it keeps,
---   which the layer never writes to).
--- - `style(pin, item, state, size)`: sets a pin's look, its art in `pin.texture` (as
---   ns.MapPins.SetArt takes it) and its size.
--- - `size()`: the icons' size in pixels, for how far inside the edge one must be and how close
---   two may be.
--- - `place(v, item, x, y, right, up, size)`, optional: where an icon is drawn, `right, up, state`
---   (`state` anything its style goes by), or nil to leave it out. Without it, an icon is drawn
---   where it is when it's on the minimap.
--- - `prepare(v)`, optional: called before each frame's drawing, to read the module's settings once.
--- - `mapID()`, optional: the map to look on (one the player is on), else the player's.
--- - `level` (frame levels over the minimap, 1), `levels` (how many the pins spread over, 12),
---   `near` (minimap radii followed, 1.5), `overlap` (a share of the size, 0.75, or false).
---@param module table
---@param def table
---@return table layer
function MinimapPins.NewLayer(module, def)
    local layer = setmetatable({
        module = module, def = def, pins = {}, found = {}, spots = {}, count = 0,
        sinceRefresh = REFRESH, redraw = true, restyle = true, moved = MinimapPins.NewMotion(),
    }, Layer)
    -- What `def.find` calls: keeps an icon within reach, in a record reused from look to look.
    layer.add = function(item, x, y)
        local right, up = MinimapPins.ToMinimap(layer.v, x, y)
        local far2 = right * right + up * up
        if far2 <= layer.reach2 then
            local count = layer.count + 1
            layer.count = count
            local entry = layer.found[count]
            if not entry then
                entry = {}
                layer.found[count] = entry
            end
            entry.item, entry.x, entry.y, entry.far2 = item, x, y, far2
        end
    end
    layer.changed = function()
        layer:Refresh()
    end
    -- Core cancels a module's timers when it turns off (Frames.Timer): this is one of them.
    local timers = module.timers
    if not timers then
        timers = {}
        module.timers = timers
    end
    timers[#timers + 1] = layer
    return layer
end

---Draws the layer's icons, looking for them anew; again while on, it looks again and styles every
---icon anew, as after one of the module's settings changes.
function Layer:Enable()
    if not self.frame then
        self.frame = CreateFrame("Frame", nil, Minimap)
        self.frame:SetAllPoints(Minimap)
        self.frame:SetFrameLevel(Minimap:GetFrameLevel() + (self.def.level or 1))
        self.frame:EnableMouse(false)
        local layer = self
        -- Timed while the Profiler records, as the module's own code.
        self.update = ns.Profiler.Wrap(self.module, function(_, elapsed)
            update(layer, elapsed)
        end)
    end
    if not self.enabled then
        self.enabled = true
        self.frame:SetScript("OnUpdate", self.update)
        self.frame:Show()
        self.module:On("MINIMAP_UPDATE_ZOOM", self.changed)
        MinimapPins.OnShapeChanged(self.changed, true)
        MinimapPins.OnHUDChanged(self.changed, true)
    end
    self.redraw, self.restyle = true, true
end

---Takes the layer's icons off the minimap, and stops looking for them.
function Layer:Disable()
    if not self.enabled then
        return
    end
    self.enabled = false
    self.frame:SetScript("OnUpdate", nil)
    self.frame:Hide()
    hidePins(self, 1)
    self.found, self.count, self.mapID = {}, 0, nil
    self.module:Off("MINIMAP_UPDATE_ZOOM", self.changed)
    MinimapPins.OnShapeChanged(self.changed, false)
    MinimapPins.OnHUDChanged(self.changed, false)
end

-- Core's name for it, when the module turns off.
Layer.Cancel = Layer.Disable

---Enable or Disable.
---@param on any
function Layer:Set(on)
    if on then
        self:Enable()
    else
        self:Disable()
    end
end

---Looks for the icons again and styles them anew on the next frame, while the layer is on.
function Layer:Refresh()
    if self.enabled then
        self.redraw, self.restyle = true, true
    end
end

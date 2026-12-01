-- Our own icons on the minimap at spots on the zone map: what the minimap shows right now (the
-- player's spot, how far it sees, and how it's turned), and turning a spot on the map into a spot
-- on the minimap and back. Exact through moving, turning, and zooming, since it's worked out from
-- the player's own position rather than read from the minimap. And its shape: round, or square
-- while an addon says so, with word to whoever places buttons on its edge when that changes. Whether
-- a farming HUD (ForeverFarmHUD, FarmHud) has taken the minimap into the middle of the screen, with
-- word when it does and lets go. Also the tracking menu's entries and the gold ring around an icon.
-- Nothing is listened to until a module first asks.
--
-- The names of the game's dots under the mouse aren't readable: since build 70959 the minimap's
-- mouseover (C_TooltipInfo.GetMinimapMouseover and the tooltip it fills) is secret.
local _, ns = ...

local sin, cos, pairs, ipairs, next, type = math.sin, math.cos, pairs, ipairs, next, type
local abs, max, sqrt, _G = math.abs, math.max, math.sqrt, _G
local Minimap, GetCVarBool, GetPlayerFacing, GetUnitSpeed = Minimap, GetCVarBool, GetPlayerFacing, GetUnitSpeed
local C_Minimap, GetCursorPosition = C_Minimap, GetCursorPosition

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

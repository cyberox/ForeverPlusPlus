-- Gathering Map's icons on the minimap: the nodes near the player, a layer of Lib/MinimapPins.lua,
-- which keeps them exact through moving, turning, and zooming, and looks for the nodes near again
-- each second, after a zoom, and when a node is gathered. The icons take no mouse: the minimap's
-- own tooltip and Shift+right-click cover them (GatheringMap.lua).
local _, ns = ...

local pairs, select = pairs, select

local module = ns.modules.GatheringMap
local internal = module.internal
local MinimapPins = ns.MinimapPins
local Inside = MinimapPins.Inside
local Distance = ns.Gathering.Distance

local look = {} -- filled by internal.Look for each pin

-- The settings each frame's drawing goes by, read once before it.
local nearby, nearYards, edge

-- Sets a pin's look for `node`: the same as on the world map, at the minimap's size. Near the
-- player (`close`, with Show Nodes As set to Empty Rings Near You or Empty Rings Everywhere), the
-- ring alone, so the game's own dot shows inside it when the node is there.
local function style(pin, node, close, size)
    internal.Look(node, look, "minimap")
    if close then
        internal.Hollow(look)
    end
    -- Near the player, the ring at Empty Ring Opacity; else a node just gathered at Just Gathered
    -- Opacity; else the minimap's Opacity.
    local db = module.db
    look.alpha = close and db.ringAlpha / 100 or look.just and select(2, internal.JustLook("minimap"))
        or db.minimapAlpha / 100
    ns.MapPins.SetArt(pin, look)
    pin:SetSize(size, size)
    if pin.ring then
        MinimapPins.PlaceRing(pin.ring, pin, size)
    end
end

-- Where a node's icon is drawn. Anywhere on the minimap (Show Nodes As's Empty Rings Everywhere),
-- or within its yards of the player, a herb or vein is an empty ring or hidden, as GatherLite does
-- close up: only the game's own dot can say whether a node is there now, so ours leaves room for
-- it. A chest or a pool keeps its icon close up: the game draws no dot for it to show in a ring
-- (only a dwarf's Find Treasure does, for chests).
local function place(v, node, x, y, right, up, size)
    local inset = size / 2
    local close = (node.kind == "herb" or node.kind == "ore") and (nearby == "all" or (nearby ~= "show"
        and Distance(x, y, v.x, v.y, v.width, v.height) <= nearYards))
    local inside = Inside(right, up, inset)
    -- Keep at the Edge: a node past the minimap's edge sits on it, toward where it is.
    if not inside and edge and not close then
        right, up = MinimapPins.ToEdge(right, up, inset)
        inside = true
    end
    if inside and not (close and nearby == "hide") then
        return right, up, close
    end
end

local layer = MinimapPins.NewLayer(module, {
    mapID = internal.ZoneMap,
    level = 4,
    find = function(v, add)
        local list = module.db.nodes[v.mapID]
        if not list then
            return
        end
        local shown = internal.ShownOnMinimap
        for _, node in pairs(list) do
            if shown(node) then
                add(node, node.x, node.y)
            end
        end
    end,
    prepare = function()
        local db = module.db
        nearby, nearYards, edge = db.nearby, db.nearYards, db.minimapEdge
    end,
    size = function()
        return module.db.minimapSize
    end,
    place = place,
    style = style,
})

local function apply()
    layer:Set(module.enabled and module.db.minimap)
end

internal.EnableMinimap = apply
internal.DisableMinimap = apply

-- A new node, or an option: look for nodes and draw again.
internal.OnChanged(function()
    if module.enabled then
        apply()
    end
end)

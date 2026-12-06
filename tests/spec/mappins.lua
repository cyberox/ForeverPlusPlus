-- MapPins: the size, opacity, and continent options every module with map icons shares. The rest
-- of the file is frames.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same
local L = ns.L

T.load("Lib/Frames", ns) -- the size slider is Frames.ScaleOption
T.load("Lib/MapPins", ns)
local MapPins = ns.MapPins

same(MapPins.SizeOption("mapSize", { section = "World Map" }), {
    key = "mapSize", name = L.MAPPINS_SIZE, description = L.MAPPINS_SIZE_DESC, section = "World Map",
    min = 50, max = 200, step = 10, format = "%d%%",
}, "mappins: the size slider")
same(MapPins.OpacityOption("mapAlpha", { section = "World Map" }), {
    key = "mapAlpha", name = L.MAPPINS_OPACITY, description = L.MAPPINS_OPACITY_DESC, section = "World Map",
    min = 10, max = 100, step = 5, format = "%d%%",
}, "mappins: the opacity slider")
same(MapPins.ContinentOption("mapContinents"), {
    key = "mapContinents", name = L.MAPPINS_CONTINENTS, description = L.MAPPINS_CONTINENTS_DESC,
}, "mappins: the continent checkbox, with no section")

local size = MapPins.SizeOption("size", { section = "Pins", requires = "pins", added = "1.7.0", description = "Pins." })
eq(size.requires, "pins", "mappins: extra fields are added")
eq(size.added, "1.7.0", "mappins: every one of them")
eq(size.description, "Pins.", "mappins: extra replaces the description")
eq(size.name, L.MAPPINS_SIZE, "mappins: and leaves the name it didn't give")
eq(size.max, 200, "mappins: and the range")
eq(MapPins.OpacityOption("alpha", { name = "Solid" }).name, "Solid", "mappins: extra replaces the name")
eq(MapPins.ContinentOption("worldMap", { section = "Pins", requires = "pins" }).requires, "pins",
    "mappins: the checkbox takes extra too")
eq(MapPins.SizeOption("a").name ~= nil and MapPins.SizeOption("a") ~= MapPins.SizeOption("a"), true,
    "mappins: each call builds its own table")

-- A layer's options: its checkbox, then Icon Size, Opacity, and On Continent Maps under it.
local function keys(list)
    local out = {}
    for i, option in ipairs(list) do
        out[i] = option.key .. (option.requires and ("<" .. option.requires) or "")
    end
    return table.concat(out, " ")
end
local layer = MapPins.LayerOptions({ key = "pins", name = "Pins", slider = "size" }, {
    section = "Pins", added = "1.7.0",
    continents = { key = "world", description = "Zones." }, opacity = "alpha", size = "size",
})
eq(keys(layer), "pins size<pins alpha<pins world<pins", "layer: the one order, nested under the checkbox")
eq(layer[1].slider .. layer[1].section .. layer[2].section .. layer[4].added, "sizePinsPins1.7.0",
    "layer: the shared fields on all, the checkbox's own kept")
eq(layer[4].description .. "|" .. layer[3].name, "Zones.|" .. L.MAPPINS_OPACITY,
    "layer: an option's own fields, and the shared names otherwise")
eq(keys(MapPins.LayerOptions("capitals", { size = "capitalSize", continents = "capitalsWorld" })),
    "capitalSize<capitals capitalsWorld<capitals", "layer: a checkbox listed elsewhere, and only what it has")
eq(MapPins.LayerOptions({ key = "a", added = "1.0.0" }, { added = "2.0.0", size = "s" })[1].added, "1.0.0",
    "layer: the checkbox's own field wins")

-- Spread: one icon for each group of spots close together, on a 1000 by 500 pixel map.
local spots = {
    { x = 0.110, y = 0.101 }, { x = 0.114, y = 0.102 }, { x = 0.118, y = 0.104 }, -- one square of 32
    { x = 0.5, y = 0.5 },
    { x = 0.128, y = 0.101 }, -- the next square over, but within 16 of the first group's spot
    { x = 0.9, y = 0.9 },
}
local groups = MapPins.Spread(spots, 1000, 500, 32)
eq(#groups, 3, "mappins: Spread groups spots close together")
eq(groups[1].point, spots[2], "mappins: Spread stands a group at its point nearest its middle")
eq(#groups[1].points, 4, "mappins: Spread joins a group cut in two by a square's edge")
eq(groups[2].point == spots[4] and groups[3].point == spots[6], true, "mappins: Spread keeps the order spots came in")
groups = MapPins.Spread(spots, 1000, 500, 32, 2)
eq(#groups, 2, "mappins: Spread with a limit makes the squares bigger until it fits")
eq(#MapPins.Spread(spots, 1000, 500), 6, "mappins: Spread without spacing is a group for every spot")
eq(#MapPins.Spread({}, 1000, 500, 32, 3), 0, "mappins: Spread of nothing")

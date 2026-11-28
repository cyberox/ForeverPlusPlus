-- Zone Crossings kept by hand, over the arrows tools/datagen works out from the map files
-- (Lib/Generated/ZoneCrossings.lua, never edited by hand). Points of Interest takes the `drop`
-- rows out of the generated list and puts the `add` rows in, so a new build's list is mended
-- here and not in the generator's output.
--
-- An arrow is { x, y, map it leads to, angle }: x and y in percent of the zone's map, and the
-- angle the way it points, in degrees counterclockwise from north (up on the map), as the
-- generated rows are. A fifth field of 1 would mark a rough path.
--
-- Where each row is from is said beside it. "From the map files" means the terrain and building
-- files of build 1.60.1.71139 as tools/datagen reads them, or one of the client's tables. An
-- "estimate" is our own reading of those files where they don't say it outright: check it in
-- game. Debug's Zone Crossing Row button prints a row for the spot the player stands on.
local _, ns = ...

ns.Data = ns.Data or {}

ns.Data.zoneCrossings = {
    -- Arrows the generator can't find: a city gate is a hole in the ground under a building, a
    -- portal is no ground at all, and a pass steeper than its limit isn't a way to it.
    add = {
        [1426] = { -- Dun Morogh
            -- Ironforge's gate. From the map files: the road from Kharanos climbs to the hole cut
            -- in the ground for the city's building at 53.6, 34.4, and the arrow stands back down
            -- that road as a generated one would.
            { 52.3, 35.6, 1455, 301 },
        },
        [1455] = { -- Ironforge
            -- The same gate on the city's own map, where its place in the world (UiMapAssignment)
            -- puts the end of Dun Morogh's road at 15.7, 82.9; the arrow is set inside it, on the
            -- way out. An estimate: the city's inside isn't in the map files.
            { 18.5, 80.5, 1426, 121 },
        },
        [1420] = { -- Tirisfal Glades
            -- The Ruins of Lordaeron's gate, the way down to the Undercity. From the map files:
            -- the road from Brill ends at 61.9, 66.0, at the hole cut for the ruins (60.2 to 64.2
            -- across, 66 to 76 down). The road there is crowded: the two zeppelin towers north
            -- of the gate, and a spirit healer and the Ruins of Lordaeron's entrance south of
            -- it, leave no room for an arrow on it, so this one stands west of the road, clear
            -- of all four, and points at the gate. The spot beside the road is an estimate.
            { 59.0, 63.6, 1458, 240 },
        },
        [1458] = { -- Undercity
            -- The same gate on the Undercity's map, whose blank top is the courtyard above: the
            -- end of Tirisfal's road is 66.4, 4.5 there. An estimate, set just inside it.
            { 66.4, 7.5, 1420, 0 },
        },
        [1457] = { -- Darnassus
            -- The portal to Rut'theran Village, on Teldrassil's map. From the client's
            -- AreaTrigger table: trigger 527, in the city, placed through the city's map.
            { 29.1, 41.2, 1438, 90 },
        },
        [1438] = { -- Teldrassil
            -- The portal up to Darnassus from Rut'theran Village. AreaTrigger 542.
            { 55.9, 89.3, 1457, 0 },
        },
        [1418] = { -- Badlands
            -- The pass by Kargath into the Searing Gorge. An estimate: the lowest way over the
            -- ridge the generator finds with its climb limit raised (25 steep steps), which it
            -- leaves out by itself as too steep to be sure of.
            { 2.7, 63.2, 1427, 90 },
        },
        [1427] = { -- Searing Gorge
            -- The other end of that pass. The same estimate.
            { 75.0, 56.3, 1418, 270 },
        },
        [1413] = { -- The Barrens
            -- The Great Lift, moved off Razorfen Kraul's icon (see `drop`). Its road runs
            -- between that icon and a spirit healer's with no room for an arrow on it, so this
            -- one stands just east of the road (which is at 44.5 here in the map files), clear
            -- of both. An estimate.
            { 45.8, 87.6, 1441, 160 },
        },
    },

    -- Generated arrows to leave out: { map it leads to, x, y }, which takes out the generated
    -- arrow into that zone nearest the spot (within five percent of the map), so a new build's
    -- slightly different spot is still found.
    drop = {
        -- Roads that end at the edge of a zone and lead nowhere, both sides of each.
        [1426] = { -- Dun Morogh
            -- Bare mountain; only Wetlands' side has a road, to a small tunnel building with a
            -- hole on one side.
            { 1437, 67.3, 12.2 },
        },
        [1437] = { -- Wetlands
            { 1426, 21.5, 68.6 }, -- that tunnel
            -- A rough way to Loch Modan over 18 steep steps, with nothing coming back.
            { 1432, 92.0, 72.2 },
        },
        [1412] = { -- Mulgore
            { 1442, 36.2, 18.4 }, -- a road up to a den (a cave building) in the northern hills
        },
        [1442] = { -- Stonetalon Mountains
            { 1412, 64.2, 97.4 },
        },
        [1439] = { -- Darkshore
            { 1450, 68.9, 7.2 }, -- a short strip of road paint alone in the mountains
        },
        [1450] = { -- Moonglade
            { 1439, 19.8, 41.4 },
        },
        [1434] = { -- Stranglethorn Vale
            { 1436, 26.1, 11.4 }, -- the paving of troll ruins, not a road
        },
        [1436] = { -- Westfall
            { 1434, 60.6, 83.8 },
        },
        -- A rough hillside beside the road between the two, which already has its arrows.
        [1430] = { -- Deadwind Pass
            { 1431, 32.2, 65.8 },
        },
        [1431] = { -- Duskwood
            { 1430, 89.0, 77.5 },
        },
        [1413] = { -- The Barrens
            -- The Great Lift's arrow, which sat on Razorfen Kraul's icon. Moved, in `add`.
            { 1441, 44.5, 88.2 },
        },
    },
}

-- Modules: every file the TOC loads loads offline, and every module's settings are well formed:
-- each option has a name, a description, and a default that fits it (a dropdown's is one of its
-- choices, a slider's is in its range), and every `requires`, `slider`, and `conflicts` names an
-- option the module has. These are the mistakes that only show in game, as a broken row in
-- Settings or an option that never greys out, often after a rename. Also: no file makes a frame,
-- hook, timer, or listener as it loads; no migration step is past Store.VERSION; each preset a
-- module declares fits it; and Console Variables' Popular list, the Health Bar migration, and
-- the Settings page's groups.
local T = ...
local eq = T.eq

-- Every file but Init.lua, against a stand-in for every WoW global the code reads that isn't
-- stubbed (tests/lib/standin.lua). Only loading is tested this way; nothing here runs a module.
--
-- What a file does to the game as it loads is counted on the way: frames made, Blizzard
-- functions hooked, timers started, events listened for.
local cost = {}
local loading
local function counted(what, result)
    return function()
        if loading then
            cost[loading] = cost[loading] or {}
            cost[loading][what] = (cost[loading][what] or 0) + 1
        end
        return result
    end
end
local ns, _, broken = T.Whole(function(env, stub)
    env.CreateFrame = counted("CreateFrame", stub)
    env.hooksecurefunc = counted("hooksecurefunc", stub)
    env.C_Timer = { After = counted("C_Timer.After", stub), NewTimer = counted("C_Timer.NewTimer", stub),
        NewTicker = counted("C_Timer.NewTicker", stub) }
end, function(path, into, fine)
    loading = fine == nil and path:gsub("\\", "/") or nil
    if path == "Core.lua" and fine then
        -- Events too: ns.On as a file loads listens from login on, whatever is off.
        local on, tally = into.On, counted("ns.On")
        into.On = function(...)
            tally()
            return on(...)
        end
    end
end)
eq(table.concat(broken, "\n  "), "", "modules: every file loads offline")

-- AGENTS.md: a module that is off costs nothing, and a Lib file nothing until a module uses it.
-- So no file makes a frame, hooks Blizzard, starts a timer, or listens for an event as it
-- loads, but for these, each with why.
do
    local ALLOWED = {
        ["Core.lua CreateFrame"] = "the one frame every event comes through",
        ["Lib/CVars.lua ns.On"] = "puts back the CVars of modules that are off, once at login",
        ["Lib/Slash.lua ns.On"] = "notes when login is over, so a command added later is the player's doing",
        ["Lib/GameToggles.lua ns.On"] = "makes the hidden buttons game setting keys click, once at login",
    }
    local costs, found = {}, 0
    for path, what in pairs(cost) do
        for name in pairs(what) do
            found = found + 1
            if not ALLOWED[path .. " " .. name] then
                costs[#costs + 1] = path .. " (" .. name .. ")"
            end
        end
    end
    table.sort(costs)
    eq(found, 4, "modules: what loading costs is counted")
    eq(table.concat(costs, ", "), "", "modules: no file makes frames, hooks, timers, or listens as it loads")
end

-- Migrations: with every file loaded, every step a module added is for a version the store has
-- reached. One above Store.VERSION would run again at every login (Core adds its own two at
-- login, for versions 2 and 3, so they aren't counted here).
do
    local highest, count = ns.Store.HighestStep()
    eq(count >= 15, true, "migrations: the modules' steps are found")
    eq(highest, ns.Store.VERSION, "migrations: Store.VERSION is the newest step's version, not ahead of it")
end

local GROUPS = { interface = true, units = true, items = true, map = true, quests = true, chat = true,
    character = true, system = true, developer = true }
local function version(text)
    return type(text) == "string" and text:match("^%d+%.%d+%.%d+$") ~= nil
        or type(text) == "string" and text:match("^%d+%.%d+%.%d+%-[%w%.]+$") ~= nil
end
local function text(value)
    return type(value) == "string" and value ~= ""
end

-- Every field an option may have (AGENTS.md's Options table, and what Core adds to a part's).
local OPTION_FIELDS = {}
for field in ([[key name description choices min max step format requires slider shown available
    needs section subsection added changed cvar linked debug debugSection conflicts part toggle swatches]]):gmatch("%S+") do
    OPTION_FIELDS[field] = true
end

local checked, linked, presetsDeclared = 0, 0, 0
for _, name in ipairs(ns.order or {}) do
    local module = ns.modules[name]
    checked = checked + #(module.options or {})
    for _, option in ipairs(module.options or {}) do
        linked = linked + (option.requires and 1 or 0) + (option.slider and 1 or 0) + #(option.conflicts or {})
    end
    local problems = {}
    local function problem(fmt, ...)
        problems[#problems + 1] = fmt:format(...)
    end
    if not text(module.title) then
        problem("no title")
    end
    if not text(module.description) then
        problem("no description")
    end
    -- A tool that's always on (a Debug button) isn't in the list, so it needs no group.
    if not GROUPS[module.group] and not module.alwaysOn then
        problem("group %s isn't one of the nine", tostring(module.group))
    end
    if module.category ~= nil then
        problem("category is from before 2.0.0: a module says its group")
    end
    if module.added ~= nil and not version(module.added) then
        problem("added %s isn't a version", tostring(module.added))
    end
    -- The Minimap Button's quick toggles group a module by its own field.
    local QUICK = { loot = true, npcs = true, world = true, nameplates = true, gathering = true, other = true }
    if module.quickToggle ~= nil and not QUICK[module.quickToggle] then
        problem("quickToggle %s isn't one of the Minimap Button's groups", tostring(module.quickToggle))
    end
    for _, part in ipairs(module.parts or {}) do
        local group = rawget(part, "quickToggle")
        if group ~= nil and not QUICK[group] then
            problem("part %s's quickToggle %s isn't one of the Minimap Button's groups", tostring(part.key), tostring(group))
        end
        if group ~= nil and part.dropdown then
            problem("part %s has a quickToggle but a dropdown for a toggle: only a checkbox part is a switch", tostring(part.key))
        end
    end

    local byKey = {}
    for i, option in ipairs(module.options or {}) do
        local key = option.key
        if not text(key) then
            problem("option %d has no key", i)
        elseif byKey[key] then
            problem("%s is listed twice", key)
        else
            byKey[key] = option
        end
    end
    for _, option in ipairs(module.options or {}) do
        local key = tostring(option.key)
        local default = module.defaults[option.key]
        if not text(option.name) then
            problem("%s has no name", key)
        end
        if not (text(option.description) or option.toggle) then
            problem("%s has no description", key)
        end
        if default == nil and not option.cvar and not (option.toggle and option.choices) then
            problem("%s has no default", key)
        end
        if option.choices and option.min then
            problem("%s has both choices and a slider range; it can only be one", key)
        end
        -- AGENTS.md: a greyed-out option says what it needs, and only one that can be greyed does.
        if option.available and not text(option.needs) then
            problem("%s has `available` but no `needs` to say why it's greyed out", key)
        end
        if option.needs and not option.available then
            problem("%s has `needs` but no `available`", key)
        end
        -- `section` is a header on the Modules page; the Debug page's is `debugSection`.
        if option.debugSection and not option.debug then
            problem("%s has `debugSection` but isn't `debug`", key)
        end
        if option.debug and option.section then
            problem("%s is `debug`: its Debug page header is `debugSection`, not `section`", key)
        end
        -- A field Settings doesn't know is a typo (`require`, `desc`) that would be ignored.
        for field in pairs(option) do
            if not OPTION_FIELDS[field] then
                problem("%s has an unknown field `%s`", key, tostring(field))
            end
        end
        if option.choices then
            local found = default == nil
            for _, choice in ipairs(option.choices) do
                found = found or choice[1] == default
                if not text(choice[2]) then
                    problem("%s's choice %s has no label", key, tostring(choice[1]))
                end
            end
            if not found then
                problem("%s's default %s isn't one of its choices", key, tostring(default))
            end
            -- A color option's choice is one color (r, g, b from 0 to 1), one read when needed
            -- (`rgb`), a rule (`rule`, its stripes), or none of those (no square).
            for _, choice in ipairs(option.swatches and option.choices or {}) do
                if choice[3] ~= nil then
                    for i = 3, 5 do
                        if type(choice[i]) ~= "number" or choice[i] < 0 or choice[i] > 1 then
                            problem("%s's color %s isn't r, g, b from 0 to 1", key, tostring(choice[1]))
                        end
                    end
                end
                if choice.rgb ~= nil and type(choice.rgb) ~= "function" then
                    problem("%s's color %s has an rgb that isn't a function", key, tostring(choice[1]))
                end
                if choice.rule ~= nil and (type(choice.rule) ~= "table" or #choice.rule == 0) then
                    problem("%s's color %s has a rule with no colors", key, tostring(choice[1]))
                end
                if ns.Colors.IsCustom(choice[1]) then
                    problem("%s's choice %s reads as a color of the player's own", key, tostring(choice[1]))
                end
            end
        elseif option.min then
            if not (type(option.max) == "number" and option.min < option.max) then
                problem("%s's range is wrong", key)
            elseif type(default) ~= "number" or default < option.min or default > option.max then
                problem("%s's default %s is outside %s to %s", key, tostring(default), option.min, option.max)
            elseif option.step and math.abs((default - option.min) / option.step
                - math.floor((default - option.min) / option.step + 0.5)) > 1e-6 then
                problem("%s's default %s isn't on a step", key, tostring(default))
            end
        elseif default ~= nil and type(default) ~= "boolean" and not option.toggle then
            problem("%s is a checkbox with a default of %s", key, tostring(default))
        end
        for _, field in ipairs({ "requires", "slider" }) do
            if option[field] ~= nil and not byKey[option[field]] then
                problem("%s's %s %s isn't an option", key, field, tostring(option[field]))
            end
        end
        if option.slider and byKey[option.slider] and not byKey[option.slider].min then
            problem("%s's slider %s isn't a slider", key, option.slider)
        end
        -- The slider in a checkbox's row is greyed while the checkbox is off, so it's under it.
        if option.slider and byKey[option.slider] and byKey[option.slider].requires ~= key then
            problem("%s's slider %s doesn't require it", key, option.slider)
        end
        for _, conflict in ipairs(option.conflicts or {}) do
            -- With `module`, the key is that module's option.
            local other = conflict.module and ns.modules[conflict.module]
            local found = byKey[conflict.key]
            if conflict.module then
                found = nil
                for _, each in ipairs(other and other.options or {}) do
                    found = found or (each.key == conflict.key and each) or nil
                end
            end
            if conflict.module and not other then
                problem("%s conflicts with module %s, which isn't one", key, tostring(conflict.module))
            elseif not found then
                problem("%s conflicts with %s, which isn't an option", key, tostring(conflict.key))
            end
            if type(conflict.when) ~= "function" or not text(conflict.text) then
                problem("%s's conflict with %s needs `when` and `text`", key, tostring(conflict.key))
            end
        end
        for _, field in ipairs({ "added", "changed" }) do
            if option[field] ~= nil and not version(option[field]) then
                problem("%s's %s %s isn't a version", key, field, tostring(option[field]))
            end
        end
        if option.shown ~= nil and type(option.shown) ~= "function" then
            problem("%s's shown isn't a function", key)
        end
    end
    for i, action in ipairs(module.actions or {}) do
        if not (text(action.name) and text(action.button) and type(action.fn) == "function") then
            problem("action %d needs a name, a button, and fn", i)
        end
    end
    -- A preview (`module.preview`) paints a stage Lib/Previews.lua has.
    -- A part declares one the same way (`part.preview`).
    local previews = { { "preview", module.preview, nil } }
    for _, part in ipairs(module.parts or {}) do
        previews[#previews + 1] = { "part " .. tostring(part.key) .. "'s preview", rawget(part, "preview"), part.key }
    end
    for _, entry in ipairs(previews) do
        local label, preview, part = entry[1], entry[2], entry[3]
        if preview ~= nil then
            if type(preview) ~= "table" or (preview.paint ~= nil and type(preview.paint) ~= "function") then
                problem("%s needs a stage, and a paint that is a function", label)
            elseif part and not ns.Previews.Has(module, part) or not part and ns.Previews.Of(module) ~= module then
                problem("%s's stage %s isn't one of Lib/Previews.lua's, or needs a paint function", label,
                    tostring(preview.stage))
            elseif preview.situations ~= nil and type(preview.situations) ~= "table" then
                problem("%s's situations are a list of the stage's situation keys", label)
            end
        end
    end
    -- An example of a chat line (`module.example`, `part.example`) is a function that, as the module
    -- is set by default, gives a line or a list of them without an error.
    local examples = { { "example", rawget(module, "example") } }
    for _, part in ipairs(module.parts or {}) do
        examples[#examples + 1] = { "part " .. tostring(part.key) .. "'s example", rawget(part, "example"), part }
    end
    for _, entry in ipairs(examples) do
        local label, example, owner = entry[1], entry[2], entry[3] or module
        if example ~= nil then
            -- Not logged in here, so it reads the defaults as its db.
            local ok, said = pcall(example, setmetatable({ db = module.defaults }, { __index = owner }))
            if type(example) ~= "function" then
                problem("%s isn't a function", label)
            elseif not ok then
                problem("%s errors: %s", label, tostring(said))
            elseif said ~= nil and type(said) ~= "string" and type(said) ~= "table" then
                problem("%s gives %s, not a line or a list of them", label, type(said))
            end
        end
    end
    -- A preset (`module.presets`) is one Lib/Presets.lua registered, turns the module on or off with
    -- a boolean, and sets options the module has (a part's included, as byKey has them) to values
    -- that fit them, and not data or one of Blizzard's settings, which presets never touch.
    if module.presets ~= nil and type(module.presets) ~= "table" then
        problem("presets isn't a table")
    end
    for preset, part in pairs(type(module.presets) == "table" and module.presets or {}) do
        presetsDeclared = presetsDeclared + 1
        if not ns.Presets.Exists(preset) then
            problem("preset %s isn't registered", tostring(preset))
        end
        if type(part) ~= "table" then
            problem("preset %s isn't a table", tostring(preset))
            part = {}
        end
        for field in pairs(part) do
            if field ~= "enabled" and field ~= "options" then
                problem("preset %s has %s, which isn't enabled or options", tostring(preset), tostring(field))
            end
        end
        if part.enabled ~= nil and type(part.enabled) ~= "boolean" then
            problem("preset %s's enabled isn't true or false", tostring(preset))
        end
        if part.enabled ~= nil and module.alwaysOn then
            problem("preset %s turns on a module that is always on", tostring(preset))
        end
        for key, value in pairs(type(part.options) == "table" and part.options or {}) do
            local option = byKey[key]
            local where = ("preset %s's %s"):format(tostring(preset), tostring(key))
            if not option then
                problem("%s isn't an option", where)
            elseif option.cvar or option.linked or type(module.defaults[key]) == "table" then
                problem("%s is one presets don't set", where)
            elseif option.choices then
                local found = false
                for _, choice in ipairs(option.choices) do
                    found = found or choice[1] == value
                end
                if not found then
                    problem("%s = %s isn't one of its choices", where, tostring(value))
                end
            elseif option.min then
                if type(value) ~= "number" or value < option.min or value > option.max then
                    problem("%s = %s is outside %s to %s", where, tostring(value), option.min, option.max)
                end
            elseif type(value) ~= "boolean" then
                problem("%s = %s isn't true or false", where, tostring(value))
            end
        end
    end
    eq(table.concat(problems, "; "), "", "modules: " .. name .. "'s settings")
end

-- So a load that made no options can't pass by itself.
eq(checked > 300 and linked > 20, true, ("modules: options checked (%d, %d linked)"):format(checked, linked))
-- And no preset declarations went missing in a rename.
eq(presetsDeclared >= 25, true, ("modules: presets declared (%d)"):format(presetsDeclared))

-- Console Variables' Popular list: each section has a header and items, each item a CVar name, a
-- plain name, and help, and no CVar is listed twice (the page would count it once).
local popular = ns.modules.ConsoleVariables and ns.modules.ConsoleVariables.internal.POPULAR
local seen, items, popularProblems = {}, 0, {}
for i, section in ipairs(popular or {}) do
    if not text(section.header) or #section == 0 then
        popularProblems[#popularProblems + 1] = ("section %d needs a header and items"):format(i)
    end
    for _, item in ipairs(section) do
        items = items + 1
        local name = item[1]
        if not (type(name) == "string" and name:match("^[%w_]+$") and text(item[2]) and text(item[3])) then
            popularProblems[#popularProblems + 1] = ("%s needs a CVar name, a name, and help"):format(tostring(name))
        elseif seen[name:lower()] then
            popularProblems[#popularProblems + 1] = name .. " is listed twice"
        end
        seen[type(name) == "string" and name:lower() or i] = true
    end
end
eq(table.concat(popularProblems, "; "), "", "modules: Console Variables' Popular list")
eq(items >= 30, true, ("modules: Popular has its CVars (%d)"):format(items))

-- Friendly plates' Health Bar When Hurt checkbox (through 1.0.2) becomes the Health Bar dropdown.
local migrate = ns.FriendlyPlates.MigrateHealthBar
local on, off, chosen, none = { barWhenHurt = true }, { barWhenHurt = false },
    { barWhenHurt = false, healthBar = "never" }, {}
migrate(on)
migrate(off)
migrate(chosen)
migrate(none)
migrate(nil)
eq(on.healthBar, "hurt", "modules: Health Bar When Hurt on stays When Hurt")
eq(off.healthBar, "combat", "modules: Health Bar When Hurt off becomes Only in Combat")
eq(chosen.healthBar, "never", "modules: a Health Bar already chosen is kept")
eq(none.healthBar, nil, "modules: no saved checkbox leaves Health Bar at its default")

-- The Settings page's groups, which the Minimap Button's Customize submenu shares.
local Kit = ns.SettingsKit
eq(Kit.GROUPS[1][1], "interface", "modules: Interface is the first group")
eq(Kit.GROUPS[#Kit.GROUPS][1], "developer", "modules: Developer is the last group")
eq(#Kit.GROUPS, 9, "modules: nine groups")
eq(Kit.GroupOf({ group = "units" }), "units", "modules: a module's own group")
eq(Kit.GroupOf({ category = "map" }), "map", "modules: a category from before 2.0.0 that is a group still")
eq(Kit.GroupOf({ category = "professions" }) .. Kit.GroupOf({ category = "actionbars" })
    .. Kit.GroupOf({ category = "automation" }), "characterinterfacesystem",
    "modules: a category that's gone leads to the group its modules went to")
eq(Kit.GroupOf({ group = "nonsense" }) .. Kit.GroupOf({}), "systemsystem", "modules: no group is System")

-- Each group's list (Settings/Model.lua): every module of ours has its place in its own group's
-- order, no list is longer than nine (so none needs a scroll bar), and there are 57.
do
    local Model = ns.SettingsModel
    local placed, total, longest = {}, 0, 0
    for _, group in ipairs(Kit.GROUPS) do
        local key = group[1]
        local names = Model.Modules(key)
        total, longest = total + #names, math.max(longest, #names)
        eq(table.concat(names, " "), table.concat(Model.ORDER[key], " "),
            "modules: " .. key .. " lists the modules its order names, each of that group")
        for _, name in ipairs(names) do
            placed[name] = true
        end
    end
    local missing = {}
    for _, name in ipairs(ns.order) do
        if not ns.modules[name].alwaysOn and not placed[name] then
            missing[#missing + 1] = name
        end
    end
    eq(table.concat(missing, " "), "", "modules: every module has a place in its group's order")
    eq(total, 61, "modules: 61 modules on the Settings page")
    eq(longest <= 9, true, "modules: no group has more than nine modules")
    eq(#Model.All(), 61, "modules: all of them, group by group")
end

-- Zone Info lists a zone's dungeons from where Data/PointsOfInterest.lua places their entrances:
-- a place of several as each, an instance of several entrances once, the ones only
-- Data/ZoneInfo.lua names too, and the lowest level first.
do
    local zones, I = ns.modules.WorldMap.internal.zoneInfo.zones, ns.Instances.byKey
    local function keys(mapID)
        local names = {}
        for i, instance in ipairs(zones[mapID].dungeons or {}) do
            for key, entry in pairs(I) do
                if entry == instance then
                    names[i] = key
                end
            end
        end
        return table.concat(names, " ")
    end
    eq(keys(1436), "deadmines", "zone dungeons: Westfall")
    eq(keys(1427), "brd brs mc bwl", "zone dungeons: Searing Gorge has Blackrock Mountain's four")
    eq(keys(1423), "stratholme naxxramas", "zone dungeons: Stratholme's two gates are one dungeon")
    eq(keys(1444), "diremaul", "zone dungeons: Dire Maul's three wings are one dungeon")
    eq(keys(1434), "drownedCity zulgurub", "zone dungeons: Stranglethorn, lowest level first")
    eq(keys(1445), "alcazPrison onyxia", "zone dungeons: one the map data doesn't place is added")
    eq(keys(2548), "kroldok", "zone dungeons: Riverglades")
    eq(keys(1451), "aq20 aq40", "zone dungeons: Silithus")
    eq(keys(1429), "", "zone dungeons: Elwynn Forest has none")
end

-- Gray Out Undiscovered: a flight master's nodes noted as learned or not, by state.
do
    local note = ns.modules.WorldMap.internal.pointsOfInterest.noteNodes
    local UNREACHABLE = 2
    local learned, unlearned = { [5] = true }, { [3] = true }
    note({ { nodeID = 1, state = 0 }, { nodeID = 2, state = 1 }, { nodeID = 3, state = 1 },
        { nodeID = 4, state = UNREACHABLE }, { nodeID = 5, state = UNREACHABLE }, { state = 1 } },
        learned, unlearned, UNREACHABLE)
    eq(learned[1] and learned[2] and true, true, "flight nodes: current and reachable are learned")
    eq(learned[3] == true and unlearned[3] == nil, true, "flight nodes: one learned since isn't unlearned")
    eq(unlearned[4] == true and learned[4] == nil, true, "flight nodes: unreachable is unlearned")
    eq(learned[5] == true and unlearned[5] == nil, true,
        "flight nodes: one seen learned stays learned when unreachable")
end

-- Zone Crossings: the hand-kept rows (Data/ZoneCrossings.lua) laid over the generated arrows.
do
    local internal = ns.modules.WorldMap.internal.pointsOfInterest
    local merge = internal.mergeCrossings
    local generated = {
        [1] = { { 10, 10, 2, 90 }, { 12, 11, 2, 90 }, { 50, 50, 3, 0 } },
        [2] = { { 90, 10, 1, 270 } },
    }
    local merged, missed = merge(generated, {
        drop = { [1] = { { 2, 12.4, 11.2 }, { 3, 80, 80 }, { 4, 50, 50 } } },
        add = { [1] = { { 30, 30, 4, 180 } }, [3] = { { 5, 5, 1, 45 } } },
    })
    eq(#merged[1], 3, "crossings merge: one dropped, one added")
    eq(merged[1][1][1], 10, "crossings merge: the arrow further from the row's spot stays")
    eq(merged[1][2][3], 3, "crossings merge: a row too far from any arrow into its zone drops none")
    eq(merged[1][3][3], 4, "crossings merge: the added row comes after the generated ones")
    eq(#merged[3], 1, "crossings merge: a row adds to a map with no generated arrows")
    eq(#merged[2], 1, "crossings merge: other maps are as generated")
    eq(#missed, 2, "crossings merge: the rows that found nothing are told")
    eq(#generated[1], 3, "crossings merge: the generated table is left as it was")

    -- What ships: every drop row still finds its arrow in this build's generated list, and no
    -- arrow stands on one of its map's own icons, each at its size at 100 percent on a map
    -- 700 pixels across (a pixel's slack for the rounding to a tenth of a percent).
    local _, lost = merge(ns.TableData.zoneCrossings, ns.Data.zoneCrossings)
    local names = {}
    for i, row in ipairs(lost) do
        names[i] = ("map %d to %d"):format(row[1], row[2][1])
    end
    eq(table.concat(names, ", "), "", "crossings: every drop row finds a generated arrow")
    local PIXELS = { dungeon = 24, raid = 24, flight = 18, ship = 22, zeppelin = 24, tram = 22,
        spirit = 22 }
    local on = {}
    for mapID, list in pairs(internal.crossings) do
        for _, crossing in ipairs(list) do
            for _, point in ipairs(ns.Data.poiPoints[mapID] or {}) do
                local pixels = PIXELS[point[1]]
                if pixels then
                    local dx = (crossing[1] - point[2]) * 7
                    local dy = (crossing[2] - point[3]) * 7 * 2 / 3
                    if math.sqrt(dx * dx + dy * dy) < (22 + pixels) / 2 - 1 then
                        on[#on + 1] = ("%d %.1f %.1f"):format(mapID, crossing[1], crossing[2])
                    end
                end
            end
        end
    end
    eq(table.concat(on, ", "), "", "crossings: no arrow stands on another icon of its map")
end

-- Data/Overlaps.lua: each entry names a module there is, and a part of it there is.
do
    local wrong = {}
    for _, entry in ipairs(ns.Data.overlaps) do
        local module = ns.modules[entry.module]
        if not module or entry.part and not (module.partsByKey and module.partsByKey[entry.part]) then
            wrong[#wrong + 1] = entry.module .. "/" .. tostring(entry.part) .. " (" .. entry.addon .. ")"
        end
    end
    eq(table.concat(wrong, ", "), "", "overlaps: every entry names a module and part there are")
end

-- Upgrade Arrows: the trees' own weights say how each fights (Equipment.HandStyle), so a tank's
-- one-hander is never weighed against its shield.
do
    local internal = ns.modules.ItemMarks.partsByKey.upgradeArrows.internal
    local styles = {}
    for _, tree in ipairs({ { "WARRIOR", 1 }, { "WARRIOR", 2 }, { "WARRIOR", 3 }, { "PALADIN", 1 },
        { "PALADIN", 2 }, { "PALADIN", 3 }, { "ROGUE", 2 }, { "SHAMAN", 1 }, { "SHAMAN", 3 } }) do
        local style = ns.Equipment.HandStyle(internal.Profile(tree[1], tree[2]).defaults)
        styles[#styles + 1] = ("%s:%d=%s"):format(tree[1], tree[2], tostring(style))
    end
    eq(table.concat(styles, " "), "WARRIOR:1=nil WARRIOR:2=dual WARRIOR:3=shield PALADIN:1=nil PALADIN:2=shield "
        .. "PALADIN:3=nil ROGUE:2=dual SHAMAN:1=nil SHAMAN:3=nil", "upgrade arrows: each tree's hands")
end

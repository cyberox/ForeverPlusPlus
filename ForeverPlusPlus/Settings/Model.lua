-- What the Settings page shows, worked out with no frames: the groups and each one's modules in
-- order, a module's parts and how many are on, its rows (a band per part, section headers, options,
-- conflicts, buttons), what differs from the profile's base, what's marked NEW, the search, and
-- where a name from any release leads. Settings/Page.lua draws what this says, so the decisions are
-- here, where the offline tests reach them (tests/spec/settings_model.lua).
local _, ns = ...

local ipairs, pairs, type, format, sort = ipairs, pairs, type, string.format, table.sort
local abs, wipe = math.abs, wipe
local L = ns.L
local Kit = ns.SettingsKit

local Model = {}
ns.SettingsModel = Model

-- Groups and their modules ------------------------------------------------------------------------

-- Each group's modules, the most used first: the order of the list under its tab
-- (docs/settings-groups.md). A module that isn't here (one another addon added) comes after them,
-- by title. A module's group is its own `module.group`; this is only the order.
local ORDER = {
    interface = { "ActionBars", "XPRepBars", "HideAndFade", "EditMode", "Windows", "BuffTimers", "CombatAlert",
        "CurrencyBar", "TextStyle" },
    units = { "UnitFrames", "Nameplates", "Tooltips", "TargetMarkers" },
    items = { "ItemMarks", "ItemTooltips", "Bags", "Loot", "Vendors", "AuctionHouse" },
    map = { "WorldMap", "Minimap", "Townsfolk", "QuestPins", "GatheringMap", "Waypoints", "CompassBar",
        "FlightTimer", "Mounts" },
    quests = { "QuestTracker", "QuestDetails", "QuestItemButton", "QuestGivers" },
    chat = { "ChatWindow", "ChatTools", "ChatText", "ChatSounds", "WhisperWindow", "Invites" },
    character = { "CharacterWindow", "GearWarnings", "Macros", "TalentPlanner", "Trainers", "Professions",
        "Gathering", "FishingKey", "Enchanting" },
    system = { "MinimapButton", "Commands", "ErrorCatcher", "ControllerMode", "AutoScreenshot", "SmallHelpers" },
    developer = { "ConsoleVariables", "Profiler", "TaintWatcher", "Debug" },
}
Model.ORDER = ORDER

---Whether a module is on the Settings page: not a tool with nothing to turn off (`alwaysOn`), and
---not one this client doesn't get.
---@param module table
---@return boolean
function Model.Listed(module)
    return not module.alwaysOn and not module.unavailable
end

---The modules of a group, in the order its list shows them.
---@param group string a group's key
---@return string[] names
function Model.Modules(group)
    local names, placed = {}, {}
    for _, name in ipairs(ORDER[group] or {}) do
        local module = ns.modules[name]
        if module and Model.Listed(module) and Kit.GroupOf(module) == group then
            names[#names + 1] = name
            placed[name] = true
        end
    end
    local rest = {}
    for _, name in ipairs(ns.order) do
        local module = ns.modules[name]
        if not placed[name] and Model.Listed(module) and Kit.GroupOf(module) == group then
            rest[#rest + 1] = name
        end
    end
    sort(rest, function(a, b)
        return ns.Text.Lower(ns.modules[a].title or a) < ns.Text.Lower(ns.modules[b].title or b)
    end)
    for _, name in ipairs(rest) do
        names[#names + 1] = name
    end
    return names
end

---Every module on the page, group by group, in the order of the tabs and their lists.
---@return string[] names
function Model.All()
    local names = {}
    for _, group in ipairs(Kit.GROUPS) do
        for _, name in ipairs(Model.Modules(group[1])) do
            names[#names + 1] = name
        end
    end
    return names
end

---How many of a group's modules are on, and how many it has.
---@param group string
---@return number on
---@return number total
function Model.GroupCount(group)
    local on, names = 0, Model.Modules(group)
    for _, name in ipairs(names) do
        local module = ns.modules[name]
        if module.db.enabled and not module.locked then
            on = on + 1
        end
    end
    return on, #names
end

-- Parts ---------------------------------------------------------------------------------------------

-- A module's options that Settings shows: not the Debug page's.
local function shownOptions(module)
    local options = {}
    for _, option in ipairs(module.options or {}) do
        if not option.debug then
            options[#options + 1] = option
        end
    end
    return options
end

---A module's parts, in the order their bands show: each `{ key, name, option, part, dropdown }`,
---`option` its checkbox (or dropdown, with `dropdown` true) and `part` what `module:NewPart` made.
---@param module table
---@return table[] parts
function Model.Parts(module)
    local parts = {}
    for _, option in ipairs(shownOptions(module)) do
        if option.toggle then
            parts[#parts + 1] = { key = option.key, name = option.name, option = option,
                part = module.partsByKey and module.partsByKey[option.key], dropdown = option.choices ~= nil }
        end
    end
    return parts
end

---How many of a module's parts are on, and how many it has: nil for a module with none.
---@param module table
---@return number? on
---@return number? total
function Model.PartCount(module)
    local parts = Model.Parts(module)
    if #parts == 0 then
        return nil
    end
    local on = 0
    for _, part in ipairs(parts) do
        if ns.PartOn(module, part.key) then
            on = on + 1
        end
    end
    return on, #parts
end

---The tool pages a module opens (`BuildPage`): its own, then each part's, as `{ owner, title, part }`
---with `part` the part's key, or nil for the module's.
---@param module table
---@return table[] pages
function Model.Pages(module)
    local pages = {}
    if module.BuildPage then
        pages[1] = { owner = module, title = module.pageTitle or module.title or module.name }
    end
    for _, part in ipairs(module.parts or {}) do
        if part.BuildPage and not part.unavailable then
            pages[#pages + 1] = { owner = part, title = part.pageTitle or part.toggle.name or part.key,
                part = part.key }
        end
    end
    return pages
end

---Whether a tool page can be opened: its module on, and its part.
---@param module table
---@param part? string the part's key
---@return boolean
function Model.PageOpen(module, part)
    if not module.db.enabled or module.locked then
        return false
    end
    return part == nil or ns.PartOn(module, part)
end

-- Rows ----------------------------------------------------------------------------------------------

---A module's notices as a list (ns.Start makes a lone one a list, but this is read before too).
---@param module table
---@return table[]
function Model.Notices(module)
    local notices = module.notice
    if type(notices) == "table" and notices[1] == nil and next(notices) ~= nil then
        return { notices }
    end
    return type(notices) == "table" and notices or {}
end

-- The option `key` of `module`, or nil.
local function optionOf(module, key)
    for _, option in ipairs(module and module.options or {}) do
        if option.key == key then
            return option
        end
    end
end
Model.Option = optionOf

---The rows of a module's page under its notices, top to bottom. Each is a table with a `kind`:
---
--- - `header`: a section's name (`text`), `small` for one inside a part's band.
--- - `band`: a part (`part`, one of Model.Parts), with `count`, the options under it.
--- - `option`: `option`, `depth` (how many options it's under, by `requires`), and `pair`, the
---   slider drawn in a checkbox's row (`slider`), which gets no row of its own.
--- - `conflict`: under an option, `conflict` (one of its `conflicts`), `other` (the option it
---   clashes with), `otherModule` (that option's module, when it's another's), and `beside`, true
---   when the other is within two rows and needs no button to reach.
--- - `action`: a button (`action`, and `index`, its place in `module.actions`).
--- - `page`: a part's tool page (`page`, one of Model.Pages).
--- - `text`: a line of gray text (`text`): a part with no options says what it does, a module with
---   none says so.
---
---A row of a part has `partKey`. A module's own options come first, under their section headers
---(Options, without one), then a band per part with its options under the part's own headers and
---its buttons at its end, then the module's other buttons. A locked module has no rows.
---@param module table
---@return table[] rows
function Model.Rows(module)
    local rows = {}
    if module.locked then
        return rows
    end
    local options, byKey = shownOptions(module), {}
    for _, option in ipairs(options) do
        byKey[option.key] = option
    end
    local parts = Model.Parts(module)
    local bySection = {} -- a part's section -> the part's key
    for _, part in ipairs(parts) do
        if part.option.section then
            bySection[part.option.section] = part.key
        end
    end
    -- The buttons: a part's in its band, one with a section at the top of that section, the rest
    -- at the end of the page.
    local partActions, sectionActions, looseActions = {}, {}, {}
    for i, action in ipairs(module.actions or {}) do
        local entry = { kind = "action", action = action, index = i }
        local partKey = action.part or (action.section and bySection[action.section])
        local list = looseActions
        if partKey then
            entry.partKey = partKey
            partActions[partKey] = partActions[partKey] or {}
            list = partActions[partKey]
        elseif action.section then
            sectionActions[action.section] = sectionActions[action.section] or {}
            list = sectionActions[action.section]
        end
        list[#list + 1] = entry
    end
    -- The options in the order they're drawn, for a conflict's "within two rows".
    local drawn = {}
    local function addOption(option, partKey)
        local pair = option.slider and byKey[option.slider]
        if pair and ns.OptionKind(pair) ~= "slider" then
            pair = nil
        end
        local depth, up = 0, option.requires and byKey[option.requires]
        while up do
            depth = depth + 1
            up = up.requires and byKey[up.requires]
        end
        local row = { kind = "option", option = option, pair = pair, depth = depth, partKey = partKey }
        rows[#rows + 1] = row
        drawn[#drawn + 1] = row
        row.at = #drawn
        return row
    end
    local paired = {} -- sliders drawn in a checkbox's row
    for _, option in ipairs(options) do
        local pair = option.slider and byKey[option.slider]
        if pair and ns.OptionKind(pair) == "slider" then
            paired[pair.key] = true
        end
    end
    local function addAll(list)
        for _, entry in ipairs(list or {}) do
            rows[#rows + 1] = entry
        end
    end

    -- The module's own options, under their section headers.
    local own = {}
    for _, option in ipairs(options) do
        if not option.toggle and not option.part then
            own[#own + 1] = option
        end
    end
    local section
    if own[1] and not own[1].section then
        rows[#rows + 1] = { kind = "header", text = L.SETTINGS_OPTIONS }
    end
    for _, option in ipairs(own) do
        if option.section and option.section ~= section then
            section = option.section
            rows[#rows + 1] = { kind = "header", text = section }
            addAll(sectionActions[section])
            sectionActions[section] = nil
        end
        if not paired[option.key] then
            addOption(option)
        end
    end
    -- Buttons of a section no option is in, under its own header.
    for _, action in ipairs(module.actions or {}) do
        local list = action.section and sectionActions[action.section]
        if list then
            rows[#rows + 1] = { kind = "header", text = action.section }
            addAll(list)
            sectionActions[action.section] = nil
        end
    end

    -- A band per part.
    local pages = {}
    for _, page in ipairs(Model.Pages(module)) do
        if page.part then
            pages[page.part] = page
        end
    end
    for _, part in ipairs(parts) do
        local key = part.key
        local band = { kind = "band", part = part, partKey = key, count = 0 }
        rows[#rows + 1] = band
        if pages[key] then
            rows[#rows + 1] = { kind = "page", page = pages[key], partKey = key }
        end
        local subsection
        for _, option in ipairs(options) do
            if option.part == key then
                band.count = band.count + 1
                if option.subsection and option.subsection ~= subsection then
                    subsection = option.subsection
                    rows[#rows + 1] = { kind = "header", text = subsection, small = true, partKey = key }
                end
                if not paired[option.key] then
                    addOption(option, key)
                end
            end
        end
        if band.count == 0 and part.option.description and not part.dropdown then
            rows[#rows + 1] = { kind = "text", text = part.option.description, partKey = key }
        end
        addAll(partActions[key])
    end
    addAll(looseActions)

    -- Each option's conflicts, right under it.
    local out = {}
    for _, row in ipairs(rows) do
        out[#out + 1] = row
        for _, conflict in ipairs(row.kind == "option" and row.option.conflicts or {}) do
            local otherModule = conflict.module and ns.modules[conflict.module]
            local other, beside = nil, false
            if conflict.module then
                other = optionOf(otherModule, conflict.key)
            else
                other = byKey[conflict.key]
                for _, each in ipairs(drawn) do
                    if each.option == other or each.pair == other then
                        beside = each.at ~= row.at and abs(each.at - row.at) <= 2
                    end
                end
            end
            if other then
                out[#out + 1] = { kind = "conflict", option = row.option, conflict = conflict, other = other,
                    otherModule = otherModule and conflict.module or nil, beside = beside, partKey = row.partKey }
            end
        end
    end
    if #out == 0 and #Model.Pages(module) == 0 then
        out[1] = { kind = "text", text = L.SETTINGS_NO_OPTIONS }
    end
    return out
end

---Whether a conflict row shows: both options' modules on, and the conflict's `when` true.
---@param module table
---@param row table a `conflict` row of Model.Rows
---@return boolean
function Model.ConflictShown(module, row)
    if not module.db.enabled then
        return false
    end
    if row.otherModule then
        local other = ns.modules[row.otherModule]
        return other.db.enabled and row.conflict.when(module.db, other.db) and true or false
    end
    return row.conflict.when(module.db) and true or false
end

-- Changed -------------------------------------------------------------------------------------------

---Whether an option isn't what a reset gives (ns.BaseValue: the profile's preset's value, else its
---default).
---@param module table
---@param option table
---@return boolean
function Model.OptionChanged(module, option)
    return module.db[option.key] ~= ns.BaseValue(module, option.key)
end

---A module's options that differ from the profile's base, in the order its page shows them.
---@param module table
---@return table[] options
function Model.ChangedOptions(module)
    local changed = {}
    for _, option in ipairs(shownOptions(module)) do
        if Model.OptionChanged(module, option) then
            changed[#changed + 1] = option
        end
    end
    return changed
end

---Whether anything of a module differs from the profile's base: whether it's on, or an option.
---@param module table
---@return boolean
function Model.Changed(module)
    if (module.db.enabled and true or false) ~= (ns.BaseValue(module, "enabled") and true or false) then
        return true
    end
    for _, option in ipairs(shownOptions(module)) do
        if Model.OptionChanged(module, option) then
            return true
        end
    end
    return false
end

---Everything that differs from the profile's base, for Home's You Changed, in the page's order:
---a module turned on or off (`kind` "module"), a part (`"part"`), and an option (`"option"`), each
---as one of Model.Search's results. A locked module's are left out: nothing of it can be changed.
---@return table[] results
function Model.ChangedList()
    local results = {}
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        if not module.locked then
            if (module.db.enabled and true or false) ~= (ns.BaseValue(module, "enabled") and true or false) then
                results[#results + 1] = { kind = "module", name = name, title = module.title or name,
                    path = Model.Path(module) }
            end
            for _, option in ipairs(Model.ChangedOptions(module)) do
                if option.toggle then
                    results[#results + 1] = { kind = "part", name = name, partKey = option.key,
                        title = option.name, path = Model.Path(module) }
                else
                    results[#results + 1] = { kind = "option", name = name, partKey = option.part,
                        key = option.key, title = option.name, path = Model.Path(module, option.part) }
                end
            end
        end
    end
    return results
end

-- Favorites --------------------------------------------------------------------------------------
-- What the player starred, kept with the profile (Modules/System/Favorites.lua): a module, or one
-- part of one, by its switch id ("Module", "Module:part").

local function favoriteID(name, partKey)
    return partKey and format("%s:%s", name, partKey) or name
end

-- The saved list, nil before the addon has loaded.
local function favorites()
    local keeper = ns.modules.Favorites
    return keeper and keeper.db and keeper.db.list
end

---Whether a module, or a part of it, is a Favorite.
---@param name string
---@param partKey? string
---@return boolean
function Model.IsFavorite(name, partKey)
    local list = favorites()
    return list ~= nil and list[favoriteID(name, partKey)] == true
end

---Makes a module, or a part of it, a Favorite, or no longer one.
---@param name string
---@param partKey? string
---@param on boolean
function Model.SetFavorite(name, partKey, on)
    local list = favorites()
    if list then
        list[favoriteID(name, partKey)] = on and true or nil
    end
end

---The Favorites that are on the page, in its order, for Home: a module (`kind` "module") and a part
---(`"part"`), each as one of Model.Search's results. One this client doesn't have stays saved.
---@return table[] results
function Model.Favorites()
    local results = {}
    local list = favorites()
    if not (list and next(list)) then
        return results
    end
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        if list[name] then
            results[#results + 1] = { kind = "module", name = name, title = module.title or name,
                path = Model.Path(module) }
        end
        for _, part in ipairs(Model.Parts(module)) do
            if list[favoriteID(name, part.key)] then
                results[#results + 1] = { kind = "part", name = name, partKey = part.key, title = part.name,
                    path = Model.Path(module) }
            end
        end
    end
    return results
end

---Puts a module back to what a reset gives: each option to its base (ns.BaseValue), forgotten as a
---choice, and on or off as the profile starts it. What it collects (its data), its debug options,
---and Blizzard's own settings among its options (`cvar`, `linked`) stay.
---@param name string
function Model.ResetModule(name)
    local module = ns.modules[name]
    for _, option in ipairs(shownOptions(module)) do
        local key = option.key
        if not (option.cvar or option.linked) and type(module.defaults[key]) ~= "table" then
            ns.ResetOption(name, key)
        end
    end
    if not module.locked then
        ns.SetEnabled(name, ns.BaseValue(module, "enabled") and true or false)
    end
    module.db.enabled = nil -- at its base: forgotten, not a choice
end

---Puts every module on the page back (Model.ResetModule): Home's Undo All. The profile stays based
---on what it was.
function Model.UndoAll()
    for _, name in ipairs(Model.All()) do
        Model.ResetModule(name)
    end
end

-- NEW marks -----------------------------------------------------------------------------------------
-- A module added (`added`) after the version the player last saw it in is marked NEW, and so is an
-- option added or changed (`changed`) since then, unless its module is new itself, and its module
-- and part with it. A module is seen once the player has clicked it and moved on. What's saved
-- stays small: the version everything was seen in (ns.db.seenVersion), and the version each module
-- was seen in since (ns.db.seenModules), dropped once nothing seen can be marked. What's tagged
-- after the last release in Changelog.lua isn't released yet, so only a development copy has it: it
-- stays marked whatever was seen, so everything added since the release shows.

local marked = {} -- module name (a new module), module table (one with a marked option), or
                  -- option table -> true while it's marked
local marking = false -- Model.MarkNew has run: a client that can't draw the label never does

---The newest version in Changelog.lua with a date, so released, and older than `before` if given.
---@param before? string
---@return string version "0" without one
function Model.LastRelease(before)
    for _, release in ipairs(ns.changelog or {}) do
        if release.date and (not before or ns.Text.NewerVersion(before, release.version)) then
            return release.version
        end
    end
    return "0"
end

-- Whether `version` is after the last release, so not released yet.
local function unreleased(version)
    return type(version) == "string" and ns.Text.NewerVersion(version, Model.LastRelease()) and true or false
end

-- A version after the one module `name` was last seen in, and not after this one, or one not
-- released yet.
local function since(version, name)
    local Text = ns.Text
    if type(version) ~= "string" then
        return false
    end
    if unreleased(version) then
        return true
    end
    local seenIn = ns.db.seenVersion
    local module = ns.db.seenModules[name]
    if type(module) == "string" and Text.NewerVersion(module, seenIn) then
        seenIn = module
    end
    return Text.NewerVersion(version, seenIn) and not Text.NewerVersion(version, ns.version) and true or false
end

---Marks what's new, afresh. With nothing marked but what's unreleased, everything up to this
---version has been seen, so that's saved in place of each module.
function Model.MarkNew()
    marking = true
    wipe(marked)
    local unseen -- something marked that seeing it takes away
    local function mark(key, module, version, name)
        if since(version, name) then
            marked[key] = true
            if module then
                marked[module] = true
            end
            unseen = unseen or not unreleased(version)
            return true
        end
    end
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        -- All of a new module is new, so its options aren't marked.
        if not mark(name, nil, module.added, name) then
            for _, option in ipairs(shownOptions(module)) do
                if not mark(option, module, option.added, name) then
                    mark(option, module, option.changed, name)
                end
            end
        end
    end
    if not unseen then
        if ns.Text.NewerVersion(ns.version, ns.db.seenVersion) then
            ns.db.seenVersion = ns.version
        end
        wipe(ns.db.seenModules)
    end
end

---Whether a module (by name: itself, or something in it) or one of its options (the option's
---table) is marked NEW.
---@param key string|table
---@return boolean
function Model.IsNew(key)
    if type(key) == "string" then
        return (marked[key] or marked[ns.modules[key]]) and true or false
    end
    return marked[key] and true or false
end

---Whether a module is new itself, so its options aren't marked one by one.
---@param name string
---@return boolean
function Model.ModuleNew(name)
    return marked[name] and true or false
end

---Whether a part is marked NEW: its checkbox, or an option under it.
---@param module table
---@param key string the part's key
---@return boolean
function Model.PartNew(module, key)
    for _, option in ipairs(shownOptions(module)) do
        if marked[option] and (option.part == key or option.toggle and option.key == key) then
            return true
        end
    end
    return false
end

---Saves that the player has seen a module, and drops its marks. Does nothing for one that has
---none.
---@param name string
---@return boolean changed whether marks went
function Model.See(name)
    local module = ns.modules[name]
    if not (marking and module and (marked[name] or marked[module])) then
        return false
    end
    ns.db.seenModules[name] = ns.version
    Model.MarkNew()
    return true
end

---Puts the version last seen back to the release before this one, so the page marks what a player
---updating from it would see.
function Model.ResetSeen()
    ns.db.seenVersion = Model.LastRelease(ns.version)
    wipe(ns.db.seenModules)
    if marking then
        Model.MarkNew()
    end
end

---The first module, in the page's order, with something the player hasn't seen yet, or nil.
---@return string? name
function Model.FirstNew()
    for _, name in ipairs(Model.All()) do
        if Model.IsNew(name) then
            return name
        end
    end
end

---The stops of a tour of what's marked NEW, in the page's order: a new module once, and in a module
---that only grew, each new part and option. A stop is { name, partKey, key, title }, a place
---Model.Resolve's way. The marks go as the player moves on, so a tour keeps the list it started with.
---@return table[] stops
function Model.Tour()
    local stops = {}
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        if marked[name] then
            stops[#stops + 1] = { name = name, title = module.title or name }
        elseif not module.locked then
            for _, option in ipairs(shownOptions(module)) do
                if marked[option] then
                    stops[#stops + 1] = { name = name, title = option.name,
                        partKey = option.toggle and option.key or option.part,
                        key = not option.toggle and option.key or nil }
                end
            end
        end
    end
    return stops
end

-- Search --------------------------------------------------------------------------------------------

local function lower(...)
    local text = {}
    for i = 1, select("#", ...) do
        local piece = select(i, ...)
        if type(piece) == "string" then
            text[#text + 1] = piece
        end
    end
    return ns.Text.Lower(table.concat(text, "\n"))
end

---What the search looks for in an option: its name and description (its tooltip), lowercased.
---@param option table
---@return string
function Model.OptionText(option)
    return lower(option.name, option.description)
end

---What the search looks for in a notice: its text and its tooltip's, lowercased. A notice's tooltip
---can be a function (drawn when shown); only text that's there now is searched.
---@param notice table
---@return string
function Model.NoticeText(notice)
    return lower(notice.text, notice.description)
end

---A place on the page as words: "Group > Module", and "> Part" with one.
---@param module table
---@param partKey? string
---@return string
function Model.Path(module, partKey)
    local path = format("%s > %s", Kit.GROUP_NAMES[Kit.GroupOf(module)], module.title or module.name)
    local part = partKey and optionOf(module, partKey)
    if part then
        path = format("%s > %s", path, part.name)
    end
    return path
end

-- Whether a hit is in the state asked for: "on", "off", "changed", "new", or any without one.
local function inState(state, module, partKey, option)
    if not state or state == "all" then
        return true
    end
    if state == "on" or state == "off" then
        local on = module.db.enabled and not module.locked and (not partKey or ns.PartOn(module, partKey))
        return (on and true or false) == (state == "on")
    elseif state == "changed" then
        if option then
            return Model.OptionChanged(module, option)
        elseif partKey then
            for _, each in ipairs(shownOptions(module)) do
                if (each.part == partKey or each.key == partKey) and Model.OptionChanged(module, each) then
                    return true
                end
            end
            return false
        end
        return Model.Changed(module)
    elseif state == "new" then
        if option then
            return Model.IsNew(option)
        elseif partKey then
            return Model.PartNew(module, partKey)
        end
        return Model.IsNew(module.name)
    end
    return true
end

---Searches every module, part, and option by name and description (a module by its notices too).
---Each result is `{ kind, name, partKey, key, title, path }`: `kind` is "module", "part", or
---"option", `name` the module's, `key` the option's, and `path` where it is (Model.Path). In the
---page's order, a module before its parts and options. With `state` ("on", "off", "changed",
---"new"), only what is in that state, and with no text everything that is: modules and parts for
---on and off, options too for changed and new.
---@param text? string
---@param state? string
---@return table[] results
function Model.Search(text, state)
    local find = text and text ~= "" and ns.Text.Lower(text) or nil
    local results = {}
    if not find and (not state or state == "all") then
        return results
    end
    local withOptions = find or state == "changed" or state == "new"
    local function has(haystack)
        return not find or haystack:find(find, 1, true) ~= nil
    end
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        local own = { lower(module.title or name, module.description) }
        for _, notice in ipairs(Model.Notices(module)) do
            own[#own + 1] = Model.NoticeText(notice)
        end
        if has(table.concat(own, "\n")) and inState(state, module) then
            results[#results + 1] = { kind = "module", name = name, title = module.title or name,
                path = Model.Path(module) }
        end
        for _, option in ipairs(not module.locked and shownOptions(module) or {}) do
            if has(Model.OptionText(option)) then
                if option.toggle then
                    if inState(state, module, option.key) then
                        results[#results + 1] = { kind = "part", name = name, partKey = option.key,
                            title = option.name, path = Model.Path(module) }
                    end
                elseif withOptions and inState(state, module, option.part, option) then
                    results[#results + 1] = { kind = "option", name = name, partKey = option.part,
                        key = option.key, title = option.name, path = Model.Path(module, option.part) }
                end
            end
        end
    end
    return results
end

-- A place by name -----------------------------------------------------------------------------------

---Where a module's name, and an option's key in it, lead today: a name from any release, through
---the moves since (Store.MovedModule, Store.MovedOption). `key` may be a part's.
---@param name string
---@param key? string
---@return string? module nil when it leads nowhere on the page
---@return string? partKey the part to scroll to
---@return string? optionKey the option to scroll to
function Model.Resolve(name, key)
    local partKey
    if not ns.modules[name] then
        local to = ns.Store.MovedModule(name)
        if not to then
            return nil
        end
        name, partKey = to.module, to.part
        if key then
            key = to.options and to.options[key] or key
        elseif to.option then
            key = to.option
        end
    elseif key and not optionOf(ns.modules[name], key) then
        local newModule, newKey = ns.Store.MovedOption(name, key)
        if newModule then
            name, key = newModule, newKey
        end
    end
    local module = ns.modules[name]
    if not (module and Model.Listed(module)) then
        return nil
    end
    local option = key and optionOf(module, key)
    if option and option.debug then
        option = nil
    end
    if option and option.toggle then
        return name, option.key, nil
    elseif option then
        return name, option.part, option.key
    end
    return name, partKey, nil
end

-- What the Settings page shows, worked out with no frames: the groups and each one's modules in
-- order, a module's parts and how many are on, its rows (a band per part, section headers, options,
-- conflicts, buttons), the Tools tab's pages, what differs from the profile's base, what's marked
-- NEW, the search, and where a name from any release leads. Settings/Page.lua draws what this says, so the decisions are
-- here, where the offline tests reach them (tests/spec/settings_model.lua).
local _, ns = ...

local ipairs, pairs, type, format, sort = ipairs, pairs, type, string.format, table.sort
local abs, wipe, next, setmetatable = math.abs, wipe, next, setmetatable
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
    units = { "UnitFrames", "Nameplates", "Tooltips", "TargetMarkers", "RareAlert" },
    items = { "ItemMarks", "ItemTooltips", "Bags", "Loot", "Vendors", "AuctionHouse", "Mail" },
    map = { "WorldMap", "Minimap", "Townsfolk", "QuestPins", "GatheringMap", "Waypoints", "CompassBar",
        "FlightTimer", "Mounts" },
    quests = { "QuestTracker", "QuestDetails", "QuestItemButton", "QuestGivers" },
    chat = { "ChatWindow", "ChatTools", "ChatText", "ChatSounds", "WhisperWindow", "Invites" },
    character = { "CharacterWindow", "GearWarnings", "Macros", "TalentPlanner", "Trainers", "Professions",
        "Gathering", "FishingKey", "Enchanting" },
    system = { "MinimapButton", "Commands", "ErrorCatcher", "ControllerMode", "AutoScreenshot", "SmallHelpers",
        "CompatibleAddons", "APICompatibility" },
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

-- The Tools tab ---------------------------------------------------------------------------------
-- A tab of its own after the nine groups, not a tenth group: every tool page there is, in one
-- list, so a page is the tab and a click away. Its pages come in the page's order (Model.All: the
-- groups' order, then each group's), a module's own before its parts', which puts the pages
-- players use (Upgrade Arrows' weights, Gathering Map, Controller Mode) before the Developer
-- group's. A Developer group page is listed only while its module is on: its module is turned on
-- on the Developer tab, and listing it on both made it a module twice over. Every other page
-- stays listed while off, with a checkbox that is its module's (or its part's) own switch, and
-- says what to turn on. One of a locked module or part, or one this client doesn't get, isn't
-- listed at all.

---A tool page's key in the Tools tab: its module's name, and its part's after a slash.
---@param name string
---@param partKey? string
---@return string
function Model.ToolKey(name, partKey)
    return partKey and format("%s/%s", name, partKey) or name
end

---Every tool page the Tools tab lists now, in its order: each `{ key, name, part, owner, title,
---ownerTitle, developer, check }`, with `developer` true for a Developer group module's page, `name` its module's, `part` its part's key (nil for the module's
---own), `owner` what draws it (Model.Pages), `ownerTitle` the module's or part's name where it
---isn't the page's title too (the weights' "Upgrade Arrows"), nil where it is, and `check` true
---where its row has a checkbox (Model.ToolOn, Model.SetToolOn): every page but a Developer
---group one, which is listed only while on, and a dropdown part's, which needs a choice. With
---`all`, those Developer group pages too while they're off: every page the tab can come to list.
---@param all? boolean
---@return table[] tools
function Model.Tools(all)
    local tools = {}
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        local developer = Kit.GroupOf(module) == "developer"
        if not module.locked then
            for _, entry in ipairs(Model.Pages(module)) do
                local part = entry.part and module.partsByKey and module.partsByKey[entry.part]
                local hidden = developer and not all and not Model.PageOpen(module, entry.part)
                if not (part and part.locked) and not hidden then
                    local owner = part and (part.toggle.name or entry.part) or module.title or name
                    local option = entry.part and Model.Option(module, entry.part)
                    tools[#tools + 1] = { key = Model.ToolKey(name, entry.part), name = name, part = entry.part,
                        owner = entry.owner, title = entry.title, ownerTitle = owner ~= entry.title and owner or nil,
                        developer = developer, check = not developer and not (option and option.choices) }
                end
            end
        end
    end
    return tools
end

---One of the Tools tab's pages by its key (Model.ToolKey), nil when it isn't listed.
---@param key? string
---@return table? tool
function Model.Tool(key)
    for _, tool in ipairs(Model.Tools()) do
        if tool.key == key then
            return tool
        end
    end
end

---The page the Tools tab opens on: `last`, the one picked last this session, while it's listed,
---else the first that can open, else the first.
---@param last? string a key
---@return table? tool nil when there are none
function Model.ToolToOpen(last)
    local tools = Model.Tools()
    for _, tool in ipairs(tools) do
        if tool.key == last then
            return tool
        end
    end
    for _, tool in ipairs(tools) do
        if Model.PageOpen(ns.modules[tool.name], tool.part) then
            return tool
        end
    end
    return tools[1]
end

---What a page that can't open needs turned on, as the gray line its place shows (nil while it can
---open), and whether its Turn On button can do it: not for a dropdown part, which needs a choice.
---@param tool table one of Model.Tools
---@return string? text
---@return boolean canTurnOn
function Model.ToolNeeds(tool)
    local module = ns.modules[tool.name]
    if Model.PageOpen(module, tool.part) then
        return nil, false
    end
    -- The module, and "> Part" while the part is off too: what the button turns on.
    local part = tool.part and Model.Option(module, tool.part)
    local what = module.title or tool.name
    if part and not ns.PartOn(module, tool.part) then
        what = format("%s > %s", what, part.name)
    end
    return format(L.SETTINGS_TOOL_NEEDS, what), not (part and part.choices)
end

---Whether a tool page's row shows its checkbox ticked: the page can open, its module on and its
---part too.
---@param tool table one of Model.Tools
---@return boolean
function Model.ToolOn(tool)
    return Model.PageOpen(ns.modules[tool.name], tool.part)
end

---Turns on what a tool page needs, as the module's checkbox and the part's do: the module, then
---the part where it's off. From the Tools tab's Turn On button and its row's checkbox, the
---player's click.
---@param tool table one of Model.Tools
function Model.TurnOnTool(tool)
    local module = ns.modules[tool.name]
    if not module.db.enabled then
        ns.SetEnabled(tool.name, true)
    end
    if tool.part and not ns.PartOn(module, tool.part) then
        local part = Model.Option(module, tool.part)
        if part and not part.choices then
            ns.SetOption(tool.name, tool.part, true)
        end
    end
end

---A tool page's row's checkbox, clicked: ticked turns on what the page needs (Model.TurnOnTool);
---unticked turns off the page's own owner only, the part for a part's page (Upgrade Arrows, not
---all of Item Marks), the module for a module's own.
---@param tool table one of Model.Tools, with `check`
---@param on boolean
function Model.SetToolOn(tool, on)
    if on then
        Model.TurnOnTool(tool)
    elseif tool.part then
        local part = Model.Option(ns.modules[tool.name], tool.part)
        if part and not part.choices then
            ns.SetOption(tool.name, tool.part, false)
        end
    else
        ns.SetEnabled(tool.name, false)
    end
end

-- Rows ----------------------------------------------------------------------------------------------

-- Another addon doing the same job as a module or one of its parts (Data/Overlaps.lua, through
-- ns.OtherAddons): one gray row each, under the part's band for a part's, shown while ours is on
-- and the other addon has that feature on too. Only for the addons that are loaded, which is all
-- of them by the time Settings first asks, after login: the rows are made once per module. A row
-- per wording, so the addons that share one (the gathering map addons) share a row, and every
-- other addon gets the shared L.OVERLAP_NOTICE with its name. No popup, and no setting changes.
local overlapRows = setmetatable({}, { __mode = "k" }) -- module -> its overlap notices

local function addOverlapRows(rows, module, partKey)
    local byText, order = {}, {}
    for _, entry in ipairs(ns.OtherAddons.Overlaps(module.name, partKey)) do
        local addOns = C_AddOns
        if not entry.quiet and addOns and addOns.IsAddOnLoaded and addOns.IsAddOnLoaded(entry.addon) then
            local text = entry.text or format(L.OVERLAP_NOTICE, entry.title)
            if not byText[text] then
                byText[text] = { text = text, description = entry.description or L.OVERLAP_NOTICE_DESC }
                order[#order + 1] = byText[text]
            end
            local group = byText[text]
            group[#group + 1] = entry
        end
    end
    for _, group in ipairs(order) do
        rows[#rows + 1] = {
            text = group.text, description = group.description, part = partKey, overlap = true,
            shown = function()
                if not Model.PageOpen(module, partKey) then
                    return false
                end
                for _, entry in ipairs(group) do
                    if ns.OtherAddons.OverlapOn(entry) then
                        return true
                    end
                end
                return false
            end,
        }
    end
end

---The notices of another addon doing the same job as a module or one of its parts (`overlap`
---true, `part` the part's key for a part's), made once per module.
---@param module table
---@return table[]
function Model.OverlapNotices(module)
    local rows = overlapRows[module]
    if rows then
        return rows
    end
    rows = {}
    if module.name then
        addOverlapRows(rows, module, nil)
        for _, part in ipairs(module.parts or {}) do
            if not part.unavailable then
                addOverlapRows(rows, module, part.key)
            end
        end
    end
    overlapRows[module] = rows
    return rows
end

---A module's notices as a list (ns.Start makes a lone one a list, but this is read before too),
---with the rows of another addon doing the same job after its own (Model.OverlapNotices).
---@param module table
---@return table[]
function Model.Notices(module)
    local notices = module.notice
    if type(notices) == "table" and notices[1] == nil and next(notices) ~= nil then
        notices = { notices }
    elseif type(notices) ~= "table" then
        notices = {}
    end
    local overlaps = Model.OverlapNotices(module)
    if #overlaps == 0 then
        return notices
    end
    local all = {}
    for _, notice in ipairs(notices) do
        all[#all + 1] = notice
    end
    for _, notice in ipairs(overlaps) do
        all[#all + 1] = notice
    end
    return all
end

---A module's limits: its own notices that are always there and have nothing to press ("waits for
---combat to end", "an estimate"), which the page keeps behind an info icon beside the module's
---title instead of in rows over its options. Not a part's, which are under its band, and none
---for a locked module, whose notice says why it's locked.
---@param module table
---@return table[] notices
function Model.Limits(module)
    local limits = {}
    if module.locked then
        return limits
    end
    for _, notice in ipairs(Model.Notices(module)) do
        if not (notice.part or notice.option or notice.shown or notice.button or notice.goTo) then
            limits[#limits + 1] = notice
        end
    end
    return limits
end

---Whether a notice about one option (`notice.option`) shows: by its own `shown`, or without one
---while the option is on (a checkbox ticked, a dropdown not at "off").
---@param module table
---@param notice table
---@return boolean
function Model.OptionNoticeShown(module, notice)
    if notice.shown then
        return notice.shown() and true or false
    end
    local value = module.db[notice.option]
    return value ~= nil and value ~= false and value ~= "off"
end

---What a module, or its part `partKey`, would say in chat as its options are now: the lines its
---`example` gives, made with its own format strings and made-up values, without the addon's name
---in front (ns.ChatText shows them in the style returned second). Empty when it has no `example`,
---when that says nothing as things are set, while its Chat Messages is Off (`ChatStyle`), and for a
---locked module.
---@param module table
---@param partKey? string
---@return string[] lines
---@return string? style its Chat Messages' style, `"addon"` or `"game"`
function Model.Example(module, partKey)
    local owner = module
    if partKey ~= nil then
        owner = module.partsByKey and module.partsByKey[partKey]
    end
    local style = owner and owner:ChatStyle()
    if not owner or type(owner.example) ~= "function" or module.locked or not style then
        return {}
    end
    local said = ns.Call(owner.example, owner) -- an error is reported, and shows nothing
    if type(said) == "string" then
        return { said }, style
    end
    local lines = {}
    for _, line in ipairs(type(said) == "table" and said or {}) do
        if type(line) == "string" then
            lines[#lines + 1] = line
        end
    end
    return lines, style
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
--- - `notice`: under an option, after its conflicts, `notice` (one of the module's notices that
---   names it with `option`).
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
        -- And the notices about it, or about the slider in its row.
        if row.kind == "option" then
            for _, notice in ipairs(Model.Notices(module)) do
                if notice.option ~= nil
                    and (notice.option == row.option.key or (row.pair and notice.option == row.pair.key)) then
                    out[#out + 1] = { kind = "notice", option = row.option, notice = notice, partKey = row.partKey }
                end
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

-- NEW marks -----------------------------------------------------------------------------------------
-- A module added (`added`) after the version the player last saw it in is marked NEW, and so is an
-- option added or changed (`changed`) since then, unless its module is new itself, and its module
-- and part with it. A module is seen once the player has clicked it and moved on. What's saved
-- stays small: the version everything was seen in (ns.db.seenVersion), and the version each module
-- was seen in since (ns.db.seenModules), dropped once nothing seen can be marked. What's tagged
-- after the last release in Changelog.lua isn't released yet, so only a development or test copy
-- has it, whose own version is the release before: a version can't say it was seen. So a click
-- saves what of the module is unreleased instead (ns.db.seenUnreleased), and its marks go; a
-- later build that adds or changes something of it gives a different list, which marks it again.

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

-- What of a module isn't released yet, as one string ("" for nothing): its own `added`, else each
-- option's `added` or `changed` by its key, the same that would mark it.
local function unreleasedOf(module)
    if unreleased(module.added) then
        return "@" .. module.added
    end
    local list = {}
    for _, option in ipairs(shownOptions(module)) do
        local version = unreleased(option.added) and option.added
            or unreleased(option.changed) and option.changed
        if version then
            list[#list + 1] = format("%s@%s", tostring(option.key or option.name), version)
        end
    end
    sort(list)
    return table.concat(list, ",")
end

-- The unreleased lists of the modules seen (unreleasedOf), by name.
local function seenUnreleased()
    if type(ns.db.seenUnreleased) ~= "table" then
        ns.db.seenUnreleased = {}
    end
    return ns.db.seenUnreleased
end

-- A version after the one module `name` was last seen in, and not after this one, or one not
-- released yet, unless the module was seen with what it has unreleased now (`seenNow`).
local function since(version, name, seenNow)
    local Text = ns.Text
    if type(version) ~= "string" then
        return false
    end
    if unreleased(version) then
        return not seenNow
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
    local seen = seenUnreleased()
    -- A module's list that changed since it was seen is forgotten, and marks it again.
    for name, list in pairs(seen) do
        local module = ns.modules[name]
        if not module or unreleasedOf(module) ~= list then
            seen[name] = nil
        end
    end
    local function mark(key, module, version, name)
        if since(version, name, seen[name] ~= nil) then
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

---Whether a group holds a module marked NEW (Model.IsNew), for a mark on its tab.
---@param group string a group's key
---@return boolean
function Model.GroupNew(group)
    for _, name in ipairs(Model.Modules(group)) do
        if Model.IsNew(name) then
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
    local list = unreleasedOf(module)
    seenUnreleased()[name] = list ~= "" and list or nil
    Model.MarkNew()
    return true
end

---Puts the version last seen back to the release before this one, so the page marks what a player
---updating from it would see.
function Model.ResetSeen()
    ns.db.seenVersion = Model.LastRelease(ns.version)
    wipe(ns.db.seenModules)
    wipe(seenUnreleased())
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

---How well a name answers a search, lower first: 1 the whole name, 2 its start, 3 the start of a
---word in it, 4 anywhere in it, nil not in it. Both lowercased. A word starts after a space or an
---ASCII punctuation mark; a language written without spaces finds it anywhere, which is 4.
---@param name string
---@param find string
---@return number? rank
function Model.NameRank(name, find)
    if name == find then
        return 1
    end
    local at = name:find(find, 1, true)
    if not at then
        return nil
    elseif at == 1 then
        return 2
    end
    while at do
        if name:sub(at - 1, at - 1):find("[%s%p]") then
            return 3
        end
        at = name:find(find, at + 1, true)
    end
    return 4
end

local KIND_ORDER = { module = 1, part = 2, page = 3, option = 4 }

---Searches every module, part, and option by name and description (a module by its notices too),
---and every tool page by its title, in every group, whatever tab is open. Each result is `{ kind,
---name, partKey, key, title, path, rank }`: `kind` is "module", "part", "page", or "option",
---`name` the module's, `partKey` the part's (a page's part, nil for the module's own), `key` the
---option's, `path` where it is (Model.Path), and `rank` how well its title answers the text
---(Model.NameRank, 5 for a hit only in its description or notices). Ranked best first; among the
---same rank a module before a part before a page before an option, then in the page's order. With
---`state` ("on", "off", "changed", "new"), only what is in that state, and with no text everything
---that is, in the page's order: modules and parts for on and off, options too for changed and new.
---A page is found only by text, and never as changed or new: it has no settings of its own. A
---page's result opens it on the Tools tab, as every way to a tool page does, so only a page the
---tab lists now is found (Model.Tools).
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
    local function add(result)
        result.rank = find and Model.NameRank(ns.Text.Lower(result.title or ""), find) or 5
        result.order = #results + 1
        results[#results + 1] = result
    end
    for _, name in ipairs(Model.All()) do
        local module = ns.modules[name]
        local own = { lower(module.title or name, module.description) }
        for _, notice in ipairs(Model.Notices(module)) do
            own[#own + 1] = Model.NoticeText(notice)
        end
        if has(table.concat(own, "\n")) and inState(state, module) then
            add({ kind = "module", name = name, title = module.title or name, path = Model.Path(module) })
        end
        if find and not module.locked and state ~= "changed" and state ~= "new" then
            for _, entry in ipairs(Model.Pages(module)) do
                -- Only one the Tools tab lists now, where its result opens it: not a Developer
                -- group page whose module is off, found as the module itself instead.
                if Model.Tool(Model.ToolKey(name, entry.part)) and lower(entry.title):find(find, 1, true)
                    and inState(state, module, entry.part) then
                    add({ kind = "page", name = name, partKey = entry.part, title = entry.title,
                        path = Model.Path(module, entry.part) })
                end
            end
        end
        for _, option in ipairs(not module.locked and shownOptions(module) or {}) do
            if has(Model.OptionText(option)) then
                if option.toggle then
                    if inState(state, module, option.key) then
                        add({ kind = "part", name = name, partKey = option.key, title = option.name,
                            path = Model.Path(module) })
                    end
                elseif withOptions and inState(state, module, option.part, option) then
                    add({ kind = "option", name = name, partKey = option.part, key = option.key,
                        title = option.name, path = Model.Path(module, option.part) })
                end
            end
        end
    end
    if not find then
        return results
    end
    sort(results, function(a, b)
        if a.rank ~= b.rank then
            return a.rank < b.rank
        elseif a.kind ~= b.kind then
            return KIND_ORDER[a.kind] < KIND_ORDER[b.kind]
        end
        return a.order < b.order
    end)
    return results
end

---A search's results laid out by group and module, for a list that shows where each is by what
---it's under. `items`, in the order to draw them: `{ kind = "group", key, name, count }`, then
---for each of its modules `{ kind = "module", name, title, count, matched }` (`count` its parts
---and options found, `matched` whether the module itself was) and those results themselves. Groups
---in the page's order; a group's modules best match first, then in the page's order; a module's
---results as they came. `groups` is every group with a result, `{ key, name, count }`, whatever
---`group` narrows the items to.
---@param results table[] from Model.Search
---@param group? string only this group's items
---@return table[] items
---@return table[] groups
function Model.SearchLayout(results, group)
    local page, byGroup = {}, {}
    for i, name in ipairs(Model.All()) do
        page[name] = i
    end
    for _, result in ipairs(results) do
        local module = ns.modules[result.name]
        local key = Kit.GroupOf(module)
        local found = byGroup[key]
        if not found then
            found = { count = 0, modules = {}, byName = {} }
            byGroup[key] = found
        end
        found.count = found.count + 1
        local entry = found.byName[result.name]
        if not entry then
            entry = { name = result.name, title = module.title or result.name, count = 0, matched = false,
                rank = result.rank or 5, rows = {} }
            found.byName[result.name] = entry
            found.modules[#found.modules + 1] = entry
        end
        if result.rank and result.rank < entry.rank then
            entry.rank = result.rank
        end
        if result.kind == "module" then
            entry.matched = true
        else
            entry.count = entry.count + 1
            entry.rows[#entry.rows + 1] = result
        end
    end
    local items, groups = {}, {}
    for _, each in ipairs(Kit.GROUPS) do
        local key = each[1]
        local found = byGroup[key]
        if found then
            groups[#groups + 1] = { key = key, name = Kit.GROUP_NAMES[key], count = found.count }
            if not group or group == key then
                sort(found.modules, function(a, b)
                    if a.rank ~= b.rank then
                        return a.rank < b.rank
                    end
                    return (page[a.name] or 0) < (page[b.name] or 0)
                end)
                items[#items + 1] = { kind = "group", key = key, name = Kit.GROUP_NAMES[key], count = found.count }
                for _, entry in ipairs(found.modules) do
                    items[#items + 1] = { kind = "module", name = entry.name, title = entry.title,
                        count = entry.count, matched = entry.matched }
                    for _, result in ipairs(entry.rows) do
                        items[#items + 1] = result
                    end
                end
            end
        end
    end
    return items, groups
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

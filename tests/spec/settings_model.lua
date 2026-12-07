-- The Settings page's model (Settings/Model.lua): each group's modules in order, a module's parts
-- and how many are on, its rows (a band per part, headers, options, conflicts, buttons, a part's
-- tool page), what differs from the profile's base, the NEW marks, the search, and where a name
-- from an older release leads. The page draws what this says, so a mistake here is a row in the
-- wrong band, a count that's off, or a Go To button that opens nothing.
local T = ...
local eq, same = T.eq, T.same

local c = T.Core()
local core = c.ns
wipe = function(list) -- the client's, which Model.lua keeps as it loads
    for key in pairs(list) do
        list[key] = nil
    end
    return list
end
T.load("Lib/OtherAddons", core)
T.load("Lib/SettingsKit", core)
T.load("Settings/Model", core)
local Model, Kit = core.SettingsModel, core.SettingsKit
local function nothing() end

-- A module with options of its own and three parts.
local bags = core.NewModule("Bags", "Bags.", { enabled = true, sort = "name", size = 10, sizeOn = false,
    deep = false, trace = false })
bags.title, bags.group = "Bags", "items"
bags.options = {
    { key = "sort", name = "Sort", description = "How to sort.",
        choices = { { "name", "Name" }, { "kind", "Kind" } } },
    { key = "sizeOn", name = "Size", slider = "size" },
    { key = "size", name = "Size", min = 1, max = 20, step = 1 },
    { key = "deep", name = "Deep", requires = "sizeOn", section = "More", conflicts = {
        { key = "sort", when = function(db) return db.deep and db.sort == "kind" end, text = "Clash." },
        { module = "Zed", key = "loud", when = function(db, other) return db.deep and other.loud end,
            text = "Zed is loud." },
    } },
    { key = "trace", name = "Trace", debug = true },
}
bags.actions = {
    { name = "Sort Now", button = "Go", fn = nothing, section = "More" },
    { name = "Reset", button = "Go", fn = nothing },
}
local counter = bags:NewPart({ key = "counter", name = "Slot Counter", description = "Counts slots.",
    section = "Slot Counter" }, { counterColor = "white", counterBig = false })
counter:AddOptions({
    { key = "counterColor", name = "Color", choices = { { "white", "White" }, { "gold", "Gold" } },
        section = "Look" },
    { key = "counterBig", name = "Big", added = "0.9.0" },
})
counter.actions = { { name = "Count Now", button = "Go", fn = nothing } }
counter.pageTitle = "Counts"
function counter:BuildPage() end
bags:NewPart({ key = "junk", name = "Delete Junk", description = "Deletes junk.", section = "Delete Junk" },
    { junk = false })
local openPart = bags:NewPart({ key = "open", name = "Open", choices = { { "off", "Off" }, { "all", "All" } } },
    { open = "all" })

-- Two that no order names, a tool, one with a category from before 2.0.0, and one with nothing.
local zed = core.NewModule("Zed", "Zed.", { enabled = false, loud = true })
zed.title, zed.group, zed.added = "Zed", "items", "0.8.0"
zed.options = { { key = "loud", name = "Loud" } }
zed.notice = { text = "Needs a thing.", description = "A long story." }
local alpha = core.NewModule("Alpha", "Alpha.", { enabled = true })
alpha.title, alpha.group = "alpha", "items"
local tool = core.NewModule("Tool", "Tool.", {})
tool.alwaysOn = true
local old = core.NewModule("Old", "Old.", { enabled = true })
old.title, old.category = "Old", "professions"
function old:BuildPage() end
-- A Developer group module with a page of its own, off.
local dev = core.NewModule("Dev", "Dev.", { enabled = false })
dev.title, dev.group, dev.pageTitle = "Dev", "developer", "Dev Page"
function dev:BuildPage() end
-- One in another group, for the search's ranking.
local look = core.NewModule("Look", "Draws text with an outline.", { enabled = true, outline = false,
    textOutline = false, glow = false })
look.title, look.group = "Look", "interface"
look.options = {
    { key = "glow", name = "Glow", description = "Adds an outline glow." },
    { key = "textOutline", name = "Text Outline" },
    { key = "outline", name = "Outline" },
}

core.changelog = { { version = "0.9.0" }, { version = "0.8.0", date = "2026-01-01" },
    { version = "0.7.0", date = "2025-12-01" } }
c.Login()

-- Groups.
same(Model.Modules("items"), { "Bags", "Alpha", "Zed" },
    "groups: the order's modules first, then the rest by title, and no tool")
same(Model.Modules("character"), { "Old" }, "groups: a category that's gone leads to its group")
same(Model.All(), { "Look", "Bags", "Alpha", "Zed", "Old", "Dev" },"groups: every module, in the tabs' order")
same({ Model.GroupCount("items") }, { 2, 3 }, "groups: modules on, of modules")
eq(Kit.GROUPS[3][2] .. ": " .. Kit.GROUPS[3][3], "Items: Bags, loot, vendors, and the auction house",
    "groups: a title and a blurb each")

-- Parts.
local keys = {}
for i, part in ipairs(Model.Parts(bags)) do
    keys[i] = part.key .. (part.dropdown and "*" or "")
end
eq(table.concat(keys, " "), "counter junk open*", "parts: in the order they were made, a dropdown marked")
same({ Model.PartCount(bags) }, { 2, 3 }, "parts: on, of parts, a dropdown on while it isn't Off")
eq(Model.PartCount(zed), nil, "parts: none for a module without parts")
local pages = Model.Pages(bags)
eq(#pages .. pages[1].title .. pages[1].part, "1Countscounter", "pages: a part's tool page, by its title")
eq(Model.Pages(old)[1].title .. tostring(Model.Pages(old)[1].part), "Oldnil", "pages: a module's own")
eq(Model.PageOpen(bags, "counter"), true, "pages: open while the part is on")
core.SetOption("Bags", "counter", false)
eq(Model.PageOpen(bags, "counter"), false, "pages: not while it's off")
core.ResetOption("Bags", "counter")

-- The Tools tab: every tool page in the page's order, a module's own before its parts'.
local function tools()
    local list = {}
    for i, tool in ipairs(Model.Tools()) do
        list[i] = tool.key .. "=" .. tool.title .. (tool.ownerTitle and " (" .. tool.ownerTitle .. ")" or "")
    end
    return list
end
same(tools(), { "Bags/counter=Counts (Slot Counter)", "Old=Old" },
    "tools: each page by its title in the page's order, the owner's name where it isn't the title")
eq(Model.ToolKey("Bags", "counter") .. " " .. Model.ToolKey("Old"), "Bags/counter Old", "tools: a page's key")
eq(Model.Tool("Bags/counter").owner, counter, "tools: a page by its key, drawn by its part")
eq(Model.Tool("Bags/junk"), nil, "tools: nothing for a part with no page")
eq(Model.ToolToOpen().key, "Bags/counter", "tools: the tab opens on the first page that can open")
eq(Model.ToolToOpen("Old").key, "Old", "tools: or on the one picked last")
eq(Model.ToolToOpen("Gone").key, "Bags/counter", "tools: not on one that's gone")
eq(Model.ToolNeeds(Model.Tool("Old")), nil, "tools: a page that can open needs nothing")
do
    -- Off, a page stays listed and says what to turn on; Turn On turns that on, and only that.
    core.SetOption("Bags", "counter", false)
    eq(#Model.Tools(), 2, "tools: a page whose part is off stays listed")
    eq(Model.ToolToOpen().key, "Old", "tools: the first page that can open, past one that can't")
    local tool = Model.Tool("Bags/counter")
    local text, canTurnOn = Model.ToolNeeds(tool)
    eq(text, "To open this page, turn on Bags > Slot Counter.", "tools: a part that's off is named with its module")
    eq(canTurnOn, true, "tools: a checkbox part can be turned on")
    Model.TurnOnTool(tool)
    eq(Model.PageOpen(bags, "counter"), true, "tools: Turn On turns the part on")
    core.ResetOption("Bags", "counter")
    core.SetEnabled("Bags", false)
    eq((Model.ToolNeeds(tool)), "To open this page, turn on Bags.", "tools: a module that's off, by its name alone")
    core.SetOption("Bags", "counter", false)
    eq((Model.ToolNeeds(tool)), "To open this page, turn on Bags > Slot Counter.", "tools: both off, both named")
    Model.TurnOnTool(tool)
    eq(bags.db.enabled and Model.PageOpen(bags, "counter"), true, "tools: Turn On turns the module and its part on")
    eq(bags.db.junk, false, "tools: and nothing else")
    core.ResetOption("Bags", "counter")
    core.SetEnabled("Bags", true)
    bags.db.enabled = nil
    -- A page of a locked module or part isn't listed, nor one of a module this client doesn't get.
    old.locked = true
    same(tools(), { "Bags/counter=Counts (Slot Counter)" }, "tools: no page of a locked module")
    old.locked = nil
    counter.locked = true
    same(tools(), { "Old=Old" }, "tools: no page of a locked part")
    counter.locked = nil
    old.unavailable = true
    same(tools(), { "Bags/counter=Counts (Slot Counter)" }, "tools: no page of a module this client doesn't get")
    old.unavailable = nil
end
do
    -- A Developer group page is listed only while its module is on, with no checkbox: its module
    -- is turned on on the Developer tab. Every other page has one.
    same(tools(), { "Bags/counter=Counts (Slot Counter)", "Old=Old" }, "tools: no Developer page while its module is off")
    eq(#Model.Tools(true), 3, "tools: but every page the tab can list has it")
    eq(Model.Tools(true)[3].key .. tostring(Model.Tools(true)[3].developer), "Devtrue", "tools: marked a Developer page")
    eq(Model.Tool("Dev"), nil, "tools: so ns.OpenPage opens its module instead, on the Developer tab")
    core.SetEnabled("Dev", true)
    same(tools(), { "Bags/counter=Counts (Slot Counter)", "Old=Old", "Dev=Dev Page (Dev)" },
        "tools: a Developer page listed while its module is on, last")
    local checks = {}
    for i, tool in ipairs(Model.Tools()) do
        checks[i] = tostring(tool.check)
    end
    same(checks, { "true", "true", "false" }, "tools: a checkbox on every row but a Developer page's")
    -- The search finds a page only while the tab lists it, where its result opens it.
    local function pagesFound(text)
        local found = {}
        for _, result in ipairs(Model.Search(text)) do
            if result.kind == "page" then
                found[#found + 1] = result.title
            end
        end
        return found
    end
    same(pagesFound("dev page"), { "Dev Page" }, "tools: the search finds a Developer page while it's listed")
    -- Turned off while picked: the tab falls back to the first page that can open.
    core.SetEnabled("Dev", false)
    same(pagesFound("dev page"), {}, "tools: and not while its module is off")
    eq(Model.ToolToOpen("Dev").key, "Bags/counter", "tools: a Developer page turned off gives way to the first")
    dev.db.enabled = nil

    -- The checkbox: ticked while the page can open; ticking turns on what it needs, unticking
    -- turns off only the page's own owner.
    local counterTool, oldTool = Model.Tool("Bags/counter"), Model.Tool("Old")
    eq(Model.ToolOn(counterTool) and Model.ToolOn(oldTool), true, "tools: ticked while each page can open")
    Model.SetToolOn(counterTool, false)
    eq(bags.db.enabled and not bags.db.counter, true, "tools: unticking a part's page turns off the part, not its module")
    eq(Model.ToolOn(counterTool), false, "tools: and unticks it")
    core.SetEnabled("Bags", false)
    Model.SetToolOn(counterTool, true)
    eq(bags.db.enabled and bags.db.counter, true, "tools: ticking it turns on the module and the part")
    eq(bags.db.junk, false, "tools: and nothing else")
    Model.SetToolOn(oldTool, false)
    eq(old.db.enabled, false, "tools: unticking a module's own page turns off the module")
    Model.SetToolOn(oldTool, true)
    eq(old.db.enabled, true, "tools: and ticking turns it on")
    core.ResetOption("Bags", "counter")
    core.SetEnabled("Bags", true)
    bags.db.enabled, old.db.enabled = nil, nil

    -- A dropdown part's page has no checkbox (it needs a choice); its module is still turned on.
    function openPart:BuildPage() end
    local openTool = Model.Tool("Bags/open")
    eq(openTool.check, false, "tools: no checkbox for a dropdown part's page")
    core.SetOption("Bags", "open", "off")
    Model.SetToolOn(openTool, false)
    eq(bags.db.enabled and bags.db.open, "off", "tools: unticking a dropdown part's page changes nothing")
    core.ResetOption("Bags", "open")
    openPart.BuildPage = nil
end

-- Rows.
local function kinds(module)
    local list = {}
    for i, row in ipairs(Model.Rows(module)) do
        local text = row.kind
        if row.kind == "option" then
            text = row.option.key .. (row.pair and "+" .. row.pair.key or "") .. (row.depth > 0 and ">" or "")
        elseif row.kind == "header" then
            text = (row.small and "h:" or "H:") .. row.text
        elseif row.kind == "band" then
            text = "BAND:" .. row.part.key .. row.count
        elseif row.kind == "action" then
            text = "do:" .. row.action.name
        elseif row.kind == "conflict" then
            text = "clash:" .. row.other.key .. (row.beside and "~" or "") .. (row.otherModule or "")
        elseif row.kind == "text" then
            text = "text:" .. row.text
        elseif row.kind == "page" then
            text = "page:" .. row.page.title
        end
        list[i] = text .. (row.partKey and "@" .. row.partKey or "")
    end
    return list
end
same(kinds(bags), {
    "H:Options", "sort", "sizeOn+size",
    "H:More", "do:Sort Now", "deep>", "clash:sort~", "clash:loudZed",
    "BAND:counter2@counter", "page:Counts@counter", "h:Look@counter", "counterColor@counter",
    "counterBig@counter", "do:Count Now@counter",
    "BAND:junk0@junk", "text:Deletes junk.@junk",
    "BAND:open0@open",
    "do:Reset",
}, "rows: the module's own options under their headers, a band per part, then its other buttons")
same(kinds(zed), { "H:Options", "loud" }, "rows: a module with no parts")
same(kinds(alpha), { "text:" .. core.L.SETTINGS_NO_OPTIONS }, "rows: one with nothing says so")
same(kinds(old), {}, "rows: one with only a tool page has none")
zed.locked = true
same(kinds(zed), {}, "rows: a locked module has none")
zed.locked = nil

-- A conflict shows while both modules are on and its `when` holds.
local clash
for _, row in ipairs(Model.Rows(bags)) do
    if row.kind == "conflict" and row.otherModule then
        clash = row
    end
end
core.SetOption("Bags", "deep", true)
eq(Model.ConflictShown(bags, clash), false, "conflict: not while the other module is off")
core.SetEnabled("Zed", true)
eq(Model.ConflictShown(bags, clash), true, "conflict: while both are on and it holds")
core.SetEnabled("Zed", false)
core.ResetOption("Bags", "deep")

-- Changed.
eq(Model.Changed(bags), false, "changed: nothing at first")
core.SetOption("Bags", "sort", "kind")
core.SetOption("Bags", "junk", true)
eq(Model.Changed(bags), true, "changed: an option that isn't the base")
local changed = {}
for i, option in ipairs(Model.ChangedOptions(bags)) do
    changed[i] = option.key
end
same(changed, { "sort", "junk" }, "changed: which ones, a part's checkbox too")
eq(Model.Changed(alpha), false, "changed: a module left alone")
core.SetEnabled("Alpha", false)
eq(Model.Changed(alpha), true, "changed: one turned off")
Model.ResetModule("Bags")
eq(Model.Changed(bags), false, "changed: a module reset has nothing changed")
eq(bags.db.sort .. tostring(bags.db.junk), "namefalse", "changed: and reads its base again")
core.SetEnabled("Alpha", true)
alpha.db.enabled = nil
core.SetOption("Bags", "sort", "kind")
core.SetOption("Bags", "junk", true)

-- NEW marks. 0.9.0 isn't released, so what it adds is seen by what it is; 0.8.0 is, and is seen
-- by the version.
core.db.seenVersion = "0.7.0"
Model.MarkNew()
eq(Model.IsNew("Zed") and Model.ModuleNew("Zed"), true, "new: a module added since the version last seen")
eq(Model.IsNew("Bags"), true, "new: a module with a new option")
eq(Model.ModuleNew("Bags"), false, "new: which isn't new itself")
eq(Model.IsNew(Model.Option(bags, "counterBig")), true, "new: the option")
eq(Model.PartNew(bags, "counter") and not Model.PartNew(bags, "junk"), true, "new: and its part")
eq(Model.FirstNew(), "Bags", "new: the first in the page's order")
eq(Model.GroupNew("items") and not Model.GroupNew("character"), true,
    "new: a group's tab is marked while a module in it is")
eq(Model.See("Zed"), true, "new: seeing a module")
eq(Model.IsNew("Zed"), false, "new: takes its marks away")
eq(Model.See("Bags") and Model.IsNew("Bags"), false, "new: what isn't released yet goes once seen too")
eq(core.db.seenUnreleased.Bags, "counterBig@0.9.0", "new: saved as what of it is unreleased")
local colorOption = Model.Option(bags, "counterColor")
colorOption.changed = "0.9.0"
Model.MarkNew()
eq(tostring(Model.IsNew(colorOption)) .. tostring(Model.IsNew(Model.Option(bags, "counterBig"))), "truetrue",
    "new: a later build's change marks the module again, all it has unreleased")
eq(Model.IsNew(colorOption) and core.db.seenUnreleased.Bags, nil, "new: and forgets what was seen of it")
colorOption.changed = nil
Model.MarkNew()
eq(Model.See("Alpha"), false, "new: nothing to see in one with no marks")
Model.ResetSeen()
eq(tostring(Model.IsNew("Zed")) .. tostring(next(core.db.seenModules)), "falsenil",
    "new: reset goes back to the release before, which had it, and forgets what was seen since")
eq(Model.GroupNew("items"), true, "new: a group's tab keeps its mark while one module in it is marked")
eq(Model.LastRelease(), "0.8.0", "new: the last release is the newest with a date")

-- Search.
local function found(text, state)
    local list = {}
    for i, result in ipairs(Model.Search(text, state)) do
        list[i] = result.kind .. ":" .. result.name .. (result.partKey and "/" .. result.partKey or "")
            .. (result.key and "." .. result.key or "")
    end
    return list
end
same(found(""), {}, "search: nothing for nothing")
same(found("JUNK"), { "part:Bags/junk" }, "search: a part, by name or description, whatever the case")
same(found("how to sort"), { "option:Bags.sort" }, "search: an option by its description")
same(found("long story"), { "module:Zed" }, "search: a module by its notice")

-- Limits: a module's own notices with no condition and nothing to press, for the head's icon.
do
    local always = { text = "Waits for combat." }
    local list = { always, { text = "Off.", shown = nothing }, { text = "Turn on.", button = "Go", fn = nothing },
        { text = "Elsewhere.", goTo = { module = "Bags", key = "sort" } }, { text = "A part's.", part = "junk" } }
    list[#list + 1] = { text = "An option's.", option = "sort" }
    local fake = { notice = list }
    same(Model.Limits(fake), { always }, "limits: only the always-there notice with nothing to press")
    -- A notice about one option shows while that option is on, or by its own `shown`.
    local about = { option = "sort" }
    eq(Model.OptionNoticeShown({ db = { sort = "name" } }, about), true, "option notice: a dropdown that isn't off")
    eq(Model.OptionNoticeShown({ db = { sort = "off" } }, about), false, "option notice: a dropdown at off")
    eq(Model.OptionNoticeShown({ db = { sort = false } }, about), false, "option notice: a checkbox unticked")
    eq(Model.OptionNoticeShown({ db = { sort = false } }, { option = "sort", shown = function() return 1 end }),
        true, "option notice: its own shown decides")
    fake.locked = true
    same(Model.Limits(fake), {}, "limits: none for a locked module, whose notice says why")
end

-- Examples: what a module or part would say in chat, as its options are now.
do
    same(Model.Example(bags), {}, "example: none for a module without one")
    function bags:example()
        return self.db.deep and "Sorted deep." or nil
    end
    bags.db.deep = true
    same(Model.Example(bags), { "Sorted deep." }, "example: one line, as a list")
    bags.db.deep = nil
    same(Model.Example(bags), {}, "example: none while it would say nothing as set")
    function counter:example()
        return { "Counted 12 slots.", 3, "4 free." }
    end
    same(Model.Example(bags, "counter"), { "Counted 12 slots.", "4 free." }, "example: a part's, only its strings")
    same(Model.Example(bags, "junk"), {}, "example: none for a part without one")
    same(Model.Example(bags, "gone"), {}, "example: none for a part that isn't there")
    counter.chatKey = "counterBig"
    same(Model.Example(bags, "counter"), {}, "example: none while its own Chat Messages checkbox is off")
    counter.chatKey = nil
    bags.db.chat = "off"
    same(Model.Example(bags), {}, "example: none while its module's Chat Messages is Off")
    bags.db.chat = "game"
    eq(select(2, Model.Example(bags, "counter")), "game", "example: in the style its Chat Messages picks")
    bags.db.chat = nil
    bags.locked = true
    same(Model.Example(bags), {}, "example: none for a locked module")
    bags.locked = nil
    bags.example, counter.example = nil, nil
end
same(found("big"), { "option:Bags/counter.counterBig" }, "search: a part's option, with its part")
same(found("trace"), {}, "search: not a Debug page option")
eq(Model.Search("big")[1].path, "Items > Bags > Slot Counter", "search: a path of group, module, and part")
same(found("a", "off"), { "module:Zed" }, "search: only what is off")
same(found(nil, "changed"), { "module:Bags", "option:Bags.sort", "part:Bags/junk" },
    "search: everything changed, with no text")
same(found(nil, "new"), { "module:Bags", "part:Bags/counter", "option:Bags/counter.counterBig" },
    "search: everything new, a part with something new in it too")
same(found("zed", "on"), {}, "search: a state narrows what the text finds")
-- Tool pages, by their title alone: a part's with its part, a module's own with none.
same(found("counts"), { "page:Bags/counter", "part:Bags/counter" },
    "search: a part's tool page by its title, before the part its description names")
eq(Model.Search("counts")[1].path, "Items > Bags > Slot Counter", "search: a page's path names its part")
same(found("counts", "on"), { "page:Bags/counter", "part:Bags/counter" }, "search: a page whose part is on, for On")
same(found("counts", "off"), {}, "search: not for Off while its part is on")
same(found("counts", "changed"), {}, "search: a page has nothing to change")
do
    local list = found("old")
    eq(list[1] .. " " .. list[2], "module:Old page:Old", "search: a module's own page after its module")
    old.locked = true
    same(found("old"), { "module:Old" }, "search: no page of a locked module")
    old.locked = nil
end
for _, result in ipairs(Model.Search(nil, "on")) do
    eq(result.kind ~= "page", true, "search: a state with no text lists no pages")
end

-- Ranking: how well a name answers the text, then a module before a part before an option, then
-- the page's order, every group in one list.
eq(Model.NameRank("outline", "outline"), 1, "rank: the whole name")
eq(Model.NameRank("outline color", "outline"), 2, "rank: its start")
eq(Model.NameRank("text outline", "outline"), 3, "rank: a word's start")
eq(Model.NameRank("(outline)", "outline"), 3, "rank: a word's start after punctuation")
eq(Model.NameRank("nooutline", "outline"), 4, "rank: anywhere in it")
eq(Model.NameRank("bold", "outline"), nil, "rank: not in it")
do
    same(found("OUTLINE"), { "option:Look.outline", "option:Look.textOutline", "module:Look", "option:Look.glow" },
        "search: the whole name first, a word's start, then a hit in a description, module first")
    same(found("s"), { "part:Bags/counter", "option:Bags.sort", "option:Bags.sizeOn", "option:Bags.size",
        "module:Bags", "page:Bags/counter", "module:Look", "module:Zed", "part:Bags/junk", "option:Look.glow" },
        "search: every group in one list, ranked, a tool page by its title")
    eq(Model.Search("outline")[1].path, "Interface > Look", "search: a result says where it is")
    -- The same results laid out by where they are: a heading per group, a bar per module, and
    -- under it its parts and options found.
    local function laid(group)
        local items, groups = Model.SearchLayout(Model.Search("s"), group)
        local list, counts, total = {}, {}, 0
        for i, item in ipairs(items) do
            if item.kind == "group" then
                list[i] = "group:" .. item.key
            elseif item.kind == "module" then
                list[i] = string.format("module:%s %d%s", item.name, item.count, item.matched and " matched" or "")
            else
                list[i] = item.kind .. ":" .. item.name .. "." .. (item.key or item.partKey)
            end
        end
        for i, each in ipairs(groups) do
            counts[i] = each.key .. " " .. each.count
            total = total + each.count
        end
        return list, counts, total
    end
    local list, counts, total = laid()
    eq(total, #Model.Search("s"), "search layout: the groups' counts add up to every result")
    eq(list[1]:match("^group:") ~= nil, true, "search layout: a group's heading first")
    eq(list[2]:match("^module:") ~= nil, true, "search layout: then a module's bar")
    local seen, at = {}, {}
    for i, line in ipairs(list) do
        seen[line], at[line] = true, i
    end
    eq(seen["module:Bags 6 matched"], true, "search layout: a module found by itself, with how many of its rows were")
    eq(seen["module:Look 1 matched"], true, "search layout: each module once")
    eq(seen["page:Bags.counter"], true, "search layout: a tool page under its module, by its part")
    eq(at["part:Bags.counter"] == at["module:Bags 6 matched"] + 1, true,
        "search layout: a module's rows under its bar, best first")
    eq(at["option:Look.glow"] == at["module:Look 1 matched"] + 1, true, "search layout: an option under its own module")
    local narrowed, all = laid("items")
    same(all, counts, "search layout: every group with a result is counted, narrowed or not")
    eq(narrowed[1], "group:items", "search layout: narrowed to a group, its heading")
    for i, line in ipairs(narrowed) do
        eq(i == 1 or line:match("^group:") == nil, true, "search layout: narrowed, no other group's heading")
        eq(line:match("Look") == nil, true, "search layout: narrowed, no other group's modules")
    end
    same((Model.SearchLayout({})), {}, "search layout: nothing for nothing")
end

-- Another addon doing the same job (Data/Overlaps.lua, through Lib/OtherAddons.lua): a gray row per
-- wording for a loaded addon, under the part's band for a part's, shown while ours is on and the
-- other addon's feature is too. Made at the first look, after login, so on a Core of its own.
do
    local c2 = T.Core()
    local ns2 = c2.ns
    T.load("Locales/enUS/System", ns2)
    T.load("Lib/OtherAddons", ns2)
    T.load("Lib/SettingsKit", ns2)
    T.load("Settings/Model", ns2)
    local Model2 = ns2.SettingsModel
    local loadedAddons = { Busy = true, Twin = true, Other = true, Hushed = true }
    C_AddOns = { IsAddOnLoaded = function(name) return loadedAddons[name] == true end }
    local busy = { on = true }
    ns2.Data = { overlaps = {
        { addon = "Busy", title = "Busy", module = "Lap", part = "dup", on = function() return busy.on end },
        { addon = "Gone", title = "Gone", module = "Lap", part = "dup" },
        { addon = "Hushed", title = "Hushed", module = "Lap", part = "dup", quiet = true },
        { addon = "Twin", title = "Twin", module = "Lap", text = "Another map addon is loaded." },
        { addon = "Other", title = "Other", module = "Lap", text = "Another map addon is loaded." },
    } }
    local lap = ns2.NewModule("Lap", "Laps.", { enabled = true })
    lap.title, lap.group = "Lap", "items"
    lap.notice = { text = "Its own.", shown = function() return true end }
    lap:NewPart({ key = "dup", name = "Dup", description = "Does it twice." }, { dup = true })
    lap:NewPart({ key = "solo", name = "Solo", description = "Does it once." }, { solo = true })
    c2.Login()
    local notices = Model2.Notices(lap)
    local texts = {}
    for i, notice in ipairs(notices) do
        texts[i] = notice.text .. "@" .. tostring(notice.part)
    end
    same(texts, { "Its own.@nil", "Another map addon is loaded.@nil", "Busy does this too, so turn one of them off.@dup" },
        "overlaps: after the module's own, a row per wording, none for an addon not loaded or a quiet one")
    eq(notices[3].description, ns2.L.OVERLAP_NOTICE_DESC, "overlaps: the shared tooltip")
    eq(Model2.Notices(lap)[3], notices[3], "overlaps: the same rows each time")
    eq(#Model2.Limits(lap), 0, "overlaps: never a limit behind the info icon")
    eq(notices[3].shown(), true, "overlaps: shown while the part and the other addon's feature are on")
    busy.on = false
    eq(notices[3].shown(), false, "overlaps: not while the other addon has it off")
    busy.on = true
    ns2.SetOption("Lap", "dup", false)
    eq(notices[3].shown(), false, "overlaps: not while our part is off")
    ns2.SetOption("Lap", "dup", true)
    eq(notices[2].shown(), true, "overlaps: a module's, while either addon of its wording is on")
    loadedAddons.Twin = false
    eq(notices[2].shown(), true, "overlaps: the other one is enough")
    ns2.SetEnabled("Lap", false)
    eq(notices[2].shown(), false, "overlaps: not while our module is off")
    eq(notices[3].shown(), false, "overlaps: nor its parts'")
    C_AddOns = nil
end

-- A place by name, from any release.
core.Store.ModuleMoved("OldCounter", { module = "Bags", part = "counter", options = { big = "counterBig" } })
core.Store.ModuleMoved("OldSort", { module = "Bags", option = "sort", value = "kind" })
core.Store.ModuleMoved("OldBags", { module = "Bags" })
core.Store.OptionMoved("Zed", "quiet", "Bags", "deep")
same({ Model.Resolve("Bags") }, { "Bags" }, "resolve: a module")
same({ Model.Resolve("Bags", "junk") }, { "Bags", "junk" }, "resolve: a part")
same({ Model.Resolve("Bags", "counterColor") }, { "Bags", "counter", "counterColor" },
    "resolve: an option, with the part it's under")
same({ Model.Resolve("OldCounter") }, { "Bags", "counter" }, "resolve: a module that became a part")
same({ Model.Resolve("OldCounter", "big") }, { "Bags", "counter", "counterBig" }, "resolve: and its option")
same({ Model.Resolve("OldSort") }, { "Bags", nil, "sort" }, "resolve: a module that became an option")
same({ Model.Resolve("OldBags") }, { "Bags" }, "resolve: a module renamed")
same({ Model.Resolve("Zed", "quiet") }, { "Bags", nil, "deep" }, "resolve: an option that moved out")
same({ Model.Resolve("Tool") }, {}, "resolve: nowhere for a tool that isn't on the page")
same({ Model.Resolve("Nope") }, {}, "resolve: nor for a name that never was")

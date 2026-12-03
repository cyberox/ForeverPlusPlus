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
bags:NewPart({ key = "open", name = "Open", choices = { { "off", "Off" }, { "all", "All" } } }, { open = "all" })

-- Two that no order names, a tool, one with a category from before 2.0.0, and one with nothing.
local zed = core.NewModule("Zed", "Zed.", { enabled = false, loud = true })
zed.title, zed.group, zed.added = "Zed", "items", "0.8.0"
zed.options = { { key = "loud", name = "Loud" } }
zed.notice = { text = "Needs a thing.", description = "A long story." }
local alpha = core.NewModule("Alpha", "Alpha.", { enabled = true })
alpha.title, alpha.group = "alpha", "items"
local tool = core.NewModule("Tool", "Tool.", {})
tool.alwaysOn = true
-- What keeps the Favorites, as Modules/System/Favorites.lua makes it.
local keeper = core.NewModule("Favorites", "Favorites.", { enabled = true, list = {} })
keeper.alwaysOn, keeper.perProfile = true, { list = true }
local old = core.NewModule("Old", "Old.", { enabled = true })
old.title, old.category = "Old", "professions"
function old:BuildPage() end

core.changelog = { { version = "0.9.0" }, { version = "0.8.0", date = "2026-01-01" },
    { version = "0.7.0", date = "2025-12-01" } }
c.Login()

-- Groups.
same(Model.Modules("items"), { "Bags", "Alpha", "Zed" },
    "groups: the order's modules first, then the rest by title, and no tool")
same(Model.Modules("character"), { "Old" }, "groups: a category that's gone leads to its group")
same(Model.All(), { "Bags", "Alpha", "Zed", "Old" }, "groups: every module, in the tabs' order")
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
-- Home's You Changed, and its Undo All.
core.SetOption("Bags", "counterBig", true)
local list = {}
for i, result in ipairs(Model.ChangedList()) do
    list[i] = string.format("%s %s %s (%s)", result.kind, result.name, result.key or result.partKey or "-", result.path)
end
same(list, {
    "option Bags sort (Items > Bags)",
    "option Bags counterBig (Items > Bags > Slot Counter)",
    "part Bags junk (Items > Bags)",
    "module Alpha - (Items > alpha)",
}, "changed: the list, a module's own options, its parts' and parts, and a module turned off")
Model.ResetModule("Bags")
eq(#Model.ChangedList(), 1, "changed: a module reset is out of the list")
eq(bags.db.sort .. tostring(bags.db.junk), "namefalse", "changed: and reads its base again")
Model.UndoAll()
eq(#Model.ChangedList(), 0, "changed: undo all leaves nothing")
eq(alpha.db.enabled and alpha.enabled, true, "changed: and a module turned off is back on")
core.SetOption("Bags", "sort", "kind")
core.SetOption("Bags", "junk", true)

-- Favorites: a module or a part of one, saved by its switch id, listed in the page's order.
local firstPart = Model.Parts(bags)[1]
eq(#Model.Favorites(), 0, "favorites: none to start with")
Model.SetFavorite("Bags", firstPart.key, true)
Model.SetFavorite("Alpha", nil, true)
Model.SetFavorite("Gone", nil, true)
eq(Model.IsFavorite("Alpha"), true, "favorites: a module")
eq(Model.IsFavorite("Bags", firstPart.key), true, "favorites: a part")
eq(Model.IsFavorite("Bags"), false, "favorites: which doesn't star its module")
eq(keeper.db.list["Bags:" .. firstPart.key], true, "favorites: a part is saved by its switch's id")
local starred = Model.Favorites()
eq(#starred, 2, "favorites: only what's on the page is listed")
same({ starred[1].kind, starred[1].name, starred[1].partKey }, { "part", "Bags", firstPart.key },
    "favorites: a part's result, in the page's order")
same({ starred[2].kind, starred[2].name }, { "module", "Alpha" }, "favorites: a module's result")
Model.SetFavorite("Alpha", nil, false)
eq(Model.IsFavorite("Alpha"), false, "favorites: and no longer one")
eq(keeper.db.list.Gone, true, "favorites: one this client doesn't have stays saved")

-- NEW marks. 0.9.0 isn't released, so what it adds stays marked; 0.8.0 is, and is seen once.
core.db.seenVersion = "0.7.0"
Model.MarkNew()
eq(Model.IsNew("Zed") and Model.ModuleNew("Zed"), true, "new: a module added since the version last seen")
eq(Model.IsNew("Bags"), true, "new: a module with a new option")
eq(Model.ModuleNew("Bags"), false, "new: which isn't new itself")
eq(Model.IsNew(Model.Option(bags, "counterBig")), true, "new: the option")
eq(Model.PartNew(bags, "counter") and not Model.PartNew(bags, "junk"), true, "new: and its part")
eq(Model.FirstNew(), "Bags", "new: the first in the page's order")
local stops = Model.Tour()
same({ #stops, stops[1].name, stops[1].partKey, stops[1].key, stops[2].name, stops[2].key },
    { 2, "Bags", "counter", "counterBig", "Zed", nil }, "new: a tour stops at each new option, and once at a new module")
eq(Model.See("Zed"), true, "new: seeing a module")
eq(Model.IsNew("Zed"), false, "new: takes its marks away")
eq(Model.See("Bags") and Model.IsNew("Bags"), true, "new: but not what isn't released yet")
eq(Model.See("Alpha"), false, "new: nothing to see in one with no marks")
Model.ResetSeen()
eq(tostring(Model.IsNew("Zed")) .. tostring(next(core.db.seenModules)), "falsenil",
    "new: reset goes back to the release before, which had it, and forgets what was seen since")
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
same(found("big"), { "option:Bags/counter.counterBig" }, "search: a part's option, with its part")
same(found("trace"), {}, "search: not a Debug page option")
eq(Model.Search("big")[1].path, "Items > Bags > Slot Counter", "search: a path of group, module, and part")
same(found("a", "off"), { "module:Zed" }, "search: only what is off")
same(found(nil, "changed"), { "module:Bags", "option:Bags.sort", "part:Bags/junk" },
    "search: everything changed, with no text")
same(found(nil, "new"), { "module:Bags", "part:Bags/counter", "option:Bags/counter.counterBig" },
    "search: everything new, a part with something new in it too")
same(found("zed", "on"), {}, "search: a state narrows what the text finds")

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

-- Store: the saved variables' layout, the steps that bring it up to date (Professions' own among
-- them), module.db, each profile's root, and a profile based on a preset.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

local Store = ns.Store

-- A fresh install is current at once and runs no steps.
local ran = {}
Store.Step(1, function(db) ran[#ran + 1] = "1:" .. tostring(db.modules ~= nil) end)
Store.Step(2, function(db)
    ran[#ran + 1] = "2"
    Store.Split(db, { TalentPlanner = { builds = true } })
end)
Store.Step(3, function(db)
    ran[#ran + 1] = "3"
    Store.Rename(db, { BagSlots = "BagSlotCounter" })
end)
Store.CharacterStep(2, function(char, db)
    Store.Claim(char, db, "TalentPlanner", "builds", function(entries)
        local mine = entries["G-1"] and { [1] = entries["G-1"] }
        entries["G-1"] = nil
        return mine
    end)
end)
local freshDB, freshChar = {}, {}
eq(Store.Upgrade(freshDB, freshChar), true, "store: empty saved variables are a fresh install")
eq(#ran, 0, "store: a fresh install runs no account steps")
eq(freshDB.version, Store.VERSION, "store: a fresh install is current")
eq(freshChar.version, Store.VERSION, "store: a fresh character is current")

-- The 0.8 layout: every setting and table in `modules`, under the old names.
local oldDB = { seenModules = { BagSlots = "0.8.2" }, modules = {
    BagSlots = { enabled = true, size = "large", position = "top" },
    TalentPlanner = { enabled = true, builds = { ["G-1"] = { active = 1 }, ["H-1"] = { active = 2 } } },
} }
local oldChar = {}
eq(Store.Upgrade(oldDB, oldChar), false, "store: saved settings aren't a fresh install")
eq(table.concat(ran, ","), "1:true,2,3", "store: steps run in version order, version 1 on the old layout")
eq(oldDB.modules, nil, "store: the old layout is gone")
eq(oldDB.settings.BagSlotCounter.position, "top", "store: settings follow a renamed module")
eq(oldDB.settings.BagSlots, nil, "store: the old name is gone")
eq(oldDB.seenModules.BagSlotCounter, "0.8.2", "store: the version a module was seen in follows it")
eq(oldChar.data.TalentPlanner.builds[1].active, 1, "store: a character takes its own data")
eq(oldDB.unclaimed.TalentPlanner.builds["H-1"].active, 2, "store: another character's data waits")
ran = {}
Store.Upgrade(oldDB, oldChar)
eq(#ran, 0, "store: each step runs once")

-- Saved variables from a newer release keep their version and run no steps: lowering it would
-- make that release run its steps on them again.
local newerDB, newerChar = { version = Store.VERSION + 1, settings = {} }, { version = Store.VERSION + 1 }
eq(Store.Upgrade(newerDB, newerChar), false, "store: a newer release's saved variables aren't a fresh install")
eq(#ran, 0, "store: and run no steps")
eq(newerDB.version, Store.VERSION + 1, "store: a newer account version is never lowered")
eq(newerChar.version, Store.VERSION + 1, "store: nor a newer character version")
-- Each of the two on its own: a character last seen under a newer release, on an older account.
local mixedChar = { version = Store.VERSION + 1 }
Store.Upgrade({ version = Store.VERSION, settings = {} }, mixedChar)
eq(mixedChar.version, Store.VERSION + 1, "store: a newer character version stays beside a current account")
local olderChar = { version = Store.VERSION - 1 }
Store.Upgrade(newerDB, olderChar)
eq(olderChar.version, Store.VERSION, "store: an older character is still brought up to date")
eq(newerDB.version, Store.VERSION + 1, "store: beside an account that stays newer")

-- What a module reads and writes.
local defaults = { enabled = true, size = "large", position = "bottomright", banks = {}, seen = { list = {} } }
oldDB.settings.BagSlotCounter.stale = 5
oldDB.data.BagSlotCounter = { gone = {} }
local view = Store.Load(oldDB, oldChar, "BagSlotCounter", defaults)
local settings = oldDB.settings.BagSlotCounter
eq(view.size, "large", "store: a setting reads its default")
eq(settings.size, nil, "store: the 0.8 layout's settings at their default are dropped")
eq(settings.stale, nil, "store: a setting the defaults dropped is cleared")
eq(view.position, "top", "store: a changed setting reads what was chosen")
view.position = "bottomright"
eq(settings.position, "bottomright", "store: a choice at the default stays saved")
defaults.position = "left" -- a later release's new default
eq(view.position, "bottomright", "store: so a new default doesn't change the player's choice")
view.position = nil
eq(settings.position, nil, "store: nil forgets the choice")
eq(view.position, "left", "store: and the new default reads back")
defaults.position = "bottomright"
view.size = "huge"
eq(settings.size, "huge", "store: a changed setting is saved")
eq(type(view.banks), "table", "store: data reads its table")
eq(oldDB.data.BagSlotCounter.banks, view.banks, "store: data is saved apart from settings")
eq(type(view.seen.list), "table", "store: data is filled with its default tables")
eq(oldDB.data.BagSlotCounter.gone, nil, "store: data the defaults dropped is cleared")
local plans = Store.Load(oldDB, oldChar, "TalentPlanner", { enabled = true, builds = {} }, { builds = true })
eq(plans.builds[1].active, 1, "store: per-character data reads the character's table")
plans.builds[2] = { active = 3 }
eq(oldChar.data.TalentPlanner.builds[2].active, 3, "store: per-character data is saved for the character")
-- A key moved out of perCharacter takes the character's data to the account, and back.
local moved = Store.Load(oldDB, oldChar, "TalentPlanner", { enabled = true, builds = {} })
eq(moved.builds[2].active, 3, "store: data moved to the account keeps what the character had")
eq(oldChar.data.TalentPlanner.builds, nil, "store: data moved to the account leaves the character")
moved = Store.Load(oldDB, oldChar, "TalentPlanner", { enabled = true, builds = {} }, { builds = true })
eq(moved.builds[2].active, 3, "store: data moved back to the character comes along")
-- A linked setting (one of Blizzard's) reads and writes elsewhere, and nothing of it is saved.
local blizzard = { value = false, sets = {} }
oldDB.settings.WorldMap = { coordsTenths = true }
local linkedView = Store.Load(oldDB, oldChar, "WorldMap", { enabled = true, coordsTenths = false }, nil, {
    coordsTenths = {
        get = function() return blizzard.value end,
        set = function(value) blizzard.sets[#blizzard.sets + 1] = tostring(value) end,
    },
})
eq(oldDB.settings.WorldMap.coordsTenths, nil, "store: a linked setting saved here is dropped")
eq(linkedView.coordsTenths, false, "store: a linked setting reads its own value")
blizzard.value = true
eq(linkedView.coordsTenths, true, "store: a linked setting follows its own value")
linkedView.coordsTenths = false
linkedView.coordsTenths = nil
eq(table.concat(blizzard.sets, ","), "false,nil", "store: setting a linked setting sets it there")
eq(oldDB.settings.WorldMap.coordsTenths, nil, "store: setting a linked setting saves nothing here")
oldDB.unclaimed.Gone = { list = { a = {} } }
Store.Prune(oldDB, oldChar, { BagSlotCounter = true })
eq(oldDB.settings.TalentPlanner, nil, "store: a module that's gone loses its settings")
eq(oldDB.unclaimed.Gone, nil, "store: a module that's gone loses its unclaimed data")
view.size = nil
Store.Tidy(oldDB, oldChar)
eq(oldDB.settings.BagSlotCounter, nil, "store: tidy drops a module with no changed settings")
eq(oldDB.data.BagSlotCounter, nil, "store: tidy drops data with nothing collected")
view.position = "top"
eq(oldDB.settings.BagSlotCounter.position, "top", "store: a write after tidy is saved again")
eq(type(view.seen.list), "table", "store: data after tidy is made again")
view.banks.x = 1
eq(oldDB.data.BagSlotCounter.banks.x, 1, "store: data made again is saved")

-- Profiles: Default is the account's own settings and data, so saved variables from before
-- profiles read the same; another profile is a root of its own, read through the same view once
-- it's in use.
local pdb = {
    version = 5,
    settings = { Win = { enabled = true, size = 3, gone = 1 } },
    data = { Win = { positions = { Bags = { x = 1 } }, prices = { a = 5 } } },
    profiles = { raid = { name = "Raid",
        settings = { Win = { size = 9, stale = true }, Gone = { enabled = true } },
        data = { Win = { positions = { Bags = { x = 2 } }, prices = { stray = 1 } }, Gone = { list = { a = {} } } } } },
}
local pchar = { version = 5 }
Store.Upgrade(pdb, pchar)
eq(pdb.version, Store.VERSION, "profiles: the layout is current")
eq(pdb.settings.Win.size, 3, "profiles: updating keeps Default's settings where they were")
local winDefaults = { enabled = false, size = 1, positions = {}, prices = {} }
local win = Store.Load(pdb, pchar, "Win", winDefaults, nil, nil, { positions = true })
eq(win.size, 3, "profiles: Default reads the account's settings")
eq(win.positions.Bags.x, 1, "profiles: Default's profile data is where it always was")
eq(pdb.settings.Win.gone, nil, "profiles: Default's dropped settings are cleared")
eq(pdb.profiles.raid.settings.Win.stale, nil, "profiles: another profile's dropped settings are cleared too")
eq(pdb.profiles.raid.data.Win.prices, nil, "profiles: a profile keeps only its profile data")
eq(pdb.profiles.raid.data.Win.positions.Bags.x, 2, "profiles: and keeps its own profile data")
Store.profile = "raid"
eq(win.size, 9, "profiles: switching changes what the view reads")
eq(win.enabled, false, "profiles: what a profile hasn't set reads the default")
eq(win.positions.Bags.x, 2, "profiles: profile data follows the profile")
eq(win.prices.a, 5, "profiles: account data stays the account's")
win.size = 4
eq(pdb.profiles.raid.settings.Win.size, 4, "profiles: a write goes to the profile in use")
eq(pdb.settings.Win.size, 3, "profiles: and leaves Default alone")
Store.profile = "missing"
eq(win.size, 3, "profiles: a profile that isn't there reads Default")
Store.profile = nil
Store.Prune(pdb, pchar, { Win = true })
eq(pdb.profiles.raid.settings.Gone, nil, "profiles: prune treats every profile")
eq(pdb.profiles.raid.data.Gone, nil, "profiles: prune treats every profile's data")
pdb.profiles.empty = { name = "Empty", settings = { Win = {} }, data = { Win = { positions = {} } } }
Store.Tidy(pdb, pchar)
eq(next(pdb.profiles.empty.settings), nil, "profiles: tidy treats every profile")
eq(pdb.profiles.empty.name, "Empty", "profiles: tidy keeps a profile with nothing changed")
Store.Rename(pdb, { Win = "Window" })
eq(pdb.profiles.raid.settings.Window.size, 4, "profiles: renaming a module renames it in every profile")

-- Version 7: Recipe Colors and Item Tooltips' Crafting Costs become parts of the Professions module.
-- Its step, from the module's own file, in an `ns` with only what the step and the file's load use.
do
    local into = {
        L = {}, Store = Store, Prices = ns.Prices,
        Migrate = function(version, fn) Store.Step(version, fn) end,
        MoveSettings = function(from, to, keys) -- Core's
            for new, old in pairs(keys) do
                if type(new) == "number" then
                    new = old
                end
                if from[old] ~= nil then
                    to[new] = from[old]
                end
            end
        end,
        NewModule = function() return {} end,
        Fonts = { Follow = function() end }, -- the parts' text look, which this spec doesn't use
        GameData = ns.GameData, Professions = ns.Professions, -- the preview's sample recipes
    }
    T.load("Modules/Character/Professions/Professions", into)

    -- As 1.4.0 saved it (layout 5), with three more profiles to see each case in every profile.
    local db = {
        version = 5,
        seenModules = { RecipeColors = "1.4.0", ItemTooltips = "1.4.0" },
        settings = {
            -- Recipe Colors off, and Item Tooltips' Auction Prices off, so Crafting Costs showed nothing.
            RecipeColors = { enabled = false, highlight = false },
            ItemTooltips = { auction = false, mode = "one" },
        },
        data = {
            ItemTooltips = { vendor = { [2320] = 9 }, houses = { ["Realm-Horde"] = { scannedAt = 1 } } },
            MinimapButton = { quickToggles = { RecipeColors = true, ItemTooltips = false } },
        },
        profiles = {
            -- Recipe Colors on with an option changed, Crafting Costs off, Profit in Recipe List on.
            raid = { name = "Raid", settings = {
                RecipeColors = { enabled = true, gray = false },
                ItemTooltips = { crafting = false, craftingRows = true },
            }, data = { MinimapButton = { quickToggles = { RecipeColors = false } } } },
            -- Item Tooltips off: Crafting Costs showed nothing.
            alt = { name = "Alt", settings = { ItemTooltips = { enabled = false } }, data = {} },
            -- Everything at its default.
            fresh = { name = "Fresh", settings = {}, data = {} },
        },
    }
    Store.Upgrade(db, { version = 5 })

    local new = db.settings.Professions
    same(new, { enabled = false, recipeColors = false, skillUps = false, crafting = false, highlight = false },
        "professions: everything off leaves the module off, each part off")
    eq(db.settings.RecipeColors, nil, "professions: Recipe Colors' settings are gone")
    eq(db.settings.ItemTooltips.mode, "one", "professions: Item Tooltips keeps its own settings")
    eq(db.settings.ItemTooltips.auction, false, "professions: and its Auction Prices stays off")
    same(db.data.Professions, { vendor = { [2320] = 9 } }, "professions: merchant prices move")
    eq(db.data.ItemTooltips.vendor, nil, "professions: and leave Item Tooltips")
    eq(db.data.ItemTooltips.houses["Realm-Horde"].scannedAt, 1, "professions: auction prices stay")
    same(db.data.MinimapButton.quickToggles, { Professions = true, ItemTooltips = false },
        "professions: a quick toggle pick moves")
    same(db.seenModules, { Professions = "1.4.0", ItemTooltips = "1.4.0" },
        "professions: the version it was seen in moves")

    local raid = db.profiles.raid.settings
    same(raid.Professions, { recipeColors = true, gray = false, crafting = false },
        "professions: a part off, another on with its option, the module on")
    same(raid.ItemTooltips, {}, "professions: Crafting Costs' settings leave Item Tooltips")
    same(db.profiles.raid.data.MinimapButton.quickToggles, { Professions = false },
        "professions: a quick toggle taken out stays out, in another profile")

    same(db.profiles.alt.settings.Professions, { crafting = false },
        "professions: Item Tooltips off turns Crafting Costs off, the module stays on")
    eq(db.profiles.fresh.settings.Professions, nil, "professions: untouched defaults save nothing")

    -- What the module reads afterwards, through its defaults.
    local defaults = { enabled = true, recipeColors = true, highlight = true, gray = true,
        skillUps = true, skillUpsRows = "left", skillUpsDetail = true, crafting = true, craftingRows = true, vendor = {} }
    local view = Store.Load(db, {}, "Professions", defaults)
    eq(view.enabled, false, "professions: Default reads the module off")
    eq(view.vendor[2320], 9, "professions: and the merchant prices")
    Store.profile = "fresh"
    eq(view.enabled and view.recipeColors and view.skillUps and view.crafting, true,
        "professions: a profile at its defaults reads every part on")
    Store.profile = "raid"
    eq(view.crafting, false, "professions: another profile reads its own part off")
    Store.profile = nil
end

-- Presets: a profile based on one (its root's `preset`) reads, for a setting it hasn't set, what
-- the preset says (Lib/Presets.lua) before the default. One on no preset reads as it always did.
do
    ns.Presets.Register("spec", { title = "Spec" })
    local module = {
        name = "Bags", defaults = { enabled = false, size = 1, mode = "a", seen = {} },
        options = { { key = "size" }, { key = "mode" } },
        presets = { spec = { enabled = true, options = { size = 4 } } },
    }
    ns.modules, ns.order = { Bags = module }, { "Bags" }
    local db = { settings = { Bags = { mode = "b" } },
        profiles = { p1 = { name = "Plain", settings = { Bags = { size = 2 } } },
            p2 = { name = "Linked", preset = "spec", settings = {} } } }
    local view = Store.Load(db, {}, "Bags", module.defaults)
    eq(Store.Preset(db, nil), nil, "store: Default on no preset")
    eq(view.size .. "," .. view.mode .. "," .. tostring(view.enabled), "1,b,false",
        "store: a profile on no preset reads the player's, then the default")
    Store.SetPreset(db, nil, "spec")
    eq(db.preset, "spec", "store: Default's link is beside its settings")
    eq(Store.Preset(db, nil), "spec", "store: and reads back")
    eq(view.size .. "," .. view.mode .. "," .. tostring(view.enabled), "4,b,true",
        "store: then the player's, then the preset's, then the default, on/off too")
    eq(Store.Base(db, nil, "Bags", "size", module.defaults) .. "," .. Store.Base(db, nil, "Bags", "mode", module.defaults),
        "4,a", "store: the base is the preset's value, else the default")
    view.size = 1
    eq(db.settings.Bags.size, 1, "store: a choice at the default is saved over the preset")
    view.size = nil
    eq(view.size, 4, "store: and forgetting it reads the preset again")
    module.presets.spec.options.mode = "c" -- a later release adds to the preset
    eq(view.mode, "b", "store: the player's own choice stays theirs")
    view.mode = nil
    eq(view.mode, "c", "store: and once forgotten the preset's new value reaches them")
    module.presets.spec.options.mode = nil

    -- A name this version doesn't have reads as none, and stays saved.
    db.preset = "fromnewer"
    eq(Store.Preset(db, nil), nil, "store: an unknown preset reads as none")
    eq(view.size .. "," .. tostring(view.enabled), "1,false", "store: and the defaults read back")
    db.preset = 42
    eq(view.size, 1, "store: so does a value that isn't a name")
    db.preset = "spec"

    -- Each profile reads its own link.
    Store.profile = "p1"
    eq(view.size .. "," .. tostring(view.enabled), "2,false", "store: another profile on no preset")
    Store.profile = "p2"
    eq(view.size .. "," .. tostring(view.enabled), "4,true", "store: one based on the preset")
    eq(Store.Preset(db, "p2"), "spec", "store: by id")
    Store.profile = nil

    -- Tidying and pruning keep the link.
    Store.Tidy(db, {})
    Store.Prune(db, {}, { Bags = true })
    eq(db.preset .. "," .. db.profiles.p2.preset, "spec,spec", "store: tidying keeps the links")
    ns.modules, ns.order = nil, nil
end

-- Moves (a merge's Store.Move): written once, run on every profile at login and on an import from
-- an older layout. A fake merge: HideTabs goes into Chat as its `hideTabs` option, keeping its
-- delay, and its quick toggle and seen version follow.
do
    local saved = Store.VERSION
    Store.VERSION = saved + 1
    Store.KeyedByModule("Button", "toggles")
    Store.Move(saved + 1, function(root, db)
        local old = root.settings.HideTabs
        if old and old.enabled ~= nil then
            root.settings.Chat = root.settings.Chat or {}
            if root.settings.Chat.hideTabs == nil then
                root.settings.Chat.hideTabs = old.enabled
            end
        end
        Store.MoveModule(root, "HideTabs", "Chat", { tabDelay = "delay" }, db)
    end)
    local db = {
        version = saved,
        seenModules = { HideTabs = "1.8.0" },
        settings = { HideTabs = { enabled = true, delay = 3 }, Chat = { size = 12 },
            Button = { where = "minimap" } },
        data = { HideTabs = { history = { 1 } }, Button = { toggles = { HideTabs = true, Other = false } } },
        profiles = { p1 = { name = "Raid", settings = { HideTabs = { enabled = false },
            Chat = { hideTabs = true } }, data = {} } },
    }
    Store.Upgrade(db, {})
    same(db.settings.Chat, { size = 12, hideTabs = true, tabDelay = 3 }, "store: a move takes the old module in")
    eq(db.settings.HideTabs, nil, "store: and drops it")
    eq(db.data.HideTabs, nil, "store: its data too")
    same(db.data.Button.toggles, { Chat = true, Other = false }, "store: a table by module name is re-keyed")
    same(db.seenModules, { Chat = "1.8.0" }, "store: and so is the version it was seen in")
    eq(db.profiles.p1.settings.Chat.hideTabs, true, "store: a value the new module already has wins")
    eq(db.profiles.p1.settings.HideTabs, nil, "store: every profile is moved")
    eq(db.version, saved + 1, "store: the move is a step of its version")

    -- An import: text from before the move gets it, text from after doesn't need it.
    local root = { settings = { HideTabs = { enabled = true, delay = 5 } },
        data = { Button = { toggles = { HideTabs = false } } } }
    Store.ApplyMoves(root, saved)
    same(root.settings, { Chat = { hideTabs = true, tabDelay = 5 } }, "store: an import from before is moved")
    same(root.data.Button.toggles, { Chat = false }, "store: with its re-keyed data")
    local newer = { settings = { HideTabs = { enabled = true } } }
    Store.ApplyMoves(newer, saved + 1)
    eq(newer.settings.HideTabs.enabled, true, "store: one from after it isn't")
    local bare = { settings = "junk" }
    Store.ApplyMoves(bare)
    eq(type(bare.settings), "table", "store: pasted junk doesn't break a move")

    -- What a gone module read: saved (false too), else its default.
    local was = { settings = { Gone = { enabled = false, size = 3 } } }
    eq(Store.Was(was, "Gone", "enabled", true), false, "store: Was reads a saved false")
    eq(Store.Was(was, "Gone", "size", 1), 3, "store: Was reads a saved value")
    eq(Store.Was(was, "Gone", "mode", "a", { developer = "b" }), "a", "store: Was reads the default unset, on no preset")
    eq(Store.Was({}, "Gone", "enabled", true), true, "store: Was on a root with nothing")

    -- Rename re-keys the tables kept by module name too.
    local renamed = { settings = { Old = { enabled = true } }, data = { Button = { toggles = { Old = true } } } }
    Store.Rename(renamed, { Old = "New" })
    same(renamed.data.Button.toggles, { New = true }, "store: a rename re-keys a table by module name")
    Store.VERSION = saved
end

-- Moved names: where a module that's gone went, for API.lua and /fpp.
do
    Store.ModuleMoved("Gone", { module = "Chat", option = "mode", value = { "a", "b" } })
    eq(Store.MovedModule("Gone").module, "Chat", "store: a moved module's entry")
    eq(Store.MovedModule("Here"), nil, "store: none for a name never moved")
    eq(Store.MovedModules().Gone ~= nil, true, "store: listed")
    eq(Store.MovedOn(Store.MovedModule("Gone"), true, { mode = "b" }), true, "store: on at one of its values")
    eq(Store.MovedOn(Store.MovedModule("Gone"), true, { mode = "c" }), false, "store: off at another")
    eq(Store.MovedOn(Store.MovedModule("Gone"), false, { mode = "a" }), false, "store: off with its module")
    eq(Store.MovedOn({ module = "Chat", part = "p" }, true, { p = "off" }), false, "store: a part off")
    eq(Store.MovedOn({ module = "Chat", option = "o" }, true, { o = true }), true, "store: a checkbox on")
    eq(Store.MovedOn({ module = "Chat" }, true, {}), true, "store: a renamed module with its new one")
    Store.OptionMoved("Chat", "font", "Fonts", "face")
    eq(table.concat({ Store.MovedOption("Chat", "font") }, "."), "Fonts.face", "store: a moved option")
    eq(Store.MovedOption("Chat", "size"), nil, "store: one that didn't move")
end

-- Whether the saved file has a module on, read before login (Store.SavedOn).
do
    local db = {
        settings = { Compat = { enabled = true }, Other = { enabled = false }, Plain = { size = 2 } },
        profiles = { raid = { settings = { Other = { enabled = true } } } },
    }
    eq(Store.SavedOn(db, {}, "Compat"), true, "saved on: on in the Default profile")
    eq(Store.SavedOn(db, {}, "Other"), false, "saved on: saved off")
    eq(Store.SavedOn(db, {}, "Plain"), false, "saved on: never set, so its default (off)")
    eq(Store.SavedOn(db, {}, "Plain", nil, true), true, "saved on: never set, in a module that is on by default")
    eq(Store.SavedOn(db, {}, "Other", nil, true), false, "saved on: saved off, in a module that is on by default")
    eq(Store.SavedOn(db, {}, "Missing"), false, "saved on: no settings at all")
    eq(Store.SavedOn(db, { profile = "raid" }, "Other"), true, "saved on: on in the character's profile")
    eq(Store.SavedOn(db, { profile = "raid" }, "Compat"), false, "saved on: off in that profile")
    eq(Store.SavedOn(db, { profile = "gone" }, "Compat"), true, "saved on: a profile that's gone reads Default")
    eq(Store.SavedOn(nil, nil, "Compat"), false, "saved on: no saved file")
    eq(Store.SavedOn(db, nil, "Compat"), false, "saved on: a character never seen")
    eq(Store.SavedOn(db, {}, "Compat", "part"), false, "saved on: a part never set")
    db.settings.Compat.part = true
    eq(Store.SavedOn(db, {}, "Compat", "part"), true, "saved on: the module and its part")
    db.settings.Compat.enabled = false
    eq(Store.SavedOn(db, {}, "Compat", "part"), false, "saved on: a part of a module that's off")
end

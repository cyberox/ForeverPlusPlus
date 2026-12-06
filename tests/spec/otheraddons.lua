-- OtherAddons: whether we work with each other addon, read from the Compatible Addons module's parts,
-- with what 1.10.0 did by itself before login, and who hears of a change.
local T = ...
local ns, eq, same, ok = T.ns, T.eq, T.same, T.ok

local OtherAddons = ns.OtherAddons

-- Before login nothing is read: each addon is as 1.10.0 used it, and no mark shows in another
-- addon's window.
OtherAddons.Reset()
eq(OtherAddons.On("bagAddons"), true, "before login: bag addons are used")
eq(OtherAddons.On("openMap"), true, "before login: OpenMap is used")
eq(OtherAddons.On("journal"), true, "before login: DungeonJournal's maps are used")
eq(OtherAddons.On("questieDB"), true, "before login: QuestieDB is read")
eq(OtherAddons.On("totalRP3"), true, "before login: Total RP 3 is read")
eq(OtherAddons.On("polestar"), false, "before login: Polestar is new, and off")
eq(OtherAddons.On("nothing"), false, "before login: an addon we don't know is off")
eq(OtherAddons.Shows("journal", "upgrade"), false, "before login: no mark in another addon's window")

-- A mark's checkbox under an addon's part, by the mark's prefix.
eq(OtherAddons.MarkKey("journal", "upgrade"), "journalUpgrade", "mark key: the place, then the mark")
eq(OtherAddons.MarkKey("polestar", "known"), "polestarKnown", "mark key: another place and mark")
eq(OtherAddons.MarkKey("journal", "disenchant"), nil, "mark key: none for a mark that has no checkbox")
eq(OtherAddons.MarkKey("journal", nil), nil, "mark key: none for a walk with no prefix")

-- Once the module's settings can be read, they decide: the module's own checkbox, then the part's.
local modules, partOn = ns.modules, ns.PartOn
local db = { enabled = true, bagAddons = true, polestar = true, journal = false, questieDB = true,
    polestarUpgrade = true, polestarKnown = false, journalUpgrade = true }
ns.modules = { CompatibleAddons = { db = db } }
ns.PartOn = function(module, key)
    return module.db[key]
end
OtherAddons.Ready()
eq(OtherAddons.On("bagAddons"), true, "read: a part that is on")
eq(OtherAddons.On("journal"), false, "read: a part that is off")
eq(OtherAddons.On("totalRP3"), false, "read: a part this client doesn't have reads off")
eq(OtherAddons.Shows("polestar", "upgrade"), true, "shows: the part and the mark's checkbox are on")
eq(OtherAddons.Shows("polestar", "known"), false, "shows: the mark's checkbox is off")
eq(OtherAddons.Shows("journal", "upgrade"), false, "shows: the addon's part is off")
eq(OtherAddons.Shows("polestar", "disenchant"), false, "shows: a mark with no checkbox")
db.enabled = false
eq(OtherAddons.On("bagAddons"), false, "read: nothing is on while the module is off")
eq(OtherAddons.Shows("polestar", "upgrade"), false, "shows: nothing while the module is off")
db.enabled = true
local state = OtherAddons.State()
eq(state.polestar, true, "state: every key as it reads now")
eq(state.journal, false, "state: an off one too")

-- Whoever works with an addon hears which one changed.
local heard = {}
OtherAddons.OnChanged(function(key)
    heard[#heard + 1] = key
end)
OtherAddons.Changed("polestar")
OtherAddons.Changed("bagAddons")
eq(table.concat(heard, " "), "polestar bagAddons", "changed: each listener is told the key")

ns.modules, ns.PartOn = modules, partOn
OtherAddons.Reset()

-- Forever Leveling BiS is new, and off.
eq(OtherAddons.On("levelingBiS"), false, "before login: Forever Leveling BiS is new, and off")

-- Another addon doing the same job as a module or a part (Data/Overlaps.lua): the first entry for
-- that place whose addon is loaded and, where it can tell, has the feature on.
local loadedAddons = {}
C_AddOns = {
    IsAddOnLoaded = function(name)
        return loadedAddons[name] == true, loadedAddons[name] == true
    end,
}
local data = ns.Data
local feature = { on = true }
ns.Data = { overlaps = {
    { addon = "Plain", title = "Plain Addon", module = "Bags", part = "junk" },
    { addon = "Picky", title = "Picky Addon", module = "Bags", part = "junk",
        on = function() return feature.on end },
    { addon = "Picky", title = "Picky Addon", module = "Bags" },
    { addon = "Broken", title = "Broken Addon", module = "Loot", part = "fast",
        on = function() error("its saved table changed") end },
    { addon = "Quiet", title = "Quiet Addon", module = "Loot", part = "fast", quiet = true },
} }
eq(#OtherAddons.Overlaps("Bags", "junk"), 2, "overlaps: every entry for a part, held or not")
eq(#OtherAddons.Overlaps("Bags"), 1, "overlaps: the module's own apart from its parts'")
eq(#OtherAddons.Overlaps("Vendors", "junk"), 0, "overlaps: none for another module")
eq(OtherAddons.Overlap("Bags", "junk"), nil, "overlap: none while no such addon is loaded")
loadedAddons.Picky = true
same({ OtherAddons.Overlap("Bags", "junk") }, { "Picky Addon", ns.Data.overlaps[2] },
    "overlap: the addon's title and its entry, while it has the feature on")
eq(OtherAddons.Overlap("Bags"), "Picky Addon", "overlap: the module's own")
feature.on = false
eq(OtherAddons.Overlap("Bags", "junk"), nil, "overlap: none while the other addon has the feature off")
loadedAddons.Plain = true
eq(OtherAddons.Overlap("Bags", "junk"), "Plain Addon", "overlap: loaded is enough for an entry with no on")
feature.on = true
eq(OtherAddons.Overlap("Bags", "junk"), "Plain Addon", "overlap: the first that holds, in the list's order")
loadedAddons.Broken = true
eq(OtherAddons.OverlapOn(ns.Data.overlaps[4]), false, "overlap: an on that errors reads as off")
eq(OtherAddons.Overlap("Loot", "fast"), nil, "overlap: and the place has none")
loadedAddons.Quiet = true
eq(OtherAddons.Overlap("Loot", "fast"), "Quiet Addon", "overlap: a quiet one is still an overlap")
C_AddOns = nil
eq(OtherAddons.Overlap("Bags", "junk"), nil, "overlap: none on a client without C_AddOns")

-- The list itself, read against stand-ins for the other addons' saved settings and APIs.
ns.Data = data
T.load("Data/Overlaps")
T.load("Lib/LevelingBiS")
C_AddOns = {
    IsAddOnLoaded = function(name)
        return loadedAddons[name] == true
    end,
}
loadedAddons = { Leatrix_Plus = true, Questie = true, ["Prat-3.0"] = true, ForeverLevelingBiS = true,
    Baganator = true }
local byPlace = {}
for _, entry in ipairs(ns.Data.overlaps) do
    ok(type(entry.addon) == "string" and type(entry.title) == "string" and type(entry.module) == "string",
        "overlaps list: " .. tostring(entry.addon) .. " names its addon, its title, and our module")
    local place = entry.module .. "/" .. tostring(entry.part) .. "/" .. entry.addon
    eq(byPlace[place], nil, "overlaps list: " .. place .. " once")
    byPlace[place] = true
    eq(entry.on == nil or type(entry.on) == "function", true, "overlaps list: " .. place .. "'s on is a function")
    -- Nothing of the other addon's there: no error.
    eq(pcall(OtherAddons.OverlapOn, entry), true, "overlaps list: " .. place .. " reads nothing without errors")
end

-- Leatrix Plus: LeaPlusDB's "On" and "Off", Square Minimap only under Enhance Minimap.
eq(OtherAddons.Overlap("Vendors", "sellJunk"), nil, "leatrix: nothing without its saved table")
LeaPlusDB = { AutoSellJunk = "Off", SquareMinimap = "On", MinimapModder = "Off", AutoRepairGear = "On" }
eq(OtherAddons.Overlap("Vendors", "sellJunk"), nil, "leatrix: a feature that's off")
eq(OtherAddons.Overlap("Vendors", "repair"), "Leatrix Plus", "leatrix: a feature that's on")
eq(OtherAddons.Overlap("Minimap", "square"), nil, "leatrix: square minimap does nothing without Enhance Minimap")
LeaPlusDB.MinimapModder = "On"
eq(OtherAddons.Overlap("Minimap", "square"), "Leatrix Plus", "leatrix: square minimap under Enhance Minimap")
LeaPlusDB.NoPartyInvites = "On"
eq(OtherAddons.Overlap("Invites", "partyInvites"), "Leatrix Plus", "leatrix: either of its two party invite features")
loadedAddons.Leatrix_Plus = false
eq(OtherAddons.Overlap("Vendors", "repair"), nil, "leatrix: its saved table left behind once it's not loaded")

-- Questie: its icons on, then the quests on the map, or a kind of townsfolk.
Questie = { db = { profile = { enabled = true, enableMapIcons = true, enableAvailable = false, enableTurnins = true,
    townsfolkConfig = { Mailbox = false, Innkeeper = false } } } }
eq(OtherAddons.Overlap("QuestPins"), "Questie", "questie: its turn-in icons on the map")
eq(OtherAddons.Overlap("Townsfolk"), nil, "questie: no townsfolk picked")
Questie.db.profile.townsfolkConfig.Mailbox = true
eq(OtherAddons.Overlap("Townsfolk"), "Questie", "questie: a kind of townsfolk picked")
Questie.db.profile.enableMapIcons = false
eq(OtherAddons.Overlap("QuestPins"), nil, "questie: nothing while its map icons are off")
eq(OtherAddons.Overlap("Townsfolk"), nil, "questie: no townsfolk either")
Questie = { db = {} }
eq(OtherAddons.Overlap("QuestPins"), nil, "questie: nothing before its profile is there")

-- Prat: a module of its that's enabled, and Player Names' Show Level.
local pratModules = {
    ChannelNames = { IsEnabled = function() return true end },
    PlayerNames = { IsEnabled = function() return true end, db = { profile = { level = false } } },
}
Prat = { Addon = { GetModule = function(_, name, silent)
    eq(silent, true, "prat: asks without its error for a missing module")
    return pratModules[name]
end } }
eq(OtherAddons.Overlap("ChatText", "shortChannelNames"), "Prat", "prat: Channel Names enabled")
eq(OtherAddons.Overlap("ChatText", "chatLevels"), nil, "prat: Player Names without Show Level")
pratModules.PlayerNames.db.profile.level = true
eq(OtherAddons.Overlap("ChatText", "chatLevels"), "Prat", "prat: Player Names with Show Level")
eq(OtherAddons.Overlap("ChatText", "chatLinkTooltips"), nil, "prat: Hover Tips not loaded")
pratModules.ChannelNames.IsEnabled = function() return false end
eq(OtherAddons.Overlap("ChatText", "shortChannelNames"), nil, "prat: Channel Names disabled")

-- Forever Leveling BiS: its own bag arrows on (API v5); the UpgradeArrow addon isn't loaded.
ForeverLevelingBiS_API = { version = 5, GetBagSettings = function() return { arrows = true, later = false } end }
eq(OtherAddons.Overlap("ItemMarks", "upgradeArrows"), "Forever Leveling BiS", "leveling bis: its arrows are on")
ForeverLevelingBiS_API.version = 4
eq(OtherAddons.Overlap("ItemMarks", "upgradeArrows"), nil, "leveling bis: an API before GetBagSettings")

-- Item Levels: a bag addon that draws its own, which gets no notice (quiet).
ns.BagAddons = { ShowsItemLevels = function(name) return name == "Baganator" end }
eq(OtherAddons.Overlap("ItemMarks", "itemLevels"), "Baganator", "item levels: Baganator draws its own")
eq(select(2, OtherAddons.Overlap("ItemMarks", "itemLevels")).quiet, true, "item levels: quietly")
C_AddOns = nil

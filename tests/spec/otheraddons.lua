-- OtherAddons: whether we work with each other addon, read from the Compatible Addons module's parts,
-- with what 1.10.0 did by itself before login, and who hears of a change.
local T = ...
local ns, eq = T.ns, T.eq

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

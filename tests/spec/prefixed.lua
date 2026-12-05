-- Prefixed (Lib/Options.lua): a part's settings under its prefix in the one module's, read and
-- declared by their plain names. A bug here reads another part's setting, or none.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

local Prefixed = ns.Prefixed

-- Keys.
eq(Prefixed.Key("player", "healthBar"), "playerHealthBar", "key: the prefix, then the key capitalized")
eq(Prefixed.Key(nil, "healthBar") .. Prefixed.Key("", "level"), "healthBarlevel", "key: no prefix leaves it")
eq(Prefixed.Plain("player", "playerHealthBar"), "healthBar", "plain: the key back")

-- What a group helper puts on every option: `extra` without the fields one option owns.
local extra = { section = "S", added = "1.0.0", border = { name = "B" }, shown = false }
local all = ns.FieldsExcept(extra, { border = true })
eq(tostring(all.section) .. tostring(all.added) .. tostring(all.border) .. tostring(all.shown), "S1.0.0nilfalse",
    "fields: all but the owned ones, a false kept")
eq(all ~= extra and next(ns.FieldsExcept(nil, {})) == nil, true, "fields: a copy, and none for no extra")
eq(Prefixed.Plain("player", "players"), nil, "plain: a longer word isn't under the prefix")
eq(Prefixed.Plain("player", "npcLevel"), nil, "plain: nor another part's key")
eq(Prefixed.Plain("player", "player"), nil, "plain: nor the prefix alone")
eq(Prefixed.Plain(nil, "level"), "level", "plain: no prefix leaves it")

-- Defaults.
local saved = {}
same(Prefixed.Defaults("npc", { healthBar = "hurt", saved = saved }, { npcs = false }),
    { npcHealthBar = "hurt", npcSaved = saved, npcs = false }, "defaults: every key under the prefix, and the plain ones as they are")
same(Prefixed.Defaults(nil, { level = "off" }), { level = "off" }, "defaults: no prefix leaves them")

-- A view of a settings table.
local db = { playerLevel = "before", npcLevel = "off", players = true }
local view = Prefixed.Of(db, "player")
eq(view.level, "before", "of: read by the plain key")
eq(view.players, nil, "of: only what's under the prefix")
view.level = "after"
eq(db.playerLevel .. db.npcLevel, "afteroff", "of: written under the prefix, the other part's untouched")
eq(Prefixed.Of(db, "player"), view, "of: one view for a table and prefix")
eq(Prefixed.Of(db, nil), db, "of: no prefix is the table itself")

-- A view of a module's settings follows the module to the settings it has now.
local module = {}
local settings = Prefixed.View(module, "npc")
eq(settings.level, nil, "view: nil before the module has settings")
module.db = db
eq(settings.level, "off", "view: the module's settings, by plain key")
module.db = { npcLevel = "before" } -- a profile switch
eq(settings.level, "before", "view: and the ones it has after a switch")
settings.level = "off"
eq(module.db.npcLevel, "off", "view: written there too")
module.db = db
eq(Prefixed.View(module, nil).players, true, "view: no prefix reads the plain keys")

-- Options: keys, the keys they name, and the settings their functions are handed.
local options = Prefixed.Options("player", {
    { key = "level", shown = function(settings, extra) return settings.level ~= "off" and extra end },
    { key = "levelSize", requires = "level" },
    { key = "dimOthers", slider = "dimAmount" },
    { key = "outline", conflicts = {
        { key = "smooth", when = function(settings) return settings.level == "after" end },
        { module = "Other", key = "theirs", when = function(settings, other) return settings.level == other.level end },
    } },
})
same({ options[1].key, options[2].key, options[2].requires, options[3].slider },
    { "playerLevel", "playerLevelSize", "playerLevel", "playerDimAmount" }, "options: keys, requires, and slider")
eq(options[1].shown(db, true), true, "options: shown reads the module's settings by plain keys")
eq(options[1].shown({ playerLevel = "off", level = "before" }, true), false, "options: and never another's key")
local conflicts = options[4].conflicts
eq(conflicts[1].key, "playerSmooth", "options: a conflict with an option of its own module")
eq(conflicts[1].when(db), true, "options: its when reads by plain keys")
eq(conflicts[2].key, "theirs", "options: another module's option keeps its key")
eq(conflicts[2].when(db, { level = "after" }), true, "options: and its settings come as they are")
local plain = { { key = "level" } }
eq(Prefixed.Options(nil, plain)[1].key, "level", "options: no prefix leaves them")

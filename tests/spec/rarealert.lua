-- Rare Alert's rules: which rares alert, which mob a GUID names, what a vignette on the minimap is,
-- the wait before the same rare alerts again, and the words of the alert. The module's own rules
-- file is loaded onto a stand-in module, so these are its real rules.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

local internal = {}
ns.modules = { RareAlert = { internal = internal } }
T.load("Locales/enUS/Units")
T.load("Modules/Units/RareAlert/RareRules", ns)

-- Which mob a GUID names ------------------------------------------------------------------------

local CREATURE = "Creature-0-5250-0-12-1847-00004A2B3C"
eq(internal.GuidKind(CREATURE), "Creature", "guid: a creature's kind")
eq(internal.GuidKind("GameObject-0-5250-0-12-2843-00004A2B3C"), "GameObject", "guid: a treasure's kind")
eq(internal.GuidKind(nil), nil, "guid: no GUID has no kind")
eq(internal.GuidKind(42), nil, "guid: not text has no kind")
eq(internal.NpcID(CREATURE), 1847, "guid: a creature's NPC ID")
eq(internal.NpcID("Vehicle-0-5250-0-12-3456-00004A2B3C"), 3456, "guid: a vehicle's NPC ID")
eq(internal.NpcID("Player-5250-0A1B2C3D"), nil, "guid: a player has none")
eq(internal.NpcID("GameObject-0-5250-0-12-2843-00004A2B3C"), nil, "guid: a game object has none")
eq(internal.NpcID(nil), nil, "guid: none from no GUID (a secret one is handed in as nil)")

same(internal.Keys(CREATURE, "Foulmane"), { "npc:1847", "name:Foulmane" }, "keys: NPC ID and name")
same(internal.Keys(nil, "Foulmane"), { "name:Foulmane" }, "keys: the name alone without a GUID")
same(internal.Keys(CREATURE, nil), { "npc:1847" }, "keys: the NPC ID alone without a name")
same(internal.Keys(nil, ""), {}, "keys: none from nothing")

-- What a vignette is ----------------------------------------------------------------------------

eq(internal.VignetteKind("Creature", "VignetteKill"), "rare", "vignette: a creature with kill art")
eq(internal.VignetteKind("Creature", "VignetteKillElite"), "rareelite", "vignette: a creature with elite art")
eq(internal.VignetteKind("Creature", nil), "rare", "vignette: a creature with no art read")
eq(internal.VignetteKind(nil, "VignetteKillElite"), "rareelite", "vignette: elite kill art, no GUID")
eq(internal.VignetteKind(nil, "VignetteKill"), "rare", "vignette: kill art, no GUID")
eq(internal.VignetteKind("GameObject", "VignetteLoot"), nil, "vignette: a treasure")
eq(internal.VignetteKind("GameObject", "VignetteKill"), nil, "vignette: a game object, whatever its art")
eq(internal.VignetteKind(nil, "VignetteLoot"), nil, "vignette: loot art, no GUID")
eq(internal.VignetteKind(nil, nil), nil, "vignette: nothing known")

eq(internal.IsRare("rare"), true, "rare: rare")
eq(internal.IsRare("rareelite"), true, "rare: rare elite")
eq(internal.IsRare("elite"), false, "rare: an elite isn't")
eq(internal.IsRare("worldboss"), false, "rare: a world boss isn't")
eq(internal.IsRare(nil), false, "rare: unknown isn't")

-- Whether a rare alerts -------------------------------------------------------------------------

local function settings(over)
    local db = { nameplate = true, target = true, vignette = true, eliteOnly = false, minutes = 10 }
    for k, v in pairs(over or {}) do
        db[k] = v
    end
    return db
end

local function sighting(over)
    local s = { source = "nameplate", kind = "rare", keys = { "npc:1847", "name:Foulmane" } }
    for k, v in pairs(over or {}) do
        s[k] = v
    end
    return s
end

local should = internal.ShouldAlert
eq(should(sighting(), settings(), {}, 100), true, "alert: a rare's nameplate")
eq(should(sighting({ source = "target" }), settings(), {}, 100), true, "alert: a rare targeted")
eq(should(sighting({ source = "vignette" }), settings(), {}, 100), true, "alert: a rare on the minimap")
eq(should(sighting(), settings({ nameplate = false }), {}, 100), false, "alert: nameplates off")
eq(should(sighting({ source = "target" }), settings({ target = false }), {}, 100), false,
    "alert: target and mouseover off")
eq(should(sighting({ source = "vignette" }), settings({ vignette = false }), {}, 100), false,
    "alert: minimap markers off")
eq(should(sighting({ source = "vignette" }), settings({ nameplate = false }), {}, 100), true,
    "alert: one source off leaves the others")

eq(should(sighting({ kind = "rareelite" }), settings(), {}, 100), true, "kind: a rare elite")
eq(should(sighting({ kind = "elite" }), settings(), {}, 100), false, "kind: an elite isn't a rare")
eq(should(sighting({ kind = "normal" }), settings(), {}, 100), false, "kind: a normal mob")
local unknown = sighting()
unknown.kind = nil
eq(should(unknown, settings(), {}, 100), false, "kind: unknown (secret)")
eq(should(sighting(), settings({ eliteOnly = true }), {}, 100), false, "kind: elites only skips a rare")
eq(should(sighting({ kind = "rareelite" }), settings({ eliteOnly = true }), {}, 100), true,
    "kind: elites only keeps a rare elite")

eq(should(sighting({ dead = true }), settings(), {}, 100), false, "state: dead")
eq(should(sighting({ tapped = true }), settings(), {}, 100), false, "state: tapped by someone else")
eq(should(sighting({ attackable = false }), settings(), {}, 100), false, "state: can't be attacked")
eq(should(sighting({ dead = false, tapped = false, attackable = true }), settings(), {}, 100), true,
    "state: alive, untapped, attackable")
eq(should(sighting(), settings(), {}, 100), true, "state: unknown (secret) doesn't stop it")
eq(should(sighting({ instance = true }), settings(), {}, 100), false, "place: in an instance")
eq(should(sighting({ keys = {} }), settings(), {}, 100), false, "keys: nothing to know it by")

-- Once a rare for the wait ----------------------------------------------------------------------

local seen = {}
internal.Note(seen, { "npc:1847", "name:Foulmane" }, 100, 10)
eq(should(sighting(), settings(), seen, 100), false, "wait: just alerted")
eq(should(sighting(), settings(), seen, 100 + 599), false, "wait: within ten minutes")
eq(should(sighting(), settings(), seen, 100 + 600), true, "wait: after ten minutes")
eq(should(sighting(), settings({ minutes = 1 }), seen, 100 + 61), true, "wait: a shorter wait")
eq(should(sighting({ keys = { "name:Foulmane" } }), settings(), seen, 200), false,
    "wait: the same rare known by its name alone (a vignette without a GUID)")
eq(should(sighting({ keys = { "npc:1847", "name:Other" } }), settings(), seen, 200), false,
    "wait: the same NPC by another name")
eq(should(sighting({ keys = { "npc:99", "name:Other" } }), settings(), seen, 200), true,
    "wait: another rare alerts at once")
eq(should(sighting(), settings(), seen, 50), true, "wait: a clock that went back doesn't stop it")

-- Note forgets what's past the wait.
local kept = { ["npc:1"] = 0, ["npc:2"] = 500 }
internal.Note(kept, { "npc:3" }, 650, 10)
same(kept, { ["npc:2"] = 500, ["npc:3"] = 650 }, "note: forgets an alert older than the wait")

-- The words -------------------------------------------------------------------------------------

eq(internal.Coords(0.452, 0.678), "45.2, 67.8", "coords: to a tenth")
eq(internal.Coords(0, 1), "0.0, 100.0", "coords: the edges")
eq(internal.Coords(nil, 0.5), nil, "coords: none without x")
eq(internal.Title("rare", "Foulmane"), "Rare: Foulmane", "title: a rare")
eq(internal.Title("rareelite", "Foulmane"), "Rare Elite: Foulmane", "title: a rare elite")
eq(internal.Line("rare", "Foulmane", 0.452, 0.678), "Rare: Foulmane at 45.2, 67.8", "line: with where")
eq(internal.Line("rare", "Foulmane"), "Rare: Foulmane", "line: without where")

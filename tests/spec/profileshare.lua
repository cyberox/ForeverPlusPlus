-- ProfileShare: a profile as a line of text and back, and what an import may hold.
local T = ...
local ns, eq, same, ok = T.ns, T.eq, T.same, T.ok

ns.AddCommand = function() end
ns.OptionKind = T.Core().ns.OptionKind -- the real Core's
ns.version = "1.6.0"
ns.modules = {
    Win = { name = "Win", defaults = { enabled = false, size = 10, mode = "a", loud = false, x = 0,
        coords = false, positions = {}, prices = {} },
        options = {
            { key = "size", min = 5, max = 20, step = 1 },
            { key = "mode", choices = { { "a" }, { "b" } } },
            { key = "loud" },
            { key = "coords", cvar = "showCoords" },
        },
        perProfile = { positions = true } },
    Tool = { name = "Tool", alwaysOn = true, defaults = { enabled = true } },
}
T.load("Lib/Profiles")
T.load("Lib/ProfileShare")
local Share = ns.ProfileShare

-- Serializing round-trips, and refuses what isn't well formed.
local value = { a = 1, b = "x:y{}", c = { true, false, 2.5 }, [3] = "three" }
same(Share.Parse(Share.Serialize(value)), value, "share: serialize and parse round-trip")
eq(Share.Serialize({ b = 1, a = 2 }), Share.Serialize({ a = 2, b = 1 }), "share: the same table makes the same text")
eq(Share.Parse("{s1:a"), nil, "share: a cut-off table")
eq(Share.Parse("s9:ab"), nil, "share: a string longer than the text")
eq(Share.Parse("n12;t"), nil, "share: text after the value")
eq(Share.Parse("nabc;"), nil, "share: a number that isn't one")
eq(Share.Parse(("{"):rep(50) .. ("}"):rep(50)), nil, "share: too deep")

-- Plain text (no C_EncodingUtil) round-trips, with only safe characters.
local settings = { Win = { enabled = true, size = 12, mode = "b" } }
local data = { Win = { positions = { Bags = { "TOP", "TOP", 1, -2 } } } }
local text = Share.Encode("Raid |cffff0000Night|r", settings, data)
eq(text:sub(1, 5), "FPP1:", "share: plain text has its version prefix")
eq(text:find("[^%w%p]") == nil and text:find("|", 1, true) == nil, true, "share: plain text is one safe line")
local raw = Share.Decode(text)
same(raw.s, settings, "share: settings come back")
same(raw.d, data, "share: data comes back")
local profile = Share.Validate(raw)
eq(profile.name, "Raid Night", "share: an imported name loses its codes")
eq(profile.addon, "1.6.0", "share: the version it was made with")
eq(profile.modulesOn .. "," .. profile.changed, "1,2", "share: counts for the Import popup")

-- Compressed when the client can.
C_EncodingUtil = {
    CompressString = function(s) return "Z" .. s end,
    DecompressString = function(s) return s:sub(2) end,
    EncodeBase64 = function(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end,
    DecodeBase64 = function(s) return (s:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end)) end,
}
local packed = Share.Encode("Raid", settings, data)
eq(packed:sub(1, 6), "FPP1z:", "share: compressed text has its own prefix")
same(Share.Decode(packed).s, settings, "share: compressed text round-trips")
ok(Share.Decode(text), "share: plain text still reads with compression there")
C_EncodingUtil = nil
local _, why = Share.Decode(packed)
eq(why, ns.L.PROFILES_IMPORT_CANT, "share: compressed text without the client's codec says so")

-- Bad text.
eq(select(2, Share.Decode("hello")), ns.L.PROFILES_IMPORT_BAD, "share: text that isn't a profile")
eq(select(2, Share.Decode("FPP1:%zz")), ns.L.PROFILES_IMPORT_BAD, "share: a broken escape")
eq(select(2, Share.Decode("FPP1:" .. Share.Serialize({ v = 9 }))), ns.L.PROFILES_IMPORT_NEWER,
    "share: a newer version is refused")

-- A hand-edited import: only known modules, declared settings of the right kind, and profile data.
local evil = Share.Validate({ v = 1, name = "|Hitem:1|h[x]|h|T1:0|t%s", addon = "1.6|cff", s = {
    Win = { enabled = "yes", size = 99, mode = "z", loud = true, x = "far", coords = true, junk = 1,
        positions = { a = 1 } },
    Gone = { enabled = true },
    Tool = { enabled = false },
}, d = {
    Win = { positions = { Bags = { "TOP|cffff0000", 0 / 0, 3, { { { { { "deep" } } } } } }, Map = "x" },
        prices = { a = 1 } },
    Gone = { list = {} },
} })
same(evil.settings, { Win = { loud = true } }, "share: only fitting settings of known modules stay")
eq(evil.name, "[x]s", "share: a name loses links, textures and %")
eq(evil.addon, "1.6cff", "share: the version loses what isn't one")
eq(evil.data.Win.prices, nil, "share: data that isn't the profile's is dropped")
eq(evil.data.Gone, nil, "share: data of an unknown module is dropped")
same(evil.data.Win.positions.Bags[1], "TOP", "share: strings in data lose codes")
eq(evil.data.Win.positions.Bags[2], nil, "share: not-a-number is dropped")
eq(Share.Validate({ v = 1, name = "", s = "x" }).name, ns.L.PROFILES_IMPORTED, "share: an empty name gets one")
eq(Share.Validate({ v = 1, s = { Win = { size = 20, mode = "a", x = 5 } } }).settings.Win.x, 5,
    "share: a setting without an option keeps its default's type")

-- A color option (ns.Colors.Option) takes a color of the player's own, "#rrggbb", through an
-- export and an import; a dropdown without swatches doesn't, nor does a broken color.
ns.modules.Paint = { name = "Paint", defaults = { enabled = true, tint = "gold", mode = "gold" }, options = {
    ns.Colors.Option("tint", { { "gold", "Gold", 1, 0.82, 0 } }),
    { key = "mode", choices = { { "gold", "Gold" } } },
} }
local painted = Share.Decode(Share.Encode("Paint", { Paint = { tint = "#a0b0c0", mode = "#a0b0c0" } }, {}))
same(Share.Validate(painted).settings.Paint, { tint = "#a0b0c0" },
    "share: a color of the player's own round-trips; a dropdown without swatches drops it")
same(Share.Validate({ v = 1, s = { Paint = { tint = "#a0b0c" } } }).settings, {}, "share: a broken color is dropped")
ns.modules.Paint = nil

-- A profile based on a preset: the export holds the link and what the preset gives, so it looks
-- the same imported where the preset isn't there.
ns.Presets.Register("spec", { title = "Spec" })
ns.modules.Win.presets = { spec = { enabled = true, options = { size = 15, mode = "b", coords = true } } }
ns.order = { "Win", "Tool" }
ns.db = { settings = {}, profiles = { p1 = { name = "Linked", preset = "spec",
    settings = { Win = { loud = true, mode = "a" } } } } }
local linked = Share.Decode(Share.Export("p1"))
eq(linked.p, "spec", "share: the export names its preset")
same(linked.s, { Win = { enabled = true, size = 15, mode = "a", loud = true } },
    "share: and holds what it resolves to: the player's own over the preset's, not Blizzard's settings")
local onDefault = Share.Decode(Share.Export("default"))
eq(onDefault.p, nil, "share: a profile on no preset exports none")

-- Imported where the preset is there: based on it, with what the preset still gives dropped.
local back = Share.Validate(linked)
eq(back.preset, "spec", "share: an import keeps a preset this version has")
same(back.settings, { Win = { mode = "a", loud = true } },
    "share: and drops the values the preset gives, so they go on following it")
eq(back.modulesOn .. "," .. back.changed, "1,2", "share: counted with the preset's values")
-- A later release changed the preset: the dropped values follow it, the player's stay.
ns.modules.Win.presets.spec.options.size = 18
same(Share.Validate(Share.Decode(Share.Export("p1"))).settings, { Win = { mode = "a", loud = true } },
    "share: a round trip still follows the preset")

-- Imported where it isn't: the values stay and the profile is based on none.
local elsewhere = Share.Validate({ v = 1, name = "Linked", p = "fromnewer", s = linked.s })
eq(elsewhere.preset, nil, "share: an unknown preset imports as none")
same(elsewhere.settings, linked.s, "share: with every value it gave")
eq(elsewhere.modulesOn .. "," .. elsewhere.changed, "1,2", "share: so it counts the same")
-- The name is pasted text too.
for _, bad in ipairs({ 5, { "spec" }, "Spec", "spec|cff", ("s"):rep(41), "spec " }) do
    eq(Share.Validate({ v = 1, p = bad, s = { Win = { size = 15 } } }).preset, nil,
        "share: a preset name that isn't a plain key is refused: " .. tostring(bad))
end

-- A release merged a module (Store.Move): text exported before it imports as the player had it,
-- text exported after it as it is. A fake move: Loud, a module of its own, became Win's `loud`.
do
    local Store = ns.Store
    local saved = Store.VERSION
    Store.VERSION = saved + 1
    Store.Move(saved + 1, function(root)
        local old = root.settings.Loud
        if type(old) == "table" and type(old.enabled) == "boolean" then
            root.settings.Win = type(root.settings.Win) == "table" and root.settings.Win or {}
            if root.settings.Win.loud == nil then
                root.settings.Win.loud = old.enabled
            end
        end
        root.settings.Loud = nil
    end)
    eq(Share.Decode(Share.Encode("Now", {}, {})).l, saved + 1, "share: an export says its layout")
    local before = Share.Validate({ v = 1, name = "Old", s = { Loud = { enabled = true } } })
    same(before.settings, { Win = { loud = true } }, "share: text from before a merge gets its move")
    local older = Share.Validate({ v = 1, name = "Old", l = saved, s = { Loud = { enabled = true } } })
    same(older.settings, { Win = { loud = true } }, "share: so does text from the layout before it")
    local after = Share.Validate({ v = 1, name = "New", l = saved + 1,
        s = { Loud = { enabled = true }, Win = { size = 12 } } })
    same(after.settings, { Win = { size = 12 } }, "share: text from after it isn't moved")
    eq(Share.Validate({ v = 1, name = "Bad", l = "x", s = { Loud = "x" } }).settings.Win, nil,
        "share: a bad layout or shape moves nothing")
    Store.VERSION = saved
end

-- Smart Buff's Summon Your Pet: which spell brings back a Hunter's pet or a Warlock's demon. The
-- module's own rules file is loaded onto a stand-in Macros module, so these are its real rules.
local T = ...
local ns, eq = T.ns, T.eq

local internal = {}
ns.modules = { Macros = { internal = internal } }
T.load("Modules/Character/Macros/SmartBuffPet", ns)
local spell = internal.PetSpell

local PETS = {
    HUNTER = { call = 883, revive = 982, dismiss = 2641 },
    WARLOCK = { demons = { 688, 697, 712 }, free = 688 },
}

local function state(fields)
    local s = {
        class = "HUNTER", hasPet = true,
        known = function() return true end,
        usable = function() return true end,
    }
    for key, value in pairs(fields or {}) do
        s[key] = value
    end
    return s
end

local id, why = spell(PETS, state({ class = "MAGE" }))
eq(id, nil, "pet: another class gets nothing")
eq(why, "class", "pet: another class, why")

-- Hunter ------------------------------------------------------------------------------------------

eq(spell(PETS, state()), 883, "pet: hunter with no pet out calls it")
eq(spell(PETS, state({ dead = true })), 982, "pet: hunter's dead pet is revived")
eq(spell(PETS, state({ out = true, dead = true })), 982, "pet: hunter's dead pet still out is revived")
id, why = spell(PETS, state({ out = true }))
eq(id, nil, "pet: hunter's pet out: nothing")
eq(why, "out", "pet: hunter's pet out, why")
id, why = spell(PETS, state({ hasPet = false }))
eq(id, nil, "pet: hunter with no pet known: nothing")
eq(why, "none", "pet: hunter with no pet known, why")
id, why = spell(PETS, state({ busy = true }))
eq(why, "busy", "pet: mounted or on a flight: nothing")
id, why = spell(PETS, state({ dismissed = true, busy = true }))
eq(why, "dismissed", "pet: dismissed on purpose: nothing")
id, why = spell(PETS, state({ dead = true, known = function(s) return s ~= 982 end }))
eq(id, nil, "pet: hunter without Revive Pet: nothing")
eq(why, "unknown", "pet: hunter without Revive Pet, why")

-- Warlock -----------------------------------------------------------------------------------------

eq(spell(PETS, state({ class = "WARLOCK" })), 688, "pet: warlock with none remembered gets the free one")
eq(spell(PETS, state({ class = "WARLOCK", demon = 697 })), 697, "pet: warlock gets the last summoned")
eq(spell(PETS, state({ class = "WARLOCK", demon = 697, usable = function(s) return s == 688 end })),
    688, "pet: warlock without a shard gets the free one")
eq(spell(PETS, state({ class = "WARLOCK", demon = 697, known = function(s) return s == 688 end })),
    688, "pet: warlock who no longer knows the last gets the free one")
eq(spell(PETS, state({ class = "WARLOCK", demon = 12345 })), 688, "pet: an unknown remembered spell is ignored")
eq(spell(PETS, state({ class = "WARLOCK", hasPet = false })), 688, "pet: hasPet is the hunter's only")
id, why = spell(PETS, state({ class = "WARLOCK", known = function() return false end }))
eq(id, nil, "pet: warlock knowing no summon: nothing")
eq(why, "unknown", "pet: warlock knowing no summon, why")

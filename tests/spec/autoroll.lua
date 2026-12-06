-- Loot's Auto Roll rules: which roll to make on group loot, and when to leave it to the player.
-- The part's own rules file is loaded onto a stand-in module, so these are its real rules.
local T = ...
local ns, eq = T.ns, T.eq

local internal = {}
ns.modules = { Loot = { internal = { autoRoll = internal } } }
T.load("Modules/Items/Loot/AutoRollRules", ns)

local decide = internal.Decide
local PASS, GREED = internal.PASS, internal.GREED
eq(PASS, 0, "roll types: Pass is 0, as Blizzard's Pass button")
eq(GREED, 2, "roll types: Greed is 2, as Blizzard's Greed button")

-- An item the roll allows Greed on, laid over with `fields` (a nil there changes nothing).
local function item(fields)
    local out = { bindOnPickUp = false, canGreed = true, quality = 2, gear = true, usable = true,
        bindsOnEquip = false }
    for key, value in pairs(fields or {}) do
        out[key] = value
    end
    return out
end
local function rules(fields)
    local out = { unusable = "greed", greens = "off", notInRaids = true }
    for key, value in pairs(fields or {}) do
        out[key] = value
    end
    return out
end
local NOW = { inRaid = false, skip = false }

-- A result as one string, so a check reads both values.
local function roll(...)
    local rollType, why = decide(...)
    return tostring(rollType) .. " " .. tostring(why)
end

-- Gear the character can't use -------------------------------------------------------------------

eq(roll(item({ usable = false }), rules(), NOW), "2 unusable", "unusable: Greed")
eq(roll(item({ usable = false }), rules({ unusable = "pass" }), NOW), "0 unusable", "unusable: Pass")
eq(roll(item({ usable = false }), rules({ unusable = "off" }), NOW), "nil nil", "unusable: Off leaves it")
eq(roll(item({ usable = false, canGreed = false }), rules(), NOW), "nil nil",
    "unusable: Greed where the roll doesn't allow it leaves it")
eq(roll(item({ usable = false, canGreed = false }), rules({ unusable = "pass" }), NOW), "0 unusable",
    "unusable: Pass needs no Greed button")
local unreadable = item({ usable = false })
unreadable.canGreed = nil
eq(roll(unreadable, rules(), NOW), "nil nil", "unusable: Greed while canGreed can't be read leaves it")
eq(roll(item(), rules({ unusable = "pass" }), NOW), "nil nil", "usable gear is left alone")
eq(roll(item({ usable = false, gear = false }), rules({ unusable = "pass" }), NOW), "nil nil",
    "something not gear (a recipe) is never judged as unusable")

-- Green items that bind when equipped -------------------------------------------------------------

local green = { bindsOnEquip = true, quality = 2 }
eq(roll(item(green), rules({ greens = "greed" }), NOW), "2 greens", "greens: Greed, though usable")
eq(roll(item(green), rules({ greens = "off" }), NOW), "nil nil", "greens: Off leaves it")
eq(roll(item({ bindsOnEquip = true, quality = 3 }), rules({ greens = "greed" }), NOW), "nil nil",
    "greens: a blue is left alone")
eq(roll(item({ bindsOnEquip = true, quality = 1 }), rules({ greens = "greed" }), NOW), "nil nil",
    "greens: a white is left alone")
eq(roll(item({ bindsOnEquip = false, quality = 2 }), rules({ greens = "greed" }), NOW), "nil nil",
    "greens: a green that doesn't bind when equipped is left alone")
eq(roll(item({ bindsOnEquip = true, quality = 2, canGreed = false }), rules({ greens = "greed" }), NOW),
    "nil nil", "greens: no Greed button, no roll")
eq(roll(item({ bindsOnEquip = true, quality = 2, gear = false }), rules({ greens = "greed" }), NOW),
    "2 greens", "greens: any green that binds when equipped, gear or not")

-- Which rule comes first --------------------------------------------------------------------------

local unusableGreen = { usable = false, bindsOnEquip = true, quality = 2 }
eq(roll(item(unusableGreen), rules({ unusable = "pass", greens = "greed" }), NOW), "0 unusable",
    "order: Gear You Can't Use comes first")
eq(roll(item(unusableGreen), rules({ unusable = "off", greens = "greed" }), NOW), "2 greens",
    "order: with it Off, the greens rule applies")
eq(roll(item(unusableGreen), rules({ unusable = "greed", greens = "greed" }), NOW), "2 unusable",
    "order: both Greed, named for the first")

-- Never on bind on pickup --------------------------------------------------------------------------

eq(roll(item({ usable = false, bindOnPickUp = true }), rules({ unusable = "pass" }), NOW), "nil nil",
    "bind on pickup: never Pass")
eq(roll(item({ usable = false, bindOnPickUp = true }), rules(), NOW), "nil nil",
    "bind on pickup: never Greed")
eq(roll(item({ bindOnPickUp = true, bindsOnEquip = true, quality = 2 }), rules({ greens = "greed" }), NOW),
    "nil nil", "bind on pickup: the greens rule neither")
local unknown = item({ usable = false })
unknown.bindOnPickUp = nil
eq(roll(unknown, rules({ unusable = "pass" }), NOW), "nil nil",
    "bind on pickup: unknown (unreadable) counts as yes")

-- Raids and the Skip Key ---------------------------------------------------------------------------

local unusable = item({ usable = false })
eq(roll(unusable, rules(), { inRaid = true, skip = false }), "nil nil", "raids: Not in Raids leaves it")
eq(roll(unusable, rules({ notInRaids = false }), { inRaid = true, skip = false }), "2 unusable",
    "raids: with Not in Raids off, rolls there too")
eq(roll(unusable, rules(), { inRaid = false, skip = true }), "nil nil", "skip key: held leaves it")

-- Never Need ---------------------------------------------------------------------------------------

local seen = {}
for _, unusableRule in ipairs({ "greed", "pass", "off" }) do
    for _, greensRule in ipairs({ "greed", "off" }) do
        for _, usable in ipairs({ true, false }) do
            for _, boe in ipairs({ true, false }) do
                local rollType = decide(item({ usable = usable, bindsOnEquip = boe }),
                    rules({ unusable = unusableRule, greens = greensRule }), NOW)
                seen[tostring(rollType)] = true
            end
        end
    end
end
eq(seen["1"], nil, "never Need, whatever the rules")
eq(seen["3"] or seen["4"], nil, "never Disenchant or Transmog")

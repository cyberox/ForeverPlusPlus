-- The hit cap: the chance to hit that never misses, which of the character's hit counts toward
-- it, and how far that is from it. No frames; Character Window's Hit Cap writes the lines.
--
-- The caps are the game's own. Blizzard's Hit Chance tooltip on the character window ends with
-- CR_<CLASS>_HIT_CAP_TOOLTIP (Camelot's PaperDollFrameStats.lua, CharacterHitFrame_OnEnter), whose
-- text gives them for raid bosses and then for targets of the player's level: melee (and ranged,
-- on one line), spells, and, for Warriors, Rogues, and Hunters, dual wielding. Caps reads the
-- numbers from that text in the player's language, so a patch that changes them changes ours,
-- with Data/HitCaps.lua's copy behind it for a text it can't read (docs/forever-api.md, Hit).
local _, ns = ...

local _G, ipairs, pairs, tonumber, type, floor = _G, ipairs, pairs, tonumber, type, math.floor

local HitCap = {}
ns.HitCap = HitCap

local DEFAULT_TEXT = "CR_DEFAULT_HIT_CAP_TOOLTIP" -- every class without a text of its own

-- The tooltip's numbers in the order it gives them, which is the same in every language we ship
-- (build 71139): with a dual wielding line, and without one.
local WITH_DUAL = {
    { "boss", "melee" }, { "boss", "spell" }, { "boss", "dual" },
    { "level", "melee" }, { "level", "spell" }, { "level", "dual" },
}
local WITHOUT_DUAL = { { "boss", "melee" }, { "boss", "spell" }, { "level", "melee" }, { "level", "spell" } }

---The caps a hit cap tooltip's text gives, `{ boss = { melee, ranged, spell, dual? }, level = ... }`,
---or nil when its numbers aren't the four or six the game writes. A number is the one with
---decimals before a percent sign ("8.00%%", "8,00%%"); ranged is melee's, which share a line.
---@param text any
---@return table?
function HitCap.Parse(text)
    if type(text) ~= "string" then
        return nil
    end
    local numbers = {}
    for whole, fraction in text:gmatch("(%d+)[%.,](%d+)%%") do
        numbers[#numbers + 1] = tonumber(whole .. "." .. fraction)
    end
    local order = #numbers == 6 and WITH_DUAL or #numbers == 4 and WITHOUT_DUAL
    if not order then
        return nil
    end
    local caps = { boss = {}, level = {} }
    for i, slot in ipairs(order) do
        caps[slot[1]][slot[2]] = numbers[i]
    end
    for _, against in pairs(caps) do
        against.ranged = against.melee
    end
    return caps
end

---The caps for a class, `{ boss = { melee, ranged, spell, dual }, level = ... }`: read from the
---game's tooltip text for the class (or its default), each one the text lacks from
---Data/HitCaps.lua, and whether the text was read.
---@param class string? the class's file name, such as "ROGUE"
---@return table caps
---@return boolean read
function HitCap.Caps(class)
    local text = type(class) == "string" and _G["CR_" .. class .. "_HIT_CAP_TOOLTIP"]
    local read = HitCap.Parse(text) or HitCap.Parse(_G[DEFAULT_TEXT])
    local caps = {}
    for against, seed in pairs(ns.Data.HitCaps) do
        caps[against] = {}
        for kind, value in pairs(seed) do
            caps[against][kind] = read and read[against][kind] or value
        end
    end
    return caps, read ~= nil
end

---Which of the character's hit counts toward a cap: "melee" (and "dual" too while dual
---wielding), "ranged", or "spell". A Hunter's is ranged; a Shaman's spells once most talent
---points are in the first tab (Elemental), melee otherwise; the rest go by how they fight now
---(ns.Units.WeaponStyle: a Druid in Cat or Bear Form fights in melee, out of them casts).
---@param class string? the class's file name
---@param style string? what ns.Units.WeaponStyle gave: "melee", "ranged", or nil for a caster
---@param tab number? the talent tab with the most points, nil while none are spent
---@param dualWielding boolean?
---@return string[] kinds
function HitCap.Kinds(class, style, tab, dualWielding)
    local kind
    if class == "HUNTER" then
        kind = "ranged"
    elseif class == "SHAMAN" then
        kind = tab == 1 and "spell" or "melee"
    elseif style == "melee" or style == "ranged" then
        kind = style
    else
        kind = "spell"
    end
    if kind == "melee" and dualWielding then
        return { "melee", "dual" }
    end
    return { kind }
end

-- Upgrade scores ----------------------------------------------------------------------------------
-- Upgrade Arrows' Hit Cap: hit past the cap misses nothing more, so an item's hit counts only as far
-- as it fills what the rest of the worn gear leaves under the cap.

-- Lib/ItemStats.lua's key for each kind's hit: gear's Hit is both, a weight set prices one.
HitCap.STAT = { melee = "HIT", dual = "HIT", ranged = "HIT", spell = "SPELLHIT" }

---Of `kinds` (HitCap.Kinds), the one an upgrade score caps hit at: the one with the highest cap,
---past which hit counts for nothing. A dual wielder's is dual wielding's, since hit past the
---special attacks' cap still lands white hits; the weights price that hit as they always have.
---@param kinds string[]
---@param caps table one of HitCap.Caps' tables, `boss` or `level`
---@return string? kind
function HitCap.ScoreKind(kinds, caps)
    local best
    for _, kind in ipairs(kinds) do
        if caps[kind] and (not best or caps[kind] > caps[best]) then
            best = kind
        end
    end
    return best
end

---The part of `hit` that still counts toward `cap`, on top of `base`: the character's hit without
---the items it would replace. Negative hit counts in full.
---@param hit number the hit of the item, with any partner for the other hand
---@param base number
---@param cap number
---@return number
function HitCap.Counting(hit, base, cap)
    if hit <= 0 then
        return hit
    end
    local room = cap - base
    if room <= 0 then
        return 0
    end
    return hit < room and hit or room
end

---How much an upgrade score counts hit past the cap: `weight` times the hit that doesn't count,
---to take off a score made with the full hit. A worn item and the one that would replace it are
---both judged on the same `base`, the hit without the worn item.
---@param hit number
---@param base number
---@param cap number
---@param weight number the weight set's for HitCap.STAT[kind]
---@return number
function HitCap.Excess(hit, base, cap, weight)
    return (hit - HitCap.Counting(hit, base, cap)) * weight
end

-- The character's hit of a kind, in percent, as the character window's Hit Chance adds it up
-- (docs/forever-api.md, Hit): gear's rating plus the hit modifiers (talents, racials, buffs).
local HIT_READS = {
    melee = { "CR_HIT_MELEE", "GetHitModifier" },
    ranged = { "CR_HIT_RANGED", "GetRangedHitModifier" },
    spell = { "CR_HIT_SPELL", "GetSpellHitModifier" },
}

local function readHit(kind)
    local read = HIT_READS[kind]
    local index, bonus, modifier = _G[read[1]], _G.GetCombatRatingBonus, _G[read[2]]
    if not (ns.IsNumber(index) and type(bonus) == "function" and type(modifier) == "function") then
        return nil
    end
    local rating, extra = bonus(index), modifier()
    -- Secret in combat, maybe: then nothing is known.
    if not (ns.IsNumber(rating) and ns.IsNumber(extra)) then
        return nil
    end
    return rating + extra
end

---Whether the client gives the character's hit, so upgrade scores can cap it.
---@return boolean
function HitCap.CanRead()
    return type(_G.GetCombatRatingBonus) == "function" and type(_G.GetHitModifier) == "function"
        and ns.IsNumber(_G.CR_HIT_MELEE)
end

---The character's hit of `kind` now, in percent, or nil when the game doesn't say (secret, or no
---such call). Dual wielding's is the lower hand's.
---@param kind string
---@return number?
function HitCap.Hit(kind)
    if kind == "dual" then
        local main = readHit("melee")
        local offhand = _G.GetOffhandHitModifier
        local rating = main and type(offhand) == "function" and _G.GetCombatRatingBonus(_G.CR_HIT_MELEE)
        local extra = rating and offhand()
        if ns.IsNumber(rating) and ns.IsNumber(extra) then
            return math.min(main, rating + extra)
        end
        return main
    end
    return HIT_READS[kind] and readHit(kind) or nil
end

---How a hit chance stands against a cap, both in percent and plain numbers (never secret):
---"short", "capped", or "over", and by how much, to the hundredth the tooltip shows.
---@param hit number
---@param cap number
---@return string state
---@return number amount 0 when capped
function HitCap.Gap(hit, cap)
    local difference = floor((hit - cap) * 100 + 0.5) / 100
    if difference < 0 then
        return "short", -difference
    elseif difference > 0 then
        return "over", difference
    end
    return "capped", 0
end

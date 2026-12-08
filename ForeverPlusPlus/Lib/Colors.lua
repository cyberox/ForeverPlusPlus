-- Colors more than one module uses, so the same thing looks the same everywhere (a guild name on a
-- nameplate and in a tooltip), and color codes for text.
local _, ns = ...

local _G, format, floor, max, min = _G, string.format, math.floor, math.max, math.min
local type, tonumber, ipairs, concat = type, tonumber, ipairs, table.concat
local UnitLevel, GetQuestDifficultyColor, QuestDifficultyColors =
    UnitLevel, GetQuestDifficultyColor, QuestDifficultyColors
local RECENT_ALLY_FONT_COLOR, UnitClass, C_ClassColor = RECENT_ALLY_FONT_COLOR, UnitClass, C_ClassColor
local UnitIsPlayer, GetCreatureDifficultyColor = UnitIsPlayer, GetCreatureDifficultyColor
local PLAYER_FACTION_COLORS = PLAYER_FACTION_COLORS
local UnitReaction, UnitIsDead = UnitReaction, UnitIsDead

local readable = ns.IsReadable

local Colors = {
    GRAY = { 0.65, 0.65, 0.65 }, -- a guild name or an NPC title that isn't highlighted
    RED = { 1, 0.25, 0.25 }, -- "You" as a target, and what can't be changed
    GUILD_GREEN = { 0.25, 1, 0.25 }, -- guild chat's green, for the player's own guild
    -- The game's light blue for recent allies' names. It comes from the client's color table
    -- (no Blizzard Lua uses it), so keep its build 70009 value in case the name goes away.
    RECENT_ALLY = RECENT_ALLY_FONT_COLOR and { RECENT_ALLY_FONT_COLOR:GetRGB() } or { 0.325, 0.788, 1 },
}
ns.Colors = Colors

---A color as Blizzard's "ffrrggbb" hex, as color codes and ColorMixin:GenerateHexColor write it.
---@param r number 0 to 1
---@param g number
---@param b number
---@return string
function Colors.Hex(r, g, b)
    return format("ff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

---The code that starts text in this color; end the colored part with |r.
---@param r number 0 to 1
---@param g number
---@param b number
---@return string
function Colors.Code(r, g, b)
    return "|c" .. Colors.Hex(r, g, b)
end

---Text in a color, for a color table with `r`, `g` and `b` (Blizzard's, or one of ours).
---@param color table
---@param text string|number
---@return string
function Colors.Text(color, text)
    return Colors.Code(color.r, color.g, color.b) .. text .. "|r"
end

---The color of a level range (a zone's or a dungeon's) against the player's level, like a quest's:
---red or orange while it's above you, yellow while you're in it, green or gray once you've
---outleveled it. Past the top it's colored as a quest two levels below the top, so a range you've
---just finished isn't yellow.
---Nil without Blizzard's quest colors. Probe: they're FrameXML's.
---@param low number
---@param high number
---@return table? color with r, g, b
function Colors.LevelRange(low, high)
    if not (GetQuestDifficultyColor and QuestDifficultyColors) then
        return nil
    end
    local level = UnitLevel("player")
    if level < low then
        return GetQuestDifficultyColor(low)
    elseif level > high then
        return GetQuestDifficultyColor(max(low, high - 2))
    end
    return QuestDifficultyColors.difficult
end

---The game's difficulty color for a unit of this level against the player's: gray, green, yellow,
---orange, or red, as it colors a level on the target frame. A level the game hides (a skull, which
---reads as 0 or less) gets the hardest. Nil without Blizzard's colors. Probe: they're FrameXML's,
---and GetCreatureDifficultyColor is Mainline's.
---@param level number a level Lua can read
---@return table? color with r, g, b
function Colors.Difficulty(level)
    if level <= 0 then
        return QuestDifficultyColors and QuestDifficultyColors.impossible or nil
    end
    local get = GetCreatureDifficultyColor or GetQuestDifficultyColor
    return get and get(level) or nil
end

-- Blizzard's faction colors (Horde red, Alliance blue, from its PLAYER_FACTION_COLORS), with
-- these values kept for when the table isn't there. Anything neither side's is yellow, like a
-- neutral reputation.
local FACTION_COLORS = {
    H = PLAYER_FACTION_COLORS and PLAYER_FACTION_COLORS[0] or { r = 0.9, g = 0.05, b = 0.07 },
    A = PLAYER_FACTION_COLORS and PLAYER_FACTION_COLORS[1] or { r = 0.29, g = 0.33, b = 0.91 },
    N = { r = 0.9, g = 0.7, b = 0 },
}

---The color of a side in map data: "H" (Horde), "A" (Alliance), or anything else for neutral.
---@param side string?
---@return table color with r, g, b
function Colors.Faction(side)
    return FACTION_COLORS[side or "N"] or FACTION_COLORS.N
end

local DEAD = { r = 0.5, g = 0.5, b = 0.5 }

---The color of an NPC's reaction to the player, as the game's tooltip colors its name
---(GameTooltip_UnitColor: UnitReaction into FACTION_BAR_COLORS): red hostile, orange unfriendly,
---yellow neutral, green friendly. A dead one is gray, as Blizzard's nameplates gray its name.
---Nil when the reaction can't be read (secret) or Blizzard's colors aren't there (probe: they're
---FrameXML's). For an NPC: a player's name color in the tooltip follows other rules.
---@param unit string
---@return table? color with r, g, b
function Colors.Reaction(unit)
    local dead = UnitIsDead(unit)
    if readable(dead) and dead then
        return DEAD
    end
    local reaction = UnitReaction(unit, "player")
    local colors = _G.FACTION_BAR_COLORS
    if readable(reaction) and reaction and colors then
        return colors[reaction]
    end
end

---The unit's class color (a ColorMixin), or nil when its class can't be read (secret, mostly in
---instances). NPCs have classes too, so check UnitIsPlayer first when only players should get one.
---@param unit string
---@return table?
function Colors.Class(unit)
    local _, class = UnitClass(unit)
    if readable(class) then
        return Colors.ClassToken(class)
    end
end

local WHITE = { r = 1, g = 1, b = 1 }

---An item quality's color (Enum.ItemQuality: 2 green, 3 blue, ...), Blizzard's own from
---ITEM_QUALITY_COLORS, read at the call. White for a quality it doesn't have.
---@param quality number?
---@return table color with r, g, b
function Colors.Quality(quality)
    local colors = _G.ITEM_QUALITY_COLORS
    return quality and colors and colors[quality] or WHITE
end

---A class token's color (a ColorMixin), such as "MAGE"'s, or nil without one.
---@param token string?
---@return table?
function Colors.ClassToken(token)
    if token and C_ClassColor then
        return C_ClassColor.GetClassColor(token)
    end
end

-- A color for each stat in ItemStats' keys, for stat lines in item tooltips. Our own palette,
-- light enough to read on a tooltip: each attribute its own hue, what it feeds a lighter one near
-- it (attack power near Strength, mana per 5 near Intellect), and resistances their school's.
Colors.STATS = {
    STR = { 1, 0.42, 0.32 },
    AGI = { 1, 0.8, 0.28 },
    STA = { 0.42, 0.86, 0.38 },
    INT = { 0.38, 0.66, 1 },
    SPI = { 0.82, 0.72, 1 },
    HEALTH = { 0.42, 0.86, 0.38 },
    MANA = { 0.38, 0.66, 1 },
    AP = { 1, 0.58, 0.46 },
    RAP = { 1, 0.66, 0.42 },
    HIT = { 0.36, 0.94, 0.84 },
    CRIT = { 1, 0.48, 0.72 },
    HASTE = { 1, 0.94, 0.56 },
    EXPERTISE = { 0.9, 0.76, 0.56 },
    ARMORPEN = { 0.86, 0.62, 0.52 },
    SP = { 0.68, 0.48, 1 },
    -- One school's damage and spell penetration read as spell damage, as they did before they
    -- had keys of their own.
    SP_ARCANE = { 0.68, 0.48, 1 },
    SP_FIRE = { 0.68, 0.48, 1 },
    SP_FROST = { 0.68, 0.48, 1 },
    SP_HOLY = { 0.68, 0.48, 1 },
    SP_NATURE = { 0.68, 0.48, 1 },
    SP_SHADOW = { 0.68, 0.48, 1 },
    SPELLPEN = { 0.68, 0.48, 1 },
    HEAL = { 0.56, 1, 0.8 },
    SPELLHIT = { 0.36, 0.94, 0.84 },
    SPELLCRIT = { 1, 0.48, 0.72 },
    MP5 = { 0.56, 0.84, 1 },
    HP5 = { 0.64, 0.94, 0.56 },
    ARMOR = { 0.8, 0.7, 0.56 },
    DEF = { 0.56, 0.7, 0.92 },
    DODGE = { 0.62, 0.76, 0.96 },
    PARRY = { 0.68, 0.72, 0.88 },
    BLOCK = { 0.76, 0.72, 0.66 },
    BLOCKVALUE = { 0.76, 0.72, 0.66 },
    RES_FIRE = { 1, 0.52, 0.22 },
    RES_NATURE = { 0.48, 0.9, 0.3 },
    RES_FROST = { 0.52, 0.86, 1 },
    RES_SHADOW = { 0.68, 0.48, 0.88 },
    RES_ARCANE = { 1, 0.66, 1 },
}

-- A color channel as light, undoing sRGB's gamma, so luminance counts what the eye sees.
local function linear(c)
    if c <= 0.04045 then
        return c / 12.92
    end
    return ((c + 0.055) / 1.055) ^ 2.4
end

---How bright a color looks: its relative luminance (WCAG's), 0 for black to 1 for white.
---@param r number 0 to 1
---@param g number
---@param b number
---@return number
function Colors.Luminance(r, g, b)
    return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end

---A dark color made brighter until its luminance reaches `target`, keeping its hue and saturation:
---every channel is scaled by the same amount, so it can go no further than its brightest channel
---at 1. A color already that bright, or black, comes back as it is.
---@param r number 0 to 1
---@param g number
---@param b number
---@param target number the luminance to reach, 0 to 1
---@return number r
---@return number g
---@return number b
function Colors.Lift(r, g, b, target)
    local top = max(r, g, b)
    if top <= 0 or Colors.Luminance(r, g, b) >= target then
        return r, g, b
    end
    local low, high = 1, 1 / top
    if Colors.Luminance(r * high, g * high, b * high) > target then
        for _ = 1, 20 do -- luminance only grows with the scale, so halve the gap to it
            local middle = (low + high) / 2
            if Colors.Luminance(r * middle, g * middle, b * middle) < target then
                low = middle
            else
                high = middle
            end
        end
    end
    return r * high, g * high, b * high
end

---Like `Colors.Class`, but nil for anything that isn't a player.
---@param unit string
---@return table?
function Colors.PlayerClass(unit)
    local player = UnitIsPlayer(unit)
    if readable(player) and player then
        return Colors.Class(unit)
    end
end

-- Color options --------------------------------------------------------------------------------
-- A dropdown whose choices are colors (`Colors.Option`): each choice carries the color it stands
-- for, which Settings draws as a small square before its name, and after a divider Custom...
-- opens Blizzard's color picker. A color of the player's own is saved in the option's own key as
-- "#rrggbb", so it's one setting like any other choice: the undo arrow, Defaults, a profile, and
-- an exported profile carry it, and every saved value that was a choice before still means the
-- same. A module reads the color with `Colors.Read`, never by matching the value itself.

---The r, g, b of a color of the player's own as a color option saves it ("#rrggbb", either case),
---or nil for anything else (a choice's name, a broken value).
---@param value any
---@return number? r 0 to 1
---@return number? g
---@return number? b
function Colors.ParseCustom(value)
    if type(value) ~= "string" then
        return nil
    end
    local r, g, b = value:match("^#(%x%x)(%x%x)(%x%x)$")
    if not r then
        return nil
    end
    return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

-- A channel from 0 to 1 as a byte, out of range or not a number brought in.
local function byte(c)
    c = tonumber(c) or 0
    return floor(min(max(c, 0), 1) * 255 + 0.5)
end

---A color as a color option saves one of the player's own: "#rrggbb", lowercase.
---@param r number 0 to 1
---@param g number
---@param b number
---@return string
function Colors.CustomValue(r, g, b)
    return format("#%02x%02x%02x", byte(r), byte(g), byte(b))
end

---A color option (Settings' `swatches` field): a dropdown of `choices`, each `{ value, text, r, g,
---b }` for one color, or `{ value, text, rgb = fn }` for a color read from the game when it's
---needed (`fn()` returns r, g, b, or nil when it can't be read now), or `{ value, text, rule =
---{ {r, g, b}, ... } }` for a choice that is a rule rather than one color (by class, the name's
---color, Blizzard's own art), whose square is those colors in stripes. It also takes a color of
---the player's own, from Custom... `extra` as for any option helper.
---@param key string
---@param choices table[]
---@param extra? table
---@return table option
function Colors.Option(key, choices, extra)
    return ns.OptionWith({ key = key, choices = choices, swatches = true }, extra)
end

-- The color one choice stands for, nil for a rule or one that can't be read now.
local function choiceColor(choice)
    if choice.rgb then
        return choice.rgb()
    elseif type(choice[3]) == "number" then
        return choice[3], choice[4], choice[5]
    end
end

---The r, g, b a color option's value stands for: a color of the player's own, or the choice's
---own color. Nil for a rule choice, which the module works out itself, and for a value that is
---neither (the module's default then applies).
---@param choices table[] the option's choices, or the option
---@param value any
---@return number? r
---@return number? g
---@return number? b
function Colors.Read(choices, value)
    local r, g, b = Colors.ParseCustom(value)
    if r then
        return r, g, b
    end
    for _, choice in ipairs(choices.choices or choices) do
        if choice[1] == value then
            return choiceColor(choice)
        end
    end
end

---Whether a color option's value is a color of the player's own.
---@param value any
---@return boolean
function Colors.IsCustom(value)
    return Colors.ParseCustom(value) ~= nil
end

-- The stripes of rules more than one option has, as a choice's `rule`: by class (a warrior's tan,
-- a mage's blue, a paladin's pink), by reaction (hostile, neutral, friendly), and by a level's
-- difficulty (green, yellow, red).
Colors.RULE_CLASS = { { 0.78, 0.61, 0.43 }, { 0.25, 0.78, 0.92 }, { 0.96, 0.55, 0.73 } }
Colors.RULE_REACTION = { { 1, 0.25, 0.25 }, { 1, 1, 0 }, { 0.25, 1, 0.25 } }
Colors.RULE_DIFFICULTY = { { 0.25, 0.75, 0.25 }, { 1, 1, 0 }, { 1, 0.1, 0.1 } }

local SQUARE = "Interface\\Buttons\\WHITE8X8"
local SWATCH_SIZE = 12
local RULE = { { 1, 0.3, 0.3 }, { 1, 0.82, 0 }, { 0.3, 0.6, 1 } } -- a rule's stripes without its own

-- One strip of a square, `width` wide, in r, g, b: a texture escape tinted by its last fields.
local function strip(width, r, g, b)
    return format("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", SQUARE, SWATCH_SIZE, width, byte(r), byte(g), byte(b))
end

---The small square of a color as text, a texture escape, to go before a choice's name in a menu
---and on a dropdown's own text. Several colors are a square of stripes (a rule's), one each.
---@param colors table[] { {r, g, b}, ... }, at least one
---@return string
function Colors.Swatch(colors)
    local count = #colors
    local width = floor(SWATCH_SIZE / count)
    local out = {}
    for i, color in ipairs(colors) do
        -- The last stripe takes what's left, so the square is SWATCH_SIZE wide.
        out[i] = strip(i == count and SWATCH_SIZE - width * (count - 1) or width, color[1], color[2], color[3])
    end
    return concat(out)
end

---A color option's choice as its menu and dropdown show it: its square, then its name. A rule's
---square is its stripes; a color that can't be read now has no square.
---@param choice table
---@return string
function Colors.ChoiceText(choice)
    local r, g, b = choiceColor(choice)
    if r then
        return Colors.Swatch({ { r, g, b } }) .. " " .. choice[2]
    elseif choice.rule then
        return Colors.Swatch(type(choice.rule) == "table" and choice.rule or RULE) .. " " .. choice[2]
    end
    return choice[2]
end

---Opens Blizzard's color picker at r, g, b. `changed(r, g, b)` hears each color the player moves
---to, and Okay's; `cancelled()` hears Cancel, to put back what was there. False when this client
---hasn't the picker (probe: SetupColorPickerAndShow is 10.2.5's and later). Called only from a
---click in Settings, never in a module's own code, so its taint stays with the picker's own
---closures (the way AceGUI's color widget opens it, read in the OpenMap addon's copy).
---@param r number
---@param g number
---@param b number
---@param changed fun(r: number, g: number, b: number)
---@param cancelled fun()
---@return boolean opened
function Colors.OpenPicker(r, g, b, changed, cancelled)
    local picker = _G.ColorPickerFrame
    if not (picker and picker.SetupColorPickerAndShow and picker.GetColorRGB) then
        return false
    end
    picker:Hide() -- another caller's picker closes first, as AceGUI's does
    picker:SetupColorPickerAndShow({
        r = r, g = g, b = b,
        hasOpacity = false,
        swatchFunc = function()
            changed(picker:GetColorRGB())
        end,
        cancelFunc = function()
            cancelled()
        end,
    })
    return true
end

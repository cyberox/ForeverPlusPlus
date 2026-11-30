-- The game's own font files a module lets the player pick from, so every font choice lists the same
-- faces under the same names. And the text styles every module offers alike: an Outline dropdown
-- and a Smooth Text checkbox, turned into the flags SetFont takes.
-- The flags this client knows are MONOCHROME, OUTLINE, THICKOUTLINE, SLUG, and a few for layout
-- (FIXEDHEIGHT, NEVERCULL; the client's flag names in Wow.exe, build 1.60.1, docs/forever-api.md).
-- SLUG draws the letters with the Slug vector renderer, as Blizzard's nameplates are, and goes with
-- an outline or none, so it's a checkbox of its own beside the Outline choice.
local _, ns = ...

local ipairs, pairs, type, setmetatable, GetLocale = ipairs, pairs, type, setmetatable, GetLocale
local gmatch, upper, concat = string.gmatch, string.upper, table.concat
local L = ns.L

local Fonts = {}
ns.Fonts = Fonts

-- File, then name, as a dropdown's `choices` take them.
Fonts.CHOICES = {
    { "Fonts\\FRIZQT__.TTF", L.FONT_FRIZQT },
    { "Fonts\\ARIALN.TTF", L.FONT_ARIALN },
    { "Fonts\\skurri.ttf", L.FONT_SKURRI },
    { "Fonts\\MORPHEUS.TTF", L.FONT_MORPHEUS },
}

-- SetFont takes a single file, so the alphabets the game's fonts cover with fallbacks (Korean,
-- Chinese, Cyrillic) would draw blank in another face.
local NON_ROMAN = { koKR = true, zhCN = true, zhTW = true, ruRU = true }

---Whether this client's language can be drawn in one of `Fonts.CHOICES`.
---@return boolean
function Fonts.CanChange()
    return not NON_ROMAN[GetLocale()]
end

---`Fonts.CHOICES` after `first`, a choice of the caller's own such as { "default", "Default" }.
---@param first table
---@return table choices
function Fonts.ChoicesAfter(first)
    local choices = { first }
    for _, choice in ipairs(Fonts.CHOICES) do
        choices[#choices + 1] = choice
    end
    return choices
end

-- Outline and Smooth Text ---------------------------------------------------------------------

-- The Outline choice that keeps the text's own outline, whatever Blizzard (or the module) gave it.
Fonts.KEEP = "default"

-- Each choice's key is the flag it sets, so a saved choice is the flag itself ("" for none). The
-- Quest Tracker shipped these keys before they were shared; they keep their meaning.
Fonts.OUTLINES = {
    { "", L.FONT_OUTLINE_NONE },
    { "OUTLINE", L.FONT_OUTLINE_THIN },
    { "THICKOUTLINE", L.FONT_OUTLINE_THICK },
}

-- The flags an Outline choice replaces. THICK is the older spelling Blizzard's XML still uses.
local OUTLINE_FLAGS = { OUTLINE = true, THICKOUTLINE = true, THICK = true }
local SLUG = "SLUG"

---The Outline dropdown's choices: Default (the text's own) first when `keep`, then every outline,
---leaving out any `has(key)` says the caller can't draw.
---@param keep? boolean
---@param has? fun(key: string): boolean
---@return table choices
function Fonts.OutlineChoices(keep, has)
    local choices = {}
    if keep then
        choices[1] = { Fonts.KEEP, L.FONT_OUTLINE_DEFAULT }
    end
    for _, choice in ipairs(Fonts.OUTLINES) do
        if not has or has(choice[1]) then
            choices[#choices + 1] = choice
        end
    end
    return choices
end

local function withExtra(option, extra)
    for key, value in pairs(extra or {}) do
        option[key] = value
    end
    return option
end

---The Outline dropdown, with Default first. Default its key to `Fonts.KEEP`. `extra` can give the
---module's own description or `choices` (from `Fonts.OutlineChoices`).
---@param key string the module's option key
---@param section? string
---@param extra? table
---@return table option
function Fonts.OutlineOption(key, section, extra)
    return withExtra({
        key = key, name = L.FONT_OUTLINE, description = L.FONT_OUTLINE_DESC, section = section,
        choices = Fonts.OutlineChoices(true),
    }, extra)
end

---The Smooth Text checkbox: the Slug renderer on top of the outline. Default it to false, which
---leaves the text drawn as it was.
---@param key string the module's option key
---@param section? string
---@param extra? table
---@return table option
function Fonts.SmoothOption(key, section, extra)
    return withExtra({
        key = key, name = L.FONT_SMOOTH, description = L.FONT_SMOOTH_DESC, section = section,
    }, extra)
end

---The flags for a text whose own are `base`, with an Outline choice and Smooth Text: the outline
---replaces `base`'s unless it's `Fonts.KEEP`, and Smooth Text adds SLUG (off, it leaves `base`'s
---SLUG alone). Any other flag of `base` (MONOCHROME) stays, in its place.
---@param base string? the text's own flags, from GetFont
---@param outline string? an Outline choice
---@param smooth boolean?
---@return string flags
function Fonts.Flags(base, outline, smooth)
    local keep = outline == nil or outline == Fonts.KEEP
    local out, seen = {}, {}
    local function add(flag)
        if flag ~= "" and not seen[flag] then
            seen[flag] = true
            out[#out + 1] = flag
        end
    end
    if type(base) == "string" then
        for flag in gmatch(base, "[^,%s]+") do
            flag = upper(flag)
            if keep or not OUTLINE_FLAGS[flag] then
                add(flag)
            end
        end
    end
    if not keep then
        add(outline)
    end
    if smooth then
        add(SLUG)
    end
    return concat(out, ", ")
end

-- A font string's (or edit box's) own flags before Fonts.Set first changed them.
local baseFlags = setmetatable({}, { __mode = "k" })

---Sets a font string's font with an Outline choice and Smooth Text on top of the flags it had
---before the first call. A nil `file` or `size` keeps the one it has now.
---@param region table
---@param file string?
---@param size number?
---@param outline string?
---@param smooth boolean?
function Fonts.Set(region, file, size, outline, smooth)
    local nowFile, nowSize, flags = region:GetFont()
    if baseFlags[region] == nil then
        baseFlags[region] = type(flags) == "string" and flags or ""
    end
    file, size = file or nowFile, size or nowSize
    if not (file and size) then
        return
    end
    region:SetFont(file, size, Fonts.Flags(baseFlags[region], outline, smooth))
end

---Gives a region back the flags it had before Fonts.Set, keeping its file and size now.
---@param region table
function Fonts.Restore(region)
    local flags = baseFlags[region]
    if flags == nil then
        return
    end
    baseFlags[region] = nil
    local file, size = region:GetFont()
    if file and size then
        region:SetFont(file, size, flags)
    end
end

---The flags a region had before Fonts.Set first changed them, or nil if it hasn't.
---@param region table
---@return string?
function Fonts.BaseFlags(region)
    return baseFlags[region]
end

-- The game's own font files a module lets the player pick from, so every font choice lists the same
-- faces under the same names. And the text styles every module offers alike: an Outline dropdown
-- and a Smooth Text checkbox, turned into the flags SetFont takes.
-- The flags this client knows are MONOCHROME, OUTLINE, THICKOUTLINE, SLUG, and a few for layout
-- (FIXEDHEIGHT, NEVERCULL; the client's flag names in Wow.exe, build 1.60.1, docs/forever-api.md).
-- SLUG draws the letters with the Slug vector renderer, as Blizzard's nameplates are, and goes with
-- an outline or none, so it's a choice of its own beside the Outline choice.
-- Every module's Font, Outline, and Smooth Text can be Global (`Fonts.GLOBAL`), its default: the
-- Text Style module's choice, read through `Fonts.Global`. With Text Style off or at its defaults,
-- Global is each text's own look, so nothing changes for a player who never set it.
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
-- It's also the Font choice that keeps the text's own face.
Fonts.KEEP = "default"

-- The Font, Outline, and Smooth Text choice that follows Text Style, every module's default.
Fonts.GLOBAL = "global"

-- Smooth Text's choices besides Global. 1.10.0 saved true and false (a checkbox); each module that
-- shipped one turns those into these with Fonts.MigrateSmooth.
Fonts.ON, Fonts.OFF = "on", "off"

---Adds the step that turns a module's 1.10.0 Smooth Text checkbox into the dropdown's choice, in
---every profile: true is On and false Off, so a choice the player made is kept. Unset, it follows
---Global, whose default is off as the checkbox's was. Call it as the module's file loads.
---@param name string the module's name
---@param key string the option's key
function Fonts.MigrateSmooth(name, key)
    ns.Migrate(11, function(db)
        for _, root in ipairs(ns.Store.Roots(db)) do
            local saved = type(root.settings) == "table" and root.settings[name]
            if type(saved) == "table" and type(saved[key]) == "boolean" then
                saved[key] = saved[key] and Fonts.ON or Fonts.OFF
            end
        end
    end)
end

-- Global's values while Text Style is off, or not there: each text's own look.
local OWN = { font = Fonts.KEEP, outline = Fonts.KEEP, smooth = false }
local globalSource -- fn() -> { font, outline, smooth } or nil, from Text Style
local followers = {} -- module -> fn(module), called when Global's values change

---Sets where Global's values come from: `fn()` returns a table with `font`, `outline`, and
---`smooth` (Text Style's settings), or nil for each text's own look. Text Style's alone.
---@param fn fun(): table?
function Fonts.SetGlobal(fn)
    globalSource = fn
end

---Global's values now: Text Style's, or each text's own while it's off.
---@return table global `font`, `outline`, `smooth`
function Fonts.Global()
    local global = globalSource and globalSource()
    return global or OWN
end

---Calls `fn(module)` whenever Global's values change while `module` is on, for a module whose text
---follows them to style it again. Call it as the module's file loads.
---@param module table
---@param fn fun(module: table)
function Fonts.Follow(module, fn)
    followers[module] = fn
end

-- Lib code whose text follows Global (Keys.Label), called whatever module is on.
local globalListeners = {}

---Calls `fn()` whenever Global's values change, for Lib code that styles text of more than one
---module (a module uses Fonts.Follow).
---@param fn function
function Fonts.OnGlobalChanged(fn)
    globalListeners[#globalListeners + 1] = fn
end

---Tells every module that follows Global that its values changed. Text Style's alone.
function Fonts.GlobalChanged()
    for _, fn in ipairs(globalListeners) do
        if ns.Call then
            ns.Call(fn)
        else
            fn()
        end
    end
    for module, fn in pairs(followers) do
        if module.enabled then
            if ns.Call then
                ns.Call(fn, module)
            else
                fn(module)
            end
        end
    end
end

---An Outline choice with Global turned into the one it stands for. Nil is the text's own.
---@param outline string?
---@return string outline an `OUTLINES` key or `KEEP`
function Fonts.Outline(outline)
    if outline == Fonts.GLOBAL then
        outline = Fonts.Global().outline
    end
    if outline == nil or outline == Fonts.GLOBAL then
        return Fonts.KEEP
    end
    return outline
end

---Whether Smooth Text is on for a choice: `ON` or true, `OFF`, false, or nil, or Global's.
---@param smooth string|boolean?
---@return boolean
function Fonts.Smooth(smooth)
    if smooth == Fonts.GLOBAL then
        smooth = Fonts.Global().smooth
    end
    return smooth == true or smooth == Fonts.ON
end

---The font file for a Font choice, Global's when it's Global, or nil for the text's own face (at
---`KEEP`, or on a client whose alphabet one file can't draw, `Fonts.CanChange`).
---@param font string?
---@return string? file
function Fonts.Face(font)
    if font == Fonts.GLOBAL then
        font = Fonts.Global().font
    end
    if font == nil or font == Fonts.KEEP or font == Fonts.GLOBAL or not Fonts.CanChange() then
        return nil
    end
    return font
end

---Whether a Font, Outline, and Smooth Text choice change anything from the text's own look.
---@param font string?
---@param outline string?
---@param smooth string|boolean?
---@return boolean
function Fonts.Changes(font, outline, smooth)
    return Fonts.Face(font) ~= nil or Fonts.Outline(outline) ~= Fonts.KEEP or Fonts.Smooth(smooth)
end

---`choices` with Global first, for a dropdown that can follow Text Style.
---@param choices table
---@return table choices
function Fonts.WithGlobal(choices)
    local out = { { Fonts.GLOBAL, L.FONT_GLOBAL } }
    for _, choice in ipairs(choices) do
        out[#out + 1] = choice
    end
    return out
end

-- Each choice's key is the flag it sets, so a saved choice is the flag itself ("" for none). The
-- Quest Tracker shipped these keys before they were shared; they keep their meaning.
Fonts.OUTLINES = {
    { "", L.FONT_OUTLINE_NONE },
    { "OUTLINE", L.FONT_OUTLINE_THIN },
    { "THICKOUTLINE", L.FONT_OUTLINE_THICK },
}

-- The flags an Outline choice replaces. THICK is the older spelling Blizzard's XML still uses.
local OUTLINE_FLAGS = { OUTLINE = true, THICKOUTLINE = true, THICK = true }
local THICK_FLAGS = { THICKOUTLINE = true, THICK = true }
local SLUG = "SLUG"

---Whether an Outline choice and Smooth Text (either may be Global) ask for a thick outline in Slug
---text, which this client draws no thicker than thin (docs/forever-api.md), so Fonts.Flags draws
---it thin. For the Outline option's conflict row.
---@param outline string?
---@param smooth string|boolean?
---@return boolean
function Fonts.ThickDrawsThin(outline, smooth)
    return Fonts.Outline(outline) == "THICKOUTLINE" and Fonts.Smooth(smooth)
end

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

-- The Smooth Text key beside an Outline key: `outline` and `smooth`, or `fooOutline` and
-- `fooSmooth`, as every module names the pair.
local function smoothKey(key)
    if key == "outline" then
        return "smooth"
    end
    return (key:gsub("Outline$", "Smooth"))
end

---The Outline dropdown: Global, then Default and every outline. Default its key to `Fonts.GLOBAL`.
---`extra` can give the module's own description or `choices` (from `Fonts.WithGlobal`). A gray row
---under it says Thick draws as Thin while the module's Smooth Text (the key named as the pair is,
---`smooth` or `fooSmooth`) is on; a module with no such option gets none.
---@param key string the module's option key
---@param section? string
---@param extra? table
---@return table option
function Fonts.OutlineOption(key, section, extra)
    local smooth = smoothKey(key)
    return withExtra({
        key = key, name = L.FONT_OUTLINE, description = L.FONT_OUTLINE_DESC, section = section,
        choices = Fonts.WithGlobal(Fonts.OutlineChoices(true)),
        conflicts = { {
            key = smooth, text = L.FONT_OUTLINE_THICK_SLUG,
            when = function(db)
                return Fonts.ThickDrawsThin(db[key], db[smooth])
            end,
        } },
    }, extra)
end

---The Smooth Text dropdown, the Slug renderer on top of the outline: Global, On, or Off. Default it
---to `Fonts.GLOBAL`.
---@param key string the module's option key
---@param section? string
---@param extra? table
---@return table option
function Fonts.SmoothOption(key, section, extra)
    return withExtra({
        key = key, name = L.FONT_SMOOTH, description = L.FONT_SMOOTH_DESC, section = section,
        choices = Fonts.WithGlobal({ { Fonts.ON, L.FONT_SMOOTH_ON }, { Fonts.OFF, L.FONT_SMOOTH_OFF } }),
    }, extra)
end

---A module's text look as one group for `ns.Options`: Outline, then Smooth Text, keyed `outline`
---and `smooth`, or `fooOutline` and `fooSmooth` for the prefix "foo". Default both to
---`Fonts.GLOBAL`. `extra`'s fields go on both (`section`, `requires`, `added`, `shown`), and
---`extra.outline` and `extra.smooth` on one only (its own `choices`, a later `added`).
---@param prefix? string nil or "" for `outline` and `smooth`
---@param extra? table
---@return table group
function Fonts.TextOptions(prefix, extra)
    local outline = (prefix and prefix ~= "") and prefix .. "Outline" or "outline"
    local both, own = {}, { outline = true, smooth = true }
    for field, value in pairs(extra or {}) do
        if not own[field] then
            both[field] = value
        end
    end
    extra = extra or {}
    return {
        withExtra(Fonts.OutlineOption(outline, nil, both), extra.outline),
        withExtra(Fonts.SmoothOption(smoothKey(outline), nil, both), extra.smooth),
    }
end

---The flags for a text whose own are `base`, with an Outline choice and Smooth Text (either may be
---Global): the outline replaces `base`'s unless it's `Fonts.KEEP`, and Smooth Text adds SLUG (off,
---it leaves `base`'s SLUG alone). Any other flag of `base` (MONOCHROME) stays, in its place. With
---SLUG, a thick outline (the choice's or `base`'s) is OUTLINE: this client's Slug text draws
---THICKOUTLINE no thicker, only wider (docs/forever-api.md). The saved choice is left as it is, so
---Smooth Text off brings Thick back.
---@param base string? the text's own flags, from GetFont
---@param outline string? an Outline choice
---@param smooth string|boolean? a Smooth Text choice
---@return string flags
function Fonts.Flags(base, outline, smooth)
    outline, smooth = Fonts.Outline(outline), Fonts.Smooth(smooth)
    local keep = outline == Fonts.KEEP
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
    if seen[SLUG] then
        local thin = {}
        seen = {}
        for _, flag in ipairs(out) do
            if THICK_FLAGS[flag] then
                flag = "OUTLINE"
            end
            if not seen[flag] then
                seen[flag] = true
                thin[#thin + 1] = flag
            end
        end
        out = thin
    end
    return concat(out, ", ")
end

-- A font string's (or edit box's) own flags before Fonts.Set first changed them, and its own font
-- file before Fonts.Apply first did.
local baseFlags = setmetatable({}, { __mode = "k" })
local baseFiles = setmetatable({}, { __mode = "k" })

---Sets a font string's font with an Outline choice and Smooth Text on top of the flags it had
---before the first call. A nil `file` or `size` keeps the one it has now.
---@param region table
---@param file string?
---@param size number?
---@param outline string?
---@param smooth string|boolean?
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

---Fonts.Set with a Font choice too (Global by default): its file, or the face the region had before
---the first call. For a module's own text, where Text Style's font applies.
---@param region table
---@param size number?
---@param font string? a Font choice; nil is Global
---@param outline string?
---@param smooth string|boolean?
function Fonts.Apply(region, size, font, outline, smooth)
    if baseFiles[region] == nil then
        baseFiles[region] = (region:GetFont()) or false
    end
    local file = Fonts.Face(font == nil and Fonts.GLOBAL or font) or baseFiles[region] or nil
    Fonts.Set(region, file, size, outline, smooth)
end

---Gives a region back the flags it had before Fonts.Set (and the face before Fonts.Apply), keeping
---its size now.
---@param region table
function Fonts.Restore(region)
    local flags = baseFlags[region]
    if flags == nil then
        return
    end
    local own = baseFiles[region]
    baseFlags[region], baseFiles[region] = nil, nil
    local file, size = region:GetFont()
    file = own or file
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

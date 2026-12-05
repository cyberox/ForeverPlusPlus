-- What the option helpers share (Fonts.OutlineOption, Frames.BoxOptions, Keys.Option, and the
-- rest): an option made from a helper's own fields with the caller's `extra` laid over them. First
-- of the Lib files, so every helper can use it as it loads, and in the offline specs, which load
-- Lib files without Core.
local _, ns = ...

local pairs, ipairs, type, setmetatable = pairs, ipairs, type, setmetatable

---`option` with each of `extra`'s fields set on it (a `section`, `requires`, `added`, or one that
---replaces the helper's own, such as a `description`). Changes `option` and returns it.
---@param option table
---@param extra? table
---@return table option
function ns.OptionWith(option, extra)
    for key, value in pairs(extra or {}) do
        option[key] = value
    end
    return option
end

---Whether a dropdown option takes `value`: one of its choices, or for a color option (`swatches`,
---ns.Colors.Option) a color of the player's own ("#rrggbb"). What the saved-value checks, an
---imported profile, and `/fpp set` all go by.
---@param option table an option with `choices`
---@param value any
---@return boolean
function ns.IsChoice(option, value)
    for _, choice in ipairs(option.choices) do
        if choice[1] == value then
            return true
        end
    end
    return option.swatches and ns.Colors ~= nil and ns.Colors.IsCustom(value) or false
end

---A copy of `extra` without the fields named in `own`: what a helper for a group of options puts
---on every option of the group, `own` being the fields that are one option's alone.
---@param extra? table
---@param own table<string, boolean>
---@return table
function ns.FieldsExcept(extra, own)
    local all = {}
    for field, value in pairs(extra or {}) do
        if not own[field] then
            all[field] = value
        end
    end
    return all
end

-- A part's settings under its prefix ------------------------------------------------------------------
-- Parts of one module share its settings, so two parts that were modules with the same setting
-- names (Player and NPC Nameplates: `healthBar`, `nameSize`, `level`) each keep theirs under a
-- prefix: `playerHealthBar`, `npcHealthBar`. The part, and the Lib code both use, go on reading
-- and declaring the plain names through these, so neither is written twice.

local Prefixed = {}
ns.Prefixed = Prefixed

---A key with a prefix before it: `corner` is `knownCorner` for the prefix "known". Nil or "" leaves
---the key as it is.
---@param prefix string?
---@param key string
---@return string
function Prefixed.Key(prefix, key)
    if prefix and prefix ~= "" then
        return prefix .. key:sub(1, 1):upper() .. key:sub(2)
    end
    return key
end

---The plain key of a prefixed one, or nil when `key` isn't under `prefix`: `playerLevel` is `level`
---for "player", and `players` and `npcLevel` are nil.
---@param prefix string?
---@param key string
---@return string|nil
function Prefixed.Plain(prefix, key)
    if not prefix or prefix == "" then
        return key
    end
    local length = #prefix
    local first = key:sub(length + 1, length + 1)
    if key:sub(1, length) ~= prefix or first == "" or first ~= first:upper() or first == first:lower() then
        return nil
    end
    return first:lower() .. key:sub(length + 2)
end

---Defaults with every key under `prefix`, for `module:NewPart`. A new table. `plain` is added as it
---is: the part's own checkbox, off by default (`{ colors = false }`).
---@param prefix string?
---@param defaults table
---@param plain? table
---@return table prefixed
function Prefixed.Defaults(prefix, defaults, plain)
    local out = {}
    for key, value in pairs(defaults) do
        out[Prefixed.Key(prefix, key)] = value
    end
    for key, value in pairs(plain or {}) do
        out[key] = value
    end
    return out
end

local views = setmetatable({}, { __mode = "k" }) -- settings table -> prefix -> its view

---A settings table read and written by plain keys: `view.level` is `db.playerLevel`. For a function
---handed the module's settings (an option's `shown`, a conflict's `when`). Without a prefix it's
---`db` itself.
---@param db table
---@param prefix string?
---@return table view
function Prefixed.Of(db, prefix)
    if not prefix or prefix == "" or type(db) ~= "table" then
        return db
    end
    local byPrefix = views[db]
    if not byPrefix then
        byPrefix = {}
        views[db] = byPrefix
    end
    local view = byPrefix[prefix]
    if not view then
        view = setmetatable({}, {
            __index = function(_, key) return db[Prefixed.Key(prefix, key)] end,
            __newindex = function(_, key, value) db[Prefixed.Key(prefix, key)] = value end,
        })
        byPrefix[prefix] = view
    end
    return view
end

---A module's or part's settings by plain keys, read from `module.db` at each use: it is never a
---reference to the settings themselves, so it can be kept in a local for the file's life, through
---a profile switch.
---@param module table a module or a part
---@param prefix string?
---@return table view
function Prefixed.View(module, prefix)
    return setmetatable({}, {
        __index = function(_, key)
            local db = module.db
            if db then
                return db[Prefixed.Key(prefix, key)]
            end
        end,
        __newindex = function(_, key, value)
            module.db[Prefixed.Key(prefix, key)] = value
        end,
    })
end

---An option list (opened out, as `ns.Options` returns it) with every option under `prefix`: its
---`key`, the keys it names in its own module (`requires`, `slider`, a conflict's `key` with no
---`module`), and the settings its functions are handed (`shown`, a conflict's `when`), which they
---read by plain keys. Changes the options and returns the list.
---@param prefix string?
---@param options table[]
---@return table[] options
function Prefixed.Options(prefix, options)
    if not prefix or prefix == "" then
        return options
    end
    for _, option in ipairs(options) do
        option.key = Prefixed.Key(prefix, option.key)
        if type(option.requires) == "string" then
            option.requires = Prefixed.Key(prefix, option.requires)
        end
        if type(option.slider) == "string" then
            option.slider = Prefixed.Key(prefix, option.slider)
        end
        local shown = option.shown
        if shown then
            option.shown = function(db, ...) return shown(Prefixed.Of(db, prefix), ...) end
        end
        for _, conflict in ipairs(option.conflicts or {}) do
            if not conflict.module and type(conflict.key) == "string" then
                conflict.key = Prefixed.Key(prefix, conflict.key)
            end
            local when = conflict.when
            if when then
                conflict.when = function(db, ...) return when(Prefixed.Of(db, prefix), ...) end
            end
        end
    end
    return options
end

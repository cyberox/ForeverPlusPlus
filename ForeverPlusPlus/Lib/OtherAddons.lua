local _, ns = ...

-- Whether Forever++ works with each other addon it knows, for the Lib files and modules that do.
-- The Compatible Addons module (Modules/System/CompatibleAddons) has a part per addon, and this
-- file is how the rest of the addon reads them without reaching into that module, as
-- Lib/Fonts.lua reads Text Style: `OtherAddons.On(key)` where an addon is looked for, and
-- `OtherAddons.OnChanged` for code that has to draw again when the player turns one on or off.
-- Standing in for an addon that isn't installed (API Compatibility, Lib/StandIns.lua) isn't here:
-- that is about addons the player doesn't have.
--
-- Off means we leave that addon alone: no marks on its buttons, nothing read from it. It never
-- means pretending the addon isn't installed where that would make us fight it (Movable Windows
-- still leaves the world map to OpenMap).
--
-- What each is while nothing says otherwise (before login, and in the offline tests) is what
-- 1.10.0 did by itself: the bag addons, OpenMap, DungeonJournal's dungeon maps, QuestieDB, and
-- Total RP 3 were used whenever they were there. Polestar is new, and off.

local pairs, ipairs = pairs, ipairs

local OtherAddons = {}
ns.OtherAddons = OtherAddons

local MODULE = "CompatibleAddons"

---Each addon's key (its part's in the Compatible Addons module) and whether it's used by default.
OtherAddons.DEFAULTS = {
    bagAddons = true,
    openMap = true,
    journal = true,
    polestar = false,
    questieDB = true,
    totalRP3 = true,
}

-- The item marks that can show in another addon's window, by the prefix their walk has
-- (ItemButtons.Walk's `opts.prefix`): the end of the option's key in the Compatible Addons module
-- (`journalUpgrade`, `polestarKnown`).
local MARKS = {
    upgrade = "Upgrade", unusable = "Unusable", known = "Known", appearance = "Appearance",
    bind = "Bind", level = "Level",
}
OtherAddons.MARKS = MARKS

local ready = false -- the module's settings can be read (from its OnLoad at login)
local listeners = {}

local function module()
    return ready and ns.modules and ns.modules[MODULE] or nil
end

---Whether we work with an addon: its part in the Compatible Addons module is on, and the module is.
---Its default before login.
---@param key string one of OtherAddons.DEFAULTS
---@return boolean
function OtherAddons.On(key)
    local own = module()
    if not own then
        return OtherAddons.DEFAULTS[key] and true or false
    end
    return own.db.enabled and ns.PartOn(own, key) and true or false
end

---The key of a mark's checkbox for a place in another addon's window, or nil for a mark that has
---none.
---@param place string journal or polestar
---@param mark string? the mark's prefix
---@return string?
function OtherAddons.MarkKey(place, mark)
    local name = mark and MARKS[mark]
    return name and place .. name or nil
end

---Whether an item mark shows in another addon's window: the addon's part is on, and so is that
---mark's checkbox under it.
---@param place string journal or polestar
---@param mark string? the mark's prefix (ItemButtons.Walk's `opts.prefix`)
---@return boolean
function OtherAddons.Shows(place, mark)
    local own, key = module(), OtherAddons.MarkKey(place, mark)
    if not (own and key) or not OtherAddons.On(place) then
        return false
    end
    return own.db[key] and true or false
end

---Calls `fn(key)` after the player turns an addon's part on or off, or changes one of its
---options (`key` is the part's then too), for code that must draw again. Never taken away: a
---listener that belongs to a module checks that it's on.
---@param fn fun(key: string)
function OtherAddons.OnChanged(fn)
    listeners[#listeners + 1] = fn
end

---Tells the listeners that an addon's part or options changed. The Compatible Addons module's.
---@param key string
function OtherAddons.Changed(key)
    for _, fn in ipairs(listeners) do
        fn(key)
    end
end

---Says the module's settings are there to read. The Compatible Addons module's, from its OnLoad.
function OtherAddons.Ready()
    ready = true
end

---What every key reads now, for the module to tell what changed.
---@return table<string, boolean>
function OtherAddons.State()
    local state = {}
    for key in pairs(OtherAddons.DEFAULTS) do
        state[key] = OtherAddons.On(key)
    end
    return state
end

---Back to before login, for the tests.
function OtherAddons.Reset()
    ready = false
    listeners = {}
end

-- How Forever++'s saved variables are laid out, the steps that bring an older layout up to date,
-- and the table each module reads its settings and data through (`module.db`).
--
--   ForeverPlusPlusDB = {
--       version = 9,            -- the layout, so each step below runs once
--       settings = { [module] = { [key] = value } },  -- the Default profile's: only what the player changed
--       data = { [module] = { [key] = table } },      -- what modules collect: prices, flight times;
--                                                     -- and the Default profile's data
--       preset = "developer",                         -- the preset Default is based on, if any
--       profiles = { [id] = { name = "Raid",          -- every profile but Default, by an id of
--           preset = "developer",                     -- its own, laid out as Default is
--           settings = { [module] = { [key] = value } },
--           data = { [module] = { [key] = table } } } },  -- (only `module.perProfile` keys)
--       newCharacters = id,                           -- the profile a new character starts on
--       characters = { [guid] = { name, realm, class, level, profile, moved } },
--                                                     -- every character seen, for the Profiles page
--       unclaimed = { [module] = { [key] = table } }, -- per-character data from version 1, until
--                                                     -- each character logs in and takes its own
--       gameData = { [set] = { values, build } },     -- what play taught Lib/GameData.lua
--       inventory = { [guid] = { name, realm, class, level, money, seen, bags, bank } },
--                                                     -- this account's characters' gold and items,
--                                                     -- kept by Lib/Characters.lua while a module uses it
--       seenVersion, seenModules, seenUnreleased, hideExamples, foldedCategories, welcome, pickPreset, changelogByModule, selfTest, ...
--                                                     -- the core's own
--   }
--   ForeverPlusPlusCharDB = { version = 9, profile = id, data = { [module] = { [key] = table } } }
--   ForeverPlusPlusPlayersDB: players seen, kept by Lib/Players.lua apart from all this
--
-- A module's settings are its scalar defaults. What the player sets is saved, even when it's the
-- default, so a later release changing that default doesn't change their choice; only a reset (the
-- undo arrow, Defaults, `/fpp reset`) forgets it, by setting it to nil, and then a better default
-- reaches them, as it does everyone who never touched the setting. Its data is every default that
-- is a table; presets and Defaults never touch it. Keys listed in `module.perCharacter` keep their
-- data in the character's table instead of the account's, and keys in `module.perProfile` in the
-- profile's.
--
-- Profiles: the Default profile is the account's own `settings` and `data`, where they always were,
-- so a player with one profile has the layout they had before profiles; another profile is a root
-- of its own in `profiles` with the same two tables. `Store.profile` is the id of the one in use
-- (nil for Default), and every `module.db` reads through it, so switching needs no new views.
-- Lib/Profiles.lua keeps the rest: names, characters, and switching.
--
-- Presets: a profile may be based on one (its root's `preset`, Lib/Presets.lua). A setting the
-- player hasn't set then reads what the preset says before its default, at read time, so a later
-- release adding to the preset reaches the profile, and a reset falls back to the preset. A profile
-- with no `preset` reads as it always did, and a name this version doesn't know reads as none, so
-- the field needed no step of its own (it came with 1.6.0, in layout 7).
local _, ns = ...

local pairs, ipairs, type, next, setmetatable, sort = pairs, ipairs, type, next, setmetatable, table.sort

local Store = {}
ns.Store = Store

-- Version 6 adds profiles beside the settings; nothing moves, since Default is where settings were.
-- Version 7 merges Recipe Colors and Item Tooltips' Crafting Costs into the Professions module.
-- Version 8 gives Movable Windows' quest window the place of the NPC's greeting window.
-- Version 9 turns Quest Tracker's Collapse at Login checkbox into its At Login dropdown.
-- Version 10 moves Console Variables' Save snapshot from each character to its profile.
-- Version 11 turns each Smooth Text checkbox into its dropdown (ns.Fonts.MigrateSmooth).
-- Version 12 merges Hide Chat Tabs and the two Combat Log Tab modules into Chat Tabs.
-- Version 13 merges Hide Chat Buttons and Social Button into Chat Buttons.
-- Version 14 merges Undimmed Edit Box into Chat Edit Box (Edit Box on Top). Those three were never
-- released; version 41 opens them out into Chat Window.
-- Version 15 merges Fishing Cast into Fishing (Fishing Key), and their kept CVar values.
-- Version 16 is unused: Auto Decline's Party Invites moves with version 29, into Invites.
-- Version 17 is unused: Keybind Text's fold into Short Keybinds needed no move.
-- Version 18 merges Quest Levels into Quest Names (Forever Quest Icons), which version 37 opens out.
-- Version 19 merges Auto Repair, Auto Sell Junk, Bulk Buy, and Wide Vendor Window into Vendors.
-- Version 20 merges Auto Dismount and Mount Speed Gear into Mounts.
-- Version 21 merges Square Minimap and Hide Minimap Buttons into Minimap.
-- Version 22 merges Auto Quest and Auto Gossip into Quest Givers.
-- Version 23 makes Train All a part of Trainers.
-- Version 24 makes Auto Confirm a part of Enchanting.
-- Version 25 merges Keep Tracking On and Gathering Skill Tooltips into Gathering.
-- Version 26 makes Durability Warning a part of Gear Warnings, beside Low Ammo Warning.
-- Version 27 makes Hide Filter Reset a part of World Map.
-- Version 28 merges Chat Copy, Chat History, and Chat Arrow Keys into Chat Tools.
-- Version 29 merges Party Invites, Whisper Invite, and Auto Decline into Invites.
-- Version 30 merges XP Bar Text and Reputation Bar Text into XP and Reputation Bars.
-- Version 31 merges Spell Ranks, Action Bar Colors, and Short Keybinds into Action Bars.
-- Version 32 merges Dim Edit Mode Boxes and Movable Framerate into Edit Mode.
-- Version 33 merges Movable Windows, AddOns List, Local Time in Calendar, and Macro Icon Search
-- into Windows.
-- Version 34 merges Auto Stow, Auto Release, Skip Cinematics, and Keep Audio Synced into Small
-- Helpers.
-- Version 35 merges Fast Loot, Loot Log, and Loot Rolls into Loot.
-- Version 36 merges Bag Slot Counter, Auto Open Containers, Easy Delete, Delete Junk for Loot, Auto
-- Weapon Buff, and Comprehend Scrolls into Bags.
-- Version 37 opens Quest Names out into Quest Details, with Best Quest Reward, Quest Reputation, and
-- Quest Item Sparkles.
-- Version 38 merges Chat Levels, Short Channel Names, Chat Link Tooltips, Quest Links, and Chat
-- Filters into Chat Text.
-- Version 39 merges Class Colors, Druid Mana Bar, Portrait Dragons, and Party Frame Text into Unit
-- Frames, with Click Cast Exceptions.
-- Version 40 takes Auction Prices out of Item Tooltips into Auction House, with Auction Totals,
-- Quick Post, Recipe Shopping, and Waylaid Crates opened out.
-- Version 41 makes Chat Window of Chat Font, Chat Border, and Keep Chat Visible, with Chat Tabs,
-- Chat Buttons, and Chat Edit Box opened out.
-- Version 42 makes Hide and Fade of Hide Bag and Menu Bars, Hide Stance Bar, Hide Unit Frames,
-- Hide Damage Meter, Hide Zone Text, Hide Error Messages, and Hide Beta Feedback.
-- Version 43 makes Item Marks of Already Known, Unusable Items Tint, Appearance Icons, Upgrade
-- Arrows, Disenchant Icons, and Item Levels.
-- Version 44 makes Nameplates of Player Nameplates, NPC Nameplates, Quest Nameplates, Nameplate
-- Colors, Nameplate Combo Points, and Dungeon Nameplates, every setting under its part's prefix.
-- Version 46 moves Item Count's bank counts into the account's list of characters (Lib/Characters.lua).
-- Version 47 turns every module's Chat Messages checkbox into its dropdown (the end of this file).
Store.VERSION = 50

---The id of the profile every `module.db` reads, or nil for Default. Lib/Profiles.lua sets it.
---@type string?
Store.profile = nil

-- `t[key]`, made a table first when it isn't one.
local function child(t, key)
    local value = t[key]
    if type(value) ~= "table" then
        value = {}
        t[key] = value
    end
    return value
end

---The table that holds a profile's `settings` and `data`: the account's own for Default (nil) or
---a profile that isn't there, else the profile's entry in `db.profiles`.
---@param db table ForeverPlusPlusDB
---@param id? string
---@return table
function Store.Root(db, id)
    local profiles = db.profiles
    local profile = id and type(profiles) == "table" and profiles[id]
    if type(profile) == "table" then
        return profile
    end
    return db
end

---Whether the saved file has a module turned on for this character's profile, read straight from
---the saved variables before login has loaded anything (they load before our files do). Only for
---a module that is off by default and that no preset turns on, and only a hint: a character with
---no saved file yet reads as off, and login decides for real.
---@param db any ForeverPlusPlusDB as saved
---@param char any ForeverPlusPlusCharDB as saved
---@param name string a module's name
---@param key? string a checkbox part of it, off by default, that must be on too
---@return boolean
function Store.SavedOn(db, char, name, key)
    if type(db) ~= "table" or type(char) ~= "table" then
        return false
    end
    local settings = Store.Root(db, char.profile).settings
    local saved = type(settings) == "table" and settings[name]
    return type(saved) == "table" and saved.enabled == true and (key == nil or saved[key] == true)
end

---The preset a profile is based on (Lib/Presets.lua), when this version has it. A name saved by a
---newer version, or of a preset since removed, reads as none, and stays saved for that version.
---@param db? table ForeverPlusPlusDB
---@param id? string
---@return string?
function Store.Preset(db, id)
    local name = db and Store.Root(db, id).preset
    local presets = ns.Presets
    if name ~= nil and presets and presets.Exists(name) then
        return name
    end
    return nil
end

---Bases a profile on a preset, or on none (nil). Nothing else in it changes.
---@param db table
---@param id? string
---@param name? string
function Store.SetPreset(db, id, name)
    Store.Root(db, id).preset = name
end

---What a setting reads when the player hasn't set it, so what a reset gives: what the profile's
---preset says, else the module's default. `defaults` is the module's.
---@param db? table
---@param id? string the profile, nil for Default
---@param name string the module
---@param key string
---@param defaults table
---@return any
function Store.Base(db, id, name, key, defaults)
    local preset = Store.Preset(db, id)
    if preset and type(defaults[key]) ~= "table" then
        local value = ns.Presets.Value(preset, name, key)
        if value ~= nil then
            return value
        end
    end
    return defaults[key]
end

---Every profile's root, Default's (the account's) first, for whatever must treat them all alike:
---tidying, pruning, renaming a module.
---@param db table
---@return table[]
function Store.Roots(db)
    local roots = { db }
    if type(db.profiles) == "table" then
        for _, profile in pairs(db.profiles) do
            if type(profile) == "table" then
                roots[#roots + 1] = profile
            end
        end
    end
    return roots
end

-- Steps -----------------------------------------------------------------------------------------
-- A step brings the saved variables from the version before its own to its own. Each runs once:
-- the version saved says which have run.

local steps, characterSteps = {}, {}
local loose = false -- the saved settings came from the 0.8 layout this login (Store.Upgrade)

local function add(list, version, fn)
    list[#list + 1] = { version = version, fn = fn, order = #list }
end

local function run(list, from, ...)
    local due = {}
    for _, step in ipairs(list) do
        if step.version > from then
            due[#due + 1] = step
        end
    end
    sort(due, function(a, b)
        if a.version ~= b.version then
            return a.version < b.version
        end
        return a.order < b.order
    end)
    for _, step in ipairs(due) do
        -- Through ns.Call when the core is there, so one broken step doesn't stop the others.
        if ns.Call then
            ns.Call(step.fn, ...)
        else
            step.fn(...)
        end
    end
end

---Adds a step for the account's saved variables: `fn(db)` gets ForeverPlusPlusDB once, when the
---saved version is older than `version`. Version 1 steps work on the 0.8 layout (`db.modules`,
---every module's settings and data by module name); later ones on the layout above.
---@param version integer
---@param fn fun(db: table)
function Store.Step(version, fn)
    add(steps, version, fn)
end

---Adds a step for a character's saved variables: `fn(char, db)` gets ForeverPlusPlusCharDB and
---ForeverPlusPlusDB once per character, when its saved version is older than `version`. Use it to
---take this character's part of `db.unclaimed`.
---@param version integer
---@param fn fun(char: table, db: table)
function Store.CharacterStep(version, fn)
    add(characterSteps, version, fn)
end

---The highest version any step added so far is for (0 with none), and how many there are. It must
---never pass Store.VERSION: Upgrade marks the saved variables as that version, so a step above it
---would run again at every login. The offline tests check it with every file loaded.
---@return integer highest
---@return integer count
function Store.HighestStep()
    local highest, count = 0, 0
    for _, list in ipairs({ steps, characterSteps }) do
        for _, step in ipairs(list) do
            count = count + 1
            if step.version > highest then
                highest = step.version
            end
        end
    end
    return highest, count
end

---Runs the steps the saved variables haven't had and marks them current. A fresh install (an empty
---table) has nothing to bring up to date. A version is only ever raised: saved variables a newer
---release wrote run no steps and keep their own version, so going back to this release doesn't
---mark them older than they are (the newer release would then run its steps on them twice).
---@param db table ForeverPlusPlusDB
---@param char table ForeverPlusPlusCharDB
---@return boolean fresh true when `db` was empty
function Store.Upgrade(db, char)
    local fresh = next(db) == nil
    if fresh then
        db.version = Store.VERSION
    end
    -- The 0.8 layout saved every default as if the player chose it; Store.Load drops those.
    loose = loose or (db.version or 0) < 2
    run(steps, db.version or 0, db)
    if (db.version or 0) < Store.VERSION then
        db.version = Store.VERSION
    end
    run(characterSteps, char.version or 0, char, db)
    if (char.version or 0) < Store.VERSION then
        char.version = Store.VERSION
    end
    return fresh
end

-- Version 2: settings apart from data -------------------------------------------------------------

---Splits the 0.8 layout's `db.modules` into `settings` and `data`: tables are data, the rest
---settings. Per-character data (`perCharacter[module][key]`, keyed by character inside) goes to
---`unclaimed` for each character to take. Settings equal to their default are dropped later, by
---Store.Load, which knows the defaults.
---@param db table
---@param perCharacter table<string, table<string, boolean>>
function Store.Split(db, perCharacter)
    db.settings, db.data, db.unclaimed = db.settings or {}, db.data or {}, db.unclaimed or {}
    for name, saved in pairs(db.modules or {}) do
        if type(saved) == "table" then
            for key, value in pairs(saved) do
                local into = db.settings
                if type(value) == "table" and next(value) == nil then
                    into = nil -- nothing collected yet; Store.Load makes it again
                elseif type(value) == "table" then
                    into = perCharacter[name] and perCharacter[name][key] and db.unclaimed or db.data
                end
                if into then
                    into[name] = into[name] or {}
                    into[name][key] = value
                end
            end
        end
    end
    db.modules = nil
end

-- Every table the account keeps by module name: each profile's settings and data, unclaimed
-- data, and (with `seen`) the version each module was last seen in.
local function byModule(db, seen)
    local list = {}
    for _, root in ipairs(Store.Roots(db)) do
        list[#list + 1] = root.settings
        list[#list + 1] = root.data
    end
    list[#list + 1] = db.unclaimed
    if seen then
        list[#list + 1] = db.seenModules
    end
    local tables = {}
    for _, byName in pairs(list) do
        if type(byName) == "table" then
            tables[#tables + 1] = byName
        end
    end
    return tables
end

-- Data tables a module keeps by other modules' names: "MinimapButton" -> { quickToggles = true }.
local keyedByModule = {}

---Says that a module's data `key` is a table by module name (the Minimap Button's quick toggles),
---so renaming or merging a module re-keys its entry there too (Store.Rekey, Store.Rename). Call it
---as the module's file loads.
---@param name string the module that keeps the table
---@param key string its data key
function Store.KeyedByModule(name, key)
    keyedByModule[name] = keyedByModule[name] or {}
    keyedByModule[name][key] = true
end

-- Moves `t[old]` to `t[new]` where `new` has nothing yet, and drops `old`.
local function rekey(t, old, new)
    if type(t) ~= "table" then
        return
    end
    if t[old] ~= nil and t[new] == nil then
        t[new] = t[old]
    end
    t[old] = nil
end

---Re-keys a module's name inside one profile's data tables that are kept by module name (see
---Store.KeyedByModule), and with `db`, in the version each module was last seen in
---(`db.seenModules`). An entry `new` already has wins; `old`'s goes. For a merge's Store.Move,
---which gets `db` at login and nil on an import.
---@param root table a profile's root, with `data`
---@param old string
---@param new string
---@param db? table ForeverPlusPlusDB
function Store.Rekey(root, old, new, db)
    local data = type(root) == "table" and root.data
    if type(data) == "table" then
        for name, keys in pairs(keyedByModule) do
            local own = data[name]
            if type(own) == "table" then
                for key in pairs(keys) do
                    rekey(own[key], old, new)
                end
            end
        end
    end
    if type(db) == "table" then
        rekey(db.seenModules, old, new)
    end
end

---Renames modules everywhere the account keeps them by name: every profile's settings and data,
---unclaimed data, the version each was last seen in, and the data tables kept by module name
---(Store.KeyedByModule). `names` is { [old] = new }.
---@param db table
---@param names table<string, string>
function Store.Rename(db, names)
    for _, byName in ipairs(byModule(db, true)) do
        for old, new in pairs(names) do
            if byName[old] ~= nil and byName[new] == nil then
                byName[new] = byName[old]
            end
            byName[old] = nil
        end
    end
    for _, root in ipairs(Store.Roots(db)) do
        for old, new in pairs(names) do
            Store.Rekey(root, old, new)
        end
    end
end

-- Moves ------------------------------------------------------------------------------------------
-- A release that merges or renames modules or options moves the player's saved values with a
-- Store.Move: one function over one profile's `settings` and `data`, written once, that runs at
-- login on every profile (a step of its version) and on a profile pasted in from text exported
-- before that version (Lib/ProfileShare.lua), so an old export imports as the player had it.

local moves = {}

---Adds a move: `fn(root, db)` gets one profile's root, its `settings` and `data` by module name
---(both tables), and ForeverPlusPlusDB at login or nil on an import. It runs once per profile at
---login, as a step of `version` (raise Store.VERSION to it), and on an imported profile whose text
---came from an older layout. Keep it to `root`: an import has nothing else. Write it so it does
---nothing when the old names aren't there, as an import may run it on a profile that never had
---them. Store.MoveModule and Store.Rekey do the usual parts.
---@param version integer 11 or above (layout 10 is the last with no move)
---@param fn fun(root: table, db: table?)
function Store.Move(version, fn)
    add(moves, version, fn)
    add(steps, version, function(db)
        for _, root in ipairs(Store.Roots(db)) do
            child(root, "settings")
            child(root, "data")
            fn(root, db)
        end
    end)
end

---Runs the moves of every version above `from` on one profile's root ({ settings, data }), in
---order: an import from text exported at layout `from` (0 when the text doesn't say).
---@param root table
---@param from? integer
function Store.ApplyMoves(root, from)
    child(root, "settings")
    child(root, "data")
    run(moves, type(from) == "number" and from or 0, root, nil)
end

---For a move: takes a module's saved settings and data into another's, in one profile. `keys` maps
---the new module's keys to the old one's, as ns.MoveSettings does (a plain entry keeps its name,
---`new = "old"` renames, `new = "enabled"` takes the old module's on/off). A value the new module
---already has wins. The old module's settings and data are then dropped, with what `keys` doesn't
---name, and its entries in tables kept by module name go to the new one (Store.Rekey).
---@param root table
---@param old string the module that's gone
---@param new string the module that takes it in
---@param keys table
---@param db? table ForeverPlusPlusDB, for Store.Rekey's `seenModules`
function Store.MoveModule(root, old, new, keys, db)
    for _, kind in ipairs({ "settings", "data" }) do
        local byName = root[kind]
        local from = type(byName) == "table" and byName[old]
        if type(from) == "table" then
            local to = type(byName[new]) == "table" and byName[new] or {}
            for newKey, oldKey in pairs(keys) do
                if type(newKey) == "number" then
                    newKey = oldKey
                end
                if from[oldKey] ~= nil and to[newKey] == nil then
                    to[newKey] = from[oldKey]
                end
            end
            if next(to) ~= nil then
                byName[new] = to
            end
            byName[old] = nil
        end
    end
    Store.Rekey(root, old, new, db)
end

---For a move: takes some of a module's saved settings and data into another's, in one profile,
---and leaves the rest with the module, which stays (a part that left it for another module).
---`keys` is as Store.MoveModule takes it. A value the new module already has wins; either way
---the old module no longer has the key.
---@param root table
---@param old string the module that keeps the rest
---@param new string the module that takes them
---@param keys table
function Store.MoveKeys(root, old, new, keys)
    for _, kind in ipairs({ "settings", "data" }) do
        local byName = root[kind]
        local from = type(byName) == "table" and byName[old]
        if type(from) == "table" then
            local to = type(byName[new]) == "table" and byName[new] or {}
            for newKey, oldKey in pairs(keys) do
                if type(newKey) == "number" then
                    newKey = oldKey
                end
                if from[oldKey] ~= nil and to[newKey] == nil then
                    to[newKey] = from[oldKey]
                end
                from[oldKey] = nil
            end
            if next(to) ~= nil then
                byName[new] = to
            end
            if next(from) == nil then
                byName[old] = nil -- nothing of its own was saved
            end
        end
    end
end

---For a character step beside a move: takes a gone module's per-character data into another's, for
---this character. `keys` is as Store.MoveModule takes it.
---@param char table ForeverPlusPlusCharDB
---@param old string
---@param new string
---@param keys table
function Store.MoveCharacterData(char, old, new, keys)
    local data = type(char) == "table" and char.data
    local from = type(data) == "table" and data[old]
    if type(from) ~= "table" then
        return
    end
    local to = type(data[new]) == "table" and data[new] or {}
    for newKey, oldKey in pairs(keys) do
        if type(newKey) == "number" then
            newKey = oldKey
        end
        if from[oldKey] ~= nil and to[newKey] == nil then
            to[newKey] = from[oldKey]
        end
    end
    if next(to) ~= nil then
        data[new] = to
    end
    data[old] = nil
end

---For a move: modules that became checkbox parts of `new`, in one profile. `new` is on when any of
---them was, and each part is on as its module was, so nothing the player had off turns on; with
---all of them off the parts keep their defaults, for the day the module is turned on (when no part
---is on by default there's nothing to keep: the module stays on with every part off, as on a fresh
---install). Each entry of
---`parts` is { old, part, default, presets, keys }: the old module's name, the part's key, what the
---old module's `enabled` defaulted to (true unless given) and its presets said ({ developer = true
---}; All Modules Off's false is added), and `keys` as Store.MoveModule takes them, for the settings
---and data that go along. The old module's entries in tables kept by module name go to the part's
---switch, "New:part". An entry whose `old` is `new` is the module itself becoming one of its own
---parts: only its on/off is read.
---
---An old module that had checkbox parts of its own opens out, each of them a part of `new` beside
---the others: its entry has `opens`, a list of { part, was, default, presets } (the part's key in
---`new`, its key in the old module when that differs, and what it defaulted to there, true unless
---given), in place of `part`. Each is on when the old module and that part of it both were. Its
---`part`, when given, is the one of them that takes the old module's own entries in tables kept by
---module name. One with `choice = true` is a dropdown part, on while it isn't "off": `default` is
---its default choice, and the part takes the choice it had, or "off" when the old module was off.
---
---An entry with `stays = true` (and `opens`) is a module that stays, one or more of whose parts
---leave it for `new`: only the opened parts and the settings and data `keys` names go
---(Store.MoveKeys), and its own entries in tables kept by module name stay its own.
---@param root table
---@param new string the module that takes them in; it must be loaded
---@param parts table[]
---@param db? table ForeverPlusPlusDB, for Store.Rekey's `seenModules`
function Store.MergeParts(root, new, parts, db)
    -- Every part's switch, read before anything moves: what it was, what it is when new, and the
    -- name it had in tables kept by module name.
    local switches, on, anyDefault = {}, false, false
    for _, each in ipairs(parts) do
        local presets = { off = false }
        for preset, value in pairs(each.presets or {}) do
            presets[preset] = value
        end
        local default = each.default ~= false
        local was = Store.Was(root, each.old, "enabled", default, presets) and true or false
        if each.opens then
            for _, part in ipairs(each.opens) do
                local key = part.was or part.part
                local switch = { part = part.part, old = each.old .. ":" .. key }
                if part.choice then
                    switch.value = was and Store.Was(root, each.old, key, part.default, part.presets) or "off"
                    switch.was = switch.value ~= "off"
                    switch.default = default and part.default ~= "off"
                else
                    switch.was = was and Store.Was(root, each.old, key, part.default ~= false, part.presets)
                        and true or false
                    switch.default = default and part.default ~= false
                end
                switches[#switches + 1] = switch
            end
        else
            switches[#switches + 1] = { part = each.part, was = was, default = default, old = each.old }
        end
    end
    for _, switch in ipairs(switches) do
        on = on or switch.was
        anyDefault = anyDefault or switch.default
    end
    -- All off: the module goes off and its parts stay as new. Unless every part is off when new
    -- anyway: then the module stays as it is and the parts are off, as on a fresh install.
    if on or anyDefault then
        Store.Put(root, new, "enabled", on)
    end
    for _, switch in ipairs(switches) do
        if on or not anyDefault then
            if switch.value ~= nil then
                Store.Put(root, new, switch.part, switch.value)
            else
                Store.Put(root, new, switch.part, switch.was)
            end
        end
        if switch.old ~= new then
            Store.Rekey(root, switch.old, new .. ":" .. switch.part)
        end
    end
    for _, each in ipairs(parts) do
        if each.stays then
            -- The module stays: its opened parts' own switches go with what `keys` names.
            local keys = {}
            for newKey, oldKey in pairs(each.keys or {}) do
                keys[newKey] = oldKey
            end
            local settings = type(root.settings) == "table" and root.settings[each.old]
            for _, part in ipairs(each.opens or {}) do
                if type(settings) == "table" then
                    settings[part.was or part.part] = nil
                end
            end
            Store.MoveKeys(root, each.old, new, keys)
        elseif each.old ~= new then
            if each.opens and each.part then
                Store.Rekey(root, each.old, new .. ":" .. each.part)
            end
            Store.MoveModule(root, each.old, new, each.keys or {}, db)
        end
    end
end

---For a move: what a module that's gone read for one of its settings in this profile, before the
---move drops it: what the player saved, else what the profile's preset said for it, else its
---default. The old module's file is gone, so the move says both: `default`, and `presets`,
---{ [preset] = value } as its `module.presets` and the presets had it (All Modules Off, `off`, said
---false for every `enabled`; say so with `off = false`). An import's root has no preset: its text
---holds what the preset gave.
---@param root table
---@param name string the module that's gone
---@param key string
---@param default any
---@param presets? table<string, any>
---@return any
function Store.Was(root, name, key, default, presets)
    local settings = type(root.settings) == "table" and root.settings[name]
    if type(settings) == "table" and settings[key] ~= nil then
        return settings[key]
    end
    local preset = root.preset
    if preset ~= nil and type(presets) == "table" and presets[preset] ~= nil
        and ns.Presets and ns.Presets.Exists(preset) then
        return presets[preset]
    end
    return default
end

---For a move: saves `value` for a module's setting in this profile, unless nothing is saved there
---and it's what the profile reads anyway (its preset's value, else the module's default), so a
---setting the player never chose goes on following the defaults. The module must be loaded.
---@param root table
---@param name string the module that takes it in
---@param key string
---@param value any
function Store.Put(root, name, key, value)
    local settings = child(root, "settings")
    local own = type(settings[name]) == "table" and settings[name] or nil
    if own and own[key] ~= nil then
        own[key] = value
        return
    end
    local module = ns.modules and ns.modules[name]
    if module and value == Store.Base(root, nil, name, key, module.defaults) then
        return
    end
    own = own or {}
    own[key] = value
    settings[name] = own
end

---For a move: a dropdown part (on while it isn't "off") becomes a checkbox part with a dropdown
---of its other choices under it. The checkbox stays `key`, on for any choice but "off", and the
---choice goes to `choiceKey`, saved only where it differs from what the profile reads. Nothing
---saved at `key` (the part at its default) moves nothing. Both modules must be loaded.
---@param root table
---@param name string the module the part is in
---@param key string the part's key
---@param choiceKey string the dropdown's key
function Store.ChoiceToCheckbox(root, name, key, choiceKey)
    local settings = type(root.settings) == "table" and root.settings[name]
    local choice = type(settings) == "table" and settings[key]
    if type(choice) ~= "string" then
        return
    end
    settings[key] = nil
    if next(settings) == nil then
        root.settings[name] = nil
    end
    Store.Put(root, name, key, choice ~= "off")
    if choice ~= "off" then
        Store.Put(root, name, choiceKey, choice)
    end
end

-- Moved names ------------------------------------------------------------------------------------
-- Where a module that's gone went, so the public API (API.lua) and /fpp keep answering its old
-- name. The saved values move with a Store.Move; this is only the name.

local movedModules, movedOptions = {}, {}

---Says where a module that's gone went. `to.module` is the module that took it in, and then
---one of: `part` (a part's key: on while that part is), `option` with `value` (a dropdown's value,
---or a list of values, that means on; the first is what turning it on sets, and `off`, "off" by
---default, what turning it off sets), `option` alone (a checkbox: on while it is), or none of them
---(a module renamed: on while the new one is). Optionally `title` and `description` (ns.L keys the
---API answers with) and `options` ({ oldKey = newKey }, its options that went along).
---@param old string the module's old name
---@param to table
function Store.ModuleMoved(old, to)
    movedModules[old] = to
end

---Where a module that's gone went (see Store.ModuleMoved), or nil.
---@param old string
---@return table?
function Store.MovedModule(old)
    return type(old) == "string" and movedModules[old] or nil
end

---Every module that's gone, as { [old] = to }. Don't change it.
---@return table
function Store.MovedModules()
    return movedModules
end

---Says that an option of a module that's still there moved to another module.
---@param module string
---@param key string
---@param newModule string
---@param newKey string
function Store.OptionMoved(module, key, newModule, newKey)
    movedOptions[module] = movedOptions[module] or {}
    movedOptions[module][key] = { newModule, newKey }
end

---Where an option that moved out of its module went: the module and key, or nil.
---@param module string
---@param key string
---@return string? newModule
---@return string? newKey
function Store.MovedOption(module, key)
    local moved = type(module) == "string" and movedOptions[module] and movedOptions[module][key]
    if moved then
        return moved[1], moved[2]
    end
end

---Whether a moved module counts as on (see Store.ModuleMoved), from the module it went to:
---`enabled` is that module's on/off, `db` its settings.
---@param to table
---@param enabled boolean
---@param db table
---@return boolean
function Store.MovedOn(to, enabled, db)
    if not enabled then
        return false
    end
    local key = to.part or to.option
    if not key then
        return true
    end
    local value = db[key]
    if to.option and to.value ~= nil then
        local values = type(to.value) == "table" and to.value or { to.value }
        for _, each in ipairs(values) do
            if value == each then
                return true
            end
        end
        return false
    end
    return value ~= nil and value ~= false and value ~= "off"
end

---For a character step: takes this character's part of `db.unclaimed[name][key]` (data version 1
---kept for every character, by a key of each) into the character's own data, and drops what's
---left empty. `take(entries)` removes this character's entries and returns them as the table the
---module now keeps, or nil when it had none.
---@param char table
---@param db table
---@param name string the module
---@param key string its per-character data
---@param take fun(entries: table): table?
function Store.Claim(char, db, name, key, take)
    local byKey = db.unclaimed and db.unclaimed[name]
    local entries = byKey and byKey[key]
    if type(entries) ~= "table" then
        return
    end
    local part = take(entries)
    if type(part) == "table" then
        local own = child(child(char, "data"), name)
        own[key] = part
    end
    if next(entries) == nil then
        byKey[key] = nil
        if next(byKey) == nil then
            db.unclaimed[name] = nil
        end
    end
end

-- Loading -----------------------------------------------------------------------------------------

local function isData(defaults, key)
    return type(defaults[key]) == "table"
end

-- Fills `target` with what it lacks of `defaults`, tables inside too.
local function fill(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            fill(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

---Gets a module's saved settings and data ready and returns the table it reads them through:
---a setting reads what the player chose or else its default; setting one saves it, even at the
---default, and setting it to nil forgets the choice, so it reads the default again. A data key
---reads its table, in the account's, the character's, or (`perProfile`) the profile's saved
---variables. Settings read the profile in use (`Store.profile`) on every read and write, so a
---switch changes what the view reads. Settings and data the defaults no longer have are dropped,
---in every profile (and settings at their default when they came from the 0.8 layout, which saved
---them all). Data whose key moved in or out of `perCharacter` moves with it; a key moved into
---`perProfile` stays with Default, which keeps its data in the account's table.
---A `linked` setting is kept somewhere else (one of Blizzard's settings): it reads `get()` and
---setting it calls `set(value)`, nil for the default, and nothing of it is saved here.
---@param db table ForeverPlusPlusDB
---@param char table ForeverPlusPlusCharDB
---@param name string
---@param defaults table
---@param perCharacter? table<string, boolean>
---@param linked? table<string, { get: (fun(): any), set: fun(value: any) }>
---@param perProfile? table<string, boolean>
---@return table view
function Store.Load(db, char, name, defaults, perCharacter, linked, perProfile)
    perCharacter = perCharacter or {}
    linked = linked or {}
    perProfile = perProfile or {}
    -- Looked up on each use, not kept: Store.Tidy drops empty tables before the game saves, and
    -- a write after it (a module saving at logout) makes them again; and the profile can change.
    local function settingsTable()
        return child(child(Store.Root(db, Store.profile), "settings"), name)
    end
    local function dataTable(key)
        local home = db
        if perCharacter[key] then
            home = char
        elseif perProfile[key] then
            home = Store.Root(db, Store.profile)
        end
        return child(child(home, "data"), name)
    end
    local function dataFor(key)
        local store = dataTable(key)
        if type(store[key]) ~= "table" then
            store[key] = {}
        end
        fill(store[key], defaults[key])
        return store[key]
    end
    for _, root in ipairs(Store.Roots(db)) do
        local settings = type(root.settings) == "table" and root.settings[name]
        for key, value in pairs(type(settings) == "table" and settings or {}) do
            if defaults[key] == nil or isData(defaults, key) or linked[key]
                or (loose and root == db and value == defaults[key]) then
                settings[key] = nil
            end
        end
        -- A profile other than Default keeps only its own data.
        local data = root ~= db and type(root.data) == "table" and root.data[name]
        for key in pairs(type(data) == "table" and data or {}) do
            if not (isData(defaults, key) and perProfile[key] and not perCharacter[key]) then
                data[key] = nil
            end
        end
    end
    -- The account's table holds account data and Default's profile data; the character's its own.
    -- A key `perCharacter` moved between the two takes its data along, unless the other side
    -- already has some.
    local account, own = child(child(db, "data"), name), child(child(char, "data"), name)
    for _, pair in ipairs({ { account, own, true }, { own, account, false } }) do
        local store, other, belongsElsewhere = pair[1], pair[2], pair[3]
        for key, value in pairs(store) do
            local data = isData(defaults, key)
            if not data or (perCharacter[key] and true or false) == belongsElsewhere then
                if data and other[key] == nil then
                    other[key] = value
                end
                store[key] = nil
            end
        end
    end
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            dataFor(key)
        end
    end
    return setmetatable({}, {
        __index = function(_, key)
            if isData(defaults, key) then
                local store = dataTable(key)
                return type(store[key]) == "table" and store[key] or dataFor(key)
            elseif linked[key] then
                return linked[key].get()
            end
            local root = Store.Root(db, Store.profile)
            local value = child(child(root, "settings"), name)[key]
            if value == nil then
                -- Not set: the profile's preset, then the default. A profile on no preset has
                -- no `preset`, so this costs it one field.
                if root.preset ~= nil then
                    return Store.Base(db, Store.profile, name, key, defaults)
                end
                return defaults[key]
            end
            return value
        end,
        __newindex = function(_, key, value)
            if isData(defaults, key) then
                dataTable(key)[key] = value
            elseif linked[key] then
                linked[key].set(value)
            else
                settingsTable()[key] = value -- nil forgets it
            end
        end,
    })
end

-- Whether a table holds nothing but empty tables, all the way down.
local function hollow(t)
    for _, value in pairs(t) do
        if type(value) ~= "table" or not hollow(value) then
            return false
        end
    end
    return true
end

---Drops what's left empty before the game writes the saved variables (at logout or /reload):
---a module with no changed settings, and data with nothing collected, which Store.Load makes
---again, in every profile. Keeps the file to what was actually saved. A profile itself stays,
---even with nothing changed: the player made it.
---@param db table
---@param char table
function Store.Tidy(db, char)
    local tables = byModule(db)
    tables[#tables + 1] = char.data
    for _, byName in ipairs(tables) do
        for name, byKey in pairs(byName) do
            for key, value in pairs(byKey) do
                if type(value) == "table" and hollow(value) then
                    byKey[key] = nil
                end
            end
            if next(byKey) == nil then
                byName[name] = nil
            end
        end
    end
end

---Drops the settings and data of modules that no longer exist, in every profile, unclaimed data
---included. `known` is { [name] = true }.
---@param db table
---@param char table
---@param known table<string, boolean>
function Store.Prune(db, char, known)
    local tables = byModule(db)
    tables[#tables + 1] = char.data
    for _, byName in ipairs(tables) do
        for name in pairs(byName) do
            if not known[name] then
                byName[name] = nil
            end
        end
    end
end

-- Layout 47: every module's Chat Messages, a checkbox up to 1.10.0 and now a dropdown (ns.ChatOption),
-- found by its choices in each loaded module and part, so no list of keys can go stale. A false
-- saved is Off, a true Forever++ Style. It runs after every merge's move, so each key is already
-- under the module and name it has now. A plugin's Chat Messages is still a checkbox and isn't one.
local CHAT_VALUES = { [false] = "off", [true] = "addon" }
Store.Move(47, function(root)
    for name, module in pairs(ns.modules or {}) do
        local own = root.settings[name]
        if type(own) == "table" then
            for _, option in ipairs(module.options or {}) do
                local value = own[option.key]
                if type(value) == "boolean" and ns.IsChatOption and ns.IsChatOption(option) then
                    own[option.key] = CHAT_VALUES[value]
                end
            end
        end
    end
end)

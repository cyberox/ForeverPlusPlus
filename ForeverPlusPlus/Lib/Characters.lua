-- This account's characters: each one's name, realm, class, level, and gold, and how many of each
-- item it holds in its bags and in its bank, remembered for the account so a module can show them
-- while another character is logged in (Item Count's Other Characters, Currency Bar's All
-- Characters, the Mail module's Recipients). It listens only while a module uses it
-- (Characters.Use, from OnEnable, and Characters.Release, from OnDisable), and writes only then:
-- this character's record at login and logout, its gold as it changes (PLAYER_MONEY), its level
-- (PLAYER_LEVEL_UP), its bags after they change (BAG_UPDATE_DELAYED, one count for a burst), and
-- its bank while the bank is open (the bank's contents only change there). Anything the game
-- makes secret is skipped, never kept.
--
-- It's account data, as a module's collected data is (Lib/Store.lua): saved in ForeverPlusPlusDB
-- outside every profile, so switching, copying, exporting, or resetting a profile never touches
-- it, and `/fpp reset`, which empties ForeverPlusPlusDB, throws it away with the rest.
--
--   ForeverPlusPlusDB.inventory = { [GUID] = { name, surname, realm, class, level, money, seen,
--       bags = { [itemID] = count }, bank = { [itemID] = count } } }
--
-- keyed by the character's GUID ("Player-4618-0A1B2C3D"): on Forever a first name isn't one
-- character (two of an account's characters may share one, with different surnames), and the
-- realm is the ruleset's name (GetRealmName, "Classic Beta PvE"), never the GUID's realm ID.
-- `surname` is UnitName's second value (nil until the character logs in while a module uses the
-- list), `class` the class token ("MAGE"), `money` copper, `seen` time() of the last write. Only
-- items with a count are kept; `bank` is nil until the character has opened its bank.
--
-- A module that shows the bank as it was laid out (Bags' Bank Snapshot) asks for its slots too
-- (Characters.Use(owner, { bankSlots = true })). Then each bank scan also keeps
--
--   bankSlots = { { bag, size, items = { [slot] = { id, count, link, icon, quality, bound } } }, ... },
--   bankSeen = time() of that scan
--
-- one entry per bank container with slots, in the bank's order (the bank itself, then its bags
-- or tabs, then the reagent bank where the client has one). Without such a module nothing is kept
-- by slot, and what was kept stays as last seen.
--
-- Up to 1.10.0 Item Count kept each character's bank counts under "Realm-Name" in its own data
-- (data.ItemTooltips.banks). Layout 46 moves them here: each under the GUID the Profiles page's
-- record of that character has (db.characters), with its class and level, or, with none or two
-- records of that name on that realm, under its old "Realm-Name" key, which the character takes
-- as its own the first time it logs in while a module uses the list.
--
-- What a caller gets:
--   Characters.Use(owner, opts), Characters.Release(owner)  start and stop listening for `owner`
--   Characters.List()            every character, as copies, this one marked `current`
--   Characters.BankSlots(key)    a character's bank by slot as last seen, and when, or nil
--   Characters.BankOpen()        whether this character is at its bank now
--   Characters.Count(itemID)     every character holding the item, with its bag and bank counts
--   Characters.Here(itemID)      this character's bag and bank counts, live where the game can
--   Characters.Current()         this character's key (its GUID), Characters.Realm() its realm
--   Characters.SameRealm(a, b)   whether two realms match, one not known (often, on Forever)
--                                counting as a match
--   Characters.Label(character)  a character's name in its class color, for a line or a menu
--   Characters.Forget(key)       drops another character
--   Characters.OnChanged(fn)     `fn(key)` after a character's record changes
--   Characters.ForgetAction()    a Forget Character button for a module's `actions`
local _, ns = ...

local pairs, ipairs, type, next, sort, format, strmatch, time = pairs, ipairs, type, next, table.sort,
    string.format, string.match, time
local UnitGUID, UnitName, UnitClass, UnitLevel, GetRealmName, GetMoney = UnitGUID, UnitName, UnitClass,
    UnitLevel, GetRealmName, GetMoney
local C_Item, C_Container = C_Item, C_Container

local L = ns.L

local Characters = {}
ns.Characters = Characters

---ForeverPlusPlusDB's key for the list.
Characters.KEY = "inventory"

-- The saved list, made when `make` is true, or nil before login.
local function saved(make)
    local db = ns.db
    if type(db) ~= "table" then
        return nil
    end
    local all = db[Characters.KEY]
    if type(all) ~= "table" then
        if not make then
            return nil
        end
        all = {}
        db[Characters.KEY] = all
    end
    return all
end

-- The key Item Count kept a character's bank under up to 1.10.0: "Realm-Name". A name has no "-",
-- so the last one splits it.
local function oldKey(realm, name)
    return format("%s-%s", realm, name)
end

---Who an old "Realm-Name" key was: the name, then the realm, or nil for a GUID.
---@param key string
---@return string? name
---@return string? realm
function Characters.OldKeyName(key)
    if type(key) ~= "string" or strmatch(key, "^Player%-") then
        return nil
    end
    local realm, name = strmatch(key, "^(.*)%-([^%-]+)$")
    return name, realm
end

---This character's key in the list (its GUID), or nil when the game doesn't say.
---@return string?
function Characters.Current()
    local guid = UnitGUID and UnitGUID("player")
    if ns.IsText(guid, true) then
        return guid
    end
end

---This character's realm (GetRealmName, the ruleset's name), or nil when the game doesn't say.
---@return string?
local function realmNow()
    local realm = GetRealmName and GetRealmName()
    return ns.IsText(realm, true) and realm or nil
end
Characters.Realm = realmNow

-- A realm as kept: nil for one not known, which 1.10.0's keys and Lib/Profiles.lua's records
-- write as "".
local function knownRealm(realm)
    return ns.IsText(realm, true) and realm or nil
end

---Whether two realms are the same as far as anyone can tell: equal, or either one not known. On
---Forever GetRealmName often gives "" (every live character's Profiles record has realm "", and
---every player Lib/Players.lua saw sits under "?"), so a character's realm may be known on one
---login and not the next, and one missing never means another realm.
---@param a string?
---@param b string?
---@return boolean
function Characters.SameRealm(a, b)
    a, b = knownRealm(a), knownRealm(b)
    return a == nil or b == nil or a == b
end

-- Telling callers ------------------------------------------------------------------------------

local listeners = {}

---Calls `fn(key)` after a character's record changes: its gold, level, bags, or bank, or it was
---forgotten (`key` nil when more than one changed). Asking again with the same `fn` changes
---nothing. It can't be taken back, so `fn` checks whether its module is on.
---@param fn fun(key: string?)
function Characters.OnChanged(fn)
    for _, known in ipairs(listeners) do
        if known == fn then
            return
        end
    end
    listeners[#listeners + 1] = fn
end

local function changed(key)
    for _, fn in ipairs(listeners) do
        ns.Call(fn, key)
    end
end

-- This character -------------------------------------------------------------------------------

-- This character's record, made when it has none (taking its old "Realm-Name" one, from Item
-- Count's bank counts, if there's one), or nil before the game says who it is.
local function mine(make)
    local key = Characters.Current()
    local all = key and saved(make)
    if not all then
        return nil
    end
    local entry = all[key]
    if type(entry) == "table" or not make then
        return type(entry) == "table" and entry or nil
    end
    -- 1.10.0 wrote GetRealmName() as it was, "" too: "-Name".
    local name, realm = UnitName and UnitName("player"), realmNow() or ""
    local old = ns.IsText(name, true) and oldKey(realm, name)
    entry = old and all[old]
    if type(entry) == "table" then
        all[old] = nil
    else
        entry = {}
    end
    all[key] = entry
    return entry
end

-- Who this character is, its level, and its gold.
local function learnSelf(level)
    local entry = mine(true)
    if not entry then
        return
    end
    local name, surname
    if UnitName then
        name, surname = UnitName("player")
    end
    entry.name = ns.IsText(name, true) and name or entry.name
    -- UnitName's second value is a surname on Forever, not a realm (docs/forever-api.md).
    entry.surname = ns.IsText(surname, true) and surname or entry.surname
    entry.realm = realmNow() or entry.realm
    if UnitClass then
        local _, class = UnitClass("player")
        entry.class = ns.IsText(class, true) and class or entry.class
    end
    level = ns.IsNumber(level) and level or (UnitLevel and UnitLevel("player"))
    entry.level = ns.IsNumber(level) and level > 0 and level or entry.level
    local money = GetMoney and GetMoney()
    entry.money = ns.IsNumber(money) and money or entry.money
    entry.seen = time()
    changed(Characters.Current())
end

local function learnMoney()
    local entry = mine(true)
    local money = GetMoney and GetMoney()
    if entry and ns.IsNumber(money) and entry.money ~= money then
        entry.money = money
        entry.seen = time()
        changed(Characters.Current())
    end
end

-- Counting -------------------------------------------------------------------------------------

-- Adds a slot's stack to `counts`.
local function add(counts, info)
    local id = info and info.itemID
    if id and ns.IsNumber(id) then
        local stack = info.stackCount
        counts[id] = (counts[id] or 0) + (ns.IsNumber(stack) and stack or 1)
    end
end

-- Counts the bags (the reagent bag too) and keeps it. While the backpack has no slots the bags
-- haven't loaded yet (at login), and what was kept stays.
local function scanBags()
    local backpack = C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(0)
    if not (ns.IsNumber(backpack) and backpack > 0) then
        return
    end
    local entry = mine(true)
    if not entry then
        return
    end
    local counts = {}
    ns.Bags.Each(function(_, _, info)
        add(counts, info)
    end, true)
    entry.bags = counts
    entry.seen = time()
    changed(Characters.Current())
end

-- The bank's bag ids: every Enum.BagIndex with "Bank" in its name, except the account (warband)
-- bank, which isn't this character's, and the containers that hold the bank's bags themselves.
-- Mainline renamed these over time (Bank and BankBag_1..7, then CharacterBankTab_1..6), so
-- they're found by name instead of listed. Forever has CharacterBankTab_1..9 for the bank's
-- slots and Characterbanktab (-2) for the bags in its bag slots: Blizzard's bank reads a bank
-- bag's own item from there (BankItemButtonBagMixin:GetBagAndSlot, Blizzard_UIPanels_Game/
-- Camelot/BankFrame.lua, wow-ui-source `forever` branch, read 2026-12-08), so counting it would
-- count each bag as something kept in the bank. It has no Bank: -1 is the Keyring.
local bankBags

-- The bank's order: the bank itself (-1, BANK_CONTAINER) first, then its bags or tabs by id, then
-- any other negative id (the reagent bank, -3, where the client has one).
local function bankOrder(a, b)
    local aRank = a == -1 and 0 or (a > 0 and 1 or 2)
    local bRank = b == -1 and 0 or (b > 0 and 1 or 2)
    if aRank ~= bRank then
        return aRank < bRank
    end
    return a < b
end

local function bankBagIDs()
    if not bankBags then
        bankBags = {}
        local index = Enum and Enum.BagIndex
        if index then
            for name, id in pairs(index) do
                if type(id) == "number" and strmatch(name, "[Bb]ank") and not strmatch(name, "Account")
                    and not strmatch(name, "^%u%l*banktab$") then
                    bankBags[#bankBags + 1] = id
                end
            end
        else
            bankBags[1] = -1 -- BANK_CONTAINER
        end
        sort(bankBags, bankOrder)
    end
    return bankBags
end

local listening = false
local bankOpen = false
local slotUsers = {} -- owner -> true, while it wants the bank by slot

-- What a slot holds, kept for Characters.BankSlots, or nil for an empty slot or a secret one.
local function slotItem(info)
    local id = info and info.itemID
    if not (id and ns.IsNumber(id)) then
        return nil
    end
    local count, link = info.stackCount, info.hyperlink
    local icon, quality = info.iconFileID, info.quality
    return {
        id = id,
        count = ns.IsNumber(count) and count or 1,
        link = ns.IsText(link, true) and link or nil,
        icon = ns.IsNumber(icon) and icon or nil,
        quality = ns.IsNumber(quality) and quality or nil,
        bound = ns.IsTrue(info.isBound) or nil, -- for a mark of an item not yet bound (Bind Marks)
    }
end

-- Counts everything in the bank and keeps it, while it's open, and slot by slot while a module
-- wants that.
local function scanBank()
    if not (bankOpen and C_Container and C_Container.GetContainerNumSlots) then
        return
    end
    local entry = mine(true)
    if not entry then
        return
    end
    local counts = {}
    local bySlot = next(slotUsers) ~= nil and {} or nil
    for _, bag in ipairs(bankBagIDs()) do
        local size = C_Container.GetContainerNumSlots(bag)
        size = ns.IsNumber(size) and size or 0
        local items = bySlot and size > 0 and {} or nil
        for slot = 1, size do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            add(counts, info)
            if items then
                items[slot] = slotItem(info)
            end
        end
        if items then
            bySlot[#bySlot + 1] = { bag = bag, size = size, items = items }
        end
    end
    entry.bank = counts
    entry.seen = time()
    if bySlot then
        entry.bankSlots = bySlot
        entry.bankSeen = entry.seen
    end
    changed(Characters.Current())
end

-- Many slots change at once when items move; one count a moment later covers them all, and none
-- once nobody listens. Made on first use.
local queueBags, queueBank

local function soon(fn)
    return ns.Frames.Coalesce(function()
        if listening then
            fn()
        end
    end, 0.5)
end

local function onBags()
    queueBags = queueBags or soon(scanBags)
    queueBags()
    if bankOpen then
        queueBank = queueBank or soon(scanBank)
        queueBank()
    end
end

local function onBank()
    if bankOpen then
        queueBank = queueBank or soon(scanBank)
        queueBank()
    end
end

local EVENTS = {
    PLAYER_MONEY = learnMoney,
    PLAYER_LEVEL_UP = function(_, level)
        learnSelf(level)
    end,
    -- The level and gold it leaves with, for the list.
    PLAYER_LOGOUT = function()
        learnSelf()
    end,
    BAG_UPDATE_DELAYED = onBags,
    BANKFRAME_OPENED = function()
        bankOpen = true
        onBank()
    end,
    BANKFRAME_CLOSED = function()
        bankOpen = false
    end,
    -- The bank's own slots (not its bags) say so with these, where the client still has them.
    PLAYERBANKSLOTS_CHANGED = onBank,
    PLAYERREAGENTBANKSLOTS_CHANGED = onBank,
}

local users = {} -- owner -> true, while it uses the list

local function start()
    listening = true
    for event, fn in pairs(EVENTS) do
        if ns.HasEvent(event) then
            ns.On(event, fn)
        end
    end
    learnSelf()
    scanBags()
    -- Started at the bank: count it now. Probe: BankFrame is Blizzard's bank window.
    local bankFrame = _G.BankFrame
    bankOpen = bankFrame and bankFrame:IsShown() and true or false
    scanBank()
end

local function stop()
    listening = false
    bankOpen = false
    for event, fn in pairs(EVENTS) do
        ns.Off(event, fn)
    end
end

---Starts keeping this character's record for `owner` (a module or part, from OnEnable). It listens
---while any owner uses it. Not before login. With `opts.bankSlots`, each bank scan keeps the bank
---slot by slot too, for Characters.BankSlots; already at the bank, it scans again now.
---@param owner table
---@param opts? { bankSlots: boolean? }
function Characters.Use(owner, opts)
    users[owner] = true
    local slots = opts and opts.bankSlots and not slotUsers[owner]
    if slots then
        slotUsers[owner] = true
    end
    if not listening then
        start()
    elseif slots then
        scanBank()
    end
end

---Stops for `owner` (from OnDisable). What was kept stays saved.
---@param owner table
function Characters.Release(owner)
    users[owner] = nil
    slotUsers[owner] = nil
    if listening and next(users) == nil then
        stop()
    end
end

---Whether any module uses the list now.
---@return boolean
function Characters.Listening()
    return listening
end

---Whether this character is at its bank now (heard while a module uses the list).
---@return boolean
function Characters.BankOpen()
    return bankOpen
end

-- Reading --------------------------------------------------------------------------------------

---@alias CharacterInfo { key: string, name: string, surname: string?, realm: string?, class: string?, level: number?, money: number?, seen: number?, bankSeen: number?, current: boolean, bags: number?, bank: number? }

-- This realm's characters first, then each other realm's by its name; by name within a realm.
local function byRealmAndName(here)
    return function(a, b)
        local aHere, bHere = a.realm == here, b.realm == here
        if aHere ~= bHere then
            return aHere
        end
        if a.realm ~= b.realm then
            return (a.realm or "") < (b.realm or "")
        end
        if a.name ~= b.name then
            return a.name < b.name
        end
        return a.key < b.key
    end
end

---Every character in the list, as copies: `key` (Characters.Forget takes it), `name`, `surname`
---(nil when not known), `realm`,
---`class` (a class token, nil when unknown), `level`, `money` (copper, nil until known), `seen`
---(time() it was last written), `bankSeen` (time() its bank was last kept by slot, nil when it
---never was), and `current` for this character, whose level and gold are read
---live. This realm's characters come first, then each other realm's, by name within a realm.
---@return CharacterInfo[]
function Characters.List()
    local list, me = {}, Characters.Current()
    for key, entry in pairs(saved() or {}) do
        if type(key) == "string" and type(entry) == "table" then
            local name, realm = entry.name, knownRealm(entry.realm)
            if not ns.IsText(name, true) then
                name, realm = Characters.OldKeyName(key)
                realm = knownRealm(entry.realm) or knownRealm(realm)
            end
            if name then
                list[#list + 1] = {
                    key = key, name = name, surname = entry.surname, realm = realm, class = entry.class,
                    level = entry.level,
                    money = entry.money, seen = entry.seen, current = key == me,
                    bankSeen = type(entry.bankSlots) == "table" and entry.bankSeen or nil,
                }
            end
        end
    end
    for _, character in ipairs(list) do
        if character.current then
            local money = GetMoney and GetMoney()
            character.money = ns.IsNumber(money) and money or character.money
            local level = UnitLevel and UnitLevel("player")
            character.level = ns.IsNumber(level) and level > 0 and level or character.level
        end
    end
    sort(list, byRealmAndName(realmNow()))
    return list
end

local function kept(counts, itemID)
    local count = type(counts) == "table" and counts[itemID]
    return type(count) == "number" and count or 0
end

---How many of an item this character has in its bags and in its bank. The bags are counted live;
---the bank live while it's open, else as last counted there, else the client's own bank count
---(which may be nothing before the bank was opened this session).
---@param itemID number
---@return number bags
---@return number bank
function Characters.Here(itemID)
    if not (C_Item and C_Item.GetItemCount) then
        return 0, 0
    end
    local bags = C_Item.GetItemCount(itemID) or 0
    local entry = not bankOpen and mine(false)
    if entry and type(entry.bank) == "table" then
        return bags, kept(entry.bank, itemID)
    end
    local all = C_Item.GetItemCount(itemID, true, false, true)
    return bags, all and all > bags and all - bags or 0
end

---Every character holding the item, in Characters.List's order and with its fields, plus `bags`
---and `bank`, how many it has in each: as last counted for another character, and for this one
---as Characters.Here says. A character with none isn't in it.
---@param itemID number
---@return CharacterInfo[]
function Characters.Count(itemID)
    local found, all = {}, saved() or {}
    for _, character in ipairs(Characters.List()) do
        local bags, bank
        if character.current then
            bags, bank = Characters.Here(itemID)
        else
            local entry = all[character.key]
            bags, bank = kept(entry.bags, itemID), kept(entry.bank, itemID)
        end
        if bags + bank > 0 then
            character.bags, character.bank = bags, bank
            found[#found + 1] = character
        end
    end
    return found
end

---A character's bank as it was laid out when last seen, kept while a module asked for it
---(Characters.Use's `bankSlots`): a list of the bank's containers in order, each
---`{ bag, size, items = { [slot] = { id, count, link?, icon?, quality?, bound? } } }`, as copies,
---and the time() it was seen. Nil when it never was. `bound` is true for an item bound to the
---character then (kept since 2.0.0: a bank seen before has none).
---@param key string a character's key (Characters.List's)
---@return table[]? bags
---@return number? seen
function Characters.BankSlots(key)
    local entry = type(key) == "string" and (saved() or {})[key]
    local slots = type(entry) == "table" and entry.bankSlots
    if type(slots) ~= "table" then
        return nil
    end
    local bags = {}
    for _, bag in ipairs(slots) do
        if type(bag) == "table" and type(bag.size) == "number" and type(bag.items) == "table" then
            local items = {}
            for slot, item in pairs(bag.items) do
                if type(slot) == "number" and type(item) == "table" and type(item.id) == "number" then
                    items[slot] = {
                        id = item.id, count = item.count, link = item.link, icon = item.icon,
                        quality = item.quality, bound = item.bound,
                    }
                end
            end
            bags[#bags + 1] = { bag = bag.bag, size = bag.size, items = items }
        end
    end
    return bags, entry.bankSeen
end

-- Forgetting -----------------------------------------------------------------------------------

---Drops a character other than this one, with its gold and items: for one that was deleted or
---moved. It comes back if it logs in while a module uses the list. Returns whether it was there.
---@param key string
---@return boolean
function Characters.Forget(key)
    local all = saved()
    if not (all and type(key) == "string" and all[key] ~= nil) or key == Characters.Current() then
        return false
    end
    all[key] = nil
    if next(all) == nil then
        ns.db[Characters.KEY] = nil
    end
    changed(key)
    return true
end

---The separator the game writes between a first name and a surname (Constants'
---CharacterNameSeparatorConsts), "-" without one.
---@return string
function Characters.Separator()
    local constants = _G.Constants
    local consts = type(constants) == "table" and rawget(constants, "CharacterNameSeparatorConsts")
    local sep = type(consts) == "table" and consts.CHARACTERNAME_REALMNAME_SEPARATOR
    return type(sep) == "string" and sep or "-"
end

---A character's full name as the game writes one (NameUtil's FormatUnitNameForDisplay: first
---name, the separator, surname), or the first name alone while its surname isn't known (it's
---learned the next time it logs in).
---@param name string
---@param surname? string
---@param separator? string Characters.Separator() unless given
---@return string
function Characters.FullName(name, surname, separator)
    if type(surname) == "string" and surname ~= "" then
        return name .. (separator or Characters.Separator()) .. surname
    end
    return name
end

---A character's full name in its class's color (as Characters.List gives it), with its realm
---after it when that isn't `here`.
---@param character CharacterInfo
---@param here? string a realm
---@return string
local function label(character, here)
    local color = ns.Colors.ClassToken(character.class)
    local full = Characters.FullName(character.name, character.surname)
    local name = color and ns.Colors.Text(color, full) or full
    if not Characters.SameRealm(character.realm, here) then
        return format(L.CHARACTERS_OTHER_REALM, name, character.realm)
    end
    return name
end
Characters.Label = label

local FORGET_POPUP = "CHARACTERS_FORGET"

local function openForgetMenu()
    local others, here = {}, realmNow()
    for _, character in ipairs(Characters.List()) do
        if not character.current then
            others[#others + 1] = character
        end
    end
    if #others == 0 then
        ns.Print(L.CHARACTERS_NONE)
        return
    end
    ns.Menus.Open(nil, function(_, root)
        root:CreateTitle(L.CHARACTERS_FORGET)
        for _, character in ipairs(others) do
            root:CreateButton(label(character, here), function()
                ns.Confirm(FORGET_POPUP, L.CHARACTERS_FORGET_ASK, function()
                    Characters.Forget(character.key)
                end, character.name)
            end)
        end
    end)
end

---A Forget Character button for a module's (or part's) `actions`: a menu of the other characters
---in the list, and the one picked forgotten once the player confirms. Each call makes a new
---table, since Core marks a part's actions as its own.
---@return table action
function Characters.ForgetAction()
    return {
        name = L.CHARACTERS_FORGET, button = L.CHARACTERS_FORGET_BUTTON,
        description = L.CHARACTERS_FORGET_DESC, fn = openForgetMenu,
    }
end

-- Saved layout ---------------------------------------------------------------------------------

---Takes Item Count's bank counts as 1.10.0 saved them, `{ ["Realm-Name"] = { [itemID] = count } }`,
---into the list: each under the GUID of the one record in `db.characters` (Lib/Profiles.lua's) with
---that name and realm, with its class and level, or under its old key when there's none or more
---than one. A character already in the list keeps its own bank count.
---@param db table ForeverPlusPlusDB
---@param banks table
function Characters.TakeBanks(db, banks)
    local records = type(db.characters) == "table" and db.characters or {}
    local all = db[Characters.KEY]
    for key, counts in pairs(banks) do
        local name, realm = Characters.OldKeyName(key)
        if name and type(counts) == "table" and next(counts) ~= nil then
            local guid, record
            for id, candidate in pairs(records) do
                if type(candidate) == "table" and candidate.name == name and candidate.realm == realm then
                    guid = not record and id or false
                    record = candidate
                end
            end
            if type(all) ~= "table" then
                all = {}
                db[Characters.KEY] = all
            end
            local entry = all[guid or key]
            if type(entry) ~= "table" then
                entry = { name = name, realm = knownRealm(realm) }
                if guid then
                    entry.class = record.class
                    entry.level = record.level
                end
                all[guid or key] = entry
            end
            if type(entry.bank) ~= "table" then
                entry.bank = counts
            end
        end
    end
end

-- Layout 46: Item Count's bank counts come here (see the top of the file).
ns.Store.Step(46, function(db)
    local data = type(db.data) == "table" and db.data.ItemTooltips
    local banks = type(data) == "table" and data.banks
    if type(data) == "table" then
        data.banks = nil
    end
    if type(banks) == "table" then
        Characters.TakeBanks(db, banks)
    end
end)

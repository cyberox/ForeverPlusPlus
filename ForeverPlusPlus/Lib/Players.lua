-- Players we've seen: class, level, race, and guild of each other player the game has shown us,
-- remembered for the account, so a module can show them for someone who isn't near now (a name in
-- chat, a whisper). It listens only while a module uses it (Players.Use), and learns from the
-- group, the guild roster, the friends list and Battle.net friends in this game, who results the
-- player asked for (in the who list or printed in chat), units they target, mouse over, or see a
-- nameplate of, and chat lines, which carry the speaker's GUID. What it learns last wins, so a
-- level goes up as they do. Anything the game makes secret is skipped, never kept.
--
-- It's saved in a variable of its own, ForeverPlusPlusPlayersDB (Core loads it as ns.playersDB), so
-- thousands of players stay out of the settings. A player is kept by their first name (on Forever,
-- UnitName's second value and the part after a "-" are a surname, not a realm) under their realm's
-- name, from their GUID, or the player's own when there's none (who results) or the game leaves it
-- out (someone on the player's own realm). Forever's realms are its rulesets ("Classic Beta PvE"),
-- each split over several realm IDs in GUIDs, so the name, not the ID, says who's who. Entries not
-- seen for MAX_AGE are dropped at login. The guild roster is asked for when a module starts using
-- the list, when the player's guild comes in, and on guild chat lines (once a minute at most), so
-- guildmates' levels stay current.
--
-- Each entry has a kind, by the best way we know them: a friend (friends list, Battle.net), a
-- guildmate (the guild roster), someone grouped with, or anyone else (nameplates, who, chat, the
-- mouse). Each kind is kept to a limit of its own (LIMITS), so a city's thousands of strangers
-- can't push out a friend or guildmate (issue #56). A better sighting raises the kind; a friend,
-- guildmate, or group member not vouched for again by that source for KIND_AGE (they left the
-- guild, were unfriended, or the character who knows them isn't played) is anyone else again, as
-- is a guildmate seen with another guild or none, and the oldest past a kind's limit, so they age
-- out among strangers with their level kept. Grouping is a kind of its own: someone you ran a
-- dungeon with is worth more than a passer-by, but they aren't a friend, and a raid's forty a night
-- would crowd friends out of a shared limit. Entries saved before the kinds came (1.10.0) have none
-- and are kept apart, by age alone: they can't grow, and each takes a kind when seen again.
--
-- A first name isn't one character: on Forever a name is unique with its surname, so "Thorin
-- Oakendong" and "Thorin Ironfoot" are two players (Blizzard's NameUtil.IsPlayerMe compares both
-- parts). So an entry also keeps who it is, their GUID and surname, when a source gave them. A
-- different character under the same first name gets an entry of their own beside it, never mixed
-- into it, and a lookup for someone not kept finds nothing, never another character's level.
-- Entries saved before 1.10.0 have neither and are taken as whoever asks, until seen again.
--
--   ForeverPlusPlusPlayersDB = { [realm, no spaces] = { [first name, lowercased] =
--       "guid;surname;kind;CLASS,level,minutes,race,guild" } }
-- with a namesake under "first name surname" (or "first name guid" when no surname is known),
-- the GUID without its "Player-", the surname lowercased, either empty when unknown, and the kind
-- empty for anyone else or its letter (f, g, p) and the minutes it was last vouched for. An entry
-- saved before 1.10.0 is the part after the third ";", which a class token can't hold, so it reads
-- (as does one with the GUID and surname but no kind, from builds before 1.10.0 shipped).
local _, ns = ...

local pairs, ipairs, next, type, tonumber, time, floor = pairs, ipairs, next, type, tonumber, time, math.floor
local select = select
local format, lower, match, gsub, sort = string.format, string.lower, string.match, string.gsub, table.sort
local sub, strfind, concat = string.sub, string.find, table.concat
local UnitIsPlayer, UnitGUID, UnitName, UnitClass, UnitRace, UnitLevel = UnitIsPlayer, UnitGUID, UnitName,
    UnitClass, UnitRace, UnitLevel
local GetRealmName = GetRealmName
local GetGuildInfo, UnitIsVisible, GetPlayerInfoByGUID = GetGuildInfo, UnitIsVisible, GetPlayerInfoByGUID
local IsInRaid, GetNumGroupMembers, IsInGuild = IsInRaid, GetNumGroupMembers, IsInGuild
local GetNumGuildMembers, GetGuildRosterInfo, C_FriendList = GetNumGuildMembers, GetGuildRosterInfo, C_FriendList
local BNGetNumFriends, C_BattleNet = BNGetNumFriends, C_BattleNet

local Players = {}
ns.Players = Players

local EPOCH = 1700000000 -- as Lib/Prices.lua: saved times are minutes since then
local MAX_AGE = 60 * 24 * 60 * 60 -- seconds; someone unseen for 60 days is dropped at login
-- Seconds a friend, guildmate, or group member stays one without their source saying so again.
local KIND_AGE = 30 * 24 * 60 * 60
-- How many of each kind are kept; past it the oldest of a kind go, by when it was last vouched
-- for (a friend's, guildmate's, or group member's fall back to anyone else, so their level stays
-- while there's room). Friends lists hold 100 a character and Battle.net a few hundred, a guild
-- roster up to about 1000 (two guilds across alts fit), and a raid is 40 a night. Anyone else is
-- what nameplates teach, thousands an evening in a city: 10000 is about a busy day, and since the
-- game gives a chat speaker's level from their GUID, a stranger's saved level matters less. An
-- entry is about 70 bytes saved, so all of them full is about 1 MB, loaded at login. Entries from
-- before the kinds ("legacy") have no limit: they only ever shrink, as they're seen or age out.
local LIMITS = { friend = 1000, guild = 2000, group = 1000, other = 10000 }
-- How far past its limit a kind may grow before it's pruned in play: a prune reads every entry, so
-- it runs once per this many new ones, not on every new one past the limit.
local SLACK = { friend = 100, guild = 200, group = 100, other = 1000 }
-- Kinds by how well we know someone: a sighting of a better one raises an entry's kind.
local RANK = { other = 1, group = 2, guild = 3, friend = 4 }
local LETTER = { friend = "f", guild = "g", group = "p" }
local KIND_OF = { f = "friend", g = "guild", p = "group" }
local BUCKETS = { "friend", "guild", "group", "other", "legacy" } -- pruned in this order
local REFRESH = 60 * 60 -- seconds before an unchanged entry gets its seen time written again
-- Seconds between guild roster requests a guild chat line makes. The server sends the roster
-- only when asked (or someone logs on or off), so a level gained since login stays old otherwise.
local ROSTER_EVERY = 60

Players.MAX_AGE = MAX_AGE
Players.KIND_AGE = KIND_AGE
Players.LIMITS = LIMITS
Players.SLACK = SLACK

-- Class tokens and names ------------------------------------------------------------------------

local classTokens -- localized class name -> class token, made on first use

---The class token ("WARRIOR") for a localized class name, as the friends list gives it.
---@param name string?
---@return string?
function Players.ClassToken(name)
    if not ns.IsText(name, true) then
        return nil
    end
    if not classTokens then
        classTokens = {}
        for _, names in pairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
            for token, localized in pairs(names) do
                classTokens[localized] = token
            end
        end
    end
    return classTokens[name]
end

---The localized class name for a class token, or nil.
---@param token string?
---@return string?
function Players.ClassName(token)
    local names = LOCALIZED_CLASS_NAMES_MALE
    return token and type(names) == "table" and names[token] or nil
end

-- Saved entries ---------------------------------------------------------------------------------
-- One short string each, as auction prices are: thousands are saved.

---@alias PlayerKind "friend"|"guild"|"group"|"other"
---@alias PlayerEntry { class: string?, level: number?, race: string?, guild: string?, seen: number, guid: string?, surname: string?, kind: PlayerKind?, since: number? }

---An entry as the string saved for it. `kind` nil or "other" saves as anyone else; another kind
---keeps `since`, when it was last vouched for (time()).
---@param entry PlayerEntry
---@return string
function Players.Pack(entry)
    local letter = LETTER[entry.kind]
    return format("%s;%s;%s;%s,%s,%d,%s,%s", entry.guid and (gsub(entry.guid, "^Player%-", "")) or "",
        entry.surname or "", letter and letter .. floor(((entry.since or entry.seen) - EPOCH) / 60) or "",
        entry.class or "", entry.level and floor(entry.level) or "",
        floor((entry.seen - EPOCH) / 60), entry.race or "", entry.guild or "")
end

---The entry a saved string holds, or nil for anything else. The guild comes last, so a comma in
---its name is kept. Its `kind` is nil for one saved before the kinds came, which has no kind in
---front (and before 1.10.0, no GUID or surname either).
---@param saved any
---@return PlayerEntry?
function Players.Unpack(saved)
    if type(saved) ~= "string" then
        return nil
    end
    local kind, since
    local guid, surname, vouched, rest = match(saved, "^([^;,]*);([^;,]*);([^;,]*);(.*)$")
    if guid then
        local letter, minutes = match(vouched, "^(%a)(%-?%d+)$")
        kind = letter and KIND_OF[letter]
        if kind then
            since = EPOCH + tonumber(minutes) * 60
        else
            kind = "other"
        end
    else
        guid, surname, rest = match(saved, "^([^;,]*);([^;,]*);(.*)$")
        if not guid then
            guid, surname, rest = "", "", saved
        end
    end
    local class, level, minutes, race, guild = match(rest, "^([^,]*),(%d*),(%-?%d+),([^,]*),(.*)$")
    if not class then
        return nil
    end
    return {
        class = class ~= "" and class or nil,
        level = tonumber(level),
        race = race ~= "" and race or nil,
        guild = guild ~= "" and guild or nil,
        seen = EPOCH + tonumber(minutes) * 60,
        guid = guid ~= "" and "Player-" .. guid or nil,
        surname = surname ~= "" and surname or nil,
        kind = kind,
        since = since,
    }
end

local counts -- bucket -> entries saved in it, from the last prune or counted on first use

local function emptyCounts()
    return { friend = 0, guild = 0, group = 0, other = 0, legacy = 0 }
end

local function bucketOf(entry)
    return entry.kind or "legacy"
end

local function countAll(all)
    local n = emptyCounts()
    for _, realm in pairs(all) do
        if type(realm) == "table" then
            for _, value in pairs(realm) do
                local entry = Players.Unpack(value)
                if entry then
                    local bucket = bucketOf(entry)
                    n[bucket] = n[bucket] + 1
                end
            end
        end
    end
    return n
end

local function newerFirst(a, b)
    return a[3] > b[3]
end

---Drops entries not seen for MAX_AGE and anything that isn't an entry, makes a friend, guildmate,
---or group member not vouched for in KIND_AGE anyone else, and keeps each kind to its limit
---(LIMITS, or `limits` for any kind it names), the oldest first: by when they were last vouched
---for, and a friend's, guildmate's, or group member's past it become anyone else, while anyone
---else's past it are dropped. Entries saved before the kinds are dropped by age alone, unless
---`limits.legacy` says. Called at login, and when a kind runs over its limit in play.
---@param all table ForeverPlusPlusPlayersDB
---@param limits? table<string, number>
function Players.Prune(all, limits)
    counts = nil
    if next(all) == nil then
        return
    end
    local now = time()
    local oldest, unvouched = now - MAX_AGE, now - KIND_AGE
    -- Each bucket's entries as { realm, key, time it's sorted by, seen }.
    local buckets = { friend = {}, guild = {}, group = {}, other = {}, legacy = {} }
    for realmID, realm in pairs(all) do
        if type(realm) ~= "table" then
            all[realmID] = nil
        else
            for key, value in pairs(realm) do
                local entry = Players.Unpack(value)
                if not entry or entry.seen < oldest then
                    realm[key] = nil
                else
                    local bucket = bucketOf(entry)
                    if LETTER[bucket] and entry.since < unvouched then
                        entry.kind, entry.since, bucket = "other", nil, "other"
                        realm[key] = Players.Pack(entry)
                    end
                    local list = buckets[bucket]
                    list[#list + 1] = { realm, key, entry.since or entry.seen, entry.seen }
                end
            end
        end
    end
    counts = emptyCounts()
    for _, bucket in ipairs(BUCKETS) do
        local list = buckets[bucket]
        local limit = limits and limits[bucket] or LIMITS[bucket]
        if limit and #list > limit then
            sort(list, newerFirst)
            for i = #list, limit + 1, -1 do
                local realm, key, seen = list[i][1], list[i][2], list[i][4]
                if LETTER[bucket] then
                    -- Anyone else now, pruned with them next.
                    local entry = Players.Unpack(realm[key])
                    if entry then
                        entry.kind, entry.since = "other", nil
                        realm[key] = Players.Pack(entry)
                        local other = buckets.other
                        other[#other + 1] = { realm, key, seen, seen }
                    end
                else
                    realm[key] = nil
                end
                list[i] = nil
            end
        end
        counts[bucket] = #list
    end
    for realmID, realm in pairs(all) do
        if next(realm) == nil then
            all[realmID] = nil
        end
    end
end

-- Names and realms ------------------------------------------------------------------------------

-- A name's first part, lowercased: "Bob" for "Bob-Surname", "Bob Surname", or "Bob-Realm".
local function firstName(name)
    if not ns.IsText(name, true) then
        return nil
    end
    return lower(match(name, "^[^%-%s]+") or name)
end

-- A name's surname, lowercased: "stone" for "Bob-Stone" or "Bob Stone"; nil for a first name alone.
local function surnameOf(name)
    if not ns.IsText(name, true) then
        return nil
    end
    local surname = match(name, "^[^%-%s]+[%-%s]+(.-)%s*$")
    return surname and surname ~= "" and lower(surname) or nil
end

-- Whether a saved entry can be the character with this GUID and surname: the GUIDs say when both
-- are known, else the surnames, and with neither there's nothing to tell them apart by.
local function sameCharacter(entry, guid, surname)
    if entry.guid and guid then
        return entry.guid == guid
    end
    if entry.surname and surname then
        return entry.surname == surname
    end
    return true
end

-- Namesakes each keep an entry: the first one seen has the first name's key, and another character
-- under it goes under the first name, a space, and their surname (or their GUID when no surname is
-- known). Otherwise two "Anicka"s in one guild roster would take the one entry from each other on
-- every scan, and one of them would never show a level.

local function otherKey(key, guid, surname)
    local id = surname or guid and (gsub(guid, "^Player%-", ""))
    return id and key .. " " .. id or nil
end

-- The key this character's entry is under and the entry, or nil when nothing kept is theirs.
local function find(byName, key, guid, surname)
    local saved = byName[key]
    local entry = Players.Unpack(saved)
    if entry and sameCharacter(entry, guid, surname) then
        return key, entry
    end
    if not (guid or surname) then
        return nil
    end
    -- A namesake's own key is looked at even with the first name's gone (a prune can drop it and
    -- leave theirs), but the search below only while the first name is held.
    local other = otherKey(key, nil, surname)
    entry = other and Players.Unpack(byName[other])
    if entry and sameCharacter(entry, guid, surname) then
        return other, entry
    end
    other = otherKey(key, guid)
    entry = other and Players.Unpack(byName[other])
    if entry and sameCharacter(entry, guid, surname) then
        return other, entry
    end
    if saved == nil then
        return nil
    end
    -- Learned from a source that gave the other of the two: look through the namesakes. Only
    -- reached for a first name two characters share.
    local prefix = key .. " "
    for name, value in pairs(byName) do
        if type(name) == "string" and sub(name, 1, #prefix) == prefix then
            entry = Players.Unpack(value)
            if entry and ((guid and entry.guid == guid) or (not (guid and entry.guid) and surname
                and entry.surname == surname)) then
                return name, entry
            end
        end
    end
    return nil
end

local function readText(value)
    if ns.IsText(value, true) then
        return value
    end
end

local function isPlayerGUID(guid)
    return ns.IsText(guid, true) and match(guid, "^Player%-") ~= nil
end

-- A realm's name as a key: "ClassicBetaPvE" for "Classic Beta PvE".
local function realmKey(realm)
    return realm and (gsub(realm, "[%s%-]", "")) or nil
end

local ownRealm

-- The player's own realm. "?" while the game can't say.
local function homeRealm()
    if not ownRealm then
        ownRealm = realmKey(readText(GetRealmName and GetRealmName()))
    end
    return ownRealm or "?"
end

---Where a player is kept: their realm's key and their own, or nil when there's no name to go by.
---A readable GUID names another realm, and the name too when none is given. Then who they are: the
---GUID when it's a player's, and their surname when the name carries one.
---@param guid string?
---@param name string?
---@return string? realm
---@return string? key
---@return string? guid
---@return string? surname
local function where(guid, name)
    local realm
    if not isPlayerGUID(guid) then
        guid = nil
    elseif GetPlayerInfoByGUID then
        local _, _, _, _, _, guidName, guidRealm = GetPlayerInfoByGUID(guid)
        name = name or readText(guidName)
        realm = realmKey(readText(guidRealm))
    end
    local key = firstName(name)
    if not key then
        return nil
    end
    return realm or homeRealm(), key, guid, surnameOf(name)
end

-- Reading and learning --------------------------------------------------------------------------

---What's known of a player: their class token, level, localized race, guild name, and when they
---were last seen (time()). Nil for someone never seen. A guild left out may be no guild at all.
---Nil too when all that's kept under their first name is other characters, by GUID or surname.
---@param guid string? their GUID, when the caller has it
---@param name string? their name, with or without a surname
---@return PlayerEntry?
function Players.Get(guid, name)
    local all = ns.playersDB
    local realm, key, playerGUID, surname = where(guid, name)
    if not (all and realm) then
        return nil
    end
    local byName = all[realm]
    if type(byName) ~= "table" then
        return nil
    end
    local _, entry = find(byName, key, playerGUID, surname)
    return entry
end

local function readLevel(value)
    if ns.IsNumber(value) and value > 0 then
        return value
    end
end

---A player's level: the game's own for their GUID when it gives one (GetPlayerInfoByGUID's eighth
---value, since 12.1.5 and on Forever, for a player the client knows, such as a chat line's
---speaker), else the last one seen. Nil when neither is known, or the game's is secret and none
---was seen.
---@param guid string?
---@param name string?
---@return number?
function Players.Level(guid, name)
    if isPlayerGUID(guid) and GetPlayerInfoByGUID then
        local level = readLevel((select(8, GetPlayerInfoByGUID(guid))))
        if level then
            return level
        end
    end
    local seen = Players.Get(guid, name)
    return seen and seen.level
end

-- The kind an entry still is: a friend, guildmate, or group member not vouched for in KIND_AGE is
-- anyone else, as is one saved before the kinds.
local function kindNow(entry, now)
    local kind = entry and entry.kind
    if LETTER[kind] and entry.since and now - entry.since < KIND_AGE then
        return kind
    end
    return "other"
end

-- Saves an entry under `key`, keeping each kind's count, and prunes once a kind runs past its
-- limit by its slack.
local function store(all, byName, key, entry)
    counts = counts or countAll(all)
    local was = Players.Unpack(byName[key])
    local bucket = bucketOf(entry)
    if not was or bucketOf(was) ~= bucket then
        if was then
            counts[bucketOf(was)] = counts[bucketOf(was)] - 1
        end
        counts[bucket] = counts[bucket] + 1
    end
    byName[key] = Players.Pack(entry)
    if counts[bucket] > (LIMITS[bucket] or counts[bucket]) + (SLACK[bucket] or 0) then
        Players.Prune(all)
    end
end

---Remembers what a source tells of a player; what it leaves out stays as last seen. `info.guild`
---false means they're in no guild, nil that the source doesn't say. `info.kind` is how the source
---knows them ("friend", "guild", "group"; nil for anyone else), which raises their entry's kind and
---vouches for it; a lesser source leaves it. Secret or empty values are skipped, so a caller can
---pass the game's values as they come. When what's kept under their first name is another
---character (by GUID or surname), this one gets an entry of their own beside it.
---@param guid string?
---@param name string? with the surname when the source gives one
---@param info { class: string?, level: number?, race: string?, guild: string|false|nil, kind: PlayerKind? }
function Players.Learn(guid, name, info)
    local realm, key, playerGUID, surname = where(guid, name)
    if not realm then
        return
    end
    local class, race, level = readText(info.class), readText(info.race), readLevel(info.level)
    if isPlayerGUID(guid) and GetPlayerInfoByGUID and not (class and race and level) then
        -- The eighth value, the level, is new in 12.1.5 and on Forever, so a chat line teaches it.
        local known = { GetPlayerInfoByGUID(guid) } -- in a table: wowlua-ls knows only 7 values
        class, race = class or readText(known[2]), race or readText(known[3])
        level = level or readLevel(known[8])
    end
    local all = ns.playersDB
    if not all then
        return
    end
    local byName = all[realm]
    if type(byName) ~= "table" then
        byName = {}
        all[realm] = byName
    end
    -- Their own entry; or, with the first name's key held by a namesake, a key of their own beside
    -- it (nothing of the namesake's is this player's). With nothing to key them by, they take the
    -- first name's.
    local found, old = find(byName, key, playerGUID, surname)
    if found then
        key = found
    elseif byName[key] ~= nil then
        key = otherKey(key, playerGUID, surname) or key
    end
    local guild, guildTold = info.guild, true
    if guild == false then
        guild = nil
    elseif not readText(guild) then
        guild, guildTold = old and old.guild, false
    end
    local now = time()
    local source = RANK[info.kind] and info.kind or "other"
    local kind, since = kindNow(old, now), old and old.since
    -- A guildmate seen with another guild, or none, has left it.
    if kind == "guild" and source ~= "guild" and guildTold and guild ~= old.guild then
        kind = "other"
    end
    if RANK[source] >= RANK[kind] then
        kind, since = source, now
    end
    local entry = {
        class = class or old and old.class,
        level = level or old and old.level,
        race = race or old and old.race,
        guild = guild,
        seen = now,
        guid = playerGUID or old and old.guid,
        surname = surname or old and old.surname,
        kind = kind,
        since = LETTER[kind] and since or nil,
    }
    -- Nothing new and seen lately: leave it, since the guild roster tells of everyone in it often.
    if old and old.class == entry.class and old.level == entry.level and old.race == entry.race
        and old.guild == entry.guild and old.guid == entry.guid and old.surname == entry.surname
        and old.kind == entry.kind and now - old.seen < REFRESH then
        return
    end
    store(all, byName, key, entry)
end

-- Vouches that a player kept is still of this kind, without saying they were seen: an offline
-- friend's entry stays a friend's. Nothing for someone not kept.
local function vouch(guid, name, kind)
    local all = ns.playersDB
    local realm, key, playerGUID, surname = where(guid, name)
    local byName = all and realm and all[realm]
    if type(byName) ~= "table" then
        return
    end
    local found, entry = find(byName, key, playerGUID, surname)
    if not (found and entry) then
        return
    end
    local now = time()
    local current = kindNow(entry, now)
    if RANK[kind] < RANK[current] or current == kind and now - entry.since < REFRESH then
        return
    end
    entry.kind, entry.since = kind, now
    store(all, byName, found, entry)
end

---Remembers a unit, when it's another player whose name can be read: its class, race, level, and
---guild (or that it has none, when the unit is near enough for the game to say). `kind` is how the
---caller knows them, as Learn's `info.kind` ("group" for a party or raid unit).
---@param unit string
---@param kind? PlayerKind
function Players.LearnUnit(unit, kind)
    if not (ns.IsTrue(UnitIsPlayer(unit))) then
        return
    end
    local name, surname = UnitName(unit) -- Forever's second value is the surname, not a realm
    if not ns.IsText(name, true) then
        return
    end
    if ns.IsText(surname, true) then
        name = name .. " " .. surname
    end
    local _, class = UnitClass(unit)
    local race = UnitRace and UnitRace(unit)
    local guild = GetGuildInfo and GetGuildInfo(unit)
    if not readText(guild) then
        -- No guild, or one the game hasn't sent yet for a unit far away: only one near says none.
        local near = ns.IsReadable(guild) and UnitIsVisible and ns.IsTrue(UnitIsVisible(unit))
        if near then
            guild = false
        else
            guild = nil
        end
    end
    Players.Learn(UnitGUID(unit), name, { class = class, race = race, level = UnitLevel(unit), guild = guild,
        kind = kind })
end

-- Listening -------------------------------------------------------------------------------------

local function learnGroup()
    local raid = IsInRaid and IsInRaid()
    local prefix, total = raid and "raid" or "party", raid and GetNumGroupMembers() or 4
    for i = 1, total do
        Players.LearnUnit(prefix .. i, "group")
    end
end

local function learnGuild()
    if not (IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo) then
        return
    end
    local guild = readText(GetGuildInfo("player"))
    for i = 1, (GetNumGuildMembers()) do
        local name, _, _, level, _, _, _, _, _, _, token, _, _, _, _, _, guid = GetGuildRosterInfo(i)
        Players.Learn(guid, name, { class = token, level = level, guild = guild, kind = "guild" })
    end
end

-- Battle.net friends playing a character in this game: a Retail character's level means nothing
-- here (as Blizzard's FriendsListUtil.IsPlayingSameWoWProject tells them apart).
local function learnBattleNet()
    if not (BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo) then
        return
    end
    for i = 1, (BNGetNumFriends()) or 0 do
        local info = C_BattleNet.GetFriendAccountInfo(i)
        local game = info and info.gameAccountInfo
        if game and ns.IsTrue(game.isOnline) and ns.IsNumber(game.wowProjectID)
            and game.wowProjectID == WOW_PROJECT_ID and isPlayerGUID(game.playerGuid) then
            Players.Learn(game.playerGuid, readText(game.characterName), { class = Players.ClassToken(game.className),
                level = game.characterLevel, race = game.raceName, kind = "friend" })
        end
    end
end

local function learnFriends()
    if C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex then
        for i = 1, C_FriendList.GetNumFriends() or 0 do
            local info = C_FriendList.GetFriendInfoByIndex(i)
            -- An offline friend's level and class aren't sent, but they're still a friend.
            if info and info.connected then
                Players.Learn(info.guid, info.name, { class = Players.ClassToken(info.className),
                    level = info.level, kind = "friend" })
            elseif info then
                vouch(isPlayerGUID(info.guid) and info.guid or nil, readText(info.name), "friend")
            end
        end
    end
    learnBattleNet()
end

-- Who results come only from a /who the player sent (or the who list they opened).
local function learnWho()
    if not (C_FriendList and C_FriendList.GetNumWhoResults and C_FriendList.GetWhoInfo) then
        return
    end
    for i = 1, (C_FriendList.GetNumWhoResults()) or 0 do
        local info = C_FriendList.GetWhoInfo(i)
        if info then
            local guild = info.fullGuildName
            if ns.IsText(guild) and guild == "" then
                guild = false
            end
            Players.Learn(info.guid, info.fullName, { class = info.filename, level = info.level,
                race = info.raceStr, guild = guild })
        end
    end
end

-- Who results printed in chat ------------------------------------------------------------------
-- A /who with few results (a Shift+click on a name, or Chat Levels' Look Up Level) prints each
-- one in chat as a system line, WHO_LIST_FORMAT filled in: "[Name Surname]: Level 52 Dwarf Paladin
-- - Ironforge", with WHO_LIST_GUILD_FORMAT's "<Guild>" before the zone. Whether WHO_LIST_UPDATE
-- also fires for those isn't known, so the line itself is read. Each format becomes a pattern,
-- with one capture per value; a value the client declines for grammar (ruRU's "|3-6(%4$s)") is
-- captured but not used, so there only the name and level are taken.

-- The pattern for a format and, for each capture, which value it is (negative when declined).
local function whoPattern(fmt)
    local out, order, i, auto = {}, {}, 1, 0
    while i <= #fmt do
        local s, e, index, kind = strfind(fmt, "^|3%-%d+%(%%(%d*)%$?([sd])%)", i)
        local declined = s ~= nil
        if not s then
            s, e, index, kind = strfind(fmt, "^%%(%d*)%$?([sd])", i)
        end
        if s then
            auto = auto + 1
            local n = tonumber(index) or auto
            order[#order + 1] = declined and -n or n
            out[#out + 1] = kind == "d" and "(%d+)" or "(.-)"
            i = e + 1
        else
            local char = sub(fmt, i, i)
            out[#out + 1] = strfind(char, "^[%^%$%(%)%%%.%[%]%*%+%-%?]") and "%" .. char or char
            i = i + 1
        end
    end
    return "^" .. concat(out) .. "$", order
end

local whoFormats -- { pattern, order, guild } for each format, made on first use

-- A localized "race class" split at the class name it ends with: Night Elf and High Order Skyborne
-- are more than one word.
local function raceAndClass(race, class)
    local both = race .. " " .. class
    for _, names in pairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
        for token, name in pairs(names) do
            if #both > #name + 1 and sub(both, -#name - 1) == " " .. name then
                return sub(both, 1, -#name - 2), token
            end
        end
    end
end

---What a who result printed in chat says: the name in its link, the level, the localized race
---and class token when they can be read, and the guild (false for none). Nil for any other line.
---@param text any
---@return string? name
---@return number? level
---@return string? race
---@return string? class
---@return string|false|nil guild
function Players.ParseWho(text)
    if not (ns.IsText(text, true) and strfind(text, "|Hplayer:", 1, true)) then
        return nil
    end
    if not whoFormats then
        whoFormats = {}
        -- The guild's first: without, "(.-)" would take "<Guild>" into the class.
        for _, each in ipairs({ { WHO_LIST_GUILD_FORMAT, true }, { WHO_LIST_FORMAT, false } }) do
            if type(each[1]) == "string" then
                local pattern, order = whoPattern(each[1])
                whoFormats[#whoFormats + 1] = { pattern, order, each[2] }
            end
        end
    end
    for _, each in ipairs(whoFormats) do
        local found = { match(text, each[1]) }
        if found[1] then
            -- Values in the order the game passes them: link, name, level, race, class, guild, zone.
            local values = {}
            for i, n in ipairs(each[2]) do
                if n > 0 then
                    values[n] = found[i]
                end
            end
            local name, level = values[1], tonumber(values[3])
            if not (name and name ~= "" and level) then
                return nil
            end
            local race, class
            if values[4] and values[5] then
                race, class = raceAndClass(values[4], values[5])
            end
            local guild = false
            if each[3] then
                guild = values[6]
                if not (guild and guild ~= "") then
                    guild = nil
                end
            end
            return name, level, race, class, guild
        end
    end
end

local function learnWhoLine(_, text)
    local name, level, race, class, guild = Players.ParseWho(text)
    if name then
        Players.Learn(nil, name, { level = level, race = race, class = class, guild = guild })
    end
end

local rosterAsked -- time() the guild roster was last asked for

-- Asks for the guild roster, at most once per ROSTER_EVERY; GUILD_ROSTER_UPDATE brings it. Not in
-- a guild (or not yet, at login), nothing is asked and the next ask goes out.
local function askRoster()
    local now = time()
    if not (IsInGuild and IsInGuild()) or rosterAsked and now - rosterAsked < ROSTER_EVERY then
        return
    end
    rosterAsked = now
    ns.Units.RequestGuildRoster()
end

local GUILD_CHAT = { CHAT_MSG_GUILD = true, CHAT_MSG_OFFICER = true }

-- A chat line's speaker and GUID: the class and race come from the GUID. A guildmate's line asks
-- for the roster, which has every member's level, so a level they gained since shows on the next.
local function learnChat(event, _, sender, _, _, _, _, _, _, _, _, _, guid)
    if isPlayerGUID(guid) then
        Players.Learn(guid, ns.IsText(sender, true) and sender or nil, {})
    end
    if GUILD_CHAT[event] then
        askRoster()
    end
end

local CHAT_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_CHANNEL" }

local function onUnit(_, unit)
    if ns.IsText(unit, true) then
        Players.LearnUnit(unit)
    end
end

local users = {} -- owner -> true, while it uses the list
local listening = false

-- Lists the game sends again and again in bursts (the guild roster every few seconds) are read
-- once after a burst, and not at all once nobody listens.
local function soon(fn, delay)
    local queue
    return function()
        if not queue then
            queue = ns.Frames.Coalesce(function()
                if listening then
                    fn()
                end
            end, delay)
        end
        queue()
    end
end

local friendsSoon = soon(learnFriends, 1)

local EVENTS = {
    GROUP_ROSTER_UPDATE = soon(learnGroup, 0.5),
    GUILD_ROSTER_UPDATE = soon(learnGuild, 2),
    FRIENDLIST_UPDATE = friendsSoon,
    BN_FRIEND_INFO_CHANGED = friendsSoon,
    BN_FRIEND_LIST_SIZE_CHANGED = friendsSoon,
    WHO_LIST_UPDATE = learnWho,
    CHAT_MSG_SYSTEM = learnWhoLine,
    PLAYER_TARGET_CHANGED = function() Players.LearnUnit("target") end,
    PLAYER_FOCUS_CHANGED = function() Players.LearnUnit("focus") end,
    UPDATE_MOUSEOVER_UNIT = function() Players.LearnUnit("mouseover") end,
    NAME_PLATE_UNIT_ADDED = onUnit,
    UNIT_LEVEL = onUnit,
    -- At login the player may not be in their guild yet when start() asks for the roster, so ask
    -- again when they are (or join one).
    PLAYER_GUILD_UPDATE = function()
        Players.LearnUnit("player")
        askRoster()
    end,
}
for _, event in pairs(CHAT_EVENTS) do
    EVENTS[event] = learnChat
end

local function start()
    listening = true
    for event, fn in pairs(EVENTS) do
        if ns.HasEvent(event) then
            ns.On(event, fn)
        end
    end
    Players.LearnUnit("player")
    learnGroup()
    learnFriends()
    learnGuild()
    -- The roster the client has may be old or not there yet; GUILD_ROSTER_UPDATE follows.
    askRoster()
end

local function stop()
    listening = false
    for event, fn in pairs(EVENTS) do
        ns.Off(event, fn)
    end
end

---Starts learning players for `owner` (a module, from OnEnable). It listens while any owner uses it.
---@param owner table
function Players.Use(owner)
    users[owner] = true
    if not listening then
        start()
    end
end

---Stops learning for `owner` (from OnDisable). What was learned stays saved.
---@param owner table
function Players.Release(owner)
    users[owner] = nil
    if listening and next(users) == nil then
        stop()
    end
end

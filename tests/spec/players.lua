-- Players: players seen, packed for the saved variables, learned from units, and pruned.
local T = ...
local ns, eq, same, game = T.ns, T.eq, T.same, T.game

do
    game.secret = "<secret>"
    local units = {
        player = { guid = "Player-1-AAAA", name = "Me", class = "MAGE", race = "Human", level = 30 },
        target = { guid = "Player-1-BBBB", name = "Bob", surname = "Stone", class = "WARRIOR",
            race = "Orc", level = 42, guild = "Red", visible = true },
        mouseover = { guid = "Player-1-CCCC", name = game.secret, class = "ROGUE", level = 10 },
    }
    UnitIsPlayer = function(unit) return units[unit] ~= nil end
    UnitGUID = function(unit) return units[unit] and units[unit].guid end
    UnitName = function(unit) return units[unit] and units[unit].name, units[unit] and units[unit].surname end
    UnitClass = function(unit) return "Localized", units[unit] and units[unit].class end
    UnitRace = function(unit) return units[unit] and units[unit].race end
    UnitIsVisible = function(unit) return units[unit] and units[unit].visible end
    GetGuildInfo = function(unit) return units[unit] and units[unit].guild end
    UnitLevel = function(unit) return units[unit] and units[unit].level end
    GetPlayerInfoByGUID = function(guid)
        if guid == "Player-2-DDDD" then
            return "Priest", "PRIEST", "Dwarf", "Dwarf", 2, "Dee", "Classic Beta PvP"
        elseif guid == "Player-9-BBBB" then
            return "Mage", "MAGE", "Gnome", "Gnome", 2, "Bob", "Classic Beta PvP"
        elseif guid == "Player-5-BBBB" then
            return "Warrior", "WARRIOR", "Orc", "Orc", 2, "Bob", ""
        end
    end
    GetRealmName = function() return "Classic Beta PvE" end
    LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", PRIEST = "Priest" }
    LOCALIZED_CLASS_NAMES_FEMALE = { WARRIOR = "Warrior", PRIEST = "Priest" }
    -- Players caches these globals at load, so it's loaded after them.
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1799999960 -- on a whole minute of the saved times

    local packed = Players.Pack({ class = "MAGE", level = 60, race = "Gnome", guild = "A, B", seen = game.clock })
    local entry = Players.Unpack(packed)
    eq(entry.class .. entry.level .. entry.race .. entry.guild, "MAGE60GnomeA, B", "players: pack round trip")
    eq(entry.seen, game.clock, "players: seen kept to the minute")
    eq(Players.Unpack("nonsense"), nil, "players: junk is no entry")
    eq(Players.Unpack(Players.Pack({ seen = game.clock })).class, nil, "players: empty fields read nil")

    eq(Players.Get(nil, "Bob"), nil, "players: nobody seen yet")
    eq(next(all), nil, "players: nothing saved until something is learned")
    Players.LearnUnit("target")
    local bob = Players.Get(nil, "Bob-Stone")
    eq(bob and bob.class, "WARRIOR", "players: unit class kept")
    eq(bob and bob.level, 42, "players: unit level kept")
    eq(bob and bob.guild, "Red", "players: unit guild kept")
    eq(bob and bob.race, "Orc", "players: unit race kept")
    eq(Players.Get("Player-1-BBBB", "bob") ~= nil, true, "players: found by GUID and lowercase name")
    eq(all.ClassicBetaPvE ~= nil, true, "players: kept under the realm's name")
    eq(Players.Get("Player-9-BBBB", "Bob"), nil, "players: another realm is someone else")
    eq(Players.Get("Player-5-BBBB", nil), nil, "players: another GUID on the same realm is someone else")
    -- Counted, not looked up: a lookup by that GUID finds nothing whether or not it was kept.
    local function kept()
        local count = 0
        for _ in pairs(all.ClassicBetaPvE) do
            count = count + 1
        end
        return count
    end
    local before = kept()
    Players.LearnUnit("mouseover")
    eq(kept(), before, "players: a secret name isn't kept")

    game.clock = game.clock + 7200
    Players.Learn(nil, "Bob", { level = 43 })
    bob = Players.Get(nil, "Bob")
    eq(bob.level .. bob.class .. bob.guild, "43WARRIORRed", "players: newer level, the rest kept")
    eq(bob.seen, game.clock, "players: seen time moves")
    Players.Learn(nil, "Bob", { level = game.secret, class = game.secret })
    eq(Players.Get(nil, "Bob").level, 43, "players: a secret level is skipped")
    units.target.guild, units.target.visible = nil, false
    Players.LearnUnit("target")
    eq(Players.Get(nil, "Bob").guild, "Red", "players: no guild from far away keeps the old one")
    units.target.visible = true
    game.clock = game.clock + 7200
    Players.LearnUnit("target")
    eq(Players.Get(nil, "Bob").guild, nil, "players: no guild up close clears it")

    game.clock = game.clock + 60
    Players.Learn("Player-2-DDDD", nil, {})
    local dee = Players.Get("Player-2-DDDD", nil)
    eq(dee and dee.class, "PRIEST", "players: class from the GUID")
    eq(dee and dee.race, "Dwarf", "players: race from the GUID")
    eq(all.ClassicBetaPvP ~= nil, true, "players: kept under the GUID's realm")
    eq(Players.ClassToken("Warrior"), "WARRIOR", "players: class token from its name")
    eq(Players.ClassName("PRIEST"), "Priest", "players: class name from its token")

    -- Old entries go at login, and the oldest past the limit.
    all.ClassicBetaPvE.old = Players.Pack({ level = 5, seen = game.clock - Players.MAX_AGE - 60 })
    all.Junk = { junk = 5 }
    Players.Prune(all)
    eq(all.ClassicBetaPvE.old, nil, "players: unseen too long is dropped")
    eq(all.Junk, nil, "players: junk and empty realms are dropped")
    eq(Players.Get(nil, "Bob") ~= nil, true, "players: recent ones stay")
    Players.Prune(all, { other = 1 })
    eq(Players.Get(nil, "Bob") == nil and Players.Get("Player-2-DDDD", nil) ~= nil, true,
        "players: past the limit, only the newest stay")
    Players.Prune(all, { other = 0 })
    eq(next(all), nil, "players: an emptied realm is dropped")
    ns.playersDB = nil
    eq(Players.Get(nil, "Bob"), nil, "players: nothing to read before login")
end

-- Namesakes: on Forever a first name is shared by characters with different surnames, so the entry
-- kept under it says who it is and is never read or merged as someone else's.
do
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1800000000

    local packed = Players.Pack({ class = "PALADIN", level = 52, seen = game.clock, guid = "Player-1-EEEE",
        surname = "oakendong" })
    local entry = Players.Unpack(packed)
    eq(entry.guid .. entry.surname .. entry.level, "Player-1-EEEEoakendong52", "players: who it is round trips")
    local legacy = Players.Unpack("MAGE,60,1596888,Gnome,A, B")
    eq(legacy and legacy.level .. legacy.guild, "60A, B", "players: an entry saved before 1.10.0 still reads")
    eq(legacy.guid == nil and legacy.surname == nil, true, "players: an old entry has no GUID or surname")

    Players.Learn("Player-1-EEEE", "Thorin-Oakendong", { class = "PALADIN", level = 52, guild = "Guild" })
    game.clock = game.clock + 60
    Players.Learn("Player-1-FFFF", "Thorin Ironfoot", { class = "WARRIOR", level = 22 })
    -- Each keeps an entry of their own, so two in one guild roster don't take it from each other.
    local oakendong = Players.Get("Player-1-EEEE", "Thorin Oakendong")
    eq(oakendong and oakendong.level, 52, "players: a namesake seen later leaves the first one's level")
    oakendong = Players.Get(nil, "Thorin Oakendong")
    eq(oakendong and oakendong.level, 52, "players: found by surname too")
    oakendong = Players.Get("Player-1-EEEE", "Thorin")
    eq(oakendong and oakendong.level, 52, "players: and by GUID with no surname")
    eq(Players.Get("Player-1-9999", "Thorin Stonehelm"), nil, "players: a third namesake has nothing yet")
    local ironfoot = Players.Get("Player-1-FFFF", "Thorin Ironfoot")
    eq(ironfoot and ironfoot.level, 22, "players: the namesake's own level")
    eq(ironfoot and ironfoot.guild, nil, "players: nothing of the other one kept")
    eq(Players.Get(nil, "Thorin") ~= nil, true, "players: a first name alone can't tell, so it's found")

    -- Their chat line, which carries no level: each keeps their own, with no GUID given too.
    game.clock = game.clock + 60
    Players.Learn("Player-1-FFFF", "Thorin", {})
    Players.Learn("Player-1-EEEE", "Thorin-Oakendong", {})
    entry = Players.Get("Player-1-EEEE", "Thorin Oakendong")
    eq(entry and entry.level, 52, "players: a namesake's chat line keeps their own level")
    entry = Players.Get("Player-1-FFFF", "Thorin Ironfoot")
    eq(entry and entry.level, 22, "players: and takes none of the other's")

    -- A who result, with no GUID, matches by surname.
    game.clock = game.clock + 60
    Players.Learn(nil, "Thorin-Oakendong", { class = "PALADIN", level = 52 })
    entry = Players.Get("Player-1-EEEE", "Thorin Oakendong")
    eq(entry and entry.level, 52, "players: a who result updates the same character")
    eq(entry and entry.guid, "Player-1-EEEE", "players: and keeps the GUID")
    game.clock = game.clock + 60
    Players.Learn(nil, "Thorin Ironfoot", { level = 23 })
    entry = Players.Get(nil, "Thorin Ironfoot")
    eq(entry and entry.level, 23, "players: a who result for a namesake updates the namesake")
    entry = Players.Get(nil, "Thorin Oakendong")
    eq(entry and entry.level, 52, "players: and leaves the other one")

    -- A unit gives its surname apart: UnitName's second value.
    UnitIsPlayer = function() return true end
    UnitGUID = function() return "Player-1-1111" end
    UnitName = function() return "Ann", "Brook" end
    UnitLevel = function() return 30 end
    T.load("Lib/Players")
    Players = ns.Players
    Players.LearnUnit("target")
    entry = Players.Get(nil, "Ann-Brook")
    eq(entry and entry.surname, "brook", "players: a unit's surname kept")
    eq(Players.Get(nil, "Ann Other"), nil, "players: another surname is someone else")

    -- An entry from before 1.10.0 is whoever asks, and learns who it is when seen.
    all.ClassicBetaPvE.bob = "WARRIOR,40,1596888,Orc,"
    eq(Players.Get("Player-1-BBBB", "Bob Stone").level, 40, "players: an old entry reads for anyone")
    Players.Learn("Player-1-BBBB", "Bob Stone", { level = 41 })
    entry = Players.Get(nil, "Bob Stone")
    eq(entry.level .. entry.class .. entry.guid, "41WARRIORPlayer-1-BBBB", "players: an old entry learns its GUID")
    ns.playersDB = nil
end

-- The limits: a city's nameplates teach thousands of players an evening, and at 5000 one account's
-- list held only the last 12 hours, so a guildmate seen the day before had lost their level (#56).
-- Each kind has a limit of its own, so strangers never push out a friend, guildmate, or group mate.
do
    UnitIsPlayer = function() return false end
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1800000000
    local LIMITS, SLACK = Players.LIMITS, Players.SLACK
    eq(LIMITS.guild >= 1000 and LIMITS.friend >= 200 and LIMITS.group >= 200, true,
        "players: a whole guild roster, friends list, and many groups fit")

    Players.Learn("Player-1-0001", "Early Bird", { class = "MAGE", level = 33 })
    Players.Learn("Player-1-0002", "Old Friend", { class = "PRIEST", level = 44, kind = "friend" })
    Players.Learn("Player-1-0003", "Guild Mate", { class = "ROGUE", level = 55, guild = "Red", kind = "guild" })
    Players.Learn("Player-1-0004", "Party Pal", { class = "DRUID", level = 22, kind = "group" })
    local function crowd(from, to)
        for i = from, to do
            game.clock = game.clock + 1
            Players.Learn(string.format("Player-1-%X", 0x10000 + i), "P" .. i .. " Crowd", { level = 10 })
        end
    end
    local function kept()
        local count = 0
        for _ in pairs(all.ClassicBetaPvE) do
            count = count + 1
        end
        return count
    end
    local function level(guid, name)
        local entry = Players.Get(guid, name)
        return entry and entry.level
    end
    -- In play the strangers grow past their limit by the slack before a prune takes them back.
    local full = LIMITS.other + SLACK.other
    crowd(1, full - 1)
    eq(kept(), full + 3, "players: no prune within the slack")
    crowd(full, full)
    eq(kept(), LIMITS.other + 3, "players: past the slack, strangers back to their limit")
    eq(Players.Get("Player-1-0001", "Early Bird"), nil, "players: the oldest stranger went first")
    eq(level("Player-1-0002", "Old Friend"), 44, "players: a flood of strangers leaves a friend")
    eq(level("Player-1-0003", "Guild Mate"), 55, "players: and a guildmate")
    eq(level("Player-1-0004", "Party Pal"), 22, "players: and someone grouped with")
    crowd(full + 1, full + LIMITS.other)
    Players.Prune(all)
    eq(level("Player-1-0002", "Old Friend"), 44, "players: a friend stays through another day and the login prune")
    eq(level("Player-1-0003", "Guild Mate"), 55, "players: a guildmate too")
    eq(Players.Get("Player-1-0003", "Guild Mate").kind, "guild", "players: still a guildmate")

    -- Each kind to its own limit, oldest first. A guildmate, friend, or group mate past it is
    -- anyone else, with their level kept, until anyone else's limit takes them.
    ns.playersDB = {}
    all = ns.playersDB
    for i = 1, 3 do
        game.clock = game.clock + 60
        Players.Learn("Player-1-G00" .. i, "Mate" .. i .. " Guild", { level = i, guild = "Red", kind = "guild" })
        Players.Learn("Player-1-F00" .. i, "Pal" .. i .. " Friend", { level = 10 + i, kind = "friend" })
    end
    game.clock = game.clock + 60
    Players.Learn("Player-1-5555", "Some Stranger", { level = 9 })
    Players.Prune(all, { guild = 2, friend = 1 })
    local mate1 = Players.Get("Player-1-G001", "Mate1 Guild")
    eq(mate1 and mate1.kind .. mate1.level, "other1", "players: the oldest guildmate past the limit is anyone else")
    eq(Players.Get("Player-1-G002", "Mate2 Guild").kind .. Players.Get("Player-1-G003", "Mate3 Guild").kind,
        "guildguild", "players: the newest guildmates stay")
    eq(Players.Get("Player-1-F001", "Pal1 Friend").kind .. Players.Get("Player-1-F002", "Pal2 Friend").kind
        .. Players.Get("Player-1-F003", "Pal3 Friend").kind, "otherotherfriend", "players: friends to their own limit")
    Players.Prune(all, { guild = 2, friend = 1, other = 2 })
    eq(Players.Get("Player-1-G001", "Mate1 Guild"), nil, "players: then the oldest of anyone else goes")
    eq(Players.Get("Player-1-F001", "Pal1 Friend"), nil, "players: oldest first")
    eq(level("Player-1-5555", "Some Stranger"), 9, "players: and the newest stranger stays")
    eq(level("Player-1-G003", "Mate3 Guild"), 3, "players: a guildmate within the limit is untouched")
    ns.playersDB = nil
end

-- A kind goes up with a better sighting, and back down once its source stops vouching for it.
do
    UnitIsPlayer = function() return false end
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1800000000
    local function kind(guid, name)
        local entry = Players.Get(guid, name)
        return entry and entry.kind
    end
    Players.Learn("Player-1-A001", "Ann Brook", { level = 20 })
    eq(kind("Player-1-A001", "Ann Brook"), "other", "players: a nameplate's player is anyone else")
    game.clock = game.clock + 60
    Players.Learn("Player-1-A001", "Ann Brook", { level = 21, kind = "group" })
    eq(kind("Player-1-A001", "Ann Brook"), "group", "players: grouped with, raised")
    Players.Learn("Player-1-A001", "Ann Brook", { guild = "Red", kind = "guild" })
    eq(kind("Player-1-A001", "Ann Brook"), "guild", "players: in the roster, raised again")
    Players.Learn("Player-1-A001", "Ann Brook", { kind = "group" })
    Players.Learn("Player-1-A001", "Ann Brook", {})
    eq(kind("Player-1-A001", "Ann Brook"), "guild", "players: a lesser sighting leaves the kind")
    Players.Learn("Player-1-A001", "Ann Brook", { kind = "friend" })
    eq(kind("Player-1-A001", "Ann Brook"), "friend", "players: a friend is the best")
    eq(Players.Get("Player-1-A001", "Ann Brook").level, 21, "players: and the level stays through it all")

    -- A guildmate seen up close with another guild, or none, has left it.
    Players.Learn("Player-1-B001", "Bob Stone", { level = 30, guild = "Red", kind = "guild" })
    game.clock = game.clock + 60
    Players.Learn("Player-1-B001", "Bob Stone", {})
    eq(kind("Player-1-B001", "Bob Stone"), "guild", "players: seen far away, still a guildmate")
    Players.Learn("Player-1-B001", "Bob Stone", { guild = "Red" })
    eq(kind("Player-1-B001", "Bob Stone"), "guild", "players: seen in the same guild, still one")
    Players.Learn("Player-1-B001", "Bob Stone", { guild = "Blue" })
    local bob = Players.Get("Player-1-B001", "Bob Stone")
    eq(bob.kind .. bob.level .. bob.guild, "other30Blue", "players: seen in another guild, anyone else")
    Players.Learn("Player-1-C001", "Cid Hale", { level = 31, guild = "Red", kind = "guild" })
    Players.Learn("Player-1-C001", "Cid Hale", { guild = false })
    eq(kind("Player-1-C001", "Cid Hale"), "other", "players: seen with no guild, anyone else")

    -- Not vouched for in KIND_AGE (left the guild unseen, or the alt who knows them isn't played).
    Players.Learn("Player-1-D001", "Dee Moss", { level = 40, guild = "Red", kind = "guild" })
    Players.Learn("Player-1-E001", "Eve Fern", { level = 41, guild = "Red", kind = "guild" })
    Players.Learn("Player-1-F001", "Fay Reed", { level = 42, kind = "friend" })
    game.clock = game.clock + Players.KIND_AGE + 60
    Players.Learn("Player-1-E001", "Eve Fern", {})
    eq(kind("Player-1-E001", "Eve Fern"), "other", "players: a guildmate unconfirmed too long is anyone else")
    Players.Learn("Player-1-F001", "Fay Reed", { kind = "friend" })
    Players.Prune(all)
    local dee = Players.Get("Player-1-D001", "Dee Moss")
    eq(dee and dee.kind .. dee.level, "other40", "players: and the login prune says so, keeping the level")
    eq(kind("Player-1-F001", "Fay Reed"), "friend", "players: a friend vouched for again stays one")
    ns.playersDB = nil
end

-- Entries saved before the kinds (1.9.1's, with no GUID or surname, and ones with them from before
-- 1.10.0 shipped) read as they are, kept by age alone, and take a kind when seen again.
do
    UnitIsPlayer = function() return false end
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1799999960 -- 1666666 minutes after the saved times' epoch
    all.ClassicBetaPvE = {
        gus = "WARRIOR,40,1666666,Orc,Red",
        hal = "1-AAAB;hale;MAGE,50,1666666,Gnome,",
        ivy = "PRIEST,12,1500000,Human,", -- 115 days before
    }
    local gus = Players.Get(nil, "Gus")
    eq(gus and gus.level .. gus.guild, "40Red", "players: a 1.9.1 entry reads")
    eq(gus.kind, nil, "players: with no kind")
    local hal = Players.Get("Player-1-AAAB", "Hal Hale")
    eq(hal and hal.level .. hal.surname, "50hale", "players: an entry with a GUID and surname but no kind reads")
    Players.Prune(all, { other = 0 })
    eq(Players.Get(nil, "Gus") ~= nil and Players.Get(nil, "Hal Hale") ~= nil, true,
        "players: old entries aren't strangers to a prune")
    eq(all.ClassicBetaPvE.ivy, nil, "players: but go when unseen too long")
    game.clock = game.clock + 60
    Players.Learn("Player-1-AAAA", "Gus", { level = 41, guild = "Red", kind = "guild" })
    gus = Players.Get(nil, "Gus")
    eq(gus.kind .. gus.level .. gus.class, "guild41WARRIOR", "players: seen in the roster, an old entry is a guildmate")
    eq(select(2, string.gsub(all.ClassicBetaPvE.gus, ";", "")), 3, "players: and saved with its kind")
    Players.Learn("Player-1-AAAB", "Hal Hale", {})
    eq(Players.Get(nil, "Hal Hale").kind, "other", "players: seen on a nameplate, anyone else")
    ns.playersDB = nil
end

-- Namesakes in different kinds each keep their own entry, and a prune of one leaves the other found.
do
    UnitIsPlayer = function() return false end
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1800000000
    Players.Learn("Player-1-FFFF", "Thorin Ironfoot", { level = 22 })
    game.clock = game.clock + 60
    Players.Learn("Player-1-EEEE", "Thorin-Oakendong", { level = 52, guild = "Guild", kind = "guild" })
    eq(all.ClassicBetaPvE["thorin oakendong"] ~= nil, true, "players: the guildmate beside the stranger")
    local entry = Players.Get(nil, "Thorin Ironfoot")
    eq(entry and entry.kind .. entry.level, "other22", "players: the stranger's own")
    entry = Players.Get("Player-1-EEEE", "Thorin")
    eq(entry and entry.kind .. entry.level, "guild52", "players: the guildmate's own, by GUID")
    Players.Prune(all, { other = 0 })
    eq(all.ClassicBetaPvE.thorin, nil, "players: the stranger under the first name pruned")
    entry = Players.Get(nil, "Thorin Oakendong")
    eq(entry and entry.level, 52, "players: the guildmate still found by surname")
    entry = Players.Get("Player-1-EEEE", "Thorin-Oakendong")
    eq(entry and entry.level, 52, "players: and by GUID and surname")
    eq(Players.Get("Player-1-FFFF", "Thorin Ironfoot"), nil, "players: never as the pruned one")
    game.clock = game.clock + 7200
    Players.Learn("Player-1-EEEE", "Thorin Oakendong", { level = 53, kind = "guild" })
    eq(Players.Get(nil, "Thorin Oakendong").level, 53, "players: learned again in their own entry")
    eq(all.ClassicBetaPvE.thorin, nil, "players: not a second one under the first name")
    ns.playersDB = nil
end

-- Since 12.1.5, and on Forever, GetPlayerInfoByGUID's eighth value is the level, so a chat line's
-- GUID gives its speaker's level, a stranger's too.
do
    local guidLevel = 27
    GetPlayerInfoByGUID = function(guid)
        if guid == "Player-1-7777" then
            return "Hunter", "HUNTER", "Gnome", "Gnome", 2, "Feliqs", "", guidLevel
        end
    end
    UnitIsPlayer = function() return false end
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    game.clock = 1800000000
    eq(Players.Level("Player-1-7777", "Feliqs Svensk"), 27, "players: the level from the GUID")
    Players.Learn("Player-1-7777", "Feliqs Svensk", {})
    local feliqs = Players.Get(nil, "Feliqs Svensk")
    eq(feliqs and feliqs.level, 27, "players: a chat line's GUID teaches the level")
    guidLevel = game.secret
    eq(Players.Level("Player-1-7777", "Feliqs Svensk"), 27, "players: a secret one reads the level last seen")
    guidLevel = nil
    eq(Players.Level("Player-1-7777", "Feliqs"), 27, "players: and so does none")
    eq(Players.Level("Player-1-8888", "Nobody Known"), nil, "players: nothing for someone never seen")
    ns.playersDB = nil
end

-- A who result printed in chat (a Shift+click on a name, or Look Up Level), read with the client's
-- own format strings (GlobalStrings, build 71139).
do
    WHO_LIST_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s - %s"
    WHO_LIST_GUILD_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s <%s> - %s"
    LOCALIZED_CLASS_NAMES_MALE = { PALADIN = "Paladin", HUNTER = "Hunter" }
    LOCALIZED_CLASS_NAMES_FEMALE = { PALADIN = "Paladin", HUNTER = "Hunter" }
    UnitIsPlayer = function() return false end
    T.load("Lib/Players")
    local Players = ns.Players
    local function who(fmt, ...)
        return { Players.ParseWho(string.format(fmt, ...)) }
    end
    same(who(WHO_LIST_GUILD_FORMAT, "Thorin Oakendong", "Thorin Oakendong", 52, "Dwarf", "Paladin",
        "Iron [Fist] - 1%", "Ironforge"), { "Thorin Oakendong", 52, "Dwarf", "PALADIN", "Iron [Fist] - 1%" },
        "players: a who line with a guild")
    same(who(WHO_LIST_FORMAT, "Ann Brook", "Ann Brook", 7, "High Order Skyborne", "Hunter", "Teldrassil"),
        { "Ann Brook", 7, "High Order Skyborne", "HUNTER", false }, "players: a race of several words, no guild")
    same(who(WHO_LIST_FORMAT, "Ann Brook", "Ann Brook", 7, "Gnome", "Bard", "Dun Morogh"),
        { "Ann Brook", 7, nil, nil, false }, "players: a class it can't read leaves race and class out")
    eq(Players.ParseWho("|Hplayer:Bob Stone:12:GUILD|h[Bob Stone]|h: Level 52 anyone?"), nil,
        "players: a chat line isn't a who result")
    eq(Players.ParseWho(nil), nil, "players: nothing is no who result")

    ns.playersDB = {}
    game.clock = 1800000000
    local name, level, race, class, guild = Players.ParseWho(string.format(WHO_LIST_FORMAT, "Ann Brook",
        "Ann Brook", 8, "Gnome", "Hunter", "Dun Morogh"))
    Players.Learn(nil, name, { level = level, race = race, class = class, guild = guild })
    local ann = Players.Get(nil, "Ann Brook")
    eq(ann and ann.level, 8, "players: a who line's level kept")

    -- ruRU's shape: positional values, race and class declined (|3-6), the level after them. Its
    -- Russian words are written in Latin letters here, since this file is ASCII.
    WHO_LIST_FORMAT = "|Hplayer:%1$s|h[%2$s]|h:  |3-6(%4$s), |3-6(%5$s) %3$d-go urovnya - %6$s"
    WHO_LIST_GUILD_FORMAT = "|Hplayer:%1$s|h[%2$s]|h: |3-6(%4$s), |3-6(%5$s) %3$d-go urovnya <%6$s> - %7$s"
    T.load("Lib/Players")
    Players = ns.Players
    same({ Players.ParseWho("|Hplayer:Torin Dub|h[Torin Dub]|h:  dvorfa, paladina 52-go urovnya - Stalgorn") },
        { "Torin Dub", 52, nil, nil, false }, "players: a declined who line gives the name and level")
    same({ Players.ParseWho("|Hplayer:Torin Dub|h[Torin Dub]|h: dvorfa, paladina 52-go urovnya <Gildiya> - Stalgorn") },
        { "Torin Dub", 52, nil, nil, "Gildiya" }, "players: and the guild")
    ns.playersDB = nil
end

-- The guild roster has every member's level, but the server sends it only when asked: when the
-- list starts, when the player's guild comes in after login, and on a guild chat line, once a
-- minute at most.
do
    local inGuild, asked = false, 0
    IsInGuild = function() return inGuild end
    GetNumGuildMembers = function() return 0 end
    GetGuildRosterInfo = function() end
    UnitIsPlayer = function() return false end
    local handlers = {}
    ns.On = function(event, fn) handlers[event] = fn end
    ns.Off = function(event) handlers[event] = nil end
    ns.HasEvent = function() return true end
    ns.Units = { RequestGuildRoster = function() asked = asked + 1 end }
    ns.Frames = { Coalesce = function(fn) return fn end }
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    game.clock = 1800000000
    local owner = {}
    Players.Use(owner)
    eq(asked, 0, "players: not in a guild yet at login, no roster asked for")
    inGuild = true
    handlers.PLAYER_GUILD_UPDATE("PLAYER_GUILD_UPDATE", "player")
    eq(asked, 1, "players: the guild coming in asks for the roster")
    local function line(event)
        handlers[event](event, "hi", "Gunnar Flintbeard", "", "", "", "", 0, 0, "", 0, 7, "Player-1-ABCD")
    end
    game.clock = game.clock + 10
    line("CHAT_MSG_GUILD")
    eq(asked, 1, "players: a guild line right after asks for nothing")
    game.clock = game.clock + 60
    line("CHAT_MSG_SAY")
    eq(asked, 1, "players: a line in say asks for nothing")
    line("CHAT_MSG_OFFICER")
    eq(asked, 2, "players: an officer line a minute later asks again")
    game.clock = game.clock + 60
    line("CHAT_MSG_GUILD")
    eq(asked, 3, "players: and a guild line")
    local gunnar = Players.Get("Player-1-ABCD", "Gunnar Flintbeard")
    eq(gunnar ~= nil, true, "players: the speaker is kept from the line")
    Players.Release(owner)
    eq(handlers.CHAT_MSG_GUILD, nil, "players: nothing heard once released")
    ns.playersDB = nil
end

-- The friends list: an online friend is learned as a friend, an offline one (no level sent) is
-- vouched for without being seen, and a Battle.net friend counts only in this game.
do
    local friends = {
        { connected = true, name = "Kai", guid = "Player-1-0A01", level = 33, className = "Warrior" },
        { connected = false, name = "Lou", guid = "Player-1-0A02" },
    }
    C_FriendList = {
        GetNumFriends = function() return #friends end,
        GetFriendInfoByIndex = function(i) return friends[i] end,
    }
    WOW_PROJECT_ID = 18
    LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", PRIEST = "Priest" }
    LOCALIZED_CLASS_NAMES_FEMALE = LOCALIZED_CLASS_NAMES_MALE
    local accounts = {
        { gameAccountInfo = { isOnline = true, wowProjectID = 18, playerGuid = "Player-1-0B01",
            characterName = "Mo", characterLevel = 47, className = "Priest", raceName = "Dwarf" } },
        { gameAccountInfo = { isOnline = true, wowProjectID = 1, playerGuid = "Player-3-0B02",
            characterName = "Ned", characterLevel = 80, className = "Priest" } },
    }
    BNGetNumFriends = function() return #accounts end
    C_BattleNet = { GetFriendAccountInfo = function(i) return accounts[i] end }
    IsInGuild = function() return false end
    UnitIsPlayer = function() return false end
    ns.On, ns.Off, ns.HasEvent = function() end, function() end, function() return true end
    ns.Frames = { Coalesce = function(fn) return fn end }
    T.load("Lib/Players")
    local Players = ns.Players
    ns.playersDB = {}
    local all = ns.playersDB
    game.clock = 1799999960 -- on a whole minute of the saved times
    Players.Learn("Player-1-0A02", "Lou", { level = 25 })
    local seen = game.clock
    game.clock = game.clock + Players.KIND_AGE - 3600
    local owner = {}
    Players.Use(owner)
    local kai = Players.Get("Player-1-0A01", "Kai")
    eq(kai and kai.kind .. kai.level .. kai.class, "friend33WARRIOR", "players: an online friend learned as one")
    local lou = Players.Get("Player-1-0A02", "Lou")
    eq(lou and lou.kind .. lou.level, "friend25", "players: an offline friend kept is vouched for")
    eq(lou.seen, seen, "players: without being seen")
    local mo = Players.Get("Player-1-0B01", "Mo")
    eq(mo and mo.kind .. mo.level .. mo.race, "friend47Dwarf", "players: a Battle.net friend in this game")
    eq(Players.Get("Player-3-0B02", "Ned"), nil, "players: one in another game isn't kept")
    Players.Release(owner)
    game.clock = game.clock + 7200
    Players.Prune(all)
    eq(Players.Get("Player-1-0A02", "Lou").kind, "friend", "players: so they stay a friend past KIND_AGE")
    ns.playersDB = nil
end

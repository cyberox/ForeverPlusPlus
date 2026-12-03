-- Small Helpers' Auto Summon Companion: summons a companion pet (a non-combat pet from the Pet Journal) whenever
-- none is out, so it comes back after logging in, a loading screen, dying, a flight, a mount, or
-- stealth. Class pets (a Hunter's or a Warlock's) are another matter and aren't touched here.
--
-- Forever has Wrath Classic's pet journal (Blizzard_Collections loads Classic/Blizzard_PetCollection
-- for camelot), whose Summon button calls C_PetJournal.SummonPetByGUID and its random button
-- C_PetJournal.SummonRandomPet. Neither is protected on Mainline. On Forever that's **Unverified**
-- in game: if the game blocks one (ADDON_ACTION_BLOCKED), the module stops and says so in
-- Settings. Whether a summon starts the global cooldown here is **Unverified** too, so it only
-- summons a few seconds after the moment it waits for, and never while the player is busy.
--
-- It never fights the player: a pet that goes away while nothing of the game's took it (no mount,
-- flight, vehicle, death, Feign Death, stealth, or loading screen) was dismissed on purpose, and
-- nothing is summoned again until the next login, /reload, or new zone.
local _, ns = ...

local GetTime, IsMounted, IsStealthed = GetTime, IsMounted, IsStealthed
local UnitInVehicle, UnitOnTaxi, UnitIsDeadOrGhost = UnitInVehicle, UnitOnTaxi, UnitIsDeadOrGhost
local UnitExists, UnitCanAttack, UnitIsDead = UnitExists, UnitCanAttack, UnitIsDead
local UnitIsFeignDeath = UnitIsFeignDeath
local C_PetJournal, C_Spell, type, ipairs = C_PetJournal, C_Spell, type, ipairs

local L = ns.L
local maybe, isTrue = ns.IsTrueOrSecret, ns.IsTrue

local module = ns.modules.SmallHelpers:NewPart({
    key = "autoCompanion", name = L.AUTOCOMPANION_TITLE, description = L.AUTOCOMPANION_DESC,
    section = L.AUTOCOMPANION_TITLE,
}, {
    autoCompanion = false,
    pet = "last", -- "last", "favorite", or "random"
    instances = true, -- in dungeons and raids too
    last = {}, -- the GUID of the companion last seen out on this character, as `last.guid`
})
module.added = "2.0.0"
module.quickToggle = "world"
module.perCharacter = { last = true }

function module:IsAvailable()
    return C_PetJournal ~= nil and C_PetJournal.SummonPetByGUID ~= nil
        and C_PetJournal.GetSummonedPetGUID ~= nil and C_PetJournal.SummonRandomPet ~= nil
end

local blocked = false -- the game refused a summon from an addon; stop until /reload

function module:Problem()
    return blocked
end

module.notice = {
    { text = L.AUTOCOMPANION_NOTICE, description = L.AUTOCOMPANION_NOTICE_DESC },
    {
        text = L.AUTOCOMPANION_BLOCKED,
        description = L.AUTOCOMPANION_BLOCKED_DESC,
        shown = function()
            return blocked
        end,
    },
}

module:AddOptions({
    {
        key = "pet",
        name = L.AUTOCOMPANION_PET,
        description = L.AUTOCOMPANION_PET_DESC,
        choices = {
            { "last", L.AUTOCOMPANION_PET_LAST },
            { "favorite", L.AUTOCOMPANION_PET_FAVORITE },
            { "random", L.AUTOCOMPANION_PET_RANDOM },
        },
    },
    { key = "instances", name = L.AUTOCOMPANION_INSTANCES, description = L.AUTOCOMPANION_INSTANCES_DESC },
})

-- Food and Drink: every food's and drink's aura has one of these names (47 spells named Food and 18
-- named Drink in SpellName for 1.60.1.71139, wago.tools). Summoning while seated would stand the
-- player up and end the meal, so the names are read from the game and matched on the player.
local FOOD = ns.GameData.Spell(433, "Food")
local DRINK = ns.GameData.Spell(430, "Drink")

local LOAD_DELAY = 4 -- seconds after a loading screen: the game may bring the pet back itself
local DELAY = 2 -- seconds after anything else, so a summon never lands on the player's next press
local RETRY = 3 -- seconds between looks while the player is briefly busy
local GAP = 10 -- the fewest seconds between two summons, so a failing one can't repeat fast
local SETTLE = 0.5 -- seconds after a pet goes away before asking why

local held = false -- the player dismissed the pet; wait for the next login or zone
local current -- the summoned companion's GUID as last seen, or nil
local lastTry = -GAP
local loading = false -- between leaving the world and entering it again

local timer = ns.Frames.Timer(module) -- the next try, stopped by Core when the module turns off
local whyTimer = ns.Frames.Timer(module) -- the look at why a pet went away

local function summonedGUID()
    local guid = C_PetJournal.GetSummonedPetGUID()
    return ns.IsText(guid, true) and guid or nil
end

local foodNames
local function eating()
    if not ns.AurasReadable() then
        return true
    end
    if not foodNames then
        local get = C_Spell and C_Spell.GetSpellName
        foodNames = {}
        for _, id in ipairs({ FOOD, DRINK }) do
            local name = get and get(id)
            if ns.IsText(name, true) then
                foodNames[name] = true
            end
        end
    end
    local found = false
    ns.EachAura("player", "HELPFUL", function(aura)
        local name = aura.name
        if ns.IsText(name, true) and foodNames[name] then
            found = true
        end
    end)
    return found
end

-- Whether the game took the pet away by itself just now: a loading screen, a mount, a flight, a
-- vehicle, death, Feign Death, or stealth. A shapeshift form or combat doesn't count, so a druid in
-- a form or a player in a fight who dismisses the pet is still listened to.
local function gameTookIt()
    return loading or maybe(IsMounted()) or maybe(UnitOnTaxi("player"))
        or maybe(UnitInVehicle and UnitInVehicle("player")) or maybe(UnitIsDeadOrGhost("player"))
        or maybe(UnitIsFeignDeath and UnitIsFeignDeath("player"))
        or maybe(IsStealthed and IsStealthed())
end

-- An enemy targeted: the player may be about to fight, and a summon could take their next press.
-- What the game hides counts as an enemy, so it waits.
local function enemyTargeted()
    if not maybe(UnitExists("target")) then
        return false
    end
    return maybe(UnitCanAttack("player", "target")) and not isTrue(UnitIsDead("target"))
end

-- Why not to summon now: "wait" when it passes in a moment (a cast, a meal, a target, the
-- summon's own cooldown), "stop" when an event says when it's over, or nil to go ahead.
local function blocker()
    local here = ns.Instances.Here()
    if here == "pvp" or here == "arena" then
        return "stop"
    end
    if (here == "party" or here == "raid" or here == "scenario") and not module.db.instances then
        return "stop"
    end
    local busy = ns.Units.PlayerBusy()
    if busy == "casting" then
        return "wait"
    elseif busy then
        return "stop"
    end
    if maybe(IsMounted()) or maybe(UnitInVehicle and UnitInVehicle("player"))
        or maybe(IsStealthed and IsStealthed()) then
        return "stop"
    end
    if C_PetJournal.GetSummonBattlePetCooldown then
        local start, duration = C_PetJournal.GetSummonBattlePetCooldown()
        if ns.IsNumber(start) and ns.IsNumber(duration) and start > 0 and duration > 0 then
            return "wait"
        end
    end
    if eating() or enemyTargeted() then
        return "wait"
    end
    return nil
end

-- Summons the chosen companion: the last one out while it can still be summoned, else a random
-- favorite, else any. Nothing when the player owns none, so the game shows no error.
local function summon()
    local db = module.db
    if db.pet == "last" then
        local guid = db.last.guid
        if type(guid) == "string" and C_PetJournal.PetIsSummonable and isTrue(C_PetJournal.PetIsSummonable(guid)) then
            C_PetJournal.SummonPetByGUID(guid)
            return
        end
    end
    local _, owned = C_PetJournal.GetNumPets()
    if not (ns.IsNumber(owned) and owned > 0) then
        return
    end
    local favorites = db.pet ~= "random" and C_PetJournal.HasFavoritePets ~= nil
        and isTrue(C_PetJournal.HasFavoritePets())
    C_PetJournal.SummonRandomPet(favorites)
end

local function try()
    if held or blocked or summonedGUID() then
        return
    end
    local why = blocker()
    if why == "wait" then
        timer:Start(RETRY, try)
        return
    elseif why then
        return
    end
    local since = GetTime() - lastTry
    if since < GAP then
        timer:Start(GAP - since, try)
        return
    end
    lastTry = GetTime()
    summon()
end

local function request(delay)
    if not held and not blocked then
        timer:Start(delay or DELAY, try)
    end
end

-- A pet that went away: the game's doing, or the player's.
local function why()
    if summonedGUID() then
        return
    end
    if gameTookIt() then
        request()
    else
        held = true
        timer:Cancel()
    end
end

local function onCompanion()
    local guid = summonedGUID()
    if guid == current then
        return
    end
    local had = current
    current = guid
    if guid then
        held = false
        module.db.last.guid = guid
    elseif had then
        whyTimer:Start(SETTLE, why)
    end
end

local function onEnteringWorld(_, login, reload)
    loading = false
    if login or reload then
        held = false
    end
    current = summonedGUID()
    request(LOAD_DELAY)
end

local function onNewZone()
    held = false
    request()
end

local function onBlocked(_, addon, action)
    if addon == ns.name and type(action) == "string" and not blocked
        and (action:find("SummonPetByGUID", 1, true) or action:find("SummonRandomPet", 1, true)) then
        blocked = true
        timer:Cancel()
        ns.RefreshSetting(module.name)
    end
end

local REQUEST_EVENTS = {
    "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED",
    "PLAYER_CONTROL_GAINED", "UPDATE_STEALTH",
}

local function onRequest()
    request()
end

function module:OnEnable()
    for _, event in ipairs(REQUEST_EVENTS) do
        self:On(event, onRequest)
    end
    self:OnUnit("UNIT_EXITED_VEHICLE", { "player" }, onRequest)
    self:On("COMPANION_UPDATE", onCompanion)
    self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
    self:On("PLAYER_LEAVING_WORLD", function()
        loading = true
    end)
    self:On("ZONE_CHANGED_NEW_AREA", onNewZone)
    self:On("ADDON_ACTION_BLOCKED", onBlocked)
    self:On("ADDON_ACTION_FORBIDDEN", onBlocked)
    held = false
    current = summonedGUID()
    if current then
        self.db.last.guid = current
    end
    request()
end

-- Events and timers stop by themselves; nothing else was changed.
function module:OnOptionChanged(key)
    if key == "pet" or key == "instances" then
        request()
    end
end

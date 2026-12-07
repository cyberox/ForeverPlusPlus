-- Item Marks' Upgrade Arrows (a module of its own, UpgradeArrows, up to 1.10.0): Blizzard's green
-- arrow on gear that beats what you wear, judged by stat weights for your class and talent tree
-- (UpgradeWeights.lua), in your bags and bank, at merchants, on loot and loot rolls, on quest
-- reward choices, and in the auction house, each with its own checkbox, and the arrow with the
-- percentage to the right of the item's name in its tooltip. UpgradePage.lua is its stat weights
-- page.
--
-- An item's score is its stats (Lib/ItemStats.lua) times the profile's weights; what it would
-- replace comes from the client's own item comparison (Lib/Equipment.lua), so a ring is judged
-- against the weaker ring and a two-hander against both hands. Scores are kept per item link
-- and forgotten when what you wear, your level, your talents, or the weights change. Only My
-- Armor Type leaves armor lighter than the heaviest type the character knows unmarked
-- (Equipment.HeaviestArmor, by the armor proficiency spells). With Hit Cap on, the hit an item and
-- what it replaces bring counts only up to the character's hit cap against raid bosses
-- (Lib/HitCap.lua), on top of the hit worn without the replaced item; the comparisons and the
-- worn item's Score line count it so, while an item's score on its own (the public API's
-- GetItemScore, Pawn's value) has no gear to count against and keeps the full hit.
--
-- The arrow is our own texture over the icon, with the atlas Blizzard's bag buttons keep in a
-- hidden UpgradeIcon region, in the corner and at the size the Arrow options pick, with the
-- percentage under it; nothing is written onto Blizzard's frames.
local _, ns = ...

local _G, ipairs, pairs, type, wipe, tonumber, tostring = _G, ipairs, pairs, type, wipe, tonumber, tostring
local format, huge = string.format, math.huge
local C_Item, UnitClass, UnitLevel, IsDualWielding = C_Item, UnitClass, UnitLevel, IsDualWielding

local L = ns.L
local ItemButtons, ItemStats, Equipment, Talents = ns.ItemButtons, ns.ItemStats, ns.Equipment, ns.Talents
local ItemTooltip = ns.ItemTooltip

-- Its settings' prefix in Item Marks' (`upgradeCorner`, `upgradeBags`).
local PREFIX = "upgrade"
local ARROW = L.UPGRADEARROWS_SECTION_ARROW

local module = ns.modules.ItemMarks:NewPart({
    key = "upgradeArrows", name = L.UPGRADEARROWS_TITLE, description = L.UPGRADEARROWS_DESC,
    section = L.UPGRADEARROWS_TITLE, added = "1.0.0-beta.1",
}, {
    upgradeArrows = false,
    upgradeThreshold = 0, -- percent an item must beat what you wear by
    upgradeCorner = "TOPLEFT", -- where the arrow sits on an icon (Blizzard's own UpgradeIcon's corner)
    upgradeDownCorner = "TOPLEFT", -- where a downgrade's arrow sits
    upgradeSize = 18, -- the arrow's size on a bag icon, in pixels
    upgradePadding = 1, -- how far the arrow sits in from its corner, in pixels
    upgradePercent = false, -- the percentage beside the arrow on icons (the tooltip has it)
    upgradeOutline = "global", -- the percentage: ns.Fonts.GLOBAL, Text Style's, else the number font's own
    upgradeSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    -- The arrow and percentage "name" (beside the item's name), on a "line" of their own, or "off".
    upgradeTooltip = "name",
    upgradeScores = false,
    upgradeDowngrades = true, -- a red arrow down on gear worse than what you wear
    upgradeHigher = true, -- judge gear you're up to `upgradeAhead` levels too low for, to grow into
    upgradeAhead = 5,
    upgradeLater = "gray", -- gear you can't wear yet: a "gray" arrow, or the "same" as an upgrade's
    upgradeTools = true, -- leave profession tools (fishing poles, the Mining Pick) unmarked
    upgradeArmorType = false, --leave armor lighter than the heaviest type the character can wear unmarked
    upgradeHitCap = false, -- hit past the character's hit cap counts for nothing
    upgradeTankDamage = 100, -- percent of a tank's threat weights (UpgradeWeights.lua): lower leans to survival
    upgradeBags = true,
    upgradeReagentBag = true, -- leave the reagent bag unmarked: it holds profession tools, not gear to wear
    upgradeBank = true,
    upgradeMerchant = true,
    upgradeLoot = true,
    upgradeQuests = true,
    upgradeAuction = true,
    weights = {}, -- data: profile key -> { stat -> weight }, what the player changed
    -- data, per character: class -> the tree picked ("1" to "3", or "bear"); none is Auto (the
    -- tab with the most points). By class too, so a choice can only count for the class it was
    -- made for. The second talent set's pick is under "CLASS:2" (treeKey), so each set keeps
    -- its own and switching talents switches the weights.
    trees = {},
})
module.presets = { developer = { enabled = true } }
module.perCharacter = { trees = true }
module.internal = {}
local internal = module.internal

-- Whether a tree choice fits a class: Auto, a tab, or Bear for a Druid only.
local function fitsClass(class, choice)
    if type(choice) ~= "string" then
        return false
    elseif choice == "bear" then
        return class == "DRUID"
    end
    local index = tonumber(choice)
    return choice == "auto" or (index == 1 or index == 2 or index == 3) and choice == tostring(index)
end

-- Up to 1.0.2 the tree choice was one setting for the whole account (`profile`), so every alt was
-- judged by the last character's pick. It's each character's own now: the first character to log
-- in keeps it, when it fits that character's class; the others start at Auto. The character's
-- data is by the module's old name, which Item Marks' step (43) takes after this one (5). The
-- account's setting isn't: every account step has run by now, so Item Marks has it, as
-- `upgradeProfile`.
ns.MigrateCharacter(5, function(char, db)
    local saved = db.settings and db.settings.ItemMarks
    local choice = saved and saved.upgradeProfile
    if saved then
        saved.upgradeProfile = nil
    end
    local class = internal.PlayerClass()
    if type(choice) ~= "string" or choice == "auto" or not fitsClass(class, choice) then
        return
    end
    char.data = type(char.data) == "table" and char.data or {}
    local own = type(char.data.UpgradeArrows) == "table" and char.data.UpgradeArrows or {}
    char.data.UpgradeArrows = own
    own.trees = type(own.trees) == "table" and own.trees or {}
    own.trees[class] = choice
end)

-- The corners the arrow can sit in, for both arrows: the same as every mark's.
local CORNERS = ItemButtons.CORNERS

-- The profile (Auto, a tab, or Bear) is picked on the module's own page (Page.lua), not here,
-- and saved for each character.
module:AddOptions(ns.Options({
    {
        key = "upgradeThreshold", name = L.UPGRADEARROWS_THRESHOLD, description = L.UPGRADEARROWS_THRESHOLD_DESC,
        min = 0, max = 25, step = 1, format = "%d%%",
    },
    {
        key = "upgradeHigher", name = L.UPGRADEARROWS_HIGHER, description = L.UPGRADEARROWS_HIGHER_DESC,
        slider = "upgradeAhead",
    },
    {
        key = "upgradeAhead", name = L.UPGRADEARROWS_AHEAD, description = L.UPGRADEARROWS_AHEAD_DESC,
        requires = "upgradeHigher",
        min = 1, max = 20, step = 1, format = L.UPGRADEARROWS_AHEAD_FORMAT,
    },
    {
        key = "upgradeLater", name = L.UPGRADEARROWS_LATER, description = L.UPGRADEARROWS_LATER_DESC,
        requires = "upgradeHigher", added = "1.1.0",
        choices = {
            { "gray", L.UPGRADEARROWS_LATER_GRAY },
            { "same", L.UPGRADEARROWS_LATER_SAME },
        },
    },
    {
        key = "upgradeArmorType", name = L.UPGRADEARROWS_ARMOR, description = L.UPGRADEARROWS_ARMOR_DESC,
        added = "2.0.0",
    },
    {
        key = "upgradeHitCap", name = L.UPGRADEARROWS_HITCAP, description = L.UPGRADEARROWS_HITCAP_DESC,
        added = "2.0.0", available = ns.HitCap.CanRead, needs = L.SETTINGS_NEEDS_CLIENT,
    },
    -- Greyed out but for a tank's own weights: Forever Leveling BiS's have a slider of their own.
    ns.Frames.ScaleOption("upgradeTankDamage", {
        name = L.UPGRADEARROWS_TANKDAMAGE, description = L.UPGRADEARROWS_TANKDAMAGE_DESC, added = "2.0.0",
        available = function()
            return internal.TankWeights()
        end,
        needs = L.UPGRADEARROWS_TANKDAMAGE_NEEDS,
    }),
    {
        key = "upgradeTools", name = L.UPGRADEARROWS_TOOLS, description = L.UPGRADEARROWS_TOOLS_DESC,
    },
    -- What the tooltip says about an upgrade.
    {
        key = "upgradeTooltip", name = L.UPGRADEARROWS_TOOLTIP, description = L.UPGRADEARROWS_TOOLTIP_DESC,
        section = L.SECTION_TOOLTIPS,
        choices = {
            { "name", L.UPGRADEARROWS_TOOLTIP_NAME },
            { "line", L.UPGRADEARROWS_TOOLTIP_LINE },
            { "off", L.UPGRADEARROWS_TOOLTIP_OFF },
        },
    },
    {
        key = "upgradeScores", name = L.UPGRADEARROWS_SCORES, description = L.UPGRADEARROWS_SCORES_DESC,
        section = L.SECTION_TOOLTIPS,
    },
    -- Its own Arrow section. The oldest mark, so every other mark's Corner says when it shares
    -- this one's (or the downgrade arrow's) corner. The arrow art needs 12 pixels; 18 by default,
    -- not 20, since 1.2.0.
    ItemButtons.MarkOptions(module, {
        prefix = PREFIX, section = ARROW,
        corner = { description = L.UPGRADEARROWS_CORNER_DESC },
        size = { name = L.UPGRADEARROWS_SIZE, min = 12, changed = "1.2.0" },
        mark = { marks = { gear = true, known = true }, text = L.ICONMARK_CONFLICT_ARROW },
    }),
    -- The downgrade arrow is a second mark of the same section, its corner nested under it.
    {
        key = "upgradeDowngrades", name = L.UPGRADEARROWS_DOWNGRADES,
        description = L.UPGRADEARROWS_DOWNGRADES_DESC, section = ARROW,
    },
    {
        key = "upgradeDownCorner", name = L.UPGRADEARROWS_DOWNCORNER,
        description = L.UPGRADEARROWS_DOWNCORNER_DESC, section = ARROW, choices = CORNERS,
        requires = "upgradeDowngrades",
        conflicts = ItemButtons.MarkCorner(module, {
            key = "upgradeDownCorner", prefix = PREFIX, marks = { gear = true, known = true },
            text = L.ICONMARK_CONFLICT_DOWN,
            shows = function(db) return db.upgradeDowngrades and db.upgradeDownCorner ~= db.upgradeCorner end,
        }),
    },
    {
        key = "upgradePercent", name = L.UPGRADEARROWS_PERCENT_ICON,
        description = L.UPGRADEARROWS_PERCENT_ICON_DESC, section = ARROW,
    },
    ns.Fonts.TextOptions(PREFIX, { section = ARROW, requires = "upgradePercent", added = "2.0.0" }),
    ItemButtons.PlaceOption("bags", { description = L.UPGRADEARROWS_BAGS_DESC }, PREFIX),
    {
        key = "upgradeReagentBag", name = L.UPGRADEARROWS_REAGENT_BAG,
        description = L.UPGRADEARROWS_REAGENT_BAG_DESC, section = L.ICONMARK_SECTION_SHOW,
        requires = "upgradeBags",
    },
    ItemButtons.PlaceOption("bank", { description = L.UPGRADEARROWS_BANK_DESC }, PREFIX),
    ItemButtons.PlaceOption("merchant", { description = L.UPGRADEARROWS_MERCHANT_DESC }, PREFIX),
    ItemButtons.PlaceOption("auction", { description = L.UPGRADEARROWS_AUCTION_DESC }, PREFIX),
    ItemButtons.PlaceOption("loot", { description = L.UPGRADEARROWS_LOOT_DESC }, PREFIX),
    ItemButtons.PlaceOption("quests", { description = L.UPGRADEARROWS_QUESTS_DESC }, PREFIX),
}))

local profile -- from internal.Profile (Weights.lua), with `guess` added

-- Gray rows in Settings: that the arrows are an estimate, and whose weights judge gear while
-- Compatible Addons' Forever Leveling BiS is on. Another addon's arrows on the same items (the
-- UpgradeArrow addon, Forever Leveling BiS's own) are Data/Overlaps.lua's.
module.notice = {
    { text = L.UPGRADEARROWS_NOTICE, description = L.UPGRADEARROWS_NOTICE_DESC },
    {
        text = L.UPGRADEARROWS_LEVELINGBIS,
        description = L.UPGRADEARROWS_LEVELINGBIS_DESC,
        shown = function()
            return profile ~= nil and profile.levelingBiS == true
        end,
    },
}

local ATLAS = "bags-greenarrow" -- the arrow Blizzard's bag buttons keep hidden
-- A red arrow pointing down for a downgrade in text, where the green arrow can't be turned over
-- or tinted: Blizzard's old streaming indicator, a plain red arrow down, when the client still
-- has the file (probe: GetFileIDFromPath is Mainline's), else the main menu button's download
-- indicator atlas (Blizzard_MicroMenu, MainMenuBarMicroButtons.lua).
local DOWN_FILE = "Interface\\Buttons\\UI-MicroStream-Red"
local DOWN_ATLAS = "UI-HUD-MicroMenu-StreamDLRed-Up"
local TEXT_ARROW = 14 -- the arrows' size in a tooltip's name line, about the name's height
local GREEN = { 0.1, 1, 0.1 } -- Blizzard's green font color
local RED = { 1, 0.125, 0.125 } -- Blizzard's red font color, for downgrades
local GRAY = { 0.5, 0.5, 0.5 } -- Blizzard's gray font color, for gear you can't wear yet
local PI = math.pi

-- The profile ---------------------------------------------------------------------------------

---The character's class token, or "?" while the client doesn't say.
---@return string
function internal.PlayerClass()
    local _, class = UnitClass("player")
    return ns.IsText(class, true) and class or "?"
end

---The profile a class judges gear by for a Profile choice ("auto", "1" to "3", or "bear"), and
---whether it's a guess: Auto takes the tab with the most points, and the first tab while
---there's no talent data or no points spent. Bear is for a Druid only.
---@param class string
---@param choice string
---@return table profile from internal.Profile
---@return boolean guess
function internal.ResolveProfile(class, choice)
    if choice == "bear" and class == "DRUID" then
        return internal.Profile(class, 1, true), false
    elseif tonumber(choice) then
        return internal.Profile(class, tonumber(choice)), false
    end
    local best = Talents.Dominant()
    if best and best.spent > 0 then
        return internal.Profile(class, best.index), false
    end
    return internal.Profile(class, 1), true
end

-- What a class's tree choice is kept under: the class for the first talent set, as every release
-- kept it, and "CLASS:2" for the second.
local function treeKey(class)
    local group = Talents.Group()
    return group > 1 and class .. ":" .. group or class
end

---The character's tree choice for the talent set in use: "auto", "1" to "3", or "bear" (a
---Druid's only).
---@return string
function internal.ProfileChoice()
    local class = internal.PlayerClass()
    local choice = module.db.trees[treeKey(class)]
    return fitsClass(class, choice) and choice or "auto"
end

---A talent tab's name: the live one for the character's own class, else ours.
---@param class string
---@param index number 1 to 3
---@return string
function internal.TreeName(class, index)
    if class == internal.PlayerClass() then
        local tabs = Talents.Tabs()
        local tab = tabs and tabs[index]
        if tab and tab.name ~= "" then
            return tab.name
        end
    end
    return internal.TabName(class, index)
end

---The tree choices for a class, each `{ value, name }` (and `index` or `bear`): Auto (the
---character's own class only), each talent tab, and Bear for a Druid. For the weights page's
---Tree dropdown and the Minimap Button's Stat Weights submenu.
---@param class string
---@return table[]
function internal.TreeChoices(class)
    local list = {}
    if class == internal.PlayerClass() then
        list[#list + 1] = { value = "auto", name = L.UPGRADEARROWS_PROFILE_AUTO }
    end
    for i = 1, 3 do
        list[#list + 1] = { value = tostring(i), index = i, name = internal.TreeName(class, i) }
    end
    if class == "DRUID" then
        list[#list + 1] = { value = "bear", bear = true, name = L.UPGRADEARROWS_PROFILE_BEAR }
    end
    return list
end

-- Reads the profile the tree choice and the talents give. Guessed (the first tab) while
-- there's no talent data or no points spent, so it's read again when talents change. While
-- Compatible Addons' Forever Leveling BiS is on and that addon answers, its weights for the
-- player's spec judge gear in place of the profile's own (`levelingBiS`), so both addons' arrows
-- agree; the weights page still shows and saves the player's own.
local function updateProfile()
    local wasTank = internal.TankWeights()
    local guess
    profile, guess = internal.ResolveProfile(internal.PlayerClass(), internal.ProfileChoice())
    profile.guess = guess
    local theirs = ns.LevelingBiS.Weights()
    if theirs then
        profile.weights, profile.levelingBiS = theirs, true
    end
    -- Tank Damage's row shows only with a tank's own weights.
    if internal.TankWeights() ~= wasTank and ns.RefreshSetting then
        ns.RefreshSetting(module.name)
    end
end

---The profile in use, as internal.Profile gives it with `guess` added, for the weights page.
---@return table?
function internal.CurrentProfile()
    return profile
end

---Whether a tank's own weights judge gear (Protection, or a Druid's Bear profile), not Forever
---Leveling BiS's, for Tank Damage's row. Worked out from the tree choice while the part is off.
---@return boolean
function internal.TankWeights()
    local current = profile
    if not current then
        if ns.LevelingBiS.Weights() then
            return false
        end
        current = internal.ResolveProfile(internal.PlayerClass(), internal.ProfileChoice())
    end
    return internal.TANK[current.template] == true and not current.levelingBiS
end

-- Scores ----------------------------------------------------------------------------------------

-- link -> compute's result ({ upgrade, downgrade, percent, score, rival, later, partner, hand }),
-- or false for an item that's no upgrade candidate
local results = {}
local waiting = {} -- itemID -> true while the game has no data for it yet

-- The scoring's own row on the Profiler page.
local Profiler = ns.Profiler
local PART_SCORE = Profiler.Part(module, L.UPGRADEARROWS_PART_SCORE)

-- Hand items, whose score can depend on what's in the bags (a partner for the other hand).
local HAND_SLOTS = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true,
    INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }

local function scoreOf(info)
    return ItemStats.Score(ItemStats.Slotted(info.stats, info.slot), profile.weights)
end

-- The heaviest armor type the character can wear (Equipment.HeaviestArmor), read at enable and
-- again when their spells change, for Only My Armor Type.
local heaviestArmor

-- Hit Cap: which hit the character's scores cap ({ key, cap, hit, weight }), or nil while the
-- option is off, the weights don't price that hit, or the hit has never been read. The hit is read
-- each time scores are worked out, and the last one read stands in while it's secret (in combat).
local lastHit = {} -- kind -> the hit last read
local function hitContext()
    if not module.db.upgradeHitCap then
        return nil
    end
    local class = internal.PlayerClass()
    -- How the profile fights, not the form a Druid is in now: Bear or Feral (tab 2) in melee.
    local style = ns.Units.WeaponStyle(class, nil)
    if class == "DRUID" then
        style = (profile.bear or profile.index == 2) and "melee" or nil
    end
    local caps = ns.HitCap.Caps(class).boss
    local kinds = ns.HitCap.Kinds(class, style, profile.index, ns.IsTrue(IsDualWielding()))
    local kind = ns.HitCap.ScoreKind(kinds, caps)
    local key = kind and ns.HitCap.STAT[kind]
    local weight = key and profile.weights[key]
    if not (weight and weight > 0) then
        return nil
    end
    local hit = ns.HitCap.Hit(kind)
    if hit then
        lastHit[kind] = hit
    end
    hit = hit or lastHit[kind]
    return hit and { key = key, cap = caps[kind], hit = hit, weight = weight } or nil
end

-- What an item is worth against what it would replace, or nil while an item involved isn't
-- cached (noted in `waiting`). False for something that can't be an upgrade: not gear, can't be
-- used, worn already, or (Only My Armor Type) armor lighter than the character's heaviest. Such
-- armor is left out everywhere the arrows go, the tooltip and the quest rewards too.
local function compute(link)
    local info, itemID = ItemStats.Get(link)
    if not info then
        if itemID then
            waiting[itemID] = true
        end
        return nil
    end
    local ahead = module.db.upgradeHigher and module.db.upgradeAhead or 0
    if not Equipment.Slots(info.slot) or not Equipment.CanUse(link, info.minLevel, ahead)
        or module.db.upgradeTools and ns.Professions.IsTool(info.id, info.classID, info.subclassID)
        or module.db.upgradeArmorType
            and Equipment.IsLighterArmor(info.slot, info.classID, info.subclassID, heaviestArmor)
        or Equipment.IsWorn(link) then
        return false
    end
    local score = scoreOf(info)
    -- How the weights fight decides which hand a hand item may take: a Protection Warrior's
    -- one-hander is the main hand's, never the shield's.
    local alternatives, partners = Equipment.Rivals(link, info.slot, Equipment.HandStyle(profile.weights))
    if #alternatives == 0 then
        return false -- nothing it may replace: a two-hander for weapon and shield
    end
    -- Against a worn two-hander, a one-hander or an off hand is judged with the best hand item in
    -- your bags for the other hand, as the client's own comparison pairs them.
    local partner, partnerScore
    for _, partnerLink in ipairs(partners or {}) do
        local partnerInfo, partnerID = ItemStats.Get(partnerLink)
        if not partnerInfo then
            if partnerID then
                waiting[partnerID] = true
            end
            return nil
        end
        local value = scoreOf(partnerInfo)
        if not partnerScore or value > partnerScore then
            partner, partnerScore = partnerLink, value
        end
    end
    score = score + (partnerScore or 0)
    -- Hit Cap: the hit the item brings, with its partner's, counts only as far as the cap leaves
    -- room above the hit worn without what it replaces; the same for what it replaces.
    local hit = hitContext()
    local itemHit = 0
    if hit then
        itemHit = info.stats[hit.key] or 0
        if partner then
            itemHit = itemHit + (ItemStats.Get(partner).stats[hit.key] or 0)
        end
    end
    -- An empty alternative is an empty slot it would fill (the second ring, a free off hand):
    -- anything usable beats it, even an item whose stats no weight prices. Of several, the one
    -- it gains most against: the weaker ring, or with Hit Cap the one whose hit counts least.
    local full = score
    local rival, empty = nil, false
    for _, alternative in ipairs(alternatives) do
        empty = empty or #alternative == 0
        local sum, wornHit = 0, 0
        for _, wornLink in ipairs(alternative) do
            local wornInfo, wornID = ItemStats.Get(wornLink)
            if not wornInfo then
                if wornID then
                    waiting[wornID] = true
                end
                return nil
            end
            sum = sum + scoreOf(wornInfo)
            wornHit = wornHit + (hit and wornInfo.stats[hit.key] or 0)
        end
        local mine = full
        if hit then
            local base = hit.hit - wornHit
            mine = full - ns.HitCap.Excess(itemHit, base, hit.cap, hit.weight)
            sum = sum - ns.HitCap.Excess(wornHit, base, hit.cap, hit.weight)
        end
        if not rival or mine - sum > score - rival then
            score, rival = mine, sum
        end
    end
    rival = rival or 0
    local threshold = module.db.upgradeThreshold
    local upgrade, percent = ItemStats.Compare(score, rival, threshold, empty)
    -- A downgrade is worse by more than the threshold too; nothing is a downgrade against an
    -- empty slot.
    local downgrade = not upgrade and percent ~= nil and percent < -threshold
    -- The level it's usable at, for gear judged ahead (Higher Level Gear) that the character
    -- can't wear yet. Scores are forgotten at a level-up, so this never goes stale.
    local level = UnitLevel("player")
    local later = ns.IsNumber(level) and info.minLevel > level and info.minLevel or nil
    return { upgrade = upgrade, downgrade = downgrade, percent = percent, score = score, rival = rival,
        later = later, partner = partner, hand = HAND_SLOTS[info.slot] }
end

-- Whether a result is gear for later that gets the gray arrow (Gear for Later).
local function grayed(result)
    return type(result) == "table" and result.upgrade and result.later and module.db.upgradeLater == "gray"
end

-- An item's result, kept per link until something it depends on changes.
local function evaluate(link)
    if not (link and profile) then
        return nil
    end
    local result = results[link]
    if result == nil then
        result = Profiler.Call(PART_SCORE, compute, link)
        if result ~= nil then
            results[link] = result
        end
    end
    return result
end

-- An item's result when it gets a mark: an upgrade, or a downgrade while Show Downgrades is on.
-- Else false.
local function markOf(link)
    local result = link and evaluate(link)
    if result and (result.upgrade or (result.downgrade and module.db.upgradeDowngrades)) then
        return result
    end
    return false
end

local function forgetScores()
    wipe(results)
    ns.Providers.Changed("upgrades") -- other addons' scores are out of date too
end

-- What the public API (API.lua) reads while the module is on: copies, never `results` itself.
local provider = {
    -- An item link's result: { upgrade, downgrade, percent, score, rival }, false for an item
    -- that can't be an upgrade, or nil while the game hasn't cached it.
    Evaluate = function(link)
        local result = evaluate(link)
        if not result then
            return result
        end
        return { upgrade = result.upgrade, downgrade = result.downgrade, percent = result.percent,
            score = result.score, rival = result.rival }
    end,
    -- An item link's score by the weights in use, upgrade candidate or not.
    Score = function(link)
        local info = profile and ItemStats.Get(link)
        return info and scoreOf(info) or nil
    end,
    -- The profile in use: its key ("MAGE:3"), class, talent tab, whether it's a guess, and weights.
    Profile = function()
        if not profile then
            return nil
        end
        local weights = {}
        for stat, weight in pairs(profile.weights) do
            weights[stat] = weight
        end
        return { key = profile.key, class = profile.class, tab = not profile.bear and profile.index or nil,
            bear = profile.bear and true or false, guess = profile.guess and true or false, weights = weights }
    end,
    -- The character's tree choice, for a menu of ours (the Minimap Button's Stat Weights): every
    -- choice as `{ value, name }`, the one picked, and picking one as the weights page does.
    Trees = function()
        return internal.TreeChoices(internal.PlayerClass())
    end,
    Tree = function()
        return internal.ProfileChoice()
    end,
    SetTree = function(value)
        internal.SetProfile(value)
        if internal.ProfileChanged then
            internal.ProfileChanged() -- the weights page, while it's open
        end
    end,
}

-- Arrows ----------------------------------------------------------------------------------------

-- A mark on an icon: our own arrow texture in Blizzard's atlas, and the percentage under it in
-- the outlined number font stack counts use. Shown and hidden together (ItemButtons.Overlays
-- only needs Show and Hide); placed each time it shows, since the Arrow options can change.
local function makeMark(icon)
    local frame = icon.CreateTexture and icon or icon:GetParent()
    local arrow = frame:CreateTexture(nil, "OVERLAY", nil, 2)
    arrow:SetAtlas(ATLAS)
    local text = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    text:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
    local mark = { icon = icon, arrow = arrow, text = text }
    function mark:Show()
        arrow:Show()
    end
    function mark:Hide()
        arrow:Hide()
        text:Hide()
    end
    return mark
end

-- On item icons the mark sits on the icon itself; on a quest reward button on its icon region.
local arrows = ItemButtons.Overlays(makeMark)
local rewardArrows = ItemButtons.Overlays(function(button)
    return makeMark(ItemButtons.RewardIcon(button))
end)

local hasArt, hasDownArt, hasDownFile -- whether this client has the art (checked at enable)

-- Where the percentage goes for each corner the arrow can sit in: toward the icon's middle, so
-- under an arrow at the top and over one at the bottom. The last two values are also the way
-- "in" from that corner, for the Padding option.
local TEXT_ANCHORS = {
    TOPRIGHT = { "TOPRIGHT", "BOTTOMRIGHT", -1, 1 },
    TOPLEFT = { "TOPLEFT", "BOTTOMLEFT", 1, 1 },
    BOTTOMRIGHT = { "BOTTOMRIGHT", "TOPRIGHT", -1, -1 },
    BOTTOMLEFT = { "BOTTOMLEFT", "TOPLEFT", 1, -1 },
}

-- Shows the mark for an upgrade's or a downgrade's `result` on an icon (or clears it), at Arrow
-- Size in the corner the Arrow options pick, with the percentage beside it when there is one.
local function setArrow(set, key, result)
    local mark = set:Set(key, hasArt and result)
    if not mark then
        return
    end
    -- Arrow Size is a bag icon's; other icons get it in proportion.
    local size = ItemButtons.MarkSize(mark.icon, module.db.upgradeSize)
    -- A downgrade's arrow is the same art turned over and made red (desaturated first, since a
    -- tint multiplies the green), in its own corner. Gear for later gets it desaturated, gray.
    local down = type(result) == "table" and not result.upgrade
    local gray = grayed(result)
    local color = down and RED or gray and GRAY or GREEN
    local corner = down and module.db.upgradeDownCorner or module.db.upgradeCorner
    corner = TEXT_ANCHORS[corner] and corner or "TOPRIGHT"
    local arrow, text = mark.arrow, mark.text
    local anchor = TEXT_ANCHORS[corner]
    local padding = module.db.upgradePadding or 0
    -- In from the corner: right and down from the top left, left and up from the bottom right.
    arrow:ClearAllPoints()
    arrow:SetPoint(corner, mark.icon, corner, anchor[3] * padding, -anchor[4] * padding)
    arrow:SetSize(size, size)
    arrow:SetDesaturated(down or gray and true or false)
    arrow:SetRotation(down and PI or 0)
    if down then
        arrow:SetVertexColor(color[1], color[2], color[3])
    else
        arrow:SetVertexColor(1, 1, 1)
    end
    text:SetTextColor(color[1], color[2], color[3])
    local percent = module.db.upgradePercent and type(result) == "table" and result.percent
    if percent then
        ns.Fonts.Apply(text, nil, nil, module.db.upgradeOutline, module.db.upgradeSmooth)
        text:SetText(format(L.UPGRADEARROWS_PERCENT, percent))
        text:ClearAllPoints()
        text:SetPoint(anchor[1], arrow, anchor[2], anchor[3], anchor[4])
        text:Show()
    else
        text:Hide()
    end
end

local function clearArrows()
    arrows:HideAll()
    rewardArrows:HideAll()
end

-- Bags, bank, merchants, the auction house, loot, and loot rolls -----------------------------------

-- The reagent bag, which holds profession tools too.
local REAGENT_BAG = ns.Bags.REAGENT

-- An auction row's link has its random suffix ("of the Bear"), whose stats are most of what such
-- an item gives: judged without it, an upgrade showed as a downgrade.
local SAMPLE_UPGRADE = { upgrade = true, percent = 12 }
local SAMPLE_DOWNGRADE = { downgrade = true, percent = -8 }

local walk = ItemButtons.Walk(module, function(icon, link, place, bag)
    if place == "preview" then
        -- A sample item (Lib/Previews.lua) says whether it's an upgrade or a downgrade; nothing
        -- is scored. A downgrade is marked only while Show Downgrades is, as markOf has it.
        local result = false
        if link and bag.upgrade then
            result = SAMPLE_UPGRADE
        elseif link and bag.downgrade and module.db.upgradeDowngrades then
            result = SAMPLE_DOWNGRADE
        end
        setArrow(arrows, icon, result)
        return
    end
    if place == "bags" and bag == REAGENT_BAG and module.db.upgradeReagentBag then
        link = false
    end
    setArrow(arrows, icon, link and markOf(link))
end, { prefix = PREFIX })
module.preview = walk:Preview()

-- Quest rewards ---------------------------------------------------------------------------------

local rewardsWaiting -- the rewards frame whose items weren't cached, until GET_ITEM_INFO_RECEIVED

-- Marks the choice that's the biggest upgrade (an empty slot beats any percentage); choices
-- that tie are all marked.
local function updateRewards(rewardsFrame)
    local best, bestValue, uncached = {}, nil, false
    local on = module.db.upgradeQuests
    local walked = ItemButtons.EachRewardChoice(rewardsFrame, function(button, _, link)
        if not on then
            return
        end
        local result = ns.IsText(link, true) and evaluate(link)
        if result == nil and link then
            uncached = true
        elseif result and result.upgrade then
            local value = result.percent or huge
            if not bestValue or value > bestValue then
                best, bestValue = { { button, result } }, value
            elseif value == bestValue then
                best[#best + 1] = { button, result }
            end
        end
    end, rewardArrows)
    if not walked then
        return
    end
    rewardsWaiting = uncached and rewardsFrame or nil -- looked at again once its items load
    for _, entry in ipairs(best) do
        setArrow(rewardArrows, entry[1], entry[2])
    end
end

local function onQuestDisplay()
    local info = _G.QuestInfoFrame
    updateRewards(info and info.rewardsFrame)
end

-- Tooltips --------------------------------------------------------------------------------------

-- A score as text: two decimals, without trailing zeros (4.6, 4.17, 5), since low level gear
-- scores in single digits and rounding hid the difference.
local function scoreText(number)
    return ns.Text.Decimal(number, 2)
end

-- A percentage for a tooltip: signed, two decimals, without trailing zeros (+12%, -9.35%).
local function percentText(percent)
    local text = scoreText(percent)
    if percent > 0 and text ~= "0" then
        text = "+" .. text
    end
    return format(L.UPGRADEARROWS_PERCENT_TOOLTIP, text)
end

-- The link of a worn item a tooltip shows (the character sheet's, or the Equipped one), or nil.
local function wornLink(data)
    local guid = ns.IsText(data.guid, true) and data.guid
    if guid and Equipment.IsWornGUID(guid) and C_Item.GetItemLinkByGUID then
        local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
        return ok and ns.IsText(link, true) and link or nil
    end
    local link = ns.IsText(data.hyperlink, true) and data.hyperlink
    return link and Equipment.IsWorn(link) and link or nil
end

-- The item a tooltip shows, by its full link (suffix and enchant included): the data's link, or
-- the one its GUID names (the character sheet's tooltips carry a GUID), or else the bare item.
-- Nil for an item that's worn, which is no upgrade over itself and no downgrade either.
local function tooltipLink(data)
    local guid = ns.IsText(data.guid, true) and data.guid
    if guid and Equipment.IsWornGUID(guid) then
        return nil
    end
    if ns.IsText(data.hyperlink, true) then
        return data.hyperlink
    end
    if guid and C_Item.GetItemLinkByGUID then
        local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
        if ok and ns.IsText(link, true) then
            return link
        end
    end
    local id = ItemTooltip.ItemID(data)
    return id and ("item:" .. id) or nil
end

-- The arrow (when the client has the art) and the percentage, for a tooltip, and the color they
-- go in.
local function upgradeText(result)
    if not result.upgrade then
        local arrow = ""
        if hasDownFile then
            arrow = format("|T%s:%d:%d|t ", DOWN_FILE, TEXT_ARROW, TEXT_ARROW)
        elseif hasDownArt then
            arrow = format("|A:%s:%d:%d|a ", DOWN_ATLAS, TEXT_ARROW, TEXT_ARROW)
        end
        return arrow .. percentText(result.percent), RED
    end
    -- Gear for later keeps the arrow (atlas markup can tint but not desaturate it) with its
    -- percentage in gray.
    local text = hasArt and format("|A:%s:%d:%d|a", ATLAS, TEXT_ARROW, TEXT_ARROW) or ""
    if result.percent then
        text = text .. " " .. percentText(result.percent)
    elseif text == "" then
        text = L.UPGRADEARROWS_EMPTY_SLOT
    end
    return text, grayed(result) and GRAY or GREEN
end

-- Draws the name line again with the arrow and the percentage at its right, in the mark's color
-- (green, red for a downgrade, gray for later), and returns true so Blizzard's is skipped. The
-- name keeps its quality color.
local function onNameLine(tooltip, data, lineData)
    if not (module.enabled and module.db.upgradeTooltip == "name" and profile) then
        return
    end
    local lines = ns.IsReadable(data.lines) and data.lines
    if not (type(lines) == "table" and lines[1] == lineData) then
        return
    end
    local name = lineData.leftText
    if not ns.IsText(name, true) then
        return
    end
    local result = markOf(tooltipLink(data))
    if not result then
        return
    end
    local right, tint = upgradeText(result)
    local r, g, b = 1, 1, 1
    local color = lineData.leftColor
    if ns.IsReadable(color) and type(color) == "table" and color.GetRGB then
        r, g, b = color:GetRGB()
    end
    tooltip:AddDoubleLine(name, right, r, g, b, tint[1], tint[2], tint[3])
    return true
end

-- The Upgrade line (when the arrow goes on a line of its own), the level an upgrade for later is
-- usable at, and the Score line, among our other lines about the item.
local function onTooltip(tooltip, data)
    local ownLine, shown = module.db.upgradeTooltip == "line", module.db.upgradeTooltip ~= "off"
    if not (module.enabled and profile and (shown or module.db.upgradeScores)) then
        return
    end
    -- What you wear is no upgrade candidate, but its score is what others are measured by.
    local worn = module.db.upgradeScores and wornLink(data)
    if worn then
        local info = ItemStats.Get(worn)
        if info then
            -- With Hit Cap, its hit as the comparisons count it: on top of the rest of your hit.
            local score, hit = scoreOf(info), hitContext()
            if hit then
                local own = info.stats[hit.key] or 0
                score = score - ns.HitCap.Excess(own, hit.hit - own, hit.cap, hit.weight)
            end
            ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_SCORE_LINE,
                format(L.UPGRADEARROWS_SCORE_WORN, scoreText(score)), "right", "gray")
        end
        return
    end
    local result = evaluate(tooltipLink(data))
    if not result then
        return
    end
    if ownLine and (result.upgrade or (result.downgrade and module.db.upgradeDowngrades)) then
        local text, tint = upgradeText(result)
        ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_LINE, text, "right", tint)
    end
    -- The bag item it was judged with, by name, among the score's details: Show Scores only.
    local partnerName = result.partner and result.partner:match("%[(.-)%]")
    if partnerName and module.db.upgradeScores then
        ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_PAIRED_LINE, partnerName, "right", "gray")
    end
    if shown and result.upgrade and result.later then
        ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_LATER_LINE, format(L.UPGRADEARROWS_LATER_LEVEL, result.later),
            "right", "gray")
    end
    if not module.db.upgradeScores then
        return
    end
    local text
    if result.rival > 0 then
        text = format(L.UPGRADEARROWS_SCORE_VALUE, scoreText(result.score), scoreText(result.rival))
    else
        text = format(L.UPGRADEARROWS_SCORE_NONE, scoreText(result.score))
    end
    ItemTooltip.AddInfo(tooltip, L.UPGRADEARROWS_SCORE_LINE, text, "right", "gray")
end

-- Module ----------------------------------------------------------------------------------------

local function refresh()
    walk:Refresh()
    local info = _G.QuestInfoFrame
    if info and info.rewardsFrame and info.rewardsFrame:IsVisible() then
        updateRewards(info.rewardsFrame)
    end
end

local refreshSoon = ns.Frames.Coalesce(refresh, 0.5, module)
ns.Fonts.Follow(module, refreshSoon)

-- Item data arrives a little after a window opens; look again once it has, for items we
-- couldn't answer for yet. This fires for every item the game loads.
local function onItemInfo(_, itemID)
    if itemID and waiting[itemID] then
        waiting[itemID] = nil
        refreshSoon()
    elseif rewardsWaiting and rewardsWaiting:IsVisible() then
        refreshSoon()
    end
end

-- What you wear decides every rival, so every score is forgotten.
local function onGearChanged()
    forgetScores()
    refreshSoon()
end

-- While a two-hander is worn, a hand item is judged with a partner from the bags, so the bags
-- changing can change its score: those are forgotten (only those).
local function onBagsChanged()
    if Equipment.WornType(16) ~= "INVTYPE_2HWEAPON" then
        return
    end
    local any = false
    for link, result in pairs(results) do
        if type(result) == "table" and result.hand then
            results[link] = nil
            any = true
        end
    end
    if any then
        ns.Providers.Changed("upgrades")
        refreshSoon()
    end
end

-- A level-up changes what a point of Strength, Agility, and Intellect gives (Weights.lua takes
-- them from the client when it builds the profile), which gear is usable, and which is for
-- later, so the profile is built again and every score forgotten. A moment after the event,
-- since the client may still give the old level's rates during it.
local onLevelUp = ns.Frames.Coalesce(function()
    internal.WeightsChanged()
end, 1, module)

-- Training only makes gear usable that wasn't: only the "can't be an upgrade" answers can
-- change; a score against what you wear stays right.
local function onPlayerChanged()
    for link, result in pairs(results) do
        if result == false then
            results[link] = nil
        end
    end
    ns.Providers.Changed("upgrades")
    refreshSoon()
end

-- Learning an armor proficiency (Plate Mail or Mail at 40) changes which armor is too light, for
-- items that were candidates as much as for those that weren't, so every score goes.
local function onSpellsChanged()
    local heaviest = Equipment.HeaviestArmor()
    if heaviest == heaviestArmor then
        return
    end
    heaviestArmor = heaviest
    if module.db.upgradeArmorType then
        forgetScores()
        refreshSoon()
    end
end

-- Talents may change the profile; when they do, every score goes with it, and the weights page
-- shows the new one if it's open.
local function readTalents()
    local before = profile and profile.key
    updateProfile()
    if profile.key ~= before or profile.guess then
        forgetScores()
    end
    if profile.key ~= before and internal.ProfileChanged then
        internal.ProfileChanged()
    end
    refreshSoon()
end

-- Read again a moment after the event: switching between the primary and secondary
-- specialization left Auto on the old one's tree until it was picked again (xh43k, 2026-12-03),
-- as if the points still read as the old spec's while the event fires. Unverified in game.
local readTalentsLater = ns.Frames.Coalesce(readTalents, 1, module)

local function onTalentsChanged()
    readTalents()
    readTalentsLater()
end

function module:OnEnable()
    hasArt = ns.Frames.HasAtlas(ATLAS)
    hasDownArt = ns.Frames.HasAtlas(DOWN_ATLAS)
    local getFileID = _G.GetFileIDFromPath
    local ok, fileID = pcall(function()
        return getFileID and getFileID(DOWN_FILE)
    end)
    hasDownFile = ok and ns.IsNumber(fileID) and fileID > 0
    heaviestArmor = Equipment.HeaviestArmor()
    updateProfile()
    walk:Hook()
    self:Hook("QuestInfo_Display", onQuestDisplay)
    ItemTooltip.ReplaceLine(onNameLine, self)
    ItemTooltip.OnInfo(onTooltip, self)
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
    self:On("PLAYER_EQUIPMENT_CHANGED", onGearChanged)
    self:On("BAG_UPDATE_DELAYED", onBagsChanged)
    self:On("PLAYER_LEVEL_UP", onLevelUp)
    self:On("SKILL_LINES_CHANGED", onPlayerChanged)
    self:On("SPELLS_CHANGED", onSpellsChanged)
    self:On("PLAYER_ENTERING_WORLD", onTalentsChanged)
    for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE",
        "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED" }) do
        if ns.HasEvent(event) then
            self:On(event, onTalentsChanged)
        end
    end
    ns.Providers.Set("upgrades", provider)
    refresh()
end

function module:OnDisable()
    ns.Providers.Set("upgrades", nil)
    walk:Stop()
    forgetScores()
    wipe(waiting)
    rewardsWaiting = nil
    clearArrows()
end

function module:OnOptionChanged(key)
    if not self.enabled then
        return
    end
    -- The profile isn't an option: it changes through internal.SetProfile. Gear for Later only
    -- changes how a mark looks.
    if key == "upgradeThreshold" or key == "upgradeHigher" or key == "upgradeAhead" or key == "upgradeTools"
        or key == "upgradeArmorType" or key == "upgradeHitCap" then
        forgetScores()
    elseif key == "upgradeTankDamage" then
        -- A tank's default weights change: the profile is built again, and the weights page shows
        -- them if it's open.
        internal.WeightsChanged()
        if internal.ProfileChanged then
            internal.ProfileChanged()
        end
    end
    refreshSoon()
end

-- Compatible Addons' Forever Leveling BiS turned on or off, or that addon's weights changed (its
-- spec, level, weapons, or the player's own weights there): judge everything again.
ns.OtherAddons.OnChanged(function(key)
    if key == "levelingBiS" then
        internal.WeightsChanged()
    end
end)
ns.LevelingBiS.OnChanged(function()
    internal.WeightsChanged()
end)

---Builds the profile again and forgets every score: after a weight, the tree choice, or the
---level changes.
function internal.WeightsChanged()
    if module.enabled then
        updateProfile()
        forgetScores()
        refreshSoon()
    end
end

---Picks the character's profile ("auto", "1" to "3", or "bear") for the talent set in use, from
---the weights page. Auto, or a choice that doesn't fit the class, saves nothing.
---@param value string
function internal.SetProfile(value)
    local class = internal.PlayerClass()
    module.db.trees[treeKey(class)] =value ~= "auto" and fitsClass(class, value) and value or nil
    internal.WeightsChanged()
end

-- The stats met on items that no weight covers, so they can be added (Lib/ItemStats.lua).
module.debugActions = {
    {
        name = L.UPGRADEARROWS_UNKNOWN,
        button = L.UPGRADEARROWS_UNKNOWN_BUTTON,
        description = L.UPGRADEARROWS_UNKNOWN_DESC,
        whileOff = true,
        debugSection = L.DEBUG_SECTION_DIAGNOSTICS,
        fn = function()
            local list = ItemStats.Unknown()
            if #list == 0 then
                ns.Print(L.UPGRADEARROWS_UNKNOWN_NONE)
            else
                ns.Print(format(L.UPGRADEARROWS_UNKNOWN_LIST, table.concat(list, ", ")))
            end
        end,
    },
}

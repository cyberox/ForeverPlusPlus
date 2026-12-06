-- Compatible Addons: everything Forever++ does with another addon the player has, a part per
-- addon, so each can be turned off when that addon changes under us and so the next addon is one
-- more part here and not a checkbox in six places. Two kinds:
--   we draw in its windows: Bag Addons (marks and click overlays on a bag addon's item buttons),
--     DungeonJournal (dungeon maps opened in it, and item marks on its loot lists), OpenMap (our
--     map icons across its stitched map), Polestar (item marks on its item tiles);
--   we read its data: Forever Leveling BiS (its stat weights, for Upgrade Arrows), QuestieDB,
--     Total RP 3.
-- Standing in for an addon that isn't installed is API Compatibility's (Modules/System/
-- APICompatibility), a module of its own: off by default, and the opposite of this one's job.
-- The parts here do nothing themselves. The code that works with each addon is in Lib/ and asks
-- `ns.OtherAddons.On(key)` (Lib/OtherAddons.lua), which reads these checkboxes; this file tells
-- it when one changed. Every part is always listed; one whose addon is missing says what it needs.
-- The parts are in the order of their names, which are the addons' own but for Bag Addons.
--
-- On by default, and it stays on in All Modules Off: the bag addons, OpenMap, DungeonJournal's
-- maps, QuestieDB, and Total RP 3 were used whenever they were there before this module, and a
-- player who turns Item Marks on expects its marks in their bag addon. What's new is off: the
-- item marks in DungeonJournal, Polestar, and Forever Leveling BiS.
local _, ns = ...

local pairs, ipairs, format = pairs, ipairs, string.format
local C_Timer = C_Timer

local L = ns.L
local OtherAddons, Store = ns.OtherAddons, ns.Store

local module = ns.NewModule("CompatibleAddons", L.COMPATIBLEADDONS_DESC, {
    enabled = true,
})
module.title = L.COMPATIBLEADDONS_TITLE
module.group = "system"
module.added = "2.0.0"
module.presets = { off = { enabled = true } }

-- The parts -------------------------------------------------------------------------------------

-- A checkbox per item mark that can show in another addon's window, under its part and an Item
-- Marks header: the mark's own name, greyed out while that part of Item Marks is off. A bag
-- addon has none: its buttons are the bags and bank, which each mark's own Show On checkboxes
-- already say.
local MARKS = {
    { "upgrade", "upgradeArrows", L.UPGRADEARROWS_TITLE },
    { "unusable", "unusableTint", L.UNUSABLEITEMSTINT_TITLE },
    { "known", "alreadyKnown", L.ALREADYKNOWN_TITLE },
    { "appearance", "appearanceIcons", L.APPEARANCEICONS_TITLE },
    { "level", "itemLevels", L.ITEMLEVELS_TITLE },
    { "bind", "bindMarks", L.BINDMARKS_TITLE },
}

local function markOn(partKey)
    local marks = ns.modules.ItemMarks
    return marks ~= nil and marks.db.enabled and ns.PartOn(marks, partKey) and true or false
end

-- `on` is the marks on by default with the part: none, or the one the place was made for.
local function markSettings(place, description, on)
    local defaults, options = {}, {}
    for _, mark in ipairs(MARKS) do
        local key = OtherAddons.MarkKey(place, mark[1])
        defaults[key] = on == mark[1]
        options[#options + 1] = {
            key = key, name = mark[3], description = description, section = L.ITEMMARKS_TITLE,
            available = function()
                return markOn(mark[2])
            end,
            needs = format(L.SETTINGS_NEEDS_MODULE, L.ITEMMARKS_TITLE),
        }
    end
    return defaults, options
end

-- Every part is always there, so a player can see what we work with before they have the addon:
-- without it the part does nothing (the Lib code checks for the addon itself) and a notice under
-- its band says what it needs.
local function newPart(key, name, description, defaults, needs, installed)
    defaults = defaults or {}
    defaults[key] = OtherAddons.DEFAULTS[key]
    local part = module:NewPart({ key = key, name = name, description = description, section = name },
        defaults)
    part.added = "2.0.0"
    part.notice = { {
        text = needs,
        shown = function()
            return not installed()
        end,
    } }
    return part
end

-- The addons' own names, the same in every language.
local function needsAddon(name)
    return format(L.SETTINGS_NEEDS_ADDON, name)
end

newPart("bagAddons", L.COMPATIBLEADDONS_BAGS_TITLE, L.COMPATIBLEADDONS_BAGS_DESC, nil,
    L.COMPATIBLEADDONS_BAGS_NEEDS, function()
        return ns.BagAddons.Installed()
    end)

do
    local defaults, options = markSettings("journal", L.ICONMARK_PLACE_JOURNAL_DESC)
    local part = newPart("journal", L.ICONMARK_PLACE_JOURNAL, L.COMPATIBLEADDONS_JOURNAL_DESC, defaults,
        needsAddon("DungeonJournal"), function()
            return ns.ItemButtons.JournalInstalled()
        end)
    part:AddOptions(options)
end

-- Upgrade Arrows judges gear by Forever Leveling BiS's weights (Lib/LevelingBiS.lua), so the two
-- addons' green arrows agree. Without Upgrade Arrows on there's nothing for them to judge.
do
    local part = newPart("levelingBiS", "Forever Leveling BiS", L.COMPATIBLEADDONS_LEVELINGBIS_DESC, nil,
        needsAddon("Forever Leveling BiS"), function()
            return ns.LevelingBiS.Installed()
        end)
    part.notice[#part.notice + 1] = {
        text = L.COMPATIBLEADDONS_LEVELINGBIS_NEEDS,
        description = L.COMPATIBLEADDONS_LEVELINGBIS_NEEDS_DESC,
        goTo = { module = "ItemMarks", key = "upgradeArrows" },
        shown = function()
            return ns.LevelingBiS.Installed() and not markOn("upgradeArrows")
        end,
    }
end

newPart("openMap", "OpenMap", L.COMPATIBLEADDONS_OPENMAP_DESC, nil, needsAddon("OpenMap"), function()
    return ns.WorldMap.OpenMap() ~= nil
end)

do
    local defaults, options = markSettings("polestar", L.ICONMARK_PLACE_POLESTAR_DESC, "upgrade")
    local part = newPart("polestar", L.ICONMARK_PLACE_POLESTAR, L.COMPATIBLEADDONS_POLESTAR_DESC, defaults,
        needsAddon("Polestar"), function()
            return ns.ItemButtons.PolestarInstalled()
        end)
    part:AddOptions(options)
end

do
    local part = newPart("questieDB", "QuestieDB", L.COMPATIBLEADDONS_QUESTIEDB_DESC, nil,
        needsAddon("QuestieDB"), function()
            return ns.QuestieDB.Installed()
        end)
    -- Its limits, for the player who wonders why a quest is missing: always there.
    part.notice[#part.notice + 1] = {
        text = L.COMPATIBLEADDONS_QUESTIEDB_WARNING, description = L.COMPATIBLEADDONS_QUESTIEDB_WARNING_DESC,
    }
    part.notice[#part.notice + 1] = {
        text = L.QUESTIEDB_PROBLEM,
        description = L.QUESTIEDB_PROBLEM_DESC,
        shown = ns.QuestieDB.Problem,
    }
    function part:Problem()
        return ns.QuestieDB.Problem()
    end
end

newPart("totalRP3", "Total RP 3", L.COMPATIBLEADDONS_TRP3_DESC, nil, needsAddon("Total RP 3"), function()
    return ns.FriendlyPlates.RoleplayInstalled()
end)

-- Moves -------------------------------------------------------------------------------------------

-- 1.10.0's World Map had the OpenMap checkbox (`openMap`, on by default), under Points of
-- Interest.
Store.Move(45, function(root)
    Store.MoveKeys(root, "WorldMap", "CompatibleAddons", { "openMap" })
end)
Store.OptionMoved("WorldMap", "openMap", "CompatibleAddons", "openMap")

-- Following the checkboxes ------------------------------------------------------------------------

local last = {} -- key -> what it read when last looked at
local queued = false

-- Every module off and on again, as a profile switch does (and with nothing swapped): what reads
-- QuestieDB draws from it as it turns on, so that's how it stops and starts.
local function restart()
    ns.ChangeProfile(function() end)
end

local quiet = false -- the next look only notes what it finds

-- What changed since the last look, told to whoever works with that addon. Quietly at login, and
-- after a profile switch or our own restart: every module has turned on again by then and read
-- it fresh.
local function look()
    queued = false
    local silent = quiet
    quiet = false
    local now, quest = OtherAddons.State(), false
    for key, on in pairs(now) do
        if last[key] ~= on then
            last[key] = on
            if not silent then
                quest = quest or key == "questieDB"
                OtherAddons.Changed(key)
            end
        end
    end
    ns.MapPins.SetSeamless(now.openMap)
    if quest then
        ns.AfterCombat(restart)
    end
end

-- On the next frame: a part hears it's turning off before the setting that says so is saved, and
-- a profile switch is over by then.
local function queue()
    if ns.switching then
        quiet = true
    end
    if queued then
        return
    end
    queued = true
    if C_Timer then
        C_Timer.After(0, look)
    else
        look()
    end
end

-- At login, once each part knows whether its addon is there (set right after this): what
-- everything reads to begin with, noted without telling anyone.
function module:OnLoad()
    OtherAddons.Ready()
    quiet = true
    queue()
end

module.OnEnable, module.OnDisable = queue, queue
for _, part in ipairs(module.parts) do
    part.OnEnable, part.OnDisable = queue, queue
end

-- A mark's checkbox under DungeonJournal or Polestar: the marks draw again.
function module:OnOptionChanged(key)
    for _, place in ipairs({ "journal", "polestar" }) do
        if key ~= place and key:sub(1, #place) == place then
            OtherAddons.Changed(place)
        end
    end
    queue()
end

-- Other addons that do the same job as one of our modules or parts, for the one notice Settings
-- shows under it while both are on (ns.OtherAddons.Overlap, Settings/Model.lua). The notice only
-- says so: nothing is turned off, changed, or asked at login, in either addon. A wrong entry is a
-- one-line fix here.
--
-- An entry:
--   addon        the other addon's folder name, as C_AddOns.IsAddOnLoaded takes it
--   title        its name as players know it, the same in every language (a TOC's title can carry
--                colors and a version: Questie's does)
--   module, part our module's name, and the part's key (none for the module itself)
--   on           optional: true while the other addon has that feature turned on, read from its
--                own saved settings or API and never written. Without it, being loaded is enough.
--                An addon that turns nothing on by default (Leatrix Plus) always has one, or every
--                player who has it would be told.
--   text, description  optional: the notice's own words, for the overlaps that had a notice of
--                their own before this list. Else the shared L.OVERLAP_NOTICE with the title.
--   quiet        true for one the part already steps aside for by itself, which gets no notice
--                (Item Levels leaves a bag addon that draws item levels its own bags).
-- Each `on` reads the other addon's globals through _G at the moment Settings asks, after login.
local _, ns = ...

local _G, type, pairs = _G, type, pairs

local L = ns.L

ns.Data = ns.Data or {}

-- Another addon's global, by name (not one of the game's, so wowlua-ls knows none of them).
local function global(name)
    return _G[name]
end

-- Leatrix Plus (1.60.40-forever, its Forever build on CurseForge, Leatrix_Plus.lua, read
-- 2026-12-06): each feature is a key of its saved table LeaPlusDB, "On" or "Off", all "Off" by
-- default but Square Minimap's and Hide Addon Buttons', which only work under Enhance Minimap
-- (MinimapModder). It loads them at login (LoadVarChk) and saves the panel's choices at logout,
-- and most of these need a reload to change, so LeaPlusDB says what's running this session.
local function leatrix(key, under)
    return function()
        local db = global("LeaPlusDB")
        return type(db) == "table" and db[key] == "On" and (under == nil or db[under] == "On")
    end
end

-- Questie (12.18.0, github.com/Questie/Questie master, read 2026-12-06): its AceAddon is the global
-- Questie (Modules/VersionCheck.lua), its options Questie.db.profile (Modules/Options/
-- QuestieOptionsDefaults.lua). `enabled` is its Enable Icons, `enableMapIcons` icons on the world
-- map, `enableAvailable` and `enableTurnins` the quests to pick up and turn in, and
-- `townsfolkConfig` the townsfolk its map menu shows (innkeepers, mailboxes, and flight masters
-- by default; Modules/QuestieMenu/QuestieMenu.lua).
local function questie()
    local addon = global("Questie")
    local db = type(addon) == "table" and type(addon.db) == "table" and addon.db.profile
    return type(db) == "table" and db.enabled and db.enableMapIcons and db or nil
end

-- Prat 3.0 (github.com/Legacy-of-Sylvanaar/prat-3-0 master, for interface 16001 among others, read
-- 2026-12-06): the global Prat, its AceAddon Prat.Addon, a module per feature that's on while
-- its own `on` is (addon/modules.lua). ChannelNames, PlayerNames, and HoverTips are on by default.
local function pratModule(name)
    local prat = global("Prat")
    local addon = type(prat) == "table" and prat.Addon
    local module = type(addon) == "table" and type(addon.GetModule) == "function" and addon:GetModule(name, true)
    return type(module) == "table" and type(module.IsEnabled) == "function" and module:IsEnabled() and module or nil
end

ns.Data.overlaps = {
    -- What our modules told of by themselves before this list, in their own words.
    { addon = "UpgradeArrow", title = "UpgradeArrow", module = "ItemMarks", part = "upgradeArrows",
        text = L.UPGRADEARROWS_OTHER_ADDON, description = L.UPGRADEARROWS_OTHER_ADDON_DESC },
    { addon = "WhatsTraining", title = "What's Training", module = "Trainers", part = "trainerSpells",
        text = L.TRAINERSPELLS_NOTICE_WHATSTRAINING, description = L.TRAINERSPELLS_NOTICE_WHATSTRAINING_DESC },
    { addon = "GatherMate2", title = "GatherMate2", module = "GatheringMap",
        text = L.GATHERINGMAP_OTHER, description = L.GATHERINGMAP_OTHER_DESC },
    { addon = "GatherLite", title = "GatherLite", module = "GatheringMap",
        text = L.GATHERINGMAP_OTHER, description = L.GATHERINGMAP_OTHER_DESC },
    { addon = "Gatherer", title = "Gatherer", module = "GatheringMap",
        text = L.GATHERINGMAP_OTHER, description = L.GATHERINGMAP_OTHER_DESC },
    -- The bag addons that draw item levels on their own buttons (Lib/BagAddons.lua's adapters).
    { addon = "Baganator", title = "Baganator", module = "ItemMarks", part = "itemLevels", quiet = true,
        on = function() return ns.BagAddons.ShowsItemLevels("Baganator") end },
    { addon = "BetterBags", title = "BetterBags", module = "ItemMarks", part = "itemLevels", quiet = true,
        on = function() return ns.BagAddons.ShowsItemLevels("BetterBags") end },

    -- Forever Leveling BiS (v1.13.0): the green arrow on bag items that are upgrades, while its Bag
    -- upgrades is on (Lib/LevelingBiS.lua).
    { addon = "ForeverLevelingBiS", title = "Forever Leveling BiS", module = "ItemMarks", part = "upgradeArrows",
        on = function() return ns.LevelingBiS.ShowsArrows() end },

    -- Leatrix Plus, by its option's English name.
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Vendors", part = "sellJunk",
        on = leatrix("AutoSellJunk") }, -- Sell junk automatically
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Vendors", part = "repair",
        on = leatrix("AutoRepairGear") }, -- Repair automatically
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "QuestGivers", part = "autoQuest",
        on = leatrix("AutomateQuests") }, -- Automate quests
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "QuestGivers", part = "autoGossip",
        on = leatrix("AutomateGossip") }, -- Automate gossip
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Loot", part = "fastLoot",
        on = leatrix("FasterLooting") }, -- Faster auto loot
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Bags", part = "easyDelete",
        on = leatrix("EasyItemDestroy") }, -- Easy item destroy
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Minimap", part = "square",
        on = leatrix("SquareMinimap", "MinimapModder") }, -- Square minimap
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Minimap", part = "hideButtons",
        on = leatrix("HideMiniAddonButtons", "MinimapModder") }, -- Hide addon buttons
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "HideAndFade", part = "errorMessages",
        on = leatrix("HideErrorMessages") }, -- Hide error messages
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "HideAndFade", part = "zoneText",
        on = leatrix("HideZoneText") }, -- Hide zone text
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "ChatTools", part = "copy",
        on = leatrix("RecentChatWindow") }, -- Recent chat window
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "ChatTools", part = "history",
        on = leatrix("RestoreChatMessages") }, -- Restore chat messages
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "ChatTools", part = "arrowKeys",
        on = leatrix("UseArrowKeysInChat") }, -- Use arrow keys in chat
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "ChatWindow", part = "editBoxOnTop",
        on = leatrix("MoveChatEditBoxToTop") }, -- Move editbox to top
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "ChatWindow", part = "hideButtons",
        on = leatrix("NoChatButtons") }, -- Hide chat buttons
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Invites", part = "autoDecline",
        on = leatrix("NoDuelRequests") }, -- Block duels
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Invites", part = "partyInvites",
        on = function() return leatrix("AcceptPartyFriends")() or leatrix("NoPartyInvites")() end },
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Invites", part = "whisperInvite",
        on = leatrix("InviteFromWhisper") }, -- Invite from whispers
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "Trainers", part = "trainAll",
        on = leatrix("ShowTrainAllButton") }, -- Show train all button
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "FlightTimer",
        on = leatrix("ShowFlightTimes") }, -- Show flight times
    { addon = "Leatrix_Plus", title = "Leatrix Plus", module = "SmallHelpers", part = "followSoundDevice",
        on = leatrix("KeepAudioSynced") }, -- Keep audio synced

    -- Questie: the quests to pick up and turn in on the world map, and its townsfolk.
    { addon = "Questie", title = "Questie", module = "QuestPins",
        on = function()
            local db = questie()
            return db ~= nil and (db.enableAvailable or db.enableTurnins) and true or false
        end },
    { addon = "Questie", title = "Questie", module = "Townsfolk",
        on = function()
            local db = questie()
            for _, shown in pairs(db and type(db.townsfolkConfig) == "table" and db.townsfolkConfig or {}) do
                if shown == true then
                    return true
                end
            end
            return false
        end },

    -- Prat: short channel names, levels before players' names (PlayerNames' Show Level, `level`),
    -- and a link's tooltip under the mouse (HoverTips).
    { addon = "Prat-3.0", title = "Prat", module = "ChatText", part = "shortChannelNames",
        on = function() return pratModule("ChannelNames") ~= nil end },
    { addon = "Prat-3.0", title = "Prat", module = "ChatText", part = "chatLevels",
        on = function()
            local module = pratModule("PlayerNames")
            local db = module and type(module.db) == "table" and module.db.profile
            return type(db) == "table" and db.level == true
        end },
    { addon = "Prat-3.0", title = "Prat", module = "ChatText", part = "chatLinkTooltips",
        on = function() return pratModule("HoverTips") ~= nil end },
}

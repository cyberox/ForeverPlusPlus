-- Game Settings by Profile: some of Blizzard's own on/off settings kept for each Forever++
-- profile, so switching profile switches them too: whether the Personal Resource Display, the
-- Cooldown Manager, the Damage Meter, the Swing Timer, the nameplates, the scrolling combat text,
-- and the cooldown numbers are on. With Shared Edit Mode Layout's A Layout for Each Profile, a
-- profile is a whole setup.
--
-- Each is a CVar of Blizzard's, followed only while its checkbox here is ticked. While the module
-- is on, a profile remembers the value the player last gave one, and the value is set again
-- whenever the module turns on with another in place: at login, and after a switch to this
-- profile (a switch turns the modules off and on). A profile with nothing remembered takes the
-- value in use. The value is always one the player chose while on that profile, never one of
-- ours, and nothing is put back when the module turns off: the setting stays as it is.
--
-- A module of ours can hold one of these at a value of its own while it's on (Lib/CVars.lua).
-- What's remembered is the player's own value then (`CVars.Own`), and setting it changes what that
-- module puts back (`CVars.SetOwn`), not the value it holds.
--
-- The CVars are the game's own for these checkboxes, read from Blizzard_SettingsDefinitions_Frame
-- and Blizzard_CooldownViewer (Gethe/wow-ui-source `forever`, read 2026-12-02), and each but
-- `cooldownViewerEnabled` is in the client's Config.wtf (1.60.1). A second name is one an older
-- build used.
local _, ns = ...

local ipairs, format, strlower = ipairs, string.format, string.lower
local C_CVar = C_CVar

local L = ns.L
local CVars = ns.CVars

local module = ns.NewModule("ProfileGameSettings", L.PROFILESETTINGS_DESC, {
    enabled = false,
    personalResource = true,
    cooldownManager = true,
    damageMeter = false,
    swingTimer = false,
    enemyNameplates = false,
    friendlyPlayerNameplates = false,
    friendlyNpcNameplates = false,
    combatText = false,
    cooldownNumbers = false,
    chat = true,
    -- A setting's key -> the value this profile keeps. Data each profile has its own of.
    values = {},
})
module.title = L.PROFILESETTINGS_TITLE
module.category = "interface"
module.added = "1.11.0"
module.perProfile = { values = true }

-- Each setting: the option that follows it, its CVar's names, and the game's name for it.
local SETTINGS = {
    { key = "personalResource", cvars = { "nameplateShowSelf" }, name = L.PROFILESETTINGS_PERSONAL_RESOURCE },
    { key = "cooldownManager", cvars = { "cooldownViewerEnabled" }, name = L.PROFILESETTINGS_COOLDOWN_MANAGER },
    { key = "damageMeter", cvars = { "damageMeterEnabled" }, name = L.PROFILESETTINGS_DAMAGE_METER },
    { key = "swingTimer", cvars = { "showSwingTimer" }, name = L.PROFILESETTINGS_SWING_TIMER },
    { key = "enemyNameplates", cvars = { "nameplateShowEnemies" }, name = L.PROFILESETTINGS_ENEMY_NAMEPLATES },
    { key = "friendlyPlayerNameplates", cvars = { "nameplateShowFriendlyPlayers", "nameplateShowFriends" },
        name = L.PROFILESETTINGS_FRIENDLY_PLAYER_NAMEPLATES },
    { key = "friendlyNpcNameplates", cvars = { "nameplateShowFriendlyNpcs", "nameplateShowFriendlyNPCs" },
        name = L.PROFILESETTINGS_FRIENDLY_NPC_NAMEPLATES },
    { key = "combatText", cvars = { "enableFloatingCombatText" }, name = L.PROFILESETTINGS_COMBAT_TEXT },
    { key = "cooldownNumbers", cvars = { "countdownForCooldowns" }, name = L.PROFILESETTINGS_COOLDOWN_NUMBERS },
}

module.options = {}
for _, setting in ipairs(SETTINGS) do
    module.options[#module.options + 1] = {
        key = setting.key, name = setting.name, description = L.PROFILESETTINGS_SETTING_DESC,
    }
end
module.options[#module.options + 1] = ns.ChatOption({ description = L.PROFILESETTINGS_CHAT_DESC })

-- The name this client has a setting's CVar under, or nil when it has none.
local function cvarOf(setting)
    for _, name in ipairs(setting.cvars) do
        if C_CVar.GetCVar(name) ~= nil then
            return name
        end
    end
end

-- The player's own value becomes the profile's.
local function remember(setting)
    local cvar = cvarOf(setting)
    local now = cvar and CVars.Own(cvar)
    if now ~= nil then
        module.db.values[setting.key] = now
    end
end

-- The profile's value set again when the player's own is another, or that one remembered when
-- the profile has none. Out of combat, and only if the profile still keeps that value by then.
local function follow(setting)
    local key = setting.key
    local cvar = module.db[key] and cvarOf(setting)
    if not cvar then
        return
    end
    local kept, now = module.db.values[key], CVars.Own(cvar)
    if kept == nil then
        module.db.values[key] = now
        return
    end
    if CVars.Same(now, kept) then
        return
    end
    ns.AfterCombat(function()
        if not (module.enabled and module.db[key] and module.db.values[key] == kept) then
            return
        end
        local function said(ok)
            if ok and module.enabled then
                module:Print(format(CVars.Same(kept, "0") and L.PROFILESETTINGS_SET_OFF or L.PROFILESETTINGS_SET_ON,
                    setting.name))
            end
        end
        -- Held by a module of ours: what it puts back changes, and the setting stays as it holds it.
        if CVars.SetOwn(cvar, kept) then
            said(true)
        else
            CVars.Apply(cvar, kept, said)
        end
    end)
end

-- The player changing a setting, in Blizzard's Options or anywhere else: the profile's new value.
-- Our own set comes through here too, with the value the profile already keeps.
local function onCVar(_, name)
    if type(name) ~= "string" then
        return
    end
    name = strlower(name)
    for _, setting in ipairs(SETTINGS) do
        if module.db[setting.key] then
            for _, cvar in ipairs(setting.cvars) do
                if strlower(cvar) == name then
                    remember(setting)
                    break
                end
            end
        end
    end
end

function module:OnEnable()
    self:On("CVAR_UPDATE", onCVar)
    for _, setting in ipairs(SETTINGS) do
        follow(setting)
    end
end

-- A setting ticked while playing starts from the value in use, not one remembered from before.
function module:OnOptionChanged(key)
    if not self.enabled then
        return
    end
    for _, setting in ipairs(SETTINGS) do
        if setting.key == key and self.db[key] then
            remember(setting)
        end
    end
end

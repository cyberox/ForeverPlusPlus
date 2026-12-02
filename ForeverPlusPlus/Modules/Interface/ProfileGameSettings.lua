-- Game Settings by Profile: some of Blizzard's own on/off settings kept for each Forever++
-- profile, so switching profile switches them too: whether the Personal Resource Display and the
-- Cooldown Manager are on. With Shared Edit Mode Layout's A Layout for Each Profile, a profile is
-- a whole setup.
--
-- Each is a CVar of Blizzard's. While the module is on, a profile remembers the value the player
-- last gave one, and the value is set again whenever the module turns on with another in place:
-- at login, and after a switch to this profile (a switch turns the modules off and on). A profile
-- with nothing remembered takes the value in use. The value is always one the player chose while
-- on that profile, never one of ours, and nothing is put back when the module turns off: the
-- setting stays as it is.
--
-- The CVars are the game's own for these checkboxes: `nameplateShowSelf` (Options > Combat,
-- found in the client's Config.wtf) and `cooldownViewerEnabled` (Blizzard_CooldownViewer/
-- CooldownViewer.lua, Gethe/wow-ui-source `forever`, read 2026-12-02).
local _, ns = ...

local ipairs, format, strlower = ipairs, string.format, string.lower
local C_CVar = C_CVar

local L = ns.L
local CVars = ns.CVars

local module = ns.NewModule("ProfileGameSettings", L.PROFILESETTINGS_DESC, {
    enabled = false,
    personalResource = true,
    cooldownManager = true,
    chat = true,
    -- CVar -> the value this profile keeps. Data each profile has its own of.
    values = {},
})
module.title = L.PROFILESETTINGS_TITLE
module.category = "interface"
module.added = "1.11.0"
module.perProfile = { values = true }

-- Each setting: the option that follows it, its CVar, and the game's name for it.
local SETTINGS = {
    { key = "personalResource", cvar = "nameplateShowSelf", name = L.PROFILESETTINGS_PERSONAL_RESOURCE },
    { key = "cooldownManager", cvar = "cooldownViewerEnabled", name = L.PROFILESETTINGS_COOLDOWN_MANAGER },
}

module.options = {
    { key = "personalResource", name = L.PROFILESETTINGS_PERSONAL_RESOURCE,
        description = L.PROFILESETTINGS_PERSONAL_RESOURCE_DESC },
    { key = "cooldownManager", name = L.PROFILESETTINGS_COOLDOWN_MANAGER,
        description = L.PROFILESETTINGS_COOLDOWN_MANAGER_DESC },
    ns.ChatOption({ description = L.PROFILESETTINGS_CHAT_DESC }),
}

-- The value in use becomes the profile's.
local function remember(setting)
    local now = C_CVar.GetCVar(setting.cvar)
    if now ~= nil then
        module.db.values[setting.cvar] = now
    end
end

-- The profile's value set again when another is in use, or the one in use remembered when the
-- profile has none. Out of combat, and only if the profile still keeps that value by then.
local function follow(setting)
    if not module.db[setting.key] then
        return
    end
    local cvar = setting.cvar
    local kept, now = module.db.values[cvar], C_CVar.GetCVar(cvar)
    if now == nil then
        return -- this client has no such setting
    end
    if kept == nil then
        module.db.values[cvar] = now
        return
    end
    if CVars.Same(now, kept) then
        return
    end
    ns.AfterCombat(function()
        if not (module.enabled and module.db[setting.key] and module.db.values[cvar] == kept) then
            return
        end
        CVars.Apply(cvar, kept, function(ok)
            if ok and module.enabled then
                module:Print(format(CVars.Same(kept, "0") and L.PROFILESETTINGS_SET_OFF or L.PROFILESETTINGS_SET_ON,
                    setting.name))
            end
        end)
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
        if strlower(setting.cvar) == name and module.db[setting.key] then
            remember(setting)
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

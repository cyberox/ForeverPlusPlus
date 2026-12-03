-- Small Helpers' Follow Sound Device (a module of its own, KeepAudioSynced, up to 1.10.0): when the
-- computer's default sound device changes (headphones plugged in, a
-- headset turned on), restarts the game's sound so it plays on the new device. Without it the
-- game keeps playing on the device it started with.
--
-- The game's own sound devices have no event Blizzard's UI uses, but voice chat's device list
-- (C_VoiceChat) is the system's, and VOICE_CHAT_OUTPUT_DEVICES_UPDATED fires when it changes:
-- Blizzard's Audio settings refresh their voice dropdown on it, and other addons with this
-- feature (EnhanceQoL's Forever port, TurboFace) listen to it too. That list marks which device is
-- the system's default, so a switch between two devices that both stay plugged in shows in it.
-- Sound_GameSystem_RestartSoundSystem is in Mainline's global API (Blizzard's old Audio options
-- called it after a device change) and isn't protected, so it works in combat.
--
-- Voice chat's event is not enough by itself on Forever: switching Windows' default from
-- headphones to speakers didn't restart the sound (seen 2026-12-02). So SOUND_DEVICE_UPDATE, the
-- game's own "information about the sound devices changed", is heard too, and the game's own
-- device list (Sound_GameSystem_GetOutputDriverNameByIndex) is compared beside voice chat's.
-- Nothing of Blizzard's uses that event, so what fires it is only known from Log Device Events.
--
-- Restarts can't loop: a restart needs a list that differs from the last one, or
-- SOUND_DEVICE_UPDATE with no list to say what changed, and any event within COOLDOWN of our own
-- restart only takes the lists as they are now (the restart reporting back). A restart stops the
-- sound that's playing, so one that falls in a cinematic, a movie, or a loading screen waits for
-- it to end.
--
-- Following the system's default only means something while the game's Output Device is System
-- Default (Sound_OutputDriverIndex 0); set to a named device, the game stays on that one. That
-- setting is the player's, so a notice says so, with a button, instead of changing it.
local _, ns = ...

local ipairs, type, tostring, sort, concat = ipairs, type, tostring, table.sort, table.concat
local format = string.format
local GetTime = GetTime
local C_CVar, C_VoiceChat = C_CVar, C_VoiceChat
local RestartSoundSystem = Sound_GameSystem_RestartSoundSystem
local GetNumOutputDrivers = Sound_GameSystem_GetNumOutputDrivers
local GetOutputDriverName = Sound_GameSystem_GetOutputDriverNameByIndex

local L = ns.L

local CVAR = "Sound_OutputDriverIndex"
local SYSTEM_DEFAULT = "0"
local DEVICES_EVENT = "VOICE_CHAT_OUTPUT_DEVICES_UPDATED"
local SOUND_EVENT = "SOUND_DEVICE_UPDATE"
-- How long to let a burst of device events settle (Windows reports a headset as several devices).
local SETTLE = 1
-- How long after our own restart events are only taken as the lists it left, and how long after
-- the module turns on (at login, while sound and voice chat start) an event with no changed list
-- restarts nothing.
local COOLDOWN, WARMUP = 5, 15

local module = ns.modules.SmallHelpers:NewPart({
    key = "followSoundDevice", name = L.FOLLOWSOUNDDEVICE_TITLE, description = L.KEEPAUDIOSYNCED_DESC,
    section = L.FOLLOWSOUNDDEVICE_TITLE,
}, {
    soundDeviceLog = false,
})
module.added = "1.10.0"

module:AddOptions({
    { key = "soundDeviceLog", name = L.KEEPAUDIOSYNCED_LOG, description = L.KEEPAUDIOSYNCED_LOG_DESC,
        debug = true, debugSection = L.DEBUG_SECTION_LOGGING, added = "2.0.0" },
})

local function log(text, ...)
    if module.db.soundDeviceLog then
        ns.Print(format(L.KEEPAUDIOSYNCED_LOG_LINE, GetTime(), format(text, ...)))
    end
end

function module:IsAvailable()
    if RestartSoundSystem == nil or C_CVar.GetCVar(CVAR) == nil then
        return false
    end
    -- Either way of hearing about a device is enough.
    return ns.HasEvent(SOUND_EVENT)
        or (C_VoiceChat ~= nil and C_VoiceChat.GetAvailableOutputDevices ~= nil and ns.HasEvent(DEVICES_EVENT))
end

local function onSystemDefault()
    return C_CVar.GetCVar(CVAR) == SYSTEM_DEFAULT
end

module.notice = {
    text = L.KEEPAUDIOSYNCED_NOT_DEFAULT,
    description = L.KEEPAUDIOSYNCED_NOT_DEFAULT_DESC,
    button = L.KEEPAUDIOSYNCED_USE_DEFAULT,
    fn = function()
        ns.CVars.Apply(CVAR, SYSTEM_DEFAULT)
    end,
    -- A part's notice shows only while the part is on.
    shown = function()
        return C_CVar.GetCVar(CVAR) ~= nil and not onSystemDefault()
    end,
}

-- Voice chat's output devices as one string, or nil while voice chat has no list.
local function deviceList()
    local devices = C_VoiceChat and C_VoiceChat.GetAvailableOutputDevices and C_VoiceChat.GetAvailableOutputDevices()
    if type(devices) ~= "table" then
        return nil
    end
    local parts = {}
    for _, device in ipairs(devices) do
        if type(device) == "table" then
            parts[#parts + 1] = tostring(device.deviceID) .. (device.isSystemDefault and "*" or "")
        end
    end
    sort(parts)
    return concat(parts, "\n")
end

-- The game's own output devices as one string, in the game's order, or nil when it can't say.
local function driverList()
    if not GetNumOutputDrivers or not GetOutputDriverName then
        return nil
    end
    local count = GetNumOutputDrivers()
    if type(count) ~= "number" then
        return nil
    end
    local parts = {}
    for index = 0, count - 1 do
        parts[#parts + 1] = tostring(GetOutputDriverName(index))
    end
    return concat(parts, "\n")
end

-- The lists the game's sound last followed.
local lastDevices, lastDrivers
local enabledAt, restartedAt = 0, nil
local busy = { cinematic = false, movie = false, loading = false }
local pending = false
-- Which events the burst being settled held.
local heard = {}

local function isBusy()
    return busy.cinematic or busy.movie or busy.loading
end

local function doRestart()
    if isBusy() then
        pending = true
        log(L.KEEPAUDIOSYNCED_LOG_WAITING)
        return
    end
    pending = false
    if not onSystemDefault() then
        log(L.KEEPAUDIOSYNCED_LOG_NOT_DEFAULT, tostring(C_CVar.GetCVar(CVAR)))
        return
    end
    restartedAt = GetTime()
    log(L.KEEPAUDIOSYNCED_LOG_RESTART)
    RestartSoundSystem()
end

-- Whether a list differs from the one before it. A list that only now exists is the one the game
-- started on, not a change.
local function differs(before, now)
    return before ~= nil and now ~= nil and before ~= now
end

local settled = ns.Frames.Coalesce(function()
    local sound, voice = heard[SOUND_EVENT], heard[DEVICES_EVENT]
    heard[SOUND_EVENT], heard[DEVICES_EVENT] = nil, nil
    local devices, drivers = deviceList(), driverList()
    local changed = differs(lastDevices, devices) or differs(lastDrivers, drivers)
    lastDevices, lastDrivers = devices or lastDevices, drivers or lastDrivers
    local now = GetTime()
    log(L.KEEPAUDIOSYNCED_LOG_EVENTS, tostring(sound or false), tostring(voice or false), tostring(changed),
        tostring(devices ~= nil), tostring(drivers ~= nil))
    if restartedAt and now - restartedAt <= COOLDOWN then
        -- Our own restart reporting back.
        log(L.KEEPAUDIOSYNCED_LOG_OWN)
    elseif changed then
        doRestart()
    elseif now - enabledAt <= WARMUP then
        log(L.KEEPAUDIOSYNCED_LOG_WARMUP)
    elseif sound or devices == nil then
        -- The game says its devices changed and no list shows how (the system's default moved
        -- between two devices that are both still there), or there is no list to compare.
        doRestart()
    else
        log(L.KEEPAUDIOSYNCED_LOG_SAME)
    end
end, SETTLE, module)

local function onEvent(event)
    heard[event] = true
    settled()
end

local function setBusy(kind, on)
    busy[kind] = on
    if not on and pending then
        doRestart()
    end
end

function module:OnEnable()
    lastDevices, lastDrivers = deviceList(), driverList()
    enabledAt, restartedAt, pending = GetTime(), nil, false
    heard[SOUND_EVENT], heard[DEVICES_EVENT] = nil, nil
    for _, event in ipairs({ DEVICES_EVENT, SOUND_EVENT }) do
        if ns.HasEvent(event) then
            self:On(event, onEvent)
        end
    end
    self:On("CINEMATIC_START", function() setBusy("cinematic", true) end)
    self:On("CINEMATIC_STOP", function() setBusy("cinematic", false) end)
    self:On("PLAY_MOVIE", function() setBusy("movie", true) end)
    self:On("STOP_MOVIE", function() setBusy("movie", false) end)
    self:On("LOADING_SCREEN_ENABLED", function() setBusy("loading", true) end)
    self:On("LOADING_SCREEN_DISABLED", function() setBusy("loading", false) end)
    -- The notice follows the Output Device as the player changes it.
    self:On("CVAR_UPDATE", function(_, name)
        if name == CVAR and ns.RefreshSetting then
            ns.RefreshSetting(module.name)
        end
    end)
end

function module:OnDisable()
    lastDevices, lastDrivers, pending = nil, nil, false
    busy.cinematic, busy.movie, busy.loading = false, false, false
end

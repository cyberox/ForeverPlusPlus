-- Small Helpers' Skip Cinematics (a module of its own, SkipCinematics, up to 1.10.0): skips the
-- game's in-world cinematics (CinematicFrame) and movies (MovieFrame), either every one or only ones already seen on any character of the account. Hold the Watch Key
-- (Shift by default) as one starts to watch it anyway. Skip Without Asking skips the one playing as
-- soon as the player asks to, without the game's "are you sure" dialog.
local _, ns = ...

local format, tostring, select = string.format, tostring, select
local StopCinematic = StopCinematic
local C_Map, GetSubZoneText, GetInstanceInfo = C_Map, GetSubZoneText, GetInstanceInfo

local L = ns.L

local module = ns.modules.SmallHelpers:NewPart({
    key = "skipCinematics", name = L.SKIPCINEMATICS_TITLE, description = L.SKIPCINEMATICS_DESC,
    section = L.SKIPCINEMATICS_TITLE,
}, {
    skipCinematics = false,
    skip = "seen", -- "seen" or "all"
    watchKey = "shift",
    noAsk = false, -- the key that asks to skip skips at once
    skipCinematicsChat = "global",
    printKeys = false,
    -- What has played before, for the whole account: movies by movie ID, cinematics by where they
    -- played ("mapID:subzone"), since a cinematic has no ID. Data, not a setting.
    seen = { movies = {}, cinematics = {} },
})
module.quickToggle = "npcs"
module.presets = { developer = { enabled = true } }
module.chatKey = "skipCinematicsChat"

-- Hold Shift to Watch was a checkbox, 0.8.4 and before, when this was the module SkipCinematics.
ns.Migrate(1, function(db)
    local saved = db.modules or {}
    ns.Keys.MigrateShift(saved, "SkipCinematics", "shiftWatches", "watchKey")
end)

module:AddOptions({
    {
        key = "skip",
        name = L.SKIPCINEMATICS_SKIP,
        description = L.SKIPCINEMATICS_SKIP_DESC,
        choices = {
            { "seen", L.SKIPCINEMATICS_SKIP_SEEN },
            { "all", L.SKIPCINEMATICS_SKIP_ALL },
        },
    },
    ns.Keys.Option("watchKey", { name = L.SKIPCINEMATICS_KEY, description = L.SKIPCINEMATICS_KEY_DESC,
        changed = "0.9.0" }),
    { key = "noAsk", name = L.SKIPCINEMATICS_NOASK, description = L.SKIPCINEMATICS_NOASK_DESC, added = "1.10.0" },
    ns.ChatOption({ key = "skipCinematicsChat", description = L.SKIPCINEMATICS_CHAT_DESC }),
    {
        key = "printKeys",
        name = L.SKIPCINEMATICS_PRINT,
        description = L.SKIPCINEMATICS_PRINT_DESC,
        debug = true,
        debugSection = L.DEBUG_SECTION_LOGGING,
    },
})

local function forgetSeen()
    module.db.seen = { movies = {}, cinematics = {} }
    ns.Print(L.SKIPCINEMATICS_RESET_DONE)
end

module.actions = {
    {
        name = L.SKIPCINEMATICS_RESET,
        button = L.SKIPCINEMATICS_RESET_BUTTON,
        description = L.SKIPCINEMATICS_RESET_DESC,
        confirm = L.SKIPCINEMATICS_RESET_CONFIRM,
        fn = forgetSeen,
    },
}

-- Where a cinematic plays: the map, or the instance when there is no map, and the subzone.
local function cinematicKey()
    local map = C_Map.GetBestMapForUnit("player")
    if not map then
        map = "i" .. tostring(select(8, GetInstanceInfo()))
    end
    return format("%s:%s", tostring(map), GetSubZoneText() or "")
end

-- Whether to skip one that is starting. One that plays is remembered as seen.
local function shouldSkip(list, key)
    local skip
    if ns.Keys.IsDown(module.db.watchKey) then
        skip = false
    else
        skip = module.db.skip == "all" or list[key] == true
    end
    if module.db.printKeys then
        ns.Print(format(L.SKIPCINEMATICS_PRINT_LINE, tostring(key), tostring(list[key] == true),
            tostring(skip)))
    end
    if not skip then
        list[key] = true
    end
    return skip
end

-- The Settings page's example: a cinematic skipped.
function module:example()
    return L.SKIPCINEMATICS_SKIPPED_CINEMATIC
end

local movieFrame -- MovieFrame, once a movie has started with the module on

-- After MovieFrame:PlayMovie. movieID is only set when the movie really started.
local function onPlayMovie(frame, movieID)
    if not movieID or frame.movieID ~= movieID then
        return
    end
    movieFrame = frame
    if shouldSkip(module.db.seen.movies, movieID) then
        -- What the skip dialog's confirm button does.
        frame:FinishMovie()
        module:Print(L.SKIPCINEMATICS_SKIPPED_MOVIE)
    end
end

-- After CinematicFrame's own OnEvent has shown the frame. Only cinematics the game lets you
-- cancel: the others are vehicle rides and scenes, where skipping would drop you off a vehicle.
local stopTimer = ns.Frames.Timer(module)
local cancellable = false -- the cinematic on screen is one the game lets you cancel
local function onCinematicEvent(_, event, canBeCancelled)
    if event == "CINEMATIC_STOP" then
        cancellable = false
    end
    if event ~= "CINEMATIC_START" then
        return
    end
    cancellable = canBeCancelled and true or false
    if not canBeCancelled then
        return
    end
    if shouldSkip(module.db.seen.cinematics, cinematicKey()) then
        -- A frame later, once the cinematic is under way.
        stopTimer:Start(0, StopCinematic)
        module:Print(L.SKIPCINEMATICS_SKIPPED_CINEMATIC)
    end
end

-- Skip Without Asking ----------------------------------------------------------------------------
-- Blizzard's FrameXML (`forever` branch): Escape in a cinematic shows CinematicFrame.closeDialog,
-- whose Yes button calls CinematicFrame_CancelCinematic (StopCinematic for a cinematic the game
-- lets you cancel); Escape, Space, or Enter in a movie shows MovieFrame.CloseDialog, whose Yes
-- button calls MovieFrame:FinishMovie. So when a dialog shows, do what its Yes button does, a
-- frame later, once the key press that showed it is over. Only a cinematic the game lets you
-- cancel: for a vehicle ride or a scene, Yes leaves the vehicle or the scene, so the dialog stays.
local askTimer = ns.Frames.Timer(module)

local function onCinematicDialog()
    if not (module.db.noAsk and cancellable) then
        return
    end
    askTimer:Start(0, function()
        if cancellable then
            StopCinematic()
        end
    end)
end

local function onMovieDialog()
    if not module.db.noAsk then
        return
    end
    askTimer:Start(0, function()
        -- Gone once the movie has ended or been finished another way (the controller's skip).
        if movieFrame and movieFrame.movieID then
            movieFrame:FinishMovie()
        end
    end)
end

-- Both frames are part of the always-loaded FrameXML.
function module:OnEnable()
    self:Hook(MovieFrame, "PlayMovie", onPlayMovie)
    self:HookScript(CinematicFrame, "OnEvent", onCinematicEvent)
    self:HookScript(CinematicFrame.closeDialog, "OnShow", onCinematicDialog)
    self:HookScript(MovieFrame.CloseDialog, "OnShow", onMovieDialog)
end

function module:OnDisable()
    cancellable = false
end

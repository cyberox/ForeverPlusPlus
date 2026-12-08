-- Gathering's Keep Tracking On: keeps Find Minerals and Find Herbs on, and a Dwarf's Find Treasure when
-- asked. After login, zoning, and coming back to life it turns one back on when nothing is being
-- tracked, and it can swap between them every few seconds so each kind shows on the minimap. Only
-- one tracking spell is on at a time, so swapping is the only way to see more than one. Never in
-- combat, on a flight, or while casting:
-- tracking is a spell, and casting it would stop a cast or a channel such as mining or fishing.
local _, ns = ...

local ipairs, type, tostring, pcall = ipairs, type, tostring, pcall
local format = string.format
local C_Minimap, C_Timer = C_Minimap, C_Timer
local GetTime, UnitRace = GetTime, UnitRace

local L = ns.L

local HERBS = ns.Data.Spell("FIND_HERBS")
local MINERALS = ns.Data.Spell("FIND_MINERALS")
-- The Dwarf racial, Classic's ID. **Unverified** on Forever: no Dwarf checked it in game.
local TREASURE = ns.Data.Spell("FIND_TREASURE")

local OURS = { [HERBS] = true, [MINERALS] = true, [TREASURE] = true }

-- Which spells each `track` choice uses, the one to turn back on first before the other.
local SPELLS = {
    both = { MINERALS, HERBS },
    minerals = { MINERALS },
    herbs = { HERBS },
}

local RETRY = 2 -- seconds between checks

-- The fewest seconds between swaps: each swap is a cast on the global cooldown, and a faster one
-- would keep taking it.
local FASTEST = 3

-- A part of Gathering; a module of its own (GatheringTracking) up to 1.10.0.
local module = ns.modules.Gathering:NewPart({
    key = "keepTracking", name = L.KEEPTRACKING_TITLE, description = L.GATHERINGTRACKING_DESC,
    section = L.KEEPTRACKING_TITLE,
}, {
    track = "both", -- a key of SPELLS
    treasure = false, -- Find Treasure too, after the Track choice's spells
    reapply = true,
    swap = false,
    swapEvery = 10, -- seconds between swaps
    muteSwap = false, -- sound effects off for the moment of a swap
    saved = {}, -- the player's sound effects setting while a swap has it off
    announce = false, -- say in chat when Turn Back On has turned tracking back on
    chat = "global",
})
module.presets = { developer = { options = { announce = true } } }
module.quickToggle = "gathering"

-- Swap was one slider, 0.8.4 and before, whose first stop (2) meant never. The module's names
-- since then (GatheringTracking at layout 3, Gathering's part at layout 25) come after this.
ns.Migrate(1, function(db)
    local saved = db.modules or {}
    local old = saved.GatherTracking -- its name before the version 3 rename
    if not (old and type(old.swap) == "number") then
        return
    end
    if old.swap >= FASTEST then
        old.swapEvery = old.swap
    end
    old.swap = old.swap >= FASTEST
end)

-- Whether more than one spell is chosen, so there is something to swap between.
local function severalChosen(db)
    return db.track == "both" or db.treasure
end

module:AddOptions({
    {
        key = "track",
        name = L.GATHERINGTRACKING_TRACK,
        description = L.GATHERINGTRACKING_TRACK_DESC,
        choices = {
            { "both", L.GATHERINGTRACKING_TRACK_BOTH },
            { "minerals", L.GATHERINGTRACKING_TRACK_MINERALS },
            { "herbs", L.GATHERINGTRACKING_TRACK_HERBS },
        },
    },
    {
        key = "treasure",
        name = L.GATHERINGTRACKING_TREASURE,
        description = L.GATHERINGTRACKING_TREASURE_DESC,
        added = "1.7.0",
        -- Only a Dwarf has the spell.
        shown = function()
            local _, race = UnitRace("player")
            return race == "Dwarf"
        end,
    },
    {
        key = "reapply",
        name = L.GATHERINGTRACKING_REAPPLY,
        description = L.GATHERINGTRACKING_REAPPLY_DESC,
    },
    {
        key = "announce",
        name = L.GATHERINGTRACKING_ANNOUNCE,
        description = L.GATHERINGTRACKING_ANNOUNCE_DESC,
        requires = "reapply",
        added = "1.6.0",
    },
    {
        key = "swap",
        name = L.GATHERINGTRACKING_SWAP,
        description = L.GATHERINGTRACKING_SWAP_DESC,
        slider = "swapEvery",
        changed = "0.9.0", -- a checkbox and its slider
        -- Swapping needs more than one spell chosen.
        shown = severalChosen,
    },
    {
        key = "swapEvery",
        name = L.GATHERINGTRACKING_SWAP_EVERY_NAME,
        description = L.GATHERINGTRACKING_SWAP_EVERY_DESC,
        requires = "swap",
        min = FASTEST, max = 30, step = 1,
        format = ns.Text.Seconds,
    },
    {
        key = "muteSwap",
        name = L.GATHERINGTRACKING_MUTE_SWAP,
        description = L.GATHERINGTRACKING_MUTE_SWAP_DESC,
        requires = "swap",
        added = "1.6.0",
        shown = severalChosen,
    },
    ns.ChatOption({ description = L.GATHERINGTRACKING_CHAT_DESC, section = L.SECTION_CHAT }),
})

-- Reads the tracking list: the index of each tracking spell the player knows, which of ours is
-- on, whether any tracking spell is on (a hunter's Track Beasts counts), and which. Read every
-- time, since it changes as spells are learned. GetTrackingInfo has no secret values.
local function scan()
    local index, ours, any, active = {}, nil, false, nil
    ns.MinimapPins.EachTracking(function(info, i)
        local spellID = info.spellID
        local spell = spellID and spellID > 0
        if spell then
            index[spellID] = i
        end
        if info.active and (info.type == "spell" or spell) then
            any = true
            active = spell and spellID or active
            if OURS[spellID] then
                ours = spellID
            end
        end
    end)
    return index, ours, any, active
end

-- Whether casting a tracking spell now would fail or get in the way: in combat, dead, on a
-- flight, or casting (a state the game hides counts, so it waits).
local function busy()
    return ns.Units.PlayerBusy() ~= nil
end

local blocked = false -- the client refused SetTracking from an addon; stop until /reload
local last -- the last of our spells seen on, turned back on first
-- Another tracking spell (a hunter's Track Beasts, Sense Undead, Sense Demons) when that was the
-- last one seen on: dying takes it off too, and it's what the player chose, so Turn Back On puts
-- it back in place of ours. Forgotten once one of ours is on.
local lastOther
local turnedOn -- the spell Turn Back On just asked for, until the game says it's on

local function track(i)
    local ok, err = pcall(C_Minimap.SetTracking, i, true)
    if not ok and not blocked then
        blocked = true
        module:Print(format(L.GATHERINGTRACKING_FAILED, tostring(err)))
    end
end

-- Say When Turned Back On: once the game shows the spell we asked for as on, so the line means
-- it took, not only that we tried. Not for swaps, which would say it every few seconds.
local function confirm(index, ours)
    if not (turnedOn and ours == turnedOn) then
        return
    end
    turnedOn = nil
    if module.db.announce then
        local info = C_Minimap.GetTrackingInfo(index[ours])
        local name = type(info) == "table" and info.name
        if ns.IsText(name) then
            ns.Print(format(L.GATHERINGTRACKING_ANNOUNCED, name))
        end
    end
end

-- Turning tracking back on --------------------------------------------------------------------

local want = false -- turn tracking back on at the next chance
local timer = ns.Frames.Timer(module) -- the next check, stopped by Core when the module turns off
local deadline = 0 -- GetTime() until which to keep checking

-- How long to keep checking once the player can cast. At a fresh login the list fills in seconds
-- after the event, and after coming back to life it can still show the tracking lost at death as on
-- for a moment, or a cast right then can fail, so one look isn't enough.
local WATCH = 12

-- The Track choice just changed: turn the chosen spell on in place of ours that isn't chosen any
-- more, even with Turn Back On off, since the player just picked it.
local switch = false

-- The spells the options choose, in the order they take turns: Track's, then Find Treasure.
local function chosenSpells()
    local spells = {}
    for _, spellID in ipairs(SPELLS[module.db.track] or SPELLS.both) do
        spells[#spells + 1] = spellID
    end
    if module.db.treasure then
        spells[#spells + 1] = TREASURE
    end
    return spells
end

local function chosen(spells, spellID)
    for _, id in ipairs(spells) do
        if id == spellID then
            return true
        end
    end
    return false
end

local function reapply()
    if not (want and (module.db.reapply or switch)) or blocked then
        want, switch = false, false
        return
    end
    if busy() then
        deadline = GetTime() + WATCH -- the time to watch starts once the player can cast
        timer:Start(RETRY, reapply)
        return
    end
    local index, ours, any, active = scan()
    confirm(index, active) -- in case the game's event for it came before the list showed it
    local spells = chosenSpells()
    if (not any and module.db.reapply) or (switch and ours and not chosen(spells, ours)) then
        -- Another tracking spell that was on last comes back before ours, unless the player
        -- just changed which of ours to track.
        local first = not switch and lastOther and index[lastOther] and lastOther or nil
        for _, spellID in ipairs(first and {} or spells) do
            if index[spellID] then
                if spellID == last then
                    first = spellID
                    break
                end
                first = first or spellID
            end
        end
        if first then
            turnedOn = first
            track(index[first])
        end
    end
    switch = false
    -- Look again until the time is up, whether something was on or we just turned it on.
    if module.db.reapply and GetTime() < deadline then
        timer:Start(RETRY, reapply)
    else
        want = false
    end
end

-- Login, /reload, zoning, and coming back to life. The tracking list can lag the event a little.
local function request()
    want = true
    deadline = GetTime() + WATCH
    if not timer:IsPending() then
        timer:Start(1, reapply)
    end
end

-- Swapping ------------------------------------------------------------------------------------

local ticker

-- Mute Swap Sound: the tracking spell's cast sound isn't in the client's spell tables (no
-- SpellXSpellVisual row for either spell, build 70938), so there's no one file to mute. The game's
-- sound effects go off only for the call that swaps, and are back at the player's setting before
-- it returns: the client starts the spell's sound as the swap is asked for, so nothing else goes
-- quiet. Dual Tracker and Tracking Switcher X do the same on Classic clients. (1.6.0 kept them off
-- until the game showed the new tracking, which cut every other sound for up to a second.)
local SFX = "Sound_EnableSFX"

local function swap()
    if blocked or busy() then
        return
    end
    local index, ours = scan()
    -- Swap only while one of the chosen is on: off, or another tracker, is the player's choice.
    -- The next chosen spell the player knows takes its turn.
    local spells, other = chosenSpells(), nil
    for at, spellID in ipairs(spells) do
        if spellID == ours then
            for step = 1, #spells - 1 do
                local nextID = spells[(at + step - 1) % #spells + 1]
                if index[nextID] then
                    other = nextID
                    break
                end
            end
            break
        end
    end
    if other then
        local mute = module.db.muteSwap
        if mute then
            ns.CVars.Set(module.db.saved, SFX, "0")
        end
        track(index[other]) -- never errors, so the sound always comes back
        if mute then
            ns.CVars.Restore(module.db.saved, SFX)
        end
    end
end

local function stopSwapping()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function startSwapping()
    stopSwapping()
    if module.db.swap and not blocked then
        ticker = C_Timer.NewTicker(module.db.swapEvery, swap)
    end
end

-- Events --------------------------------------------------------------------------------------

local function onTrackingChanged()
    local index, ours, _, active = scan()
    last = ours or last
    if ours then
        lastOther = nil
    elseif active then
        lastOther = active
    end
    confirm(index, active)
end

-- SetTracking may be protected on a later build; it then fails this way instead of erroring.
local function onBlocked(_, addon, action)
    if addon == ns.name and type(action) == "string" and action:find("SetTracking", 1, true)
        and not blocked then
        blocked = true
        stopSwapping()
        module:Print(L.GATHERINGTRACKING_BLOCKED)
    end
end

local REAPPLY_EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }

function module:OnEnable()
    for _, event in ipairs(REAPPLY_EVENTS) do
        self:On(event, request)
    end
    self:On("MINIMAP_UPDATE_TRACKING", onTrackingChanged)
    self:On("ADDON_ACTION_BLOCKED", onBlocked)
    self:On("ADDON_ACTION_FORBIDDEN", onBlocked)
    ns.CVars.RestoreAll(self.db.saved) -- left off by 1.6.0, after a /reload in the middle of a swap
    onTrackingChanged()
    startSwapping()
    request()
end

function module:OnDisable()
    stopSwapping()
    ns.CVars.RestoreAll(self.db.saved)
end

ns.CVars.Track(module)

function module:OnOptionChanged(key)
    if key == "swap" or key == "swapEvery" then
        startSwapping()
    elseif key == "reapply" and self.db.reapply then
        request()
    elseif key == "track" or key == "treasure" then
        switch = true
        request()
    end
end

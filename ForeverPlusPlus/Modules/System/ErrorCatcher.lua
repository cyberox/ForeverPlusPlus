-- Error Catcher: catches Lua errors, blocked and forbidden actions, and Lua warnings instead of
-- Blizzard's error window and popup, saves them with the session they happened in, and shows
-- them in a window (`/fpp errors`, or a click with a key held on the Minimap Button module's
-- button, through ns.Errors): a list of errors on the left, the one picked on the right, and a
-- button that selects a bug report with the client, addon version, and modules on, ready to copy.
-- An error that happens again is counted instead of kept twice.
--
-- The error handler goes in when this file loads, not in OnEnable, so errors while the addons
-- after this one load are caught too. Whether the module is on is only known once saved
-- variables load, so until then errors wait in `pending`: OnEnable saves them, and OnLoad, when
-- the module is off, gives the handler back and passes them on to it. The TOC loads this file
-- first among the modules, so their load errors are caught too.
local _, ns = ...

local format, tostring, pcall, select, ipairs, type = string.format, tostring, pcall, select, ipairs, type
local min = math.min
local _G = _G
local concat, tremove, wipe, time, date = table.concat, table.remove, wipe, time, date
local CreateFrame, GetTime = CreateFrame, GetTime
local C_Timer, error = C_Timer, error
local seterrorhandler, geterrorhandler = seterrorhandler, geterrorhandler
local debugstack, debuglocals = debugstack, debuglocals
local GetCallstackHeight, GetErrorCallstackHeight = GetCallstackHeight, GetErrorCallstackHeight
local InCombatLockdown, IsInInstance, GetMouseFoci = InCombatLockdown, IsInInstance, GetMouseFoci

local L = ns.L

local module = ns.NewModule("ErrorCatcher", L.ERRORCATCHER_DESC, {
    enabled = true,
    chat = "off",
    sound = "off", -- a key of ns.Sounds.CHOICES, played with the chat message (issue #4)
    taintLog = false, -- Blizzard's taintLog CVar (a `cvar` option), whose default is the client's
    -- Data, not settings: a table, so presets leave it alone.
    saved = {
        session = 0, -- counts logins and reloads
        -- oldest first: { kind, message, stack, locals, count, session, first, time }
        errors = {},
    },
    layout = {}, -- data: where the window was left
})
module.title = L.ERRORCATCHER_TITLE
module.group = "system"

local MAX_ERRORS = 100 -- the oldest go first
local MAX_TEXT = 2000 -- letters kept of a stack or the locals, so the saved file stays small
local MAX_CONTEXT = 6000 -- letters kept of what was going on, which lists the controller's state
local PER_SECOND = 10 -- errors caught a second at most; an error in OnUpdate repeats every frame
local ANNOUNCE_EVERY = 10 -- seconds between chat messages and sounds about new errors

-- The Sound choices are ns.Sounds', shared with every module's Sound dropdown.
local function playSound()
    ns.Sounds.Play(module.db.sound)
end

local previous -- the handler before ours, given back when the module turns off
local pending = {} -- errors caught before saved variables loaded
local busy -- true while catching an error, so an error while catching can't loop
local allowance, lastCaught = PER_SECOND, 0
local lastAnnounced = -ANNOUNCE_EVERY
local window

-- Text that's safe to keep: a secret value or nil becomes `fallback`.
local function readable(value, fallback)
    if not ns.IsReadable(value) then
        return fallback
    end
    if value == nil then
        return fallback
    end
    value = tostring(value)
    if #value > MAX_TEXT then
        value = value:sub(1, MAX_TEXT) .. "\n..."
    end
    return value
end

-- Errors -------------------------------------------------------------------------------------

---The saved errors and session number, or nil before saved variables load.
local function saved()
    return module.db and module.db.saved
end

---How many different errors this session caught.
---@return number
local function sessionCount()
    local data = saved()
    if not data then
        return 0
    end
    local count = 0
    for _, entry in ipairs(data.errors) do
        if entry.session == data.session then
            count = count + 1
        end
    end
    return count
end

local refreshWindow -- set below, once the window exists

local function changed()
    ns.Errors.Changed() -- the minimap button's count
    if refreshWindow then
        refreshWindow(true)
    end
end

-- The first line of an error, without the "Interface/AddOns/" every file path starts with.
local function short(message)
    local line = message:match("^[^\n]*") or message
    line = line:gsub("^Interface[/\\]AddOns[/\\]", "")
    if #line > 120 then
        line = line:sub(1, 117) .. "..."
    end
    return line
end

-- The first line as the window and chat show it: "|" doubled, so a link or color code in the
-- error shows as text instead of breaking the line.
local function shownLine(message)
    return (short(message):gsub("|", "||"))
end

-- The line an error caught says in chat: its first line.
local function caughtText(message)
    return format(L.ERRORCATCHER_CAUGHT, shownLine(message))
end

-- A made-up addon's error, as the game words a Lua error: the Settings page's example and preview.
local SAMPLE_ERROR = "Interface/AddOns/MyAddon/Main.lua:42: attempt to index a nil value"

function module:example()
    return caughtText(SAMPLE_ERROR)
end

-- Messages whose stack this session's saved entry already has: a repeat is only counted (store),
-- so its stack and locals aren't captured again.
local captured = {}

-- Saves an error, or counts it again if it's already saved. An error seen again in a new session
-- moves to the end, into this session, with its new stack.
local function store(entry, announce)
    local data = saved()
    local errors = data.errors
    for i = #errors, 1, -1 do
        local old = errors[i]
        if old.message == entry.message then
            old.count = (old.count or 1) + 1
            old.time = entry.time
            if old.session ~= data.session then
                old.session = data.session
                old.first = entry.time
                old.stack, old.locals, old.context = entry.stack, entry.locals, entry.context
                tremove(errors, i)
                errors[#errors + 1] = old
            end
            changed()
            return
        end
    end
    entry.count = 1
    entry.session = data.session
    entry.first = entry.time
    errors[#errors + 1] = entry
    while #errors > MAX_ERRORS do
        captured[errors[1].message] = nil
        tremove(errors, 1)
    end
    if announce and GetTime() - lastAnnounced >= ANNOUNCE_EVERY then
        lastAnnounced = GetTime()
        module:Print(caughtText(entry.message))
        playSound()
    end
    changed()
end

-- Keeps an error: saved while the module is on, kept for later before saved variables load,
-- and handed to the old handler if ours is still called while the module is off.
local function catch(entry)
    if module.enabled then
        store(entry, true)
    elseif not module.db then
        pending[#pending + 1] = entry
    elseif previous then
        pcall(previous, entry.message)
    end
end

-- Whether another error may be caught now (at most PER_SECOND a second).
local function allowed()
    local now = GetTime()
    allowance = min(PER_SECOND, allowance + (now - lastCaught) * PER_SECOND)
    lastCaught = now
    if allowance < 1 then
        return false
    end
    allowance = allowance - 1
    return true
end

-- The stack and locals of the function that raised the error. Blizzard's own handler finds it
-- from the two stack heights; without them, it's level 4: this is 1, the pcall 2, the handler 3.
-- Must be called through pcall straight from the handler, for the fallback depth to be right.
local function capture()
    local level = 4
    local height = GetCallstackHeight and GetCallstackHeight()
    local errorHeight = GetErrorCallstackHeight and GetErrorCallstackHeight()
    if height and errorHeight then
        level = height - errorHeight + 1
    end
    -- Both can come back secret on Forever (Midnight's rules).
    return readable(debugstack and debugstack(level), nil), readable(debuglocals and debuglocals(level), nil)
end

-- The error handler: the game calls it with the message of every Lua error.
local function onError(message)
    if busy or not allowed() then
        return
    end
    busy = true
    local text = readable(message, L.ERRORCATCHER_SECRET)
    local stack, locals
    if not captured[text] then
        local ok
        -- Still called straight from the handler, as capture needs.
        ok, stack, locals = pcall(capture)
        if not ok then
            stack, locals = nil, nil
        end
        -- Only once it will be saved: one handed on while the module is off keeps nothing.
        if module.enabled or not module.db then
            captured[text] = true
        end
    end
    pcall(catch, {
        kind = "error",
        message = text,
        stack = stack,
        locals = locals,
        time = time(),
    })
    busy = false
end

local function taintLogOn()
    local value = C_CVar and C_CVar.GetCVar("taintLog")
    return value ~= nil and value ~= "0"
end

-- The frame under the mouse, usually what was just clicked, by its name in the frame tree.
local function mouseFrame()
    local foci = GetMouseFoci and GetMouseFoci()
    local focus = foci and foci[1]
    if not (focus and focus.GetDebugName) then
        return nil
    end
    local ok, name = pcall(focus.GetDebugName, focus)
    return ok and readable(name, nil) or nil
end

-- The tags of the menus open, such as MENU_UNIT_TARGET for the target's right-click menu.
-- Blizzard reads them through securecallfunction, so asking taints nothing.
local function openMenus()
    local manager = Menu and Menu.GetManager and Menu.GetManager()
    if not (manager and manager.GetOpenMenuTags) then
        return nil
    end
    local ok, tags = pcall(manager.GetOpenMenuTags, manager)
    if not (ok and type(tags) == "table") then
        return nil
    end
    local names = {}
    for _, tag in ipairs(tags) do
        names[#names + 1] = readable(tag, nil)
    end
    return #names > 0 and concat(names, ", ") or nil
end

local gamepadUI = ns.Gamepad.On

-- The controller's stored state -----------------------------------------------------------------
-- Forever's controller navigation keeps what's open, what has focus, and which buttons do what in
-- plain tables. A value written there while addon code runs keeps that addon's name, and whatever
-- reads it next, even the game's own key press, is refused from then on (WoWUIBugs #896). A
-- refusal's stack shows only the read. What caused it is the write, which can be minutes earlier,
-- so while the controller interface is on these tables are checked twice a second, and the first
-- time a value carries an addon's name it's noted with the time and the windows open then, for
-- the bug report. issecurevariable only asks who wrote a value: nothing is called or written.
-- The checking itself is ns.Taint's, which Taint Watcher uses for the game's other windows.
local WATCH_EVERY = 0.5 -- seconds
local WATCH_ROOTS = { -- a global's name, and how many tables deep to look
    { "GamepadMode", 3 },
    { "SmartNavigation", 2 },
    { "GamepadMainActionBarFrame", 1 },
    -- The binding stack (InputBindingManager): its sets, each set's bindings, and each binding's
    -- own state are that many tables down. The focus manager reads it on nearly every path.
    { "GamepadSharedUtility", 7 },
    -- The chat dock: its LB and RB bindings are made again each time it looks at its list of
    -- windows, so a list an addon touched makes them that addon's (FloatingChatFrame.lua,
    -- PromptedBindingFooter.lua, Gethe `forever` branch).
    { "GENERAL_CHAT_DOCK", 2 },
    { "ChatFrame1", 1 },
    { "ChatFrame2", 1 },
}

-- The windows the controller's focus manager has open, by name.
local function controllerWindows()
    local mode = _G.GamepadMode
    local manager = type(mode) == "table" and mode.FrameControlsManager
    local frames = type(manager) == "table" and manager.shownFrames
    if type(frames) ~= "table" then
        return nil
    end
    local names = {}
    for i = 1, min(#frames, 8) do
        local frame = frames[i]
        if type(frame) == "table" and frame.GetDebugName then
            local ok, name = pcall(frame.GetDebugName, frame)
            names[#names + 1] = ok and readable(name, nil) or nil
        end
    end
    return #names > 0 and concat(names, ", ") or nil
end

-- Each note keeps the windows open when it was found.
local stateWatcher = ns.Taint.New(WATCH_ROOTS, { context = controllerWindows })

-- Notes every value in the controller's tables that an addon wrote and wasn't noted before.
local function checkControllerState()
    if gamepadUI() then
        stateWatcher:Check()
    end
end

local stateTimer = ns.Frames.Timer(module)

local function watchControllerState()
    checkControllerState()
    stateTimer:Start(WATCH_EVERY, watchControllerState)
end

-- The notes as the report's lines, or "none".
local function controllerState()
    checkControllerState()
    local notes = stateWatcher.notes
    if #notes == 0 then
        return L.ERRORCATCHER_CONTEXT_NONE
    end
    local lines = { format(L.ERRORCATCHER_CONTEXT_STATE_SINCE, date("%H:%M:%S", stateWatcher.since)) }
    -- A table whose every entry was written at once (the binding stack's forty buttons) is one
    -- line: its first entry, and how many more.
    for _, group in ipairs(ns.Taint.Groups(notes)) do
        local note = group.note
        local path = group.more > 0 and format(L.ERRORCATCHER_CONTEXT_STATE_MORE, note.path, group.more)
            or note.path
        lines[#lines + 1] = format(L.ERRORCATCHER_CONTEXT_STATE_LINE, path,
            note.by or L.ERRORCATCHER_UNKNOWN, date("%H:%M:%S", note.time),
            note.context or L.ERRORCATCHER_CONTEXT_NONE)
    end
    return "\n" .. concat(lines, "\n")
end

local RECENT_CALLS = 5 -- seconds back that a noted call of ours is listed with a blocked action

-- What was going on when an action was blocked, since it comes with no stack: combat, the kind
-- of instance, the frame under the mouse, the menus open, whether the controller interface was
-- on, whether the taint log was writing, and what an addon has written into the controller's
-- state.
local function blockedContext()
    local none = L.ERRORCATCHER_CONTEXT_NONE
    local _, instance = IsInInstance()
    local lines = {
        format(L.ERRORCATCHER_CONTEXT_COMBAT, InCombatLockdown() and L.ERRORCATCHER_CONTEXT_YES
            or L.ERRORCATCHER_CONTEXT_NO),
        format(L.ERRORCATCHER_CONTEXT_INSTANCE, readable(instance, none)),
        format(L.ERRORCATCHER_CONTEXT_MOUSE, mouseFrame() or none),
        format(L.ERRORCATCHER_CONTEXT_MENUS, openMenus() or none),
        format(L.ERRORCATCHER_CONTEXT_GAMEPAD, gamepadUI() and L.ERRORCATCHER_CONTEXT_YES
            or L.ERRORCATCHER_CONTEXT_NO),
        format(L.ERRORCATCHER_CONTEXT_TAINT_LOG, taintLogOn() and L.ERRORCATCHER_CONTEXT_YES
            or L.ERRORCATCHER_CONTEXT_NO),
    }
    if gamepadUI() then
        lines[#lines + 1] = format(L.ERRORCATCHER_CONTEXT_STATE, controllerState())
    end
    -- The calls of ours the game may refuse that were made just before (ns.Errors.Note): the one
    -- thing that says which call it was.
    local calls = ns.Errors.Recent(RECENT_CALLS)
    if #calls > 0 then
        lines[#lines + 1] = format(L.ERRORCATCHER_CONTEXT_CALLS, concat(calls, ", "))
    end
    local text = concat(lines, "\n")
    if #text > MAX_CONTEXT then
        text = text:sub(1, MAX_CONTEXT) .. "\n..."
    end
    return text
end

-- ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN: an addon called something only Blizzard's
-- code may. The stack here would only be this handler's, so there's none; what was going on
-- stands in for it.
--
-- The game's own handler of the event writes "Interface action failed because of an AddOn" to
-- chat from inside the call that was refused, so its stack is the one the event lacks. Whichever
-- of the two comes first in a frame, the stack goes on the entry that names the addon
-- (`heldStack`, `lastNamed`), rather than into a second entry that names none.
local heldStack, heldAt -- the stack of the game's message this frame, waiting for its event
local lastNamed, namedAt -- the message of the event's entry this frame, waiting for its stack

-- Gives a saved entry the stack it came without.
local function attachStack(message, stack)
    local data = saved()
    local errors = data and data.errors
    for i = errors and #errors or 0, 1, -1 do
        local old = errors[i]
        if old.message == message then
            if not old.stack or old.stack == "" then
                old.stack = stack
                changed()
            end
            return
        end
    end
end

local function onBlocked(event, addon, fn)
    if not allowed() then
        return
    end
    local ok, context = pcall(blockedContext)
    local name = readable(addon, nil)
    if ok and name and name ~= ns.name then
        -- Said outright: this window is ours, and the addon the game blames often isn't.
        context = format(L.ERRORCATCHER_BLOCKED_OTHER, name) .. "\n" .. context
    end
    local message = format(L.ERRORCATCHER_BLOCKED, event, name or L.ERRORCATCHER_UNKNOWN,
        readable(fn, L.ERRORCATCHER_UNKNOWN))
    local now = GetTime()
    local stack = heldAt == now and heldStack or nil
    heldStack, heldAt = nil, nil
    lastNamed, namedAt = message, now
    catch({
        kind = "blocked",
        message = message,
        stack = stack,
        context = ok and context or nil,
        time = time(),
    })
    if stack then
        attachStack(message, stack) -- counted before with none
    end
end

-- A stack without this handler's own frames at its top (ours, Core's hook that called it, and the
-- C frames between them), so it starts at the game's code and doesn't read as an error of ours.
local function withoutOurFrames(stack)
    local lines, last = {}, 0
    for line in stack:gmatch("[^\n]+") do
        lines[#lines + 1] = line
        if #lines <= 6 and line:find("ForeverPlusPlus", 1, true) then
            last = #lines
        end
    end
    if last == 0 then
        return stack
    end
    return concat(lines, "\n", last + 1)
end

-- Blizzard's own code also shows "Interface action failed because of an AddOn" by itself, with no
-- event and no popup: Forever's controller navigation does whenever addon code reaches it
-- (EnsureIsSecure in Blizzard_GamepadSmartNavigation and its SecureHelper, Gethe forever branch,
-- build 70790), which menus, lists, and popups all do while the controller interface is on. With
-- no event there's no addon or function to name, so the stack says which of Blizzard's functions
-- refused and what called it; the first few frames are in the message, so each way in is an
-- entry of its own.
local SILENT_FRAMES = 3

local messageAt -- GetTime() of the last one caught, so the two hooks below don't both catch one

local function onBlockedMessage()
    if busy or messageAt == GetTime() or not allowed() then
        return
    end
    busy = true
    messageAt = GetTime()
    local stack = readable(debugstack and debugstack(2), nil)
    -- Not worth an entry: the Settings sidebar drawn again in combat (an entry's arrow clicked, a
    -- page picked). It reads every addon's entry, so the draw is tainted whoever's turn it is, and
    -- the helper then refuses each button's controller cursor spot. Nothing else is lost, and no
    -- addon can avoid it short of having no Settings entry (build 70888, 2026-11-13).
    --
    -- Nor any refusal by the controller navigation while the controller interface is off. What it
    -- refuses is only where a controller's focus or cursor goes, which nobody is using then: an
    -- addon opening Settings to its own page through Blizzard's own Settings.OpenToCategory gets
    -- one each time (SettingsPanel:FocusContainer > SmartNavigation:EnterFocusGroup, which is
    -- "secure only for now"; from the Minimap Button's menu, build 70888, 2026-11-13). With the
    -- controller interface on it's worth knowing, so it's still caught.
    if ns.Chat.HarmlessRefusal(stack) then
        busy = false
        return
    end
    stack = stack and withoutOurFrames(stack)
    -- The game's answer to a block event, which names the addon: the stack belongs on that entry.
    if stack and stack:find("HandleActionBlocked", 1, true) then
        local now = GetTime()
        if namedAt == now and lastNamed then
            pcall(attachStack, lastNamed, stack)
        else
            heldStack, heldAt = stack, now
            -- No event followed after all: kept as an entry of its own, as before.
            C_Timer.After(0, function()
                if heldStack == stack then
                    heldStack, heldAt = nil, nil
                    pcall(catch, {
                        kind = "blocked",
                        message = format(L.ERRORCATCHER_BLOCKED_SILENT, L.ERRORCATCHER_UNKNOWN),
                        stack = stack,
                        time = time(),
                    })
                end
            end)
        end
        busy = false
        return
    end
    local frames = {}
    if stack then
        for file, line in stack:gmatch("([%w_]+%.lua)%]?:(%d+)") do
            -- Not this handler, nor Core's hook that called it.
            if #frames < SILENT_FRAMES and file ~= "ErrorCatcher.lua" and file ~= "Core.lua" then
                frames[#frames + 1] = file .. ":" .. line
            end
        end
    end
    local ok, context = pcall(blockedContext)
    pcall(catch, {
        kind = "blocked",
        message = format(L.ERRORCATCHER_BLOCKED_SILENT,
            #frames > 0 and concat(frames, " < ") or L.ERRORCATCHER_UNKNOWN),
        stack = stack,
        context = ok and context or nil,
        time = time(),
    })
    busy = false
end

-- The same line written to chat by anything that doesn't go through the function above: a caller
-- that kept its own reference to it from before we hooked it would get past that hook. This runs
-- inside the function when it does print (it prints only the first time in a session), so it
-- catches first and the hook after it sees the same moment and leaves it.
local function onSystemMessage(message)
    if ns.IsText(message) and message == _G.INTERFACE_ACTION_BLOCKED then
        onBlockedMessage()
    end
end

-- LUA_WARNING: older clients send a warning type before the text, newer ones only the text.
local function onWarning(_, ...)
    if not allowed() then
        return
    end
    local text = select(select("#", ...), ...)
    catch({
        kind = "warning",
        message = readable(text, L.ERRORCATCHER_UNKNOWN),
        time = time(),
    })
end

local function clear()
    local data = saved()
    wipe(captured)
    if data then
        wipe(data.errors)
        changed()
    end
end

-- Asks before forgetting every saved error.
local function confirmClear()
    ns.Confirm("ERRORCATCHER_CLEAR", L.ERRORCATCHER_CLEAR_CONFIRM, clear)
end

-- Forgets this session's errors, keeping earlier sessions'.
local function clearSession()
    wipe(captured)
    local data = saved()
    if not data then
        return
    end
    local kept = {}
    for _, entry in ipairs(data.errors) do
        if entry.session ~= data.session then
            kept[#kept + 1] = entry
        end
    end
    data.errors = kept
    changed()
end

-- Caught from here on (see the top of the file).
previous = geterrorhandler()
seterrorhandler(onError)

-- Whether another addon (BugGrabber) keeps the error handler to itself, so ours never goes in.
local function otherHandler()
    return geterrorhandler() ~= onError
end

-- A gray row in Settings while another addon catches the Lua errors, since then the window shows
-- only blocked actions and warnings, which would read as "no errors" without it.
module.notice = {
    text = L.ERRORCATCHER_OTHER_HANDLER,
    description = L.ERRORCATCHER_OTHER_HANDLER_DESC,
    shown = function()
        return module.enabled and otherHandler()
    end,
}

-- The bug report ----------------------------------------------------------------------------

-- What each kind of entry is called, and its color in the window.
local KINDS = {
    error = { name = L.ERRORCATCHER_KIND_ERROR, r = 1, g = 0.25, b = 0.25 },
    blocked = { name = L.ERRORCATCHER_KIND_BLOCKED, r = 1, g = 0.5, b = 0.1 },
    warning = { name = L.ERRORCATCHER_KIND_WARNING, r = 1, g = 0.82, b = 0 },
    taint = { name = L.ERRORCATCHER_KIND_TAINT, r = 0.6, g = 0.8, b = 1 },
}

local function kindOf(entry)
    return KINDS[entry.kind] or KINDS.error
end

-- A time as a clock time if it was today, with the date if not.
local function when(stamp)
    stamp = stamp or 0
    if date("%Y-%m-%d", stamp) == date("%Y-%m-%d") then
        return date("%H:%M:%S", stamp)
    end
    return date("%Y-%m-%d %H:%M", stamp)
end

-- The other addons loaded now: an error is often theirs, or theirs and ours together.
local function otherAddOns()
    local names = {}
    if not (C_AddOns and C_AddOns.GetNumAddOns) then
        return names
    end
    for i = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(i)
        if name and name ~= ns.name and C_AddOns.IsAddOnLoaded(i) then
            local version = C_AddOns.GetAddOnMetadata(name, "Version")
            names[#names + 1] = version and version ~= "" and (name .. " " .. version) or name
        end
    end
    return names
end

-- How long ago an entry last happened ("12m ago").
local function age(entry)
    return ns.Text.Ago(time() - (entry.time or time()))
end

-- How often and when an entry happened, in one line.
local function seenText(entry)
    local count = entry.count or 1
    return format(ns.Text.Plural(L.ERRORCATCHER_META, count), count, entry.session or 0,
        when(entry.first or entry.time), when(entry.time), age(entry))
end

-- The message, stack, and locals of an entry, as lines.
local function addBody(lines, entry)
    lines[#lines + 1] = entry.message
    local any = false
    if entry.stack and entry.stack ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = L.ERRORCATCHER_STACK
        lines[#lines + 1] = entry.stack
        any = true
    end
    if entry.locals and entry.locals ~= "" then
        lines[#lines + 1] = ""
        lines[#lines + 1] = L.ERRORCATCHER_LOCALS
        lines[#lines + 1] = entry.locals
        any = true
    end
    if not any then
        lines[#lines + 1] = ""
        lines[#lines + 1] = L.ERRORCATCHER_NO_STACK
    end
    if entry.context then
        lines[#lines + 1] = ""
        lines[#lines + 1] = L.ERRORCATCHER_CONTEXT
        lines[#lines + 1] = entry.context
    end
    if entry.kind == "blocked" and not taintLogOn() then
        lines[#lines + 1] = ""
        lines[#lines + 1] = L.ERRORCATCHER_TAINT_HINT
    end
end

-- "|" is doubled so the text shows as it is, instead of as colors and icons.
local function plain(lines)
    return (concat(lines, "\n"):gsub("|", "||"))
end

-- What the window shows for an entry.
local function entryText(entry)
    local lines = {}
    addBody(lines, entry)
    return plain(lines)
end

---Everything a bug report needs about one entry: the addon and client, the modules and addons
---on, and the error itself.
local function reportText(entry)
    local gameVersion, build, _, interface = GetBuildInfo()
    local on, others = ns.ModulesOn(), otherAddOns()
    local lines = {
        format(L.ERRORCATCHER_REPORT_HEADER, ns.Metadata("Version")),
        format(L.ERRORCATCHER_REPORT_CLIENT, tostring(gameVersion), tostring(build),
            tostring(interface), GetLocale()),
        format(L.ERRORCATCHER_REPORT_DATE, date("%Y-%m-%d %H:%M:%S")),
        format(L.ERRORCATCHER_REPORT_MODULES, #on, concat(on, ", ")),
        format(L.ERRORCATCHER_REPORT_ADDONS, #others,
            #others > 0 and concat(others, ", ") or L.ERRORCATCHER_REPORT_NONE),
        "",
        kindOf(entry).name .. ". " .. seenText(entry),
        "",
    }
    addBody(lines, entry)
    return plain(lines)
end

-- The window ----------------------------------------------------------------------------------

local SESSION, LAST, ALL = "session", "last", "all"
local filter = SESSION
local list = {} -- the errors the filter shows, newest first
local selected -- the entry open on the right
local reporting = false -- whether the text box holds the bug report instead of the error

-- The latest session before this one that caught anything.
local function lastSession(data)
    local last
    for _, entry in ipairs(data.errors) do
        if entry.session < data.session and (not last or entry.session > last) then
            last = entry.session
        end
    end
    return last
end

-- The errors a filter shows, newest first.
local function filtered(which)
    local data = saved()
    local result = {}
    if not data then
        return result
    end
    local wanted = which == SESSION and data.session or which == LAST and lastSession(data)
    for i = #data.errors, 1, -1 do
        local entry = data.errors[i]
        if which == ALL or entry.session == wanted then
            result[#result + 1] = entry
        end
    end
    return result
end

local function indexOf(entry)
    for i, e in ipairs(list) do
        if e == entry then
            return i
        end
    end
end

-- What a window's text box holds (`f.shownText`, put back if it's typed in), from its top.
local function setEditText(f, text)
    f.shownText = text
    f.edit:SetText(text)
    f.edit:SetCursorPosition(0)
    f.scroll:SetVerticalScroll(0)
end

-- A window's right side (the real one's, or the Settings page's sample's): `entry`, the
-- `position`th of the `count` its list shows, or a note that there's nothing. `any` is whether
-- anything is saved, for the Clear button.
local function drawDetails(f, entry, position, count, any)
    f.hint:SetText("")
    if not entry then
        f.kind:SetText("")
        f.position:SetText("")
        f.message:SetText(L.ERRORCATCHER_NONE)
        f.meta:SetText("")
        setEditText(f, "")
        f.copy:SetEnabled(false)
    else
        local kind = kindOf(entry)
        f.kind:SetText(kind.name)
        f.kind:SetTextColor(kind.r, kind.g, kind.b)
        f.position:SetText(format(L.ERRORCATCHER_POSITION, position, count))
        f.message:SetText(shownLine(entry.message))
        f.meta:SetText(seenText(entry))
        setEditText(f, entryText(entry))
        f.copy:SetEnabled(true)
    end
    f.clear:SetEnabled(any)
end

-- The right side: the picked entry, or a note that there's nothing.
local function showDetails()
    reporting = false
    local data = saved()
    drawDetails(window, selected, selected and indexOf(selected) or 0, #list,
        data ~= nil and #data.errors > 0)
end

-- Marks a window's picked row in its list.
local function markRows(f, chosen)
    f.scrollBox:ForEachFrame(function(row)
        row.selected:SetShown(row.entry == chosen)
    end)
end

local function pick(entry)
    selected = entry
    markRows(window, selected)
    showDetails()
end

-- Beside the portrait: how many errors this session, and saved.
local function drawSummary(f, session, total)
    f.summary:SetText(format(L.ERRORCATCHER_SUMMARY, session, total))
end

local function summary()
    local data = saved()
    drawSummary(window, sessionCount(), data and #data.errors or 0)
end

-- Rebuilds the list. `follow` opens the newest error if the newest was open, so new ones show
-- at once. A bug report being copied stays put while its error stays open.
function refreshWindow(follow)
    if not (window and window:IsShown()) then
        return
    end
    local before = selected
    local wasNewest = selected == nil or selected == list[1]
    list = filtered(filter)
    if not indexOf(selected) or (follow and wasNewest) then
        selected = list[1]
    end
    window.scrollBox:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.RetainScrollPosition)
    markRows(window, selected)
    summary()
    if window.filter.GenerateMenu then
        window.filter:GenerateMenu() -- the counts in the dropdown's text
    end
    if reporting and selected == before then
        window.position:SetText(format(L.ERRORCATCHER_POSITION, indexOf(selected) or 0, #list))
        window.clear:SetEnabled(true)
    else
        showDetails()
    end
end

local function setFilter(value)
    filter = value
    selected = nil
    refreshWindow()
end

local FILTERS = {
    { SESSION, L.ERRORCATCHER_THIS_SESSION },
    { LAST, L.ERRORCATCHER_LAST_SESSION },
    { ALL, L.ERRORCATCHER_ALL },
}

-- Blizzard's dropdown for the session filter, with how many errors each shows. Probe:
-- WowStyle1DropdownTemplate is Mainline's; without it, a button that steps through the choices.
-- With `sample` (the Settings page's), its counts are `sample(which)`'s and it takes no mouse:
-- it stands for no saved errors and no filter.
local function newFilter(parent, sample)
    local count = sample or function(which)
        return #filtered(which)
    end
    local dropdown = ns.SettingsKit.NewDropdown(parent, 180, function()
        local list = {}
        for i, choice in ipairs(FILTERS) do
            list[i] = { choice[1], format(L.ERRORCATCHER_FILTER, choice[2], count(choice[1])) }
        end
        return list
    end, function()
        return sample and SESSION or filter
    end, setFilter, function()
        local b = ns.Frames.Button(parent, FILTERS[1][2], 180)
        b:SetScript("OnClick", function(self)
            for i, choice in ipairs(FILTERS) do
                if choice[1] == filter then
                    local nextChoice = FILTERS[i % #FILTERS + 1]
                    self:SetText(nextChoice[2])
                    setFilter(nextChoice[1])
                    return
                end
            end
        end)
        return b
    end)
    if sample and dropdown then
        dropdown:EnableMouse(false)
    end
    return dropdown
end

local newInset, rowTexture = ns.Frames.Inset, ns.Frames.RowTexture

local ROW_HEIGHT = 38

local pickSample -- a click on a row of the Settings page's sample (set with the sample, below)

-- A row's parts, and its click, which picks its entry: in the window, or for a sample's row (the
-- Settings page's), in the sample, whose entries are made up and saved nowhere.
local function buildRow(row, sample)
    row.selected = rowTexture(row, "BACKGROUND", "Options_List_Active", 1, 0.82, 0, 0.15)
    row:SetHighlightTexture(rowTexture(row, "HIGHLIGHT", "Options_List_Hover", 1, 1, 1, 0.08))
    row.kind = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.kind:SetPoint("TOPLEFT", 8, -6)
    row.info = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.info:SetPoint("TOPRIGHT", -6, -6)
    row.message = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.message:SetPoint("BOTTOMLEFT", 8, 6)
    row.message:SetPoint("BOTTOMRIGHT", -6, 6)
    row.message:SetJustifyH("LEFT")
    row.message:SetWordWrap(false)
    row:SetScript("OnClick", function(self)
        if sample then
            pickSample(self.entry)
        else
            pick(self.entry)
        end
    end)
end

-- A row drawn for `entry`, marked while it's `chosen`.
local function drawRow(row, entry, chosen)
    row.entry = entry
    local kind = kindOf(entry)
    row.kind:SetText(kind.name)
    row.kind:SetTextColor(kind.r, kind.g, kind.b)
    row.info:SetText(format(L.ERRORCATCHER_ROW_INFO, entry.count or 1, age(entry)))
    row.message:SetText(shownLine(entry.message))
    row.selected:SetShown(entry == chosen)
end

local function initRow(row, entry)
    if not row.kind then
        buildRow(row)
    end
    drawRow(row, entry, selected)
end

local sampleChosen -- the entry picked in the Settings page's sample

local function initSampleRow(row, entry)
    if not row.kind then
        buildRow(row, true)
    end
    drawRow(row, entry, sampleChosen)
end

local LIST_WIDTH = 270

-- The list of errors: Blizzard's sunken box `width` wide, and a scroll box of rows in it drawn
-- by `init`. The caller places the box. Returns it and the scroll box.
local function newList(parent, init, width)
    local listInset = newInset(parent)
    listInset:SetWidth(width)
    local scrollBox = CreateFrame("Frame", nil, listInset, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 3, -3)
    scrollBox:SetPoint("BOTTOMRIGHT", -18, 3)
    local scrollBar = CreateFrame("EventFrame", nil, listInset, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, -2)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 2)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW_HEIGHT)
    view:SetElementInitializer("Button", init)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
    return listInset, scrollBox
end

-- Puts the bug report in the text box, selected, so Ctrl+C copies it. Addons can't write to the
-- clipboard themselves.
local function copyReport()
    if not selected then
        return
    end
    setEditText(window, reportText(selected))
    reporting = true
    window.edit:SetFocus()
    window.edit:HighlightText()
    window.hint:SetText(L.ERRORCATCHER_COPY_HINT)
end

-- Named so Escape can close it (ns.Frames.CloseOnEscape).
local WINDOW_NAME = "ForeverPlusPlusErrorCatcher"

-- What's inside a window's frame `f`: the real window's, or with `sample` the Settings page's
-- sample's (made smaller, its list `listWidth` wide), whose list draws made-up entries and whose
-- dropdown and buttons are drawn but do nothing. `sample` is the dropdown's counts there (see
-- newFilter).
local function buildWindow(f, listWidth, sample)
    -- Beside the portrait: how many errors, and which sessions the list shows.
    f.summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.summary:SetPoint("TOPLEFT", 66, -38)
    f.filter = newFilter(f, sample)
    f.filter:SetPoint("TOPRIGHT", -12, -31)

    -- The list, on the left.
    local listInset, scrollBox = newList(f, sample and initSampleRow or initRow, listWidth)
    listInset:SetPoint("TOPLEFT", 4, -60)
    listInset:SetPoint("BOTTOMLEFT", 4, 28)
    f.scrollBox = scrollBox

    -- The picked error, on the right.
    local details = f.Inset or newInset(f)
    details:ClearAllPoints()
    details:SetPoint("TOPLEFT", listInset, "TOPRIGHT", 2, 0)
    details:SetPoint("BOTTOMRIGHT", -6, 28)

    f.kind = details:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.kind:SetPoint("TOPLEFT", 12, -10)
    f.position = details:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.position:SetPoint("TOPRIGHT", -12, -12)
    f.message = details:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.message:SetPoint("TOPLEFT", f.kind, "BOTTOMLEFT", 0, -6)
    f.message:SetPoint("RIGHT", -12, 0)
    f.message:SetJustifyH("LEFT")
    f.message:SetMaxLines(3)
    f.meta = details:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.meta:SetPoint("TOPLEFT", f.message, "BOTTOMLEFT", 0, -6)
    f.meta:SetPoint("RIGHT", -12, 0)
    f.meta:SetJustifyH("LEFT")

    local line = details:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 1, 1, 0.1)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", f.meta, "BOTTOMLEFT", 0, -8)
    line:SetPoint("RIGHT", -12, 0)

    local scroll = CreateFrame("ScrollFrame", nil, details, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", line, "BOTTOMLEFT", -4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -28, 6)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject("ChatFontNormal")
    edit:SetTextInsets(4, 4, 4, 4)
    edit:SetWidth(440)
    edit:SetScript("OnEscapePressed", function()
        f:Hide()
    end)
    -- Selected on click, ready for Ctrl+C.
    -- Not edit.HighlightText itself: the script's extra arguments would become its range.
    edit:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
    end)
    -- Read only: typing puts the text back.
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(f.shownText or "")
            self:HighlightText()
        end
    end)
    -- The sample's text is only to look at: no focus, no selecting.
    if sample then
        edit:EnableMouse(false)
    end
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnSizeChanged", function(_, width)
        edit:SetWidth(width)
    end)
    f.edit, f.scroll = edit, scroll

    -- The strip at the bottom.
    f.clear = ns.Frames.Button(f, L.ERRORCATCHER_CLEAR, 110, not sample and confirmClear or nil)
    f.clear:SetPoint("BOTTOMLEFT", 4, 4)
    f.copy = ns.Frames.Button(f, L.ERRORCATCHER_COPY, 140, not sample and copyReport or nil)
    f.copy:SetPoint("BOTTOMRIGHT", -6, 4)
    f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontGreenSmall")
    f.hint:SetPoint("RIGHT", f.copy, "LEFT", -10, 0)
end

local function newWindow()
    local f = ns.Frames.PortraitWindow(WINDOW_NAME, L.ERRORCATCHER_TITLE, {
        width = 780,
        height = 500,
        layout = function() return module.db.layout end,
    })
    window = f
    buildWindow(f, LIST_WIDTH)
    f:Hide()
    return f
end

-- The Settings page's preview: the window in small, a second one built by the same code
-- (buildWindow, drawn by drawRow, drawDetails, and drawSummary), with made-up entries kept
-- nowhere, one of each kind the window lists: another addon's Lua error caught three times, with
-- its stack and locals, a blocked action with what was going on, a Lua warning, and a taint
-- Taint Watcher found. The error is open at first; a click on a row opens that one, in the sample.
-- Smaller than the window, so the frame stage needn't shrink its text much to fit it.
local SAMPLE_WIDTH, SAMPLE_HEIGHT, SAMPLE_LIST = 460, 290, 190

-- Made-up debugging text, as the game words it: English in every language, as SAMPLE_ERROR is.
local SAMPLE_STACK = "[Interface/AddOns/MyAddon/Main.lua]:42: in function 'UpdateBar'\n"
    .. "[Interface/AddOns/MyAddon/Main.lua]:17: in function <Interface/AddOns/MyAddon/Main.lua:15>"
local SAMPLE_LOCALS = "self = MyAddonBar {\n 0 = <userdata>\n}\nvalue = nil"
local SAMPLE_WARNING = "Interface/AddOns/MyAddon/Main.xml:12 Couldn't find inherited node \"MyAddonTemplate\""
local SAMPLE_TAINT = "Tainted: QuestMapFrame.questID, written by MyAddon."

local sampleFrame -- the sample's window, once built
local sampleEntries -- its entries, newest first, made when it's first drawn

-- The entries, their times from now.
local function newSampleEntries()
    local now = time()
    local none = L.ERRORCATCHER_CONTEXT_NONE
    local context = concat({
        format(L.ERRORCATCHER_BLOCKED_OTHER, "MyAddon"),
        format(L.ERRORCATCHER_CONTEXT_COMBAT, L.ERRORCATCHER_CONTEXT_YES),
        format(L.ERRORCATCHER_CONTEXT_INSTANCE, none),
        format(L.ERRORCATCHER_CONTEXT_MOUSE, "MultiBarBottomLeftButton3"),
        format(L.ERRORCATCHER_CONTEXT_MENUS, none),
    }, "\n")
    return {
        { kind = "error", message = SAMPLE_ERROR, stack = SAMPLE_STACK, locals = SAMPLE_LOCALS,
            count = 3, session = 12, first = now - 400, time = now - 90 },
        { kind = "taint", message = SAMPLE_TAINT, context = context, count = 1, session = 12,
            first = now - 240, time = now - 240 },
        { kind = "blocked", message = format(L.ERRORCATCHER_BLOCKED, "ADDON_ACTION_BLOCKED", "MyAddon",
            "CastSpellByName()"), context = context, count = 1, session = 12, first = now - 600,
            time = now - 600 },
        { kind = "warning", message = SAMPLE_WARNING, count = 1, session = 12, first = now - 900,
            time = now - 900 },
    }
end

-- Opens `entry` on the sample's right side and marks its row.
local function showSample(entry)
    local f = sampleFrame
    sampleChosen = entry
    local position = 0
    for i, each in ipairs(sampleEntries) do
        if each == entry then
            position = i
        end
    end
    markRows(f, entry)
    drawDetails(f, entry, position, #sampleEntries, true)
end

pickSample = function(entry)
    if sampleFrame and entry then
        showSample(entry)
    end
end

module.preview = {
    stage = "frame",
    side = true, -- a tall window: beside the options where the page has the room
    build = function(parent)
        local f = ns.Frames.PortraitFrame(parent, L.ERRORCATCHER_TITLE)
        f:SetSize(SAMPLE_WIDTH, SAMPLE_HEIGHT)
        -- Only to look at: its close button closes nothing.
        if f.CloseButton then
            f.CloseButton:EnableMouse(false)
        end
        sampleFrame = f
        sampleEntries = newSampleEntries()
        sampleChosen = sampleEntries[1]
        -- Every entry is this session's: none in the one before.
        buildWindow(f, SAMPLE_LIST, function(which)
            return which == LAST and 0 or #sampleEntries
        end)
        return f
    end,
    paint = function(stage)
        local f = stage.sample
        drawSummary(f, #sampleEntries, #sampleEntries)
        f.scrollBox:SetDataProvider(CreateDataProvider(sampleEntries))
        if f.filter.GenerateMenu then
            f.filter:GenerateMenu()
        end
        showSample(sampleChosen)
    end,
}

local function toggleWindow()
    if window and window:IsShown() then
        window:Hide()
        return
    end
    if not window then
        newWindow()
    end
    window:Show()
    selected = nil
    refreshWindow()
end

-- The module ----------------------------------------------------------------------------------

-- What the minimap button reads and opens, through ns.Errors, while the module is on.
local provider = {
    session = sessionCount,
    saved = function()
        local data = saved()
        return data and #data.errors or 0
    end,
    toggle = toggleWindow,
    clearSession = clearSession,
    clearAll = confirmClear,
    -- What Taint Watcher found: an entry like a blocked action's, with what was going on.
    report = function(message)
        if not allowed() then
            return
        end
        local ok, context = pcall(blockedContext)
        catch({ kind = "taint", message = message, context = ok and context or nil, time = time() })
    end,
}

module.options = {
    ns.Sounds.Option("sound", { description = L.ERRORCATCHER_SOUND_DESC, added = "1.3.1" }),
    {
        key = "taintLog", name = L.ERRORCATCHER_TAINT_LOG, description = L.ERRORCATCHER_TAINT_LOG_DESC,
        cvar = "taintLog", added = "1.5.0", debug = true, debugSection = L.DEBUG_SECTION_DIAGNOSTICS,
    },
    ns.ChatOption({ description = L.ERRORCATCHER_CHAT_DESC }),
}

-- Picking a sound plays it, so the player knows what they picked.
function module:OnOptionChanged(key)
    if key == "sound" then
        playSound()
    end
end

module.actions = {
    {
        name = L.ERRORCATCHER_SHOW,
        button = L.ERRORCATCHER_SHOW_BUTTON,
        description = L.ERRORCATCHER_SHOW_DESC,
        fn = toggleWindow,
    },
    {
        name = L.ERRORCATCHER_CLEAR_NAME,
        button = L.ERRORCATCHER_CLEAR,
        description = L.ERRORCATCHER_CLEAR_DESC,
        confirm = L.ERRORCATCHER_CLEAR_CONFIRM,
        key = "ERRORCATCHER_CLEAR",
        fn = clear,
    },
}

-- Raises a Lua error on purpose, to see what catches it. On the next frame, so it goes to the
-- error handler on its own instead of out of the Settings button's click.
local function testError()
    C_Timer.After(0, function()
        error(L.ERRORCATCHER_TEST_MESSAGE)
    end)
end

-- In the Debug module's settings (Settings/Debug.lua). Works with the module off too, to see
-- Blizzard's handler.
module.debugActions = {
    {
        name = L.ERRORCATCHER_TEST,
        button = L.ERRORCATCHER_TEST_BUTTON,
        description = L.ERRORCATCHER_TEST_DESC,
        fn = testError,
        whileOff = true,
        -- A check that runs: does an error reach the catcher (or Blizzard's window)?
        debugSection = L.DEBUG_SECTION_TOOLS,
    },
}

-- An event this client may not have: RegisterEvent can raise an error for an unknown one.
local function listen(event, fn)
    if ns.HasEvent(event) then
        module:On(event, fn)
    end
end

function module:OnLoad()
    local data = self.db.saved
    data.session = data.session + 1
    if self.db.enabled then
        return -- OnEnable saves what's pending
    end
    -- Off: give the handler back, with what it missed while the addons loaded.
    if geterrorhandler() == onError then
        seterrorhandler(previous)
    end
    for _, entry in ipairs(pending) do
        pcall(previous, entry.message)
    end
    pending = {}
end

-- Blizzard's "blocked from an action" popup, which offers to turn the addon off. Left to the addon
-- that has the error handler (module.notice says so), like Blizzard's error window.
local function onPopup(which)
    if which == "ADDON_ACTION_FORBIDDEN" and not otherHandler() then
        ns.ClosePopup(which)
    end
end

-- Blizzard's error window, which still opens for Lua warnings. With the controller interface on
-- it's left up: it tells the controller's focus manager as it shows (Blizzard_ScriptErrorsFrame),
-- and hidden from here that would be left believing it's still open.
local function onErrorWindow(frame)
    if not otherHandler() and not gamepadUI() then
        frame:Hide()
    end
end

function module:OnEnable()
    local current = geterrorhandler()
    if current ~= onError then
        previous = current
        seterrorhandler(onError)
    end
    listen("ADDON_ACTION_BLOCKED", onBlocked)
    listen("ADDON_ACTION_FORBIDDEN", onBlocked)
    self:Hook("DisplayInterfaceActionBlockedMessage", onBlockedMessage)
    self:Hook(ChatFrameUtil, "AddSystemMessage", onSystemMessage)
    listen("LUA_WARNING", onWarning)
    if StaticPopup_Hide then
        self:Hook("StaticPopup_Show", onPopup)
    end
    self:HookScript(ScriptErrorsFrame, "OnShow", onErrorWindow)
    watchControllerState()

    if #pending > 0 then
        local count = #pending
        for _, entry in ipairs(pending) do
            store(entry, false)
        end
        pending = {}
        self:Print(format(L.ERRORCATCHER_CAUGHT_LOADING, count))
    end
    ns.Errors.Provide(provider)
end

function module:OnDisable()
    if geterrorhandler() == onError then
        seterrorhandler(previous)
    end
    ns.Errors.Provide(nil)
    if window then
        window:Hide()
    end
end

-- Only while the module is on: Core says so otherwise.
ns.AddCommand("errors", "", L.ERRORCATCHER_COMMAND, toggleWindow, "ErrorCatcher")

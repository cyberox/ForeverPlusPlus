-- Chat Window's Keep Chat Visible (a module of its own, PersistentChat, up to 1.10.0): keeps chat
-- text on screen longer, or for good. Blizzard fades each window's lines out after a while: two
-- minutes, set once as the window loads (ChatFrameMixin:OnLoad's SetTimeVisible(120)), with no
-- setting or CVar of the game's for it on Forever (Gethe's forever branch, 2026-12-09). Keep For
-- sets each window's own time, or at its last step stops the fading as this part always did, and
-- gives each window's fading and time back when the part stops.
local _, ns = ...

local ipairs, setmetatable = ipairs, setmetatable

local L = ns.L
local Chat = ns.Chat

local ALWAYS = 610 -- Keep For's last step, one past 10 minutes: the text never fades

local module = ns.modules.ChatWindow:NewPart({
    key = "keepVisible", name = L.PERSISTENTCHAT_TITLE, description = L.PERSISTENTCHAT_DESC,
}, {
    keepVisibleFor = ALWAYS,
})

---Keep For's label: seconds under a minute, minutes when whole, else minutes and seconds.
---@param seconds number
---@return string
local function forLabel(seconds)
    if seconds >= ALWAYS then
        return L.PERSISTENTCHAT_ALWAYS
    elseif seconds < 60 then
        return ns.Text.Seconds(seconds)
    elseif seconds % 60 == 0 then
        return ns.Text.Minutes(seconds / 60)
    end
    return ns.Text.Clock(seconds)
end

module:AddOptions({
    { key = "keepVisibleFor", name = L.PERSISTENTCHAT_FOR, description = L.PERSISTENTCHAT_FOR_DESC,
        added = "2.0.0", min = 10, max = ALWAYS, step = 10, format = forLabel },
})

-- Each window's own fading and time before we changed them, to give back.
local original = setmetatable({}, { __mode = "k" }) -- frame -> { fading, time }

---Keeps a window's text on screen as Keep For says.
---@param frame table
local function apply(frame)
    if not (frame.SetFading and frame.GetFading) then
        return
    end
    if original[frame] == nil then
        original[frame] = {
            fading = frame:GetFading() and true or false,
            time = frame.GetTimeVisible and frame:GetTimeVisible() or nil,
        }
    end
    local seconds = module.db.keepVisibleFor or ALWAYS
    if seconds >= ALWAYS or not frame.SetTimeVisible then
        frame:SetFading(false)
    else
        frame:SetTimeVisible(seconds)
        frame:SetFading(true)
    end
end

-- The sample window's lines kept on screen After a While, as a real window's: the stage fades
-- them while the window fades. A time short of Always fades them as the game does.
module.preview = {
    stage = "chat",
    situations = { "aged" },
    paint = function(stage, on)
        if on and (module.db.keepVisibleFor or ALWAYS) >= ALWAYS then
            apply(stage.window)
        end
    end,
}

function module:OnEnable()
    -- A window that was reset or added later starts with Blizzard's fading. Leaving chat with a
    -- gamepad turns fading back on (FloatingChatFrameMixin:UnfocusGamepad), on each window's copy.
    Chat.EachWindow(self, function(frame)
        apply(frame)
        self:Hook(frame, "UnfocusGamepad", apply)
    end)
end

function module:OnOptionChanged(key)
    if key == "keepVisibleFor" then
        for _, frame in ipairs(Chat.Frames()) do
            apply(frame)
        end
    end
end

function module:OnDisable()
    for _, frame in ipairs(Chat.Frames()) do
        local was = original[frame]
        if was then
            if was.time and frame.SetTimeVisible then
                frame:SetTimeVisible(was.time)
            end
            frame:SetFading(was.fading)
            original[frame] = nil
        end
    end
end

-- Chat Window's Keep Chat Visible (a module of its own, PersistentChat, up to 1.10.0): keeps chat
-- text on screen. Blizzard fades each window's lines out after a while; this turns that off per
-- window and gives the window's own setting back when the part stops.
local _, ns = ...

local ipairs, setmetatable = ipairs, setmetatable

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatWindow:NewPart({
    key = "keepVisible", name = L.PERSISTENTCHAT_TITLE, description = L.PERSISTENTCHAT_DESC,
})

-- Whether each window faded before we changed it, to give back.
local original = setmetatable({}, { __mode = "k" })

---Stops a window's text fading out.
---@param frame table
local function apply(frame)
    if not (frame.SetFading and frame.GetFading) then
        return
    end
    if original[frame] == nil then
        original[frame] = frame:GetFading() and true or false
    end
    frame:SetFading(false)
end

-- The sample window's lines kept on screen After a While, as a real window's: the stage fades
-- them while the window fades.
module.preview = {
    stage = "chat",
    situations = { "aged" },
    paint = function(stage, on)
        if on then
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

function module:OnDisable()
    for _, frame in ipairs(Chat.Frames()) do
        local fading = original[frame]
        if fading ~= nil then
            frame:SetFading(fading)
            original[frame] = nil
        end
    end
end

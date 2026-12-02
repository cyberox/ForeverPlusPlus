-- Chat Edit Box's Edit Box on Top: the box chat is typed in sits above its chat window's tabs instead of under
-- the window.
--
-- Each window's edit box (`frame.editBox`) is anchored once, in FloatingChatFrame.xml, under its
-- window: nothing of Blizzard's moves it afterwards, so its place is ours to change and to give
-- back. It goes above the window's background, which the tabs stand on (FCF_SetTabPosition) and
-- which already reaches over the Combat Log's bar of filter buttons, as wide as it was: the
-- background's width and one more to the right. The anchors it had are kept to put back, so one
-- another addon had moved returns to where that addon left it.
-- (wow-ui-source's `forever` branch, read 2026-11-24.)
--
-- The main chat window is also let down to the bottom of the screen (Chat.SetMargin). Edit Mode
-- keeps 32 under it for the edit box, so with the box gone from there the window stopped short of
-- the bottom for nothing (a CurseForge comment). The room Edit Mode keeps above, 60 for the tabs,
-- is already enough for the box: it ends 57 over the window.
local _, ns = ...

local ipairs, setmetatable = ipairs, setmetatable

local L = ns.L
local Chat = ns.Chat
local Frames = ns.Frames

local module = ns.modules.EditBoxOnTop:NewPart({
    key = "onTop", name = L.EDITBOXONTOP_TITLE, description = L.EDITBOXONTOP_DESC,
})

-- How far above the background's top the box's bottom goes: past the tabs, which are 32 high but
-- drawn in the lower 24 or so, less the few empty pixels at the bottom of the box's own art.
local ABOVE = 22

-- The anchors each edit box had before we moved it, to give back.
local original = setmetatable({}, { __mode = "k" })

---Moves a window's edit box above its tabs.
---@param frame table a chat window
local function apply(frame)
    local box, background = frame.editBox, frame.Background
    if not (box and background and box.GetNumPoints) then
        return
    end
    if not original[box] then
        original[box] = Frames.GetPoints(box)
    end
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", background, "TOPLEFT", -3, ABOVE)
    box:SetPoint("BOTTOMRIGHT", background, "TOPRIGHT", 1, ABOVE)
end

-- Chat Edit Box's preview, here since this part moves the box: the sample window's box above its
-- tabs, and at full strength with Undimmed Edit Box. The stage puts it back before each paint.
local chatEditBox = ns.modules.EditBoxOnTop
chatEditBox.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        if ns.PartOn(chatEditBox, "onTop") then
            apply(stage.window)
        end
        if ns.PartOn(chatEditBox, "undimmed") then
            stage.window.editBox:SetAlpha(1)
        end
    end,
}

function module:OnEnable()
    -- Also a window added later: one made for a whisper, or one a reset brings back.
    Chat.EachWindow(self, apply)
    -- The main window down to the bottom of the screen: its background on the edge.
    Chat.SetMargin("bottom", Chat.MARGIN.bottom)
end

function module:OnDisable()
    Chat.SetMargin("bottom", nil)
    for _, frame in ipairs(Chat.Frames()) do
        local box = frame.editBox
        local points = box and original[box]
        if points then
            original[box] = nil
            if points[1] then
                Frames.SetPoints(box, points)
            end
        end
    end
end

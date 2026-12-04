-- Quest Details' Gray Quest Icons: at a quest giver, a quest the player has taken but not finished
-- shows a gray ?, as original Classic showed it, instead of the ellipsis Forever shows (issue #67).
--
-- Blizzard picks the icon in QuestUtil.GetQuestIconActive (Blizzard_FrameXMLUtil, Mainline
-- QuestUtils.lua in wow-ui-source's forever branch): a finished quest gets the file
-- Interface\GossipFrame\ActiveQuestIcon, the yellow ?, and one still in progress the atlas
-- SideInProgressquesticon (or the repeatable, campaign, ... kinds of it), the ellipsis. Both quest
-- giver lists call it: the gossip window's active quest buttons in their Setup, and the older
-- greeting window in QuestFrameGreetingPanel_OnShow.
--
-- Blizzard's icon is left as it is, only made invisible (SetAlpha), and a texture of ours shows
-- the yellow ? grayed in its place. The ? is drawn at the size and spot Blizzard gives its file
-- icons: 16 by 16, from the icon's left edge.
local _, ns = ...

local setmetatable, type, select, ipairs = setmetatable, type, select, ipairs

local L = ns.L

local module = ns.modules.QuestDetails:NewPart({
    key = "grayIcons", name = L.GRAYQUESTICONS_TITLE, description = L.GRAYQUESTICONS_DESC,
    added = "2.0.0",
}, {
    grayIcons = false,
})

-- Blizzard's ? for a quest ready to hand in (QuestUtil.GetQuestIconActive's file).
local TURN_IN_ICON = "Interface\\GossipFrame\\ActiveQuestIcon"
local SIZE = 16

-- Our ? on each of Blizzard's buttons, and the buttons whose icon we made invisible, kept apart
-- from Blizzard's frames.
local marks = setmetatable({}, { __mode = "k" })
local hidden = setmetatable({}, { __mode = "k" })

local function markFor(button, icon)
    local mark = marks[button]
    if not mark then
        mark = button:CreateTexture(nil, "ARTWORK")
        mark:SetTexture(TURN_IN_ICON)
        mark:SetDesaturated(true)
        mark:SetSize(SIZE, SIZE)
        mark:SetPoint("LEFT", icon, "LEFT")
        marks[button] = mark
    end
    return mark
end

---Shows our gray ? over a quest button's icon, or Blizzard's icon again.
---@param button table a quest giver list's button, with Blizzard's `Icon`
---@param inProgress boolean whether its quest is taken and not finished
local function apply(button, inProgress)
    local icon = button and button.Icon
    if not icon then
        return
    end
    if inProgress and module.enabled then
        markFor(button, icon):Show()
        icon:SetAlpha(0)
        hidden[button] = true
    else
        if marks[button] then
            marks[button]:Hide()
        end
        if hidden[button] then
            icon:SetAlpha(1)
            hidden[button] = nil
        end
    end
end

-- A gossip quest's info says whether it's finished; when it doesn't, the quest log does, as
-- Blizzard asks its quest cache.
local function inProgress(info)
    if type(info) ~= "table" then
        return false
    end
    local complete = info.isComplete
    if complete == nil and info.questID and C_QuestLog.IsComplete then
        complete = C_QuestLog.IsComplete(info.questID)
    end
    return not complete
end

-- Its preview: the quest giver's list Quest Levels' preview draws (Lib/PreviewWindow.lua), the
-- quest taken and not finished with the gray ?. The page shows that preview, under Quest Levels.
module.preview = {
    stage = "window", kind = "gossip", title = ns.Previews.GiverTitle, rows = ns.Previews.GiverQuests,
    tab = L.QUESTGIVERS_TITLE,
    paint = function(stage, on)
        for _, row in ipairs(stage.rows) do
            apply(row, on and row.spec.active and inProgress(row.info) or false)
        end
    end,
}

-- The gossip window (most NPCs): runs after Blizzard set the button's icon.
local function markGossipButton(button, info)
    apply(button, inProgress(info))
end

-- Every quest button the gossip window shows now, for turning on and off.
local function markGossip()
    local panel = GossipFrame and GossipFrame.GreetingPanel
    local box = panel and panel.ScrollBox
    if not (box and box.ForEachFrame) then
        return
    end
    box:ForEachFrame(function(button)
        local data = button.GetElementData and button:GetElementData()
        if data and data.buttonType == GOSSIP_BUTTON_TYPE_ACTIVE_QUEST then
            apply(button, inProgress(data.info))
        end
    end)
end

-- The older greeting window. Its buttons are pooled for both kinds of quest, so an available
-- quest's button gets Blizzard's icon back too.
local function markGreeting()
    local panel = QuestFrameGreetingPanel
    local pool = panel and panel.titleButtonPool
    if not pool then
        return
    end
    for button in pool:EnumerateActive() do
        local active = button.isActive == 1 and GetActiveTitle
        local complete = active and select(2, GetActiveTitle(button:GetID()))
        apply(button, active and not complete or false)
    end
end

function module:OnEnable()
    -- Mainline's active quest buttons call this shared method by name, after their icon is set.
    self:Hook(GossipSharedActiveQuestButtonMixin, "Setup", markGossipButton)
    if QuestFrameGreetingPanel then
        -- The panel's script holds the function it had at load, and Blizzard also calls the
        -- global itself, so both are hooked.
        self:HookScript(QuestFrameGreetingPanel, "OnShow", markGreeting)
        self:Hook("QuestFrameGreetingPanel_OnShow", markGreeting)
    end
    markGossip()
    markGreeting()
end

-- Hooks stop by themselves; the lists showing now get Blizzard's icons back.
function module:OnDisable()
    markGossip()
    markGreeting()
end

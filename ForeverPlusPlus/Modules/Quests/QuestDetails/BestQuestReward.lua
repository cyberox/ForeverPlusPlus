-- Quest Details' Best Quest Reward (a module of its own, BestQuestReward, up to 1.10.0): puts a
-- small gold coin on the quest reward choice that sells to a vendor for the most (sell price times
-- how many you get), in the quest window and the quest's details on the map. It only marks; the choice is still yours. Rewards that tie for the most are all
-- marked, and nothing is marked when every choice sells for the same or for nothing.
--
-- The reward buttons are Blizzard's (QuestInfo_Display fills them, both for a quest giver and the
-- quest log; Lib/ItemButtons.lua walks them). Our coin is our own texture on the button's icon;
-- nothing is written onto Blizzard's frames.
local _, ns = ...

local _G, ipairs, select, type, floor = _G, ipairs, select, type, math.floor
local C_Item, CreateFrame, GameTooltip = C_Item, CreateFrame, GameTooltip

local L = ns.L
local ItemButtons = ns.ItemButtons

local module = ns.modules.QuestDetails:NewPart({
    key = "bestQuestReward", name = L.BESTQUESTREWARD_TITLE, description = L.BESTQUESTREWARD_DESC,
    section = L.BESTQUESTREWARD_TITLE,
}, {
    -- Where the coin sits on a reward's icon. Bottom left: Upgrade Arrows' arrow is top left on the
    -- same buttons by default and the stack count is bottom right, so the coin covers neither.
    corner = "BOTTOMLEFT",
})
-- The Corner every mark on an icon has, with the row every mark has for a corner another takes:
-- Upgrade Arrows marks the same reward buttons, in the same corner by default, while it marks
-- quest rewards.
module:AddOptions({
    ItemButtons.CornerOption({
        description = L.BESTQUESTREWARD_CORNER_DESC, added = "1.6.0",
        conflicts = ItemButtons.MarkCorner(module, {
            key = "corner", marks = { gear = true }, place = "quests", since = "1.6.0",
        }),
    }),
})

-- How far past the icon's corner the coin hangs (a negative padding pushes it out).
local COIN_OUT = -3

local COIN_TEXTURE = "Interface\\MoneyFrame\\UI-GoldIcon"
local COIN_SIZE = 16

-- Our coin on a reward button, by its icon.
local coins = ItemButtons.Overlays(function(button)
    local coin = button:CreateTexture(nil, "OVERLAY", nil, 7)
    coin:SetTexture(COIN_TEXTURE)
    coin:SetSize(COIN_SIZE, COIN_SIZE)
    return coin -- placed each time it's shown, in the corner picked
end)
local waiting -- the rewards frame whose items weren't cached, until GET_ITEM_INFO_RECEIVED

-- How many of the choice you get and its item ID, from the quest log or the quest giver.
local function choiceInfo(index, link, questLog)
    local count, itemID
    if questLog then
        if _G.GetQuestLogChoiceInfo then
            count, _, _, itemID = select(3, _G.GetQuestLogChoiceInfo(index))
        end
    elseif _G.GetQuestItemInfo then
        count, _, _, itemID = select(3, _G.GetQuestItemInfo("choice", index))
    end
    if type(itemID) ~= "number" and link then
        itemID = C_Item.GetItemInfoInstant(link)
    end
    if type(count) ~= "number" or count < 1 then
        count = 1
    end
    return count, itemID
end

-- What the choice sells for in all, or nil while its item isn't cached (asked for meanwhile).
local function choiceValue(choice)
    local count, itemID = choiceInfo(choice.index, choice.link, choice.questLog)
    if not itemID then
        return nil
    end
    local price = ns.Prices.Vendor(itemID)
    if not price then
        C_Item.RequestLoadItemDataByID(itemID)
        return nil
    end
    return price * count
end

-- The most the choices sell for, or nil when none stands out: every one the same, or nothing.
local function bestValue(values)
    local best, lowest = 0, nil
    for _, value in ipairs(values) do
        if value > best then
            best = value
        end
        if not lowest or value < lowest then
            lowest = value
        end
    end
    if best <= 0 or best == lowest then
        return nil
    end
    return best
end

-- Each of the reward buttons that sells for `best` gets the coin, in the corner picked.
local function markBest(buttons, values, best)
    for i, button in ipairs(buttons) do
        local coin = coins:Set(button, values[i] == best)
        if coin then
            ItemButtons.PlaceInCorner(coin, ItemButtons.RewardIcon(button), module.db.corner, COIN_OUT)
        end
    end
end

local function update(rewardsFrame)
    -- The item choices among the frame's buttons (currency choices have no sell price).
    local choices = {}
    local walked = ItemButtons.EachRewardChoice(rewardsFrame, function(button, index, link, questLog)
        choices[#choices + 1] = { button = button, index = index, link = link, questLog = questLog }
    end, coins)
    if not walked then
        return
    end
    waiting = nil
    if #choices < 2 then
        return
    end
    local values, buttons = {}, {}
    for i, choice in ipairs(choices) do
        local value = choiceValue(choice)
        if not value then
            -- Mark nothing until every choice's price is known, then look again.
            waiting = rewardsFrame
            return
        end
        values[i], buttons[i] = value, choice.button
    end
    local best = bestValue(values)
    if best then
        markBest(buttons, values, best)
    end
end

-- The preview -------------------------------------------------------------------------------------
-- On the part's page: three reward choices as the quest window lays them out, two to a row, each
-- a look-alike of Blizzard's reward button (QuestInfoRewardItemCodeTemplate's icon, name frame,
-- and name; plain frames, not the template), and the coin on the one that sells for the most, by
-- the same choice and the same marking as the real ones. The items are real, so is what a vendor
-- pays for them; until the client has them all, nothing is marked, as in the quest window.
local SAMPLE = {
    { id = ns.Previews.ITEM.reaper },
    { id = ns.Previews.ITEM.helm },
    { id = ns.Previews.ITEM.potion, count = 5 },
}
local REWARD_WIDTH, REWARD_HEIGHT, REWARD_GAP = 147, 41, 4 -- Blizzard's reward buttons, and their gap

local function newSampleReward(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(REWARD_WIDTH, REWARD_HEIGHT)
    button.Icon = button:CreateTexture(nil, "BACKGROUND")
    button.Icon:SetSize(39, 39)
    button.Icon:SetPoint("TOPLEFT")
    button.Count = button:CreateFontString(nil, "BORDER", "NumberFontNormal")
    button.Count:SetPoint("BOTTOMRIGHT", button.Icon, "BOTTOMRIGHT", -5, 2)
    local nameFrame = button:CreateTexture(nil, "BACKGROUND")
    nameFrame:SetTexture("Interface\\QuestFrame\\UI-QuestItemNameFrame")
    nameFrame:SetSize(128, 64)
    nameFrame:SetPoint("LEFT", button.Icon, "RIGHT", -10, 0)
    button.Name = button:CreateFontString(nil, "BORDER", "GameFontHighlight")
    button.Name:SetSize(90, 36)
    button.Name:SetPoint("LEFT", nameFrame, "LEFT", 15, 0)
    button.Name:SetJustifyH("LEFT")
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.itemID)
    end)
    button:SetScript("OnLeave", _G.GameTooltip_Hide)
    return button
end

module.preview = {
    stage = "frame",
    build = function(parent)
        local holder = CreateFrame("Frame", nil, parent)
        holder:SetSize(REWARD_WIDTH * 2 + REWARD_GAP, REWARD_HEIGHT * 2 + REWARD_GAP)
        holder.buttons = {}
        for i, sample in ipairs(SAMPLE) do
            local button = newSampleReward(holder)
            local column, row = (i - 1) % 2, floor((i - 1) / 2)
            button:SetPoint("TOPLEFT", column * (REWARD_WIDTH + REWARD_GAP), -row * (REWARD_HEIGHT + REWARD_GAP))
            button.itemID = sample.id
            holder.buttons[i] = button
            C_Item.RequestLoadItemDataByID(sample.id)
        end
        return holder
    end,
    paint = function(stage)
        local buttons, values, known = stage.sample.buttons, {}, true
        for i, sample in ipairs(SAMPLE) do
            local button, count = buttons[i], sample.count or 1
            button.Icon:SetTexture(C_Item.GetItemIconByID(sample.id) or 134400)
            button.Name:SetText(C_Item.GetItemNameByID(sample.id) or "")
            button.Count:SetText(count > 1 and count or "")
            local price = ns.Prices.Vendor(sample.id)
            values[i] = price and price * count or 0
            known = known and price ~= nil
            coins:Set(button, false)
        end
        local best = known and bestValue(values)
        if best then
            markBest(buttons, values, best)
        end
    end,
}

local function onDisplay()
    local info = _G.QuestInfoFrame
    update(info and info.rewardsFrame)
end

local function onItemInfo()
    local frame = waiting
    if frame and frame:IsVisible() then
        update(frame)
    end
end

function module:OnEnable()
    self:Hook("QuestInfo_Display", onDisplay)
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
    local info = _G.QuestInfoFrame
    if info and info.rewardsFrame and info.rewardsFrame:IsVisible() then
        onDisplay()
    end
end

function module:OnDisable()
    waiting = nil
    coins:HideAll()
end

function module:OnOptionChanged()
    onDisplay() -- the coin moves to its new corner
end

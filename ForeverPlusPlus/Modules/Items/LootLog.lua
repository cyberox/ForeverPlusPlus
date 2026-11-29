-- Loot Log: what you loot, as a few lines on screen with each item's icon, like a small chat
-- window of loot alone, that fade out one at a time. It reads the game's own loot lines in chat
-- (CHAT_MSG_LOOT, CHAT_MSG_CURRENCY, CHAT_MSG_MONEY, through ns.Loot), so it shows the same loot
-- the chat window does, however it was taken: with Fast Loot, by hand, or from a quest. Hide Loot
-- in Chat then takes those lines out of the chat windows. The log is click-through, so it never
-- catches a click meant for the world behind it; that's also why its lines have no tooltips.
local _, ns = ...

local ipairs, format, tremove, GetTime = ipairs, string.format, table.remove, GetTime
local CreateFrame, UIParent, C_Item, C_CurrencyInfo = CreateFrame, UIParent, C_Item, C_CurrencyInfo

local L = ns.L

local module = ns.NewModule("LootLog", L.LOOTLOG_DESC, {
    enabled = false,
    items = true,
    quality = 0, -- the lowest item quality shown, Enum.ItemQuality (0 Poor to 4 Epic)
    currency = true,
    money = true,
    group = false, -- party and raid members' items too
    fade = true,
    duration = 10, -- seconds a line shows before it fades
    lines = 8,
    hideInChat = false,
    -- Seen through, like a chat window: no border and no background, unlike the 80% other styled
    -- boxes start at, since the log sits over the world.
    border = false,
    background = 0,
    scale = 100, -- percent
    x = -450, -- the log's offset from the center of the screen: by default, above the chat window
    y = -60,
})
module.title = L.LOOTLOG_TITLE
module.category = "items"
module.quickToggle = "loot"
module.added = "1.10.0"

module.options = {
    { key = "items", name = L.LOOTLOG_ITEMS, description = L.LOOTLOG_ITEMS_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    {
        key = "quality", name = L.LOOTLOG_QUALITY, description = L.LOOTLOG_QUALITY_DESC,
        requires = "items", section = L.LOOTLOG_SECTION_SHOW,
        choices = {
            { 0, L.LOOTLOG_QUALITY_POOR },
            { 1, L.LOOTLOG_QUALITY_COMMON },
            { 2, L.LOOTLOG_QUALITY_UNCOMMON },
            { 3, L.LOOTLOG_QUALITY_RARE },
            { 4, L.LOOTLOG_QUALITY_EPIC },
        },
    },
    { key = "group", name = L.LOOTLOG_GROUP, description = L.LOOTLOG_GROUP_DESC,
        requires = "items", section = L.LOOTLOG_SECTION_SHOW },
    { key = "currency", name = L.LOOTLOG_CURRENCY, description = L.LOOTLOG_CURRENCY_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    { key = "money", name = L.LOOTLOG_MONEY, description = L.LOOTLOG_MONEY_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    { key = "fade", name = L.LOOTLOG_FADE, description = L.LOOTLOG_FADE_DESC, slider = "duration",
        section = L.LOOTLOG_SECTION_LINES },
    {
        key = "duration", name = L.LOOTLOG_DURATION, description = L.LOOTLOG_FADE_DESC,
        requires = "fade", min = 5, max = 60, step = 5, format = ns.Text.Seconds,
        section = L.LOOTLOG_SECTION_LINES,
    },
    { key = "lines", name = L.LOOTLOG_LINES, description = L.LOOTLOG_LINES_DESC,
        min = 3, max = 20, step = 1, format = "%d", section = L.LOOTLOG_SECTION_LINES },
    { key = "hideInChat", name = L.LOOTLOG_HIDE_CHAT, description = L.LOOTLOG_HIDE_CHAT_DESC,
        section = L.LOOTLOG_SECTION_CHAT },
    ns.Frames.BorderOption("border", nil, { editMode = true }),
    ns.Frames.BackgroundOption("background", nil, { editMode = true }),
}

local WIDTH = 300
local LINE_HEIGHT, ICON = 16, 14
local PAD = 6 -- inside the box, so a border doesn't touch the lines
local FADE = 2 -- seconds a line takes to fade out
local MERGE = 10 -- seconds: the same loot again within this adds to its line instead
local COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"

local EVENTS = { "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY", "CHAT_MSG_MONEY" }

-- What the log shows ----------------------------------------------------------------------------

-- An item's quality and icon, nil while the client hasn't the item yet.
local function itemInfo(link)
    local quality = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(link)
    local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(link)
    return quality, icon
end

-- Whether a loot line read by ns.Loot is one the log shows, by the options.
local function wanted(entry)
    local db = module.db
    if entry.kind == "money" then
        return db.money
    elseif entry.kind == "currency" then
        return db.currency
    end
    if not db.items or (entry.who and not db.group) then
        return false
    end
    local quality = itemInfo(entry.link)
    -- Not known yet: shown, rather than lost.
    return not (ns.IsNumber(quality) and quality < (db.quality or 0))
end

-- The lines ---------------------------------------------------------------------------------------

local frame
local shown = {} -- the lines up, oldest first
local pool = {}

local function layout()
    for i, line in ipairs(shown) do
        line:ClearAllPoints()
        line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, PAD + (#shown - i) * LINE_HEIGHT)
    end
end

local function size()
    frame:SetSize(WIDTH, module.db.lines * LINE_HEIGHT + PAD * 2)
end

local function release(line)
    line.fade:Stop()
    line:Hide()
    for i, other in ipairs(shown) do
        if other == line then
            tremove(shown, i)
            break
        end
    end
    pool[#pool + 1] = line
end

local function clear()
    while #shown > 0 do
        release(shown[1])
    end
end

local function newLine()
    local line = CreateFrame("Frame", nil, frame)
    line:SetSize(WIDTH - PAD * 2, LINE_HEIGHT)
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(ICON, ICON)
    line.icon:SetPoint("LEFT")
    line.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- the icon's own edge trimmed, as the bags do
    line.text = line:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    line.text:SetPoint("LEFT", line.icon, "RIGHT", 4, 0)
    line.text:SetPoint("RIGHT")
    line.text:SetJustifyH("LEFT")
    line.text:SetWordWrap(false)
    -- The fade: an alpha animation that waits Show For, then fades, then gives the line back. The
    -- game runs it, so nothing of ours ticks while lines are up.
    local group = line:CreateAnimationGroup()
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(0)
    alpha:SetDuration(FADE)
    group:SetScript("OnFinished", function()
        release(line)
        layout()
    end)
    line.fade, line.alpha = group, alpha
    return line
end

-- Starts a line's fade again from the top, or holds it up when Fade Out is off.
local function restart(line)
    line.fade:Stop()
    line:SetAlpha(1)
    if module.db.fade and not line.sample then
        line.alpha:SetStartDelay(module.db.duration)
        line.fade:Play()
    end
end

local function paint(line)
    local entry = line.entry
    local text
    if entry.kind == "money" then
        text = entry.copper and ns.Money(entry.copper) or entry.money
    else
        text = entry.link
        if entry.count > 1 then
            text = format(L.LOOTLOG_COUNT, text, entry.count)
        end
        if entry.who then
            text = format(L.LOOTLOG_WHO, entry.who, text)
        end
    end
    line.text:SetText(text)
    line.icon:SetTexture(entry.icon or 134400) -- the question mark icon, INV_Misc_QuestionMark
end

-- The line already up for the same loot, added to within MERGE seconds.
local function sameLine(entry)
    for i = #shown, 1, -1 do
        local line = shown[i]
        local other = line.entry
        if other.kind == entry.kind and other.link == entry.link and other.who == entry.who
            and GetTime() - line.at <= MERGE and not line.sample then
            return line
        end
    end
end

local function add(entry, sample)
    local line = not sample and sameLine(entry)
    if line then
        -- The same again: one line with the counts summed, moved to the newest place.
        local other = line.entry
        if entry.kind == "money" then
            if other.copper and entry.copper then
                other.copper = other.copper + entry.copper
            else
                other.copper, other.money = entry.copper, entry.money
            end
        else
            other.count = other.count + entry.count
        end
        for i, up in ipairs(shown) do
            if up == line then
                tremove(shown, i)
                break
            end
        end
    else
        line = tremove(pool) or newLine()
        line.entry = {
            kind = entry.kind, link = entry.link, count = entry.count, who = entry.who,
            copper = entry.copper, money = entry.money,
        }
        if entry.kind == "item" then
            local _, icon = itemInfo(entry.link)
            line.entry.icon = icon
        elseif entry.kind == "currency" then
            local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfoFromLink
                and C_CurrencyInfo.GetCurrencyInfoFromLink(entry.link)
            line.entry.icon = info and info.iconFileID
        else
            line.entry.icon = COIN_ICON
        end
    end
    line.sample = sample
    line.at = GetTime()
    shown[#shown + 1] = line
    while #shown > module.db.lines do
        release(shown[1])
    end
    paint(line)
    line:Show()
    restart(line)
    layout()
end

local function onLoot(event, text)
    local entry = ns.Loot.ParseCached(event, text)
    if entry and wanted(entry) then
        add(entry)
    end
end

-- Hide Loot in Chat: a chat filter that hides a line when the log shows it.
local function chatFilter(_, event, text)
    local entry = ns.Loot.ParseCached(event, text)
    return entry ~= nil and wanted(entry) and true or false
end

local function setChatFilter(on)
    for _, event in ipairs(EVENTS) do
        if on then
            ns.Chat.AddFilter(event, chatFilter)
        else
            ns.Chat.RemoveFilter(event, chatFilter)
        end
    end
end

-- The look ----------------------------------------------------------------------------------------

local function newFrame()
    -- The box Flight Timer's bar is drawn in. It takes no mouse: the world behind it gets the click.
    local f = ns.Frames.StyledBox(UIParent)
    f:EnableMouse(false)
    f:Hide()
    return f
end

local function place()
    size()
    frame:SetScale(module.db.scale / 100)
    ns.Frames.StyleBox(frame, module.db.border, module.db.background)
    ns.EditMode.Place(frame, module.db.x, module.db.y)
    while #shown > module.db.lines do
        release(shown[1])
    end
    layout()
end

-- Made-up loot, for Edit Mode and the Screenshots tool: a few cloths and ores and some coin.
local SAMPLES = {
    { id = ns.GameData.Item(2589, "Linen Cloth"), count = 4 },
    { id = ns.GameData.Item(2770, "Copper Ore"), count = 2 },
    { id = ns.GameData.Item(2318, "Light Leather"), count = 1 },
}
local SAMPLE_COPPER = 12345 -- 1 gold, 23 silver, 45 copper

local function showSamples()
    clear()
    for _, sample in ipairs(SAMPLES) do
        local _, link = C_Item.GetItemInfo(sample.id)
        if link then
            add({ kind = "item", link = link, count = sample.count }, true)
        end
    end
    add({ kind = "money", copper = SAMPLE_COPPER }, true)
end

-- Asks the client for the samples' items, so they're there by the time Edit Mode opens.
local function loadSamples()
    if C_Item.RequestLoadItemDataByID then
        for _, sample in ipairs(SAMPLES) do
            C_Item.RequestLoadItemDataByID(sample.id)
        end
    end
end

-- In Edit Mode the log shows made-up loot, so it can be placed.
local function editMode(active)
    if active then
        showSamples()
    else
        clear()
    end
end

module.screenshot = {
    id = "lootlog",
    name = L.LOOTLOG_TITLE,
    open = showSamples,
    isShown = function() return frame and frame:IsVisible() and #shown > 0 or false end,
    close = clear,
}

function module:OnEnable()
    frame = frame or newFrame()
    place()
    frame:Show()
    loadSamples()
    for _, event in ipairs(EVENTS) do
        if ns.HasEvent(event) then
            self:On(event, onLoot)
        end
    end
    setChatFilter(self.db.hideInChat)
    ns.EditMode.RegisterModule(self, frame, L.LOOTLOG_TITLE, place, editMode)
end

function module:OnDisable()
    setChatFilter(false)
    if frame then
        ns.EditMode.Unregister(frame)
        clear()
        frame:Hide()
    end
end

function module:OnOptionChanged(option)
    if option == "hideInChat" then
        setChatFilter(self.db.hideInChat)
    elseif option == "fade" or option == "duration" then
        for _, line in ipairs(shown) do
            restart(line)
        end
    elseif frame then
        place()
    end
end

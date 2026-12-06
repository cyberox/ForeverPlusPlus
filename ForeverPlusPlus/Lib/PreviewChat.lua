-- The chat stage of Lib/Previews.lua: a sample chat window with its tabs, its buttons, and the
-- box you type in, for the Settings pages of the modules that draw on them. Its own file,
-- since Previews.lua was at Lua's limit of 200 locals.
local _, ns = ...

local ipairs, ceil, max, CreateFrame = ipairs, math.ceil, math.max, CreateFrame

local L = ns.L
local Frames, Previews = ns.Frames, ns.Previews
local followMouse = Previews.FollowMouse

-- The chat stage ----------------------------------------------------------------------------------
-- A chat window with a few lines from made-up players. `stage.lines` lists them: `text`, the line
-- as the game writes it into a window (its links and color codes in it), which a module rewrites
-- in place with the function that rewrites a real window's lines; `kind` ("notice", "channel",
-- "guild", "party", "say", "system", and "history", an empty line hidden until a module writes
-- into it the line it adds after lines from before); `hidden`, set by a module that takes the line
-- out; and `fontString`, for one that styles the text. `stage.levels` has the speakers' levels
-- by name, which a real line gives through its sender, and `stage.window` is the window, with the
-- `Background` a real one has and a real one's `SetFading` and `GetFading`: while the After a
-- While situation is on and the window fades, its lines are faded out as Blizzard's are once
-- nothing new has come in for a while. The mouse over a link in a line calls `stage.linkEnter(window,
-- link)` and leaving it `stage.linkLeave(window)`, which a module sets as it paints, as a real
-- window's OnHyperlinkEnter and OnHyperlinkLeave.
-- Each line is the client's own format string filled in, so the modules' patterns find it in any
-- language. The lines are laid out once every module has painted (`after`), and the stage is as
-- tall as they are.
--
-- Around the window is what a real one has (FloatingChatFrame.xml, ChatFrameEditBox.xml, and
-- QuickJoinToast.xml on wow-ui-source's `forever` branch, read 2026-12-02):
--   * `stage.tabs`, each { key ("general", "combatlog", "trade"), tab, hidden }: a tab in
--     Blizzard's own tab art with the regions a real one has (`Left`, `ActiveLeft`, `Text`, ...),
--     dimmed as Blizzard dims them while the mouse is away. A module sets `hidden` to take one out.
--   * `window.editBox`, the box chat is typed in, under the window where Blizzard anchors it, with
--     its `focusLeft`, `focusMid`, and `focusRight`, and its other art listed in `art`, a real
--     one's being found by name. A module moves it as it moves a real one; the stage makes room
--     wherever it ends up.
--   * The column of buttons beside it: Blizzard's channel and chat menu buttons, and the social
--     button over them. `stage.ShowButton(key, order, texture)` adds one of ours under Blizzard's,
--     lowest order first, as Chat.AddButton does, and returns it (with `icon`).
--     `stage.socialInColumn` puts the social button there too, `stage.buttonAlpha` is how much of
--     them all shows, `stage.columnShown` whether they're there at all (Blizzard's go with the
--     main window while another tab is in front, the Another Tab in Front situation), and
--     `stage.toggleArt` the texture of a button under the chat menu button.
-- Each of those is put back before the modules paint.

local CHAT_WIDTH = 400
local CHAT_INSET = 8 -- around the window, room for a border around it
local CHAT_PAD, CHAT_LINE_GAP = 6, 1
local CHAT_BACKGROUND = 0.25 -- a chat window's background as it comes (DEFAULT_CHATFRAME_ALPHA)
local CHAT_BUTTON, CHAT_BUTTON_GAP = 32, 2 -- a chat button's size, and the gap between two
local CHAT_COLUMN = CHAT_BUTTON + CHAT_BUTTON_GAP -- the room the column takes beside the window
local CHAT_TABS = CHAT_BUTTON + CHAT_BUTTON_GAP -- over the window: the tabs, and the social button
-- How much of a tab shows: the one in front and the others, with the mouse over the chat and
-- away (CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA and the three beside it, ChatFrameUtil).
local TAB_ALPHA = { [true] = { [true] = 1, [false] = 0.6 }, [false] = { [true] = 0.4, [false] = 0.2 } }
local TAB_ACTIVE = { "ActiveLeft", "ActiveMiddle", "ActiveRight" }
-- An edit box left on screen while nothing is typed, with Chat Style on IM Style
-- (ChatFrameEditBoxMixin:Deactivate).
local CHAT_BOX_DIMMED = 0.35

local SPEAKERS = Previews.SPEAKERS -- the made-up players who speak (Lib/Previews.lua)

-- A quest a line links, as Questie writes one and as the game does. The name is read from the
-- game, with the English behind it.
local CHAT_QUEST, CHAT_QUEST_NAME, CHAT_QUEST_LEVEL = 304, "A Grim Task", 34
local CHAT_SPELL = ns.GameData.Spell(116, "Frostbolt")

-- One of the client's strings, or `fallback` (its English, build 1.60.1.71139) without it.
local function clientText(name, fallback)
    local text = _G[name]
    return type(text) == "string" and text ~= "" and text or fallback
end

-- A speaker's name link as chat writes it: the name in its class color, and a line ID after it.
local function speakerLink(index, chatType)
    local speaker = SPEAKERS[index]
    local color = ns.Colors.ClassToken(speaker.class)
    local shown = color and ns.Colors.Text(color, speaker.name) or speaker.name
    return "|Hplayer:" .. speaker.name .. ":" .. index .. ":" .. chatType .. "|h[" .. shown .. "]|h"
end

-- The character's name, or a made-up player's where it can't be read.
local function playerName()
    local name = UnitName and UnitName("player")
    return ns.IsText(name, true) and name or SPEAKERS[1].name
end

-- The sample lines: { kind, the chat type its color is ChatTypeInfo's for, text }.
local function chatLines()
    local zone = GetRealZoneText and GetRealZoneText()
    local general = clientText("GENERAL", "General")
    if ns.IsText(zone, true) then
        general = general .. " - " .. zone
    end
    local trade = clientText("TRADE", "Trade")
    local said = clientText("CHAT_CHANNEL_GET", "%s: ")
    local log = C_QuestLog
    local quest = log and log.GetTitleForQuestID and log.GetTitleForQuestID(CHAT_QUEST)
    if not ns.IsText(quest, true) then
        quest = CHAT_QUEST_NAME
    end
    local spell = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(CHAT_SPELL)
    if not ns.IsText(spell, true) then
        spell = "Frostbolt"
    end
    local function channel(number, name, speaker, text)
        return "|Hchannel:channel:" .. number .. "|h[" .. number .. ". " .. name .. "]|h "
            .. format(said, speakerLink(speaker, "CHANNEL:" .. number)) .. text
    end
    return {
        { "notice", "CHANNEL_NOTICE", format(clientText("CHAT_YOU_JOINED_NOTICE",
            "Joined Channel: |Hchannel:%d|h[%s]|h"), 1, "1. " .. general) },
        { "channel", "CHANNEL1", channel(1, general, 1, L.CHATLEVELS_TEST_1) },
        { "channel", "CHANNEL2", channel(2, trade, 2, L.CHATLEVELS_TEST_2) },
        { "guild", "GUILD", format(clientText("CHAT_GUILD_GET", "|Hchannel:GUILD|h[Guild]|h %s: "),
            speakerLink(3, "GUILD")) .. L.CHATLEVELS_TEST_3 },
        -- The quest twice: as Questie's plain text, and as the game's own link.
        { "party", "PARTY", format(clientText("CHAT_PARTY_GET", "|Hchannel:PARTY|h[Party]|h %s: "),
            speakerLink(4, "PARTY")) .. format("[[%d] %s (%d)] |cffffff00|Hquest:%d:0|h[%s]|h|r",
            CHAT_QUEST_LEVEL, quest, CHAT_QUEST, CHAT_QUEST, quest) },
        -- Someone saying the character's name, with a web address (Mentions, Web Links).
        { "say", "SAY", format(clientText("CHAT_SAY_GET", "%s says: "), speakerLink(2, "SAY"))
            .. format(L.MENTIONS_SAMPLE, playerName()) },
        -- Where a line a module adds after the lines from before goes (Chat History's divider).
        { "history", nil, "" },
        { "system", "SYSTEM", format(clientText("ERR_LEARN_SPELL_S", "You have learned a new spell: %s."),
            spell) },
        { "system", "SYSTEM", format(clientText("DUEL_WINNER_KNOCKOUT", "%1$s has defeated %2$s in a duel"),
            SPEAKERS[2].name, SPEAKERS[4].name) },
        { "system", "SYSTEM", format(clientText("ERR_FRIEND_ONLINE_SS", "|Hplayer:%s|h[%s]|h has come online."),
            SPEAKERS[3].name, SPEAKERS[3].name) },
    }
end

-- A chat tab: Blizzard's art alone (ChatTabArtTemplate has no scripts), and the name a real tab
-- has as its button text.
local function newChatTab(window, text)
    local tab = CreateFrame("Button", nil, window,
        Frames.HasTemplate("ChatTabArtTemplate") and "ChatTabArtTemplate" or nil)
    -- Lit under the mouse as a real tab is (ChatTabTemplate's HighlightTexture).
    tab:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight", "ADD")
    local light = tab:GetHighlightTexture()
    if light then
        light:ClearAllPoints()
        light:SetPoint("TOPLEFT", 0, -7)
        light:SetPoint("BOTTOMRIGHT", 0, -7)
    end
    if not tab.Text then
        local name = tab:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        name:SetPoint("CENTER", 0, -5)
        tab.Text = name
    end
    tab.Text:SetText(text)
    tab:SetSize(ceil(tab.Text:GetStringWidth()) + 34, 32)
    return tab
end

-- A button of the column: lit under the mouse and pressed in as a real one, and a click does
-- nothing.
local function newChatButton(window)
    local button = CreateFrame("Button", nil, window)
    button:SetSize(CHAT_BUTTON, CHAT_BUTTON)
    return button
end

-- The art the channel button and ours share (ChatFrameChannelButton, Chat.NewButton).
local function chatButtonArt(button)
    button:SetNormalAtlas("chatframe-button-up")
    if Frames.HasAtlas("chatframe-button-down") then
        button:SetPushedAtlas("chatframe-button-down")
    end
    if Frames.HasAtlas("chatframe-button-highlight") then
        button:SetHighlightAtlas("chatframe-button-highlight", "ADD")
    end
end

-- One of ours, as Chat.NewButton draws it: the chat buttons' art with an icon on it.
local function newOwnButton(window, texture)
    local button = newChatButton(window)
    chatButtonArt(button)
    local icon = button:CreateTexture(nil, "OVERLAY")
    icon:SetTexture(texture)
    icon:SetSize(16, 16)
    icon:SetPoint("CENTER")
    button.icon = icon
    return button
end

-- Blizzard's channel button: the same art, with the icon the real one has now.
local function newChannelButton(window)
    local button = newChatButton(window)
    chatButtonArt(button)
    local real = _G.ChatFrameChannelButton
    local atlas = real and real.Icon and real.Icon.GetAtlas and real.Icon:GetAtlas()
    if not ns.IsText(atlas, true) then
        atlas = "chatframe-button-icon-voicechat"
    end
    if Frames.HasAtlas(atlas) then
        local icon = button:CreateTexture(nil, "OVERLAY")
        icon:SetAtlas(atlas, true)
        icon:SetPoint("CENTER")
    end
    return button
end

-- The box chat is typed in: its three pieces of art, the three that light up with focus (never
-- here), and the chat it's set to before the text.
local function newChatEditBox(window)
    local box = CreateFrame("Frame", nil, window)
    box:SetHeight(32)
    local function piece(side, shown)
        local texture = box:CreateTexture(nil, "BACKGROUND")
        texture:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder" .. side)
        texture:SetShown(shown)
        return texture
    end
    local function place(left, right, mid)
        left:SetSize(32, 32)
        left:SetPoint("LEFT")
        right:SetSize(32, 32)
        right:SetPoint("RIGHT")
        mid:SetHeight(32)
        mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
        mid:SetPoint("TOPRIGHT", right, "TOPLEFT")
        mid:SetHorizTile(true)
    end
    local left, right, mid = piece("-Left2", true), piece("-Right2", true), piece("-Mid2", true)
    place(left, right, mid)
    box.art = { left, mid, right }
    box.focusLeft, box.focusRight = piece("Focus-Left", false), piece("Focus-Right", false)
    box.focusMid = piece("Focus-Mid", false)
    place(box.focusLeft, box.focusRight, box.focusMid)
    local header = box:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
    header:SetPoint("LEFT", 15, 0)
    header:SetText(clientText("CHAT_SAY_SEND", "Say: "))
    local color = ChatTypeInfo and ChatTypeInfo.SAY
    if color then
        header:SetTextColor(color.r, color.g, color.b)
    end
    box.header = header
    return box
end

local function buildChat(stage, frame)
    local window = CreateFrame("Frame", nil, frame)
    -- A place from the start, which the layout moves: what hangs off it is measured from it.
    window:SetPoint("TOPLEFT", frame, "TOPLEFT", CHAT_INSET + CHAT_COLUMN, -(CHAT_INSET + CHAT_TABS))
    window:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -CHAT_INSET, -(CHAT_INSET + CHAT_TABS))
    window:SetHeight(100)
    local background = window:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, CHAT_BACKGROUND)
    window.Background = background
    -- A real window's fading of old lines (ScrollingMessageFrame's), which resetChat turns on.
    function window.SetFading(self, fading)
        self.fading = fading and true or false
    end
    function window.GetFading(self)
        return self.fading
    end
    -- The links in the lines answer the mouse as a real window's do.
    window:EnableMouse(true)
    window:SetHyperlinksEnabled(true)
    window:SetScript("OnHyperlinkEnter", function(self, link)
        if stage.linkEnter then
            stage.linkEnter(self, link)
        end
    end)
    window:SetScript("OnHyperlinkLeave", function(self)
        if stage.linkLeave then
            stage.linkLeave(self)
        elseif GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    stage.window = window
    stage.levels = {}
    for _, speaker in ipairs(SPEAKERS) do
        stage.levels[speaker.name] = speaker.level
    end
    stage.lines = {}
    local colors = ChatTypeInfo
    for index, sample in ipairs(chatLines()) do
        local region = window:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
        region:SetJustifyH("LEFT")
        region:SetWidth(CHAT_WIDTH - 2 * (CHAT_INSET + CHAT_PAD) - CHAT_COLUMN)
        local color = colors and colors[sample[2]]
        if color then
            region:SetTextColor(color.r, color.g, color.b)
        end
        stage.lines[index] = { kind = sample[1], base = sample[3], text = sample[3], fontString = region }
    end

    stage.tabs = {
        { key = "general", tab = newChatTab(window, clientText("GENERAL", "General")) },
        { key = "combatlog", tab = newChatTab(window, clientText("COMBAT_LOG", "Combat Log")) },
        { key = "trade", tab = newChatTab(window, clientText("TRADE", "Trade")) },
    }
    window.editBox = newChatEditBox(window)

    local channel, menu, social = newChannelButton(window), newChatButton(window), newChatButton(window)
    -- Each with the pressed and lit art its real one has (ChatFrameMenuButton, QuickJoinToastButton).
    local glow = "Interface\\Buttons\\UI-Common-MouseHilight"
    menu:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
    menu:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Down")
    menu:SetHighlightTexture(glow, "ADD")
    if Frames.HasAtlas("quickjoin-button-friendslist-up") then
        social:SetNormalAtlas("quickjoin-button-friendslist-up")
    end
    if Frames.HasAtlas("quickjoin-button-friendslist-down") then
        social:SetPushedAtlas("quickjoin-button-friendslist-down")
    end
    social:SetHighlightTexture(glow, "ADD")
    local toggle = newChatButton(window)
    toggle:SetHighlightTexture(glow, "ADD")

    -- A click on a tab brings it to the front, as Another Tab in Front does for Trade.
    for _, entry in ipairs(stage.tabs) do
        entry.tab:SetScript("OnClick", function()
            stage.front = entry.key
            stage.chosen.othertab = entry.key ~= "general"
            if stage.apply then
                stage.apply()
            end
            stage.other = stage.situation.othertab
            if stage.sync then
                stage.sync()
            end
            Previews.Paint(stage.name)
        end)
    end
    -- The real mouse over the chat is Mouse Over.
    followMouse(stage, frame)
    stage.column = { channel = channel, menu = menu, social = social, toggle = toggle, own = {} }

    function stage.ShowButton(key, order, texture)
        local own = stage.column.own
        local entry
        for _, known in ipairs(own) do
            if known.key == key then
                entry = known
            end
        end
        if not entry then
            entry = { key = key, button = newOwnButton(window, texture) }
            own[#own + 1] = entry
        end
        entry.order, entry.shown = order, true
        return entry.button
    end
end

-- Every line as the game wrote it, in the chat font at the size the main chat window has.
local function resetChat(stage)
    local file, size, flags = ChatFontNormal:GetFont()
    local main = DEFAULT_CHAT_FRAME
    if main and main.GetFont then
        local _, mainSize = main:GetFont()
        if ns.IsNumber(mainSize) then
            size = mainSize
        end
    end
    for _, line in ipairs(stage.lines) do
        line.text, line.hidden = line.base, line.kind == "history"
        if file and size then
            line.fontString:SetFont(file, size, flags)
        end
    end

    -- Lines fade as a window's do by default, and no module's link tooltips yet.
    stage.window:SetFading(true)
    stage.linkEnter, stage.linkLeave = nil, nil

    -- The tabs as Blizzard dims them, the one in front lit.
    local window, mouse = stage.window, stage.situation.mouseover and true or false
    -- The tab in front: the one clicked, or Trade or General as Another Tab in Front was last set.
    local other = stage.situation.othertab and true or false
    if other ~= (stage.other or false) then
        stage.other, stage.front = other, other and "trade" or "general"
    end
    local front = stage.front or "general"
    for _, entry in ipairs(stage.tabs) do
        local selected = entry.key == front
        entry.hidden = false
        entry.tab:SetAlpha(TAB_ALPHA[mouse][selected])
        for _, key in ipairs(TAB_ACTIVE) do
            if entry.tab[key] then
                entry.tab[key]:SetShown(selected)
            end
        end
    end

    -- The edit box under the window, where FloatingChatFrame.xml anchors it: two under, and as
    -- wide as the window's background and one more to the right. Dimmed as one left on screen is.
    local box = window.editBox
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", window, "BOTTOMLEFT", -3, -2)
    box:SetPoint("TOPRIGHT", window, "BOTTOMRIGHT", 1, -2)
    local style = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("chatStyle")
    box:SetAlpha(style == "im" and CHAT_BOX_DIMMED or 1)

    local column = stage.column
    for _, entry in ipairs(column.own) do
        entry.shown = false
    end
    stage.socialInColumn, stage.buttonAlpha, stage.toggleArt = false, 1, nil
    stage.columnShown = front == "general"
end

-- How far `part`'s edge is past the window's, by the screen: what a module that moved the edit
-- box left. Nil while either has no place yet.
local function chatOverhang(window, part, top)
    local a, b
    if top then
        a, b = part:GetTop(), window:GetTop()
    else
        a, b = window:GetBottom(), part:GetBottom()
    end
    return ns.IsNumber(a) and ns.IsNumber(b) and a - b or nil
end

local function byOrder(a, b)
    return a.order < b.order
end

-- The column of buttons as the modules left it. Returns the window height it needs.
local function layoutChatColumn(stage)
    local window, column = stage.window, stage.column
    local shown, alpha = stage.columnShown, stage.buttonAlpha
    local function draw(button, visible)
        button:SetShown(visible)
        button:SetAlpha(alpha)
    end
    column.channel:ClearAllPoints()
    column.channel:SetPoint("TOPRIGHT", window, "TOPLEFT", -CHAT_BUTTON_GAP, 0)
    draw(column.channel, shown)
    column.menu:ClearAllPoints()
    column.menu:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", -CHAT_BUTTON_GAP, 0)
    draw(column.menu, shown)

    local previous, count = column.channel, 2
    local function under(button)
        button:ClearAllPoints()
        button:SetPoint("TOP", previous, "BOTTOM", 0, -CHAT_BUTTON_GAP)
        previous, count = button, count + 1
    end
    column.social:ClearAllPoints()
    if stage.socialInColumn then
        under(column.social)
        draw(column.social, shown)
    else
        -- Over the column on its own, where it stays whichever tab is in front.
        column.social:SetPoint("BOTTOM", column.channel, "TOP", 0, CHAT_BUTTON_GAP)
        draw(column.social, true)
    end
    table.sort(column.own, byOrder)
    for _, entry in ipairs(column.own) do
        if entry.shown then
            under(entry.button)
        end
        draw(entry.button, entry.shown and shown)
    end

    -- Chat Toggle's, under the chat menu button and never faded with the others.
    local toggle = column.toggle
    toggle:SetShown(stage.toggleArt ~= nil)
    if stage.toggleArt then
        toggle:SetNormalTexture(stage.toggleArt)
        toggle:ClearAllPoints()
        toggle:SetPoint("TOP", column.menu, "BOTTOM", 0, 2)
    end
    return count * CHAT_BUTTON + (count - 1) * CHAT_BUTTON_GAP
end

-- The lines the modules left, top to bottom, with the tabs, buttons, and edit box around them, and
-- the stage as tall as it all is.
local function layoutChat(stage)
    local window = stage.window
    -- After a While, with the window fading: the older lines gone and the newest two on their way
    -- out, as Blizzard fades each line once it has shown for its time (a look-alike of a moment
    -- of that fade: the sample's lines are never old).
    local fading = stage.situation.aged and window:GetFading()
    local left = 0
    for _, line in ipairs(stage.lines) do
        if not line.hidden then
            left = left + 1
        end
    end
    local y = CHAT_PAD
    for _, line in ipairs(stage.lines) do
        local region = line.fontString
        region:SetShown(not line.hidden)
        if not line.hidden then
            region:SetAlpha(fading and (left == 1 and 0.6 or left == 2 and 0.3 or 0) or 1)
            left = left - 1
            region:SetText(line.text)
            region:ClearAllPoints()
            region:SetPoint("TOPLEFT", window, "TOPLEFT", CHAT_PAD, -y)
            y = y + region:GetStringHeight() + CHAT_LINE_GAP
        end
    end

    local x = 2
    for _, entry in ipairs(stage.tabs) do
        local tab = entry.tab
        tab:SetShown(not entry.hidden)
        if not entry.hidden then
            tab:ClearAllPoints()
            tab:SetPoint("BOTTOMLEFT", window, "TOPLEFT", x, 0)
            x = x + tab:GetWidth() + 1
        end
    end

    local tall = max(ceil(y + CHAT_PAD), layoutChatColumn(stage))
    -- Room over and under the window for what hangs there: the tabs and the social button, the
    -- edit box wherever a module left it, and Chat Toggle's button.
    local box = window.editBox
    local over = max(CHAT_TABS, ceil(chatOverhang(window, box, true) or 0))
    local under = max(0, ceil(chatOverhang(window, box, false) or CHAT_BUTTON + CHAT_BUTTON_GAP))
    if stage.toggleArt then
        under = max(under, CHAT_BUTTON)
    end
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", stage.frame, "TOPLEFT", CHAT_INSET + CHAT_COLUMN, -(CHAT_INSET + over))
    window:SetPoint("TOPRIGHT", stage.frame, "TOPRIGHT", -CHAT_INSET, -(CHAT_INSET + over))
    window:SetHeight(tall)
    local height = tall + over + under + 2 * CHAT_INSET
    if stage.resize and height ~= stage.height then
        stage.resize(height)
    end
end

Previews.NewStage("chat", {
    tab = L.CHATWINDOW_TITLE,
    tall = true,
    width = CHAT_WIDTH,
    height = 150,
    situations = {
        { "mouseover", L.PREVIEW_MOUSEOVER },
        { "othertab", L.PREVIEW_OTHER_TAB, false },
        { "aged", L.PREVIEW_AFTER_WHILE, false },
    },
    build = buildChat,
    reset = resetChat,
    after = layoutChat,
    -- A quest's level arriving, for Quest Links' Show Quest Levels.
    events = ns.HasEvent("QUEST_DATA_LOAD_RESULT") and { "QUEST_DATA_LOAD_RESULT" } or nil,
})

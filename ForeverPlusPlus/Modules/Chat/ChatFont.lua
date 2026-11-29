-- Chat Font: draws the chat windows in a font from the game's own set, and with Text Size, every
-- window at one size. Blizzard keeps the size (and outline) per window, so the font option only
-- swaps the file and gives it back when the module turns off.
-- SetFont takes a single file, so the alphabets the game's chat font covers with fallbacks (Korean,
-- Chinese, Cyrillic) would draw blank; on clients in those languages the font options are greyed
-- out and only Text Size works.
-- Text Size sets each window the way Blizzard's own font size menu does (FCF_SetChatWindowFontSize,
-- FloatingChatFrame.lua, wow-ui-source's `forever` branch, read 2026-11-29): SetFont at the new
-- size, the same for GMChatFrame and the communities chat with the main window, and
-- SetChatWindowSize so the game saves it. We do those ourselves instead of calling Blizzard's
-- function, which would run in our tainted call. The game saves any size it's given, so turning
-- this off leaves each window at the size it has; Blizzard's menu offers 12 and up
-- (CHAT_FONT_HEIGHTS) to pick another.
local _, ns = ...

local _G, ipairs, setmetatable, floor = _G, ipairs, setmetatable, math.floor

local L = ns.L
local Chat = ns.Chat

local module = ns.NewModule("ChatFont", L.CHATFONT_DESC, {
    enabled = true,
    font = "Fonts\\FRIZQT__.TTF",
    inputBox = true,
    size = false,
    fontSize = 12,
})
module.title = L.CHATFONT_TITLE
module.category = "chat"

-- The game's chat font sizes stop at 27 (CHAT_FONT_HEIGHTS, build 1.60.1.71139); its smallest is 12.
local MIN_SIZE, MAX_SIZE = 8, 27

module.options = {
    {
        key = "font",
        name = L.CHATFONT_FONT,
        description = L.CHATFONT_FONT_DESC,
        choices = ns.Fonts.CHOICES,
        available = ns.Fonts.CanChange,
        needs = L.SETTINGS_NEEDS_LANGUAGE,
    },
    {
        key = "inputBox",
        name = L.CHATFONT_INPUT,
        description = L.CHATFONT_INPUT_DESC,
        available = ns.Fonts.CanChange,
        needs = L.SETTINGS_NEEDS_LANGUAGE,
    },
    {
        key = "size",
        name = L.CHATFONT_SIZE,
        description = L.CHATFONT_SIZE_DESC,
        slider = "fontSize",
        added = "1.10.0",
    },
    {
        key = "fontSize",
        name = L.CHATFONT_SIZE,
        description = L.CHATFONT_SIZE_DESC,
        requires = "size",
        min = MIN_SIZE,
        max = MAX_SIZE,
        step = 1,
        format = L.ICONMARK_PIXELS,
        added = "1.10.0",
    },
}

-- The font file each window or input box had before we changed it, to give back.
local original = setmetatable({}, { __mode = "k" })

---Sets a font string or edit box to the given font, keeping its size and outline.
---@param region table
---@param font string
local function setFont(region, font)
    local file, size, flags = region:GetFont()
    if not file then
        return
    end
    if original[region] == nil then
        original[region] = file
    end
    if file ~= font then
        region:SetFont(font, size, flags)
    end
end

---Gives a region back the font it had before we changed it.
---@param region table
local function restore(region)
    local file = original[region]
    if file then
        local _, size, flags = region:GetFont()
        region:SetFont(file, size, flags)
        original[region] = nil
    end
end

---The input box of a chat window, and the prompt text beside it ("Say:").
---@param frame table
---@return table[]
local function inputParts(frame)
    local box = frame.editBox
    if not box then
        return {}
    end
    return { box, box.header, box.headerSuffix }
end

-- Blizzard's FCF_SetChatWindowFontSize copies ChatFrame1's font file (ours) onto these too.
local function copiedFrames()
    local communities = _G.CommunitiesFrame
    return { _G.GMChatFrame, communities and communities.Chat and communities.Chat.MessageFrame }
end

---Sets a font string's size, keeping its file and outline; true when it changed.
---@param region table?
---@param size number
---@return boolean
local function setSize(region, size)
    if not (region and region.GetFont) then
        return false
    end
    local file, current, flags = region:GetFont()
    if not file or (ns.IsNumber(current) and floor(current + 0.5) == size) then
        return false
    end
    region:SetFont(file, size, flags)
    return true
end

---Puts a chat window at Text Size's size, as Blizzard's font size menu does, so the game saves it.
---@param frame table
local function applySize(frame)
    local size = module.db.fontSize
    if not setSize(frame, size) then
        return
    end
    if frame == _G.DEFAULT_CHAT_FRAME then
        local frames = copiedFrames()
        for i = 1, 2 do
            setSize(frames[i], size)
        end
    end
    -- Only the numbered windows are saved; a temporary one takes the main window's size.
    local id = frame.GetID and frame:GetID()
    if SetChatWindowSize and ns.IsNumber(id) and id >= 1 and id <= (NUM_CHAT_WINDOWS or 10) then
        SetChatWindowSize(id, size)
    end
end

---Sets a window, and with the option its input box, to the chosen font, and to Text Size's size.
---@param frame table
local function apply(frame)
    if ns.Fonts.CanChange() then
        setFont(frame, module.db.font)
        for _, part in ipairs(inputParts(frame)) do
            if module.db.inputBox then
                setFont(part, module.db.font)
            else
                restore(part)
            end
        end
    end
    if module.db.size then
        applySize(frame)
    end
end

local function applyAll()
    for _, frame in ipairs(Chat.Frames()) do
        apply(frame)
    end
end

function module:IsAvailable()
    return ChatFrame1 ~= nil
end

function module:OnEnable()
    -- Blizzard changes a window's size with SetFont on the file it reads back, which is ours by now;
    -- this covers a window that was reset or added later, and puts Text Size back after Blizzard's
    -- menu or a reset changes one window's size.
    Chat.EachWindow(self, apply)
    self:Hook("FCF_SetChatWindowFontSize", applyAll)
end

function module:OnDisable()
    local blizzard = original[ChatFrame1]
    if blizzard then
        local frames = copiedFrames()
        for i = 1, 2 do
            local frame = frames[i]
            local file, size, flags
            if frame and frame.GetFont then
                file, size, flags = frame:GetFont()
            end
            if file and file == self.db.font then
                frame:SetFont(blizzard, size, flags)
            end
        end
    end
    for _, frame in ipairs(Chat.Frames()) do
        restore(frame)
        for _, part in ipairs(inputParts(frame)) do
            restore(part)
        end
    end
end

function module:OnOptionChanged(key)
    if (key == "font" or key == "inputBox" or key == "size" or key == "fontSize") and self.enabled then
        applyAll()
    end
end

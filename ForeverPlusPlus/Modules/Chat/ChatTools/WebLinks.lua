-- Chat Tools' Web Links: a web address in chat (http://, https://, or www.) becomes a link of our
-- own, in the game's link color; a click shows it in a popup, selected, to copy with Ctrl+C. The
-- game opens no browser and an addon can't copy for the player (CopyToClipboard is protected), so
-- the popup is as far as it goes, as with Chat Copy's Click Timestamps. Forever's chat makes no
-- link of a typed address by itself: its message formatter only turns raid icons into textures
-- (ChatFrameOverrides.lua on the forever branch), and the game's own urlIndex links are for its own
-- pages (ItemRefHandlersShared.lua).
-- Blizzard builds the line itself, so it's rewritten through the chat frame's own
-- TransformMessages, a frame after it arrives (so other modules rewriting the same line see it
-- first), and found by what it holds. Text already in a link is never linked again (ns.Chat.FindURLs
-- reads only the text outside links), so a line read twice can't grow a link inside a link, which
-- once filled a player's saved file through another addon (Chat History's note). The address is in
-- the link itself, so a line Chat History brings back still opens. Lines the game marks secret are
-- left alone.
local _, ns = ...

local ipairs, pairs, setmetatable, type, floor = ipairs, pairs, setmetatable, type, math.floor
local find, format, gsub, match = string.find, string.format, string.gsub, string.match

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatTools:NewPart({
    key = "webLinks", name = L.WEBLINKS_TITLE, description = L.WEBLINKS_DESC, section = L.WEBLINKS_TITLE,
}, {
    webLinks = false,
})
module.added = "2.0.0"

-- addon links go to EventRegistry's "SetItemRef" when clicked (Chat Copy's stamps are the same).
local LINK_PREFIX = "addon:ForeverPlusPlus:url:"
-- Our link, to take it off again: the color, the address in the link, and its text.
local LINKED = "|c%x%x%x%x%x%x%x%x|H" .. gsub(LINK_PREFIX, "%p", "%%%0") .. "[^|]*|h([^|]*)|h|r"

-- The game's color for a link to a page (LINK_FONT_COLOR, its calendar event links in chat), or
-- the same blue without it.
local function linkColor()
    local color = LINK_FONT_COLOR
    if type(color) == "table" and type(color.r) == "number" then
        return format("|cff%02x%02x%02x", floor(color.r * 255 + 0.5), floor(color.g * 255 + 0.5),
            floor(color.b * 255 + 0.5))
    end
    return "|cff66bbff"
end

---A chat line with each web address in it made a link.
---@param text string
---@return string
local function rewrite(text)
    local spans = Chat.FindURLs(text)
    if #spans == 0 then
        return text
    end
    local color = linkColor()
    return Chat.ReplaceSpans(text, spans, function(url)
        return color .. "|H" .. LINK_PREFIX .. url .. "|h" .. url .. "|h|r"
    end)
end

---A chat line with our links back as the text they came from.
---@param text string
---@return string
local function restore(text)
    return (gsub(text, LINKED, "%1"))
end

local function linkable(message)
    return rewrite(message) ~= message
end

local pending = setmetatable({}, { __mode = "k" }) -- chat window -> true while it has a line to link

local function linkPending()
    for frame in pairs(pending) do
        pending[frame] = nil
        Chat.Transform(frame, linkable, rewrite)
    end
end

local linkSoon = ns.Frames.Coalesce(linkPending, nil, module)

local function onMessage(frame, text)
    if #Chat.FindURLs(text) == 0 then
        return
    end
    pending[frame] = true
    linkSoon()
end

---Shows the address of a link of ours in a popup, selected to copy.
---@param link string
local function onClick(_, link, _, button)
    if not (module.enabled and type(link) == "string" and button == "LeftButton") then
        return
    end
    local url = match(link, "^" .. gsub(LINK_PREFIX, "%p", "%%%0") .. "(.+)$")
    if url then
        ns.Prompt("WEBLINKS_URL", L.WEBLINKS_PROMPT, url)
    end
end

module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        for _, line in ipairs(stage.lines) do
            line.text = rewrite(line.text)
        end
    end,
}

function module:IsAvailable()
    return ChatFrame1 ~= nil and ChatFrame1.TransformMessages ~= nil and EventRegistry ~= nil
end

function module:OnEnable()
    Chat.OnMessage(self, onMessage)
    EventRegistry:RegisterCallback("SetItemRef", onClick, self)
    for _, frame in ipairs(Chat.Frames()) do
        pending[frame] = true -- what chat already shows
    end
    linkSoon()
end

-- Lines already linked go back to plain text, so turning it off undoes it.
function module:OnDisable()
    EventRegistry:UnregisterCallback("SetItemRef", self)
    for frame in pairs(pending) do
        pending[frame] = nil
    end
    for _, frame in ipairs(Chat.Frames()) do
        Chat.Transform(frame, function(message)
            return find(message, LINK_PREFIX, 1, true) ~= nil and restore(message) ~= message
        end, restore)
    end
end

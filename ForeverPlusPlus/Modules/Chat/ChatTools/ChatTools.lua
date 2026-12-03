-- Chat Tools: what Forever++ adds for working with chat's text, in parts: Chat Copy (the chat as
-- text to copy), Chat History (the latest lines kept across a login), and Chat Arrow Keys (the
-- arrow keys in the chat box without Alt). Each part is a file in this folder, written as the
-- module it was. What changes the chat window's frame is in other modules.
--
-- Up to 1.10.0 these were three modules, ChatCopy, ChatHistory, and ChatArrowKeys. The move below
-- (layout 28) gives each old module's on/off to its part and its settings and data to this module.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("ChatTools", L.CHATTOOLS_DESC, {
    enabled = true,
})
module.title = L.CHATTOOLS_TITLE
module.category = "chat"
-- No `added`: its parts are older than it.

-- Layout 28: the three modules become this one's parts. Where Chat Copy's window was left and
-- Chat History's lines take names that say whose they are.
Store.Move(28, function(root, db)
    Store.MergeParts(root, "ChatTools", {
        { old = "ChatCopy", part = "copy", keys = { "stamps", copyLayout = "layout" } },
        { old = "ChatHistory", part = "history", keys = { "lines", "divider" } },
        { old = "ChatArrowKeys", part = "arrowKeys" },
    }, db)
end)
-- Chat History's lines are each character's own.
ns.MigrateCharacter(28, function(char)
    Store.MoveCharacterData(char, "ChatHistory", "ChatTools", { historyLines = "saved" })
end)
Store.ModuleMoved("ChatCopy", { module = "ChatTools", part = "copy",
    title = "CHATCOPY_TITLE", description = "CHATCOPY_DESC", options = { stamps = "stamps" } })
Store.ModuleMoved("ChatHistory", { module = "ChatTools", part = "history",
    title = "CHATHISTORY_TITLE", description = "CHATHISTORY_DESC",
    options = { lines = "lines", divider = "divider" } })
Store.ModuleMoved("ChatArrowKeys", { module = "ChatTools", part = "arrowKeys",
    title = "CHATARROWKEYS_TITLE", description = "CHATARROWKEYS_DESC", options = {} })

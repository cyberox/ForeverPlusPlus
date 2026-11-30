-- Chat Edit Box: the box chat is typed in, in parts: Edit Box on Top (above the chat window's
-- tabs) and Undimmed Edit Box (at full strength while nothing is being typed). Each part is a file
-- in this folder.
--
-- Up to 1.10.0 these were two modules: Edit Box on Top (this module's internal name, EditBoxOnTop,
-- kept so its settings stay put) and Undimmed Edit Box. The move below (layout 14) gives each old
-- module's on/off to its part.
local _, ns = ...

local _G = _G

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("EditBoxOnTop", L.CHATEDITBOX_DESC, {
    enabled = false,
})
module.title = L.CHATEDITBOX_TITLE
module.category = "chat"
module.added = "1.9.0" -- Edit Box on Top's, the older of the two

function module:IsAvailable()
    return _G.ChatFrame1 ~= nil and _G.ChatFrame1.editBox ~= nil
end

-- Layout 14: the two modules become this one's parts. The module is on when either was, and each
-- part is on as its old module was, so nothing the player had off turns on.
Store.Move(14, function(root, db)
    local onTop = Store.Was(root, "EditBoxOnTop", "enabled", false, { off = false })
    local undimmed = Store.Was(root, "UndimmedEditBox", "enabled", false, { off = false })
    local on = onTop or undimmed
    Store.Put(root, "EditBoxOnTop", "enabled", on and true or false)
    if on then
        Store.Put(root, "EditBoxOnTop", "onTop", onTop and true or false)
        Store.Put(root, "EditBoxOnTop", "undimmed", undimmed and true or false)
    end
    Store.MoveModule(root, "UndimmedEditBox", "EditBoxOnTop", {}, db)
end)
Store.ModuleMoved("UndimmedEditBox", { module = "EditBoxOnTop", part = "undimmed",
    title = "UNDIMMEDEDITBOX_TITLE", description = "UNDIMMEDEDITBOX_DESC" })

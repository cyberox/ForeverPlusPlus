-- Favorites: the modules and parts the player starred on the Settings page, which Home lists
-- (Settings/Model.lua reads and writes the list, Settings/Page.lua draws the stars). It is a module
-- only so the list is saved as a profile's data is: each profile keeps its own, a copy or an export
-- of a profile takes it along, and a module renamed in a later release keeps its star. Nothing to
-- turn on or off, and nothing on screen of its own.
local _, ns = ...

local L = ns.L

-- `list` is { [id] = true }, an id a switch's (Core's ns.Switch): "Module", or "Module:part".
local module = ns.NewModule("Favorites", L.HOME_FAVORITES_NONE, { enabled = true, list = {} })
module.title = L.HOME_FAVORITES_TITLE
module.alwaysOn = true -- the Settings page's own, not a change to the game
module.perProfile = { list = true }
ns.Store.KeyedByModule(module.name, "list")

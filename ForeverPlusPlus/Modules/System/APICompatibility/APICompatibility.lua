-- API Compatibility: off by default. Stands in for other addons that aren't installed, so an
-- addon made to read them reads ours instead, in parts: Auctionator (its prices, from Auction
-- House's Auction Prices), Pawn (its stat weights and upgrades, from Item Marks' Upgrade Arrows),
-- and TomTom (its waypoints, as the map pin Waypoints' arrow follows). Each part is a file in this
-- folder and sets that addon's globals through Lib/StandIns.lua, never over the real addon's; they
-- share nothing but this page. Each is off by default too: a player turns on only the one an addon
-- of theirs needs.
--
-- Working with an addon the player has (drawing in its windows, reading its data) is Compatible
-- Addons' instead (Modules/System/CompatibleAddons).
local _, ns = ...

local L = ns.L

local module = ns.NewModule("APICompatibility", L.APICOMPAT_DESC, {
    enabled = false,
})
module.title = L.APICOMPAT_TITLE
module.group = "system"
module.added = "2.0.0"

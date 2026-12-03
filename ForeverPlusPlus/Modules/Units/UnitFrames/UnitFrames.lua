-- Unit Frames: what's added to Blizzard's own unit frames, in parts: Class Colors (health bars and
-- names in class and reaction colors), Druid Mana Bar, Portrait Dragons (a dragon around your
-- portrait and a smaller level circle), Party Frame Text (the size of the text on the party
-- frames' bars), and Click Cast Exceptions (frames left out of Blizzard's click casting). Each part
-- is a file in this folder, written as the module it was; they share nothing but this page.
--
-- Up to 1.10.0 the first four were modules, ClassColors, DruidManaBar, PlayerPortrait, and
-- PartyFrames. The move below (layout 39) gives each old module's on/off to its part and its
-- settings to this module. Click Cast Exceptions is new in 2.0.0 and was never a module in a
-- release, so nothing of it moves.
local _, ns = ...

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("UnitFrames", L.UNITFRAMES_DESC, {
    enabled = true,
})
module.title = L.UNITFRAMES_TITLE
module.category = "units"
-- No `added`: its parts are older than it.

-- Layout 39: the four modules become this one's parts. Class Colors and Druid Mana Bar were on by
-- default; Portrait Dragons and Party Frame Text off, as their parts are. Class Colors' five frame
-- checkboxes take a `color` prefix, since Click Cast Exceptions names the same frames.
Store.Move(39, function(root, db)
    Store.MergeParts(root, "UnitFrames", {
        { old = "ClassColors", part = "classColors", keys = { "healthBars", "npcBars", "brightFill",
            "liftColors", "nameColor", "nameBackgrounds", "socialNames", "offlineFriends",
            colorPlayer = "player", colorTarget = "target", colorFocus = "focus", colorParty = "party",
            colorTargetOfTarget = "targetOfTarget" } },
        { old = "DruidManaBar", part = "druidManaBar", keys = { "everyForm", "formColor", "text" } },
        { old = "PlayerPortrait", part = "portraitDragons", default = false,
            keys = { "chain", "levelSize", "targetChain", "targetLevelSize", "targetLevelPlayers" } },
        { old = "PartyFrames", part = "partyFrameText", default = false, keys = { "textSize" } },
    }, db)
end)
Store.ModuleMoved("ClassColors", { module = "UnitFrames", part = "classColors",
    title = "CLASSCOLORS_TITLE", description = "CLASSCOLORS_DESC",
    options = { healthBars = "healthBars", npcBars = "npcBars", brightFill = "brightFill",
        liftColors = "liftColors", nameColor = "nameColor", nameBackgrounds = "nameBackgrounds",
        socialNames = "socialNames", offlineFriends = "offlineFriends", player = "colorPlayer",
        target = "colorTarget", focus = "colorFocus", party = "colorParty",
        targetOfTarget = "colorTargetOfTarget" } })
Store.ModuleMoved("DruidManaBar", { module = "UnitFrames", part = "druidManaBar",
    title = "DRUIDMANABAR_TITLE", description = "DRUIDMANABAR_DESC",
    options = { everyForm = "everyForm", formColor = "formColor", text = "text" } })
Store.ModuleMoved("PlayerPortrait", { module = "UnitFrames", part = "portraitDragons",
    title = "PORTRAITDRAGONS_TITLE", description = "PLAYERPORTRAIT_DESC",
    options = { chain = "chain", levelSize = "levelSize", targetChain = "targetChain",
        targetLevelSize = "targetLevelSize", targetLevelPlayers = "targetLevelPlayers" } })
Store.ModuleMoved("PartyFrames", { module = "UnitFrames", part = "partyFrameText",
    title = "PARTYFRAMETEXT_TITLE", description = "PARTYFRAMES_DESC", options = { textSize = "textSize" } })

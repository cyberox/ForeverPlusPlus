-- Fishing Key: a fishing mode, turned on and off with one key in Blizzard's Key Bindings
-- (Bindings.xml, under Forever++) or with a button on screen. Turning it on takes a fishing pole
-- from the bags (and, with Fishing Gear, the hat and boots worn for their Fishing bonus) and makes
-- a plain key chosen in our own settings (Space unless the player picks another) cast Fishing and,
-- while the bobber is out, loot it. Turning it off gives that key its own binding back, puts the
-- player's weapons and gear back on, and puts back any game setting it changed.
--
-- The key is an override binding (SetOverrideBindingClick on a frame of ours, priority), never a
-- change to the player's saved bindings: clearing it gives the key back whatever it was bound to,
-- and a reload or logout drops it by itself. Override bindings can change only out of combat, so
-- they come off at PLAYER_REGEN_DISABLED, which fires before the lockdown begins: in a fight the key
-- does what it normally does (Space jumps), and it fishes again once combat ends.
--
-- How the one key does both (Blizzard's source, `forever` branch): casting needs a secure action
-- button, and nothing secure can interact with an object (there's no "interact" action in
-- SecureTemplates.lua and no /interact). So the key clicks our button, whose `*type1` is the
-- Fishing spell while a pole is in hand. When the Fishing channel starts, the key is bound to
-- INTERACTTARGET instead, the game's Interact With Target, which interacts with the soft interact
-- target (`C_PlayerInteractionManager.InteractUnit("anyinteract")`): the bobber. When the channel
-- ends (looted, or the fish got away), the key clicks the button again. The button acts on the key
-- going down (`useOnKeyDown`), so the release after a loot doesn't cast. The mode's own key is the
-- right click of the same button, which has no secure action: its PreClick turns the mode on or off.
--
-- The game only gives the bobber to Interact With Target while its Enable Interact Key setting is
-- on (the softTargetInteract CVar). With Interact Key, the module turns it on while the mode is on,
-- and Louder Bobber (Lib/FishingSound.lua, shared with Fishing Cast) turns sound effects up and the
-- music down then; both keep the player's own values in `saved` and put them back when the mode
-- ends, and at the next login if a reload or logout came first. A player who has the Interact Key
-- on already has nothing changed.
--
-- The gear: each change is a swap of a bag slot with an inventory slot (Lib/Equipment.lua), and
-- what it replaced is remembered for the character by item, enchant, gems, and suffix, so the
-- right item goes back after a reload or logout. A pole takes both hands, so a worn off-hand goes
-- into the bags first and back on after the main hand. A record is dropped when the slot no longer
-- holds what we put there (the player changed it), and when the item to put back isn't in the
-- bags any more, which it says in chat. Gear that isn't bound yet would ask first, so it's left.
--
-- The mode ends with a reload or logout: the key is free again at once, and at the next login
-- (with the module on) the gear and settings go back. Turning the module off ends it too, and the
-- gear still goes back, out of combat.
local _, ns = ...

local pairs, ipairs, type, tonumber, tostring, select, next, format, _G =
    pairs, ipairs, type, tonumber, tostring, select, next, string.format, _G
local CreateFrame, InCombatLockdown, GetBindingKey, GetBindingText =
    CreateFrame, InCombatLockdown, GetBindingKey, GetBindingText
local SetOverrideBinding, SetOverrideBindingClick, ClearOverrideBindings =
    SetOverrideBinding, SetOverrideBindingClick, ClearOverrideBindings
local CursorHasItem, GetCursorInfo, IsInventoryItemLocked = CursorHasItem, GetCursorInfo, IsInventoryItemLocked
local C_Spell, C_Item, C_CVar, GameTooltip = C_Spell, C_Item, C_CVar, GameTooltip

local L = ns.L
local Equipment = ns.Equipment

local module = ns.NewModule("FishingKey", L.FISHINGKEY_DESC, {
    enabled = false,
    key = "SPACE", -- the plain key that casts and loots while the mode is on
    gear = true, -- fishing gear from the bags too, not only the pole
    interact = true, -- turn on the game's Enable Interact Key while the mode is on, if it's off
    louderBobber = ns.FishingSound.LOUDER, -- sound effects up and music down while the mode is on
    musicVolume = ns.FishingSound.MUSIC_VOLUME,
    button = false, -- a button on screen that turns the mode on and off
    scale = 100, -- percent
    x = 0, -- the button's offset from the center of the screen
    y = -200,
    chat = true,
    saved = {}, -- CVar -> the player's own value while the mode has changed it
    -- What we put on, by inventory slot, for this character: { put = key of the item we put on
    -- (false for a slot we emptied), back = key of the item it replaced (false for an empty
    -- slot), link = that item's link }. Data, not a setting.
    worn = {},
})
module.perCharacter = { worn = true }
module.title = L.FISHINGKEY_TITLE
module.category = "automation"
module.presets = { developer = { options = { button = true } } }
module.added = "1.10.0"
-- A reload or logout in fishing mode leaves the changed settings behind: put them back at login if
-- the module is off then (OnEnable does it when it's on).
ns.CVars.Track(module)

-- The secure button: its left click is the cast (through the override binding), its right click
-- the mode's key in Bindings.xml.
local BUTTON = "ForeverPlusPlusFishingButton"
local BINDING = "CLICK " .. BUTTON .. ":RightButton"

-- Blizzard's Key Bindings read these names when it lists Bindings.xml's keys.
BINDING_HEADER_FOREVERPLUSPLUS = ns.title
_G["BINDING_NAME_" .. BINDING] = L.FISHINGKEY_BINDING

-- The keys the mode can lend to fishing: ones nothing in the game needs while you stand at the
-- water, as the game names them in Key Bindings.
local KEYS = {
    { "SPACE", L.FISHINGKEY_KEY_SPACE },
    { "BUTTON3", L.FISHINGKEY_KEY_BUTTON3 },
    { "BUTTON4", L.FISHINGKEY_KEY_BUTTON4 },
    { "BUTTON5", L.FISHINGKEY_KEY_BUTTON5 },
}

local function keyName(key)
    for _, choice in ipairs(KEYS) do
        if choice[1] == key then
            return choice[2]
        end
    end
end

-- Whether the mode's own key in Key Bindings is `key`: then lending it would take over the way to
-- turn the mode off.
local function isModeKey(key)
    for _, bound in ipairs({ GetBindingKey(BINDING) }) do
        if bound == key then
            return true
        end
    end
    return false
end

module.notice = {
    {
        text = L.FISHINGKEY_NO_KEY, description = L.FISHINGKEY_NO_KEY_DESC,
        button = L.FISHINGKEY_BIND, fn = ns.Keys.OpenBindings,
        shown = function()
            return module.db.enabled and not module.db.button and not GetBindingKey(BINDING)
        end,
    },
    {
        text = L.FISHINGKEY_SAME_KEY, description = L.FISHINGKEY_SAME_KEY_DESC,
        button = L.FISHINGKEY_BIND, fn = ns.Keys.OpenBindings,
        shown = function() return module.db.enabled and isModeKey(module.db.key) end,
    },
    { text = L.FISHINGKEY_COMBAT, description = L.FISHINGKEY_COMBAT_DESC },
}

local louderOption, volumeOption = ns.FishingSound.Options()

module.options = {
    { key = "key", name = L.FISHINGKEY_KEY, description = L.FISHINGKEY_KEY_DESC, choices = KEYS },
    { key = "gear", name = L.FISHINGKEY_GEAR, description = L.FISHINGKEY_GEAR_DESC },
    { key = "interact", name = L.FISHINGKEY_INTERACT, description = L.FISHINGKEY_INTERACT_DESC },
    louderOption,
    volumeOption,
    { key = "button", name = L.FISHINGKEY_BUTTON, description = L.FISHINGKEY_BUTTON_DESC },
    ns.ChatOption(L.FISHINGKEY_CHAT_DESC),
}

-- Classic's ID: Self Test on build 70338 found Mainline's 131474 isn't in Forever's data.
local FISHING = ns.Data.Spell("FISHING")
local GEAR = ns.GameData.New("fishingGear", ns.Data.fishingGear, { kind = "item", label = "Fishing Key gear" })

local MAINHAND, OFFHAND = 16, 17
-- The game's Enable Interact Key (Blizzard_SettingsDefinitions_Frame/Controls.lua, `forever`
-- branch): Enum.SoftTargetEnableFlags, 1 for the controller, 2 for keyboard and mouse, 3 for both.
-- The Settings checkbox sets 3 for on and 1 for off.
local INTERACT = "softTargetInteract"
local INTERACT_ON = "3"
local PAD, KBM, ANY = 1, 2, 3
-- How far away the soft interact target may be. A bobber lands up to about 20 yards out; this is
-- raised only when we turn the Interact Key on, and only ever raised. Unverified on Forever: a
-- client without the CVar is left alone.
local REACH, REACH_YARDS = "SoftTargetInteractRange", 30
local RETRY = 0.5 -- seconds before looking again after a move or a locked item
local MAX_TRIES = 12
local LOGIN_DELAY = 2 -- seconds after the module turns on before leftover gear goes back
local ICON = "Interface\\Icons\\Trade_Fishing"
-- The button on screen, drawn as Blizzard's ActionButtonTemplate draws a button on an action bar
-- (Blizzard_ActionBar's Mainline/ActionButtonTemplate.xml and ActionButtonOverrides.lua
-- UpdateButtonArt, Gethe's `forever` branch, read 2026-11-28): 45 square, the icon under a
-- rounded mask the size of the mask's atlas, centered, and the frame, pressed frame, and glow at
-- 46x45 from the top left. The key label is 8 narrower than the button, 4 in and 5 down from the
-- top right. Every atlas is in this client's UiTextureAtlasMember (1.60.1.71139).
-- The frame is the one the main action bar's buttons have: on a bar with its art shown, the
-- IconFrame (Forever's gold rim, `-c60`) at 46x45; with the art hidden (`hideBarArt`, Edit Mode's
-- Hide Bar Art), the AddRow frame (a thin dark rim) at 51x51, both from the top left.
local BUTTON_SIZE = 45
local ART_SIZE_X, ART_SIZE_Y = 46, 45
local MASK_SIZE = 64
local ART_MASK = "UI-HUD-ActionBar-IconFrame-Mask"
local ART_FRAME = "UI-HUD-ActionBar-IconFrame"
local ART_DOWN = "UI-HUD-ActionBar-IconFrame-Down"
local ART_GLOW = "UI-HUD-ActionBar-IconFrame-Mouseover"
local ART_FRAME_PLAIN = "UI-HUD-ActionBar-IconFrame-AddRow"
local ART_DOWN_PLAIN = "UI-HUD-ActionBar-IconFrame-AddRow-Down"
local ART_PLAIN_SIZE = 51

local button -- the secure button, made on first enable (a frame can't be removed)
local owner -- the frame that owns the override bindings
local toggle -- the button on screen, made the first time it's shown
local mode = false -- fishing mode is on
local fishing = false -- the player's Fishing channel is up: the bobber is out
local fighting = false -- between PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED
local want -- "fish" or "normal" while a change of gear is under way, else nil
local tries = 0
local waiting = false -- a change is waiting for combat to end
local editing = false -- Edit Mode is open
-- Not the module's: putting the gear back goes on after the module turns off.
local retry = ns.Frames.Timer()
local step, setMode

local function poleWorn()
    return Equipment.WeaponSubclass(MAINHAND) == Equipment.FISHING_POLE
end

local function locked(slot)
    return ns.IsTrueOrSecret(IsInventoryItemLocked(slot))
end

local function isFishing(spellID)
    if not spellID or not ns.IsReadable(spellID) then
        return false
    end
    local name = C_Spell.GetSpellName(spellID)
    return name ~= nil and name == C_Spell.GetSpellName(FISHING)
end

-- Game settings ----------------------------------------------------------------------------------

-- Whether the game's Enable Interact Key is on for what the player plays with now. True on a client
-- without the setting, where there's nothing to turn on.
local function interactOn()
    local value = tonumber(C_CVar.GetCVar(INTERACT) or "")
    if not value then
        return true
    end
    return value == ANY or value == (ns.Gamepad.On() and PAD or KBM)
end

-- Holds the Interact Key on, and the bobber louder, while the mode is on and their options are;
-- otherwise puts the player's own values back. The player turning the Interact Key on or off with
-- a quick toggle meanwhile (ns.CVars.Choose) drops the value kept here, so the restore keeps theirs.
local function holdSettings()
    local db = module.db
    local saved = db.saved
    local on = module.enabled and mode
    if on and db.interact then
        if not interactOn() then
            ns.CVars.Set(saved, INTERACT, INTERACT_ON)
            local reach = tonumber(C_CVar.GetCVar(REACH) or "")
            if reach and reach < REACH_YARDS then
                ns.CVars.Set(saved, REACH, tostring(REACH_YARDS))
            end
        end
    else
        ns.CVars.Restore(saved, INTERACT)
        ns.CVars.Restore(saved, REACH)
    end
    ns.FishingSound.Hold(module, on and db.louderBobber)
end

-- The key ----------------------------------------------------------------------------------------

-- What the chosen key does: Interact With Target while the bobber is out, else the button's cast.
-- Nothing of ours while the mode is off or in a fight. Out of combat only; ns.AfterCombat waits,
-- and the state is read when it runs.
local function updateKeys()
    ns.AfterCombat(function()
        if not owner then
            return
        end
        ClearOverrideBindings(owner)
        local key = module.db.key
        if not (module.enabled and mode) or fighting or not keyName(key) or isModeKey(key) then
            return
        end
        if fishing then
            SetOverrideBinding(owner, true, key, "INTERACTTARGET")
        else
            SetOverrideBindingClick(owner, true, key, BUTTON, "LeftButton")
        end
    end)
end

-- Whether a press of the key casts: the mode is on and a pole is in hand.
local function casts(mouseButton)
    return module.enabled and mode and mouseButton == "LeftButton" and poleWorn()
end

local function updateButton()
    ns.AfterCombat(function()
        if button then
            button:SetAttribute("spell", C_Spell.GetSpellName(FISHING))
            button:SetAttribute("*type1", casts("LeftButton") and "spell" or nil)
        end
    end)
end

local function start(kind)
    want = kind
    tries = 0
    step()
end

-- Before the secure click: set what it does from how things are now (it can't change in combat,
-- when it keeps what it had). The right click is the mode's key; a cast with no pole in hand
-- tries again to put it on.
local function preClick(self, mouseButton, down)
    if not module.enabled then
        return
    end
    if not InCombatLockdown() then
        self:SetAttribute("*type1", casts(mouseButton) and "spell" or nil)
    end
    if not down then
        return
    end
    if mouseButton == "RightButton" then
        setMode(not mode)
    elseif mouseButton == "LeftButton" and mode and not poleWorn() then
        start("fish")
    end
end

-- Gear -------------------------------------------------------------------------------------------

-- Whether equipping this bag item would bind it, which the game asks about first. Unknown counts.
local function wouldBind(info, link)
    if info.isBound ~= false then
        return false
    end
    local bindType = select(14, C_Item.GetItemInfo(link))
    return bindType ~= 0
end

-- The best fishing pole in the bags, by item level: { bag, slot, link, locked }, and the link of
-- one left because it would bind.
local function findPole()
    local best, bestLevel, unbound
    ns.Bags.Each(function(bag, slot, info)
        local link = info and info.hyperlink
        if not ns.IsText(link, true) then
            return
        end
        local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
        if classID ~= Equipment.WEAPON or subclassID ~= Equipment.FISHING_POLE then
            return
        end
        if wouldBind(info, link) then
            unbound = unbound or link
            return
        end
        local level = Equipment.ItemLevel(link) or 0
        if not best or level > bestLevel then
            best = { bag = bag, slot = slot, link = link, locked = ns.IsTrueOrSecret(info.isLocked) }
            bestLevel = level
        end
    end)
    return best, unbound
end

local function isGear(link)
    local itemID = C_Item.GetItemInfoInstant(link)
    return itemID ~= nil and GEAR:Get(itemID) == true
end

local function remember(slot, put, worn)
    module.db.worn[slot] = { put = put, back = worn and Equipment.ItemKey(worn) or false, link = worn }
end

-- Puts the fishing gear on, a step at a time. "wait" to look again shortly, "done", or "stop".
local function putOn()
    local db = module.db
    if not poleWorn() then
        local pole, unbound = findPole()
        if not pole then
            module:Print(unbound and format(L.FISHINGKEY_UNBOUND, unbound) or L.FISHINGKEY_NO_POLE)
            return "stop"
        end
        -- A pole takes both hands: the off-hand goes into the bags first.
        local off = Equipment.Worn(OFFHAND)
        if off then
            if locked(OFFHAND) then
                return "wait"
            end
            local done = Equipment.Unequip(OFFHAND)
            if done == "full" then
                module:Print(format(L.FISHINGKEY_BAGS_FULL, off))
                return "stop"
            elseif done then
                db.worn[OFFHAND] = { put = false, back = Equipment.ItemKey(off), link = off }
            end
            return "wait"
        end
        if pole.locked or locked(MAINHAND) then
            return "wait"
        end
        local worn = Equipment.Worn(MAINHAND)
        if not Equipment.Swap(pole.bag, pole.slot, MAINHAND) then
            return "stop" -- the game won't put it on (a level or skill it needs)
        end
        remember(MAINHAND, Equipment.ItemKey(pole.link), worn)
        return "wait"
    end
    if not db.gear then
        return "done"
    end
    local moved, filled = false, {}
    ns.Bags.Each(function(bag, slot, info)
        local link = info and info.hyperlink
        if not (ns.IsText(link, true) and isGear(link)) or wouldBind(info, link) then
            return
        end
        local slots = Equipment.Slots(select(4, C_Item.GetItemInfoInstant(link)))
        local invSlot = slots and slots[1]
        local worn = invSlot and Equipment.Worn(invSlot)
        if not invSlot or filled[invSlot] or (worn and isGear(worn)) then
            return
        end
        filled[invSlot] = true
        if ns.IsTrueOrSecret(info.isLocked) or locked(invSlot) then
            moved = true
        elseif Equipment.Swap(bag, slot, invSlot) then
            remember(invSlot, Equipment.ItemKey(link), worn)
            moved = true
        end
    end)
    return moved and "wait" or "done"
end

-- Puts back what we replaced in `slot`. True when something moved or is locked, to look again.
local function putBack(slot)
    local db = module.db
    local record = db.worn[slot]
    if type(record) ~= "table" then
        db.worn[slot] = nil
        return false
    end
    if locked(slot) then
        return true
    end
    local worn = Equipment.Worn(slot)
    if (worn and Equipment.ItemKey(worn) or false) ~= record.put then
        db.worn[slot] = nil -- changed since; what's worn now is the player's choice
        return false
    end
    if record.back == false then
        -- The slot was empty: what we put there goes into the bags.
        local done = Equipment.Unequip(slot)
        if done == "full" then
            db.worn[slot] = nil
            module:Print(format(L.FISHINGKEY_BAGS_FULL, worn))
        elseif done then
            db.worn[slot] = nil
        end
        return done == true
    end
    local bag, bagSlot, itemLocked = ns.Bags.Each(function(b, s, info)
        if info and Equipment.ItemKey(info.hyperlink) == record.back then
            return b, s, ns.IsTrueOrSecret(info.isLocked)
        end
    end)
    if not bag then
        db.worn[slot] = nil
        module:Print(format(L.FISHINGKEY_MISSING, ns.IsText(record.link, true) and record.link or record.back))
        return false
    elseif itemLocked then
        return true
    end
    -- Refused, it stays remembered for the next time the mode ends.
    if Equipment.Swap(bag, bagSlot, slot) then
        db.worn[slot] = nil
    end
    return true
end

-- Puts the player's own gear back, a step at a time: the main hand first, then the off-hand once
-- it's done (an off-hand can't go on beside the pole), then the rest.
local function putAllBack()
    local db = module.db
    if db.worn[MAINHAND] then
        return putBack(MAINHAND) and "wait" or (next(db.worn) and "wait" or "done")
    end
    if db.worn[OFFHAND] then
        if locked(MAINHAND) then
            return "wait"
        end
        return putBack(OFFHAND) and "wait" or (next(db.worn) and "wait" or "done")
    end
    local moved = false
    for slot in pairs(db.worn) do
        local number = tonumber(slot)
        if number then
            moved = putBack(number) or moved
        else
            db.worn[slot] = nil
        end
    end
    return (moved or next(db.worn)) and "wait" or "done"
end

-- A change of gear is over. Putting the pole on that ended without one in hand ends the mode, which
-- puts back what it moved (an off-hand) and everything else.
local function finish()
    local was = want
    want = nil
    tries = 0
    retry:Cancel()
    if was == "fish" and mode and not poleWorn() then
        setMode(false)
    end
end

step = function()
    if not want then
        return
    end
    -- Putting gear on is for the mode; putting it back goes on with the module off.
    if want == "fish" and not (module.enabled and mode) then
        want = nil
        return
    end
    local busy = ns.Units.PlayerBusy()
    if busy == "combat" then
        if not waiting then
            waiting = true
            ns.AfterCombat(function()
                waiting = false
                tries = 0
                step()
            end)
        end
        return
    elseif busy == "dead" or busy == "taxi" then
        return finish()
    end
    -- Not while the player holds something or casts, except that putting the gear back may end
    -- the Fishing channel (changing weapons does).
    local result
    if CursorHasItem() or GetCursorInfo() or (busy == "casting" and not (want == "normal" and fishing)) then
        result = "wait"
    elseif want == "fish" then
        result = putOn()
    else
        result = putAllBack()
    end
    if result == "wait" and tries < MAX_TRIES then
        tries = tries + 1
        retry:Start(RETRY, step)
    else
        finish()
    end
end

-- The button on screen ---------------------------------------------------------------------------

local function bindingText()
    local key = GetBindingKey(BINDING)
    if not key then
        return ""
    end
    -- As on action buttons: the game's abbreviated text, or in short while Short Keybinds is on.
    local short = ns.Providers.Get("shortKeybinds") and ns.Keys.Short(key)
    return short or GetBindingText(key, nil, true)
end

-- Whether the button has the action button art (it may not, on a client without the atlases), and
-- whether its frame is the plain one now (nil until drawn); set by drawFrameArt, after placeArt.
local actionArt, framePlain = false, nil
local drawFrameArt

local function drawToggle()
    if not toggle then
        return
    end
    toggle.icon:SetTexture(C_Spell.GetSpellTexture(FISHING) or ICON)
    drawFrameArt()
    -- The lit edge while the mode is on, a texture of ours shown here.
    toggle.lit:SetShown(mode and true or false)
    toggle.HotKey:SetText(bindingText())
    toggle:SetShown(editing or (module.enabled and module.db.button))
end

local function onEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L.FISHINGKEY_BINDING)
    GameTooltip:AddDoubleLine(L.FISHINGKEY_TOOLTIP_KEY, keyName(module.db.key) or "", 1, 1, 1, 1, 1, 1)
    local green = _G.GREEN_FONT_COLOR
    GameTooltip:AddLine(mode and L.FISHINGKEY_HINT_OFF or L.FISHINGKEY_HINT_ON, green.r, green.g, green.b)
    GameTooltip:Show()
end

local function onLeave()
    GameTooltip:Hide()
end

local function place()
    if not toggle then
        return
    end
    toggle:SetScale(module.db.scale / 100)
    ns.EditMode.Place(toggle, module.db.x, module.db.y)
end

-- A plain button, not a secure one: turning the mode on and off is nothing protected, so it shows,
-- hides, and works in combat too. Blizzard's action button look, lit while the mode is on.

-- One of the frame's art textures, laid over the icon as the template lays it.
local function placeArt(texture)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT")
    texture:SetSize(ART_SIZE_X, ART_SIZE_Y)
    texture:SetDrawLayer("OVERLAY")
end

-- The frame and pressed frame the main action bar's buttons have now (Blizzard's
-- BaseActionButtonMixin:UpdateButtonArt): the plain one unless that bar shows its art.
function drawFrameArt()
    if not (toggle and actionArt) then
        return
    end
    local bar = _G.MainActionBar or _G.MainMenuBar
    local plain = not (bar and bar.hideBarArt == false) and ns.Frames.HasAtlas(ART_FRAME_PLAIN)
    if plain == framePlain then
        return
    end
    framePlain = plain
    toggle:SetNormalAtlas(plain and ART_FRAME_PLAIN or ART_FRAME)
    local down = plain and ART_DOWN_PLAIN or ART_DOWN
    if ns.Frames.HasAtlas(down) then
        toggle:SetPushedAtlas(down)
    end
    for _, texture in ipairs({ toggle:GetNormalTexture(), toggle:GetPushedTexture() }) do
        placeArt(texture)
        if plain then
            texture:SetSize(ART_PLAIN_SIZE, ART_PLAIN_SIZE)
        end
    end
end

-- The action button's art: the rounded icon, its frame, the frame pressed, and the glow on
-- mouseover and while the mode is on (the template's CheckedTexture is that glow, added; here a
-- texture drawToggle shows and hides itself).
local function drawActionArt()
    local mask = toggle:CreateMaskTexture()
    mask:SetAtlas(ART_MASK)
    mask:SetSize(MASK_SIZE, MASK_SIZE)
    mask:SetPoint("CENTER", toggle.icon, "CENTER", 0, 0)
    toggle.icon:AddMaskTexture(mask)
    actionArt = true
    drawFrameArt()
    toggle:SetHighlightAtlas(ART_GLOW, "ADD")
    -- Placed, but kept in its HIGHLIGHT layer: moved to OVERLAY with the rest, it drew all the
    -- time, not just on mouseover (a player's /dump, 2026-11-30).
    local highlight = toggle:GetHighlightTexture()
    placeArt(highlight)
    highlight:SetDrawLayer("HIGHLIGHT")
    local checked = toggle:CreateTexture(nil, "OVERLAY")
    checked:SetAtlas(ART_GLOW)
    checked:SetBlendMode("ADD")
    placeArt(checked)
    toggle.lit = checked
end

-- A client without that art: the square icon, with the older square highlight and lit edge.
local function drawSquareArt()
    toggle:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    local checked = toggle:CreateTexture(nil, "OVERLAY")
    checked:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    checked:SetBlendMode("ADD")
    checked:SetAllPoints()
    toggle.lit = checked
end

local function buildToggle()
    toggle = CreateFrame("CheckButton", nil, UIParent)
    toggle:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    toggle:SetFrameStrata("MEDIUM")
    toggle:RegisterForClicks("LeftButtonUp")
    toggle.icon = toggle:CreateTexture(nil, "BACKGROUND")
    toggle.icon:SetAllPoints()
    local has = ns.Frames.HasAtlas
    if has(ART_MASK) and has(ART_FRAME) and has(ART_GLOW) then
        drawActionArt()
    else
        drawSquareArt()
    end
    -- The key label on a frame of its own over the button's art, as the template's
    -- TextOverlayContainer holds it, so the frame's edge never draws over the text.
    local text = CreateFrame("Frame", nil, toggle)
    text:SetAllPoints()
    toggle.HotKey = text:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
    toggle.HotKey:SetPoint("TOPRIGHT", -4, -5)
    toggle.HotKey:SetSize(BUTTON_SIZE - 8, 10)
    toggle.HotKey:SetJustifyH("RIGHT")
    toggle.HotKey:SetWordWrap(false)
    ns.Keys.Label(toggle.HotKey, 10) -- Keybind Text's size and look, or Text Style's
    toggle:SetScript("OnClick", function(self)
        setMode(not mode)
        if self:IsMouseOver() then
            onEnter(self)
        end
    end)
    toggle:SetScript("OnEnter", onEnter)
    toggle:SetScript("OnLeave", onLeave)
    toggle:Hide()
end

local function onEditMode(active)
    editing = active and true or false
    drawToggle()
end

-- The button is in Edit Mode only while Show Button is on.
local function updateToggle()
    if module.enabled and module.db.button then
        if not toggle then
            buildToggle()
        end
        place()
        ns.EditMode.RegisterModule(module, toggle, L.FISHINGKEY_BINDING, place, onEditMode)
    elseif toggle then
        ns.EditMode.Unregister(toggle)
        editing = false
    end
    drawToggle()
end

-- The mode ---------------------------------------------------------------------------------------

-- Turns fishing mode on or off: the key, the game settings, and the gear follow. `quiet` says
-- nothing in chat (the module turning off).
setMode = function(on, quiet)
    if on == mode then
        return
    end
    mode = on
    updateKeys()
    updateButton()
    holdSettings()
    drawToggle()
    if not quiet then
        module:Print(on and format(L.FISHINGKEY_ON, keyName(module.db.key) or "") or L.FISHINGKEY_OFF)
    end
    start(on and "fish" or "normal")
end

-- Events -----------------------------------------------------------------------------------------

local function onEquipment(_, slot)
    if slot == MAINHAND then
        updateButton()
    end
end

local function onChannelStart(_, unit, _, spellID)
    if unit == "player" and isFishing(spellID) then
        fishing = true
        updateKeys()
    end
end

local function onChannelStop(_, unit)
    if unit == "player" and fishing then
        fishing = false
        updateKeys()
    end
end

-- Before the lockdown: the key's own binding comes back for the fight.
local function onCombatStart()
    fighting = true
    updateKeys()
end

local function onCombatEnd()
    fighting = false
    updateKeys()
end

function module:OnEnable()
    if not button then
        button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
        button:RegisterForClicks("AnyDown", "AnyUp")
        button:SetScript("PreClick", preClick)
        owner = CreateFrame("Frame")
        ns.AfterCombat(function()
            -- On the press, however the game's Cast on Key Down is set, so the release after a
            -- loot (the binding is back on the button by then) doesn't cast again.
            button:SetAttribute("useOnKeyDown", true)
        end)
    end
    mode, fishing, fighting = false, false, InCombatLockdown() and true or false
    self:On("PLAYER_EQUIPMENT_CHANGED", onEquipment)
    self:On("UNIT_SPELLCAST_CHANNEL_START", onChannelStart)
    self:On("UNIT_SPELLCAST_CHANNEL_STOP", onChannelStop)
    self:On("PLAYER_REGEN_DISABLED", onCombatStart)
    self:On("PLAYER_REGEN_ENABLED", onCombatEnd)
    self:On("UPDATE_BINDINGS", drawToggle)
    -- Not in the mode, so anything still saved or worn is left from a reload or logout in it.
    ns.CVars.RestoreAll(self.db.saved)
    if next(self.db.worn) ~= nil then
        want, tries = "normal", 0
        retry:Start(LOGIN_DELAY, step)
    end
    updateButton()
    updateKeys()
    updateToggle()
end

-- Turned off: the mode ends, so the key is the player's again, the settings go back, and the gear
-- goes back (after combat, if it's on).
function module:OnDisable()
    setMode(false, true)
    fishing = false
    updateKeys()
    updateButton()
    ns.CVars.RestoreAll(self.db.saved)
    updateToggle()
end

function module:OnOptionChanged(key)
    if key == "key" then
        updateKeys()
        drawToggle()
    elseif key == "interact" or key == "louderBobber" or key == "musicVolume" then
        holdSettings()
    elseif key == "button" then
        updateToggle()
    end
end

-- Short Keybinds turned on or off: the button's key label follows it.
ns.Providers.OnChanged("shortKeybinds", function()
    if module.enabled then
        drawToggle()
    end
end)

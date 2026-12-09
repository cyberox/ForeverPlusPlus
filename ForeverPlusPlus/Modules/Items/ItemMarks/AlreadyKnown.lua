-- Item Marks' Already Known (a module of its own, AlreadyKnown, up to 1.10.0): marks items you
-- can't learn again, such as recipes you know and mounts, pets, and toys you already have, with
-- Blizzard's green ready-check mark on the item's icon (or a tint, green or dark, under the check
-- or alone). It shows on merchants, the auction house, bags, the inbox, and the loot window and
-- loot rolls, each with its own checkbox.
--
-- "Known" is what the game's own item tooltip says: its "Already known" line, or the pet
-- line's "Collected (1/3)". Forever has no caged battle pets (item 82800, the Pet Cage, isn't in
-- its data), so auction rows are items only.
-- Nothing is written onto Blizzard's frames: our own textures sit on the icons, a check mark and
-- a tint that multiplies the icon, and the icon's own color is never touched. The check is
-- drawn above the tint, so it stays bright on a darkened icon.
local _, ns = ...

local _G, type, strfind, ipairs, wipe = _G, type, strfind, ipairs, wipe
local C_Item = C_Item
local C_ToyBox = C_ToyBox
local GetTime = GetTime

local L = ns.L
local ItemButtons = ns.ItemButtons

-- Its settings' prefix in Item Marks' (`knownCorner`, `knownBags`).
local PREFIX = "known"

local module = ns.modules.ItemMarks:NewPart({
    key = "alreadyKnown", name = L.ALREADYKNOWN_TITLE, description = L.ALREADYKNOWN_DESC,
    section = L.ALREADYKNOWN_TITLE,
}, {
    knownStyle = "check", -- "check" mark, "tint" the icon, or "both"
    knownTint = "green", -- the tint's color, a key of TINTS: "dark" darkens the icon
    knownCorner = "BOTTOMLEFT", -- where the check sits, out of Upgrade Arrows' (top left) way
    knownSize = 18, -- the check on a bag icon, like every mark's; other places scale from it
    knownPadding = 1, -- how far the check sits in from its corner, in pixels
    knownMerchant = true,
    knownAuction = true,
    knownBags = true,
    knownMail = true,
    knownLoot = true,
})

-- The check's corner, size, and padding matter only while the mark has a check.
local function hasCheck(db)
    return db.knownStyle ~= "tint"
end

-- Tint Color's choices (ns.Colors.Option). Each multiplies the icon (MOD blend), so every color
-- also darkens it a little; "dark" only darkens, leaving the check above it the brightest thing
-- on the icon.
local TINTS = {
    { "green", L.ALREADYKNOWN_TINT_GREEN, 0.45, 1, 0.45 },
    { "dark", L.ALREADYKNOWN_TINT_DARK, 0.3, 0.3, 0.3 },
    { "red", L.ALREADYKNOWN_TINT_RED, 1, 0.4, 0.4 },
    { "gold", L.ALREADYKNOWN_TINT_GOLD, 1, 0.82, 0.35 },
    { "blue", L.ALREADYKNOWN_TINT_BLUE, 0.45, 0.65, 1 },
}
local GREEN = { 0.45, 1, 0.45 }

module:AddOptions(ns.Options({
    {
        key = "knownStyle", name = L.ALREADYKNOWN_STYLE, description = L.ALREADYKNOWN_STYLE_DESC,
        section = L.ICONMARK_SECTION_MARK,
        choices = {
            { "check", L.ALREADYKNOWN_STYLE_CHECK },
            { "tint", L.ALREADYKNOWN_STYLE_TINT },
            { "both", L.ALREADYKNOWN_STYLE_BOTH },
        },
    },
    ns.Colors.Option("knownTint", TINTS, {
        name = L.ALREADYKNOWN_TINT, description = L.ALREADYKNOWN_TINT_DESC,
        section = L.ICONMARK_SECTION_MARK, added = "2.0.0",
        shown = function(db)
            return db.knownStyle ~= "check"
        end,
    }),
    -- Its check lands on items Upgrade Arrows and Appearance Icons mark too, never on the gear
    -- Disenchant Icons and Item Levels mark.
    ItemButtons.MarkOptions(module, {
        prefix = PREFIX, shown = hasCheck, added = "1.2.0",
        corner = { description = L.ALREADYKNOWN_CORNER_DESC },
        size = { name = L.ALREADYKNOWN_SIZE },
        mark = { marks = { known = true }, text = L.ALREADYKNOWN_CONFLICT, shows = hasCheck },
    }),
    ItemButtons.PlaceOption("bags", { description = L.ALREADYKNOWN_BAGS_DESC }, PREFIX),
    ItemButtons.PlaceOption("merchant", { description = L.ALREADYKNOWN_MERCHANT_DESC }, PREFIX),
    ItemButtons.PlaceOption("auction", { description = L.ALREADYKNOWN_AUCTION_DESC }, PREFIX),
    ItemButtons.PlaceOption("loot", { description = L.ALREADYKNOWN_LOOT_DESC, changed = "0.9.0" }, PREFIX),
    ItemButtons.PlaceOption("mail", { description = L.ALREADYKNOWN_MAIL_DESC }, PREFIX),
}))

local CHECK_TEXTURE = "Interface\\RaidFrame\\ReadyCheck-Ready" -- Blizzard's ready check mark
-- Seconds an item that isn't known is believed before it's looked at again, only on a client
-- without the learning events below: with them "not known" stands until one fires.
local RECHECK = 10
-- Learning anything that can be known: a recipe or class book (a spell), a mount, a pet, a toy.
local LEARN_EVENTS = { "SPELLS_CHANGED", "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_SKILL_LINE", "NEW_MOUNT_ADDED",
    "NEW_PET_ADDED", "NEW_TOY_ADDED", "COMPANION_LEARNED" }

-- Is it known ---------------------------------------------------------------------------------

-- The pet line's "Collected (%d/%d)" as a pattern. Probe: the string is the client's.
local petKnown = _G.ITEM_PET_KNOWN and "^" .. ns.Text.FormatPattern(_G.ITEM_PET_KNOWN)

-- Nil while the game has no tooltip for the item yet (not cached), so that isn't taken for "no".
local function tooltipKnown(link)
    local lines = ItemButtons.TooltipLines(link)
    if not lines then
        return nil
    end
    local alreadyKnown = _G.ITEM_SPELL_KNOWN
    for i = 1, #lines do
        local text = lines[i].leftText
        if ns.IsText(text)
            and (text == alreadyKnown or (petKnown and strfind(text, petKnown))) then
            return true
        end
    end
    return false
end

-- Only these kinds of item can be known, so only they are worth a tooltip lookup: recipes (and
-- class books), companion pets and mounts, glyphs, caged pets, and toys. Enum.ItemClass and
-- Enum.ItemMiscellaneousSubclass values.
local RECIPE, MISC, GLYPH, BATTLE_PET = 9, 15, 16, 17
local PET, MOUNT = 2, 5

local kinds = {} -- itemID -> whether its kind can be known, which never changes

-- Whether an item's kind can be known. "No" is remembered only for an item whose class says so:
-- toys are misc items, and a toy's info may not have loaded yet.
local function canBeKnown(itemID, classID, subclassID)
    local can = kinds[itemID]
    if can ~= nil then
        return can
    end
    if classID == RECIPE or classID == GLYPH or classID == BATTLE_PET then
        can = true
    elseif classID == MISC and (subclassID == PET or subclassID == MOUNT) then
        can = true
    else
        can = C_ToyBox and C_ToyBox.GetToyInfo and C_ToyBox.GetToyInfo(itemID) ~= nil or false
    end
    if can or (classID and classID ~= MISC) then
        kinds[itemID] = can
    end
    return can
end

local known = {} -- key -> true, once known (you don't forget a recipe)
local checked = {} -- key -> GetTime() it was last found not known
local waiting = {} -- itemID -> true while the game has no tooltip for it yet
-- The lookups' own row on the Profiler page: reading an item's tooltip is the costly part.
local Profiler = ns.Profiler
local PART_LOOKUP = Profiler.Part(module, L.ALREADYKNOWN_PART_LOOKUP)

-- Whether the client has the learning events (read in OnEnable): then "not known" is kept until
-- one fires, not looked at again every RECHECK seconds, which read the tooltip of every recipe
-- in the bags each time they opened.
local watched = false

-- Whether `test(arg)` says known, remembering it so a full bag isn't looked up on every update.
-- Not known is remembered until something is learned, since that can make it known.
local function check(key, test, arg)
    if known[key] then
        return true
    end
    local now = GetTime()
    local last = checked[key]
    if last and (watched or now - last < RECHECK) then
        return false
    end
    local result = Profiler.Call(PART_LOOKUP, test, arg)
    if result then
        known[key] = true
        return true
    elseif result == false then
        checked[key] = now
    elseif type(key) == "number" then
        waiting[key] = true -- not loaded yet: look again when its data arrives
    end
    return false
end

---Whether an item link (or "item:123") is one the player already has.
local function itemKnown(link)
    if not link then
        return false
    end
    local itemID, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
    if not itemID or not canBeKnown(itemID, classID, subclassID) then
        return false
    end
    return check(itemID, tooltipKnown, link)
end

-- Marks -----------------------------------------------------------------------------------------

-- Our own textures over the icon, never its color: Blizzard colors icons itself (red for an item
-- you can't use), and putting a color back would wipe Blizzard's.
-- Each tint is colored as it shows (setMark), so a Tint Color change reaches the ones made. The
-- check is on the OVERLAY layer's top sublevel, above the tint (the icon's layer, one up).
local tints = ItemButtons.Overlays(function(icon)
    return ItemButtons.Tint(icon, GREEN)
end)
local checks = ItemButtons.Overlays(function(icon)
    local check = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
    check:SetTexture(CHECK_TEXTURE)
    return check
end)

-- Shows or clears our mark on an icon, as the Mark option says. Check Size is a bag icon's; other
-- icons get it in proportion.
local function setMark(icon, on)
    local db = module.db
    local style = db.knownStyle
    local tint = tints:Set(icon, on and style ~= "check")
    if tint then
        local r, g, b = ns.Colors.Read(TINTS, db.knownTint)
        if not r then
            r, g, b = GREEN[1], GREEN[2], GREEN[3]
        end
        tint:SetColorTexture(r, g, b)
    end
    local check = checks:Set(icon, on and style ~= "tint")
    if check then
        ItemButtons.PlaceMark(check, icon, db, nil, PREFIX)
    end
end

local function clearMarks()
    tints:HideAll()
    checks:HideAll()
end

-- Merchants, the auction house, bags, loot, and loot rolls ------------------------------------------
-- A loot roll is marked as its frame shows, before the player picks Need.

local walk = ItemButtons.Walk(module, function(icon, link, place, itemID)
    if place == "preview" then
        -- A sample item (Lib/Previews.lua) says whether it's known; the character isn't asked.
        setMark(icon, link and itemID.known)
        return
    end
    if place == "auction" then
        -- Known is the item's, whatever its random suffix.
        link = link and itemID and "item:" .. itemID
    end
    setMark(icon, link and itemKnown(link))
end, { places = { "merchant", "auction", "bags", "loot", "journal", "polestar" }, prefix = PREFIX })
module.preview = walk:Preview()

-- Mail ------------------------------------------------------------------------------------------

local function mailLink(mailIndex, attachment)
    local get = _G.GetInboxItemLink or (_G.C_Mail and _G.C_Mail.GetInboxItemLink)
    return get and get(mailIndex, attachment)
end

-- Known when the mail has attachments and every one of them is.
local function mailKnown(mailIndex)
    local any = false
    for n = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
        local link = mailLink(mailIndex, n)
        if link then
            if not itemKnown(link) then
                return false
            end
            any = true
        end
    end
    return any
end

local function updateInbox()
    local inbox = _G.InboxFrame
    if not inbox then
        return
    end
    local perPage = _G.INBOXITEMS_TO_DISPLAY or 7
    local on = module.db.knownMail
    for i = 1, perPage do
        local icon = _G["MailItem" .. i .. "ButtonIcon"]
        setMark(icon, on and mailKnown(((inbox.pageNum or 1) - 1) * perPage + i))
    end
end

local function updateOpenMail()
    local inbox = _G.InboxFrame
    local mailIndex = inbox and inbox.openMailID
    local on = module.db.knownMail and mailIndex
    for n = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
        local icon = _G["OpenMailAttachmentButton" .. n .. "IconTexture"]
        local link = on and mailLink(mailIndex, n)
        setMark(icon, link and itemKnown(link))
    end
end

-- Module ----------------------------------------------------------------------------------------

local function refresh()
    walk:Refresh()
    local mail = _G.MailFrame
    if mail and mail:IsShown() then
        updateInbox()
        updateOpenMail()
    end
end

local refreshSoon = ns.Frames.Coalesce(refresh, 0.5, module)

-- Something was learned: the "not known" answers are looked at again, a moment after the event
-- since the tooltip can still say the old thing during it, and once for a burst of events.
local onLearned = ns.Frames.Coalesce(function()
    wipe(checked)
    refresh()
end, 0.5, module)

-- Item data arrives a little after a window opens; look again once it has. This fires for every
-- item the game loads (the auction house loads hundreds), so only for an item we couldn't answer
-- for yet, or while a merchant or the mailbox is open, whose links are missing until it loads.
local function onItemInfo(_, itemID)
    local merchant, mail = _G.MerchantFrame, _G.MailFrame
    if not ((itemID and waiting[itemID]) or (merchant and merchant:IsShown())
        or (mail and mail:IsShown())) then
        return
    end
    if itemID then
        waiting[itemID] = nil
    end
    refreshSoon()
end

function module:OnEnable()
    -- Forever's mail frame redraws through its mixins (InboxMixin:Update, OpenMailMixin:Update,
    -- build 70338 on), not Classic's InboxFrame_Update and OpenMail_Update.
    self:Hook(_G.InboxFrame, "Update", updateInbox)
    self:Hook(_G.OpenMailFrame, "Update", updateOpenMail)
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
    watched = false
    for _, event in ipairs(LEARN_EVENTS) do
        if ns.HasEvent(event) then
            self:On(event, onLearned)
            watched = true
        end
    end
    walk:Hook()
    refresh()
end

function module:OnDisable()
    walk:Stop()
    wipe(checked) -- something may be learned while it's off
    clearMarks()
end

function module:OnOptionChanged()
    if self.enabled then
        refresh()
    end
end

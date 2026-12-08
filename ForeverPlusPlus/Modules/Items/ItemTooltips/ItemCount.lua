-- Item Tooltips' item count: how many of an item you own, just above the prices: the total,
-- then how many are in your bags and in your bank in gray, with Blizzard's bag and bank icons
-- (or words). With Other Characters, a gray line for each of your other characters on this realm
-- that has some, its name in its class color.
--
-- The counts are Lib/Characters.lua's, which the part uses while it's on: bags are counted live,
-- and the bank while it's open and kept per character, since the bank's contents only change at
-- the bank. Before a character has opened the bank, the client's own bank count is used, which
-- may be nothing until then. Another character's counts are as it left them.
local _, ns = ...

local ipairs, format, tconcat = ipairs, string.format, table.concat
local C_Item, GetFileIDFromPath = C_Item, GetFileIDFromPath
local GRAY_FONT_COLOR = GRAY_FONT_COLOR

local L = ns.L
local ItemTooltip = ns.ItemTooltip
local Characters = ns.Characters

local module = ns.modules.ItemTooltips:NewPart({
    key = "itemCount", name = L.ITEMCOUNT_TITLE, description = L.ITEMCOUNT_DESC,
    section = L.ITEMCOUNT_TITLE,
}, {
    itemCount = false,
    bank = true,
    labels = "icons", -- "icons" (Blizzard's bag and bank icons) or "words"
    others = false, -- a line per other character of this realm that has the item
})

module:AddOptions({
    { key = "bank", name = L.ITEMCOUNT_BANK, description = L.ITEMCOUNT_BANK_DESC },
    {
        key = "labels", name = L.ITEMCOUNT_LABELS, description = L.ITEMCOUNT_LABELS_DESC,
        choices = { { "icons", L.ITEMCOUNT_LABELS_ICONS }, { "words", L.ITEMCOUNT_LABELS_WORDS } },
    },
    { key = "others", name = L.ITEMCOUNT_OTHERS, description = L.ITEMCOUNT_OTHERS_DESC, added = "2.0.0" },
})

-- Forgets a deleted character's counts, in the part's band.
module.actions = { Characters.ForgetAction() }

-- Icons ----------------------------------------------------------------------------------------
-- Blizzard's own art at the text's height: an atlas when the client has it, else a texture file
-- the client has, else none (and the words show instead).

local function iconMarkup(atlas, file)
    if ns.Frames.HasAtlas(atlas) then
        return format("|A:%s:0:0|a", atlas)
    end
    if not GetFileIDFromPath or GetFileIDFromPath(file) then
        return format("|T%s:0|t", file)
    end
end

local icons -- { bags = markup|false, bank = markup|false }, found once

local function icon(place)
    if not icons then
        icons = {
            bags = iconMarkup("bag-main", "Interface\\Buttons\\Button-Backpack-Up") or false,
            bank = iconMarkup("Banker", "Interface\\Minimap\\Tracking\\Banker") or false,
        }
    end
    return icons[place]
end

-- Tooltip --------------------------------------------------------------------------------------

local function part(place, count, db)
    local mark = db.labels == "icons" and icon(place)
    if mark then
        return format(L.ITEMCOUNT_ICON_COUNT, mark, count)
    end
    return format(place == "bags" and L.ITEMCOUNT_IN_BAGS or L.ITEMCOUNT_IN_BANK, count)
end

-- "45 (bag 30  bank 15)": the total, where they are in gray. With all of them in one place, just
-- that place and its count. Nil with none.
local function countText(bags, bank, db)
    local total = bags + bank
    if total <= 0 then
        return nil
    end
    if bags > 0 and bank > 0 then
        local where = tconcat({ part("bags", bags, db), part("bank", bank, db) }, L.ITEMCOUNT_SEPARATOR)
        return format(L.ITEMCOUNT_TOTAL, total, GRAY_FONT_COLOR:WrapTextInColorCode(format(L.ITEMCOUNT_WHERE, where)))
    end
    return part(bags > 0 and "bags" or "bank", total, db)
end

-- Made-up counts for the Settings page's sample tooltip (Previews.IsSample), where the character
-- has none of the item or no other character of the realm has any: this character's, and an alt
-- named for one of the sample's made-up players. Only ever drawn, never saved.
local SAMPLE_HERE = { bags = 3, bank = 2 }
local SAMPLE_SPEAKER = 1 -- which of Previews.SPEAKERS is the alt
local SAMPLE_ALT = { bags = 1, bank = 4 }

local function sampleAlt(realm)
    local speaker = ns.Previews.SPEAKERS[SAMPLE_SPEAKER]
    return {
        name = speaker.name:match("^%S+") or speaker.name, class = speaker.class, realm = realm,
        bags = SAMPLE_ALT.bags, bank = SAMPLE_ALT.bank,
    }
end

-- "Owned: 45 (bag 30  bank 15)" in white, then with Other Characters "Thrall: 12 (...)" in gray
-- for each other character of this realm that has some, as last counted on it.
local function addCount(tooltip, data)
    local id = module.enabled and ItemTooltip.ItemID(data)
    if not (id and C_Item.GetItemCount) then
        return
    end
    local db = module.db
    local sample = ns.Previews and ns.Previews.IsSample and ns.Previews.IsSample(tooltip)
    local bags, bank = Characters.Here(id)
    if sample and bags + bank <= 0 then
        bags, bank = SAMPLE_HERE.bags, SAMPLE_HERE.bank
    end
    local text = countText(bags, db.bank and bank or 0, db)
    if text then
        ItemTooltip.AddInfo(tooltip, L.ITEMCOUNT_LINE, text, db.align, "white")
    end
    if not db.others then
        return
    end
    local realm = Characters.Realm()
    local shown = false
    for _, character in ipairs(Characters.Count(id)) do
        -- A realm the game didn't say (often, on Forever) counts as this one.
        local other = not character.current and Characters.SameRealm(character.realm, realm)
            and countText(character.bags, db.bank and character.bank or 0, db)
        if other then
            ItemTooltip.AddInfo(tooltip, Characters.Label(character, realm), other, db.align, "gray")
            shown = true
        end
    end
    if sample and not shown then
        local alt = sampleAlt(realm)
        local other = countText(alt.bags, db.bank and alt.bank or 0, db)
        if other then
            ItemTooltip.AddInfo(tooltip, Characters.Label(alt, realm), other, db.align, "gray")
        end
    end
end

function module:OnEnable()
    Characters.Use(self)
    -- The hook can't be removed; addCount checks the part is on instead.
    ItemTooltip.OnInfo(addCount, module)
end

function module:OnDisable()
    Characters.Release(self)
end

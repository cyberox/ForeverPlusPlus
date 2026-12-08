-- Where a module's page shows each preview (Lib/Previews.lua, Previews.Places), read from the real
-- module files: one that is the whole page's (the module's own, or a stage several of its parts
-- paint) in the page's one place, and one that is a part's alone in that part's band. A mistake
-- here is a part's sample over another part's options, as Vendors' Bulk Buy popup was over Auto
-- Repair and Sell Junk.
local T = ...
local eq = T.eq

local ns, _, broken = T.Whole()
eq(table.concat(broken, "\n  "), "", "previews: every file loads")
local Previews = ns.Previews

-- The page's previews as one line ("module" for the module's own, else the part's key), and the
-- parts with a sample in their band, sorted.
local function places(name, listed)
    local page, bands = Previews.Places(ns.modules[name], listed)
    local list, keys = {}, {}
    for i, each in ipairs(page) do
        list[i] = each.part or "module"
    end
    for key in pairs(bands) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return table.concat(list, " "), table.concat(keys, " ")
end

local page, bands = places("Vendors")
eq(page, "", "previews: no page preview for Vendors, whose one sample is a part's")
eq(bands, "bulkBuy", "previews: Bulk Buy's popup in Bulk Buy's band")

page, bands = places("HideAndFade")
eq(page, "module", "previews: Hide and Fade's own sketch for the whole page")
eq(bands, "unitFrames", "previews: Hide Unit Frames' frames in its band, a stage only it paints")

page, bands = places("GearWarnings")
eq(page, "", "previews: no page preview where each part's sample is its own")
eq(bands, "durability lowAmmo", "previews: two parts on the frame stage each in their own band")

page, bands = places("QuestDetails")
eq(page, "", "previews: a stage only some parts paint (a quest giver's list) isn't the page's")
eq(bands, "bestQuestReward foreverIcons questLevels",
    "previews: it's in the first one's band, once, and the parts alone on theirs in their bands")

-- A part's own button, not the module's: Fishing Mode's, and Smart Buff's, Food Buff's, and
-- Sleeping Bag's reminder buttons.
page, bands = places("FishingKey")
eq(page .. "|" .. bands, "|modeKey", "previews: Fishing Mode's button in its band")
page, bands = places("Macros")
eq(page .. "|" .. bands, "|foodBuff sleepingBag smartBuff", "previews: each reminder button in its band")

-- Item Marks: every mark paints the one bag, so it's the whole page's, and no band has its own.
page, bands = places("ItemMarks")
eq(select(2, page:gsub("%S+", "")), 1, "previews: one bag for every mark, once")
eq(bands, "", "previews: no mark's band has a sample of its own")

-- A part with no band on the page (`listed` leaves it out) has none anywhere.
page, bands = places("Vendors", {})
eq(page .. bands, "", "previews: a part that isn't listed gets no shelf")

-- A column beside the options (360 wide in our window): a big sample makes one (Beside), and a
-- small one joins one the page has (Fits), as Best Quest Reward's does Quest Levels'.
local COLUMN = 360
local QuestDetails = ns.modules.QuestDetails
eq(Previews.Beside(QuestDetails, "questLevels", COLUMN), true, "previews: a quest giver's list makes a column")
eq(Previews.Beside(QuestDetails, "bestQuestReward", COLUMN), false, "previews: the rewards alone make none")
eq(Previews.Fits(QuestDetails, "bestQuestReward", COLUMN), true, "previews: but join the page's")
eq(Previews.Beside(ns.modules.Bags, "junkDelete", COLUMN), true, "previews: Delete Junk's loot window goes beside")
eq(Previews.Beside(ns.modules.Vendors, "bulkBuy", COLUMN), true, "previews: Bulk Buy's popup goes beside")
eq(Previews.Fits(ns.modules.Bags, "bagSlotCounter", COLUMN), true, "previews: Bag Slot Counter's joins it")

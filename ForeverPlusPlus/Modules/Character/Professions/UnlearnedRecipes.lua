-- Professions' Unlearned Recipes: the open profession's recipes the character doesn't know, in
-- Blizzard's own recipe list, each in its category among the learned ones. Blizzard's Filter menu
-- gets the modern game's Show Learned and Show Unlearned checkboxes back (learned only, unlearned
-- only, or both), and a submenu of our own filters for the unlearned: where they come from, when
-- they can be learned, and whether the item that teaches one is in the bags. Each row shows the
-- skill it takes to learn, green now, yellow soon, red later, and the recipe page the item that
-- teaches it. Where to Get Them puts where each comes from in its row's tooltip: the recipe item,
-- and with the QuestieDB addon, the vendors that sell it (the player's side and nearest first),
-- what drops or holds it, and the quests that give it.
--
-- Why it adds them itself: on Forever the game gives every recipe's info, learned or not
-- (GetAllRecipeIDs and GetRecipeInfo), but its filtered list never holds an unlearned one, even with
-- SetShowUnlearned(true) (docs/forever-api.md). Blizzard's list code already draws, sorts,
-- collapses, and selects unlearned recipes, so this hands them to RecipeList.lua, which gives the
-- list a tree of its own in Blizzard's node shapes, and Blizzard's code does the rest.
local _, ns = ...

local _G, ipairs, pairs, type, format, pcall, tostring = _G, ipairs, pairs, type, string.format, pcall, tostring
local concat = table.concat
local floor, min = math.floor, math.min
local CreateFrame, GameTooltip, IsControlKeyDown = CreateFrame, GameTooltip, IsControlKeyDown
local C_TradeSkillUI, C_Item = C_TradeSkillUI, C_Item

local L = ns.L
local Professions = ns.Professions -- ours; Blizzard's global of the same name is _G.Professions
local QuestieDB, WorldMap = ns.QuestieDB, ns.WorldMap

local professions = ns.modules.Professions
local internal = professions.internal
local List = internal.RecipeList
local module = professions:NewPart({
    key = "unlearnedRecipes", name = L.PROFESSIONS_UNLEARNED, description = L.PROFESSIONS_UNLEARNED_DESC,
    section = L.PROFESSIONS_UNLEARNED, added = "1.6.0",
}, {
    unlearnedShow = false, -- the Filter menu's Show Unlearned: the list stays Blizzard's until ticked
    unlearnedLearned = true, -- and its Show Learned: off with Show Unlearned on, only unlearned ones
    unlearnedItems = true, -- sources: recipes an item teaches
    unlearnedOthers = true, -- and the rest (trainers and the like)
    unlearnedNow = true, -- when: can be learned now
    unlearnedSoon = true, -- within unlearnedWithin points
    unlearnedWithin = 25,
    unlearnedLater = true, -- further off, or past the rank's most
    unlearnedUnknown = true, -- the skill to learn it isn't known
    unlearnedBags = false, -- only those whose item is in the bags
    unlearnedTips = false, -- where an unlearned recipe comes from, in its row's tooltip
    unlearnedVendors = false, -- and QuestieDB's vendors, drops, and quests for its item
})

-- Blizzard's own words where the client has them, so the menu reads as the modern game's.
local SHOW_LABEL = _G.PROFESSION_RECIPES_SHOW_UNLEARNED or L.PROFESSIONS_UNLEARNED_SHOW
local LEARNED_LABEL = _G.PROFESSION_RECIPES_SHOW_LEARNED or L.PROFESSIONS_UNLEARNED_LEARNED
local MENU_LABEL = _G.PROFESSIONS_CATEGORY_UNLEARNED or L.PROFESSIONS_UNLEARNED_MENU
local SOURCES_LABEL = _G.SOURCES or L.PROFESSIONS_UNLEARNED_SOURCES

-- The source kinds' checkboxes, by Professions.RECIPE_SOURCES' keys: a kind added there needs its
-- checkbox here, and is left out of the menu until it has one.
local SOURCE_OPTIONS = {
    item = { key = "unlearnedItems", name = L.PROFESSIONS_UNLEARNED_ITEMS },
    other = { key = "unlearnedOthers", name = L.PROFESSIONS_UNLEARNED_OTHERS },
}
local WHEN_OPTIONS = {
    { when = "now", key = "unlearnedNow", name = L.PROFESSIONS_UNLEARNED_NOW },
    { when = "soon", key = "unlearnedSoon", name = L.PROFESSIONS_UNLEARNED_SOON },
    { when = "later", key = "unlearnedLater", name = L.PROFESSIONS_UNLEARNED_LATER },
    { when = "unknown", key = "unlearnedUnknown", name = L.PROFESSIONS_UNLEARNED_UNKNOWN },
}

module:AddOptions({
    { key = "unlearnedLearned", name = LEARNED_LABEL, description = L.PROFESSIONS_UNLEARNED_LEARNED_DESC },
    { key = "unlearnedShow", name = SHOW_LABEL, description = L.PROFESSIONS_UNLEARNED_SHOW_DESC },
    {
        key = "unlearnedItems", name = L.PROFESSIONS_UNLEARNED_ITEMS, description = L.PROFESSIONS_UNLEARNED_ITEMS_DESC,
        section = SOURCES_LABEL, requires = "unlearnedShow",
    },
    {
        key = "unlearnedOthers", name = L.PROFESSIONS_UNLEARNED_OTHERS,
        description = L.PROFESSIONS_UNLEARNED_OTHERS_DESC, requires = "unlearnedShow",
    },
    {
        key = "unlearnedNow", name = L.PROFESSIONS_UNLEARNED_NOW, description = L.PROFESSIONS_UNLEARNED_NOW_DESC,
        section = L.PROFESSIONS_UNLEARNED_WHEN, requires = "unlearnedShow",
    },
    {
        key = "unlearnedSoon", name = L.PROFESSIONS_UNLEARNED_SOON, description = L.PROFESSIONS_UNLEARNED_SOON_DESC,
        requires = "unlearnedShow", slider = "unlearnedWithin",
    },
    {
        key = "unlearnedWithin", name = L.PROFESSIONS_UNLEARNED_WITHIN, description = L.PROFESSIONS_UNLEARNED_WITHIN_DESC,
        requires = "unlearnedSoon", min = 5, max = 75, step = 5, format = "%d",
    },
    {
        key = "unlearnedLater", name = L.PROFESSIONS_UNLEARNED_LATER, description = L.PROFESSIONS_UNLEARNED_LATER_DESC,
        requires = "unlearnedShow",
    },
    {
        key = "unlearnedUnknown", name = L.PROFESSIONS_UNLEARNED_UNKNOWN,
        description = L.PROFESSIONS_UNLEARNED_UNKNOWN_DESC, requires = "unlearnedShow",
    },
    {
        key = "unlearnedBags", name = L.PROFESSIONS_UNLEARNED_BAGS, description = L.PROFESSIONS_UNLEARNED_BAGS_DESC,
        requires = "unlearnedShow",
    },
    {
        key = "unlearnedTips", name = L.PROFESSIONS_UNLEARNED_TIPS, description = L.PROFESSIONS_UNLEARNED_TIPS_DESC,
        section = L.SECTION_TOOLTIPS, requires = "unlearnedShow", added = "2.0.0",
    },
    {
        key = "unlearnedVendors", name = L.PROFESSIONS_UNLEARNED_VENDORS,
        description = L.PROFESSIONS_UNLEARNED_VENDORS_DESC, requires = "unlearnedTips", added = "2.0.0",
        available = function() return QuestieDB.IsAvailable() end,
        needs = format(L.SETTINGS_NEEDS_ADDON, "QuestieDB"),
    },
})

-- What the game's data can and can't say, under the part's band while it's on.
module.notice = { text = L.PROFESSIONS_UNLEARNED_LIMITS, description = L.PROFESSIONS_UNLEARNED_LIMITS_DESC }

local craftingPage, ownList = List.Page, List.OwnList

-- The open profession's unlearned recipes -----------------------------------------------------------
-- Read once per profession (and again after a recipe is learned or the window opens again): each
-- `{ info, item, learn, line, inLine }`, info our own copy of the recipe's info at its first rank,
-- as Blizzard lists ranked recipes. Left out: junk the game still knows (Professions.IsJunkRecipe:
-- disabled, dummy, unnamed, "[DNT]", "Deprecated"), Season of Discovery's recipes, and a recipe
-- whose earlier rank is learned, which Blizzard's list already shows.

local cache -- { professionID, list }

local function forget()
    cache = nil
end

local RANKS_MAX = 10 -- a guard on the rank chain

local function firstRank(info)
    local T = C_TradeSkillUI
    for _ = 1, RANKS_MAX do
        local previous = info.previousRecipeID and T.GetRecipeInfo(info.previousRecipeID)
        if not previous then
            break
        end
        info = previous
    end
    return info
end

local function copy(info)
    local own = {}
    for key, value in pairs(info) do
        own[key] = value
    end
    -- Blizzard's sort compares these as numbers; on Forever every recipe had them (2026-11-09).
    if type(own.maxTrivialLevel) ~= "number" then
        own.maxTrivialLevel = 0
    end
    if type(own.itemLevel) ~= "number" then
        own.itemLevel = 0
    end
    return own
end

local function candidates(professionID)
    if cache and cache.professionID == professionID then
        return cache.list
    end
    local T = C_TradeSkillUI
    local data = internal.recipes or {}
    local inLine = T.IsRecipeInSkillLine
    -- Season of Discovery's recipes, which the client still has and Forever doesn't: by their
    -- category, from the generated Data.lua.
    local retired = internal.retiredCategories or {}
    local list, seen = {}, {}
    for _, id in ipairs(T.GetAllRecipeIDs() or {}) do
        local info = T.GetRecipeInfo(id)
        if info and not info.learned and not Professions.IsJunkRecipe(info) and not retired[info.categoryID] then
            local first = firstRank(info)
            if not first.learned and not seen[first.recipeID] and not Professions.IsJunkRecipe(first)
                and not retired[first.categoryID] then
                seen[first.recipeID] = true
                local entry = data[first.skillLineAbilityID]
                list[#list + 1] = {
                    info = copy(first), item = entry and entry[5], learn = entry and entry[6],
                    line = entry and entry[3],
                    inLine = not (inLine and professionID) or inLine(first.recipeID, professionID),
                }
            end
        end
    end
    cache = { professionID = professionID, list = list }
    return list
end

-- What the list shows -----------------------------------------------------------------------------

local shown = {} -- recipe ID -> its candidate, for the rows and the page, from the last build

local function filters(db)
    local sources = {}
    for source, option in pairs(SOURCE_OPTIONS) do
        sources[source] = db[option.key]
    end
    local when = {}
    for _, option in ipairs(WHEN_OPTIONS) do
        when[option.when] = db[option.key]
    end
    return { sources = sources, when = when, bags = db.unlearnedBags }
end

-- While one of Blizzard's own filters is on that no unlearned recipe passes (Has Skill Up, Have
-- Materials), or one this can't tell for them (Slots, categories), none is added. Probe: each
-- call is Mainline's.
local function blizzardNarrows()
    local T = C_TradeSkillUI
    return (T.GetOnlyShowMakeableRecipes and T.GetOnlyShowMakeableRecipes())
        or (T.GetOnlyShowSkillUpRecipes and T.GetOnlyShowSkillUpRecipes())
        or (T.AreAnyInventorySlotsFiltered and T.AreAnyInventorySlotsFiltered())
        or (T.AnyRecipeCategoriesFiltered and T.AnyRecipeCategoriesFiltered())
end

-- The search box's text as Blizzard filters by it (Professions.OnRecipeListSearchTextChanged: a
-- name, or "60-70" and "~65" as item levels), and whether the player is searching.
local function search()
    local T = C_TradeSkillUI
    local text = T.GetRecipeItemNameFilter and T.GetRecipeItemNameFilter()
    local low, high
    if T.GetRecipeItemLevelFilter then
        low, high = T.GetRecipeItemLevelFilter()
    end
    if type(high) == "number" and high > 0 then
        return true, nil, low, high
    end
    if type(text) == "string" and text ~= "" then
        return true, text
    end
    return false
end

-- The unlearned recipes' infos to show now: those the filters, the search, and Blizzard's list
-- (`has`, what RecipeList.lua read from its tree) leave in. Fills `shown`.
local function pick(has)
    shown = {}
    local db = module.db
    local learnedIDs, learnedNames = has.ids, has.names
    local page = craftingPage()
    local profession = page and page.professionInfo
    local searching, text, low, high = search()
    local wanted = filters(db)
    local skills = {} -- line -> { skill, max }
    local list = {}
    for _, recipe in ipairs(candidates(profession and profession.professionID)) do
        local info = recipe.info
        local keep = (searching or recipe.inLine) and not learnedIDs[info.recipeID]
            and not learnedNames[info.name]
        if keep and searching then
            if high then
                keep = info.itemLevel >= low and info.itemLevel <= high
            else
                keep = Professions.MatchesSearch(info.name, text)
            end
        end
        if keep then
            local line = recipe.line
            local skill = line and skills[line]
            if line and not skill then
                local level, most = Professions.Progress(line)
                skill = { level, most }
                skills[line] = skill
            end
            -- The item's skill from the tables, or else what a trainer's window said (read here,
            -- not kept with the candidates, since a trainer may be visited with this window open).
            recipe.need = recipe.learn or Professions.TrainerSkill(info.name)
            recipe.state = Professions.LearnState(recipe.need, skill and skill[1], skill and skill[2],
                db.unlearnedWithin)
            recipe.inBags = db.unlearnedBags and recipe.item ~= nil and (C_Item.GetItemCount(recipe.item) or 0) > 0
            if Professions.PassesUnlearned(recipe, wanted) then
                list[#list + 1] = info
                shown[info.recipeID] = recipe
            end
        end
    end
    return list, searching
end

local learnColumn -- the rows' column, below

-- What this part adds to the list, as the two Show checkboxes ask for it: with both on, or only
-- Show Unlearned, RecipeList.lua builds a tree of learned and unlearned recipes together in each
-- category (of the unlearned alone with only Show Unlearned). With only Show Learned, or nothing
-- to add while it's on too, the list stays Blizzard's (or only sorted).
List.adder = {
    wants = function()
        local db = module.db
        return module.enabled and not (db.unlearnedLearned and not db.unlearnedShow)
    end,
    add = function(has)
        local db = module.db
        local wantLearned = db.unlearnedLearned
        local unlearned, searching = {}, false
        shown = {}
        -- While one of Blizzard's own filters is on, no unlearned recipe is shown (blizzardNarrows).
        if db.unlearnedShow and not blizzardNarrows() then
            unlearned, searching = pick(has)
        end
        if wantLearned and #unlearned == 0 then
            return nil -- nothing to add: Blizzard's as it is
        end
        learnColumn:Use(#unlearned > 0)
        return { learned = wantLearned, recipes = unlearned, searching = searching }
    end,
    clear = function()
        shown = {}
        learnColumn:Use(false)
    end,
}

local refresh = List.Refresh

-- The rows ------------------------------------------------------------------------------------------
-- The skill an unlearned recipe takes to learn, at the right end of its row in its own column
-- (Professions.NewRowColumn): left of the others, which unlearned rows leave empty, so known rows
-- keep theirs where they were.

local function stateColor(state)
    if state == "now" then
        return GREEN_FONT_COLOR
    elseif state == "soon" then
        return YELLOW_FONT_COLOR
    end
    return RED_FONT_COLOR
end

learnColumn = Professions.NewRowColumn(40, 20, 2) -- up to three digits
local numbers = ns.ItemButtons.Overlays(function(row)
    local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetJustifyH("RIGHT")
    return internal.StyleText(text)
end)

-- Draws the skill `recipe` (one of `shown`, or nil) takes to learn on its row.
local function drawNumber(row, recipe)
    local value = recipe and recipe.state ~= "unknown" and recipe.need or nil
    local text = numbers:Set(row, value)
    if text then
        text:SetText(value)
        text:SetTextColor(stateColor(recipe.state):GetRGB())
    end
    learnColumn:Place(row, text)
end

local function rowNumber(row, node)
    if not (row and row.Label) then
        return
    end
    local info = Professions.RowRecipe(row, node)
    drawNumber(row, module.enabled and info and not info.learned and shown[info.recipeID])
end

-- Its preview, on the sample recipe list (internal.Preview): with Show Unlearned ticked, the
-- unlearned row the stage leaves hidden, with the skill it takes, whether that's now, soon, or
-- later by the made-up skill and this part's Within. The sample's learned rows stay, whatever Show
-- Learned says.
module.preview = internal.Preview(function(stage, on)
    local show = on and module.db.unlearnedShow
    for _, row in ipairs(stage.rows) do
        local spec, recipe = row.spec, nil
        if not row.info.learned then
            row:SetShown(show and true or false)
            if show then
                recipe = { need = spec.learn, state = Professions.LearnState(spec.learn, spec.skill, spec.max,
                    module.db.unlearnedWithin) }
            end
        end
        learnColumn:Use(show, row)
        drawNumber(row, recipe)
    end
end)

-- Where to get them --------------------------------------------------------------------------------
-- With Where to Get Them on, an unlearned row's tooltip (Blizzard's, which shows only for a name too
-- long for its row, or one of ours) says where the recipe comes from: the recipe item that teaches
-- it, or the game's own source text, or a trainer once one has listed it. With Vendors, Drops, and
-- Quests, QuestieDB's sources for that item follow it as Label: value lines, as Blizzard's Sell
-- Price is: the vendors that sell it, the player's side first, nearest first on the player's zone
-- map, with their zone and spot; then what drops it, what holds it, and the quests that give it, a
-- few of each with "and N more". A vendor of the other side shows, in red, only when none of the
-- player's does.

local MAX_LISTED = 3 -- of each kind of source
local sourcesOf = {} -- item ID -> QuestieDB.ItemSources' table, or false for none; while on

local function coloredName(item)
    local name = C_Item.GetItemNameByID(item)
    if not ns.IsText(name) then
        return nil
    end
    local quality = C_Item.GetItemQualityByID(item)
    local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return color and color.hex and (color.hex .. name .. "|r") or name
end

-- The game's own words for where a recipe comes from, if it has any. Probe: GetRecipeSourceText is
-- Mainline's; whether Forever fills it is what the Debug page's dump finds out.
local function sourceText(T, id)
    if not T.GetRecipeSourceText then
        return nil
    end
    local ok, text = pcall(T.GetRecipeSourceText, id)
    if ok and ns.IsText(text) and text ~= "" then
        return ns.Text.Plain((text:gsub("|n", " ")))
    end
end

-- QuestieDB's sources for a recipe item, while Vendors, Drops, and Quests is on and it's there.
local function itemSources(item)
    if not (item and module.db.unlearnedVendors and QuestieDB.IsReady()) then
        return nil
    end
    local found = sourcesOf[item]
    if found == nil then
        found = QuestieDB.ItemSources(item, WorldMap.PlayerSide()) or false
        sourcesOf[item] = found
    end
    return found or nil
end

-- The vendors to list, in order: the usable ones, or every one when none is.
local function vendorsToList(found)
    local mapID, x, y = WorldMap.PlayerZonePosition()
    local width, height
    if mapID then
        width, height = WorldMap.Size(mapID)
    end
    local all = QuestieDB.SortVendors(found.vendors, mapID, x, y, width, height)
    local usable = {}
    for _, vendor in ipairs(all) do
        if vendor.usable and vendor.name then
            usable[#usable + 1] = vendor
        end
    end
    if #usable > 0 then
        return usable
    end
    local named = {}
    for _, vendor in ipairs(all) do
        if vendor.name then
            named[#named + 1] = vendor
        end
    end
    return named
end

-- A spawn as its map's name and its spot in the map's own 0 to 100, or nil.
local function placeText(uiMapID, x, y)
    local zone = uiMapID and WorldMap.MapName(uiMapID)
    if not zone then
        return nil
    end
    if x and y then
        return format(L.PROFESSIONS_SOURCE_PLACE, zone, floor(x * 100 + 0.5), floor(y * 100 + 0.5))
    end
    return zone
end

-- Where a creature or object is, by its kind's record, kept on the entry: its zone's name, or "".
local function whereIs(kind, entry)
    if entry.zone == nil then
        local record = kind == "npc" and QuestieDB.Npc(entry.id) or kind == "object" and QuestieDB.Object(entry.id)
        entry.zone = record and record.uiMapID and WorldMap.MapName(record.uiMapID) or ""
    end
    return entry.zone
end

local function addMore(tooltip, more)
    if more > 0 then
        tooltip:AddLine(format(ns.Text.Plural(L.PROFESSIONS_SOURCE_MORE, more), more), GRAY_FONT_COLOR:GetRGB())
    end
end

-- One line each for the first few of `list` (`{ id, name }`), and "and N more" of `total`.
local function addNamed(tooltip, label, list, total, kind)
    local count = 0
    for _, entry in ipairs(list) do
        if count >= MAX_LISTED then
            break
        end
        count = count + 1
        local where = kind and whereIs(kind, entry) or ""
        local r, g, b = GRAY_FONT_COLOR:GetRGB()
        tooltip:AddDoubleLine(format(label, entry.name), where, 1, 1, 1, r, g, b)
    end
    if count > 0 then
        addMore(tooltip, (total or #list) - count)
    end
end

-- QuestieDB's lines for a recipe item; true when one of them is a vendor with a place to pin.
local function addItemSources(tooltip, item)
    local found = itemSources(item)
    if not found then
        return false
    end
    local vendors = vendorsToList(found)
    local pinnable = false
    local gray = GRAY_FONT_COLOR
    for i = 1, min(#vendors, MAX_LISTED) do
        local vendor = vendors[i]
        local spot = vendor.spot
        local color = vendor.usable and HIGHLIGHT_FONT_COLOR or RED_FONT_COLOR
        local r, g, b = color:GetRGB()
        local where = spot and placeText(spot.uiMapID, spot.x, spot.y) or ""
        tooltip:AddDoubleLine(format(L.PROFESSIONS_SOURCE_VENDOR, vendor.name), where, r, g, b, gray:GetRGB())
        pinnable = pinnable or (i == 1 and vendor.usable and spot ~= nil)
    end
    addMore(tooltip, #vendors - MAX_LISTED)
    addNamed(tooltip, L.PROFESSIONS_SOURCE_DROP, found.drops, found.dropCount, "npc")
    addNamed(tooltip, L.PROFESSIONS_SOURCE_FOUND, found.objects, found.objectCount, "object")
    addNamed(tooltip, L.PROFESSIONS_SOURCE_FOUND, found.containers)
    addNamed(tooltip, L.PROFESSIONS_SOURCE_QUEST, found.quests)
    return pinnable
end

-- Ctrl+click on the recipe page's line: the map pin on the nearest vendor of the player's side.
local function pinVendor(item)
    local found = itemSources(item)
    local vendor = found and vendorsToList(found)[1]
    local spot = vendor and vendor.usable and vendor.spot
    if not spot then
        return
    end
    local ok, why = WorldMap.SetWaypoint(spot.uiMapID, spot.x, spot.y, vendor.name)
    if not ok then
        ns.Print(why == "map" and L.PROFESSIONS_SOURCE_NO_PIN_HERE or L.PROFESSIONS_SOURCE_NO_PINS)
    end
end

-- The row's tooltip: Blizzard's when it shows one (the name cut short), else ours with the name.
local function rowEnter(row)
    if not (module.enabled and module.db.unlearnedTips and row and row.Label) then
        return
    end
    local info = Professions.RowRecipe(row)
    local recipe = info and not info.learned and shown[info.recipeID]
    if not recipe then
        return
    end
    -- What to say, worked out before the tooltip is touched, so a recipe with nothing to say gets
    -- no tooltip of ours.
    local item, taught, text = recipe.item, nil, nil
    if item then
        local name = coloredName(item)
        if name then
            taught = format(L.PROFESSIONS_UNLEARNED_TAUGHT, name)
        else
            C_Item.RequestLoadItemDataByID(item) -- there the next time
        end
    else
        text = sourceText(C_TradeSkillUI, info.recipeID)
        if not text and Professions.TrainerSkill(info.name) then
            taught = format(L.PROFESSIONS_UNLEARNED_TAUGHT, L.PROFESSIONS_SOURCE_TRAINER)
        end
    end
    if not (taught or text or itemSources(item)) then
        return
    end
    if not GameTooltip:IsOwned(row.Label) then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:AddLine(info.name, HIGHLIGHT_FONT_COLOR:GetRGB())
    end
    local white = HIGHLIGHT_FONT_COLOR
    if taught then
        GameTooltip:AddLine(taught, white:GetRGB())
    end
    if text then
        GameTooltip:AddLine(text, white.r, white.g, white.b, true)
    end
    if item then
        addItemSources(GameTooltip, item)
    end
    GameTooltip:Show()
end

local ROW_HOOKS = { Init = rowNumber, OnEnter = rowEnter }

-- The recipe page ----------------------------------------------------------------------------------
-- For an unlearned recipe an item teaches, one line under its name (internal.PlaceOnForm, where
-- Skill Bar's bar is for known ones): the item in its quality's color, whether it's in the bags,
-- and its auction price. Hover for the item (and with Where to Get Them, where it's sold),
-- Shift+click to link it, Ctrl+click for the map pin on its nearest vendor. Nothing for a recipe no item
-- teaches: Blizzard's own Unlearned Recipe line under the reagents gives its source.

local FORM_ORDER = 30
local line -- our button on the form, made the first time it's needed
local waiting -- the item whose data was asked for

local function itemName(item)
    local name = coloredName(item)
    if not name then
        waiting = item
        C_Item.RequestLoadItemDataByID(item)
    end
    return name
end

local function lineText(item)
    local name = itemName(item)
    if not name then
        return nil
    end
    if (C_Item.GetItemCount(item) or 0) > 0 then
        name = format(L.PROFESSIONS_UNLEARNED_OWNED, name)
    end
    -- The line without its price too, for a row too narrow for both: the name matters more, and
    -- the item's tooltip has the price.
    local short = format(L.PROFESSIONS_UNLEARNED_TAUGHT, name)
    local copper = ns.Prices.Available() and ns.Prices.Auction(item)
    if copper then
        return format(L.PROFESSIONS_UNLEARNED_TAUGHT, format(L.PROFESSIONS_UNLEARNED_PRICED, name,
            ns.Money(copper))), short
    end
    return short, nil
end

local function insertLink(link)
    local util = _G.ChatFrameUtil
    local insert = util and util.InsertLink or _G.ChatEdit_InsertLink
    if link and insert then
        insert(link)
    end
end

local function buildLine(form)
    local b = CreateFrame("Button", nil, form)
    local font = _G.GameFontHighlightSmall2 and "GameFontHighlightSmall2" or "GameFontHighlightSmall"
    b.text = internal.StyleText(b:CreateFontString(nil, "OVERLAY", font))
    b.text:SetPoint("LEFT")
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.item)
        -- Where to get it, under the item's own lines, with Ctrl+click's hint for its vendor.
        if module.db.unlearnedTips and addItemSources(GameTooltip, self.item) and WorldMap.CanWaypoint() then
            GameTooltip:AddLine(L.MAPPINS_HINT_WAYPOINT, GREEN_FONT_COLOR:GetRGB())
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end)
    b:SetScript("OnClick", function(self)
        if IsModifiedClick and IsModifiedClick("CHATLINK") then
            local _, link = C_Item.GetItemInfo(self.item)
            insertLink(link)
        elseif IsControlKeyDown() and module.db.unlearnedTips then
            pinVendor(self.item)
        end
    end)
    return b
end

local function hideLine(form)
    if line and line:IsShown() then
        line:Hide()
        internal.PlaceOnForm(form, FORM_ORDER, nil)
    end
end

-- The room the row leaves the line, which it takes up to its text's whole width. Too narrow for
-- the whole line, it drops the price before the name is cut short.
local function fitLine(room)
    local full, text = line.full, line.long
    if room and room < full and line.short then
        full, text = line.shortWidth, line.short
    end
    local width = room and room < full and room or full
    line.text:SetText(text)
    line.text:SetWidth(width)
    line:SetSize(width, line.text:GetStringHeight())
end

-- After the form shows a recipe (its Init), or with the recipe it shows now.
local function drawLine(form, info)
    waiting = nil
    local icon, name = form and form.OutputIcon, form and form.OutputText
    local entry = module.enabled and info and not info.learned and internal.recipes
        and internal.recipes[info.skillLineAbilityID]
    local item = entry and entry[5]
    local text, short
    if item and icon and name and icon:IsShown() and name:IsShown() then
        text, short = lineText(item)
    end
    if not text then
        hideLine(form)
        return
    end
    line = line or buildLine(form)
    line.item = item
    line.long, line.short = text, short
    line.text:SetWidth(0)
    if short then
        line.text:SetText(short)
        line.shortWidth = line.text:GetStringWidth()
    end
    line.text:SetText(text)
    line.full = line.text:GetStringWidth()
    line:Show()
    fitLine(nil)
    internal.PlaceOnForm(form, FORM_ORDER, line, fitLine)
end

local function redrawLine()
    local form = Professions.RecipeForm()
    if form and module.enabled then
        drawLine(form, form.currentRecipeInfo)
    end
end
-- The line's width, and whether its price fits, follow the text's width.
internal.OnTextStyle(module, redrawLine)

ns.Prices.OnChanged(function()
    if module.enabled and line and line:IsShown() then
        redrawLine()
    end
end)

-- The Filter menu ------------------------------------------------------------------------------------
-- Show Unlearned at the top, where the modern game has it, then a submenu of our filters for them
-- laid out like its Sources submenu: Check All, Uncheck All, then checkboxes. Only on the crafting
-- page's own list; the crafting orders page's filter menu has the same tag.

local TAG = "MENU_PROFESSIONS_FILTER" -- Professions.SetupFilterMenu, Camelot/Blizzard_Professions.lua

local function isOn(key)
    return function()
        return module.db[key] and true or false
    end
end

-- Through Core, as the Modules page sets options: OnOptionChanged redraws the list.
local function toggle(key)
    return function()
        ns.SetOption(module.name, key, not module.db[key])
    end
end

local function setAll(on)
    for _, option in pairs(SOURCE_OPTIONS) do
        ns.SetOption(module.name, option.key, on)
    end
    for _, option in ipairs(WHEN_OPTIONS) do
        ns.SetOption(module.name, option.key, on)
    end
    return MenuResponse and MenuResponse.Refresh
end

local function addEntries(owner, root)
    local page = module.enabled and craftingPage()
    if not (page and page.RecipeList and owner == page.RecipeList.FilterDropdown and ownList()) then
        return
    end
    -- The two checkboxes the modern game's menu has: learned only, unlearned only, or both.
    root:Insert(MenuUtil.CreateCheckbox(LEARNED_LABEL, isOn("unlearnedLearned"), toggle("unlearnedLearned")), 1)
    root:Insert(MenuUtil.CreateCheckbox(SHOW_LABEL, isOn("unlearnedShow"), toggle("unlearnedShow")), 2)
    -- In the menu before anything goes in it: a description outside a menu can't take entries
    -- (BaseMenuDescriptionMixin:Insert needs the menu's shared properties).
    local menu = MenuUtil.CreateButton(MENU_LABEL)
    root:Insert(menu, 3)
    menu:SetEnabled(isOn("unlearnedShow"))
    menu:CreateButton(_G.CHECK_ALL or L.PROFESSIONS_UNLEARNED_CHECK_ALL, function()
        return setAll(true)
    end)
    menu:CreateButton(_G.UNCHECK_ALL or L.PROFESSIONS_UNLEARNED_UNCHECK_ALL, function()
        return setAll(false)
    end)
    menu:CreateTitle(SOURCES_LABEL)
    for _, kind in ipairs(Professions.RECIPE_SOURCES) do
        local option = SOURCE_OPTIONS[kind.key]
        if option then
            menu:CreateCheckbox(option.name, isOn(option.key), toggle(option.key))
        end
    end
    menu:CreateTitle(L.PROFESSIONS_UNLEARNED_WHEN)
    for _, option in ipairs(WHEN_OPTIONS) do
        menu:CreateCheckbox(option.name, isOn(option.key), toggle(option.key))
    end
    menu:CreateDivider()
    menu:CreateCheckbox(L.PROFESSIONS_UNLEARNED_BAGS, isOn("unlearnedBags"), toggle("unlearnedBags"))
end

-- Added once at load: Blizzard's menus can't take an addition back, so the entries check whether
-- the part is on each time the menu opens. Probe: Menu.ModifyMenu and MenuUtil are Mainline's.
if Menu and Menu.ModifyMenu and MenuUtil and MenuUtil.CreateCheckbox then
    Menu.ModifyMenu(TAG, addEntries)
end

-- Trainers -----------------------------------------------------------------------------------------
-- The skill a trainer asks for each recipe it teaches, which the tables lack: read from a
-- profession trainer's window whenever it's open and remembered for the account
-- (Professions.LearnTrainerSkill), by the recipe's name, which is all a service gives. A service
-- without a skill (a profession's next rank) teaches nothing here. Probe: the calls are Mainline's
-- Blizzard_TrainerUI's; Unverified on Forever.

local function readTrainer()
    local count, info, need = _G.GetNumTrainerServices, _G.GetTrainerServiceInfo, _G.GetTrainerServiceSkillReq
    if not (count and info and need) or (_G.IsTradeskillTrainer and not _G.IsTradeskillTrainer()) then
        return
    end
    local changed = false
    for index = 1, count() or 0 do
        local name = info(index)
        local _, skill = need(index)
        if ns.IsText(name) and ns.IsNumber(skill) then
            changed = Professions.LearnTrainerSkill(name, skill) or changed
        end
    end
    if changed and craftingPage() then
        refresh()
    end
end

-- Turning on and off -------------------------------------------------------------------------------

-- The list, the rows' mixin, and the form are in a load-on-demand Blizzard addon: hooked once
-- they're there.
local function hook()
    if not List.Hook() then
        return false
    end
    module:Hook(Professions.RecipeForm(), "Init", drawLine)
    return Professions.HookRecipeRows(module, ROW_HOOKS)
end

local function onOpen()
    forget()
    hook()
end

-- The page's item, once its data has come (or never will: then the line stays hidden).
local function onItemData(_, item, success)
    if item == waiting then
        waiting = nil
        if success then
            redrawLine()
        end
    end
end

function module:OnEnable()
    self:On("ADDON_LOADED", hook)
    self:On("TRADE_SKILL_SHOW", onOpen)
    self:On("TRADE_SKILL_CLOSE", forget)
    self:On("NEW_RECIPE_LEARNED", forget)
    self:On("BAG_UPDATE_DELAYED", redrawLine)
    self:On("ITEM_DATA_LOAD_RESULT", onItemData)
    self:On("TRAINER_SHOW", readTrainer)
    self:On("TRAINER_UPDATE", readTrainer)
    if hook() then
        refresh()
        redrawLine()
    end
end

function module:OnDisable()
    -- The list gets Blizzard's own tree back (or only sorted, while Crafting Costs sorts it).
    refresh()
    shown = {}
    learnColumn:Use(false)
    numbers:HideAll()
    hideLine(Professions.RecipeForm())
    forget()
    sourcesOf = {}
end

function module:OnOptionChanged()
    if craftingPage() then
        refresh()
    end
end

-- Debug: what the game says about where the selected unlearned recipe comes from, to learn whether
-- Blizzard's source data (Mainline's sourceType, GetRecipeSourceText, IsAnyRecipeFromSource) works
-- on Forever. Probe: every call is Mainline's; none is in this client's API docs but sourceType.

local function dumpSources()
    local T = C_TradeSkillUI
    local ids = T and T.GetAllRecipeIDs and T.GetAllRecipeIDs()
    if not (ids and #ids > 0 and T.GetRecipeInfo) then
        ns.Print(L.PROFESSIONS_DUMP_NONE)
        return
    end
    local form = Professions.RecipeForm()
    local selected = form and form.currentRecipeInfo
    selected = selected and selected.recipeID and T.GetRecipeInfo(selected.recipeID)
    local total, typed, texted = 0, 0, 0
    for _, id in ipairs(ids) do
        local info = T.GetRecipeInfo(id)
        if info and not info.learned then
            total = total + 1
            if info.sourceType ~= nil then
                typed = typed + 1
            end
            if sourceText(T, id) then
                texted = texted + 1
            end
            if not (selected and not selected.learned) then
                selected = info
            end
        end
    end
    if selected and not selected.learned then
        ns.Print(format(L.PROFESSIONS_UNLEARNED_DUMP_RECIPE, tostring(selected.name), selected.recipeID,
            tostring(selected.sourceType), tostring(sourceText(T, selected.recipeID))))
    end
    local from = {}
    local count = C_PetJournal and C_PetJournal.GetNumPetSources and C_PetJournal.GetNumPetSources()
    if T.IsAnyRecipeFromSource and type(count) == "number" then
        for i = 1, count do
            local ok, any = pcall(T.IsAnyRecipeFromSource, i)
            if ok and any then
                from[#from + 1] = tostring(i)
            end
        end
    end
    local filter = T.GetSourceTypeFilter and T.GetSourceTypeFilter()
    ns.Print(format(L.PROFESSIONS_UNLEARNED_DUMP_TYPES, #from > 0 and concat(from, ", ") or "-", tostring(filter)))
    ns.Print(format(L.PROFESSIONS_UNLEARNED_DUMP_COUNT, typed, texted, total))
end

-- The module's Outline and Smooth Text, which every part's text takes (internal.StyleText): after
-- every part's options, since this is the part file loaded last.
for _, option in ipairs(ns.Options({
    ns.Fonts.TextOptions(nil, { section = L.SECTION_TEXT, added = "2.0.0" }),
})) do
    professions.options[#professions.options + 1] = option
end

professions.debugActions = professions.debugActions or {}
professions.debugActions[#professions.debugActions + 1] = {
    name = L.PROFESSIONS_UNLEARNED_DUMP, button = L.PROFESSIONS_DUMP_BUTTON,
    description = L.PROFESSIONS_UNLEARNED_DUMP_DESC, debugSection = L.DEBUG_SECTION_DIAGNOSTICS,
    whileOff = true, fn = dumpSources,
}

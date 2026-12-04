-- Professions: what Forever++ adds to the professions window, in one module with a part for each,
-- in its own file: Recipe Colors (the recipe list colored by the chance of a skill-up), Skill-Ups
-- Left (how long each recipe keeps giving skill-ups), Skill Bar (the levels the selected recipe
-- changes color at, from the game's tables in Data.lua), Crafting Costs (what a recipe costs
-- and makes, from auction and merchant prices), and Unlearned Recipes (the recipes not known yet,
-- in Blizzard's own list and Filter menu). Each part has its own checkbox heading its section
-- in Settings, works without the others, and shares only `module.internal` with them.
local _, ns = ...

local type, ipairs, pairs, sort, setmetatable = type, ipairs, pairs, table.sort, setmetatable
local C_TradeSkillUI, C_Item = C_TradeSkillUI, C_Item

local L = ns.L

local module = ns.NewModule("Professions", L.PROFESSIONS_DESC, {
    enabled = true,
    outline = "global", -- every part's text: ns.Fonts.GLOBAL, Text Style's, else each text's own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.title = L.PROFESSIONS_TITLE
-- Crafting Costs' Sort Recipe List Without Categories, once a sort is picked.
module.presets = { developer = { options = { craftingFlat = true } } }
module.group = "character"
module.added = "1.5.0"

-- Up to 1.4.0, Recipe Colors was a module of its own and Crafting Costs (with the merchant prices
-- it learns) was an option of Item Tooltips' Auction Prices. Each now is a part here, on or off as
-- the player saw it: Crafting Costs showed nothing while Item Tooltips or its Auction Prices was
-- off, so it starts off then; and Skill-Ups Left, new in 1.5.0 and Recipe Colors' until then,
-- follows Recipe Colors. The module is on while any part is. Every profile is moved alike (1.4.0
-- had only Default; profiles came in 1.5.0 too, so others are already in the new layout and only
-- the leftovers are cleared).
ns.Migrate(7, function(db)
    for _, root in ipairs(ns.Store.Roots(db)) do
        local settings = type(root.settings) == "table" and root.settings
        local colors = settings and type(settings.RecipeColors) == "table" and settings.RecipeColors
        local tooltips = settings and type(settings.ItemTooltips) == "table" and settings.ItemTooltips
        if colors or (tooltips and (tooltips.crafting ~= nil or tooltips.enabled == false
            or tooltips.auction == false)) then
            local new = type(settings.Professions) == "table" and settings.Professions or {}
            settings.Professions = new
            if colors then
                ns.MoveSettings(colors, new, { recipeColors = "enabled", "highlight", "gray" })
                if colors.enabled == false then
                    new.skillUps = false
                end
            end
            if tooltips then
                local shown = tooltips.enabled ~= false and tooltips.auction ~= false
                if not shown then
                    new.crafting = false
                elseif tooltips.crafting ~= nil then
                    new.crafting = tooltips.crafting
                end
            end
            local any = false
            for _, key in ipairs({ "recipeColors", "skillUps", "crafting" }) do
                any = any or new[key] ~= false
            end
            if not any then
                new.enabled = false
            end
        end
        if settings then
            settings.RecipeColors = nil
            if tooltips then
                tooltips.crafting, tooltips.craftingRows = nil, nil
            end
        end
        -- The Minimap Button's quick toggles kept by module name, in each profile.
        local data = type(root.data) == "table" and root.data
        local minimap = data and type(data.MinimapButton) == "table" and data.MinimapButton
        local picks = minimap and type(minimap.quickToggles) == "table" and minimap.quickToggles
        if picks then
            if picks.RecipeColors ~= nil and picks.Professions == nil then
                picks.Professions = picks.RecipeColors
            end
            picks.RecipeColors = nil
        end
    end
    -- What merchants charge, learned for the account (Default's data holds account data).
    local data = type(db.data) == "table" and db.data
    local tooltips = data and type(data.ItemTooltips) == "table" and data.ItemTooltips
    if tooltips and type(tooltips.vendor) == "table" then
        local new = type(data.Professions) == "table" and data.Professions or {}
        data.Professions = new
        if type(new.vendor) ~= "table" then
            new.vendor = tooltips.vendor
        end
        tooltips.vendor = nil
    end
    -- The version Recipe Colors was last seen in, for its NEW marks.
    local seen = type(db.seenModules) == "table" and db.seenModules
    if seen and seen.RecipeColors ~= nil then
        if seen.Professions == nil then
            seen.Professions = seen.RecipeColors
        end
        seen.RecipeColors = nil
    end
end)

local internal = {}
module.internal = internal

-- Text -----------------------------------------------------------------------------------------
-- Every font string the parts make (the row numbers, Skill Bar's levels, the line under the
-- recipe's name, Crafting Costs' totals, Unlearned Recipes' line) takes the module's one Outline
-- and Smooth Text, listed after every part's options (UnlearnedRecipes.lua, the last part file).

local texts = setmetatable({}, { __mode = "k" }) -- font string -> true

local function styleText(region)
    ns.Fonts.Apply(region, nil, nil, module.db.outline, module.db.smooth)
end

---Styles a font string a part made with the module's Outline and Smooth Text, now and whenever
---they or Text Style change. Returns it.
---@param region table
---@return table region
function internal.StyleText(region)
    texts[region] = true
    styleText(region)
    return region
end

local redraws = {} -- part -> fn(), to lay out again what it measured

---Calls `fn()` after the text look changes while `part` is on, for a part that sizes or places
---something by its text's width.
---@param part table
---@param fn function
function internal.OnTextStyle(part, fn)
    redraws[part] = fn
end

-- Every text styled again, then laid out again by the parts that measure it.
local function restyleTexts()
    for region in pairs(texts) do
        styleText(region)
    end
    for part, fn in pairs(redraws) do
        if part.enabled then
            fn()
        end
    end
end
ns.Fonts.Follow(module, restyleTexts)

function module:OnOptionChanged(key)
    if key == "outline" or key == "smooth" then
        restyleTexts()
    end
end

-- Guild, NPC, and runeforging lists have no skill-ups, so neither colors nor counts. Probe: each
-- call is Mainline's.
function internal.ListHasSkillUps()
    local T = C_TradeSkillUI
    if not T then
        return false
    end
    if T.IsTradeSkillGuild and T.IsTradeSkillGuild() then
        return false
    end
    if T.IsNPCCrafting and T.IsNPCCrafting() then
        return false
    end
    if T.IsRuneforging and T.IsRuneforging() then
        return false
    end
    return true
end

-- The skill a recipe's colors are measured against: the profession's level as its window shows
-- it (ns.Professions.Progress), by the recipe's skill line or its parent's, whichever the player
-- has. Probe: GetTradeSkillLineForRecipe is Mainline's; which of the two lines Forever's recipes
-- give is Unverified, so both are tried.
function internal.SkillOf(recipeID)
    local T = C_TradeSkillUI
    if not (T and T.GetTradeSkillLineForRecipe and recipeID) then
        return nil
    end
    local line, _, parent = T.GetTradeSkillLineForRecipe(recipeID)
    local progress = ns.Professions.Progress
    return (parent and progress(parent)) or (line and progress(line)) or nil
end

-- Blizzard's own difficulty colors (FrameXML's), by Enum.TradeskillRelativeDifficulty, or false
-- without them. Probe: the enum and the constants are Mainline's.
local difficultyColors
function internal.DifficultyColors()
    if difficultyColors == nil then
        difficultyColors = false
        local E = Enum and Enum.TradeskillRelativeDifficulty
        if E and DIFFICULT_DIFFICULTY_COLOR and FAIR_DIFFICULTY_COLOR and EASY_DIFFICULTY_COLOR then
            difficultyColors = {
                [E.Optimal] = DIFFICULT_DIFFICULTY_COLOR,
                [E.Medium] = FAIR_DIFFICULTY_COLOR,
                [E.Easy] = EASY_DIFFICULTY_COLOR,
                [E.Trivial] = TRIVIAL_DIFFICULTY_COLOR or GRAY_FONT_COLOR,
            }
        end
    end
    return difficultyColors
end

-- The row under the selected recipe's name on Blizzard's recipe form, where Skill Bar's bar and
-- Skill-Ups Left's line sit side by side, in `order` from the left, whichever of them shows. The
-- form (Blizzard_ProfessionsRecipeSchematicForm, Gethe forever branch) puts the name beside the
-- output icon, 17 pixels above its middle, and the tools it needs ("Requires: Anvil") under the
-- name; this row is 17 below the icon's middle, so it sits under both without moving anything of
-- Blizzard's.
local ROW_X, ROW_Y, ROW_GAP = 14, -17, 10
local ROW_RIGHT = 16 -- kept clear at the form's right edge
local onRow = {} -- order -> our region on the form, while it shows
local fitRow = {} -- order -> fn(width): that region takes the room the others leave

-- The room the row has, from where it starts to the form's right edge, or nil before the form
-- has been laid out.
local function rowWidth(form, icon)
    local right, left = form.GetRight and form:GetRight(), icon.GetRight and icon:GetRight()
    if right and left then
        return right - left - ROW_X - ROW_RIGHT
    end
end

---Puts `region` on the row (nil takes it off). With `fit`, the region is the one that gives way:
---`fit(width)` is called with the room the row's other regions leave it, to size itself.
function internal.PlaceOnForm(form, order, region, fit)
    onRow[order] = region
    fitRow[order] = region and fit or nil
    local icon = form and form.OutputIcon
    if not icon then
        return
    end
    local orders = {}
    for key in pairs(onRow) do
        orders[#orders + 1] = key
    end
    sort(orders)
    local room = rowWidth(form, icon)
    if room then
        for _, key in ipairs(orders) do
            if not fitRow[key] then
                room = room - onRow[key]:GetWidth() - ROW_GAP
            end
        end
        for _, key in ipairs(orders) do
            if fitRow[key] then
                fitRow[key](room)
            end
        end
    end
    local previous
    for _, key in ipairs(orders) do
        local item = onRow[key]
        item:ClearAllPoints()
        if previous then
            item:SetPoint("LEFT", previous, "RIGHT", ROW_GAP, 0)
        else
            item:SetPoint("LEFT", icon, "RIGHT", ROW_X, ROW_Y)
        end
        previous = item
    end
end

-- The preview --------------------------------------------------------------------------------------
-- A recipe list of Alchemy on Lib/PreviewWindow.lua's window stage, which every part with rows
-- paints with its own row code, each on as it is: five known recipes across the difficulty colors
-- and one not learned yet, which only Unlearned Recipes adds. Each is named by the item it makes,
-- as the game names it. What the parts would ask the game is made up beside it: `skill`, the
-- character's Alchemy (85 of 150), `profit` and `cost` a craft's, as Crafting Costs sums them, and
-- `learn` the skill it takes to learn. Classic items every client has (build 1.60.1, wago.tools).

local Item = ns.GameData.Item
local ALCHEMY = 171 -- the skill line
local SKILL, SKILL_MAX = 85, 150
local D = ns.Professions.DIFFICULTY
local SAMPLE = {
    { item = Item(2459, "Swiftness Potion"), difficulty = D.OPTIMAL, gray = 135, profit = 4200, cost = 1800, count = 2 },
    { item = Item(858, "Lesser Healing Potion"), difficulty = D.MEDIUM, gray = 115, profit = 950, cost = 600,
        count = 5, selected = true },
    { item = Item(5997, "Elixir of Minor Defense"), difficulty = D.EASY, gray = 95, profit = -150, cost = 450 },
    { item = Item(2455, "Minor Mana Potion"), difficulty = D.TRIVIAL, gray = 65, profit = 300, cost = 120, count = 3 },
    { item = Item(118, "Minor Healing Potion"), difficulty = D.TRIVIAL, gray = 55, profit = 80, cost = 40 },
    { item = Item(929, "Healing Potion"), unlearned = true, learn = 110 },
}

-- The rows' specs, for the window stage: each a recipe info as the game gives one, with the
-- made-up numbers beside it.
local function sampleRows()
    local rows = {}
    for index, sample in ipairs(SAMPLE) do
        local name = C_Item.GetItemNameByID(sample.item)
        if not name and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(sample.item)
        end
        rows[index] = {
            info = {
                recipeID = -index, name = name or "", learned = not sample.unlearned,
                relativeDifficulty = sample.difficulty, maxTrivialLevel = sample.gray or 0,
                canSkillUp = sample.difficulty ~= nil and sample.difficulty ~= D.TRIVIAL,
            },
            count = sample.count, selected = sample.selected, added = sample.unlearned,
            skill = SKILL, max = SKILL_MAX, profit = sample.profit, cost = sample.cost, learn = sample.learn,
        }
    end
    return rows
end

---A part's preview on the sample recipe list: `paint(stage, on)` draws on `stage.rows` (see
---Lib/PreviewWindow.lua), each row's `spec` holding the made-up numbers above.
---@param paint fun(stage: table, on: boolean)
---@return table preview
function internal.Preview(paint)
    return {
        stage = "window", kind = "recipe", rows = sampleRows, paint = paint,
        title = function()
            return ns.Professions.LineName(ALCHEMY)
        end,
    }
end

-- What Professions offers outside itself while it's on (ns.Providers), for the public API: a
-- recipe's skill levels from the client's tables (Data.lua, loaded after this file, so read
-- when asked).
local provider = {
    ---@param abilityID number a recipe's skillLineAbilityID
    ---@return table? levels `{ yellow, green, gray }`
    ---@return number? skillLine the profession's skill line
    Levels = function(abilityID)
        local entry = type(abilityID) == "number" and internal.recipes and internal.recipes[abilityID]
        if not entry then
            return nil
        end
        return ns.Professions.RecipeLevels(entry[1], entry[2]), entry[3]
    end,
}

function module:OnEnable()
    ns.Providers.Set("recipeLevels", provider)
    -- Text made before it was turned off takes what was set while it was.
    for region in pairs(texts) do
        styleText(region)
    end
end

function module:OnDisable()
    ns.Providers.Set("recipeLevels", nil)
end

-- Crafting Costs prices what it can from auction prices, which only Item Tooltips' Auction Prices
-- (or Auctionator through it) gives. Without them it counts merchant prices alone. A list, since
-- parts add their own.
module.notice = {
    {
        text = L.PROFESSIONS_NO_PRICES,
        description = L.PROFESSIONS_NO_PRICES_DESC,
        goTo = { module = "AuctionHouse", key = "auctionPrices" },
        part = "crafting", -- under Crafting Costs' band
        shown = function()
            return ns.PartOn(module, "crafting") and not ns.Prices.Available()
        end,
    },
}

-- ItemTooltip: the sell price line a module redraws, through a stand-in of Blizzard's tooltip data
-- processor (Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua): every line type's pre calls
-- run before one type's, and the first that returns true leaves the line out and stops the rest.
local T = ...
local ns, eq = T.ns, T.eq

local ALL, ITEM, TEXT, SELL = "ALL", 0, 0, 11

local pre, post, tooltipPre, tooltipPost = {}, {}, {}, {}
local function add(tbl)
    return function(kind, fn)
        tbl[kind] = tbl[kind] or {}
        table.insert(tbl[kind], fn)
    end
end
local function run(tbl, kind, terminate, ...)
    for _, key in ipairs({ ALL, kind }) do
        for _, fn in ipairs(tbl[key] or {}) do
            if fn(...) and terminate then
                return true
            end
        end
    end
end

Enum = { TooltipDataType = { Item = ITEM }, TooltipDataLineType = { SellPrice = SELL } }
TooltipDataProcessor = {
    AllTypes = ALL,
    AddLinePreCall = add(pre), AddLinePostCall = add(post),
    AddTooltipPreCall = add(tooltipPre), AddTooltipPostCall = add(tooltipPost),
}
ns.IsReadable = function()
    return true
end
T.load("Lib/ItemTooltip")

-- A tooltip that keeps the text of each line, and Blizzard's way of building it from data. Its
-- sell price line is the money line TooltipDataRules.SellPrice adds after the line.
local function build(data)
    local tip = { lines = {} }
    function tip:AddLine(text)
        self.lines[#self.lines + 1] = text
    end
    function tip:NumLines()
        return #self.lines
    end
    run(tooltipPre, data.type, true, tip, data)
    for _, line in ipairs(data.lines) do
        if not run(pre, line.type, true, tip, line) then
            tip:AddLine(line.leftText)
            if line.type == SELL then
                tip:AddLine("Blizzard")
            end
            run(post, line.type, false, tip, line)
        end
    end
    run(tooltipPost, data.type, false, tip, data)
    return tip
end

local function count(tip, text)
    local n = 0
    for _, line in ipairs(tip.lines) do
        if line == text then
            n = n + 1
        end
    end
    return n
end

ns.ItemTooltip.ReplaceSellPrice(function(tooltip)
    tooltip:AddLine("Ours")
    return true
end)

local function item(withSell)
    local lines = { { type = TEXT, leftText = "Linen Cloth" } }
    if withSell then
        lines[2] = { type = SELL, leftText = "", price = 10 }
    end
    return { type = ITEM, id = 2589, lines = lines }
end

local tip = build(item(true))
eq(count(tip, "Ours"), 1, "itemtooltip: ours in place of the sell price line")
eq(count(tip, "Blizzard"), 0, "itemtooltip: blizzard's sell price left out")

tip = build(item(false))
eq(count(tip, "Ours"), 1, "itemtooltip: ours where the data has no sell price line (quest rewards)")

-- Another addon's pre call for every line type takes the sell price line and draws its own: ours
-- never sees the line, and mustn't add a second sell price beside theirs.
TooltipDataProcessor.AddLinePreCall(ALL, function(tooltip, line)
    if line.type == SELL then
        tooltip:AddLine("Theirs")
        return true
    end
end)
tip = build(item(true))
eq(count(tip, "Theirs"), 1, "itemtooltip: another addon's sell price drawn")
eq(count(tip, "Ours"), 0, "itemtooltip: no second sell price beside another addon's")

tip = build(item(false))
eq(count(tip, "Ours"), 1, "itemtooltip: ours still where the data has no sell price line")

-- The style every price line shares: Item Tooltips', read each time, and the defaults without it
-- or for a value it doesn't have yet.
local ItemTooltip = ns.ItemTooltip
T.same({ ItemTooltip.Style() }, { "stack", "right" }, "itemtooltip: no source is the defaults")
local style = {}
ItemTooltip.SetStyle(function()
    return style.mode, style.align
end)
T.same({ ItemTooltip.Style() }, { "stack", "right" }, "itemtooltip: a source with nothing yet is the defaults")
style.mode, style.align = "one", "inline"
T.same({ ItemTooltip.Style() }, { "one", "inline" }, "itemtooltip: Item Tooltips' own, as they are now")

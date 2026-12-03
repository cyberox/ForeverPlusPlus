-- Snapshot: the addon's modules, parts, options, defaults, and kept data are what
-- tests/data/Snapshot.txt records. A rename, a changed default, a dropped option, or a choice taken
-- out of a dropdown fails here until it's recorded on purpose (`lua tests/snapshot.lua --update`),
-- so none of them happens by accident while modules are merged.
local T = ...
local eq = T.eq

local Snapshot = assert(loadfile("tests/lib/snapshot.lua"))()

local ns, _, broken = T.Whole()
eq(table.concat(broken, "\n  "), "", "snapshot: every file loads")

local recorded = Snapshot.Recorded(T.Read)
eq(#recorded > 1000, true, "snapshot: the record is there")

local gone, new = Snapshot.Diff(recorded, Snapshot.Lines(ns))
local SHOWN = 12
local function few(lines)
    local out = {}
    for i = 1, math.min(#lines, SHOWN) do
        out[i] = lines[i]
    end
    if #lines > SHOWN then
        out[#out + 1] = ("and %d more (lua tests/snapshot.lua lists them)"):format(#lines - SHOWN)
    end
    return table.concat(out, "\n    ")
end
eq(few(gone), "", "snapshot: nothing recorded is gone or changed")
eq(few(new), "", "snapshot: nothing is new and unrecorded")

-- The record of every module, part, option, default, and kept data (tests/data/Snapshot.txt), which
-- the `snapshot` spec holds the addon to. From the repo root:
--
--   lua tests/snapshot.lua            what differs from the record
--   lua tests/snapshot.lua --update   record the addon as it is now
--
-- Run --update only for a change that was meant, in the commit that makes it, and read the diff of
-- Snapshot.txt before committing: each line there is something a player has saved or can see.
local Env = assert(loadfile("tests/lib/env.lua"))()
local Snapshot = assert(loadfile("tests/lib/snapshot.lua"))()

local T = Env.New()
local ns, _, broken = T.Whole()
assert(#broken == 0, "files didn't load:\n  " .. table.concat(broken, "\n  "))
local now = Snapshot.Lines(ns)

if arg and arg[1] == "--update" then
    local file = assert(io.open(Snapshot.PATH, "wb"))
    file:write("# Every module, part, option, default, and kept data. Written by `lua tests/snapshot.lua --update`;\n")
    file:write("# never edited by hand. tests/lib/snapshot.lua says what a line holds.\n")
    file:write(table.concat(now, "\n"), "\n")
    file:close()
    print(("recorded %d lines in %s"):format(#now, Snapshot.PATH))
    return
end

local gone, new = Snapshot.Diff(Snapshot.Recorded(Env.Read), now)
for _, line in ipairs(gone) do
    print("- " .. line)
end
for _, line in ipairs(new) do
    print("+ " .. line)
end
print(("%d gone, %d new"):format(#gone, #new))
os.exit((#gone == 0 and #new == 0) and 0 or 1)

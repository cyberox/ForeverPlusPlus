-- Mail's rules: what a mail lets be taken or returned (C.O.D., GM, empty, auction house, returned
-- mail), the order and pacing of a run of selected mails, which mail an index still is, the names
-- the To: menu offers, and which takes reached the bags. The module's own Rules.lua is loaded onto
-- a stand-in Mail module, so these are its real rules; nothing here needs the mailbox.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

local internal = {}
ns.modules = { Mail = { internal = internal } }
T.load("Lib/Characters", ns)
T.load("Modules/Items/Mail/Rules", ns)

-- A mail as Mail.lua's Header reads one: a player's, with money and two items, unless changed.
local function mail(fields)
    local m = {
        sender = "Thorin", subject = "Ore", stationery = 1, money = 0, cod = 0, days = 29.5,
        isGM = false, wasReturned = false, canReply = true, canDelete = false,
        attachments = { { slot = 1, itemID = 2770, count = 20 }, { slot = 3, itemID = 2771, count = 5 } },
    }
    for key, value in pairs(fields or {}) do
        m[key] = value
    end
    return m
end

-- Taking ---------------------------------------------------------------------------------------------

eq(internal.CanTake(mail()), true, "take: a player's mail with items")
eq(select(2, internal.CanTake(mail({ cod = 500 }))), "cod", "take: never a C.O.D. mail")
eq(select(2, internal.CanTake(mail({ isGM = true }))), "gm", "take: never a GM's mail")
eq(select(2, internal.CanTake(mail({ attachments = {} }))), "empty", "take: nothing from an empty mail")
eq(internal.CanTake(mail({ attachments = {}, money = 100 })), true, "take: money alone")
-- An auction house's sale: money, no items, no one to answer.
local sale = mail({ sender = "Stormwind Auction House", money = 12345, attachments = {}, canReply = false,
    canDelete = true })
eq(internal.CanTake(sale), true, "take: an auction house sale's money")
-- An auction won or expired: an item, no one to answer.
local won = mail({ sender = "Stormwind Auction House", attachments = { { slot = 1, itemID = 2589, count = 20 } },
    canReply = false, canDelete = true })
eq(internal.CanTake(won), true, "take: an auction house item")

local kind, slot = internal.NextTake(mail({ money = 100 }), 10)
eq(kind, "money", "next take: money first")
kind, slot = internal.NextTake(mail(), 10)
same({ kind, slot }, { "item", 3 }, "next take: the last item first")
kind, slot = internal.NextTake(mail(), 10, { [2771] = true })
same({ kind, slot }, { "item", 1 }, "next take: an item the game refused is left")
kind, slot = internal.NextTake(mail(), 10, { [2771] = true, [2770] = true })
same({ kind, slot }, { nil, "done" }, "next take: every item refused is done")
kind, slot = internal.NextTake(mail(), 0)
same({ kind, slot }, { nil, "full" }, "next take: full bags stop it")
kind, slot = internal.NextTake(mail({ money = 100 }), 0)
eq(kind, "money", "next take: money needs no bag room")
kind, slot = internal.NextTake(mail({ cod = 100 }), 10)
same({ kind, slot }, { nil, "cod" }, "next take: a C.O.D. mail is skipped")
kind, slot = internal.NextTake(mail({ isGM = true, money = 5 }), 10)
same({ kind, slot }, { nil, "gm" }, "next take: a GM's mail is skipped")
kind, slot = internal.NextTake(mail({ attachments = {} }), 10)
same({ kind, slot }, { nil, "done" }, "next take: an emptied mail is done")
same({ internal.NextTake(won, 1) }, { "item", 1 }, "next take: an auction house item")

-- Returning -------------------------------------------------------------------------------------------

eq(internal.CanReturn(mail()), true, "return: a player's mail")
eq(internal.CanReturn(mail({ cod = 100 })), true, "return: a C.O.D. mail can go back")
eq(select(2, internal.CanReturn(mail({ isGM = true }))), "gm", "return: never a GM's")
eq(select(2, internal.CanReturn(mail({ wasReturned = true }))), "returned", "return: not one already returned")
eq(select(2, internal.CanReturn(sale)), "noreply", "return: not an auction house's")
eq(select(2, internal.CanReturn(mail({ canDelete = true }))), "delete", "return: not one the game deletes")

-- A run ------------------------------------------------------------------------------------------------

same(internal.Plan({ [2] = true, [5] = true, [9] = true, [3] = false }, 6), { 5, 2 },
    "plan: last first, only checked indexes the inbox has")
same(internal.Range(4, 2), { 4, 3, 2 }, "range: down")
same(internal.Range(2, 4), { 2, 3, 4 }, "range: up")

eq(internal.Signature(mail({ money = 5 })) == internal.Signature(mail({ attachments = {} })), true,
    "signature: money and items taken don't change it")
eq(internal.Signature(mail()) == internal.Signature(mail({ sender = "Balin" })), false,
    "signature: another sender is another mail")

-- An inbox of made-up mails, index -> mail, for Resume to look at.
local function inbox(list)
    return function(index)
        local m = list[index]
        if m then
            return internal.Signature(m), m.days
        end
    end
end
local a, b, c = mail({ sender = "A" }), mail({ sender = "B" }), mail({ sender = "C" })
local function job(index, m)
    return { index = index, sig = internal.Signature(m), days = m.days }
end

local run = { jobs = { job(3, c), job(1, a) }, count = 3, started = 0 }
local found, why = internal.Resume(run, 3, inbox({ a, b, c }), 1)
eq(found and found.index, 3, "resume: the first job")
run.acted = true
found = internal.Resume(run, 3, inbox({ a, b, c }), 2)
eq(found and found.index, 3, "resume: a take that left the mail keeps at it")
run.acted = true
found = internal.Resume(run, 2, inbox({ a, b }), 3)
eq(found and found.index, 1, "resume: the mail emptied and deleted is done")
run.acted = true
found, why = internal.Resume(run, 1, inbox({ b }), 4)
same({ found, why }, { nil, "done" }, "resume: the last one done ends the run")

-- Emptied and deleted, and the server's next mail moved in at the end: the same size.
run = { jobs = { job(2, b), job(1, a) }, count = 3, started = 0 }
run.acted = true
found = internal.Resume(run, 3, inbox({ a, c, mail({ sender = "D" }) }), 1)
eq(found and found.index, 1, "resume: a mail deleted and one more fetched")

-- New mail at the top moves every index: stop.
run = { jobs = { job(2, b), job(1, a) }, count = 3, started = 0 }
found, why = internal.Resume(run, 4, inbox({ mail({ sender = "N" }), a, b, c }), 1)
same({ found, why }, { nil, "changed" }, "resume: new mail at the top stops the run")
-- A mail just like it, a day younger, in its place: stop, never open the other.
run = { jobs = { job(2, b) }, count = 3, started = 0 }
found, why = internal.Resume(run, 3, inbox({ a, mail({ sender = "B", days = 28.5 }), c }), 1)
same({ found, why }, { nil, "changed" }, "resume: a look-alike sent at another time is another mail")
-- Its days counted down by the time the run took: the same mail.
run = { jobs = { job(2, b) }, count = 3, started = 0 }
found = internal.Resume(run, 3, inbox({ a, mail({ sender = "B", days = 29.5 - 30 / 86400 }), c }), 30)
eq(found and found.index, 2, "resume: days left counting down is the same mail")

-- Pacing: one call at a time.
eq(internal.Ready({}, 0, false), "go", "ready: nothing out yet")
eq(internal.Ready({}, 0, true), "wait", "ready: the game's own call pending")
eq(internal.Ready({ actedAt = 10 }, 10.2, true), "wait", "ready: ours still pending")
eq(internal.Ready({ actedAt = 10 }, 10.2, false), "wait", "ready: answered, but the inbox hasn't shown it")
eq(internal.Ready({ actedAt = 10, updated = true }, 10.2, false), "go", "ready: answered and shown")
eq(internal.Ready({ actedAt = 10 }, 10 + internal.SETTLE, false), "go", "ready: answered, and long enough")
eq(internal.Ready({ actedAt = 10 }, 10 + internal.TIMEOUT, true), "timeout", "ready: no answer gives up")

-- Recipients ------------------------------------------------------------------------------------------

local FullName = ns.Characters.FullName
eq(FullName("Thorin", "Oakenshield", "-"), "Thorin-Oakenshield", "name: with a surname")
eq(FullName("Thorin", nil, "-"), "Thorin", "name: surname not known")
eq(FullName("Thorin", "", " "), "Thorin", "name: an empty surname")
same(internal.Remember({ "Balin", "thorin", "Dwalin" }, "Thorin", 3), { "Thorin", "Balin", "Dwalin" },
    "remember: newest first, once, whatever its case")
same(internal.Remember({ "B", "C", "D" }, "A", 3), { "A", "B", "C" }, "remember: the oldest falls off")
same(internal.Remember(nil, "A"), { "A" }, "remember: the first")

local own = internal.OwnCharacters({
    { name = "Zed", surname = "Stone", realm = "PvE" },
    { name = "Me", realm = "PvE", current = true },
    { name = "Alt", realm = "PvP" },
    { name = "bob", realm = "PvE" },
    { name = "Xh", surname = "Ash", realm = "" }, -- a realm Forever didn't give
}, "PvE", "-")
same({ own[1].name, own[2].name, own[3].name, #own }, { "bob", "Xh-Ash", "Zed-Stone", 3 },
    "own characters: this realm's others and those of no known realm, with surnames, by name")
same(internal.Names({ "Kili", "fili", "Kili", "Me" }, { me = true }), { "fili", "Kili" },
    "names: sorted, each once, without those skipped")

-- Bank Alt ---------------------------------------------------------------------------------------------

-- Prices.BagItems' entries, most worth first: Linen Cloth in two stacks, Wool Cloth in three (kept
-- out), Copper Bar in one.
local worthy = {
    { itemID = 2589, stacks = { { bag = 0, slot = 1, count = 20 }, { bag = 0, slot = 4, count = 7 } } },
    { itemID = 2592, stacks = { { bag = 1, slot = 1, count = 20 }, { bag = 1, slot = 2, count = 20 },
        { bag = 1, slot = 3, count = 3 } } },
    { itemID = 2840, stacks = { { bag = 2, slot = 1, count = 12 } } },
}
local batches = internal.Batches(worthy, { [2592] = true }, 2)
same({ #batches, #batches[1], #batches[2] }, { 2, 2, 1 }, "batches: a mail of `perMail` stacks at a time")
same({ batches[1][1].itemID, batches[1][2].slot, batches[2][1].itemID, batches[2][1].count }, { 2589, 4, 2840, 12 },
    "batches: every stack in order, the kept ones left out")
batches = internal.Batches(worthy, nil, 12)
same({ #batches, #batches[1], batches[1][3].itemID }, { 1, 6, 2592 }, "batches: up to 12 stacks a mail")
local many = { { itemID = 1, stacks = {} } }
for slot = 1, 25 do
    many[1].stacks[slot] = { bag = 0, slot = slot, count = 1 }
end
batches = internal.Batches(many, nil, 12)
same({ #batches, #batches[1], #batches[2], #batches[3] }, { 3, 12, 12, 1 }, "batches: 25 stacks are three mails")
eq(#internal.Batches({}, nil, 12), 0, "batches: none for nothing")

eq(internal.IsSelf("me", "Me"), true, "self: the first name, any case")
eq(internal.IsSelf("Me-Stone", "Me", "Stone", "-"), true, "self: the full name")
eq(internal.IsSelf("Mel", "Me", "Stone", "-"), false, "self: not another name")
eq(internal.IsSelf(nil, "Me"), false, "self: not no name")

eq(internal.RealmKey("PvE"), "PvE", "realm key: the realm")
eq(internal.RealmKey(""), "?", "realm key: ? for one the game didn't say")
eq(internal.RealmKey(nil), "?", "realm key: ? for none")

local characters = {
    { key = "A", name = "Bank", surname = "Vault", realm = "PvE" },
    { key = "B", name = "Me", realm = "PvE", current = true },
    { key = "C", name = "Far", realm = "PvP" },
}
local alt, character = internal.BankAlt({ PvE = "A" }, characters, "PvE", "-")
same({ alt, character and character.key }, { "Bank-Vault", "A" }, "bank alt: the pick for this realm, by full name")
same({ internal.BankAlt({ ["?"] = "A" }, characters, "PvE", "-") }, { "Bank-Vault", characters[1] },
    "bank alt: a pick made where the realm wasn't known counts")
same({ internal.BankAlt({ ["?"] = "A" }, characters, nil, "-") }, { "Bank-Vault", characters[1] },
    "bank alt: and while it isn't")
same({ internal.BankAlt({ PvE = "B" }, characters, "PvE", "-") }, { nil, "self" }, "bank alt: never the character playing")
same({ internal.BankAlt({ ["?"] = "C" }, characters, "PvE", "-") }, { nil, "realm" }, "bank alt: never another realm's")
same({ internal.BankAlt({ PvE = "Z" }, characters, "PvE", "-") }, { nil, "none" }, "bank alt: none once forgotten")
same({ internal.BankAlt({}, characters, "PvE", "-") }, { nil, "none" }, "bank alt: none picked")
same({ internal.BankAlt(nil, characters, "PvE", "-") }, { nil, "none" }, "bank alt: none saved")

-- What a visit took -------------------------------------------------------------------------------------

local pending, have = {}, { [2589] = 3 }
local function countOf(id)
    return have[id] or 0
end
internal.Expect(pending, 2589, 20, 3, "[Linen Cloth]")
internal.Expect(pending, 2589, 10, 3, "[Linen Cloth]")
eq(pending[2].expected, 33, "expect: a second take of an item waits on the first")
eq(#internal.Arrived(pending, countOf), 0, "arrived: nothing yet")
have[2589] = 23
local got = internal.Arrived(pending, countOf)
same({ #got, got[1].count, #pending }, { 1, 20, 1 }, "arrived: the first take")
have[2589] = 33
got = internal.Arrived(pending, countOf)
same({ #got, #pending }, { 1, 0 }, "arrived: the second take")

pending = {}
internal.Expect(pending, 2840, 5, 0)
internal.Expect(pending, 2840, 5, 0)
internal.Failed(pending, 2840)
same({ #pending, pending[1].expected }, { 1, 5 }, "failed: a refused take is dropped, the next waits less")

local items = {}
internal.Tally(items, { { itemID = 1, count = 2, link = "x" }, { itemID = 2, count = 1 } })
internal.Tally(items, { { itemID = 1, count = 3 } })
same({ #items, items[1].count, items[1].link, items[2].count }, { 2, 5, "x", 1 },
    "tally: one entry per item, in the order first taken")

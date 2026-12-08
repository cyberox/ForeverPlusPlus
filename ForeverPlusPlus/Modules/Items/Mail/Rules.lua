-- Mail's rules: what a mail lets be taken or returned, the order a run of selected mails goes in,
-- when the next call may go out, which mail an index still is, the names the To: menu offers,
-- which takes reached the bags, and Bank Alt's mails and whom they go to. Only the rules, with no frames and no calls to the game, so the
-- offline tests run them; Mail.lua reads the inbox and hands it here.
--
-- A mail as these see it (Mail.lua's internal.Header):
--   { money, cod, itemCount, isGM, wasReturned, canReply, canDelete, sender, subject,
--     stationery, days, attachments = { { slot, itemID, count }, ... } }
-- with `attachments` in slot order, only the slots that hold something.
local _, ns = ...

local ipairs, pairs, type, tostring, abs = ipairs, pairs, type, tostring, math.abs
local sort, remove, concat = table.sort, table.remove, table.concat

local internal = ns.modules.Mail.internal

-- Taking and returning ---------------------------------------------------------------------------

---Whether everything in a mail may be taken without the player looking first, and why not. Never a
---GM's mail (Blizzard's Open All leaves it, so restored items aren't missed), never one with
---C.O.D. (paying is the game's own confirm, on the open mail), and nothing from an empty one.
---@param mail table
---@return boolean ok
---@return string? why "gm", "cod", or "empty"
function internal.CanTake(mail)
    if mail.isGM then
        return false, "gm"
    end
    if (mail.cod or 0) > 0 then
        return false, "cod"
    end
    if (mail.money or 0) <= 0 and #(mail.attachments or {}) == 0 then
        return false, "empty"
    end
    return true
end

---Whether a mail can go back to whoever sent it, and why not. The game's own Return button does it
---only where the mail can't just be deleted (OpenMailDeleteMixin: InboxItemCanDelete), so never a
---GM's, one already returned, one with no sender to answer (an auction house's or the game's), or
---one the game would delete instead.
---@param mail table
---@return boolean ok
---@return string? why "gm", "returned", "noreply", or "delete"
function internal.CanReturn(mail)
    if mail.isGM then
        return false, "gm"
    end
    if mail.wasReturned then
        return false, "returned"
    end
    if not mail.canReply then
        return false, "noreply"
    end
    if mail.canDelete then
        return false, "delete"
    end
    return true
end

---The next take from a mail: its money first (taken a mail at a time, as Blizzard's Open All
---does), then its items from the last slot down, skipping any item the game already refused this
---run. Nil and why when there's nothing more to take: "done", "full" (an item is left and the bags
---have no room), or why the mail can't be taken (internal.CanTake).
---@param mail table
---@param free number free bag slots
---@param failed? table itemID -> true, the items the game refused this run
---@return string? kind "money" or "item"
---@return number|string|nil slotOrWhy the attachment slot for "item", or why there's none
function internal.NextTake(mail, free, failed)
    local ok, why = internal.CanTake(mail)
    if not ok then
        return nil, why == "empty" and "done" or why
    end
    if (mail.money or 0) > 0 then
        return "money"
    end
    local attachments = mail.attachments or {}
    for i = #attachments, 1, -1 do
        local attachment = attachments[i]
        if not (failed and attachment.itemID and failed[attachment.itemID]) then
            if free <= 0 then
                return nil, "full"
            end
            return "item", attachment.slot
        end
    end
    return nil, "done"
end

-- A run of selected mails --------------------------------------------------------------------------

---What stays the same about a mail while it's emptied: whom it's from, what about, its C.O.D.,
---and its kind. Its money, items, and read mark change as it's taken from.
---@param mail table
---@return string
function internal.Signature(mail)
    return concat({ tostring(mail.sender), tostring(mail.subject), tostring(mail.cod or 0),
        tostring(mail.stationery), mail.isGM and "gm" or "", mail.wasReturned and "returned" or "",
        mail.canReply and "reply" or "" }, "\031")
end

---The selected mails a run works through, last first: a mail emptied and deleted moves only the
---mails after it up, and those are done by then. Only indexes the inbox still has.
---@param selected table index -> true
---@param count number how many mails the inbox has
---@return number[] indexes
function internal.Plan(selected, count)
    local list = {}
    for index, on in pairs(selected) do
        if on and type(index) == "number" and index >= 1 and index <= count then
            list[#list + 1] = index
        end
    end
    sort(list, function(a, b) return a > b end)
    return list
end

---The indexes from one checkbox to another, both in, for Shift+click on a checkbox.
---@param from number
---@param to number
---@return number[]
function internal.Range(from, to)
    local list, step = {}, from <= to and 1 or -1
    for index = from, to, step do
        list[#list + 1] = index
    end
    return list
end

-- How far a mail's days left may stray from what was read at the start, beyond the time the run
-- has taken: a minute, so two mails alike in all else, sent a minute or more apart, are told apart.
local DRIFT = 60 / 86400

-- Whether the mail at an index is still the job's: the same signature, and days left that went
-- down no more than the run's time since (whether the client counts them down between inbox
-- updates is Unverified, so not counting down passes too).
local function same(job, sig, days, elapsed)
    if sig == nil or sig ~= job.sig then
        return false
    end
    if job.days and days then
        return days <= job.days + DRIFT and days >= job.days - elapsed / 86400 - DRIFT
    end
    return true
end

---The mail a run works on now, or nil and why it ends. `run.jobs` is its mails, `{ index, sig,
---days }` each, the one at work first; `run.count` the inbox's size when it last looked,
---`run.started` the GetTime() it began, and `run.acted` set when a call went out for the first
---job since. When that call emptied the mail and the game deleted it, the inbox is shorter or
---another mail has moved up into its place: that job is done. The mails after it may have moved,
---but those were done first. Any other change (new mail at the top, a mail gone from below) ends
---the run, since the indexes left may name other mails now.
---@param run table
---@param count number how many mails the inbox has now
---@param look fun(index: number): string?, number? internal.Signature of the mail at an index, and its days left
---@param now number GetTime()
---@return table? job
---@return string? why "done" or "changed"
function internal.Resume(run, count, look, now)
    local jobs, elapsed = run.jobs, now - (run.started or now)
    if run.acted and jobs[1] then
        local job = jobs[1]
        local sig, days
        if job.index <= count then
            sig, days = look(job.index)
        end
        if count < run.count or not same(job, sig, days, elapsed) then
            remove(jobs, 1)
        end
    end
    run.acted = false
    run.count = count
    local job = jobs[1]
    if not job then
        return nil, "done"
    end
    if job.index > count then
        return nil, "changed"
    end
    local sig, days = look(job.index)
    if not same(job, sig, days, elapsed) then
        return nil, "changed"
    end
    return job
end

-- How long a run waits: between calls as Blizzard's Open All does (OPEN_ALL_MAIL_MIN_DELAY, 0.15,
-- Blizzard_MailFrame/MailFrame.lua), for the inbox to show a call's result, and for the server
-- before it gives up.
internal.DELAY = 0.15
internal.SETTLE = 2
internal.TIMEOUT = 10

---Whether a run's next call can go out. One call at a time: after one went out (`run.actedAt`,
---GetTime()), the next waits while the game still has it pending (C_Mail.IsCommandPending), and
---until the inbox has shown its result (`run.updated`, a MAIL_INBOX_UPDATE since) or SETTLE
---seconds passed. TIMEOUT seconds with it still pending gives up.
---@param run table
---@param now number GetTime()
---@param pending boolean
---@return string "go", "wait", or "timeout"
function internal.Ready(run, now, pending)
    if not run.actedAt then
        return pending and "wait" or "go"
    end
    local waited = now - run.actedAt
    if pending then
        return waited >= internal.TIMEOUT and "timeout" or "wait"
    end
    if run.updated or waited >= internal.SETTLE then
        return "go"
    end
    return "wait"
end

-- Recipients ---------------------------------------------------------------------------------------

internal.RECENT = 10 -- recent recipients kept for each realm

---A list of names with `name` put first, any other spelling of it (case aside) taken out, and no
---more than `max` kept.
---@param list string[]?
---@param name string
---@param max? number internal.RECENT unless given
---@return string[]
function internal.Remember(list, name, max)
    local out, wanted = { name }, name:lower()
    for _, kept in ipairs(list or {}) do
        if #out >= (max or internal.RECENT) then
            break
        end
        if type(kept) == "string" and kept:lower() ~= wanted then
            out[#out + 1] = kept
        end
    end
    return out
end

---This realm's other characters as the To: menu lists them: `{ name, character }` each, `name` the
---full name to send to, by name. The character playing, and any on another realm, are left out:
---one whose realm Forever didn't give counts as this one (Characters.SameRealm).
---@param characters table[] Lib/Characters.lua's List()
---@param realm? string this realm
---@param separator? string
---@return table[]
function internal.OwnCharacters(characters, realm, separator)
    local Characters = ns.Characters
    local out = {}
    for _, character in ipairs(characters or {}) do
        if not character.current and character.name and Characters.SameRealm(character.realm, realm) then
            out[#out + 1] = { name = Characters.FullName(character.name, character.surname, separator),
                character = character }
        end
    end
    sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    return out
end

---Names from a list the game gives (friends, guild), sorted, each once, without the player's own
---name or any in `skip` (names already offered higher in the menu).
---@param names string[]
---@param skip? table lowercased name -> true
---@return string[]
function internal.Names(names, skip)
    local out, seen = {}, {}
    for _, name in ipairs(names or {}) do
        local key = type(name) == "string" and name ~= "" and name:lower()
        if key and not seen[key] and not (skip and skip[key]) then
            seen[key] = true
            out[#out + 1] = name
        end
    end
    sort(out, function(a, b) return a:lower() < b:lower() end)
    return out
end

-- Bank Alt ------------------------------------------------------------------------------------------

---The stacks Bank Alt's Send Mail sends, in mails of `perMail` attachments, a stack each: every
---stack of `items` (Prices.BagItems' entries, most worth first) in that order, but the items kept
---out (`kept`). Each mail is a list of `{ bag, slot, itemID, count }`.
---@param items table[]
---@param kept? table itemID -> true
---@param perMail number ATTACHMENTS_MAX_SEND
---@return table[] mails
function internal.Batches(items, kept, perMail)
    local mails, mail = {}, nil
    perMail = perMail >= 1 and perMail or 1
    for _, item in ipairs(items or {}) do
        if not (kept and kept[item.itemID]) then
            for _, stack in ipairs(item.stacks or {}) do
                if not mail or #mail >= perMail then
                    mail = {}
                    mails[#mails + 1] = mail
                end
                mail[#mail + 1] = { bag = stack.bag, slot = stack.slot, itemID = item.itemID, count = stack.count }
            end
        end
    end
    return mails
end

---Whether a name is the character playing: its first name, or its full name with its surname, in
---any case.
---@param name string?
---@param me string? UnitName("player")
---@param surname? string its second value
---@param separator? string
---@return boolean
function internal.IsSelf(name, me, surname, separator)
    if type(name) ~= "string" or type(me) ~= "string" or me == "" then
        return false
    end
    local wanted = name:lower()
    if wanted == me:lower() then
        return true
    end
    return wanted == ns.Characters.FullName(me, surname, separator):lower()
end

---Where Bank Alt keeps a realm's pick: under the realm's name, or "?" when the game didn't say it.
---@param realm? string
---@return string
function internal.RealmKey(realm)
    return type(realm) == "string" and realm ~= "" and realm or "?"
end

---The bank alt picked for this realm (`saved`: realm key -> a character's key in Lib/Characters.lua,
---the pick under "?" counting for a realm the game names as well): its full name to send to and
---its record, or nil and why there's none to send to: "none" (none picked, or it was forgotten),
---"self" (it's the character playing), or "realm" (it's on another realm).
---@param saved table?
---@param characters table[] Lib/Characters.lua's List()
---@param realm? string this realm
---@param separator? string
---@return string? name
---@return table|string|nil characterOrWhy
function internal.BankAlt(saved, characters, realm, separator)
    if type(saved) ~= "table" then
        return nil, "none"
    end
    local key = saved[internal.RealmKey(realm)]
    if key == nil and realm then
        key = saved["?"]
    end
    if key == nil then
        return nil, "none"
    end
    for _, character in ipairs(characters or {}) do
        if character.key == key and character.name then
            if character.current then
                return nil, "self"
            end
            if not ns.Characters.SameRealm(character.realm, realm) then
                return nil, "realm"
            end
            return ns.Characters.FullName(character.name, character.surname, separator), character
        end
    end
    return nil, "none"
end

-- What a visit took ----------------------------------------------------------------------------------

---Notes a take that went out: the item, how many, and how many of it the bags must hold once it
---arrives (what they hold now, plus this, plus any earlier take of the same item still on its way).
---@param pending table[] the takes on their way, oldest first
---@param itemID number
---@param count number
---@param have number how many of the item the bags hold now
---@param link? string
function internal.Expect(pending, itemID, count, have, link)
    local expected = have + count
    for _, take in ipairs(pending) do
        if take.itemID == itemID then
            expected = expected + take.count
        end
    end
    pending[#pending + 1] = { itemID = itemID, count = count, expected = expected, link = link }
end

---The takes that reached the bags, taken off `pending`: of each item, oldest first, every one the
---bags now hold enough for. A later take of an item waits for the earlier ones.
---@param pending table[]
---@param countOf fun(itemID: number): number how many the bags hold now
---@return table[] arrived
function internal.Arrived(pending, countOf)
    local arrived, blocked, have = {}, {}, {}
    local i = 1
    while pending[i] do
        local take = pending[i]
        local id = take.itemID
        if have[id] == nil then
            have[id] = countOf(id) or 0
        end
        if not blocked[id] and have[id] >= take.expected then
            arrived[#arrived + 1] = remove(pending, i)
        else
            blocked[id] = true
            i = i + 1
        end
    end
    return arrived
end

---Drops the oldest take of an item still on its way, which the game refused (MAIL_FAILED), and
---lowers what the later ones of it wait for.
---@param pending table[]
---@param itemID number
function internal.Failed(pending, itemID)
    for i, take in ipairs(pending) do
        if take.itemID == itemID then
            remove(pending, i)
            for j = i, #pending do
                if pending[j].itemID == itemID then
                    pending[j].expected = pending[j].expected - take.count
                end
            end
            return
        end
    end
end

---Adds arrived takes to a visit's tally: `items` in the order first taken, one entry per item
---with its total.
---@param items table[] { itemID, link, count }
---@param arrived table[]
function internal.Tally(items, arrived)
    for _, take in ipairs(arrived) do
        local found
        for _, item in ipairs(items) do
            if item.itemID == take.itemID then
                found = item
                break
            end
        end
        if found then
            found.count = found.count + take.count
            found.link = found.link or take.link
        else
            items[#items + 1] = { itemID = take.itemID, link = take.link, count = take.count }
        end
    end
end

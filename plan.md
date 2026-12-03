# Forever++ 2.0 plan

What 2.0.0 is and the order of work. `AGENTS.md` still rules every change; this file only says what
to build and in what order. [docs/settings-groups.md](docs/settings-groups.md) is the map every
phase builds to. Delete this file when 2.0.0 ships.

Written 2026-12-02. Nothing in it is built.

## What 2.0.0 is

1. **Everything on main since 1.10.0**: about 270 commits of new modules, previews, and fixes.
2. **57 modules in 9 groups**, in place of 131 modules in 12 categories. 26 of the 57 are real
   merges: one module in code and in saved settings, today's modules as its parts.
3. **A new Settings page**: design F1 (group tabs, a list of modules with their parts, the module's
   page with a preview shelf), and a Home tab like F3.
4. **Auction Prices** as a part of Auction House, split out of Item Tooltips.

Open, and Cameron's call (see Decisions needed): a Forever++ window of our own beside Blizzard's
panel, and controller navigation for it.

Not in 2.0.0: API v2, regrouping `ns`, a rewrite beside the old code.

## The size of it, measured on main

| What | Count |
| --- | --- |
| Modules today | 131, and four Debug tools |
| Modules after | 57 |
| Merges | 26 new modules taking in 100 of today's |
| Settings that move to a new module | 630 |
| Setting names two parts of one merge share, so one must be renamed | 64 |
| Saved layout version today | 18 (`Store.VERSION`) |
| New titles to write and translate | 26 modules, 9 groups and their one-line blurbs, in six languages |

Where the 64 clashing names are: Nameplates 15, Item Marks 11, XP and Reputation Bars 7, Hide and
Fade 6, Loot 6, Unit Frames 4, Gear Warnings 4, and one or two each in Action Bars, Bags, Vendors,
Auction House, Minimap, Quest Details, Invites, and Small Helpers. Thirteen merges have none.

## Rules for every merge

- **A new module gets a new, plain name** (`ItemMarks`, `Nameplates`), never an old module's kept
  on. It lives in `Modules/<Category>/<Name>/`, a file per part, sharing `module.internal`.
- **Today's module becomes a part** (`module:NewPart`), its checkbox taking the old module's on/off
  and its default. A module with nothing left of its own has no settings but its parts'.
- **A part that had parts opens out**: Chat Tabs' three parts become three parts of Chat Window.
  The old module's on/off is carried into each: off stays off for all of them.
- **A clashing setting name gets its part's prefix** (`corner` becomes `knownCorner`). A name only
  one part uses keeps it, so most settings move unchanged.
- **One move per merge**: `ns.Store.Move(version, fn)` with `Store.MoveModule` for each old module,
  so it runs at login on every profile and on a profile imported from older text. Per-character
  and per-profile data move with it.
- **Every old name keeps answering**: `ns.Store.ModuleMoved(old, { module, part })` for `/fpp` and
  the public API, and `ns.Store.OptionMoved` for each renamed setting.
- **A spec per merge**: saved settings as 1.10.0 wrote them go in, the merged module's come out,
  for an untouched profile, a changed one, one based on a preset, and an imported one.
- **Docs in the same commit**: README and `docs/description.md` rows, `docs/architecture.md`, the
  names list in `AGENTS.md`, both changelogs, and every language.
- **Nothing shared is rebuilt**: where parts repeat the same options (the item marks' Corner, Size,
  Padding, and Show On), each part keeps its own. Sharing one control across parts is a later
  change, judged on its own.

## Phases

```
P0 Marks ─┐
P1 Guard ─┼─> P2 Parts in Core ─> P3 Merges (three waves) ─┬─> P6 Previews, docs ─> P7 Release
          └─> P4 Settings page (F1) ─> P5 Home ────────────┘
```

P3 and P4 don't depend on each other. The page draws whatever modules exist, so it works on day one
with 131 and gets shorter as the merges land.

### P0. Version marks

- TOC `## Version` to `2.0.0`.
- Every `added = "1.11.0"` and `changed = "1.11.0"` to `"2.0.0"`.
- The changelogs keep their Unreleased section until P7.

### P1. A guard before anything moves

- **Snapshot spec** (`tests/spec/snapshot.lua`, data in `tests/data/Snapshot.lua`): every module's
  name, title, default, parts, and every option's key, kind, and default; every `v1` API function.
  A deliberate change re-records it in the same commit.
- **A 1.10.0 fixture** (`tests/data/Saved-1.10.0.lua`): a saved file as 1.10.0 writes it, made up,
  with every module's settings changed from default. Every merge's spec reads it.
- **An old-names spec**: every module name 1.10.0 had still answers `/fpp toggle`, `/fpp set`, and
  the API's `GetModuleInfo`, through the merges.

### P2. Parts that can do what modules do

A part today has a checkbox, options, and its own events. Before 100 modules become parts, a part
needs everything those modules declare. From the measurement, across the merges:

| A part needs | Because of |
| --- | --- |
| `notice`, `Problem`, `locked` | 44 of the modules have notices |
| `IsAvailable` | 47 have one (Hide Beta Feedback is beta-only) |
| `preview`, and which part's preview the shelf shows | 42 previews |
| `presets` | 33 have preset entries |
| `quickToggle`, and the Minimap Button listing parts | 24 quick toggles |
| `actions`, `debugActions`, `screenshot` | buttons and scenes that belong to one part |
| A tool page (`BuildPage`) | Upgrade Arrows' stat weights |
| `added` | NEW marks on a part |
| Its own Chat Messages checkbox | `chat` is the commonest clashing name |
| A default of off | most merged parts are off by default |
| `perCharacter`, `perProfile` named by a part | 11 keep data that way |

Each gets a check in the `core_*` specs. The Settings page (old and new) reads them from the part.
Also: the `modules` spec learns the part fields, and `docs/settings.md` gets the part rules.

### P3. The merges

Smallest first, so the pattern is settled before the big ones. Each row is one commit with its
move, aliases, spec, translations, and docs. Layout versions are given out here, in order, so
merges written side by side can't claim the same one.

**Wave 1: two or three parts, few or no clashing names**

| Version | New module | Parts | Clashes |
| --- | --- | --- | --- |
| 19 | Vendors | Auto Repair, Auto Sell Junk, Bulk Buy, Wide Vendor Window | 2 |
| 20 | Mounts | Auto Dismount, Mount Speed Gear | 0 |
| 21 | Minimap | Square Minimap, Hide Minimap Buttons | 1 |
| 22 | Quest Givers | Auto Quest, Auto Gossip | 0 |
| 23 | Trainers | Trainer Spells, Train All | 0 |
| 24 | Enchanting | Quick Disenchant, Auto Confirm | 0 |
| 25 | Gathering | Keep Tracking On, Gathering Skill Tooltips | 0 |
| 26 | Gear Warnings | Durability Warning, Low Ammo Warning | 4 |
| 27 | World Map | Hide Filter Reset joins as a sixth part | 0 |
| 28 | Chat Tools | Chat Copy, Chat History, Chat Arrow Keys | 0 |
| 29 | Invites | Party Invites, Whisper Invite, Auto Decline | 1 |

**Wave 2: four to six parts**

| Version | New module | Parts | Clashes |
| --- | --- | --- | --- |
| 30 | XP and Reputation Bars | XP Bar Text, Reputation Bar Text | 7 |
| 31 | Action Bars | Action Bar Colors, Keybind Text, Spell Ranks, Cooldown Numbers | 1 |
| 32 | Edit Mode | Dim Edit Mode Boxes, Shared Edit Mode Layout, Movable Framerate | 0 |
| 33 | Windows | Movable Windows, AddOns List, Local Time in Calendar, Macro Icon Search | 0 |
| 34 | Small Helpers | Auto Stow, Auto Release, Skip Cinematics, Auto Summon Companion, Follow Sound Device | 2 |
| 35 | Loot | Loot Log, Loot Rolls, Fast Loot | 6 |
| 36 | Bags | Bag Slot Counter, Auto Open Containers, Easy Delete, Delete Junk for Loot, Auto Weapon Buff, Comprehend Scrolls | 2 |
| 37 | Quest Details | Quest Names (opens out), Best Quest Reward, Quest Reputation, Quest Item Sparkles | 1 |
| 38 | Chat Text | Chat Levels, Short Channel Names, Chat Link Tooltips, Quest Links, Chat Filters | 0 |
| 39 | Unit Frames | Class Colors, Druid Mana Bar, Party Frame Text, Portrait Dragons, Click Cast Exceptions | 4 |
| 40 | Auction House | Auction Prices (from Item Tooltips), Auction Totals, Quick Post, Recipe Shopping, Waylaid Crates (opens out) | 1 |

**Wave 3: the big four**

| Version | New module | Parts | Clashes | What makes it hard |
| --- | --- | --- | --- | --- |
| 41 | Chat Window | Chat Tabs, Chat Buttons, Chat Edit Box (all three open out), Chat Border, Chat Font, Keep Chat Visible, Chat Toggle | 0 | Three modules that were already merges, so their old aliases chain. |
| 42 | Hide and Fade | The eight Hide modules and Layout Visibility | 6 | Layout Visibility drives two of the others through linked options; as parts they share code instead. |
| 43 | Item Marks | Already Known, Appearance Icons, Item Levels, Disenchant Icons, Upgrade Arrows, Unusable Items Tint | 11 | 76 settings, six previews on one bag, Upgrade Arrows' page and per-character weights. |
| 44 | Nameplates | The seven nameplate modules | 15 | 82 settings, six quick toggles, the shared friendly plate code, and `saved` tables that hold the player's own CVar values. |

Auction House (40) is the one split: Auction Prices' settings and price data leave Item Tooltips,
with `Store.OptionMoved` for each, and `Lib/Prices.lua` reads the new owner.

An in-game pass follows each wave, before the next starts.

### P4. The Settings page (F1)

Beside P3, in Blizzard's panel, one canvas category.

1. **A model** (`Settings/Model.lua`, no frames, tested offline): the groups, each one's modules,
   a module's rows (parts as bands, section headers, options, notices, conflicts, buttons), search,
   NEW marks, and what differs from the profile's base. The decisions move out of the drawing code.
2. **Groups as data**: `module.group`, nine keys with titles and blurbs. `module.category` stays
   for the API and is filled from the group.
3. **The page**: tabs across the top (Home, then the nine), the list with nested part checkboxes
   and "on / total", and the module's page: title, "on of total", the On This Page dropdown that
   jumps to a part, Defaults, description, notices, the preview shelf, then a band per part.
4. **The old sidebar**: Profiles, Changelog, and About stay entries under Forever++. Tool pages
   leave the sidebar and open from a button in their module.
5. **Opening at a place**: `ns.OpenSettings(name, key)` opens the group, picks the module, and
   scrolls to the part or option. Notices' Go To buttons and `/fpp <module>` use it, old names too.
6. **Rules**: the Pages, Sections, and Parts rules in `AGENTS.md` and `docs/settings.md` rewritten
   for groups and bands; "Add a module" in `README.md` gains the group step.

### P5. Home

The blocks as F3 draws them: search over every module and option, You Changed with an undo on each
row and Undo All, Browse the Nine Groups, New Since the last release, and Profile and Presets.
Two of its blocks are new features with saved state, and can wait if 2.0.0 runs long:

- **Favorites**: a star on a module, kept per profile.
- **Tour What's New**: a walk over the NEW marks, one stop at a time.

### P6. Previews and docs

- The preview shelf's width is settled by P4. Size every stage to it once (nameplates, the status
  bars' sliding sample, the frame stage's limits).
- One preview per module page with a part picker where parts differ (Item Marks' six all draw on
  one bag already; Nameplates' six on one row of plates).
- README's module table and `docs/description.md` rewritten to the 57, grouped as Settings is.
- `docs/architecture.md`'s module list rewritten; `docs/api.md` says which names are now aliases.

### P7. Release

- Changelogs: Unreleased becomes 2.0.0 with a short "What moved" list, old name to new place.
- A check of GitHub issues and comments, the TOC, the tag on "push".
- Delete this file.

## Betas

Each beta raises the saved layout version, and a saved file can't go back to 1.10.0 afterward.
So betas go out as pre-releases only, and their notes say to keep a copy of the SavedVariables.

| Beta | After | What testers check |
| --- | --- | --- |
| `2.0.0-beta.1` | P2 and wave 1 | Settings survive the first merges; old `/fpp` names work. |
| `2.0.0-beta.2` | Waves 2 and 3 | Every setting where it was, on a real 1.10.0 profile. |
| `2.0.0-beta.3` | P4 and P5 | The new page. |

## Who builds what

- P1, P2, and P4 change Core and Settings: one at a time, by hand.
- Waves 1 and 2 are the same job eleven times over: subagents in worktrees, a merge each, landed
  one by one in version order (each rebased on the last, since they all touch the locale files,
  README, and changelogs).
- Wave 3 one at a time, by hand, with an in-game pass after each.

## Risks

| Risk | What guards against it |
| --- | --- |
| A player's settings lost in a move | The 1.10.0 fixture and a spec per merge; betas; every old migration kept. |
| A profile imported from older text | Moves are `Store.Move`, which imports run too; the fixture has an import case. |
| Another addon using an old module name | The old-names spec over the public API. |
| Parts interfering now that they share one module | Each part still turns on and off by itself; the `core_*` specs for part lifecycle. |
| The page redesign stalling as it did on 12-01 | The design is chosen (F1, Home like F3) before any of it is built, and the merges don't wait on it. |
| Main unreleased for weeks while 1.10.0 has the battleground chat bug | A 1.10.1 with only that fix (Decisions needed). |

## Decisions needed

1. **A 1.10.1 hotfix** with only the battleground chat fix, while 2.0.0 is built: yes or no.
2. **The Forever++ window and controller navigation**: in 2.0.0 after P5, or in 2.1.
3. **Favorites and the What's New tour**: in 2.0.0, or after.
4. **Betas**: yes or no, given that a beta's saved file can't go back.
5. **The names** of the 26 new modules and 9 groups in `docs/settings-groups.md`, before they are
   translated.

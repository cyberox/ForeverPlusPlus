# Forever++ 2.0 plan

What 2.0.0 is and the order of work. `AGENTS.md` still rules every change; this file only says what
to build and in what order. Delete this file when 2.0.0 ships.

| For | Read |
| --- | --- |
| The nine groups, each one's modules, and which of today's modules become their parts | [docs/settings-groups.md](docs/settings-groups.md) |
| The page: sizes and diagrams for Blizzard's panel, our window, and the controller, and Home | [docs/settings-layout.md](docs/settings-layout.md) |
| What every module and part shows in the preview shelf, and the pieces to share | [docs/settings-previews.md](docs/settings-previews.md) |

Written 2026-12-02. Nothing in it is built, and nothing starts until Cameron says so.

## What 2.0.0 is

1. **Everything on main since 1.10.0**: about 270 commits of new modules, previews, and fixes.
2. **57 modules in 9 groups**, in place of 131 modules in 12 categories. 26 of the 57 are real
   merges: one module in code and in saved settings, today's modules as its parts.
3. **A new Settings page**: design F1 (group tabs, a list of modules with their parts, the module's
   page with a preview shelf). The Home tab like F3, Favorites, and the What's New tour were built
   and taken out on 2026-12-03 (P5).
4. **The same page in two places**: Blizzard's Settings panel, and a Forever++ window of our own.
5. **Controller navigation** of the window.
6. **A preview shelf on every page that can have one**: today's stages sized to it, and a When and
   Then strip for the automatic modules.
7. **Auction Prices** as a part of Auction House, split out of Item Tooltips.

Not in 2.0.0: API v2, regrouping `ns`, a rewrite beside the old code, a 1.10.1 hotfix, a 1.11.0.
No betas are planned yet.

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
P1 Guard ─┼─> P2 Parts in Core ─> P3 Merges (three waves) ──────────────────┬─> P8 Previews, docs ─> P9 Release
          └─> P4 Page (F1) ─> P5 Home ─> P6 Our window ─> P7 Controller ────┘
```

P3 and P4 don't depend on each other. The page draws whatever modules exist, so it works on day one
with 131 and gets shorter as the merges land.

If 2.0.0 runs long, controller navigation is cut first. The window is not cut.

### P0. Version marks

Done.

- Every `added` and `changed` mark that said 1.11.0 says `"2.0.0"`, and the docs and specs that
  named that release.
- The TOC's `## Version` stays `1.10.0` until P9: the `release` spec holds it to the newest release
  in `Changelog.lua`, and it is bumped with the notes before the tag.
- The changelogs keep their Unreleased section until P9.

### P1. A guard before anything moves

Done.

- **The `snapshot` spec** (record in `tests/data/Snapshot.txt`): every module's name, title,
  category, and default, its parts, every option's kind, default, choices or range, and every kept
  data key. `lua tests/snapshot.lua --update` re-records a change that was meant, in its commit.
  The `v1` function names were already held by the `api` spec.
- **A 1.10.0 fixture** (`tests/data/Saved-1.10.0.lua`, made by `tests/fixture.lua` in a checkout of
  the tag): every setting of every module changed from its default.
- **The `fixture` spec**: that file brought up to date and read back, at login, in a profile, and
  imported as a 1.10.0 export. Every setting must read what was chosen, where the code says it now
  lives (`Store.ModuleMoved`, `Store.OptionMoved`), every module must be on or off as it was, and
  every 1.10.0 module name must lead somewhere. So a merge needs no list of its own here: its move
  and its `ModuleMoved` lines are checked against each other by this spec. What `/fpp` and the API
  do with a moved name is held by `core_commands` and `api`.
- It found one bug on main at once: a profile exported by 1.10.0 with Smooth Text on imported with
  it at Global. Fixed (`Fonts.MigrateSmooth` is a move now).
- Data (prices, positions) isn't in the fixture: each merge that moves data checks it in its spec.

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

**Done** (the `core_parts` spec; [docs/settings.md](docs/settings.md#parts) has the rules):
`notice`, `Problem`, `locked`, `IsAvailable`, `presets`, `actions`, `debugActions`, `added`, a Chat
Messages checkbox of its own (`chatKey`), a default of off, `perCharacter`, `perProfile`, and
`OnLoad`. A part declares each on itself and Core joins them to the module's lists at login, so
Settings, the presets, and the rest needed no change.

Also done: `quickToggle`. A module and each checkbox part is a switch (`ns.Switches`, id
`"Module:part"`), which the Minimap Button lists and saves by, and Favorites will too. A merge
re-keys the player's quick toggle picks to the part's id (`Store.Rekey(root, old, "New:part", db)`).

And `preview` and `screenshot`: a part declares its own, it paints with the others on its stage,
and `Previews.Of(module, part)` says which one a page shows (the module's own, else its first
part's, or a named part's). The old page shows that one; the part picker comes with the new page.

**Left for P4:** a part's tool page (`BuildPage`). Only Upgrade Arrows needs it, in the last merge,
and the sidebar pages are rebuilt in P4, where a tool page opens from a button in its module.
Until then a part that has one sets it on its module (`ns.modules.ItemMarks.BuildPage`). Done in
P4: `part:BuildPage`, an Open row under the part's band.

P2 is done.

Each gets a check in the `core_*` specs. The Settings page (old and new) reads them from the part.
Also: the `modules` spec learns the part fields, and `docs/settings.md` gets the part rules.

### P3. The merges

Smallest first, so the pattern is settled before the big ones. Each row is one commit with its
move, aliases, spec, translations, and docs. Layout versions are given out here, in order, so
merges written side by side can't claim the same one.

**Wave 1: two or three parts, few or no clashing names**

| Version | New module | Parts | Clashes |
| --- | --- | --- | --- |
| 19 ✔ | Vendors | Auto Repair, Auto Sell Junk, Bulk Buy, Wide Vendor Window | 2 |
| 20 ✔ | Mounts | Auto Dismount, Mount Speed Gear | 0 |
| 21 ✔ | Minimap | Square Minimap, Hide Minimap Buttons | 1 |
| 22 ✔ | Quest Givers | Auto Quest, Auto Gossip | 0 |
| 23 ✔ | Trainers | Trainer Spells, Train All | 0 |
| 24 ✔ | Enchanting | Quick Disenchant, Auto Confirm | 0 |
| 25 ✔ | Gathering | Keep Tracking On, Gathering Skill Tooltips | 0 |
| 26 ✔ | Gear Warnings | Durability Warning, Low Ammo Warning | 4 |
| 27 ✔ | World Map | Hide Filter Reset joins as a sixth part | 0 |
| 28 ✔ | Chat Tools | Chat Copy, Chat History, Chat Arrow Keys | 0 |
| 29 ✔ | Invites | Party Invites, Whisper Invite, Auto Decline | 1 |

**Wave 2: four to six parts**

| Version | New module | Parts | Clashes |
| --- | --- | --- | --- |
| 30 ✔ | XP and Reputation Bars | XP Bar Text, Reputation Bar Text | 7 |
| 31 ✔ | Action Bars | Action Bar Colors, Keybind Text, Spell Ranks, Cooldown Numbers | 1 |
| 32 ✔ | Edit Mode | Dim Edit Mode Boxes, Shared Edit Mode Layout, Movable Framerate | 0 |
| 33 ✔ | Windows | Movable Windows, AddOns List, Local Time in Calendar, Macro Icon Search | 0 |
| 34 ✔ | Small Helpers | Auto Stow, Auto Release, Skip Cinematics, Auto Summon Companion, Follow Sound Device | 2 |
| 35 ✔ | Loot | Loot Log, Loot Rolls, Fast Loot | 6 |
| 36 ✔ | Bags | Bag Slot Counter, Auto Open Containers, Easy Delete, Delete Junk for Loot, Auto Weapon Buff, Comprehend Scrolls | 2 |
| 37 ✔ | Quest Details | Quest Names (opens out), Best Quest Reward, Quest Reputation, Quest Item Sparkles | 1 |
| 38 ✔ | Chat Text | Chat Levels, Short Channel Names, Chat Link Tooltips, Quest Links, Chat Filters | 0 |
| 39 ✔ | Unit Frames | Class Colors, Druid Mana Bar, Party Frame Text, Portrait Dragons, Click Cast Exceptions | 4 |
| 40 ✔ | Auction House | Auction Prices (from Item Tooltips), Auction Totals, Quick Post, Recipe Shopping, Waylaid Crates (opens out) | 1 |

**Wave 3: the big four**

| Version | New module | Parts | Clashes | What makes it hard |
| --- | --- | --- | --- | --- |
| 41 ✔ | Chat Window | Chat Tabs, Chat Buttons, Chat Edit Box (all three open out), Chat Border, Chat Font, Keep Chat Visible, Chat Toggle | 0 | Three modules that were already merges, so their old aliases chain. |
| 42 ✔ | Hide and Fade | The eight Hide modules and Layout Visibility | 6 | Layout Visibility drives two of the others through linked options; as parts they share code instead. |
| 43 ✔ | Item Marks | Already Known, Appearance Icons, Item Levels, Disenchant Icons, Upgrade Arrows, Unusable Items Tint | 11 | 76 settings, six previews on one bag, Upgrade Arrows' page and per-character weights. |
| 44 ✔ | Nameplates | The seven nameplate modules | 15 | 82 settings, six quick toggles, the shared friendly plate code, and `saved` tables that hold the player's own CVar values. |

Auction House (40) is the one split: Auction Prices' settings and price data leave Item Tooltips,
with `Store.OptionMoved` for each, and `Lib/Prices.lua` reads the new owner.

An in-game pass follows each wave, before the next starts.

### P4. The Settings page (F1)

Beside P3, in Blizzard's panel, one canvas category.
[docs/settings-layout.md](docs/settings-layout.md) has its sizes and diagrams. It is drawn as one
frame that takes a size, so P6 can put the same frame in a window.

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

**Done**, in the panel form (`Settings/Model.lua`, `Settings/Page.lua`; `ns.OpenPage` for a tool
page). Not seen in game yet. Left for later phases, on purpose:

- Home's tab, the state chips (All, On, Off, Changed, New), and live controls in search results:
  P5 (done there).
- The preview shelf at a fixed height, and the part picker for a module whose parts have previews
  of their own: P8. The shelf is the one the old page had, pinned as it was.
- The window form's sizes (`FORMS` in `Page.lua` has `panel` only): P6.

### P5. Home

The blocks as F3 draws them: search over every module and option, You Changed with an undo on each
row and Undo All, Browse the Nine Groups, New Since the last release, and Profile and Presets.
Two of its blocks are new features with saved state, both in 2.0.0:

- **Favorites**: a star on a module or on one of its parts, kept per profile.
- **Tour What's New**: a walk over the NEW marks, one stop at a time. Built last of Home, and the
  first thing cut.

**Done so far** (panel form, not seen in game): the Home tab with You Changed (live controls, an
undo each, Undo All), Browse, New Since, and Profile and Presets; the search's results with live
controls and the state chips; Favorites (a star in a module's head and on a part's band, a block on
Home, kept with the profile); and Tour What's New (a button on New Since, a bar under the page with
Next and Done). P5 is done, none of it seen in game.

**Taken out, 2026-12-03.** Cameron saw the window in game and asked for Home and Favorites to go,
fully: the Home tab and its blocks, the stars and the Favorites module, the tour (it started from
Home), and the button that chose between the window and Blizzard's panel (it was on Home). What
stays of P5: the search's results with live controls, and the state chips. Don't build these again
unasked.

### P6. The Forever++ window

The P4 frame in a window of our own (1060 by 700), opened by `/fpp`, the Minimap Button, and a
button on the page in Blizzard's panel. Blizzard's panel keeps the same page, so the panel's search
and the AddOns list still reach us.

- A portrait window through `ns.Frames`, movable, closed by Escape, its place saved.
- Room for the preview shelf at the side, the tool pages as tabs of their module, and Profiles,
  Changelog, and About as its own tabs.
- `ns.OpenSettings` opens the window; an option says which of the two `/fpp` opens.
- Rules: `AGENTS.md` says "Options live in Blizzard's Settings panel, not a custom window". That
  rule is rewritten here: every option is in both, drawn by one page, and a module still never
  makes Settings UI of its own.

**Done so far** (not seen in game): the window with the page at its own sizes
(`Settings/Window.lua`), opened by `/fpp`, the Minimap Button, and `ns.OpenSettings` (always the
window, unless Blizzard's panel has the page on screen: there is no choice of which opens since
Home went); tool pages drawn once and moved between the two; the window resized by its corner,
with a sunken box behind the list and the page (the rail of part names and the panel's On This
Page dropdown were taken out on 2026-12-03, as the list already leads to each part); Profiles,
Changelog, and About as tabs at the right end of the window's tab row, each a page inside the
window; its search box and the profile in use in the strip under its title; the rule in `AGENTS.md`.
The shelf at the side is built (2026-12-03): a tall preview in a column beside the options where
the window has the room, a fold button on one that's on top, a module's limits behind an info icon
in its head, and a part's notices under its band. **Left:** the side preview following the part
being worked in (with P8), and a narrow form of each tall stage in place of scaling it down.

### P7. Controller navigation

The window only, while the controller interface is on (`ns.Gamepad.On`). Blizzard's panel has its
own controller handling and we leave it alone.

- Bigger rows and one focus that moves: the layout doc's controller form.
- The legend: D-pad moves, A selects, B goes back, X turns on or off (or resets an option), Y is
  Show Me, the bumpers change group, the triggers change part.
- Sliders and dropdowns worked by the D-pad; menus and popups through `ns.Menus` and `ns.Confirm`
  as today.
- Controller Mode's page gains nothing: this is how every page works with a controller.

### P8. Previews and docs

[docs/settings-previews.md](docs/settings-previews.md) has what every module and part shows.

- The shelf's width is settled by P4 and P6. Size every stage that exists to it once (nameplates,
  the status bars' sliding sample, the frame stage's limits).
- One shelf per module page: a part's own with a part picked, the module's otherwise (Item Marks'
  six all draw on one bag already; Nameplates' six on one row of plates).
- The When and Then strip for the automatic parts: two strings each, in six languages.
- The stages still to build (`worldmap`, `screen`, `minimap`, `window`) and the Debug page's
  preview buttons as Play buttons follow in 2.x, in the order that doc gives.
- README's module table and `docs/description.md` rewritten to the 57, grouped as Settings is.
- `docs/architecture.md`'s module list rewritten; `docs/api.md` says which names are now aliases.

### P9. Release

- Changelogs: Unreleased becomes 2.0.0 with a short "What moved" list, old name to new place.
- A check of GitHub issues and comments, the TOC, the tag on "push".
- Delete this file.

## Betas

None planned yet. If that changes: each beta raises the saved layout version, and a saved file
can't go back to 1.10.0 afterward, so a beta goes out as a pre-release only and its notes say to
keep a copy of the SavedVariables. The natural points are after wave 1, after wave 3, and after the
window.

Without betas, the only real 1.10.0 profiles the moves meet before release are Cameron's own. The
fixture and the per-merge specs carry more of the weight, and the in-game pass after each wave
starts from a copy of a saved file 1.10.0 wrote.

## Who builds what

- P1, P2, P4, P5, P6, and P7 change Core and Settings: one at a time, by hand.
- Waves 1 and 2 are the same job eleven times over: subagents in worktrees, a merge each, landed
  one by one in version order (each rebased on the last, since they all touch the locale files,
  README, and changelogs).
- Wave 3 one at a time, by hand, with an in-game pass after each.

## Risks

| Risk | What guards against it |
| --- | --- |
| A player's settings lost in a move | The 1.10.0 fixture and a spec per merge; an in-game pass per wave on a real 1.10.0 file; every old migration kept. |
| A profile imported from older text | Moves are `Store.Move`, which imports run too; the fixture has an import case. |
| Another addon using an old module name | The old-names spec over the public API. |
| Parts interfering now that they share one module | Each part still turns on and off by itself; the `core_*` specs for part lifecycle. |
| The page redesign stalling as it did on 12-01 | The design is chosen (F1, Home like F3) before any of it is built, and the merges don't wait on it. |
| Two places to draw the page, drifting apart | One frame that takes a size, in both; nothing is drawn twice. |
| The window tainting or fighting Blizzard's panel | It is our own frame with our own controls from `ns.SettingsKit`; it never opens, moves, or reads Blizzard's panel. |
| Main unreleased while 1.10.0 has the battleground chat bug | Accepted: no hotfix. The fix ships with 2.0.0. |

## Decided (2026-12-02)

| Question | Answer |
| --- | --- |
| A 1.10.1 hotfix for the battleground chat bug | No. |
| Our own window, or Blizzard's panel | Both, the same page in each. Controller navigation too, cut first if it runs long. |
| Home, Favorites, and the What's New tour | Not in 2.0.0: built, then taken out on 2026-12-03. |
| Betas | Not yet. |
| The names of the 26 new modules and 9 groups | As `docs/settings-groups.md` has them. |
| Which of the two `/fpp` opens by default | The window. |
| The window's size | The player can drag it, and it remembers. |

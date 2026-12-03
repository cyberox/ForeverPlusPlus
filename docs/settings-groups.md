# Settings groups for 2.0

Where every module goes in the 2.0 Settings page. The layout is F1 ("Two Columns and a Shelf") with
a Home tab like F3 ("Home First"), from the Forever++ Settings Layouts artifact
(https://claude.ai/artifact/RBY2tHRTtEy7En3aL3UcQm). The map is that artifact's architecture A, by
place on screen, checked again against the 135 modules on main on 2026-12-02.

The groups, the merges, and the page's tabs and lists are built (`Lib/SettingsKit.lua`'s `GROUPS`,
`Settings/Model.lua`'s `ORDER`). This file is the map they follow, and the one to change first
when a module should sit somewhere else. The merges are real: each new module below is one module in code and in
saved settings, and today's modules are its parts. `plan.md` (repo root) has the order of work.

## The four levels

| Level | In the layout | Count |
| --- | --- | --- |
| Group | A tab across the top, after Home | 9 |
| Module | A row in the left list, with a checkbox and "on / total" for its parts | 57 |
| Part | A checkbox nested under its module in the list, and a band heading its options on the page | 131 of today's modules, plus the parts some already have |
| Option | A row under its part, under the part's section headers | as today |

- A module with one source below is today's module, unchanged.
- A module with several is a new name over today's modules, each of which becomes one of its parts
  and is still turned on and off by itself.
- A part that already has parts of its own (Chat Tabs, Quest Names) lists them as parts of the new
  module beside the others, so the list never goes three levels deep. Those are marked "opens out".

## How it was sorted

1. By where the change shows on screen. A player looking at the thing they want changed can name
   its tab without knowing our module names.
2. A family of small modules about one thing becomes one module with parts (the seven nameplate
   modules, the six item marks).
3. Something automatic goes where it acts: Auto Repair at Vendors, Auto Quest at Quest Givers. Only
   helpers with no place on screen are left together, under System.
4. Nine tabs, and no list longer than nine modules, so nothing needs a scroll bar.

## Home

The first tab. Its blocks, top to bottom, as F3 draws them:

| Block | What it holds |
| --- | --- |
| Search | One box over every module and option, with results as modules and options mixed. |
| Tour What's New | A button with the count, walking the modules and options marked NEW. |
| You Changed | Every option that differs from the profile's base (`ns.BaseValue`), with its path (Group > Module > Part), its control, and an undo arrow. Undo All at the top. |
| Browse the Nine Groups | Each group with its one-line blurb and "on of total" modules. A click opens its tab. |
| New Since (last release) | Modules added or grown since the release before. |
| Favorites | Modules the player starred. |
| Profile and Presets | The profile in use and what it's based on. |

## Interface

Bars, windows, and what's on screen. 9 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Action Bars** | Action Bar Colors, Keybind Text, Spell Ranks, Cooldown Numbers | 1 of 4 | 15 | actionbar |
| **XP and Reputation Bars** | XP Bar Text, Reputation Bar Text | 2 of 2 | 20 | statusbar |
| **Hide and Fade** | Hide Bag and Menu Bars, Hide Stance Bar, Hide Unit Frames, Hide Damage Meter, Hide Swing Timer, Hide Zone Text, Hide Error Messages, Hide Beta Feedback, Layout Visibility | 0 of 9 | 35 | none |
| **Edit Mode** | Dim Edit Mode Boxes, Shared Edit Mode Layout, Movable Framerate | 0 of 3 | 7 | frame (Movable Framerate) |
| **Windows** | Movable Windows, AddOns List, Local Time in Calendar, Macro Icon Search | 3 of 4 | 13 | none |
| Buff Timers | itself | on | 5 | buffs |
| Combat Alert | itself | off | 9 | frame |
| Currency Bar | itself | off | 14 | frame |
| Text Style | itself | off | 3 | frame |

## Units

Unit frames, nameplates, and unit tooltips. 4 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Unit Frames** | Class Colors, Druid Mana Bar, Party Frame Text, Portrait Dragons, Click Cast Exceptions | 2 of 5 | 30 | unitframes |
| **Nameplates** | Player Nameplates, NPC Nameplates, Quest Nameplates, Nameplate Colors, Nameplate Combo Points, Nameplate Highlight, Dungeon Nameplates | 4 of 7 | 69 | nameplate |
| Tooltips | itself | on | 39 | unittooltip |
| Target Markers | itself | off | 4 | frame |

## Items

Bags, loot, vendors, and the auction house. 6 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Item Marks** | Already Known, Appearance Icons, Item Levels, Disenchant Icons, Upgrade Arrows (with its stat weights page), Unusable Items Tint | 3 of 6 | 74 | bag |
| Item Tooltips | itself, with 10 of its parts: Sell Price, Repair Cost, Item Count, Disenchant, Pair Short Lines, Color Stats, Short Stat Text, New in Forever, Quests, Compare Crafted Gear. Auction Prices leaves for Auction House | on | fewer than today's 24 | itemtooltip |
| **Bags** | Bag Slot Counter, Auto Open Containers, Easy Delete, Delete Junk for Loot, Auto Weapon Buff, Comprehend Scrolls | 2 of 6 | 21 | frame (Bag Slot Counter) |
| **Loot** | Loot Log, Loot Rolls, Fast Loot | 1 of 3 | 39 | frame |
| **Vendors** | Auto Repair, Auto Sell Junk, Bulk Buy, Wide Vendor Window | 2 of 4 | 7 | none |
| **Auction House** | Auction Prices (split out of Item Tooltips), Auction Totals, Quick Post, Recipe Shopping, Waylaid Crates (opens out: Bundle Costs, Auction House Category) | 3 of 5 | 7 and Auction Prices' | itemtooltip |

## Map

World map, minimap, and getting around. 9 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **World Map** | World Map (opens out: Coordinates, Game Icons, Zone Info, Unexplored Areas, Points of Interest), Hide Filter Reset | 2 of 2 | 82 | none |
| **Minimap** | Square Minimap, Hide Minimap Buttons | 0 of 2 | 9 | none |
| Townsfolk | itself | off | 18 | none |
| Quest Pins | itself | off | 37 | none |
| Gathering Map | itself, with its page | on | 30 | none |
| Waypoints | itself | on | 17 | frame |
| Compass Bar | itself | off | 34 | frame |
| Flight Timer | itself | on | 14 | frame |
| **Mounts** | Auto Dismount, Mount Speed Gear | 1 of 2 | 10 | none |

## Quests

The tracker, the log, and quest givers. 4 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| Quest Tracker | itself | on | 41 | questtracker |
| **Quest Details** | Quest Names (opens out: Forever Quest Icons, Quest Levels, Gray Quest Icons), Best Quest Reward, Quest Reputation, Quest Item Sparkles | 2 of 4 | 14 | questtracker |
| Quest Item Button | itself | off | 10 | frame |
| **Quest Givers** | Auto Quest, Auto Gossip | 0 of 2 | 14 | none |

## Chat

Chat windows, messages, and invites. 6 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Chat Window** | Chat Tabs (opens out: Resizable Tabs, Hide Tabs, Combat Log Tab), Chat Buttons (opens out: Chat Buttons on Every Tab, Hide Chat Buttons, Social Button), Chat Edit Box (opens out: Edit Box on Top, Undimmed Edit Box), Chat Border, Chat Font, Keep Chat Visible, Chat Toggle | 4 of 7 | 14 | chat |
| **Chat Tools** | Chat Copy, Chat History, Chat Arrow Keys | 3 of 3 | 3 | chat |
| **Chat Text** | Chat Levels, Short Channel Names, Chat Link Tooltips, Quest Links, Chat Filters | 2 of 5 | 12 | chat |
| Chat Sounds | itself | off | 10 | none |
| Whisper Window | itself | off | 6 | chat |
| **Invites** | Party Invites (with its part Decline Other Invites), Whisper Invite, Auto Decline | 0 of 3 | 12 | none |

## Character

Your gear, spells, and professions. 9 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| Character Window | itself | on | 10 | none |
| **Gear Warnings** | Durability Warning, Low Ammo Warning | 1 of 2 | 14 | frame |
| Smart Macros | itself, with its parts: Smart Buff, Health and Mana | off | 26 | frame |
| Talent Planner | itself | on | 3 | none |
| **Trainers** | Trainer Spells, Train All | 0 of 2 | 4 | none |
| Professions | itself, with its parts: Recipe Colors, Skill-Ups Left, Skill Bar, Crafting Costs, Unlearned Recipes | on | 25 | none |
| **Gathering** | Keep Tracking On, Gathering Skill Tooltips | 2 of 2 | 15 | itemtooltip |
| Fishing | itself, with its parts: Double-Click Cast, Fishing Mode Key | off | 12 | frame |
| **Enchanting** | Quick Disenchant, Auto Confirm | 0 of 2 | 5 | none |

## System

Forever++ itself and the game client. 6 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| Minimap Button | itself | on | 10 | frame |
| Slash Commands | itself | on | 4 | none |
| Error Catcher | itself | on | 2 | none |
| Controller Mode | itself, with its page | off | 0 | none |
| Auto Screenshot | itself | off | 15 | none |
| **Small Helpers** | Auto Stow, Auto Release, Skip Cinematics, Auto Summon Companion, Follow Sound Device | 2 of 5 | 11 | none |

## Developer

Tools for finding what's wrong. 4 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| Console Variables | itself, with its page | off | 1 | none |
| CPU Profiler | itself, with its page | off | 0 | none |
| Taint Watcher | itself | off | 0 | none |
| Debug | itself, with its page, which keeps the buttons for Self Test, Gear Probe, Memory Test, and Screenshots | off | 0 | none |

## Pages that aren't modules

- **Profiles, Changelog, About** stay pages of their own under Forever++ in Blizzard's list.
- **A module's tool page** (Gathering Map, Upgrade Arrows' stat weights, Controller Mode, Console
  Variables, CPU Profiler, Debug) opens from a button in that module, and no longer needs a
  sidebar entry that comes and goes with the module's switch.

## The count

| Group | Modules | Of them new names | Today's modules inside |
| --- | --- | --- | --- |
| Interface | 9 | 5 | 26 |
| Units | 4 | 2 | 14 |
| Items | 6 | 5 | 24 |
| Map | 9 | 3 | 12 |
| Quests | 4 | 2 | 8 |
| Chat | 6 | 4 | 20 |
| Character | 9 | 4 | 13 |
| System | 6 | 1 | 10 |
| Developer | 4 | 0 | 4 |
| **All** | **57** | **26** | **131**, and the four Debug tools make 135 |

## What changed from the artifact's map

- **Layout Visibility** is new since the map was drawn. It goes in Hide and Fade: it works through
  Hide Bag and Menu Bars and Hide Unit Frames, and as parts of one module they can share code,
  where as separate modules they couldn't reach into each other.
- **Chat Tools** is split from Chat Window (Chat Copy, Chat History, Chat Arrow Keys). Chat Window
  would have been 15 checkboxes, the longest list; it's 12 now, all about the window's frame.
- **Auction Prices** leaves Item Tooltips for Auction House. It reads the auction house and owns
  the price data `Lib/Prices.lua` serves, and the tooltip line is only one thing it does.
- Everything else is where the artifact has it. Every module on main has one home, and no home
  names a module that isn't there.

## Decided

| Question | Answer |
| --- | --- |
| Merge or only show as merged | Real merges (Cameron, 2026-12-02). |
| Hide Unit Frames | In Hide and Fade, with Layout Visibility, which drives it. |
| Small Helpers | Keeps the name and Auto Summon Companion, a pet being no way of getting around. |
| Gathering in two tabs | Left: Gathering Map is a map, the rest are about the character's professions. |
| Buff Timers | Interface. |

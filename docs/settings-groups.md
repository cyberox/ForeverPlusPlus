# Settings groups for 2.0

Where every module goes in the 2.0 Settings page. The layout is F1 ("Two Columns and a Shelf") with
a Home tab like F3 ("Home First"), from the Forever++ Settings Layouts artifact
(https://claude.ai/artifact/RBY2tHRTtEy7En3aL3UcQm). The map is that artifact's architecture A, by
place on screen, checked again against the 135 modules on main on 2026-12-02.

The groups, the merges, and the page's tabs and lists are built (`Lib/SettingsKit.lua`'s `GROUPS`,
`Settings/Model.lua`'s `ORDER`). This file is the map they follow, and the one to change first
when a module should sit somewhere else. The merges are real: each new module below is one module in code and in
saved settings, and today's modules are its parts.

## The four levels

| Level | In the layout | Count |
| --- | --- | --- |
| Group | A tab across the top | 9 |
| Module | A row in the left list, with a checkbox and "on / total" for its parts | 61 |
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

Not in 2.0: the Home tab, Favorites, and the What's New tour were built and taken out on
2026-12-03. The tabs are the nine groups, and the search's Changed and New chips list what Home
did.

## Interface

Bars, windows, and what's on screen. 9 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Action Bars** | Action Bar Colors, Keybind Text, Spell Ranks, Cooldown Numbers | 1 of 4 | 16 | actionbar |
| **XP and Reputation Bars** | XP Bar Text, Reputation Bar Text | 2 of 2 | 20 | statusbar |
| **Hide and Fade** | Hide Bag and Menu Bars, Hide Stance Bar, Fade Action Bars, Hide Unit Frames, Hide Damage Meter, Hide Swing Timer, Hide Zone Text, Hide Error Messages, Hide Beta Feedback, Layout Visibility | 0 of 10 | 48 | none |
| **Edit Mode** | Dim Edit Mode Boxes, Shared Edit Mode Layout, Movable Framerate | 0 of 3 | 7 | frame (Movable Framerate) |
| **Windows** | Movable Windows, AddOns List, Local Time in Calendar, Macro Icon Search | 3 of 4 | 13 | none |
| Buff Timers | itself | on | 5 | buffs |
| Combat Alert | itself | off | 9 | frame |
| Currency Bar | itself | off | 15 | frame |
| Text Style | itself | off | 3 | frame |

## Units

Unit frames, nameplates, unit tooltips, and rares. 5 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Unit Frames** | Class Colors, Druid Mana Bar, Party Frame Text, Portrait Dragons, Click Cast Exceptions | 2 of 5 | 30 | unitframes |
| **Nameplates** | Player Nameplates, NPC Nameplates, Quest Nameplates, Nameplate Colors, Nameplate Combo Points, Nameplate Highlight, Dungeon Nameplates | 4 of 7 | 69 | nameplate |
| Tooltips | itself | on | 39 | unittooltip |
| Target Markers | itself | off | 4 | frame |
| Rare Alert (new in 2.0.0) | itself | off | 9 | frame |

## Items

Bags, loot, vendors, the auction house, and the mailbox. 7 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **Item Marks** | Already Known, Appearance Icons, Item Levels, Disenchant Icons, Upgrade Arrows (with its stat weights page), Unusable Items Tint | 3 of 6 | 74 | bag |
| Item Tooltips | itself, with 10 of its parts: Sell Price, Repair Cost, Item Count, Disenchant, Pair Short Lines, Color Stats, Short Stat Text, New in Forever, Quests, Compare Crafted Gear. Auction Prices leaves for Auction House | on | fewer than today's 24 | itemtooltip |
| **Bags** | Bag Slot Counter, Auto Open Containers, Easy Delete, Delete Junk for Loot, Auto Weapon Buff, Comprehend Scrolls | 2 of 6 | 21 | frame (Bag Slot Counter) |
| **Loot** | Loot Log, Loot Rolls, Fast Loot, Auto Roll (new in 2.0.0) | 1 of 4 | 44 | frame |
| **Vendors** | Auto Repair, Auto Sell Junk, Auto Restock, Bulk Buy, Wide Vendor Window | 2 of 5 | 14 | none |
| **Auction House** | Auction Prices (split out of Item Tooltips), Auction Totals, Quick Post, Recipe Shopping, Waylaid Crates (opens out: Bundle Costs, Auction House Category) | 3 of 5 | 7 and Auction Prices' | itemtooltip |
| **Mail** | new in 2.0.0: Express Clicks, Recipients, Select Mail, Mail Summary | off, 0 of 4 | 2 | window (Select Mail) |

## Map

World map, minimap, and getting around. 9 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| **World Map** | World Map (opens out: Coordinates, Game Icons, Zone Info, Unexplored Areas, Points of Interest), Hide Filter Reset | 2 of 2 | 82 | none |
| **Minimap** | Square Minimap, Hide Minimap Buttons | 0 of 2 | 9 | none |
| Townsfolk | itself | off | 18 | none |
| Quest Pins | itself, with Quest Objective Areas (new in 2.0.0) | off, 0 of 1 | 51 | none |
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
| **Chat Tools** | Chat Copy, Chat History, Chat Arrow Keys, Web Links | 3 of 4 | 3 | chat |
| **Chat Text** | Chat Levels, Short Channel Names, Chat Link Tooltips, Quest Links, Chat Filters, Mentions | 2 of 6 | 16 | chat |
| Chat Sounds | itself | off | 10 | none |
| Whisper Window | itself | off | 6 | chat |
| **Invites** | Party Invites (with its part Decline Other Invites), Whisper Invite, Auto Decline | 0 of 3 | 12 | none |

## Character

Your gear, spells, and professions. 9 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| Character Window | itself, with its part: Hit Cap | on | 11 | none |
| **Gear Warnings** | Durability Warning, Low Ammo Warning, Low Reagents Warning | 1 of 3 | 19 | frame |
| Smart Macros | itself, with its parts: Smart Buff, Health and Mana | off | 26 | frame |
| Talent Planner | itself | on | 3 | none |
| **Trainers** | Trainer Spells, Train All | 0 of 2 | 4 | none |
| Professions | itself, with its parts: Recipe Colors, Skill-Ups Left, Skill Bar, Crafting Costs, Unlearned Recipes | on | 25 | none |
| **Gathering** | Keep Tracking On, Gathering Skill Tooltips | 2 of 2 | 15 | itemtooltip |
| Fishing | itself, with its parts: Double-Click Cast, Fishing Mode Key | off | 12 | frame |
| **Enchanting** | Quick Disenchant, Auto Confirm | 0 of 2 | 5 | none |

## System

Forever++ itself, the game client, and the other addons beside it. 8 modules.

| Module | Parts (today's modules) | On by default | Options | Preview |
| --- | --- | --- | --- | --- |
| Minimap Button | itself | on | 10 | frame |
| Slash Commands | itself | on | 4 | none |
| Error Catcher | itself | on | 2 | none |
| Controller Mode | itself, with its page | off | 0 | none |
| Auto Screenshot | itself | off | 15 | none |
| **Small Helpers** | Auto Stow, Auto Release, Skip Cinematics, Auto Summon Companion, Talent Gear Sets, Follow Sound Device | 2 of 6 | 14 | none |
| **Compatible Addons** | Bag Addons, DungeonJournal, Forever Leveling BiS, OpenMap (World Map's Icons Across OpenMap's Map up to 1.10.0), Polestar, QuestieDB, Total RP 3 (all new in 2.0.0) | on, 5 of 7 | 12 | none |
| **API Compatibility** | Auctionator, Pawn, TomTom (all new in 2.0.0) | off, 0 of 3 | 0 | none |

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
- **A module's tool page** (Upgrade Arrows' Stat Weights, Gathering Map, Controller Mode, Console
  Variables, CPU Profiler, Debug) is on the Tools tab after the nine groups' (not a group of its
  own: no module's `group` is Tools), and no longer needs a sidebar entry that comes and goes with
  the module's switch. A Developer group page is listed there only while its module is on, so the
  Developer tab is where those modules are turned on; the others are always listed, each with its
  module's (or part's) checkbox a second time.

## The count

| Group | Modules | Of them new names | Today's modules inside |
| --- | --- | --- | --- |
| Interface | 9 | 5 | 26 |
| Units | 5 | 3 | 14 |
| Items | 7 | 6 | 24 |
| Map | 9 | 3 | 12 |
| Quests | 4 | 2 | 8 |
| Chat | 6 | 4 | 20 |
| Character | 9 | 4 | 13 |
| System | 8 | 1 | 10 |
| Developer | 4 | 0 | 4 |
| **All** | **61** | **28** | **131**, and the four Debug tools make 135 |

## What changed from the artifact's map

- **Layout Visibility** is new since the map was drawn. It goes in Hide and Fade: it works through
  Hide Bag and Menu Bars and Hide Unit Frames, and as parts of one module they can share code,
  where as separate modules they couldn't reach into each other.
- **Fade Action Bars** is new since then too, and goes in Hide and Fade as a part: Interface holds
  its nine modules already, and it fades the bars through the one fader Layout Visibility's Action
  Bar 1 uses, so the two agree on a bar both fade.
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

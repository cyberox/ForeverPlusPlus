# Previews for the 2.0 Settings page

What each module and part shows in the preview shelf: what exists today, what it should become,
and which pieces can be shared. Notes to build from, not a spec: a preview can be used as it is,
reused under another part, or taken apart for its pieces.

Nothing new here is built. Today's previews are (`Lib/Previews.lua`), and the "Today" column says
which stage each module already draws on. The kinds and the "what makes it hard" notes come from
the Preview tab of the Forever++ Settings Layouts artifact
(https://claude.ai/artifact/RBY2tHRTtEy7En3aL3UcQm). [settings-layout.md](settings-layout.md) has
where the shelf sits; [settings-groups.md](settings-groups.md) has the modules and parts.

## The shelf

One slot at the top of a module's page (or at its side, in our window). It holds one of four
things, and is absent when there's none:

| Kind | What the shelf shows | For |
| --- | --- | --- |
| **Stage** | A look-alike of one of Blizzard's frames with made-up content, which the module's own code draws on. Changing an option redraws it at once. | Anything that changes how a thing looks. |
| **Show Me** | A locator (a small picture of the screen with the thing's place lit) and a Show Me button that closes Settings and lights the real thing on screen for a few seconds. | Something on the player's own screen that a look-alike would only copy badly. |
| **What Happens** | A strip: When (what the player does), Then (what the module does), and the chat line it prints, with made-up numbers. | Automatic modules, with nothing to look at. |
| **None** | No shelf. | A tool page, or something the client draws in the world. |

A part can have both a stage and Show Me: the stage is the shelf, and Show Me is a button on it.

**Rules**

- A stage is drawn by the module's real drawing code on sample frames, never by a second copy of
  it. If the real code can't run on a sample (it needs a real unit, a secure button), the stage is
  a copy and says so in its tag.
- One shelf for a module page. With a part picked it shows that part's; with none, the module's:
  every part's drawing on one shared stage where they share one (all six item marks on one bag).
- Hold to Compare shows the stage with the module off.
- A stage never needs the real thing to be on screen, in a group, at a merchant, or in combat.

## Pieces to share

**Stages that exist today**

| Stage | Looks like | Draws on it today | Can also serve |
| --- | --- | --- | --- |
| `bag` | A row of item buttons, mixed quality and kinds | The six item marks | Best Quest Reward (a quest's reward choices are item buttons), Bag Slot Counter's count, Delete Junk for Loot (a full bag), Character Window's item level and enchant marks |
| `actionbar` | A row of action buttons | Action Bar Colors, Keybind Text, Spell Ranks, Cooldown Numbers | Smart Macros' buttons, Fishing's button, Quest Item Button, Quick Disenchant's button, Layout Visibility's fading bar |
| `buffs` | A row of buff icons with timers | Buff Timers | Smart Buff's missing-buff reminder |
| `nameplate` | Nine plates: enemy, elite, rare, boss, caster, quest mob, friendly player, hurt player, friendly NPC | Six of the seven nameplate parts | Target Markers (a mark over a plate), Class Colors' name colors |
| `chat` | A chat window with tabs, lines, buttons, and an edit box | Twelve chat parts | Loot Log's lines, the What Happens strip's chat line, Chat Sounds (a line arriving) |
| `questtracker` | The objective tracker with a few quests | Quest Tracker, Quest Details (Forever Quest Icons) | Quest Item Button beside a quest, Quest Reputation's line, Recipe tracking |
| `statusbar` | The XP and reputation bars | XP Bar Text, Reputation Bar Text | Nothing else yet |
| `unitframes` | Player, target, and party frames | Class Colors, Druid Mana Bar, Party Frame Text, Portrait Dragons | Hide Unit Frames, Click Cast Exceptions (which frames are left out), Layout Visibility |
| `unittooltip` | A real tooltip the game fills in for a unit | Tooltips | Quest Pins' and Townsfolk's NPC lines, Quest Nameplates' counts |
| `itemtooltip` | A real tooltip the game fills in for an item | Item Tooltips, Waylaid Crates, Gathering Skill Tooltips | Auction Prices, Disenchant Icons' value, Upgrade Arrows' score line |
| `frame` | A second one of a frame the module puts on screen itself | Nineteen modules with a box, bar, or button of their own | Any new frame of ours |

**Stages to build**

| Stage | Looks like | For | Notes |
| --- | --- | --- | --- |
| `worldmap` | A small zone map with land, a player arrow, and a coordinates line | World Map's five parts, Townsfolk, Quest Pins, Gathering Map | The biggest gap: 167 options have no preview today. Pins are `ns.MapPins` layers, which can draw on any canvas given a size. |
| `minimap` | A round minimap with its buttons and ring | Square Minimap, Hide Minimap Buttons, Minimap Button, Keep Tracking On | Eleven border choices nobody can pick blind: the stage is what makes that dropdown usable. |
| `window` | A plain Blizzard window with a title and a list of rows | Professions (recipe rows), Trainers, Vendors (a merchant page), Auction House, Character Window, Talent Planner, AddOns List, Macro Icon Search | One stand-in for "a Blizzard window with rows", filled differently per module. Cheaper than a look-alike each. |
| `screen` | A sketch of the whole screen with each frame as a box | The locator for Show Me; Hide and Fade's checklist; Layout Visibility; Movable Windows | Not a stage modules draw on: a map of where things are. |

**Smaller pieces**

| Piece | What it is | Where it's used |
| --- | --- | --- |
| Item button | One icon in a quality border, from `bag` | Any stage that shows an item: loot rolls, quest rewards, merchant rows, auction rows |
| Plate | One nameplate, from `nameplate` | A single plate beside a single option |
| Chat line | One line in a channel's color | The What Happens strip; Loot Log; Chat Filters (a line struck out) |
| When and Then strip | Two strings and an arrow, with the chat line under it | Every automatic module |
| Locator | The `screen` sketch at thumbnail size, one box lit | Every Show Me |
| Compare | Hold to Compare, on any stage | Every stage |
| Situations | A stage's switches: In Combat, Mouse Over, In a Group, Target Out of Range | Stages whose look depends on state. Exists today (`situations`). |
| Sample item picker | Which item a live tooltip shows (`start = { item }`) | `itemtooltip`. Exists today. |
| Pick by Picture | A dropdown's choices drawn as small tiles | Look dropdowns only: minimap borders, mark styles, icon styles, corner positions |

**Already built for something else, and reusable**

| What | Where it is today | Reuse |
| --- | --- | --- |
| Edit Mode samples | Loot Log, Loot Rolls, Combat Alert, Flight Timer, Waypoints, Compass Bar, Quest Item Button, Movable Framerate, Low Ammo Warning, Smart Buff, Fishing | Each is already a made-up state of the real frame: the `frame` stage shows the same one. |
| Debug page previews | Preview Alerts, Preview Warning, Preview Flight, Preview Conversation, Preview Group and Friend Icons, Preview Quest Icons, Preview All Mobs As, Preview Combo Points, Test Error | Each fakes an event on the real frame. On the shelf it becomes a Play button; the Debug button can then go. |
| Screenshot scenes | `module.screenshot`: Minimap Button, Loot Log, Character Window, Talent Planner, Whisper Window | A scene sets up made-up content for a capture. The same setup can fill a stage. |
| Loot Rolls' example rolls | Its Edit Mode sample | The item marks already draw on them: proof a mark's code runs on a sample button. |

## Every module

**Today**: the stage it draws on now, or "none". **Kind** and **Shelf**: what it should show.
**Notes**: what makes it hard, and what to reuse.

### Interface

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Action Bars | Action Bar Colors | `actionbar` | Stage | A button out of range (red) and one unaffordable (blue) | Situation: Target Out of Range. |
| | Keybind Text | `actionbar` | Stage | Key labels at the chosen size and short form | All four parts on one row of buttons at once. |
| | Spell Ranks | `actionbar` | Stage | Rank numbers on the buttons | |
| | Cooldown Numbers | `actionbar` | Stage | A button mid-cooldown with its number | Needs a cooldown running: the sample starts one that loops. |
| XP and Reputation Bars | XP Bar Text | `statusbar` | Stage | The XP bar with our text; Solid Bar on or off | The bar slides when the text is wider than the shelf: fix by sizing at the final shelf width. |
| | Reputation Bar Text | `statusbar` | Stage | The same for a watched faction | Both bars on one stage, as today. |
| Hide and Fade | Hide Bag and Menu Bars | none | Show Me | Locator: the bags and micro menu lit | All nine parts share the `screen` sketch: each part's box dims as it is ticked, so the module's shelf is the whole checklist as a picture. |
| | Hide Stance Bar | none | Show Me | Locator: the stance bar | Classes with one only. |
| | Hide Unit Frames | none | Stage | `unitframes`, the picked frames faded | Could draw on the existing stage instead of the sketch. |
| | Hide Damage Meter | none | Show Me | Locator | The meter has to be shown to see anything. |
| | Hide Swing Timer | none | Show Me | Locator | Bars show only while swinging. |
| | Hide Zone Text | none | What Happens | When you cross into a zone, its name doesn't float up | |
| | Hide Error Messages | none | What Happens | When an ability fails, no red text or sound | A struck-out red line as the "then". |
| | Hide Beta Feedback | none | Show Me | Locator | Beta clients only. |
| | Layout Visibility | none | Stage | The `screen` sketch, one Edit Mode layout at a time, with what shows in it | The only part with a per-layout picker: a layout dropdown on the shelf. |
| Edit Mode | Dim Edit Mode Boxes | none | Stage | Two Edit Mode boxes at the chosen dim and glow | Only inside Edit Mode today; a pair of sample boxes is cheap. |
| | Shared Edit Mode Layout | none | What Happens | When you log in on another character, it switches to the shared layout | Prints a chat line. |
| | Movable Framerate | `frame` | Stage | The framerate text | Edit Mode sample exists. |
| Windows | Movable Windows | none | What Happens | When you drag a window's title, it moves and stays | A drag, not a look. The `screen` sketch could show the saved places. |
| | AddOns List | none | Stage | `window`: the list without headers, enabled first | Blizzard's window has to be open today. |
| | Local Time in Calendar | none | Stage | `window`: one calendar event in realm and local time | Shows nothing when the clocks agree: the sample makes them differ. |
| | Macro Icon Search | none | Stage | `window`: the icon picker with a search box | |
| Buff Timers | | `buffs` | Stage | Buff icons with clocks | Needs a timed buff: the sample has them. |
| Combat Alert | | `frame` | Stage | The floating text, with a Play button | Preview Alerts (Debug) becomes Play. |
| Currency Bar | | `frame` | Stage | The box with gold and currencies | |
| Text Style | | `frame` | Stage | One line in the chosen font, outline, and smoothing | Could show a strip of the other stages restyled, since it changes them all. |

### Units

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Unit Frames | Class Colors | `unitframes` | Stage | Names and bars in class color | Only your own class without a target: the sample has several. |
| | Druid Mana Bar | `unitframes` | Stage | The player frame in a form with its mana bar | Druids only; the sample pretends. |
| | Party Frame Text | `unitframes` | Stage | Party frames with health text | Party frames show only in a group. |
| | Portrait Dragons | `unitframes` | Stage | The player portrait with an elite or rare dragon | A Pick by Picture candidate. |
| | Click Cast Exceptions | none | Stage | `unitframes`, the excepted frames outlined | Invisible secure buttons in the game; an outline says which frames keep plain clicks. |
| Nameplates | Player Nameplates | `nameplate` | Stage | The friendly player plates as name-only labels | Label code needs a real unit: the stage feeds it a sample. Preview Group and Friend Icons (Debug) folds in as a situation. |
| | NPC Nameplates | `nameplate` | Stage | The friendly NPC plate with its title | |
| | Quest Nameplates | `nameplate` | Stage | Quest marks and counts on three plates | Preview Quest Icons (Debug) folds in. |
| | Nameplate Colors | `nameplate` | Stage | Plates recolored by kind | Preview All Mobs As (Debug) becomes a dropdown on the shelf. |
| | Nameplate Combo Points | `nameplate` | Stage | Points over the target's plate | Preview Combo Points (Debug) becomes a stepper. |
| | Nameplate Highlight | `nameplate` | Stage | The hovered and targeted plates | Situations: Mouse Over. A click on a plate targets it. |
| | Dungeon Nameplates | none | Stage | The enemy plates in the game's Simplified form | Only inside a dungeon in the game: a situation, In a Dungeon. Needs a simplified plate sample. |
| Tooltips | | `unittooltip` | Stage | A live unit tooltip | Inspect lines need another player: the sample unit is the player. Pick the unit kind on the shelf. |
| Target Markers | | `frame` | Stage | The ring of marks | The ring is secure; the preview is a copy and should say so. |

### Items

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Item Marks | Already Known | `bag` | Stage | A check or tint on known recipes | All six on one bag. Reads the real item's tooltip, so the sample forces the answer. |
| | Appearance Icons | `bag` | Stage | The appearance icon on uncollected looks | |
| | Item Levels | `bag` | Stage | Levels in a corner, colored by quality | |
| | Disenchant Icons | `bag` | Stage | The disenchant mark and value | On an Enchanter by default: the sample shows it for anyone. |
| | Upgrade Arrows | `bag` | Stage | Up arrows on upgrades | The score depends on what's worn: the sample fixes a worn set. Its stat weights page opens from a button. |
| | Unusable Items Tint | `bag` | Stage | A red tint on what the character can't use | |
| Item Tooltips | (its ten parts) | `itemtooltip` | Stage | A live item tooltip, the item picked on the shelf | One tooltip for all parts; each part's lines glow when that part is picked. Quest and count lines need real data: the picker offers items that have it. |
| Bags | Bag Slot Counter | `frame` | Stage | The free-slot count on the bag button | Bag bar is hidden with a controller. |
| | Auto Open Containers | none | What Happens | When a clam or lockbox lands in your bags, it opens | Chat line. |
| | Easy Delete | none | What Happens | When you destroy a good item, DELETE is typed for you | Could draw the popup with the word filled in. |
| | Delete Junk for Loot | none | Stage | `bag`, full, with the cheapest junk marked | Lives on the loot window with full bags. |
| | Auto Weapon Buff | none | What Happens | When you right-click a sharpening stone, it goes on your weapon | Secure overlays, nothing visible. |
| | Comprehend Scrolls | none | What Happens | When you right-click a scroll, Comprehend Scroll is cast on it | Mages only. |
| Loot | Loot Log | `frame` | Stage | The log with made-up loot, gold, and reputation | Edit Mode sample and screenshot scene exist. A Play button adds a line. |
| | Loot Rolls | `frame` | Stage | Two example rolls | Edit Mode example rolls exist; the item marks draw on them. |
| | Fast Loot | none | What Happens | When you loot with Auto Loot on, everything is taken at once | Needs something to loot. |
| Vendors | Auto Repair | none | What Happens | When you talk to a merchant who repairs, your gear is repaired | Chat line: "Repaired for 48s 20c." |
| | Auto Sell Junk | none | What Happens | When you talk to a merchant, gray items are sold | Chat line. Could use `bag` with the junk fading out. |
| | Bulk Buy | none | Stage | `window`: a merchant row and the quantity popup | Opens at a merchant. |
| | Wide Vendor Window | none | Stage | `window`: the merchant page at two widths | Applies at its next open. |
| Auction House | Auction Prices | `itemtooltip` | Stage | The price line on an item tooltip | Needs prices: the sample has made-up ones, with ages. |
| | Auction Totals | none | Stage | `window`: the auctions tab with the totals row | Auction house only. |
| | Quick Post | none | Stage | `window`: a bag item's Post button and its tooltip | The new three-group tooltip is the thing to show. |
| | Recipe Shopping | none | Stage | `window`: the side panel's list of materials | Needs tracked recipes: made-up. |
| | Waylaid Crates | `itemtooltip` | Stage | Bundle Costs on a crate's tooltip | Its other part is in the auction house: `window`. |

### Map

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| World Map | Coordinates | none | Stage | `worldmap` with the coordinate line | All six parts on one map. |
| | Game Icons | none | Stage | Blizzard's own icons at the chosen size | |
| | Zone Info | none | Stage | The zone's levels and fishing skill over the map | |
| | Unexplored Areas | none | Stage | Half the map revealed, tinted | |
| | Points of Interest | none | Stage | Dungeon, flight master, boat, and spirit healer icons | A legend of the icons would do where a map is too small. |
| | Hide Filter Reset | none | None | | Removes one button that is rarely there. |
| Minimap | Square Minimap | none | Stage | `minimap`, square, with the picked border | Pick by Picture for the borders. |
| | Hide Minimap Buttons | none | Stage | `minimap` with its buttons faded | Situation: Mouse Over. |
| Townsfolk | | none | Stage | `worldmap` with trainer and vendor icons | Needs QuestieDB: made-up spots. A legend of the kinds. |
| Quest Pins | | none | Stage | `worldmap` with ! pins in each kind's color | Needs QuestieDB. The colors are the options most worth seeing. |
| Gathering Map | | none | Stage | `worldmap` with herb and vein nodes | Shows only nodes you've found: made-up nodes. Its page opens from a button. |
| Waypoints | | `frame` | Stage | The arrow with distance and time | Edit Mode sample exists. |
| Compass Bar | | `frame` | Stage | The bar with markers | Wide: on top, at the shelf's full width. |
| Flight Timer | | `frame` | Stage | The timer mid-flight | Preview Flight (Debug) becomes Play. |
| Mounts | Auto Dismount | none | What Happens | When you cast or talk while mounted, you dismount | |
| | Mount Speed Gear | none | What Happens | When you mount, your riding gear goes on; off again on foot | Could show the two item buttons swapping. |

### Quests

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Quest Tracker | | `questtracker` | Stage | The tracker with zones, levels, and fonts | Tall: 41 options and the biggest stage. At the side in our window; scaled on top. Fading is only in combat: a situation. |
| Quest Details | Forever Quest Icons | `questtracker` | Stage | Quest names with the Forever icon | Also in the quest log and at quest givers: `window` rows would show those. |
| | Quest Levels | `questtracker` | Stage | Levels before names | |
| | Gray Quest Icons | `questtracker` | Stage | The gray ! of a trivial quest | |
| | Best Quest Reward | none | Stage | `bag`: three reward choices, the best marked | Needs a quest with a choice: made-up. |
| | Quest Reputation | none | Stage | `window`: a quest's rewards with the reputation line | |
| | Quest Item Sparkles | none | None | | The client draws the sparkle in the world. |
| Quest Item Button | | `frame` | Stage | The button with a quest item | Secure in the game; Edit Mode sample exists. |
| Quest Givers | Auto Quest | none | What Happens | When you talk to a quest giver, quests are taken and handed in | |
| | Auto Gossip | none | What Happens | When an NPC has one option, it's picked | |

### Chat

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Chat Window | Resizable Tabs, Hide Tabs, Combat Log Tab | `chat` | Stage | The tab row at its sizes | A drag in the game; the sample shows the result. |
| | Chat Buttons on Every Tab, Hide Chat Buttons, Social Button | `chat` | Stage | The button column | Situation: Mouse Over. |
| | Edit Box on Top, Undimmed Edit Box | `chat` | Stage | The edit box above the window, lit | Shows only while typing: the sample is always typing. |
| | Chat Border | `chat` | Stage | The border and background | |
| | Chat Font | `chat` | Stage | Lines in the chosen font and size | |
| | Keep Chat Visible | none | Stage | `chat`, old lines not faded | Situation: After a While. |
| | Chat Toggle | `chat` | Stage | The window hidden and shown by its button | |
| Chat Tools | Chat Copy | `chat` | Stage | Timestamps to click, and the copy window | |
| | Chat History | none | What Happens | When you log in, the lines from before are back | Could draw the divider line in `chat`. |
| | Chat Arrow Keys | none | What Happens | When you press Up in the edit box, your last message is back | |
| Chat Text | Chat Levels | `chat` | Stage | Levels beside names | All five on the same lines. |
| | Short Channel Names | `chat` | Stage | "[G]" for "[Guild]" | |
| | Chat Link Tooltips | none | Stage | `chat` with a tooltip over a link | Situation: Mouse Over. |
| | Quest Links | `chat` | Stage | A plain quest name made a link | |
| | Chat Filters | `chat` | Stage | The lines it removes, struck out | |
| Chat Sounds | | none | What Happens | When a guild or party line arrives, a sound plays | Picking a sound already plays it. A Play button per kind. |
| Whisper Window | | `chat` | Stage | A conversation in its own window | Preview Conversation (Debug) and a screenshot scene exist: use the real window as a `frame` stage. |
| Invites | Party Invites | none | What Happens | When a friend invites you, it's accepted | Needs another player. Chat line. |
| | Whisper Invite | none | What Happens | When someone whispers "inv", they're invited | Chat line. |
| | Auto Decline | none | What Happens | When a duel request arrives, it's declined | Chat line. |

### Character

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Character Window | | none | Stage | `window`: the paper doll's slots with durability bars and levels | Side tabs and title need the real window. Screenshot scenes exist. |
| Gear Warnings | Durability Warning | `frame` | Stage | The warning, with Play | Preview Warning (Debug) becomes Play. |
| | Low Ammo Warning | `frame` | Stage | The warning, with Play | Edit Mode sample exists. |
| Smart Macros | Smart Buff | `frame` | Stage | The reminder button | Macros can't change in combat: a notice, not a preview. |
| | Health and Mana | none | What Happens | When you press the macro, it uses the best potion or food you have | Could list the plan: in combat this, out of combat that. |
| Talent Planner | | none | Stage | `window`: a tree with a planned order | Needs the tree data. Screenshot scene exists. |
| Trainers | Trainer Spells | none | Stage | `window`: the list beside the spellbook | |
| | Train All | none | Stage | `window`: the trainer window with its button | Trainer window only. |
| Professions | (its five parts) | none | Stage | `window`: recipe rows with colors, skill-ups, the skill bar, and costs | Needs real recipes: made-up rows. One list shows all five parts. |
| Gathering | Keep Tracking On | none | What Happens | When you log in or die, your tracking is back on | Chat line. Could use `minimap`'s tracking icon. |
| | Gathering Skill Tooltips | `itemtooltip` | Stage | A node's tooltip with the skill it needs | Mostly world objects under the mouse: the sample is a made-up node tooltip. |
| Fishing | Double-Click Cast, Fishing Mode Key | `frame` | Stage | The fishing button, lit while in fishing mode | Needs a pole and water in the game. |
| Enchanting | Quick Disenchant | none | Stage | `actionbar`-style button with the item it would take | Secure button. |
| | Auto Confirm | none | What Happens | When an enchant would replace another, Yes is answered | |

### System

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Minimap Button | | `frame` | Stage | The button and its menu of quick toggles | Screenshot scene exists. `minimap` would show it in place. |
| Slash Commands | | none | What Happens | When you type `/rl`, the interface reloads | A short list of the commands is more use than a strip. |
| Error Catcher | | none | Stage | Its window with one made-up error | Test Error (Debug) becomes Play. |
| Controller Mode | | none | None | | Happens at login; its page is the thing. |
| Auto Screenshot | | none | What Happens | When you level up or loot an epic, a screenshot is taken | Chat line. |
| Small Helpers | Auto Stow | none | What Happens | When your weapons are out a few seconds out of combat, they're put away | |
| | Auto Release | none | What Happens | When you die in a battleground, your spirit is released | Chat line. |
| | Skip Cinematics | none | What Happens | When a cinematic starts, it's skipped | Chat line. |
| | Auto Summon Companion | none | What Happens | When no pet is out, one is summoned | |
| | Follow Sound Device | none | What Happens | When you plug in headphones, the game's sound follows | Nothing to see or read. |

### Developer

| Module | Part | Today | Kind | Shelf | Notes |
| --- | --- | --- | --- | --- | --- |
| Console Variables | | none | None | | It is a page. |
| CPU Profiler | | none | None | | It is a page. |
| Taint Watcher | | none | What Happens | When an addon writes one of Blizzard's values, it's listed | Chat line. |
| Debug | | none | None | | It is a page. |

## The count

| Kind | Parts and modules |
| --- | --- |
| Stage, on a stage that exists | about 70 |
| Stage, on one to build (`worldmap`, `minimap`, `window`, `screen`) | about 30 |
| Show Me | 5 |
| What Happens | about 30 |
| None | 6 |

## Order to build them in

1. **Size what exists to the final shelf**, once the page's width is settled: about 70 previews are
   already drawn and only need to fit.
2. **The When and Then strip**: about 30 automatic parts get a shelf for the cost of two strings
   each (six languages). The cheapest gain there is.
3. **`worldmap`**: one stage covers World Map, Townsfolk, Quest Pins, and Gathering Map, which have
   167 options and no preview at all.
4. **`screen` and the locator**: gives Hide and Fade, Layout Visibility, and every Show Me a
   picture.
5. **`minimap`**, with Pick by Picture for its borders.
6. **`window`**, filled one module at a time, starting with Professions and Vendors.
7. **Play buttons** from the Debug page's preview buttons, removing each Debug button as it moves.

Steps 1 and 2 are in 2.0.0. The rest can follow in 2.x: the shelf is built to be empty or text
until a stage arrives, so nothing has to be redesigned as they do.

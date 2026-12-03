# The 2.0 Settings layout

How the 2.0 Settings page is laid out: design F1 ("Two Columns and a Shelf") with a Home tab like
F3 ("Home First"), from the Forever++ Settings Layouts artifact
(https://claude.ai/artifact/RBY2tHRTtEy7En3aL3UcQm). One page, drawn by the same code in three
forms: inside Blizzard's Settings panel, in a window of our own, and that window driven by a
controller.

Built so far: the page in Blizzard's panel (`Settings/Page.lua`) with Home, Favorites, the What's New tour, and the state
chips, without the shelf's fixed height; and the window (`Settings/Window.lua`) as the same page at
its own sizes with the rail of part names, without the shelf at the side, Home's columns, and its own Profiles,
Changelog, and About. The controller form is not built. [settings-groups.md](settings-groups.md) says what goes on the page,
[settings-previews.md](settings-previews.md) what each preview shows, and `plan.md` (repo root) the
order of work. Sizes are in game units, taken from the mock-ups, and are to be checked in game.

## The parts of the page

```
+----------------------------------------------------------------------------+
| TABS      Home | Interface | Units | Items | Map | ...            [Search] |
+----------------------+-----------------------------------------------------+
| LIST                 | PAGE                                                |
|                      |  HEAD     title, count, On This Page, Defaults      |
| module               |  ABOUT    description, notices                      |
|   part               |  SHELF    the preview                               |
|   part               |  BANDS    one per part, its options under headers   |
| module               |           (scrolls)                                 |
| module               |                                                     |
+----------------------+-----------------------------------------------------+
```

| Piece | What it is |
| --- | --- |
| Tabs | Home, then the nine groups. One row, never wrapping. A search box at its right end. |
| List | The picked group's modules, four to nine of them, so it never scrolls. The picked module's parts open under it. |
| Page | The picked module: head, about, shelf, then a band for each part. Only the bands scroll. |

There is no third column. Groups are the tab row, so the list and the page share the whole width.

## In Blizzard's panel

The canvas Blizzard gives a category is about 668 wide and 618 tall.

```
 Options                                                                    [X]
 [Game][AddOns]                                         [ Search            ]
+--------------+--------------------------------------------------------------+
| Auctionator  | [Home][Interface][Units][Items][Map][Quests][Chat]  [Search ]|
| BugSack      |      [Character][System][Developer]                          |
| Forever++    |----------------------+---------------------------------------|
|   Profiles   | [x] Item Marks * 6/6 | [x] Item Marks  6 of 6 on             |
|   Changelog  |   [x] Already Known  |            [On This Page v] [Defaults]|
|   About      |   [x] Appearance Ic. | 6 parts, each turned on by itself: ...|
| QuestieDB    |   [x] Item Levels    | +-----------------------------------+ |
|              |   [x] Disenchant Ic. | | A quick guide, not a sim: tune... | |
|              |   [x] Upgrade Arrows | +-----------------------------------+ |
|              |   [x] Unusable Items | +- Sample, drawn by the module ----+ |
|              | [x] Item Tooltips 7/11| | Sample Bag                 7 / 16 | |
|              | [x] Bags *       2/6 | | [ic][ic][ic][ic][ic][ic][ic][ic]  | |
|              | [x] Loot         1/3 | +-----------------------------------+ |
|              | [x] Vendors      3/4 | [x] Already Known         10 options ^|
|              | [x] Auction House 2/5|   Mark                               ||
|              |                      |   Mark Style        [Green Check  v] ||
|              |                      |   Tint Color  NEW   [Green        v] ||
|              |                      |   Corner            [Bottom Left  v] ||
|              |                      |   Check Size        <--o------> 18 px||
|              |                      |   Show On                            ||
|              |                      |   Bags              [x]              v|
+--------------+----------------------+---------------------------------------+
                                                                      [Close]
```

| Measure | Units |
| --- | --- |
| Canvas | 668 wide |
| List | 196 wide |
| Page | 450 wide |
| An option's control column | 170 wide, at the page's right |
| Shelf | 116 tall, on top |
| A list row | 22 tall; a part's row 19 |
| An option row | 30 tall |

- The tab row is ours, drawn at the top of the canvas. Ten tabs are tight at 668: the mock-up fits
  them on one row at a small tab size. If a longer language doesn't fit, the row scrolls sideways;
  it never wraps to two.
- Blizzard's own search box, above, doesn't search our canvas. Ours is in the tab row.
- Under Forever++ in Blizzard's list: Profiles, Changelog, About. Tool pages aren't there any more.
- The page has no room for a rail of part names, so the head has an On This Page dropdown that
  scrolls to a part.

## In our own window

Opened by `/fpp` and the Minimap Button. The game menu's AddOns entry keeps opening Blizzard's
panel. Both can be open at once, and both redraw from the same data.

```
+-- Forever++ ----------------------------------------------------------------------------- [X] -+
| [Home][Interface][Units][Items][Map][Quests][Chat][Character][System][Developer]   [ Search   ]|
|------------------------+---------------------------------------------------+-------------------|
| [x] Item Marks  *  6/6 | [x] Item Marks   6 of 6 on    [Shelf on Top][Defaults] | On This Page |
|   [x] Already Known    | 6 parts, each turned on by itself: Already Known, ...  |  Already Known|
|   [x] Appearance Icons | +- notice ------------------------------------------+  |  Appearance   |
|   [x] Item Levels      | +---------------------------------------------------+  |  Item Levels  |
|   [x] Disenchant Icons | [x] Already Known                         10 options   |  Disenchant   |
|   [x] Upgrade Arrows   |   Mark                                                 |  Upgrade Arr. |
|   [x] Unusable Items   |   Mark Style                    [Green Check       v]  |  Unusable     |
| [x] Item Tooltips 7/11 |   Tint Color  NEW               [Green             v]  +---------------+
| [x] Bags  *       2/6  |   Corner                        [Bottom Left       v]  | SHELF (side)  |
| [x] Loot          1/3  |   Check Size                    <---o-------> 18 px    | Sample Bag    |
| [x] Vendors       3/4  |   Padding                       <-o---------> 1 px     | [ic][ic][ic]  |
| [x] Auction House 2/5  |   Show On                                              | [ic][ic][ic]  |
|                        |   Bags                          [x]                    | [Hold to      |
|                        |   Merchants                     [x]                    |   Compare]    |
+------------------------+--------------------------------------------------------+---------------+
```

| Measure | Units |
| --- | --- |
| Window | 1060 by 700, movable, closes on Escape |
| List | 250 wide |
| Control column | 190 wide |
| Shelf at the side | 300 wide, 200 tall, under the On This Page rail |
| Shelf on top | 150 tall, the full page width |

- The same three pieces as the panel. What the extra width buys: every tab at full size, a rail of
  part names beside the page in place of the dropdown, and the shelf at the side, so it takes no
  height from the options.
- Shelf on Top and Shelf at the Side is the player's choice, remembered. A wide preview (the status
  bars, the Compass Bar) reads better on top.
- Profiles, Changelog, and About have no sidebar here. They are reached from the Home tab's Profile
  block and two buttons in the window's title bar.

## With a controller

The window, at a larger row size, with one column in focus at a time.

```
+-- Forever++ ------------------------------------------------------------------------------+
| LB [Home][Interface][Units][ITEMS][Map][Quests][Chat][Character][System][Developer] RB     |
|------------------------------+------------------------------------------------------------|
| [ Search                   ] | [x] Item Marks   6 of 6 on                                 |
| [x] ITEM MARKS      *   6/6  | +- Sample Bag --------------------------------------------+ |
|   [x] Already Known          | | [ic][ic][ic][ic][ic][ic][ic][ic][ic][ic]                | |
|   [x] Appearance Icons       | +---------------------------------------------------------+ |
|   [x] Item Levels            | [x] Already Known                             10 options    |
|   ...                        |   Mark Style                       [Green Check        v]   |
| [x] Item Tooltips      7/11  |   Tint Color                       [Green              v]   |
| [x] Bags            *   2/6  |   Corner                           [Bottom Left        v]   |
|------------------------------+------------------------------------------------------------|
|        (D-pad) Move   (A) Select   (B) Back   (X) On or Off   (Y) Show Me                  |
|        (LB RB) Group  (LT RT) Part                                                         |
+--------------------------------------------------------------------------------------------+
```

| Button | Does |
| --- | --- |
| D-pad | Moves the focus inside the column in focus. Left and right change a slider or step between the list and the page. |
| A | In the list: opens the module's page and moves focus to it. On a row: toggles a checkbox, opens a dropdown, takes hold of a slider. |
| B | Back one level: page to list, list to tabs, tabs closes the window. |
| X | Turns the focused module or part on or off. On an option that's been changed: resets it. |
| Y | Show Me, where the module has one (see the previews doc). |
| LB, RB | The group before and after. |
| LT, RT | The part before and after, on the page. |

| Measure | Units |
| --- | --- |
| List | 290 wide |
| Control column | 210 wide |
| A list row | 34 tall; an option row 38 |
| Shelf | On top only: at this row size the side shelf leaves too little room for labels |

- The legend along the bottom is written with the player's own button art (`ns.Gamepad`).
- The pane follows focus: moving down the list shows each module's page without a press, so a
  player reads what a module is before opening it.
- A dropdown opens as our own list (`ns.Menus`), a popup as our own frame (`ns.Confirm`), as today.
- The search box is reached with the D-pad at the top of the list. There is no on-screen keyboard
  of ours: it uses the system's, where the client offers one.

## The list

```
 [x] Item Marks  *            6/6      <- module: checkbox, title, changed dot, parts on / parts
   [x] Already Known                   <- part: checkbox, title            (only under the picked module)
   [x] Appearance Icons  NEW
 [x] Item Tooltips            7/11
 [ ] Loot                     0/3      <- off: gray title, its parts unticked
 [L] Hide Beta Feedback                <- locked: a padlock for a checkbox
```

| Mark | Means |
| --- | --- |
| Checkbox on a module | Turns the whole module on or off. Off, its parts keep their own ticks and grey out. |
| Checkbox on a part | Turns that part on or off. |
| `6/6` | Parts on, of parts. A module with no parts shows nothing there. |
| Gold dot | Something in it differs from the profile's base (`ns.BaseValue`). |
| NEW | Added or changed in a version the player hasn't looked at. |
| Red title | `Problem()`: it's on and can't work. |
| Padlock | `locked`: the game broke it. |
| Not listed | `IsAvailable()` is false on this client. |

- A click on a module picks it and opens its parts. A click on a part scrolls the page to its band.
- Order: as [settings-groups.md](settings-groups.md) lists them, the most used first, not by
  alphabet. Parts in the order their bands show.
- A right click on a module: Add to Favorites, Reset to Defaults, Copy Link (a `/fpp` line).

## The page

```
 [x] Item Marks   6 of 6 on                    [On This Page v] [Defaults]     <- HEAD
 6 parts, each turned on by itself: Already Known, Appearance Icons, ...        <- description
 +--------------------------------------------------------------------------+
 | A quick guide, not a sim: tune the weights to how you play.       [Go to]|   <- notice
 +--------------------------------------------------------------------------+
 +- Sample, drawn by the module's own code ---------------------------------+
 | Sample Bag                                                         7 / 16|   <- SHELF
 | [ic][ic][ic][ic][ic][ic][ic][ic][ic][ic][ic]            [Hold to Compare]|
 +--------------------------------------------------------------------------+
 ============================================================================
 [x] Already Known                                               10 options     <- BAND (a part)
   Mark                                                                          <- section header
   Mark Style                                          [Green Check        v]
   Tint Color  NEW                                     [Green              v] (u)  <- (u) undo arrow
   Corner                                              [Bottom Left        v]
   Check Size                                          <---o--------> 18 px
     Padding                                           <-o----------> 1 px       <- nested (requires)
   Show On
   Bags                                                [x]
 [x] Appearance Icons                                            11 options     <- next band
```

| Piece | Rules |
| --- | --- |
| Head | The module's checkbox and title, "on of total" for its parts, On This Page (panel) or the rail (window), Defaults for this module. A module with a tool page has an Open button here. |
| Description | Four lines at most. For a merged module it names its parts. |
| Notices | The module's own, then any part's whose part is on. Gray rows, with a button or Go To. |
| Shelf | One preview: the picked part's when a part is picked, else the module's. Hold to Compare shows it with the module off. Absent when there's nothing to show. |
| Band | A part: its checkbox, title, option count. Its options under it, under the part's section headers. A part with no options is a band with its description as one line. |
| Options with no part | A module's own options come first, under an Options band, before the parts. |
| Option row | Label at the left, control in the control column, an undo arrow when it differs from the base. NEW after the label. A `requires` option is indented one step under what it needs. |
| Greyed out | Everything under a part that is off, and the whole page while the module is off. Still readable, still scrolls. |
| Conflict | A gray row under the option, as today. |
| Buttons | A part's `actions` at the bottom of its band; a module's at the bottom of the page. |

Only one module is on the page at a time. A seven-part module is a long page: the bands' headers
stay as the way around it, with On This Page or the rail.

## Home

The first tab. In Blizzard's panel its blocks fold, one or two open at a time:

```
 [ Search every module and option                         ]   [Tour What's New (7)]
 (-) You Changed (29)                                                    [Undo All]
     Watch Faction You Gain With                              [ ]               (u)
       Interface > XP and Reputation Bars > Reputation Bar Text
     Duration                                                 <-o-----> 2 Seconds(u)
       Interface > Combat Alert
     and 24 more
 (-) Browse the Nine Groups                                  32 of 57 modules on
     Interface    Bars, windows, and what's on screen               4 of 9 on  >
     Units        Unit frames, nameplates, and unit tooltips        3 of 4 on  >
     ...
 (+) New Since 1.10.0 (11)                                  Modules added or grown
 (+) Favorites (3)                             Nameplates, Quest Tracker, Item Marks
 (+) Profile and Presets                      Default, from Recommended Defaults
```

In our own window the same blocks sit in three columns, all open:

```
 [ Search every module and option                          ]        [Tour What's New (7)]
+--------------------------+----------------------------------------+---------------------+
| Browse                   | You Changed (29)            [Undo All] | New Since 1.10.0    |
|  Interface    4 of 9 on >|  Watch Faction You Gain With  [ ]  (u) |  [x] Trainer Spells |
|  Units        3 of 4 on >|    Interface > XP and Rep... > Rep...  |  [ ] Text Style     |
|  ...                     |  Duration             <-o--> 2 Sec (u) |  ...                |
| Profile and Presets      |  ...                         (scrolls) | Favorites           |
|  Profile   [Default    v]|                                        |  * Nameplates       |
|  Start From [Recommend v]|                                        |  * Quest Tracker    |
+--------------------------+----------------------------------------+---------------------+
```

| Block | What it does |
| --- | --- |
| Search | Over every module, part, and option, by name and description. Results are a mixed list: a module or part opens its page, an option shows with its control, so it can be changed in the results. Each has its path. |
| Tour What's New | Walks the modules and options marked NEW, one stop at a time, each stop the real page scrolled to the thing, with Next and Done. The number is the stops left. |
| You Changed | Every option that differs from the profile's base, with its path, its live control, and an undo arrow. Undo All asks first. Empty on a fresh install: it says "Everything is at its default." |
| Browse the Nine Groups | A row per group: name, blurb, modules on of modules. A click opens the tab. |
| New Since | Modules and parts added or grown since the release before, each with its checkbox. |
| Favorites | Modules and parts the player starred, each a jump to its page, with its checkbox. Kept with the profile. |
| Profile and Presets | The profile in use and what it's based on, both as dropdowns, and a button to the Profiles page for the rest. |

Settings opens on Home the first time, and after that on the tab and module the player last had.

## Search

- The box in the tab row searches as the Home one does, and shows results in the page's place,
  with the list dimmed. Escape, or emptying the box, goes back to where the player was.
- A result's path is Group > Module > Part.
- Two filter chips under the box, from design F4: **State** (All, On, Off, Changed, New) and
  **Kind** only if module kinds are ever written down. State is in 2.0; Kind is not.

## Opening at a place

`ns.OpenSettings(name, key)` opens the group's tab, picks the module, and scrolls to the part or
option, which glows for a moment. It takes a module's name from any release (through
`Store.MovedModule`), so a notice's Go To button, `/fpp <module>`, a Favorites row, a search
result, and a tour stop all use the one path. It opens our window, or Blizzard's panel when that is
what's already showing.

## What the three forms share, and what differs

| | Blizzard's panel | Our window | Controller |
| --- | --- | --- | --- |
| Drawn by | the same page code | the same | the same, larger rows |
| Tabs | small, in the canvas | full size | full size, LB and RB |
| Part names | On This Page dropdown | a rail beside the page | LT and RT |
| Shelf | on top, 116 tall | side or top, the player's choice | on top |
| Home | folding blocks | three columns | three columns, one in focus |
| Profiles, Changelog, About | Blizzard's sidebar | title bar and Home | title bar and Home |
| Opened by | the game menu's AddOns | `/fpp`, the Minimap Button | the same |

One renderer, three hosts. A row is drawn by one function that is given a width and a row size,
never by a second copy of the page for the window.

## Not decided here

- The window's own frame art (title bar, border): Blizzard's portrait or flat panel template, to
  pick in game.
- Whether Hold to Compare is a button or a three-way Off, On, Both switch on the shelf.
- How the tab row behaves in a language where ten tabs don't fit at 668.

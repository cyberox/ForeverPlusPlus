# The 2.0 Settings layout

How the 2.0 Settings page is laid out: design F1 ("Two Columns and a Shelf") with a Home tab like
F3 ("Home First"), from the Forever++ Settings Layouts artifact
(https://claude.ai/artifact/RBY2tHRTtEy7En3aL3UcQm). One page, drawn by the same code in three
forms: inside Blizzard's Settings panel, in a window of our own, and that window driven by a
controller.

Built so far: the page in Blizzard's panel (`Settings/Page.lua`) with the state chips, without the
shelf's fixed height; and the window (`Settings/Window.lua`) as the same page at its own sizes,
resized by its corner, with its own Profiles, Changelog, and About, and a tall preview beside the
options. The controller form is not built: it's the one part of this file that is still a plan.

**No On This Page.** The dropdown in the panel and the rail of part names in the window were built
and taken out on 2026-12-03: the list's rows under the picked module already lead to each part.
The diagrams and tables below that show either are from before that.

**No Home tab.** Home, Favorites, and the What's New tour were built and then taken out on
2026-12-03: the tabs are the nine groups, and since 2026-12-06 the Tools tab after them (every
tool page, see The Tools tab), and the diagrams below that still show a Home tab are from before
that. In the window, Profiles, Changelog, and About are three tabs at the right end
of the tab row, each opening its page inside the window, and the search box and the profile in use
are in the strip under the title. [settings-groups.md](settings-groups.md) says what goes on the page.
Sizes are in game units, taken from the mock-ups, and are to be checked in game.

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
| Shelf at the side | As built: 360 wide, the pane's height, for a tall preview while the options keep 400 |
| Shelf on top | As built: as tall as its stage, the full page width, for a short preview |

- The same three pieces as the panel. What the extra width buys: every tab at full size, a rail of
  part names beside the page in place of the dropdown, and the shelf at the side, so it takes no
  height from the options.
- As built, the page picks: a tall preview (the quest tracker, a tooltip, the chat window, the unit
  frames, the nameplates, the loot frames) goes at the side where there's room, and so does any
  other that fits the column at four fifths of its size or more (a window, the minimap, the map).
  Only one too wide for that (the action bar) stays on top. It isn't the player's choice;
  [settings.md](settings.md) has the rule.
- The page's one place holds only the whole page's previews (`Previews.Places`): the module's own,
  and a stage more than one of its parts paints. Where there's more than one, a tab each over it,
  named for what the sample is (`Previews.TabOf`: the preview's `tab`, else its stage's: Quest
  Tracker, Quest Givers, Unit Frames), else for the module. The one picked shows, for the session,
  and going to a part shows the one it draws on.
- A part's sample that is its alone (a stage only it paints on this page, or a frame of its own:
  Vendors' Bulk Buy popup, Hide Unit Frames' frames beside Hide and Fade's sketch) is in its band,
  between its notices and its options, at the band's width, and scrolls away with them: a sample
  at the top of a page belongs to the whole page, never to one part. Since 2026-12-06, from a
  player's report of Bulk Buy's popup over Vendors' repair and junk options. Every part's sample
  in its band, on a stage they all share, made a page of boxes: those stay one at the top.
- Profiles, Changelog, and About have no sidebar here. They are three tabs at the right end of the
  tab row, and each opens its page inside the window.
- The search box is in the strip under the window's title, at its right, with the profile in use at
  its left.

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

- The legend along the bottom is written with the player's own button art (`ns.Gamepad`): D-pad
  moves, A selects, B goes back, X turns on or off (or resets an option), the bumpers change
  group, the triggers change part.
- The window only, while the controller interface is on (`ns.Gamepad.On`). Blizzard's panel has
  its own controller handling and is left alone. Sliders and dropdowns are worked by the D-pad;
  menus and popups go through `ns.Menus` and `ns.Confirm` as today.
- The pane follows focus: moving down the list shows each module's page without a press, so a
  player reads what a module is before opening it.
- A dropdown opens as our own list (`ns.Menus`), a popup as our own frame (`ns.Confirm`), as today.
- The search box is reached with the D-pad at the top of the list. There is no on-screen keyboard
  of ours: it uses the system's, where the client offers one.

## Blizzard's art

Since 2026-12-04 the page is drawn in Blizzard's own Settings panel art, from textures of ours
(never Blizzard's templates with their scripts), its layout as before. The atlas names are in
`SettingsKit.ART`, read from Mainline's source (Gethe/wow-ui-source, live) and not yet seen on
Forever; each is probed, with a plain drawing in its place where the client lacks it.

| Piece | Blizzard's | Without the atlas |
| --- | --- | --- |
| Group header over the list | `SettingsCategoryListHeaderTemplate`'s size and font (30 tall, `GameFontHighlightMedium`) over `Options_HorizontalDivider`. Not its plate, `Options_CategoryHeader_1`: in the Forever client that is a thin dark bar over the label | the label over a faint gold line |
| A module's row | `SettingsCategoryListButtonTemplate`: gold `GameFontNormal`, `Options_List_Active` picked, `Options_List_Hover` under the mouse, the `UI-MinusButton-UP` / `UI-PlusButton-UP` toggle | no highlight |
| A part's row | `GameFontHighlightSmall`, white, as Blizzard's subcategories | the same |
| Head | the title in `GameFontHighlightHuge`, `Options_HorizontalDivider` along the pane's top | a faint gold line |
| A part's band | `SettingsExpandableSectionTemplate`'s bar: `Options_ListExpand_Left`, `_Options_ListExpand_Middle`, `Options_ListExpand_Right` (folded) or `_Right_Expanded` (open), the three again in ADD at 0.4 under the mouse | the old faint line, the title white and large, the plus or minus at the right |
| An option's row | its name in gold `GameFontNormal`, a white wash at 0.1 under the mouse (`HoverBackgroundTemplate`) | the same (no atlas) |
| A tab | a 12 px `communities-icon-notification` dot at the label's top right while its group has something NEW | no dot |

## The list

```
 [ Items                         ]     <- the group's plate (Blizzard's category header)
 - [x] Item Marks  NEW         6/6     <- module: minus (parts listed), checkbox, gold title, parts on / parts
       [x] Already Known               <- part: checkbox, title  (only under the picked module, unfolded)
       [x] Appearance Icons  NEW
       [x] Upgrade Arrows
 + [x] Item Tooltips          7/11     <- plus: parts not listed
   [x] A Module                        <- no parts: no toggle, the same indent
 + [ ] Loot                    0/3     <- off: gray title, its parts unticked
   [L] Hide Beta Feedback              <- locked: a padlock for a checkbox
```

| Mark | Means |
| --- | --- |
| Checkbox on a module | Turns the whole module on or off. Off, its parts keep their own ticks and grey out. |
| Checkbox on a part | Turns that part on or off. |
| `6/6` | Parts on, of parts. A module with no parts shows nothing there. |
| NEW | Added or changed in a version the player hasn't looked at. |
| Red title | `Problem()`: it's on and can't work. |
| Padlock | `locked`: the game broke it. |
| Not listed | `IsAvailable()` is false on this client. |

- A click on a module picks it and opens its parts. A click on a part scrolls the page to its band.
- Tool pages aren't in a group's list: they are on the Tools tab (below), in the same rows. A row per page under its
  module was tried on 2026-12-06 and taken out the same day: still hard to find, since the player
  had to know which group and module a page was under.
- The minus folds the picked module's parts away; the plus, or a click on the module, lists them
  again. The plus on another module picks it. Session only, nothing saved.
- A search keeps the group's list dimmed under its results, so the plate keeps naming the group.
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
| Head | The module's checkbox and title (Blizzard's page title font), "on of total" for its parts, Defaults for this module, and Blizzard's divider under it. A module with a tool page has an Open Page button here, which opens it on the Tools tab. The Examples checkbox, the same on every module's head, shows or hides every page's previews and chat examples for the account: on the title's line in the window, on the line under it at the right in the panel. |
| Description | Four lines at most. For a merged module it names its parts. |
| Notices | The module's own, then any part's whose part is on. Gray rows, with a button or Go To. |
| Shelf | The whole page's preview (the module's own, or a stage every part with a preview paints), with a tab each where there's more than one. Hold to Compare shows it with the module off. Absent when there's nothing to show. A part's own sample is in its band instead. |
| Band | A part, as Blizzard's expand bar: its checkbox, gold title, NEW, option count toward the right, the arrow in the right cap, the undo arrow after the bar. Its options under it, under the part's section headers. A part with no options is a band with its description as one line. A click on the bar (not its controls) folds everything under it and opens it again, for the session; going to a place in a folded part opens it. |
| Options with no part | A module's own options come first, under an Options band, before the parts. |
| Option row | Label in gold at the left, control in the control column, an undo arrow when it differs from the base. NEW after the label. A `requires` option is indented one step under what it needs. A faint white wash across it while the mouse is over it or its control. |
| Greyed out | Everything under a part that is off, and the whole page while the module is off. Still readable, still scrolls. |
| Conflict | A gray row under the option, as today. |
| Buttons | A part's `actions` at the bottom of its band; a module's at the bottom of the page. |

Only one module is on the page at a time. A seven-part module is a long page: the bands' headers
stay as the way around it, with On This Page or the rail.

## The Tools tab

Every tool page (`BuildPage`) in one place, so Stat Weights is Settings, Tools, Stat Weights: a
tab after the nine groups' (in the window, before Profiles, Changelog, and About). Built on
2026-12-06; [settings.md](settings.md#tool-pages) has the rules. Not a group: it lists pages, not
modules, so the nine-modules rule, NEW, and the search's group chips don't reach it.

Which pages are listed (the maintainer's call, 2026-12-06): a Developer group page (Console
Variables, CPU Profiler, Debug) only while its module is on, since its module is turned on on the
Developer tab; every other page always, with a checkbox in its row that is its module's (or its
part's) own switch a second time.

In our window, the pages are a list in the list's place, in a group list's own rows, and the
picked one is beside it, filling the page's box and following the window as it's resized:

```
| [Interface][Units][Items][Map][Quests][Chat][Character][System][Developer][Tools]  [Profiles]... |
|------------------------+------------------------------------------------------------------------|
| [ Tools              ] | Stat Weights                       [Import][Export][x] Show All [Reset]|
|    [x] Stat Weights Upg| =======================================================================|
|    [x] Gathering Map   | Class [Warrior v]   Tree [Arms v]                                      |
|    [ ] Controller Mode | Strength            <------o-----> 1.00                                |
|        CPU Profiler    | Agility             <---o--------> 0.50                                |
|                        | ...                                                                    |
+------------------------+------------------------------------------------------------------------+
  ^ the rows of a group's list: the plus and minus's room, the checkbox (its module's, or its
    part's: ticking turns on what the page needs, unticking turns off the part, or the module),
    the name in gold (gray while it can't open), the owner's name small at the right where a
    module has its parts count. A Developer page has no checkbox, only its room, and is there
    only while its module is on (here CPU Profiler; Console Variables and Debug are off).
```

The page's title is on the line a module's title is on, its divider where a module's is, and its
rows start where a module's description does.

In Blizzard's panel the canvas hasn't the width for a list beside the page, so the pages are a
row of small tabs over the page instead (an equal share each where they don't all fit, the title
cut short, the whole of it in the tooltip). There's no room for a checkbox in a tab: a page that's
off says so in its place, with Turn On.

```
| [Interface][Units][Items][Map][Quests][Chat][Character][System][Developer][Tools] [Search  ] |
|---------------------------------------------------------------------------------------------|
|  Stat Weights | Gathering Map | Controller Mode | CPU Profiler                               |
|  ============                                                                               |
|  Stat Weights                                     [Import][Export][x] Show All [Reset]      |
|  ===========================================================================                |
|  Class [Warrior v]   Tree [Arms v]                                                          |
|  ...                                                                                        |
+---------------------------------------------------------------------------------------------+
```

A page whose module or part is off (not a Developer one, which isn't listed then) keeps its row
or tab, gray, its checkbox unticked, and in its place:

```
|  Stat Weights                                                                       |
|  ===========================================================================        |
|  To open this page, turn on Item Marks > Upgrade Arrows.                            |   <- gray
|  [Turn On]                                                                          |
```

- The tab opens on the page last picked this session, else the first that can open. A Developer
  page that's open when its module turns off gives way to the first.
- The tab shows only while it lists a page.
- Every way to a tool page lands here with it picked: Open Page in a module's head, the Open row
  under a part's band, a search result, `ns.OpenPage`, and the `/fpp` commands. A Developer page
  whose module is off isn't here: its module opens, on the Developer tab. No Back: a group's tab
  goes back to the module last picked in it.
- A search typed here shows its results in the page's place; clearing it comes back here.
- Ten tabs and the search box share the panel's tab row: where the labels don't fit at the form's
  room around them, that room shrinks to 6 each, then the search box narrows to 90, and only
  then does the row scroll.

## Home

Taken out on 2026-12-03, with Favorites and the What's New tour (git has them: `7f44d6af`,
`83b5cdd6`, `beba3183`). What Home listed is still reachable: the search's Changed and New chips
list what was changed and what's new, each with its control and undo, and the tabs are the groups.
Settings opens on the first module with something NEW, else on the tab and module the player last
had.

## Search

- The box in the tab row searches every module, part, and option by name and description, and
  every tool page by its title (with an Open button that opens it on the Tools tab), and
  shows results in the page's place, with the list dimmed. Escape, or emptying the box, goes back to where the player was.
- Results are grouped by where they are: a small heading per group, a bar per module with its
  parts and options found under it, and a chip per group with a result to narrow the list to it
  (`Model.SearchLayout`). A bar folds, and the module's name on it opens the module.
- Within that, best match first: a title that is the text, starts with it, or has a word starting
  with it, before one that only mentions it (`Model.NameRank`).
- Two filter chips under the box, from design F4: **State** (All, On, Off, Changed, New) and
  **Kind** only if module kinds are ever written down. State is in 2.0; Kind is not.

## Opening at a place

`ns.OpenSettings(name, key)` opens the group's tab, picks the module, and scrolls to the part or
option, which glows for a moment. It takes a module's name from any release (through
`Store.MovedModule`), so a notice's Go To button, `/fpp <module>`, and a search result all use
the one path. It opens our window, or Blizzard's panel when that is
what's already showing.

## What the three forms share, and what differs

| | Blizzard's panel | Our window | Controller |
| --- | --- | --- | --- |
| Drawn by | the same page code | the same | the same, larger rows |
| Tabs | small, in the canvas | full size | full size, LB and RB |
| Part names | On This Page dropdown | a rail beside the page | LT and RT |
| Shelf | on top, 116 tall | side or top, the player's choice | on top |
| Profiles, Changelog, About | Blizzard's sidebar | tabs at the right of the tab row | tabs at the right of the tab row |
| Opened by | the game menu's AddOns | `/fpp`, the Minimap Button | the same |

One renderer, three hosts. A row is drawn by one function that is given a width and a row size,
never by a second copy of the page for the window.

## Not decided here

- The window's own frame art (title bar, border): Blizzard's portrait or flat panel template, to
  pick in game.
- Whether Hold to Compare is a button or a three-way Off, On, Both switch on the shelf.
- How the tab row behaves in a language where ten tabs don't fit at 668.

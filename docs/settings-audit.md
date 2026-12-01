# Settings audit: look options across modules

A pass over every module's `module.options` (`Modules/**`) after the player request "standardize all our settings so all stuff added by the addon has the same options". It lists where the look options (text, boxes, icons, sizes, opacity) differ for the same kind of thing, ranked by how much fixing it helps players, and says what was done about each. The rules it measures against are in `AGENTS.md` (Settings) and [settings.md](settings.md).

Each item says what was done about it; the last section lists the commits and what's left to check in game.

## What was already the same

Most of the look options already came from one place before this pass:

- **Outline and Smooth Text**: every module that styles its own text offers them through `ns.Fonts.OutlineOption` and `SmoothOption` (20 modules), all defaulting to Global (Text Style).
- **Styled boxes**: every box of ours whose look the player sets (Smart Buff's Reminder Button, Flight Timer's bar, Loot Log, Currency Bar, Compass Bar's Frame background, Quest Tracker's background) has the same Border, Border Style, Border Size, and (but Quest Tracker) Background Opacity, through `ns.Frames`.
- **Icon buttons**: all three a module draws itself (Smart Buff's Reminder Button, Quest Item Button, Fishing Key's button) use `ns.IconStyle`'s Icon Style and Glow.
- **Marks on item buttons**: every mark's size is `ItemButtons.SizeOption` (8 to 32 px, step 2), and Character Window's item level text uses the same range.
- **World map icons**: every layer's size and opacity is `MapPins.SizeOption` and `OpacityOption`.
- **Sounds and skip keys**: every Sound dropdown is `ns.Sounds.Option`, every modifier key `ns.Keys.Option`.
- **Opacity sliders** all step by 5 and show a percent. Their ranges differ by purpose (Hide Unit Frames 0 to 90, Quest Tracker's Finished Opacity 10 to 80, Quest Pins' Faded Opacity 20 to 100), which is right: each stops where the thing would vanish or look unchanged.
- **Scale sliders** (Tooltips, Target Markers, Combo Points, Keybind Text, Party Frames, Player Portrait, Quest Nameplates, Waypoints' marker, Player Nameplates' icons, and every Edit Mode frame's) are all 50 to 200 percent in steps of 10, as `AGENTS.md`'s slider table says.

## What differs, most helpful first

1. **Loot Log draws text in a box of its own with no text options.** Every other frame of ours with text (Currency Bar, Flight Timer, Combat Alert, Compass Bar, Framerate) offers Outline and Smooth Text; Loot Log's lines couldn't follow Text Style's outline or Slug at all. *Done:* Outline and Smooth Text under Lines, Global by default, so its look is unchanged until the player picks.
2. **The Border checkbox's wording.** Every styled box nests Border Style under Border, so each passed `L.FRAMES_BORDER_ANY_DESC` by hand, and `FRAMES_BORDER_DESC` ("the thin border of the game's tooltips") was left saying something no box does any more. *Done:* `Frames.BorderOption` says it by itself, and the old string is gone from every language.
3. **Quest Tracker's box opacity was named "Opacity"**, where every other box calls the same slider "Background Opacity" with the same description. *Done:* it uses `Frames.BackgroundOption`'s name and description (same key, same 10 to 100 range, still in the Background checkbox's row), and its own two strings are gone from every language.
4. **The box options were written out by hand six times**, each wiring `requires`, `added`, `editMode`, and the Border description itself, so a box could easily miss one or nest it wrongly. *Done:* `ns.Frames.BoxOptions(prefix, extra)` returns the set, in the one order, with Border Style and Border Size nested under Border; all six modules use it, with the same keys as before.
5. **The Outline and Smooth Text pair was written out by hand in 20 modules**, each repeating the section, `requires`, and `added`. *Done:* `ns.Fonts.TextOptions(prefix, extra)` returns the pair; every one of them uses it, with the same keys as before. Text Style itself (whose Smooth Text is a checkbox, the Global everything else follows) and the nameplates' `PlateLabel.OutlineOption` (no Smooth Text) stay as they were.
6. **Size sliders and Edit Mode's scale repeated the same numbers in 13 places.** *Done:* `Frames.SCALE` holds 50 to 200 in steps of 10, `Frames.ScaleOption` makes a module's size slider from it (Tooltips, Target Markers, Combo Points, Keybind Text, Party Frames, Player Portrait's two, Quest Nameplates, Waypoints' marker, Player Nameplates' icons), and `EditMode.Scale` Edit Mode's slider and menu (`RegisterModule`, Smart Buff's Reminder Button, Movable Framerate). Border Size reads it too.
7. **Option lists couldn't hold a group.** *Done:* `ns.Options(list)` opens out a group (a list of options with no `key`, what the two helpers above return) in place, so a module writes `module.options = ns.Options({ ... })`; `part:AddOptions` does the same by itself.

Compass Bar's Outline and Smooth Text looked misplaced under Bar rather than its Marker Text section, but they style the bar's letters and numbers too, so Bar is right; left there.

## Left as they are, and why

- **Edit Mode or Settings for a box's look.** Currency Bar, Loot Log, and Flight Timer put their Border, Border Style, Border Size, and Background in Edit Mode, beside the frame; Compass Bar and Smart Buff (both with Edit Mode frames) keep theirs in Settings, and every module keeps Outline and Smooth Text in Settings. One rule would help (my suggestion: a frame of ours that's in Edit Mode keeps its box look there, its text look with Text Style in Settings). But Compass Bar's box options show only with its Frame background (`shown`), which Edit Mode's dialog can't do, and moving options between the two changes where players have learned to find them, so it wants the maintainer's call and a look in game first. Nothing about the saved values would change, so it needs no migration whenever it's done.
  - **Done (maintainer's call, 2026-11-30):** that rule (docs/settings.md, "Where a box's look goes"). Edit Mode's dialog now greys out an option whose `shown` is false, and takes a part's options (`EditMode.Settings(module, part)`), so Compass Bar's box options and Smart Buff's Background and box options moved into their frames' Edit Mode dialogs.
  - **Reversed (maintainer's call, 2026-11-30):** every option lives in Settings, "so people don't get confused and we can search for it" (the Settings panel's search finds only what's on a Settings page). Edit Mode only places and scales a frame: its dialog keeps the Scale slider and Reset To Default Position, and the same Scale is in Settings (`EditMode.ScaleOption`). The `editMode` option field, the dialog's settings rows, and `EditMode.Settings` are gone; a frame's layout and box options sit under one Frame header (`L.EDITMODE_SECTION`), and Compass Bar's box options stay beside its Background under Bar. Keys and defaults didn't change, so no migration.
- **Text size units.** Compass Bar's Marker Size (the markers and their text) is pixels (12 to 24), Bag Slot Counter's is a dropdown of the game's number fonts (Small, Normal, Large, Huge), Chat Font's is the chat's own sizes, and the rest are percents. Each follows a reason the slider table gives (pixels for our own frame of a known size, the game's own fonts kept native), and turning Bag Slot Counter's dropdown into a slider would need a migration for a released option and change its look between steps. Not worth it.
- **A Font dropdown on every module.** Only Text Style, Chat Font, and Quest Tracker have one. Every other module's text already follows Text Style's Font through Global, so adding a Font dropdown to 20 modules would add 20 rows most players never touch.
- **Scale and size names.** "Scale" (Tooltips), "Size" (Zone Info, Quest Nameplates, Combo Points), and "Ring Size", "Marker Size", "Icon Size", "Level Size" each say what they size, which beats one shared name. The three bare "Size" ones could say what (Zone Info's panel, the quest icon, the combo points), but that's rewording three strings in six languages for little; left.
- **Range outliers.** Zone Info's Size is 70 to 150 and Square Minimap's Border Size 50 to 150: both stop where the art or the map panel stops fitting, which needs checking in game before widening. Forever Quest Icons' 50 to 300 is a share of the text's size, as `settings.md` says.
- **Borders that aren't styled boxes.** Chat Border (Thin, Stone, Gold, with a color and fade, on Blizzard's chat windows), Square Minimap's Border (ten frame arts), Tooltips' border colors, and Disenchant Icons' ring are a different thing from a box of ours: art sets on Blizzard's frames or marks. `Frames.StyledBox` can't draw them.
- **Nameplates' Smooth Text.** Player and NPC Nameplates offer Outline (`PlateLabel.OutlineOption`, limited to the nameplate font's outlines) but no Smooth Text. Whether Slug works on Blizzard's nameplate fonts needs checking in game first.
- **A Scale on every Edit Mode frame.** Every frame registered with `EditMode.RegisterModule` already gets the 50 to 200 scale slider; the two registered by hand (Smart Buff's Reminder Button, Movable Framerate) give the same one. Nothing missing.
- **Opacity helper.** The opacity sliders already agree on step and format, and their ranges rightly differ, so a helper would only move the numbers.
  - **Done later (refactor/settings-helpers):** `Frames.OpacityOption(key, extra)`, 10 to 100 in steps of 5 with each module's own `min` or `max` passed in, so the step and format are written once. Every opacity slider uses it (`Frames.BackgroundOption` and `MapPins.OpacityOption` too), each keeping its range.
- **Unexplored Areas' Tint Strength steps by 10**, unlike the opacity sliders' 5, but it's how far the tint's color goes, not an opacity, and 10 steps is plenty for it.
- **The option helpers' own "copy `extra` onto the option" loops** (`Fonts`, `Frames`, `IconStyle`, `ItemButtons`, `MapPins`, `Sounds` each have one). One in Core would be tidier, but the offline specs load those Lib files without Core, so each would need it stubbed; five lines each wasn't worth that.
  - **Done later (refactor/settings-plumbing):** `ns.OptionWith` in `Lib/Options.lua`, the first Lib file and in the specs' Lib list, so no stub is needed; every helper uses it and takes `(key, extra)`.
- **Edit Mode's placement for text options**, and **migrations**: no option's key changed anywhere in this pass, so no saved choice moves and no migration step was needed.

## Commits

In order on `refactor/standardize-settings`, after this audit:

1. `feat(core)`: `Frames.BoxOptions` and `ns.Options`, the six styled boxes converted, Quest Tracker's Background Opacity name, and `FRAMES_BORDER_DESC`, `QUESTTRACKER_OPACITY`, and `QUESTTRACKER_OPACITY_DESC` dropped from every language.
2. `feat(core)`: `Fonts.TextOptions`, the 20 modules converted.
3. `feat(lootlog)`: Outline and Smooth Text for Loot Log.
4. `refactor(core)`: `Frames.SCALE`, `Frames.ScaleOption`, and `EditMode.Scale`, the size sliders and Edit Mode scales converted.

### Shared helpers (refactor/settings-helpers, step 2)

Pieces that were written out by hand in several modules, now one helper or string each. No option's key or default changed (Townsfolk's new Opacity is a new key, default 100), so no migration.

1. `Frames.OpacityOption`: the 17 opacity sliders written out by hand in ten modules, with `BackgroundOption` and `MapPins.OpacityOption` built on it, each keeping its range.
2. `MapPins.LayerOptions`: a map layer's checkbox, Icon Size, Opacity, and On Continent Maps, nested in that order (Quest Pins' two layers, Townsfolk, each Points of Interest kind, Gathering Map's world map). Townsfolk gained an Opacity. Quest Pins' Icon Size and Opacity, which its turn-ins follow too, now sit under Show Pins. Gathering Map's minimap Opacity uses `MapPins.OpacityOption`, and its own two strings are gone.
3. `ItemButtons.MarkOptions` and `MarkCorner`: a mark's Corner, size, and Padding under Mark (Already Known, Appearance Icons, Disenchant Icons, Item Levels, Spell Ranks, Upgrade Arrows), and the corner-conflict rows made from what each mark registers instead of four hand-written lists (Best Quest Reward too). Item Levels' Padding now follows its size, and its text options sit under Mark with it.
4. `ItemTooltip.AlignOption`: Item Tooltips' and Tooltips' Alignment, with one set of names. Flight Timer's Tooltip Line stays its own: three released choices that aren't right and inline.
5. `PlateLabel.SubtitleOptions`: Player Nameplates' guild line and NPC Nameplates' title line, each with its Color.
6. `Keys.Choices` and `Keys.Name`: the key lists Square Minimap, Zone Info, and the Minimap Button built by hand.
7. Shared strings: section headers (`SECTION_TOOLTIPS`, `_TEXT`, `_ICONS`, `_MINIMAP`, `_WORLDMAP`, `_CHAT`, `ICONMARK_SECTION_MARK`) for eleven module copies; no General headers (six modules); "Picking one plays it." added by `Sounds.Option` (Combat Alert now plays a picked sound, as the sentence says); `SWAP_CLICKS` for Quest Tracker's three rows and the Minimap Button (once "Click Opens Quick Toggles").

Left for later: "Tooltip" and "Icon" singular headers (Appearance Icons', Upgrade Arrows', Disenchant Icons', Quest Nameplates') read differently from the shared plural ones, so they wait for the naming step (done for the first three below); and a Name Colors header has no module that uses one yet.

What to check in game: each converted module's Settings rows show as before (same names, order, nesting, greyed out under the same checkboxes, NEW marks); Currency Bar's, Loot Log's, and Flight Timer's box options under Frame in Settings (since the reversal above); Compass Bar's box options still only with its Frame background; Loot Log's lines taking Outline and Smooth Text, and Text Style's Global, live; and every Edit Mode frame's scale slider and right-click menu.

### Names and order: Map, Quests, System, Units, Tools (refactor/settings-map-quests, steps 3 and 4)

Names, descriptions, order, sections, one category, and Debug placement. No option's key or default changed, so no migration.

Naming rules applied: a checkbox that shows a thing is named for the thing ("Show on X" only says where); inside a Hide module no "Hide" prefix; "Tooltip" gives our frame a tooltip, "Tooltip Line" adds a line to one; "Icon" picks which art, "Icon Shape" is Player Nameplates' Square/Round/Ring, "Icon Style" only `ns.IconStyle`'s; debug logging starts "Print", a preview "Preview"; a module's description starts with a verb.

Renamed:

- Units: Mob Type Nameplate Colors → Nameplate Colors; Show All Mobs As → Preview All Mobs As. Combo Points' Dot → Icon, Size → Point Size. Player Nameplates' Titles → Earned Titles, Icon Style → Icon Shape, Test Group and Friend Icons → Preview Group and Friend Icons, Show NPC/Player Plate Center → NPC/Player Plate Center Line. Druid Mana Bar's Show Text → Mana Text. Class Colors' Color header → Bars and Names. Party Frames' description.
- Quests: Quest Pins' Show Quest Pins → Quest Pins, Show Turn-In Pins → Turn-In Pins, Without Holding Shift → Details Without Shift, NPC Tooltips → NPC Tooltip Lines. Quest Nameplates' Show Completed → Completed Objectives, Show Count on Completed → Final Count, Size → Icon Size, Test Quest Icons → Preview Quest Icons, its Icon header → the shared Icons. Quest Item Button's Show Button → Button on Screen (the same name as Bag Slot Counter's Bag Button on Screen). Quest Item Button's and Gray Quest Icons' descriptions.
- Map: Zone Info's On Continent Maps → Zone Under the Cursor, Size → Panel Size. Waypoints' Show Quest Name → Quest Name, Show Time to Arrive → Time to Arrive, Show Tooltip → Arrow Tooltip. Flight Timer's Flight Map Tooltip → Flight Map Tooltip Line, Tooltip Line → Line Style, Test Flight → Preview Flight. Gathering Map's Icon Style → Icon, Log Gathers → Print Gathers. Compass Bar's and Townsfolk's descriptions.
- System: Hide Beta Feedback's Hide Tooltip Reminder → Tooltip Line, Hide Bug Report Button → Bug Report Button, Hide Quest Feedback → Quest Feedback Buttons. Minimap Button's and Keep Audio Synced's descriptions.

Moved:

- Player Nameplates' Name section split into Name (size, outline, titles, dimming, Total RP 3 names) and Name Colors (`L.SECTION_NAMECOLORS`, shared): Name Color first, then group, friends, recent allies, enemies, and Total RP 3 colors.
- Quest Pins: Icon Size and Opacity, which both layers use, first and nested under neither checkbox; each layer keeps its own On Continent Maps (`worldMap` is only the ! pins', `turnInsWorldMap` the ? pins'), so that one stays under Quest Pins. Check Reputation under Show Quests.
- Waypoints: Show As and Marker Size under a new Marker header. Compass Bar: Distance Text under Distance. Flight Timer: Outline and Smooth Text under Frame, after its Scale.
- Quest Nameplates' category: `units`, with the other nameplate modules.
- Debug page: Error Catcher's Taint Log (a `cvar` checkbox, under Diagnostics; its hint in the error window points there), and Taint Watcher's Other AddOns, Chat Messages, and List button, under its own title. Taint Watcher itself stays on the Modules page: unlike Self Test or Memory Test it keeps watching while on, so it needs its Enabled checkbox.

Looked at and left: Controller Mode's `gamepad` and `mkb` are headers on its own page, not options. Player Nameplates' Guild header is about the <Guild> line, not guildmates. Quest Tracker, Minimap Button, Square Minimap, and the World Map parts already follow the order rules.

What to check in game: Player Nameplates' Name and Name Colors headers, with Lighter Rogue Yellow and Total RP 3 Name Colors still showing only when they should; Quest Pins' Icon Size and Opacity above both layer checkboxes, greyed out only while the module is off, and still sizing both the ! and ? pins; Quest Nameplates under Units on the Modules page and in the Minimap Button's Customize menu; Waypoints' Marker header; Flight Timer's Outline and Smooth Text under Frame, greyed out while Timer Bar is off; and on the Debug page, Taint Log under Diagnostics following the CVar (set it, `/reload`, see it stay), and Taint Watcher's rows under its title, greyed out while it's off.

### Names and order (steps 3 and 4): Automation, Character, Chat, Interface, Items

Strings, order, sections, and one category only: no option's key or default changed, so no migration. The naming rules applied:

- **Tooltip** gives a frame of ours a tooltip; **Tooltip Line** adds a line to one. XP Bar Text's Detailed Tooltip and Loot Log's Tooltips are now Tooltip, as Reputation Bar Text's already was.
- A checkbox that shows a thing is named for the thing, and under a header that already says what's shown, by the bare noun: XP Bar Text's Percent, Rested XP, Quest XP, XP per Hour; Reputation Bar Text's Percent, Standing, Reputation per Hour. Always Show Text keeps its verb, since it says when, not what.
- Debug logging starts with Print: Auto Stow's Log Sheath State is Print Sheath Changes.
- Guildmates, not Guild: Auto Decline's Allow Friends and Guild is Except Friends and Guildmates. One that widens another says Too: Hide Swing Timer's Hunters Too (was Hide on Hunters), Auto Screenshot's Your Own Screenshots Too.
- Chat Messages keeps its name everywhere: Gathering Tracking's "Warning Messages" rename is gone (its description already says what it covers), and `GATHERINGTRACKING_CHAT` with it.
- Two rows don't share a name: Chat Font's slider is Size beside its Text Size checkbox (`CHATFONT_SIZE_SLIDER`); Character Window's Text Size is Item Level Size; Whisper Window's Opacity slider under its Opacity header is Standing Still, beside While Moving and In Combat.
- A name says what it picks: Hide Error Messages' Hide is Which Errors, Junk Delete Button's Button is Button Position, Upgrade Arrows' Threshold is Upgrade Threshold, Edit Mode Glow's Controls in Edit Mode is Edit Mode Controls, Smart Buff's Show Key is Key Label.
- Module descriptions start with a verb: Fishing Key, Macros, and Chat Arrow Keys reworded (README and description too, for Fishing Key). Ones that start with a clause before the verb ("When you mount up, put on ...") were left.
- Titles: Chat Tab Resizing is Resizable Chat Tabs.

Sections and order:

- Chat Messages last, under the shared Chat header where the module has other sections or more than five rows: Auto Screenshot (out of its general rows), Auto Decline, Mount Speed Gear, Gathering Tracking (whose Turn Back On and Say When Turned Back On now come before Swap).
- Reputation Bar Text has XP Bar Text's sections, Text and Bar and Tooltip, with Watch Faction You Gain With first; the header is a shared string now, `SECTION_BAR_TOOLTIP`, in place of `XPBARTEXT_SECTION_BAR`.
- New headers: Chat Filters' Game Messages over its six kinds of game noise; Character Window's Window over its first three rows; Tooltips' Health Bar, split from Behavior (Hide Health Bar, Health Text, If the Text Doesn't Fit, then the text's Outline and Smooth Text), Quest Lines staying under Behavior. Tooltips' Tidy is now Layout.
- Text options last in the section with that text's other look: Currency Bar's Outline and Smooth Text move under Frame, after Scale.
- Fishing Key's Show Button heads its Frame section, and is named Button on Screen like Quest Item Button's and Bag Slot Counter's.
- The singular headers are the shared plural ones: Appearance Icons' and Upgrade Arrows' Tooltip are Tooltips, Disenchant Icons' Icon is Icons (their own strings dropped in every language). Upgrade Arrows keeps Arrow.
- Gathering Skill Tooltips moves from Items to Character, beside Professions; its file stays in `Modules/Items/`.

Left, and why:

- **Movable Windows** (six dropdowns), **Chat Font** (five rows and a slider), **Chat Sounds** (four checkboxes, each with its Sound), **Spell Ranks** (its mark rows without a header, as `settings.md` says): more than five rows but each one thing; headers would split pairs or leave one row each.
- **Gathering Tracking's Say When Turned Back On** stays under Turn Back On, not Chat Messages: it prints whatever Chat Messages says (`ns.Print`, not `module:Print`), and a row can nest under only one option, so greying it with Chat Messages would show it off while it still prints.
- **Quest Item Button's Show Button** (Quests, not in this pass's folders) still sits with its general options above Frame, where Fishing Key's now heads Frame.
- Translations of reworded names were written for this pass and haven't been read by a native speaker.

What to check in game: every module above opens with the rows named and ordered as listed, nesting and greying as before; Tooltips' Health Text conflict row under Health Text, now with Hide Health Bar right above it (so no button); Gathering Skill Tooltips listed under Character; Resizable Chat Tabs sorting by its new title; and the Settings search finding the renamed rows.

### 2.0 before 2.0, phase 2b: Map, Quests, System, Units, Tools

The style rules (descriptions say what the player sees; slider stems "How solid X is. Lower lets Y show through." and "How big X is, compared with the game's own size."; "the game's" for settings and art; Title Case with small words lowercase; "Only" first, "Max" not "Most"; when dropdowns Always to Never, what dropdowns None, the game's own look Default or Default Spot; notices one sentence with a period, limits in a notice; Clear for saved data, Forget for what was learned about the world) applied to the modules in those folders. No option key, default, or module name changed, so no migration.

Titles (new title keys; the old `*_TITLE` strings stay for the changelog): Player Portrait → Portrait Dragons, Party Frames → Party Frame Text, Hide Player and Target Frames → Hide Unit Frames, Simplified Dungeon Nameplates → Dungeon Nameplates, Keep Audio Synced → Follow Sound Device.

Renamed:

- Map: Zone Under the Cursor → Zone under the Cursor; Fade With Distance → Fade with Distance; Tooltips Without a Dot → Tooltips without a Dot; Compass Bar's Selected Only → Only Selected (Quests and Distance Text); Flight Timer's Time After the Label → Time after the Label (and its Gray choice). Choices: Map From's The Game's Art → Default; Capital Cities' Blizzard → Default and Off → None; Square Minimap's Mail Icon Blizzard's Place → Default Spot; Zone Info's when dropdowns Off → Never (Territory keeps Off, its own string) and listed Always first; Compass Bar's Off → None. Buttons: Square Minimap's Day and Night Indicator Reset Position → Reset; Gathering Map's nodes Forget → Clear and Learned Herbs and Veins Clear → Forget, its page's Forget Spots → Clear Spots. Headers: Points of Interest's Cities and Travel → Cities and Travel, Other → Spirit Healers and Ley Lines.
- Quests: Current Zone Only → Only Current Zone; Items With No Known Place → Items with No Known Place; Details Without Shift → Details without Shift; Most Pins per Quest Giver → Max Pins per Quest Giver; Most Quests Listed → Max Quests Listed; Quest Nameplates' Own Only → Only Own. Buttons: Show Hidden Items and Show Hidden Pins → Show (their rows already say Hidden Items and Hidden Pins).
- Units: Names Only in Dungeons → Only Names in Dungeons; Target Level Size on Players Only → Target Level Size Only on Players; Mark What's Under the Mouse → Mark What's under the Mouse. Choices: Dragon's Off → None; Recent Allies' and the name colors' Off → None; Nameplate Colors' Off → None; Buffs' Blizzard's Spot → Default Spot.
- System: the Minimap Button's Reset Position → Reset.

Moved:

- World Map: Icons Across OpenMap's Map is the first row of Points of Interest (still World Map's own `openMap`, greyed with that part). Points of Interest's subsections: Dungeons and Raids; Cities (Capital Cities); Travel (flight masters, boats, zeppelins, tram, crossings, Click for Next Stop, Other Faction); Spirit Healers and Ley Lines.
- Zone Info: a Panel subsection over Position, Panel Size, Opacity, Fold Button, When Folded, Zone under the Cursor, Hide the Map's Zone Name, and Detail Key.
- Compass Bar: Bar keeps the dial (Field of View, Letters, Ticks, Degree Numbers, Heading) then Outline and Smooth Text; a new Background section holds Background, the box options, Opacity, and Fade Edges.
- Gathering Map: Share Nodes, Add Shared Nodes, Nodes in This Zone, All Nodes, and Learned Herbs and Veins left the Modules page for a Remembered Nodes block on its own page (the kind view); its Chat Messages moved under the shared Chat header.
- Debug page: Error Catcher's Test Error under Tools (was Previews); Taint Watcher's Found This Session under Diagnostics.
- Notices: Quest Tracker's five "Waits for combat to end." became one always-shown notice; Hide Unit Frames' Show When Hurt limit is a notice; Flight Timer's Sound in Background hint is a notice with a Turn On button, shown while Sound on Landing is on.

Left for later:

- Notices that should name the game's setting ("Enemy Nameplates is off.") need its GlobalStrings tag, and a new `[quotes]` tag needs the generator's download; these got their period only: Quest Nameplates' and Player Nameplates' enemy nameplates, Quest Pins' quest markers, Class Colors' three, the plates' and NPC Nameplates' Minions.
- The nameplates' three Before Name/After Name pairs (Level, Buffs, Player Nameplates' Icon Position) are one, `PLATES_BEFORE_NAME`/`_AFTER_NAME`, and stay apart from `POSITION_BEFORE_NAME`/`_AFTER_NAME`: that one is an item's name, a different word from a character's in Russian and Traditional Chinese. Quest Pins' ! layer checkbox is Available Quest Pins, no longer the module's own name.
- Module copies of shared labels for the Core.lua strings: Zone Info's eight positions and Square Minimap's four corners, the "Reset" button strings (`SQUAREMINIMAP_SUN_RESET`, `MINIMAPBUTTON_PLACE_RESET`), and the Default/Default Spot/None choices above.
- Long `[english]` descriptions (Gear Probe, Memory Test, Screenshots buttons) and the 3-sentence Slash Commands rows were left.

Translations of the changed strings were written for this pass by a model and haven't been read by a native speaker.

What to check in game: Points of Interest's four subsections and Icons Across OpenMap's Map at its top (with OpenMap installed); Zone Info's Panel header; Compass Bar's Background section, its box options still only with Frame; Gathering Map's page showing Remembered Nodes' five buttons in the kind view, each asking first where it did before, and nothing of them left on the Modules page; Flight Timer's Sound in Background notice (turn Sound on Landing on with the game's Sound in Background off); Quest Tracker's and Hide Unit Frames' new notices; the five new titles in the Modules list, the Minimap Button's Customize menu, and `/fpp`; and on the Debug page, Test Error under Tools and Found This Session under Diagnostics.

### Text style (2.0 before 2.0, phase 2a): Automation, Character, Chat, Interface, Items, and the shared pieces

The words of every row, measured against the Text style rules now in [settings.md](settings.md#text-style). The look stays the same, and no option's key or default changed but one (Auto Screenshot's `enabled`, approved), so no migration. Map, Quests, System, Units, and Tools are a parallel pass.

Shared pieces:

- **Positions:** `L.POSITION_TOPLEFT`, `_TOPRIGHT`, `_BOTTOMLEFT`, `_BOTTOMRIGHT`, `_TOP`, `_BOTTOM`, `_CENTER`, `_BEFORE_NAME`, `_AFTER_NAME`, `_DEFAULT` ("Default Spot") in `Locales/*/Core.lua`. Converted: every mark's Corner (`ItemButtons.CORNERS`), Bag Slot Counter's Text Position, Appearance Icons' Recipe Icon, Chat Link Tooltips' Position. Gone: `ICONMARK_CORNER_*`, `BAGSLOTCOUNTER_POSITION_*` (but `_DESC`), `APPEARANCEICONS_RECIPE_SPOT_BEFORE`/`_AFTER`, `CHATLINKTOOLTIPS_AT_DEFAULT`. Left for the other pass to convert: Zone Info's and Square Minimap's corner and side choices, and any "Usual Spot" or "Default Position" there. A side the set lacks (Left, Right) is added to it, not to a module.
- **Notices:** `L.NOTICE_OUT_OF_COMBAT` (Auto Weapon Buff, Comprehend Scrolls, Delete Junk for Loot) and `L.NOTICE_WAITS_COMBAT` (Mount Speed Gear, Party Invites) replace five copies. Every notice in scope ends with a period; a game setting that's off reads "<Setting> is off." (Auto Loot, Swing Timer, the game's buff durations); a dependency reads "Needs ..." (`L.AUCTIONPRICES_NEEDED`, shared by Quick Post's notice and Disenchant Icons' greyed-out option).
- **Go to:** a notice can give `goTo = { module, key }`; its button opens that module at the option, as a conflict row's does (Settings.lua, `goToModuleOption`). Used by Professions' Crafting Costs, Quick Post, and Waylaid Crates' Bundle Costs, toward Item Tooltips' Auction Prices.
- **Slider stems:** one mark size description, `L.ICONMARK_SIZE_DESC`, given by `ItemButtons.SizeOption` unless a module passes its own (six copies gone). Opacity descriptions in scope follow "How solid X is. Lower lets Y show through." (Background Opacity, Chat Border's two, Whisper Window's Standing Still, Box Opacity). The opacity and scale helpers don't append a tail: the other pass's modules pass whole descriptions, and a tail added for them would double theirs.
- `EDITMODE_SCALE_DESC`, `PROFILES_PRESET_DESC`, `PROFILES_EXPORT_DESC` shortened; the controller notices end with a period.

Titles (old title strings kept where `Changelog.lua` names them): Gathering Tracking → Keep Tracking On (`KEEPTRACKING_TITLE`), Macros → Smart Macros (`SMARTMACROS_TITLE`, ours, no longer `[game: MACROS]`), Edit Mode Glow → Dim Edit Mode Boxes (`DIMEDITMODE_TITLE`), Local Time → Local Time in Calendar (`LOCALCALENDAR_TITLE`), Junk Delete Button → Delete Junk for Loot (`DELETEJUNK_TITLE`). Upgrade Arrows' sidebar page is named for the module (`UPGRADEARROWS_PAGE_TITLE` gone).

Option names: Use Highest Rank → Highest Rank on Bars; Show Quest Levels → Quest Levels; Use Auctionator's Prices → Auctionator's Prices; List Vendor Materials → Vendor Materials; Show Downgrades → Downgrades; Show Scores → Scores; Glow Opacity → Box Opacity; Blizzard Default → Default (Tooltips' color choices); Upgrade Arrows' page button Defaults → Reset Weights. Debug previews: Test Warning, Test Chat, Test Conversation, Test Alerts → Preview Warning, Preview Chat Levels, Preview Conversation, Preview Alerts. Capitals only (short words lowercase): Swap between Them, Say when Turned Back On, Only out of Instances, Convert to Raid when Full, Equipping an Item that Binds, Skip without Asking, Warn when No Weapon Fits, Only when Worn, Warn when Broken, Green when Quests Level You, Chat Color while Typing, Scan when Opened, Only with Enchanting (both), Hide from List (both), Color when Low.

Sections moved:

- Smart Buff: a Group subsection (Buff Your Group, Group Buffs and its At slider), a Reminder Button subsection (the checkbox, Show When, Key Label, Dismiss For), then Frame (Scale, Icon Style, Glow, Background, box).
- Bag Slot Counter: its Controller Interface header is the shared Frame; Bag Button on Screen's description says it's for the controller interface.
- Upgrade Arrows: Downgrades into Arrow after the mark's Padding, Downgrade Corner nested under it with `requires` (was `shown`).
- Tooltips: the in-combat sentence of Level Line, Side Icon by Name, Hide Class Line, and Class and Side on One Row is one notice instead.
- Auto Open Containers: what it waits out is a notice, not its description.

Descriptions: every one the plan named, and the module descriptions it named, are one or two imperative sentences; more than sixty others in scope lost how-it-works or limit sentences. Left over 200 characters: notice tooltips (Quick Post's and Recipe Shopping's limits, Mount Speed Gear's wait, Fishing Key's combat and same-key notices, Skill Bar's estimate, Unlearned Recipes' limits), where that detail now belongs; Pair Short Lines, Auto Confirm, and Professions (each about 210 to 230, a list of what they do); and Whisper Window's preview row, which only a debugger reads.

Left, and why:

- **Chat Copy's and Whisper Window's "chat buttons are hidden" notices** have no go-to button: they fire when another addon hides Blizzard's chat buttons (`Chat.ButtonsHidden`), not for Chat Buttons' Hide Chat Buttons part, which only fades them. There's no option of ours to go to.
- **Opacity and scale tails in the helpers**: see Slider stems above.
- **Bulk Buy's, Auto Weapon Buff's, and Comprehend Scrolls' descriptions** keep the click that uses them ("Shift+click", "right-click"): it's the feature, written as prose, not a click hint.
- **New `[quotes]` tags** weren't added (buff durations has no tag in `GameText.lua`, and adding one needs the generator run): Buff Timers' notice says "The game's buff durations are off." in our own words.
- Translations were written for this pass by a model and haven't been read by a native speaker; German button text (Gewichte zurücksetzen) is the longest and the Reset Weights button was widened to 150 for it.

What to check in game: the Modules list sorting by the five new titles; Smart Buff's Group, Reminder Button, and Frame subsections, with Icon Style and Glow greyed out until Reminder Button is on; Upgrade Arrows' Downgrade Corner greyed out (not hidden) while Downgrades is off, its corner-conflict rows, its sidebar entry named Upgrade Arrows, and the Reset Weights button fitting its text in German and Russian; Bag Slot Counter's Frame header; the Go to Auction Prices button on Professions', Quick Post's, and Waylaid Crates' notices (with Auction Prices off) landing on Item Tooltips at that row; the Tooltips combat notice and Auto Open Containers' new notice; every corner and position dropdown reading as before; Auto Screenshot off on a fresh profile and still on for a player who had it on.

### Loose ends of 2a and 2b

Where the two passes met. No option key, default, or module name changed, so no migration.

- **Sidebar:** tool pages are the players' by title, then the Developer category's by title, then Debug, in every language (`SettingsKit.PageOrder`, checked in the `modules` spec). They were by category, then title, which put Debug before Taint Watcher in some languages.
- **Positions:** `L.POSITION_LEFT`, `_RIGHT`, and `_RESET` ("Reset", a moved thing put back) joined the shared set. Converted: Zone Info's eight positions (Top Center, Middle Left, Middle Right, Bottom Center became Top, Left, Right, Bottom), Square Minimap's Mail Icon corners and Default Spot, the Minimap Button's menu Left and Right, the nameplate buffs' Default Spot, and the Reset buttons of Square Minimap's day and night indicator, the Minimap Button, and Movable Windows. Kept: the nameplates' Before Name and After Name (`PLATES_LEVEL_*`, `PLATES_BUFFS_*`, `PLAYERNAMEPLATES_ICON_SIDE_*`), whose Russian and Traditional Chinese name a person where the shared one names an item, and Loot Rolls' grow Left and Right, a direction.
- **Names:** "Only" first in the choices 2a left (Only Guild Bank, Only Your Own Money, Only Minerals, Only Herbs, Only Friends, Only the Title Bar, Quest Nameplates' Only the Icon; their translations already read that way), and small words lowercase in Music Volume while Fishing, Confirm before Deleting, Only while Tracking, Hide when Empty, and Only the Button when Collapsed.
- **Docs:** AGENTS.md's list of module names that differ from their titles, checked against every module's title; settings.md and architecture.md lines naming old titles and places.

What to check in game: the sidebar's order in a language other than English (Debug last); Zone Info's Position dropdown; Square Minimap's Mail Icon choices; the Minimap Button's menu side; the three Reset buttons; the renamed choices.

### Text options sweep (1.11.0)

After a player asked why Professions has no Smooth Text: every module and Lib file that draws text of its own was looked at for the shared Outline and Smooth Text pair (`Fonts.TextOptions`, both Global by default, so nothing looks different until the player picks). Every option is new and marked `added = "1.11.0"`; no key was renamed and no new string was needed (each uses the shared Outline, Smooth Text, and section strings), so no migration and nothing for the translations.

| Module | Gained | Where in Settings |
| --- | --- | --- |
| Professions | One Outline and Smooth Text (`outline`, `smooth`) for every part's text: Skill-Ups Left's row numbers and line under the recipe's name, Skill Bar's levels and Show As numbers, Crafting Costs' totals and row profits, Unlearned Recipes' row numbers and line | A Text header after every part's section |
| Smart Macros (Smart Buff) | `smartBuffOutline`, `smartBuffSmooth` for the Reminder Button's two lines (whom and the spell); the key label already follows Keybind Text | Frame, after Scale, under Reminder Button |
| World Map (Coordinates) | `coordsOutline`, `coordsSmooth` for our two lines in the map's title bar | The Coordinates part, after its three game checkboxes |
| World Map (Zone Info) | `zoneInfoOutline`, `zoneInfoSmooth` for the panel's title and rows | Panel, after Opacity |
| Loot Rolls | `outline`, `smooth` for the seconds left and the roll counts it adds to each roll | Frame, after Scale |
| Auction Totals | `outline`, `smooth` for its one line | Its only options |

No size options were added: each of these either has a Scale already (Smart Buff, Loot Rolls, Zone Info's Panel Size) or sits in a row of a Blizzard window laid out for the game font's size (Professions' rows and form, Auction Totals beside Cancel Auction, the map's title bar), where a bigger font would push into Blizzard's own text. No box options either: the only boxes here already have them (Smart Buff) or are a tooltip's look that Opacity covers (Zone Info).

Left as they are, and why:

- **Already covered:** every module the first pass converted (Buff Timers, Character Window's item levels, XP and Reputation Bar Text, Chat Font, Combat Alert, Currency Bar, Keybind Text, Tooltips, Bag Slot Counter, Item Levels, Loot Log, Upgrade Arrows, Compass Bar, Flight Timer, Waypoints, Quest Nameplates, Quest Tracker, Movable Framerate, Druid Mana Bar, Target Markers), and the key labels on our buttons (Fishing's, Quest Item Button's, Smart Buff's), which follow Keybind Text through `Keys.Label`.
- **Character Window's enchant mark:** a one-letter mark whose options would need its own pair beside the item level's, which nest under Item Levels; left.
- **Nameplates:** as the first pass found, Smooth Text on the nameplate font is unchecked in game; Player and NPC Nameplates keep `PlateLabel.OutlineOption` alone.
- **Our windows and dialogs drawn as Blizzard's** (Whisper Window, Chat Copy, Error Catcher, Bulk Buy's popup, Recipe Shopping's buy box, Talent Planner, the shared auction panel of Quick Post and Recipe Shopping, the tool and Settings pages, Confirm and Menus): their text is window chrome in Blizzard's fonts, as the window it copies has; the auction panel is also shared by several modules, so no one module's option could own it.
- **Text that stands in for Blizzard's own:** Portrait Dragons' level number (a copy of the frame's level text, laid out on a secure frame out of combat only), Waylaid Crates' category row (a copy of the auction house's category buttons beside it), and Local Time's line in the create event window (form text under Blizzard's own time picker). Each should match the Blizzard text around it.
- **Counts and badges:** Quest Item Button's count, the Minimap Button's and Chat Buttons' badges; they copy an action button's count and a micro button's badge.
- **Blizzard's text recolored, not restyled:** Recipe Colors' list tint, Local Time's rewritten times.

What to check in game: with Text Style off, every text above looks as it did (same face, outline, and no Slug). Then for each module, set Outline to Thick and Smooth Text to On and see it change live: Professions (a profession window open on a recipe: the row numbers, the bar's levels, the Show As numbers, the line under the name, Crafting Costs' totals, Unlearned Recipes' line, and the row still fitting its text), Smart Buff's Reminder Button (its width following the text, also after changing it in combat), the world map's title bar coordinates, Zone Info's panel (its width following the text, on a continent map too), a group loot roll's seconds and counts (Edit Mode's preview too), and Auction Totals on the Auctions tab. Then turn Text Style on with an outline and Smooth Text and see each one follow it while its own choices are Global.

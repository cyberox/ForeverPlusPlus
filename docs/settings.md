# Settings in depth

Every rule and behavior of the Settings pages, in full. `AGENTS.md` has the short tables; this has the reasons, the edge cases, and the examples.

`Settings/` builds every page from what modules declare; modules don't create Settings UI themselves (except a `BuildPage` tool page, drawn with `ns.SettingsKit`). Details are in "Add a module" in `README.md`.

## The sidebar

- Keep the sidebar short: the top Forever++ entry is the Modules page, then Profiles, then tool pages (`BuildPage`, named by `module.pageTitle` or the title), Changelog, and About.
- A module never gets a sidebar entry for its options, and a page of a module the player turns on and off is in the sidebar only while it's on.

## The Modules page and categories

- The Modules page is the only place modules turn on and off.
- Give every module a `module.category`: `automation`, `character`, `chat`, `interface`, `items`, `map`, `quests`, `system`, or `units` (anything else lands under Other).
- The categories show in alphabetical order.
- A module's folder is usually its category but needn't be: the tool pages in `Modules/Tools/` are in `system`, Auto Quest (`Modules/Quests/`) is in `automation`, Macro Icon Search (`Modules/Interface/`) in `character`, and Movable Framerate (`Modules/System/`) in `interface`.
- It appears in the list under that category's label, sorted by `module.title`.
- Clicking it shows its title with an Enabled checkbox, its `description` (kept to four lines), notice, options, and buttons beside the list.

## Where else a module shows: quick toggles and presets

- A module says for itself where else it shows: `module.quickToggle = "loot"` (or `npcs`, `world`, `nameplates`, `gathering`, `other`) puts it in that group of the Minimap Button's quick toggles by default (the player adds any other module, or takes one out, with the Customize button in its settings, whose menu lists every module by its category from `ns.SettingsKit` and keeps their picks as the Minimap Button's data), and `module.presets = { developer = { enabled = true, options = { key = value } } }` is what each preset (`Lib/Presets.lua`; today All Modules Off and Developer's Defaults) does to it: `enabled` true or false, and option values that fit their options.
- A preset that extends another needs only where it differs.
- All Modules Off (`off`, registered with `allOff`) needs no module to name it: it turns off every module that says nothing else for it, and leaves options at their defaults.
- The Defaults popup offers every preset beside Recommended Defaults (All Modules Off | Cancel | Recommended Defaults | Developer's Defaults), with a line under the question saying what each does (`Presets.Choices`). A fresh install asks the same once, at its first login (`ns.OfferPresets`): the one popup Forever++ shows by itself, so a player with a UI replacement can start with nothing on. Cancel keeps Recommended Defaults.
- The Profiles page's Based On shows what the preset picked does under it.
- Nothing elsewhere lists modules by name.
- A profile based on a preset reads its values for whatever the player hasn't set, so anything asking whether a setting is "at its default" (the undo arrow, a profile's counts) compares with `ns.BaseValue(module, key)`, never `module.defaults[key]`.

## Tools and availability

- A tool with nothing to turn off sets `module.alwaysOn = true` and gets no checkbox.
- A module that only makes sense on some clients gives `module:IsAvailable()`.
- When that's false at login it stays off and out of Settings and `/fpp`.

## Options

- Options go in `module.options` (`{ key, name, description }`, default in `defaults`): a checkbox, a dropdown with `choices`, or a slider with `min`, `max`, `step`, and `format`.
- `requires = key` nests an option under a checkbox option (or a dropdown, on while it isn't "off"), `shown = fn(db)` shows an option's row only while it's true (one that only matters with others set a certain way, like Player Nameplates' Icon and Level), and `slider = key` puts a checkbox's slider in its row, to keep long option lists short.
- They're greyed out as `ns.OptionOn(module, option)` says: while the module is off, while an option they're under is, and one with `available = fn` while `fn()` is false (another addon or module it needs isn't on, or the client lacks what it needs).
- An `available` option also sets `needs`, a line saying what's missing (`L.SETTINGS_NEEDS_ADDON` with the addon's name, `L.SETTINGS_NEEDS_MODULE` with a module's title, `L.SETTINGS_NEEDS_CLIENT`, or `L.SETTINGS_NEEDS_LANGUAGE` for a font choice the client's language can't be drawn in): its tooltip shows it in red under the description while the row is greyed out, so the row explains itself. Today: Dungeon Maps and Map From (DungeonJournal), Use Auctionator's Prices (Auctionator), Quest Nameplates' Item Drops (QuestieDB), Compass Bar's Gathering Nodes (Gathering Map) and Rares and Treasures (the client), Chat Font's Font and Chat Input (the client's language), and the Minimap Button's error keys (Error Catcher).
- A whole module that can't work without another addon is locked instead, with a padlock and `module.lockedText` (Quest Pins without QuestieDB, through `ns.QuestieDB.Require`).
- **Every option lives in Settings; Edit Mode only places and scales a frame.** Blizzard's Settings panel search finds only what's on a Settings page, and one place for everything is less to learn, so a module with an Edit Mode frame of ours (`ns.EditMode.RegisterModule`, or `ns.EditMode.Register` by hand) keeps its layout and look options on its Settings page like any other. The frame's Edit Mode dialog and right-click menu have only what Blizzard's own frames have there: dragging and nudging, Reset To Default Position, and the Scale slider.
- That Scale is on the Settings page too, `ns.EditMode.ScaleOption(key, extra)` (`Frames.ScaleOption` named Scale, on the key the dialog's slider writes: `scale`, or the part's own, Smart Buff's `smartBuffScale`), so both read and write the one saved value. A Settings change reaches the frame (RegisterModule's `apply`, or the module's `OnOptionChanged` for a frame registered by hand) and redraws an open dialog.
- A module with more for its frame than the Scale (how it's laid out, a box's look) puts them under the one Frame header, `L.EDITMODE_SECTION`, after its other options and before Chat Messages, the Scale first: Loot Rolls, Currency Bar, Loot Log, Flight Timer, Compass Bar (its size; its box look stays beside its Background under Bar), Combat Alert, Smart Buff's Reminder Button (a subsection, as a part's sections are), Fishing Key and Quest Item Button (the button's Scale, Icon Style, and Glow), and Waypoints (the arrow's Scale and text). The checkbox that shows such a frame stays with the module's general options, and its Frame options still nest under it with `requires` (Smart Buff's Reminder Button, Fishing Key's and Quest Item Button's Show Button, Waypoints' Waypoint Arrow). A module with only the Scale puts it under the checkbox that shows the frame (Bag Slot Counter's Bag Button on Screen) or first (Movable Framerate).
- `debug = true` moves one to the Debug module's page (a checkbox or a dropdown only), where its `debugSection` (`L.DEBUG_SECTION_DIAGNOSTICS` for a look at the addon's state, `_TOOLS` for a check or capture that runs, `_PREVIEWS` for made-up content that shows a module, `_LAYOUT` for guides drawn to line things up, or `_LOGGING` for printing what it does, and the same on `module.debugActions`) picks the header it sits under among every module's.
- One without goes under its module's title, after those. `section` is only ever a header on the Modules page, so a debug row never sets it.
- `added = "x.y.z"` (on a module or an option) is the version it first ships in, and `changed` (on an option) the version it last changed in a way players should notice.
- Either marks it NEW on the Modules page until the player has clicked its module.
- A version after the last release in `Changelog.lua` isn't released yet, so only a development copy has it: those stay marked NEW whatever was clicked, so everything added since the release shows until it ships.
- Options of a new module aren't marked.
- A checkbox with `cvar = "name"` is one of Blizzard's own settings shown among the module's: it reads and sets that CVar, saves nothing of ours, takes the client's default, and Defaults leaves it alone (Coordinates' Player Coordinates).
- Set in combat, it reads the player's choice until combat ends, when the CVar changes and the module hears of it.
- Say so in its description, and prefer it to a notice when the setting is a plain on/off the module's options would naturally include.
- An option with `conflicts = { { key, when = fn(db), text } }` gets a gray row under it while `when(db)` is true, saying it and the option `key` can't both work as set (Movable Windows' Reset Key and Reset Click matching the drag), with a button that scrolls to that option and lights it up (no button when that option is within two rows above or below, where it's already in sight).
- Put it on the newer or rarer of the two, not both.
- With `module = "Name"`, `key` is another module's option and `when(db, otherDB)` gets that module's settings too: the row shows only while both are on, and its button opens that module at the option.
- Marks on item icons never write those by hand: each registers its corner with `ItemButtons.MarkCorner` (`MarkOptions` does it for the Corner it makes), saying what kinds of item it marks, the one place it marks if only one (Best Quest Reward's quest rewards), whether it's shown as set (Already Known's check, not its tint), and its row's words, and of two marks that can meet the Corner of the one that shipped later gets the row (Appearance Icons' Corner against Upgrade Arrows' and Already Known's marks). A new mark gets its rows, and gives the older marks' Corners theirs, just by registering.
- A mark's Corner, size, and Padding are one group, `ItemButtons.MarkOptions(module, extra)`, in that order, under the Mark header (`L.ICONMARK_SECTION_MARK`) unless the module passes its own section (Upgrade Arrows' Arrow, Disenchant Icons' Icon) or `false` (Spell Ranks, whose few options have no sections). A mark's style comes before it in the same section.
- Settings reads the other module, so the module itself still doesn't.
- Buttons go in `module.actions`, after the options.
- One with a `section` sits at the top of that section instead, under its header (Gathering Map's Share and Forget buttons over its Chat Messages).
- React to changes in `module:OnOptionChanged(key)`.
- An option that isn't at its default gets an undo arrow at the end of its row that sets it back, so a module needs nothing for it.

## Notices, problems, and locks

- A module that silently depends on a Blizzard setting sets `module.notice`: a gray row above the module's options while that setting is off, with a button that turns it on.
- For a CVar, use `ns.CVars.OffNotice`, one notice per CVar so each gets its own button.
- Give each thing one way in: a notice's tooltip says what doesn't work, not where else to turn it on, and a description doesn't repeat a notice.
- A notice with no `button` only says why the module does less (Error Catcher while another addon catches errors), or, with no `shown`, is always there: put a module's warnings and limits (out of combat only, an estimate) in one, not in its description, as Macros does.
- `module.notice` can be a list of notices. Core makes a lone one a list at login (`ns.Start`), so whatever reads it reads a list.
- A module that has found it can't work (the game stops answering what it asks) gives `module:Problem()`, true while that lasts: its name shows red in the Modules list, on or off, a notice says why, and it calls `ns.RefreshSetting(module.name)` when that changes.
- It may turn itself off then.
- A module the game has broken outright sets `module.locked = true`: Core keeps it off whatever was saved and `ns.SetEnabled` won't turn it on, its checkbox is a padlock, and Settings shows only its description and notices, none of its options or buttons, until a fix or its removal.
- It says nothing in chat about it.
- A module that can't work without the QuestieDB addon calls `ns.QuestieDB.Require(module)` as its file loads instead of setting these itself: it gets QuestieDB's notices, a red name while QuestieDB is missing, off, or the wrong version, and while it's missing or off it's locked the same way, its padlock's tooltip (`module.lockedText`) saying to get QuestieDB.

## Sliders

- Sliders use the same units and steps for the same kind of thing.
- Pixels (`L.ICONMARK_PIXELS`, "%d px") for something on an icon or frame of a known size: a mark on an item or action button icon (`ItemButtons.SizeOption`, 8 to 32 in steps of 2, scaled to the icon it's on by `MarkSize`), padding (0 to 10 in steps of 1, `ItemButtons.PaddingOption`), and minimap icons.
- A percent ("%d%%") for a size that follows something the game or the player sizes: nameplate parts (on top of the game's nameplate size), text and icons on Blizzard's frames, Edit Mode scale, and a box's border size (`Frames.BorderSizeOption`), each 50 to 200 in steps of 10, `Frames.SCALE`: a module's size slider is `Frames.ScaleOption(key, extra)`, named for what it sizes (`extra.name` and `extra.description`), and a frame it registers with Edit Mode by hand takes `EditMode.Scale(get, set)` (`RegisterModule` gives it by itself). A share of the text's size (Forever Quest Icons) is a percent too, with its own range.
- A layer of icons on the world map lists its options with `MapPins.LayerOptions(show, extra)` in an `ns.Options` list, so every layer has the same set in the same order: its show checkbox, then Icon Size (`MapPins.SizeOption`), Opacity (`MapPins.OpacityOption`), and On Continent Maps (`MapPins.ContinentOption`), nested under it, each left out where the layer hasn't it (Zone Crossings has no On Continent Maps, Points of Interest's other kinds no Opacity). A layer whose switch is a dropdown passes its key (Capital Cities, Ley Lines). Quest Pins' turn-ins follow its pins' Icon Size and Opacity, which sit under Show Pins.
- Opacity is a percent in steps of 5: every opacity slider is `Frames.OpacityOption(key, extra)`, named for what it fades (`extra.name` and `extra.description`), 10 to 100 unless `extra` gives its own `min` or `max` where the thing would vanish or look unchanged (Hide Unit Frames 0 to 90, Quest Tracker's Finished Opacity 10 to 80, Quest Pins' Faded Opacity 20 to 100). A box of ours whose look the player sets (`Frames.StyledBox`) declares the same set of options, in the same order, with `Frames.BoxOptions(prefix, extra)` in an `ns.Options` list, so every such box offers the same choices: its Border checkbox (`Frames.BorderOption`), and nested under it Border Style (`Frames.BorderStyleOption`: Player Frame, the thin bronze rim of Forever's player frame and cast bar, or Tooltip) and Border Size (`Frames.BorderSizeOption`, default 100, the art's own thickness), and its Background Opacity slider (`Frames.BackgroundOption`, 0 to 100, default 80). `extra`'s fields go on all four (a `section`, the module's checkbox it `requires`, `shown`, `added`), and `extra.border`, `extra.style` (Style and Size), and `extra.background` (a key of its own, or `false`) on one. Today: Smart Buff's Reminder Button (Player Frame by default), Flight Timer's bar, Loot Log, Currency Bar, Compass Bar's Frame background, and Quest Tracker's background (each Tooltip by default, the look it always had; Currency Bar's and Compass Bar's backgrounds default to 100, solid, as they were, and Quest Tracker keeps its own black box, its Background Opacity in its Background checkbox's row). A thicker border grows out from the box (its inner edge stays 3 px in, in either look), so what a module put inside keeps its room. On a box too short for two corners at that size, the rim's corners are cut short on their inner side and the tooltip's border stops at the largest size that fits.
- An icon button a module draws itself (a spell's or an item's, like Smart Buff's Reminder Button, Quest Item Button, and Fishing Key's button) offers its look with `ns.IconStyle.StyleOption` (Icon Style: Action Button, Cropped, Plain; default Action Button) and `ns.IconStyle.GlowOption` (Glow: None, Edge, Spell Alert), never a look of its own, and draws through `ns.IconStyle.New`, so every such button looks and switches alike. The glow shows while the button does, unless the button has a state that needs it more (Fishing Key's lights while fishing mode is on, with Edge as its default, and says so in its own description).
- Text a module styles offers its outline with `ns.Fonts.OutlineOption` (Global, Default, None, Thin, Thick) and the Slug renderer with `ns.Fonts.SmoothOption` (Smooth Text: Global, On, Off), both defaulting to `ns.Fonts.GLOBAL`, so every outline dropdown has the same choices and names. A module lists them as one group, Outline then Smooth Text, with `ns.Fonts.TextOptions(prefix, extra)` in an `ns.Options` list: keys `outline` and `smooth`, or `fooOutline` and `fooSmooth`; `extra`'s fields on both, `extra.outline` and `extra.smooth` on one. They are two options because Slug is how the letters are drawn, not an outline, and goes with any of them. A module that can't draw a choice passes its own `choices`, `ns.Fonts.WithGlobal(ns.Fonts.OutlineChoices(keep, has))` (Quest Nameplates). A Font dropdown puts Global first the same way (Quest Tracker).
- Thick with Smooth Text on (either through Global) draws as Thin: the client's Slug text has no thicker outline (docs/forever-api.md). `ns.Fonts.Flags` does that at draw time, so the saved Thick is left alone and comes back when Smooth Text goes off, and the Outline option shows a gray `conflicts` row saying so while both are set. Thick stays in the list: it still works with Smooth Text off, and a dropdown can't grey out one choice. For the row, name the pair `outline` and `smooth`, or `fooOutline` and `fooSmooth`.
- Global is the Text Style module's choice, so the player sets the font, outline, and Smooth Text once. With Text Style off, or at its defaults (Default, Default, off), Global is each text's own look, the same as Default and Off, so a module's text looks as it did for a player who never set it. A module's own choice other than Global beats Text Style, and Default means the text's own look even with Text Style on. A choice the player saved stays: saved values are kept even when they match a default, and 1.10.0's Smooth Text checkboxes became On and Off (`ns.Fonts.MigrateSmooth`, layout 11).
- A module whose text follows Global reads its options through `ns.Fonts` (`Flags`, `Set`, `Apply`, `Outline`, `Smooth`, `Face`, `Changes`), never comparing a saved value with `KEEP` itself, and calls `ns.Fonts.Follow(module, fn)` as it loads so a Text Style change styles its text again. Chat Font's Font is the chat's own choice, so only its Outline and Smooth Text follow.
- Times go through `ns.Text.Seconds`, `ns.Text.Minutes`, or `ns.Text.Hours`.

## Sections

- For a module with more than about five options, give them a `section` (an `ns.L` string).
- On the Modules page each change of section starts a header (options before the first section go under Options).
- So list options grouped in the order they should show: a general section first, the options most players change before the rare ones, and Chat Messages last.
- Nest an option that only matters while another is on with `requires`.

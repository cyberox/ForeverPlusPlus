# Architecture

The detail behind `AGENTS.md`'s project map: what each part of the addon holds, function by function. `AGENTS.md` has the short version and the rules; this is the reference to search when you need to know what a file offers. Keep it up to date when a Lib file gains or loses something another module could use.

## Core.lua

- The shared `ns`:
- Events (`ns.On`, `ns.Off`, `ns.OnUnit` and `module:OnUnit` for a UNIT_* event of one or two units, and `ns.HasEvent` before an event a patch may add or drop, and `module:OnWhile(when, events)` for events heard only while an option is on).
- `ns.AfterCombat`.
- Saved settings (laid out by `Lib/Store.lua`).
- Modules (`ns.NewModule`, `ns.SetEnabled`, and `module:NewPart` for a module made of parts the player turns on one by one, by a checkbox or, with `choices`, a dropdown whose "off" turns it off; `ns.PartOn` says whether one is on).
- Timers that stop when their module (or part) turns off (`ns.Frames.Timer(module)` and `ns.Frames.Coalesce(fn, delay, module)`: Core cancels them after `OnDisable`, and they don't run while it's off).
- Hooks that do nothing while a module is off (`module:Hook`, `module:HookScript`, `module:TooltipPostCall`, and `module:TooltipLinePreCall`, whose true leaves a tooltip line out; they skip a target this client doesn't have).
- `module:OnLoad()`, called once at `PLAYER_LOGIN` when its `db` is there, before it turns on.
- Migrations of saved settings (`ns.Migrate`, `ns.MigrateCharacter` for data kept per character, `ns.MoveSettings`).
- `ns.Print`.
- `module:Print` with `ns.ChatOption`. `ns.QuietModules(on)` keeps every `module:Print` quiet while on, whatever each module's Chat Messages says, and saves nothing; Chat Filters' Forever++ Messages holds it while that module is on. `ns.Print` (replies to commands) always prints.
- `ns.SetOption`, `ns.ResetOption` (back to the default, forgetting the choice), and `ns.BaseValue` (what a reset gives, through the profile's preset).
- `ns.ChangeProfile` (switching the profile in use live, turning the modules off and on again).
- `ns.OnModuleChanged` (the player turned a module on or off or changed an option, for the public API's callbacks).
- The locale table `ns.L`: `ns.NewLocale(code)` gives a locale file the table to fill (enUS's fallback table, or `ns.L` itself for the language in use). The language in use is the client's unless the player chose one on the About page (`ns.Language`, `ns.Languages`, `ns.ChosenLanguage`, `ns.SetLanguage`; saved as `ForeverPlusPlusDB.language` and read as the files load, which the TOC's `LoadSavedVariablesFirst` allows). And `ns.GameText(keys)`, called by the generated `Locales/Game.lua` after every language has loaded, writes the client's own global string over each key enUS marks `[game: TAG]`, on any client but an English one. [translations.md](translations.md) has the whole of it.

## Commands.lua

- Loaded right after `Core.lua`, since modules add to it as they load: `/fpp` (modules add subcommands with `ns.AddCommand`), `/fpp set` and `toggle` on any module's options, and the Defaults popup's resets of the profile in use only: `ns.ApplyPreset(enable, options)` (the plain defaults with those on top, based on no preset) and `ns.UsePreset(name)` (based on a preset from `Lib/Presets.lua`, which it then follows).

## Data

Game data kept by hand, loaded after the locales and before `Lib/`: plain tables on `ns.Data` and nothing else, each with a comment saying where it came from. The Lib file or module that uses a table makes the `ns.GameData` set from it, so play still teaches over it and Self Test still checks its IDs. A patch's change is an edit here.

- `Instances.lua`: `instances` (each dungeon and raid: instance ID, English name, lowest and highest level, raid flag, by a short key; `Lib/Instances.lua`) and `dungeonArt` (the old map textures of each, by the same key, with Dire Maul's and Scarlet Monastery's wings; `Lib/DungeonMaps.lua`).
- `Professions.lua`: `professionNodes` (herbs and veins: skill line, skill, item), `miningStones`, `sharedSpawns`, `treasureNodes` (chests), `fishingPools`, `fishingBobbers`, `fishingGear` (Fishing Key), `professionTools`, `unskinnedFamilies` (beast families never skinned; `Professions.Skinnable`, with `LearnSkinnable` for what corpses teach) (`Lib/Professions.lua`, `Lib/Gathering.lua`), and `skeletonKeys` (Gathering Skill Tooltips).
- `Spells.lua`: `spells`, the spell IDs more than one file uses, read with `ns.Data.Spell("FISHING")`, which registers the ID for Self Test.
- `Items.lua`: `autoOpenKept` (Auto Open Containers).
- `Buffs.lua`: `smartBuffs` (each class's buffs, with whom each one's group version reaches, and which are only for tanks), `smartBuffStronger`, `smartBuffLevels` (Macros' Smart Buff).

- `PointsOfInterest.lua`: `poiPoints` (by zone map ID, each point a dungeon or raid entrance, flight master, ship, zeppelin, tram, or spirit healer with its place in percent), `poiCities` (the capitals and the zone around each), `poiPlaces` (places of several instances, and the entrances of an instance with several). World Map's Points of Interest draws them, and Zone Info lists a zone's dungeons from them.
- `ZoneInfo.lua`: `zones` (by zone map ID: levels, fishing skill, herbs, ores, side), `zoneHerbs` and `zoneOres` (short names; the skills are `professionNodes`'), `zoneDungeons` (dungeons in a zone that `poiPoints` doesn't place).
- `Townsfolk.lua`: `townsfolkClassTrainers` (by class token), `townsfolkProfessionTrainers` (by skill line), and `townsfolkVendors` (food, reagents, poisons, ammunition): words, not IDs, found in the English titles under NPCs' names in QuestieDB's data (Townsfolk).
- `ZoneCrossings.lua`: `zoneCrossings`, what's kept by hand over the generated Zone Crossings arrows: `add` (by zone map, `{ x, y, map it leads to, angle }` as the generated rows are: the city gates, Teldrassil's portal, a pass too steep for the generator) and `drop` (`{ map it leads to, x, y }`, which takes out the generated arrow into that zone nearest the spot, within five percent of the map, so it holds across builds: dead-end roads; a `drop` and an `add` together move an arrow). Each row says whether it's from the map files or an estimate. Points of Interest lays it over the generated list (`mergeCrossings`), and Debug's Zone Crossing Row button prints a row for where the player stands.

## Lib

Shared services any module can use, loaded before the modules. They cost nothing until a module uses them.

Generated files, in `Lib/Generated/` (never edited by hand; see Generated data): `InstanceLevels.lua`, `DisenchantBrackets.lua`, `LockboxSkills.lua`, `ComprehendScrolls.lua`, `WeaponBuffs.lua`, `Restores.lua`, `TaxiRoutes.lua`, `NewItems.lua`, `ExplorableMaps.lua`, `ZoneCrossings.lua`.

### `Store.lua`

- `ns.Store`: the saved variables' layout and version, the steps that bring an older one up to date, and the `module.db` each module reads, through the profile in use: Default is the account's own `settings` and `data`, where they always were, and every other profile is a root of its own in `db.profiles[id]` with the same two tables (`Root`, `Roots` for all of them), and a root's `preset` the preset it's based on, which a setting the player hasn't set reads before its default (`Preset`, `SetPreset`, and `Base`, what a reset gives; a name this version lacks reads as none and stays saved).
- Which one a character uses is `ForeverPlusPlusCharDB.profile`, and the account keeps `newCharacters` and `characters`, every character seen with its profile.

### `Presets.lua`

- `ns.Presets`: named presets on top of the defaults, registered here (only Developer's Defaults, `developer`, so far) with `Register(name, { title, description, extends })`, a parent registered first so no chain loops, and each module's part declared in its own `module.presets`.
- `Value` and `Enabled` say what one says for a module's setting along its `extends` chain, nearest first (nil for nothing, a locked, always-on, or unavailable module, data, and `cvar` options), `Resolve` and `Flat` give all of it (`Flat` as `ns.ApplyPreset` takes it), `List`, `Title`, `Exists`, and `Buttons` the popup buttons, a menu once there are more than fit.

### `Profiles.lua`

- `ns.Profiles`: the profiles, made from the defaults, as a copy, or based on a preset (`CreateFromPreset`, which writes nothing into its settings), based on another or none later (`Preset`, `SetPreset`: unlinking writes what the preset gave in as the player's own first), renamed, deleted (its characters back to Default), the characters on each and setting another's for its next login, New Characters Use, and switching live with Core's `ns.ChangeProfile`, waiting out combat.
- `/fpp profiles`.

### `ProfileShare.lua`

- `ns.ProfileShare`: a profile as one line of text, compressed with `C_EncodingUtil` or plain, and pasted text checked against the modules' declared settings before it's imported.
- A profile based on a preset exports the link and the values it gives, and imports based on it, without the values it still gives, only where this version has that preset.

### `Profiler.lua`

- `ns.Profiler`: while the Profiler page records, times calls into each module's code and charges them to it, with the memory each call made (the Lua heap before and after it, `collectgarbage("count")`; a call the collector ran during counts as none) as `kbPerSecond`, for finding the module whose garbage makes the addon's memory climb.
- Core's events and hooks, Nameplates' and ItemTooltip's callbacks, and timers go through it with what ran (`CallFrom`, so a module's time splits by source), a module wraps its own OnUpdate with `Profiler.Wrap` (inside its throttle, so only real runs count), and the worst frames are kept as spikes.

### `Colors.lua`

- `ns.Colors`: colors modules share, `Colors.Code` for color codes in text, `Colors.Class` for a unit's class color, `Colors.LevelRange` for a level range against the player's, `Colors.Difficulty` for one level's difficulty color (a skull level the hardest), `Colors.Faction` for Horde red and Alliance blue, `Colors.Reaction` for an NPC's reaction color as the game's tooltip gives it (`UnitReaction` into `FACTION_BAR_COLORS`, gray once dead, nil while secret), `Colors.Quality` for an item quality's color, and `Colors.STATS`, a color for each stat.

### `Secret.lua`

- `ns.IsReadable`, `ns.IsText` for a readable string, `ns.IsNumber` for a readable number, `ns.IsTrue` and `ns.IsTrueOrSecret` for a flag that may be secret, `ns.AurasReadable` before reading an aura, `ns.EachAura` to walk a unit's auras after it, `ns.HealthStepCurve`.

### `Money.lua`

- `ns.Money`: copper as coin text, and `ns.MoneyShort` rounded to whole gold for a narrow column.

### `Fonts.lua`

- `ns.Fonts`: the game's fonts a font dropdown offers, and whether this client's language can use them.

### `Keys.lua`

- `ns.Keys`: the Skip Key dropdown and whether its key is held (`IsDown`). With the controller interface on, a held trigger stands in for the key (`Gamepad.TriggerHeld`), and `Detail()` says whether what shows only with Shift shows now: Shift, or always with the controller interface on.
- `OpenBindings()` opens Blizzard's Key Bindings, for the button of a module's "No key is bound yet" notice (Target Markers, Quest Item Button, Fishing Key).
- `Short(binding)` is a key binding as the game stores it ("SHIFT-C", "CTRL-BUTTON4") in short for a label on a small button ("SC", "CM4"), built from the binding's own key names and each language's letters, never from the game's localized text; nil for a controller button.

### `Gamepad.lua`

- `ns.Gamepad`: the game's controller interface. `On()` says whether it's on (Forever's `C_InputInterfaceStyle`). `HidesNotice()` is the `module.notice` for a module whose Blizzard frame it hides (the usual action bars, stance bar, bag bar, micro menu, the buttons beside chat), and `LimitedNotice()` the one for a module that needs a mouse click, a drag, a held key, or a window the controller's cursor can't reach.
- `BUTTON` names the controller's buttons by where they sit (`FACE_BOTTOM`, `FACE_TOP`, `DPAD_LEFT`, `RIGHT_STICK`, `LEFT_TRIGGER`, ...), never by a letter, since another controller labels them otherwise.
- `Down(button)` reads one of the controller's buttons itself (Y over a talent of Talent Planner's, the right stick over a map icon or a dungeon's map, which the game hands to nothing of ours), and `Press(button, held)` watches one for presses: `:Fired()` once a press, looked at every frame, and `:Reset(held)` where watching starts, so a button already held isn't a press. `TriggerHeld()` says whether a trigger is held, by Blizzard's modifiers or read from the controller.
- `Label(button)` is a button as the player's controller shows it, and `Hint(text, button)` a click hint with the click given way to that button while the controller interface is on.

### `Sounds.lua`

- `ns.Sounds`: Blizzard's alert sounds every Sound dropdown offers (`CHOICES`, or `Sounds()` without Off), the dropdown a module's Sound option is (`Option(key, description, extra)`, named Sound unless `extra.name` says otherwise, without Off under a `requires` checkbox), and `Play` for the one picked. A module never calls `PlaySound` for an alert the player can pick.

### `Confirm.lua`

- `ns.Confirm`: a yes/no popup before something throws data away, `ns.ConfirmChoice` and `ns.ConfirmButtons` for two or three choices beside Cancel, and `ns.Prompt`: a popup that asks for a line of text or shows one to copy, `ns.PromptName` for a name.

### `Text.lua`

- `ns.Text`: numbers with thousands separators (`Number`), font string width, tooltip lines, "3 Seconds" and "12m ago", the form of a counted string that goes with a number in any language (`Plural`), "120 yds" (`Yards`), which of two versions is newer, text without its escape codes, the client's format strings as patterns, and a bar's text as the game's Status Text setting writes it (`StatusText`).

### `GameData.lua`

- `ns.GameData`: game data a patch can change, as sets of a seed the addon ships plus what play taught it, saved for the account.
- Single item, spell, and map IDs Self Test checks.
- Blizzard's "Requires Herbalism (75)" line read in any language.

### `Menus.lua`

- `ns.Menus`: every context menu we open goes through `Open(owner, generator, anchor)`. `generator(owner, root)` describes it as Blizzard's menus are described (`CreateTitle`, `CreateDivider`, `CreateButton`, `CreateCheckbox`, `CreateRadio`, a button's own entries as its submenu, `SetTooltip`, `SetEnabled`).
- `ns.ClosePopup(which)` (in `Confirm.lua`) closes one of Blizzard's own popups for the player, and leaves it up with the controller interface on, where closing it from addon code taints the controller's focus manager.
- With the controller interface off it's `MenuUtil.CreateContextMenu`. With it on (`Gamepad.On`) it's a plain list of our own frames, since Blizzard's menu opened from addon code taints the controller's focus manager for the session (`docs/forever-api.md`). Ours takes the mouse, and the controller's D-pad, A, and B while it's open.
- `SetupDropdown(dropdown, generator)` takes the place of a Blizzard dropdown button's `SetupMenu`: the button, its text, and the wheel stay Blizzard's, and only what drops down is ours with the controller interface on (`OpenMenu` replaced on our own frame).
- `Describe` gives the description as plain entries, with `IsEnabled` and `IsSelected` for one. Blizzard's own menus we add entries to (the world map's filter menu) are still Blizzard's, opened by Blizzard.
- `Lib/Confirm.lua` does the same for popups: Blizzard's `StaticPopup`, or one frame of our own with the controller interface on.

### `Frames.lua`

- `ns.Frames`: whether this client has an atlas or template, the box tooltips are drawn in, a box of it whose look the player sets (`StyledBox` makes one in `TooltipBorderedFrameTemplate`, which is `TooltipBackdropTemplate`'s art with its background at 80%, and keeps its colors; `StyleBox` shows its border or not, through the border color's alpha, and its background at an opacity, through the NineSlice center's; `BorderOption` and `BackgroundOption` are the options for them), Blizzard's panel button (`Button`), saving and restoring a frame's anchors (`GetPoints`, `SetPoints`), our windows with a portrait (`PortraitWindow`, which also makes one draggable, kept on screen, closed by Escape, back where the player left it from the `layout` table its module gives, and resizable with `resize`; with `Inset` and `RowTexture` for their lists), Escape closing our windows, whether the player is in combat or moving (`PlayerActivity`), red error-frame text, running something once after a burst of calls (`Coalesce`), a timer that waits for one run at a time (`Timer`), and OnUpdate a few times a second (`Throttled`, `Watcher`). `ErrorMessage` and `InfoMessage` write the red and the yellow line in the middle of the screen, as the game's own do.

### `StatusBars.lua`

- `ns.StatusBars`: the divider lines over Blizzard's status tracking bars, which belong to a bar's container. A module claims its bar's Solid Bar option (`Solid`, `SolidOption`), and `Refresh` fades each container's lines out while the bar it shows has it on.
- `Texts(kind, needs, made)`: a font string of ours over each container's bar of a kind, in Blizzard's bar text's font and spot, made once a bar and handed back as the bars found and a bar -> font string table, for a module that hides Blizzard's bar text (`bar.OverlayFrame`) and shows its own (XP Bar Text, Reputation Bar Text).

### `AddOns.lua`

- `ns.AddOns`: wait for a load-on-demand addon. And this character's addons as a set by name: which are on (`States`), what a saved set would turn on and off now (`Changes`, leaving alone an addon the set doesn't name and never turning off Forever++), and doing that (`Apply`, which needs a reload to show).

### `Errors.lua`

- `ns.Errors`: Error Catcher's counts and window, for the minimap button. `Report(message)` adds an entry that isn't a Lua error (Taint Watcher's finds), and says whether Error Catcher was on to keep it.

### `Taint.lua`

- `ns.Taint`: which of Blizzard's stored values an addon wrote. `New(roots, opts)` makes a watcher over a list of tables (a global's name and how deep to look, or `tables` for ones that aren't globals), and `watcher:Check()` notes each value the first time `issecurevariable` names an addon for it, with the path, the addon, the time, and `opts.context()`. `opts.only` (and `watcher:Reset(only)`) keeps one addon's. `Groups(notes, from)` folds the values of one table written at once into one line.
- It only asks who wrote a value: nothing of Blizzard's is called, hooked, or written, and a frame found inside another table isn't gone into.

### `CVars.lua`

- `ns.CVars`: set CVars and put the player's values back, waiting out combat, `Bind` for options that mirror a CVar, `Hold` to keep one at a value, and `Same` for two values the game counts as equal.
- `Own(name)` is the player's own value while a tracked module (`Track`, `Bind`) holds the CVar at one of its own (the value in its `db.saved`), and `Choose(name, value)` sets one the player picked themselves: every tracked holder forgets the value it kept, so its later `Restore` can't undo the pick. For a control that shows or sets the player's choice, such as a quick toggle while Fishing Key holds `softTargetInteract` on. `SetOwn(name, value)` changes that kept value instead of the CVar (false when nothing holds it), so a holder puts `value` back when it lets go: Console Variables' Restore. These find a holder's value whatever the case of the name.
- Snapshots: `Snapshot(list)` keeps the values of `{ name, value, default }` that aren't at their default, by lowercase name; `SavedValue(values, name, default)` is the value one held (its default when it was at it); `Changes(values, list)` is `{ name, now, saved }` for each that differs now, sorted. Pure, for Console Variables' Save and Restore.

### `FishingSound.lua`

- `ns.FishingSound`: Louder Bobber, shared by Fishing Cast (while a Fishing cast channels, and 5 seconds after) and Fishing Key (while its fishing mode is on). `Options(added?)` gives both the same `louderBobber` checkbox and `musicVolume` slider, with the defaults in `LOUDER` and `MUSIC_VOLUME`. `Hold(module, on)` says whether that module fishes with Louder Bobber on: while any does, `Sound_EnableSFX` and `Sound_SFXVolume` are at full and `Sound_MusicVolume` at the quietest slider of those holding (only ever lowered). One holder keeps the player's values in its `db.saved` (put back at login by `CVars.Track` after a reload mid-cast); when it lets go while another still fishes, the values move to that one, and the last one out puts them back. Waits out combat in order through `ns.AfterCombat`.

### `GameToggles.lua`

- `ns.GameToggles`: quick toggles for the game's own settings. A module declares one as its file loads with `New({ key, text, IsOn, Switch, Available?, Tooltip? })`, reading the setting as the game's control reads it and switching it as that control sets it. `List()` and `Get(key)` let anything offer it without knowing whose it is (the Minimap Button's Game Settings group), and `toggle:Click()` is every click: now, or once combat ends, a second click in combat taking the first back (`Waiting()`); `Usable()` is false while `Available` says it can't be used here. Nothing is saved. A toggle given `button` (a global name) and `binding` gets a key: its `BINDING_NAME_` is set as it's declared, and at `PLAYER_LOGIN` (or at once, for one declared later) the Lib makes a hidden plain `Button` of that name whose `OnClick` is `Click`, so the key in Bindings.xml works whatever module declared it and whatever shows. `toggle:Key()` is the bound key as `GetBindingText` writes it, for a tooltip. The Lib also sets `BINDING_HEADER_FOREVERPLUSPLUS`. A module's own option the player flips often can be a toggle too, with `game = false` (its `Switch` sets the option with `ns.SetOption`, and the Minimap Button's Game Settings leave it out); `inCombat = true` lets `Click` switch it in combat, and `Icon()` gives the atlas a button shows for its state in place of graying while off (Waypoints' `waypointStyle`).

### `Nameplates.lua`

- `ns.Nameplates`: plate added/removed/cast callbacks and Forever's plate parts.

### `PlateLabel.lua` and `FriendlyPlates.lua`

- `ns.PlateLabel`, `ns.FriendlyPlates`: the name-only friendly plates Player Nameplates and NPC Nameplates share. A module adds to the turning on and off and the option changes the plates give it with `spec.OnEnable`, `spec.OnDisable`, and `spec.OnOptionChanged`. `PlateLabel.ShowClassIcon(frame, name, unit, db)` and `HideClassIcon(frame)` put the same class icon beside Blizzard's own name on a plate the modules don't draw (an enemy player's). With the Total RP 3 addon loaded (`HasRoleplay`), the plates listen to its nameplate core (`TRP3_NamePlates`, as its own Plater support does) while a module's `spec.Roleplay(db)` says its settings use it, so nothing depends on its Blizzard Nameplates module: `RoleplayName(unit)` gives the roleplay name with its out of character mark, `RoleplayColor(unit)` the name color, and `RoleplayIcon(unit, texture)` sets a texture to the profile icon. With that module on, the plates also keep Blizzard's name hidden when it recolors it.

### `Units.lua`

- `ns.Units`: in my group, a friend, a recent ally, a guildmate. `NpcID(guid)` is a creature's NPC ID out of its GUID.
- The player's own state, for a module that acts by itself (casts, sheathes, opens): `PlayerBusy` gives why now is a bad time ("combat", "dead", "taxi", "casting") or nil, and `PlayerCasting` whether a cast or channel is under way. An answer the game hides counts as busy, so a module waits instead of interrupting. Every module asks here, never the unit calls directly, so they all guard alike.

### `GroupInvites.lua`

- `ns.GroupInvites`: one `PARTY_INVITE_REQUEST` listener, there only while a module answers. `Add(owner, order, fn)` in OnEnable and `Remove(owner)` in OnDisable; answers are asked by `order` (`ACCEPT` before `DECLINE`), then in the order added, only while their owner is on, and the first `fn(invite)` that returns true ends the invite. So Auto Accept Invites and Auto Decline never fight over one, whichever turned on first, and neither reads the other. `invite` has `name` and `guid` (nil when secret or missing: the GUID is the event's eighth value), and `roles` and `questSession`, a hidden flag counting as set.
- `FromFriend(invite)` and `FromGuildmate(invite)` go by GUID, then by name, through `ns.Units`. `WouldLeaveQueue()` asks Blizzard_LFGUtil's `WillAcceptInviteRemoveQueues` (read only; an error or a hidden answer counts as a queue, and a client without it has no queue to drop). `Close()` closes the `PARTY_INVITE` popup and `LFGInvitePopup` through `ns.ClosePopup`; the `PARTY_INVITE` popup declines as it hides unless its own Accept was clicked, so an accepted invite's is closed only once the player is in the group.

### `Bags.lua`

- `ns.Bags`: what's in the player's bags.
- `Each(fn, reagent)` calls `fn(bag, slot, info)` for every slot of the backpack and the four bags (the reagent bag too with `reagent`), `info` nil for an empty slot. It stops at the first `fn` that returns something and returns that.
- `FreeSlots()` counts the free slots of the bags that take anything (not a quiver's or the reagent bag's), and `FreeSlot()` gives the first of them (bag, slot), for gear taken off.
- `IsJunk(bag, slot, info, common)` says whether a slot's item may go as junk: a vendor buys it, it isn't locked, and it's Poor quality, or with `common` Common quality that `C_Item.GetItemInfoInstant` files as Miscellaneous, Junk, with no equip slot, no use (`C_Item.GetItemSpell`, asked only once `IsItemDataCachedByID`), not bound, openable, or readable, and not for a quest (`C_Container.GetContainerItemQuestInfo`). A client missing one of those APIs counts no white item.
- `CheapestJunk(price, common)` returns the bag, slot, info, and whole-stack value of the stack `IsJunk` counts that's worth least to a vendor, in the bags that take anything, with a price `price(link)` knows. The first of equal ones wins. Junk Delete Button's pick.
- `Room(itemID, stackSize)` says how many more of an item fit: the room left in its unlocked stacks, and a full stack per free slot of a bag that takes it (any bag that takes anything, one of its kind, such as a quiver for arrows, and the reagent bag for a crafting reagent, by `C_Item.GetItemInfo`'s own word). Never more than fits; less while the game hasn't loaded the item, when the reagent bag isn't counted.
- `LAST` and `REAGENT` are the bag indices, the one place they're written down.
- The buttons Blizzard draws for bags are `ItemButtons`'.

### `Players.lua`

- `ns.Players`: the class, level, race, and guild of players seen in the group, guild roster, friends, who results, units, nameplates, and chat, saved for the account in a variable of its own (`ForeverPlusPlusPlayersDB`, as `ns.playersDB`) by realm name and first name while a module uses it (`Use`, `Release`), read with `Get(guid, name)`. Each entry also keeps the GUID and surname it was learned with (since 1.10.0), so a namesake with another surname or GUID gets an entry of their own beside it (under the first name and their surname, or their GUID) instead of merging into it, and `Get` returns nil rather than another character's entry. It keeps up to `MAX_PLAYERS` (20000), pruned to the newest in play only once `PRUNE_SLACK` more have come, and asks for the guild roster when it starts, when `PLAYER_GUILD_UPDATE` says the player's guild has come in, and on a guild or officer chat line, once a minute at most.

### `ItemTooltip.lua`

- `ns.ItemTooltip`: price lines together at the sell price (`OnPrices`, `AddPrice`), notes about them after every price line (`OnPriceNotes`), other item lines just above them (`OnInfo`, `AddInfo`), stack counts (`StackCount`: a bag slot's stack, or all a bag addon's button stands for when it shows several stacks as one, through `BagAddons.MergedCount`), Shift redraws, drawing one of Blizzard's lines again with something beside it, `ColorText` in the quantity colors, and a border color a module offers for an item's tooltip in place of its quality's (`OnBorderColor`, asked by Tooltips through `BorderColor`).

### `ItemButtons.lua`

- `Walk(module, mark, opts)`: one walk over bags, bank, merchant, auction house, loot, and loot rolls for a module that marks items. `mark(icon, link, place, a, b)` is all the module writes: the walk hooks each window (`walk:Hook`), reads each slot's link, clears a place whose Show On checkbox (`module.db[place]`) is off, and marks again on `walk:Refresh`. With a bag addon (`BagAddons`), its buttons are walked as bags and bank too (`EachAddonBagButton`, `HookAddonBags`), each with its bag and slot, and marked again each time it lays them out. Already Known, Appearance Icons, Disenchant Icons, Item Levels, Unusable Items Tint, Upgrade Arrows, and a plugin's marks (`Lib/Plugins.lua`) all use it; a module's own places (mail, quest rewards, recipe rows) and its item-data events stay in the module.
- Loot rolls cover the controller interface's roll list too (`GamepadGroupLootRollFrame`, cards laid out as the four roll frames are): `EachPadRoll(fn)` walks its cards and `HookPadRolls(module, fn)` runs after it fills them again.
- `ns.ItemButtons`: the item buttons in bags, at a merchant, in the auction house's browse list, the loot window, and loot rolls, the bank's shown tab (`EachBankButton`, `HookBank`), quest reward choices (`EachRewardChoice`, `RewardIcon`), hooks that redraw with them (`HookLoot` listens for LOOT_OPENED itself), and our own textures over their icons (`Overlays`, `Tint`, and `PlaceMark` to size and place one from the module's Size, Corner, and Padding), with the options every mark on an item or action button icon shares, built by `CornerOption`, `SizeOption`, `PaddingOption`, and `PlaceOption` (style, then Corner, a size in px, step 2, up to 32, then Padding 0 to 10, 1 by default; then a Show On section of places, bags, bank, merchant, auction, loot, then the module's own), and `PlaceInCorner` and `MarkSize` to put the mark there at its size, in proportion to the icon it's on (the size option is a bag icon's).

### `BagClicks.lua`

- `ns.BagClicks`: secure overlays on items in Blizzard's bags, and a bag addon's (`BagAddons`), whose right-click uses an item or casts a spell on it, out of combat. The overlays sit on UIParent, never in the other addon's frames. A click on an overlay whose button shows another slot by now (Baganator lays its views out again with the same buttons) goes to the button, and the overlays are laid again.

### `BagAddons.lua`

- `ns.BagAddons`: the item buttons of bag addons that replace Blizzard's bags, for `BagClicks` and `ItemButtons`: Baganator, GW2 UI, Bagnon, Bagnonium, BetterBags, and ArkInventory. Each makes the player's live bag buttons from `ContainerFrameItemButtonTemplate`, so each says its bag and slot. `ShowsItemLevels()` says whether one that's drawing the bags shows item levels itself (an adapter's `itemLevels`: Baganator and BetterBags do by default), for a module that would draw the same thing over it.
- No module or setting of its own: it does something only while a module that uses `BagClicks` or `ItemButtons.Walk` is on, and only for an addon that's loaded.
- Each addon is one adapter in its `ADAPTERS` list: `get` (its handle while loaded and drawing the bags), `each` (its live buttons, leaving out another character's and a bank seen away from a banker), `windows`, `bankOpen`, `listen` (a callback of its own for a redraw), `hookButtons` (buttons whose OnShow and OnHide say it laid them out), and `merged` (the item and count a button stands for when it shows several stacks as one: Baganator's grouping, from the button's `BGR`). Adding an addon is one more adapter and its check in `tests/spec/bagaddons.lua`.
- `Loaded()` says whether one is there; `EachButton(fn)` calls `fn(button, bag, slot, bank, art)` for each such button on screen (`art` the button that draws the icon when that's another); `BankShown()` says whether its bank is open at a banker; `MergedCount(button, bag, slot, itemID)` is how many items a button stands for when it shows several stacks of one item as one (nil for one slot's stack, or once the button shows another slot or item), for Item Tooltips' price lines through `ItemTooltip.StackCount`; `Watch(module, fn)` calls `fn` while the module is on when their windows show or hide, they lay their items out again, and on BAG_UPDATE_DELAYED.
- How each is read: Baganator through `Baganator.API.Skins.GetAllFrames` and its `ViewComplete` callback, GW2 UI through `GW2_ADDON.ForEachOwnBagItemButton`, Bagnon and Bagnonium through their frames registry (`Frames:Get`), each window's `ItemGroup.buttons`, and `IsCached`, with their buttons' OnShow and OnHide for a layout, BetterBags through its ItemFrame module's `activeItems` (marks on each item's `_decoration`, which draws the icon) and its `bags/Draw/.../Done` messages, ArkInventory through its public API (`ItemFrameLoadedIterate` over its Bag and Bank windows, `LocationIsOffline`, and `hooksecurefunc` on `ItemFrameUpdated`, as its API says). Nothing of theirs is changed, and nothing is called that lays out a frame. What we know of each, with sources, is in [forever-api.md](forever-api.md#bags-and-the-bank).

### `Prices.lua`

- `ns.Prices`: what a vendor pays for an item (`Vendor`: 0 for no sell price, nil while the item isn't loaded; a module never reads the eleventh value of the item's info itself), and auction prices and items by name, from Item Tooltips' Auction Prices while it's on, for other modules, with `AgeColor` for a price's age in the player's Scan Age Color. Selling at auction: the house's cut (`CUT`, `AfterCut`), and `PostPrice`, the price an item is worth posting at (the lowest seen, no older than `POST_AGE` or the age given, paying more after the cut than a vendor, in whole silver where copper can't be posted), or nil. `LowestListing` is the lowest price for one in a search for one item (a commodity's `unitPrice`, an item's `buyoutAmount`), and `Learn` keeps a price such a search found as the item's auction price, through the source's optional `learn` (Auction Prices saves it as a browse would).

### `AuctionSearch.lua`

- `ns.AuctionSearch`: searches of the auction house for one item, one out at a time across every module, for Quick Post's and Recipe Shopping's price checks. `Queue(request, first)` puts `{ owner, itemID, done, key?, commodity?, sent? }` in line (first for a click, last for a rescan); `done(request, answer)` gets nil after 10 seconds with no answer, or `{ price, available, commodity, results, itemKey }`. The search is the one Blizzard's Sell tab sends (`SendSearchQuery` cheapest first, `SendSellSearchQuery` for gear), and the answer's event says whether the item is a commodity. One goes out only while the house is open, `IsThrottledMessageSystemReady`, no owner's `Hold(owner, fn)` is true (a post or purchase out), and `ListingsShown()` is false (Blizzard's window shows one item's auctions, which redraw on any search answer); held back, it looks again each second, or at once on `Poke()`. `IsQueued`, `Stop(owner)` (or everyone's, as the house closes). Its events are heard only while a search waits or is out.
- A row's click in the panel: `Browse(itemID)` is Blizzard's own outside search of the Buy tab (`AuctionHouseFrame:SetSearchText` with the item's name, then `SearchBar:StartSearch`, after `SetDisplayMode(Buy)` and clearing the category as Waylaid Crates does), so the player sees every listing; while the throttle isn't ready it waits for `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`, ahead of the next check, and a later click takes its place. `Click(itemID, link?)` is a row's left click, as Blizzard's Shift click on an item link goes with the house open (`ChatFrameUtil.InsertLink`, `forever` branch): a Shift click (`IsModifiedClick("CHATLINK")`) while a chat box (`ChatFrameUtil.GetActiveWindow`) or the macro text is being typed in links the item there, and anything else is `Browse`.
- Pure, for the spec: `Available(results)` (what others have listed: a commodity listing less `numOwnerItems`, item auctions with a buyout that aren't the player's), `Cost(results, quantity)` (how many of a commodity can be had cheapest first, and their total, as Blizzard's Buy tab adds it up), `Cheapest(results)` (the item auction with the lowest buyout someone else listed).

### `AuctionPanel.lua`

- `ns.AuctionPanel`: the one panel beside the auction house's right edge that Quick Post and Recipe Shopping share, so two modules on don't put two panels side by side. A module adds a view from `OnEnable` (`Add({ name, title, order, build, open, close, refresh })`) and takes it away in `OnDisable` (`Remove`). `build(content)` lays out the view once in a frame over the whole panel; `open` and `close` follow the house; `refresh` runs when the view comes into sight. With more than one view, a `PanelTabButtonTemplate` tab for each hangs under the panel as the house's own tabs hang under it, sized as theirs are (padding 20, at least 70 wide) but 4 px apart, since at their -15 the tab art drew one tab over the next (the panel's `tabPadding` and `minTabWidth` are set so the template's own resizing agrees), and the title names the view shown. The close button leaves a Forever++ button under the house's right corner to bring it back, until a reload. `IsOpen()`, `Shows(view)`.
- The layout the views share: `WIDTH`, `ROW_HEIGHT`, `BUTTON_WIDTH`, `TOP`; `TopRow(content, text, onClick)` (the button in the rows' column, and a two-line summary centered on the row, gold over white), `List(content, initRow)` (Blizzard's inset, a scroll box with its bar inside the border, and an empty line), `BuildRow(row, text)` (icon set in from the edge, `row.button`, `row.name`, `row.info`), `SetInfo(row, text, short)` (the info line, or `short`, a price in `ns.MoneyShort`, when the whole text is wider than the line's room, worked out from the layout's widths since a scroll box may not have laid the row out yet), and `FitButton`.

### `Providers.lua`

- `ns.Providers`: what a module offers outside itself while it's on, by name, set in `OnEnable` and cleared in `OnDisable`, for `API.lua` to read without reaching into the module, with `Changed` and `OnChanged` for when it changes.

### `Disenchant.lua`

- `ns.Disenchant`: which items can be disenchanted (the game's brackets, from the generated `DisenchantBrackets.lua`), what each gives (learned in play where not known) with its chance and amount, and their average value at given prices.

### `Consumables.lua`

- `ns.Consumables`: the items that only give back health or mana, from the generated `Restores.lua` (a `GameData` set, `restores`, so Self Test checks them): `Info(itemID)` gives the kind (`potion`, `stone` for a healthstone or mana gem, `food`, `conjured` for a Mage's food or drink), the health and mana, and the level it needs. `InBags()` lists the bags' such items, one entry per item with the stacks added up, at the level `C_Item.GetItemInfo` gives once it has the item and the tables' otherwise. `Best(items, stat, kinds, level)` is the strongest of some kinds a level can use (a tie to the smaller count, then the lower ID), and `Plan(items, stat, level, options)` what a macro uses in combat (a stone with `stones`, then a potion) and out of combat (a Mage's food first with `conjured`, else the strongest food). `Best` and `Plan` make no calls to the game, for the `consumables` spec.

### `NewItems.lua`

- `ns.NewItems`: `Has(itemID)` says whether Classic never had the item, by a binary search of the generated `NewItems.lua`'s runs of IDs; an ID above the highest the game had when the list was made is new too. Only IDs are compared, so an item Forever changed isn't new.

### `Professions.lua`

- `ns.Professions`: `WatchWindow(module, hook, catchUp)` keeps a module's hooks on the professions window as it loads, opens, and lists its recipes, so no module listens for those events itself; the player's profession skills by skill line (and a rogue's Lockpicking), with a profession's skill and its rank's most as its window shows them (`Progress`), gathering difficulty colors, herbs and veins by name with the skill and item they give, chests by name with a locked one's Lockpicking (`Chest`, `LearnChest`), fishing pools by name and world object (`Pool`, `PoolByObject`, `LearnPool`), the kinds of node maps sort by (`KINDS`: herb, ore, treasure, fish; `Kind`, `LineKind`), veins that spawn in each other's spots (`SharesSpawn`: Silver in Tin's), the gathering skill an item comes from (`ItemSkill`), and the Skinning a creature's level needs, a recipe's yellow, green, and gray levels from its yellow and gray (`RecipeLevels`), the color they give at a skill (`LevelDifficulty`, in `DIFFICULTY`'s numbers), their bar (`LevelBar`), and their numbers in place of a bar, as levels or points left (`LevelNumbers`), the categories recipes go under in the recipe list (`RecipeTree`), a sort of them by a value of a module's own with Blizzard's order behind it (`RecipeOrder`), and a node's recipes put in that order among its other children (`OrderAmong`), and the professions window's recipe form (`RecipeForm`) and recipe rows: `EachRecipeRow`, `HookRecipeRows`, the recipe a row is about at its best known rank (`RowRecipe`, `BestRank`), and `NewRowColumn` for a column of a module's own at the rows' right end, taking space only while it's in use, with the recipe's name cut short before the columns.
- Tracked recipes, read as Blizzard's recipe tracker reads them (`Blizzard_ProfessionsRecipeTracker.lua`): `TrackedReagents()` is each required basic reagent slot of every recipe and recraft tracked (`C_TradeSkillUI.GetRecipesTracked`, `GetRecipeSchematic`), leaving out a slot with variable quantities, as `{ itemIDs, quantity, recipe }`; `ReagentCount(itemID)` counts what the player has as the tracker does (`C_Item.GetItemCount` with the bank, reagent bank, and account bank while `ReagentsFromBankAllowed()`); and `Missing(slots, count)`, pure, adds the slots up by the item to buy (a slot's first), less what the player has of any item they take, keeping only what's short.

### `WorldMap.lua`

- `ns.WorldMap`: the world map once its addon has loaded, map data providers, walking up the map tree (`Up`, `Root`), a map's name, a map's size in yards (`Size`), a zone by name (`FindMap`), showing another map in it out of combat (`Show`), Blizzard's map pin (`SetWaypoint`, `CanWaypoint`) and the name it was set with, since the game's pin has no label (`WaypointNote`: the icon Ctrl+clicked or the note after `/way`, while the pin stays at that spot), where the player stands, whether this character has explored a spot of a map (`Explored`, true on a map with nothing to explore), where a quest and the corpse are (`QuestPoint`, `CorpsePoint`), and how far and which way a spot is from the player, also in the next zone (`FromPlayer`), Blizzard's coordinates panel on it and the CVars behind it (`COORDS_CVARS`), the player's side for map data, and the OpenMap addon through its public `OpenMapAPI`: the API itself (`OpenMap`), whether its stitched map is up (`Stitched`), and a neighbouring map's point on the map under its view (`OnStitched`).
- The filter menu (the funnel at the map's top right): `AddFilter(order, shown, build)` puts a module's entries under the one Forever++ title, after Blizzard's own, in `order` (World Map 1, Quest Pins 2, Gathering Map 3, Townsfolk 4). `shown()` is asked each time the menu opens, since Blizzard's menus can't take an addition back. `FilterLayer(root, name, get, set, kinds)` is the entry for a layer of icons: a checkbox for the layer, with a checkbox per kind in a submenu that stays open while kinds are switched; a kind with `disabled` text is greyed out with that as its tooltip.

### `MapTooltip.lua`

- `ns.MapTooltip`: how every tooltip over the world map looks: white title (with its kind in gold at the right, when given), gold kind line, white details, label and value lines like the Sell Price line (`Pair`), gray notes, faction colors, no-break text, and click hints (`Hint`).

### `Instances.lua`

- `ns.Instances`: the kind of instance the player is in (`Here`: "party", "raid", "pvp", "arena", or nil in the world or while the game won't say; modules ask it instead of `IsInInstance`), and the dungeons and raids with their levels (the lowest from the generated `InstanceLevels.lua` unless kept by hand), a row for each as maps list them, and their names in the player's language.

### `MapPins.lua`

- `ns.MapPins`: layers of our own icons on the world map, through a map data provider, their art (`SetArt`: an atlas or item icon, round, tinted, turned by `rotation`, ringed, or a hollow ring; `below` puts one a frame level under our other icons, which then draw over it and take the mouse where they touch), and what a click on an icon does, set on its `info` (`waypoint = true` or `ctrlClick` for Ctrl+click, the game's own gesture for the map pin; `shiftClick` with Shift held; `click` for a plain left click the icon takes itself); an icon takes a click only when it has something for it, so plain clicks still reach the map; and the click hints at the bottom of an icon's tooltip, written here for every layer and shown only while Shift is held (the Ctrl+click line, and a module's `clickHint` and `shiftHint` for its own actions).
- With the OpenMap addon's stitched map up, a draw asks each layer's `fill` for the maps beside the one underneath too (the other maps right under its continent) and places their icons past its edges, where `ns.WorldMap.OnStitched` says they are, up to one map width out. So a `fill` can run for several maps in one draw and keeps nothing by count between calls. `SetSeamless(false)` turns it off (World Map's Icons Across OpenMap's Map).
- With the controller interface on, a frame on the map finds the icon of ours under Blizzard's map cursor (`SoftCursor`) and shows its tooltip as the mouse would, since Blizzard's cursor only enters pins from the map's own pools.
- The options every module with icons on the world map shares, each `(key, section, extra)` with `extra` adding or replacing fields as `ItemButtons`' builders do: `SizeOption` (50 to 200 percent, step 10), `OpacityOption` (10 to 100 percent, step 5), and `ContinentOption` (the On Continent Maps checkbox). The module keeps its own key and default.

### `DungeonMaps.lua`

- `ns.DungeonMaps`: an instance's map, since the client has none to open: whether one can be shown (`Has`, `Can`) and showing it (`Open`). An instance the client still has the old map art for (its texture names by instance ID, checked against the client once each) is drawn in a view of our own over the open world map, with Previous and Next for its floors and a right click to go back; Dire Maul and Scarlet Monastery are listed by wing (`Wings`). One without goes to the DungeonJournal addon when it's there, through what it leaves in reach, read when called and every call protected, never in combat.

### `Gathering.lua`

- `ns.Gathering`: the herbs, veins, chests, and fishing pools the player gathers as they gather them (and a herb or vein their skill is too low for, from the game's error), with where they stood and the loot, told to modules that `Listen`, and the item each herb and vein gives taught to `ns.Professions`.
- A map's remembered nodes, a gather within `RADIUS` yards of the same node counted again with its spot averaged (`Add`, `Nearest`, and `See` for one seen but not gathered), and nodes as a line of text to share and back (`Encode`, `Decode`, `Merge`).

### `MinimapPins.lua`

- `ns.MinimapPins`: the entries of the minimap's tracking menu (`EachTracking`), and what the minimap shows right now (`View`: the player's zone map and spot, its view radius, and its rotation) and turning zone-map spots into minimap spots and back (`ToMinimap`, `FromMinimap`), for our own icons on it, where the player's own mouse is (`CursorOffset`), and the minimap's gold ring around an icon (`NewRing`, `PlaceRing`), which world map pins use too, and its shape: whether an addon made it square (`Square`, from `GetMinimapShape`), and word when that changes (`ShapeChanged`, `OnShapeChanged`) to our buttons on its edge and LibDBIcon's.

### `EditMode.lua`

- `ns.EditMode`: our own frames in Blizzard's Edit Mode, looking and working like Blizzard's: a selection box that turns gold when clicked, dragging with snapping, arrow-key nudging, and a settings dialog and right-click menu with scale, the frame's own settings (dropdowns, sliders, checkboxes), and reset position, and `RegisterModule` for a frame placed from its module's x, y, and scale settings, whose options marked `editMode = true` are those settings. Also Blizzard's own layouts: the list with the one in use (`Layouts`, each known by its kind and name and marked when it's made for the controller interface), putting one in use out of combat (`SetLayout`), whether the one in use is the player's own and not a preset (`OwnLayout`), and writing a system's settings into it as Save in Edit Mode does (`SaveSettings`, through `C_EditMode.SaveLayouts` and `SetActiveLayout` only).
- `DimBox(container, alpha)` sets the alpha of the nine-slice pieces on any Edit Mode box, ours or one of Blizzard's (a system frame's `Selection` or its `MouseOverHighlight`), leaving its label and its mouse; `SetGlow(alpha)` does it for every box of ours, now and as each is drawn again. For Edit Mode Glow.

### `Chat.lua`

- `ns.Chat`: the chat windows as they come and go (`EachWindow`), whether a chat link is of a kind the game's tooltip shows (`HasTooltip`: item, spell, enchant, quest, achievement, talent, currency, instance lock, the kinds a click hands to `ItemRefTooltip`), each line a window adds that can be read (`OnMessage`, which a module uses instead of hooking `AddMessage` itself), rewriting the lines they show (`Transform`), a chat line in its colors for an edit box, filters that hide chat lines (`AddFilter`), the client's own lines found by the names of its format strings in any language (`LinePatterns`, and `MatchLine` for what one captured, a chat timestamp in front skipped and a secret line never matched), and the column of buttons beside the chat window, with `NewButton` in Blizzard's art, those that don't fit a short chat window listed in its speech bubble's menu instead, and `SetBadge` for what one has waiting, which the speech bubble shows while it's there. The column sits in whichever frame holds Blizzard's buttons, so it follows them when Chat Buttons on Every Tab moves them; `FrontTab` is the docked window in front when it isn't the main one. `SetMargin(side, value)` changes one of the margins Edit Mode keeps between `ChatFrame1` and the screen's edges (`SetClampRectInsets`, set again after Blizzard's `UpdateClampOffsets`), and gives Blizzard's back with nil; `MARGIN` has the values that put the window's background on the edge.
- `OnFade` calls a module as Blizzard fades a chat window in and out with the mouse, with how far in it is from 0 to 1, stepped at Blizzard's own two speeds after its `FCF_FadeInChatFrame` and `FCF_FadeOutChatFrame` (`FadeStep`); `FadeAmount` reads it for a window met later. For something of ours that should fade along (Chat Border's border).
- `QuietRefusals` keeps the yellow "Interface action failed because of an AddOn" line out of chat when it's the controller navigation refusing addon code with nothing lost (`HarmlessRefusal`, which Error Catcher skips by too); Settings calls it before it opens a page.

### `Loot.lua`

- `ns.Loot`: chat's loot lines read back into what they say. `Parse(event, text)` takes a `CHAT_MSG_LOOT`, `CHAT_MSG_CURRENCY`, or `CHAT_MSG_MONEY` line and gives `{ kind = "item" | "currency", link, count, who? }` (`who` for someone else's) or `{ kind = "money", money, copper }` (the player's own only), or nil for any other line and for a secret one. It matches the client's own format strings (`LOOT_ITEM_SELF`, `LOOT_ITEM_PUSHED_SELF`, `LOOT_ITEM_CREATED_SELF`, `CURRENCY_GAINED`, `YOU_LOOT_MONEY`, `LOOT_MONEY_SPLIT`, their `_MULTIPLE` and other forms, and the group's `LOOT_ITEM`), turned into anchored patterns with `Text.FormatPattern` once each, so it reads every language and never English text. A language's numbered arguments (`%2$s`) are put back in order, and its grammar escapes (`|4a:b:c;`, `|1a;b;`) give a pattern for the escape as written and one for each word it could pick. `Copper(text)` reads money text by the client's coin names (`GOLD_AMOUNT` and the rest) or coin icons. `ParseCached` remembers the last line, for a chat filter asked once per window. Pure logic; `tests/spec/loot.lua`.

### `TalentPlan.lua`

- `ns.TalentPlan`: an ordered talent plan checked against Classic tree rules, the points each row needs (`RowGates`), talent points by level, plans as share strings, and build links from talentsforever.com and wowforevertalents.com read into a plan (`ParseLink`, `FromLink`), only when the game's tabs have the shape the link's numbering was written against.

### `Slash.lua`

- `ns.Slash`: slash commands a module adds and takes away live, left to another addon that already has the same one. `List` gives the ones added with help (usage, description, owner), which `ns.Commands` adds to `/fpp help` and the About page.

### `SettingsKit.lua`

- `ns.SettingsKit`: what a drawn Settings page is made of, for the Settings pages and a tool's `BuildPage`: the module categories in the Modules page's order (`CATEGORIES`, `CategoryOf`), the page title, checkboxes, buttons, dropdowns (`NewDropdown`), undo arrows (`NewResetButton`), tooltips, stacks, a split list and pane, and the search box.

### `ItemStats.lua`

- `ns.ItemStats`: an item's stats in short keys from the game's stat table, with its slot and levels, a stat weight score, and which stat a tooltip line is about (`LineStat`).

### `Equipment.lua`

- `ns.Equipment`: a piece of gear's level and quality (`ItemLevel`: false for what isn't gear, a shirt or a tabard among it, and nil while the item isn't cached), the slots an item type goes in, what's worn, whether the character can use an item, whether an item has a Use: effect (`HasUse`: a tooltip line starting with `ITEM_SPELL_TRIGGER_ONUSE`, or `C_Item.GetItemSpell` while there's no tooltip yet, nil when neither can say), the weapon type worn in a slot (`WeaponSubclass`), and the worn items an item would replace, from the client's own item comparison or the slot rules.
- Changing gear, out of combat, for Mount Speed Gear and Fishing Key: `ItemKey(link)` names an item by item, enchant, gems, and suffix (not the level field, which changes on a level up), for a record of what gear replaced; `Swap(bag, slot, invSlot)` swaps a bag slot with an inventory slot as Blizzard's equipment manager does (pick up one, then the other), so full bags don't matter; `Unequip(invSlot)` takes what's worn into the first free bag slot (`Bags.FreeSlot`), "full" when there's none.

### `Durability.lua`

- `ns.Durability`: how whole each equipped item is (`Fraction`) and the most worn one (`Lowest`), and the warning level that makes and when a change of it should warn (`Level`, `ShouldWarn`).

### `Talents.lua`

- `ns.Talents`: the talent tabs with the points in each, and the dominant one. `Tabs(Talents.INSPECT)` reads the inspect trait config instead: the player last inspected.

### `Inspect.lua`

- `ns.Inspect`: another player's average item level, the quality most of their gear is (`UnitQuality`, the middle one by `TypicalQuality`, for coloring the level with no item levels kept by hand), and talent tabs, from the server's answer to `NotifyInspect`. `Request(unit, fn)` asks (one at a time, 1.5 seconds apart, never in combat, out of range, or while Blizzard's inspect window has one going) and calls `fn(entry, guid)` on `INSPECT_READY`; `Get(guid)` returns an answer kept for five minutes. The item level is `C_PaperDollInfo.GetInspectItemLevel`, or else `Average` of the worn items' levels. It never calls `ClearInspectPlayer`. Used by Tooltips.

### `ActionButtons.lua`

- `ns.ActionButtons`: Blizzard's action buttons, what each slot holds, and our own marks over them. `EachBar` walks the usual bars' buttons whether in use or not, and `Each` walks the bars in use: the controller interface's own while it's on, the usual ones otherwise (`all` for both). `Watch(module, fn)` tells a module when a button's slot changes without an action bar event, as the controller bars' pages do. `Key(button)` is the key bound to a button, found as the button's own key text is, and `MacroKey(name)` the key of the action button that holds a macro (Smart Buff's Reminder Button shows it).

### `Spellbook.lua`

- `ns.Spellbook`: the spells the player knows by name, with every rank and its subtext, whether one is known (`IsKnown`), and the level a spell is learned at.

### `Quests.lua`

- `ns.Quests`: the quest the map and arrow follow (`Selected`), which quest Blizzard's quest windows show (`DetailsID`, `GiverID`, and `GreetingButton` with its level), a quest's level from the quest log, and quest text with the game's `$N`, `$C`, `$R`, `$B`, and `$G` tokens filled in for this character (`Text`).
- What every module writes for a quest: `DifficultyLevel(questID, fallback)` (the game's, then the log's, then the fallback, such as QuestieDB's), `Title(questID, fallback)`, `IsElite`, and `LevelTag(questID, level)`, "[12]" or "[12+]" for a group quest, and `Tag(questID)`, the client's quest tag (dungeon, raid, PvP), kept once it answers, with `IsInstance(questID)` for whether that tag is a dungeon's or a raid's. One source, so two modules can't tag the same quest differently.

### `QuestieDB.lua`

- `ns.QuestieDB`: the one place we read the separate QuestieDB addon's quest, NPC, item, and object data, at run time through its `LibQuestieDB` API and never copied into this repo (`docs/questiedb.md`): whether it's there and fits (`Status`, `IsReady`, `Problem`, `OnReady`), records as our own copies with spawns 0-1 on a uiMapID (`Quest`, with its extra objectives' places and creatures as `extras`, `Npc`, `Item`, `Object`, `Ids`, `IdsByName`, `UiMapID`, `DropRates`, `QuestDrops` for the creatures that drop a quest's items, and `QuestsUnlockedBy` and `QuestsLeadingTo` for a quest's links the other way, indexed once), the quests an item is for (`ItemQuests`, from an index of every quest's items that `IndexItemQuests` builds a step at a time), whether a quest's race or class mask lets the player take it (`HasRace`, `HasClass`, Skyborne bits included), cheap reads for going over every NPC (`NpcFlag` for a flag's bit, `NpcFlags` for one NPC's mask, `HasFlag`) and a text field's untranslated English (`English`, for telling kinds apart by their words), every call protected, and `Notices` for a module that needs it, with `Require` to lock one off while it's missing.

### `Plugins.lua`

- `ns.Plugins`: modules another addon adds through the public API: `Register` makes one and returns a handle that takes only the fields `docs/api.md` names, checked and copied as they're set, never our module table, so how our modules are written can keep changing.
- `Kit` the read-only helpers a plugin gets. A plugin's `db`, timer (`kit.Timer`), and map layer (`kit.NewMapLayer`) are small read-only tables of its own over Store's view, `Frames.Timer`, and `MapPins.New`, never those objects; a timer, a coalesced function, and a layer are made once, before `PLAYER_LOGIN`, for a module, and do nothing while it's off.
- Three rules for everything a plugin hands over or calls: its arguments are checked where they're given (a mistake raises an error in its code), its functions are called guarded (`ns.Call`), and our work behind a call runs protected, returning nil on an error of ours. An icon a plugin adds to a layer reaches `MapPins` as a checked copy with only the fields `docs/api.md` lists.
- What a plugin shares with our modules, each a thin checked layer over the Lib file ours use: unit events (`handle:OnUnit`), item tooltip lines at the sell price (`handle:OnItemInfo`, `OnItemPrices`, `kit.ItemTooltip`), a map layer's checkbox in the map's filter menu (`NewMapLayer`'s `filter`, after ours at `FILTER_ORDER`), marks on item icons (`kit.NewItemMarks` over `ItemButtons`, placed by the module's `size`, `corner`, and `padding`), a frame in Edit Mode (`kit.EditMode.Register` over `EditMode.RegisterModule`), and the options every module fills alike (`kit.Options`, copies of what `Sounds.Option`, `Keys.Option`, `ns.ChatOption`, `ItemButtons`, and `MapPins` build). A plugin's module turning off takes its layers, marks, and Edit Mode boxes down.
- `Migrate`, which at login moves what the player saved under a plugin module's old name (`oldNames`) and old setting names (`oldKeys`), in every profile, before `Store.Prune`. It needs no layout version: a move leaves nothing to move again. An old name is only taken from a plugin, never a module that's loaded.
- `Remember`, which keeps the settings of a plugin whose addon isn't loaded this session from being cleared.

### `Taxi.lua`

- `ns.Taxi`: the open flight master's flight points, read once per frame for every module that asks, and a flight's estimated seconds (`FlightEstimate`) from the generated `TaxiRoutes.lua` at `SPEED`.

### `RealmTime.lua`

- `ns.RealmTime`: how far the player's clock is from the realm's, in quarter hours (`Offset`), and a realm time moved to the player's clock, with the days it moved (`Clock` for an hour and minute, `Date` for a CalendarTime), and `IsToday`.

### `Arrival.lua`

- `ns.Arrival`: an estimator (`New`) fed the distance to a target as often as its owner likes (`Add(now, yards)`, which keeps a sample every quarter second over the last four), answering with the seconds left at the rate the distance has been closing, or nil while there's too little to go on, the player isn't getting closer, or the rate differs too much between the two halves of the window. A gap in the samples or a jump no travel explains starts it over, as `Reset` does. `Countdown(now)` is the estimate as a clock to show: whole seconds that don't jump about. Within 3% (or a second) of the estimate it just runs, farther off it walks to it a second at a time (down twice as fast, or back up), only a change over 25% (and ten seconds) sets it outright, and it keeps running for three seconds with no estimate. No frames or game calls; Waypoints' Show Time to Arrive uses it.

## Modules

- One change each (see "Add a module" in `README.md`), in a folder for its category: `Automation`, `Character`, `Chat`, `Interface`, `Items`, `Map`, `Quests`, `System`, `Units`, and `Tools`.
- A small module is one file.
- A bigger one gets a folder of files that share `module.internal`.

What each module is, in the code's terms (what it does for players is in `README.md`):

- **Player Nameplates**
- **NPC Nameplates**: also declares the Friendly NPC Nameplates game toggle (`ns.GameToggles`, `nameplateShowFriendlyNpcs`), read as the CVar is now and set with `ns.CVars.Choose`, with its key in `Bindings.xml`.
- **Quest Nameplates**
- **Druid Mana Bar**: druids only: mana in the player frame's third-bar slot while in a form without it.
- **Hide Player and Target Frames**: `HideUnitFrames`: one alpha each on `PlayerFrame` (which the pet frame and the class bars are children of) and `TargetFrame` (its auras, cast bar, and target of target), faded in and out from a `Frames.Watcher` that looks at where the mouse is (`IsMouseOver` on the frame, its shown children, and the target's aura buttons), the way Hide Damage Meter fades; shown in Edit Mode, with the controller interface, in combat with Show in Combat, and the player frame while health or mana is readable and not full with Show When Hurt. Hidden Opacity is the faded alpha. Never shows, hides, moves, or touches the mouse of the secure frames, and each frame's alpha from before goes back when it turns off or its checkbox does.
- **Player Portrait**: `PlayerPortrait`: a texture of ours on `PlayerFrame.PlayerFrameContainer` with one of the target frame's dragon atlases, drawn mirrored from the atlas's file and coordinates and placed as Camelot's `GetBossPortraitFrameData` places it on the target, mirrored; faded in a vehicle (`PlayerFrame_UpdateArt`). The level is a circle and number of ours on `PlayerFrameContentMain`, centered on Blizzard's `LevelBackgroundCircle`, sized by the slider; Blizzard's circle and `PlayerLevelText` are faded with `SetAlpha(0)`, and hooks on their `SetText`, `SetVertexColor`, `Show`, `Hide`, and `SetShown` copy the number, color, and showing onto ours. Layout waits out combat; in combat only text, color, and alpha change. The target frame is a second side of the same code with its own two options: the dragon unmirrored on `TargetFrame.TargetFrameContainer` at Camelot's own offsets, in `BossPortraitFrameTexture`'s layer, shown only while the target is a player (`UnitIsPlayer` at `PLAYER_TARGET_CHANGED`), and a circle, number, and skull of ours over `TargetFrameContentMain.LevelBackgroundCircle`, `LevelText`, and `HighLevelTexture`, for any target, or with Target Level Size on Players Only just a player, swapped with Blizzard's by alpha as the target changes.
- **Party Frames**: `PartyFrames`: `SetTextScale` on the `CenterText`, `LeftText`, and `RightText` of each `PartyFrame.MemberFrameN`'s `HealthBarContainer` and `ManaBar`, from the scale each had before (kept in a weak table and put back when the module turns off or the slider is at 100%). Applied out of combat, on enable, on a change, and after `PartyFrame`'s `OnShow`, when Blizzard makes the member frames; nothing else of Blizzard's is touched. A notice from `ns.CVars.OffNotice` for `statusText`, which shows the bar numbers all the time. Width, spacing, a horizontal layout, and hiding the portrait aren't done: see "Party frames" in `docs/forever-api.md`.
- **Target Markers**: a ring of raid icons at the cursor while a key from `Bindings.xml` is held, picking by direction like the ping wheel, a world marker with Shift; secure, so it works in combat.
- **Mob Type Nameplate Colors**: `NameplateColors`: an enemy NPC plate's health bar painted by `UnitClassification`, `UnitIsBossMob` and `UnitHasPowerType`, over Blizzard's color through a hook on the bar's `SetStatusBarColor` (as Player Nameplates does for players), put back when the plate is reused; a tapped mob's gray and Blizzard's threat colors (asked as Blizzard asks: the plate's `displayThreatHealthBarColor`, in a party, with threat on the mob) are left.
- **Nameplate Combo Points**: `NameplateComboPoints`: one frame of dots moved onto the target's plate (`C_NamePlate.GetNamePlateForUnit`), each a status bar from one point to the next that the count from `GetComboPoints` is handed to, so a secret count is never compared. Laid out as Blizzard's own class nameplate bar is where the game has one (`ClassNameplateBarRogueFrame`): 20 by 20 points at its own scale of 0.7 with the plate's ignored. The default looks are Blizzard's atlases (`ClassOverlay-ComboPoint` with its `-Off` socket, or the Rogue bar's `uf-roguecp` art, the `-2x` ones where the client has them): plain textures inside frames that clip their children, each stretched over an unseen bar's fill, so the bars still decide what shows. The target frame's `ComboPoint` sheet is too small for a nameplate and isn't used. Rogues and Druids only (`IsAvailable`).
- **Simplified Dungeon Nameplates**: `DungeonNameplates`: the game's Simplified nameplates CVar on for the kinds picked only inside dungeons and raids, the player's own value back outside.
- **Console Variables**: a folder: the tool page, its Popular list of CVars, its locks, which keep a CVar at the player's value at login and whenever it changes while the module is on, off by default, and Save and Restore (`Snapshot.lua`): a snapshot per character (`perCharacter`, since some CVars are), of the player's own values (`CVars.Own`) for the CVars the page lists, restored after a confirm and after combat, through `CVars.SetOwn` for one a module holds and moving a lock to the restored value. The page's Nameplates group is every listed CVar with "nameplate" in its name.
- **Debug**: every module's debug options and buttons on its own page in the sidebar while it's on, drawn by `Settings/Debug.lua`, off by default; off, its page and tools' commands are gone and debug options go back to their defaults.
- **Self Test**: a Debug button, no toggle.
- **Gear Probe**: a Debug button and `/fpp gearprobe`, no toggle: what the client says about gear, item comparison, talent tabs, and stats, saved for the upgrade arrows work.
- **Screenshots**: a Debug button and `/fpp shots`, no toggle: gallery screenshots of real windows; a module adds its own scene with `module.screenshot`.
- **CPU Profiler**: `Profiler`: a tool page, off by default.
- **Controller Mode**: `ControllerMode`: a module with a tool page, off by default. Its setups are the account's and not a profile's (it changes the profile); only whether it's on is a profile's, so a profile it switches to has it turned on. A setup for the controller interface and one for keyboard and mouse (`modes`: a profile, an Edit Mode layout, a set of addons), set up once when the character enters the world on the other interface than last time (`applied`, per character); the addons only after a reload the player agrees to.
- **Taint Watcher**: `TaintWatcher`: off by default, on in Developer's Defaults. An `ns.Taint` watcher over the objective tracker and its parts, the quest log, the world map, and `UIPanelWindows` (its `ROOTS`, which grows with each bug), checked twice a second. The first check's finds were written before it began and are only counted in chat; later ones are said, and each is an Error Catcher entry (`ns.Errors.Report`, kind `taint`). `/fpp taint` lists the session's.
- **Fast Loot**
- **Auto Repair**
- **Auto Sell Junk**
- **Auto Open Containers**: `AutoOpen`: opens the containers in the bags by themselves, when nothing is in the way, and for a Rogue, a right click on a locked lockbox casts Pick Lock on it (`ns.BagClicks`).
- **Item Tooltips**: a folder: the module and its parts, Sell Price, Repair Cost, Item Count, Disenchant, Stat Colors (with Short Stat Text), Pair Short Lines (two short lines that follow each other, drawn as one row from the tooltip's data), New in Forever, Quests (the quests an item is for, from `ns.QuestieDB.ItemQuests`, whose index it builds a few hundred quests a frame once on), Compare Crafted Gear, and Auction Prices, with its auction house scan in `Scan.lua`.
- **Waylaid Crates**: a folder: the module, Bundle Costs, and its auction house category.
- **Already Known**
- **Appearance Icons**: uncollected appearances.
- **Disenchant Icons**: `DisenchantIcons`: off by default. `ns.Disenchant.ForItem` on each item's info, with the tooltip's "Cannot be disenchanted" and red "Disenchanting requires" lines having the last word, through `ItemButtons.Walk` (bags, bank, auction house, loot); Skip Items Worth More Sold compares the vendor price with `Disenchant.Value` at `ns.Prices.Auction`.
- **Item Levels**: `ItemLevels`: off by default. `ns.Equipment.ItemLevel` on each item, in `ns.Colors.Quality`, as a font string of ours (`ItemButtons.Overlays`) through `ItemButtons.Walk` (bags, bank, merchant, auction house, loot). The same `ItemLevel` as Character Window's item levels. A bag addon that draws item levels itself (`BagAddons.ShowsItemLevels`) keeps its bags to its own unless `overAddon` is on, through the walk's `addonBags`.
- **Unusable Items Tint**
- **Upgrade Arrows**: a folder: the module and its stat weight templates.
- **Best Quest Reward**
- **Easy Delete**
- **Junk Delete Button**: `JunkDelete`: off by default. A button of ours, a child of `LootFrame`: by default in its top left corner, the mirror of `ClosePanelButton` in Blizzard's `128-redbutton-delete` art (its `-c60` drawing where the client has it) with the close button's own highlight atlas at the close button's size, or with `place = "below"` a `UIPanelButtonTemplate` button below it. Shown while the loot window holds an item the bags won't take (`Bags.Room` for each item left, by its stack and count, so a stack with room, a bag of its own kind, or the reagent bag counts; `Bags.FreeSlots()` is 0 for an item the game doesn't name yet), out of combat, and with the controller interface off. Its face is a short label no wider than the loot window, and its tooltip (`ANCHOR_TOP`) names `Bags.CheapestJunk(ns.Prices.Vendor, db.common)`'s stack (in its quality's color) and value with Item Tooltips' price line (`onButton` writes them on the face instead); its click reads the slot again (`Bags.IsJunk`), picks it up, checks the cursor holds that item, and only then calls `DeleteCursorItem` (which needs the click).
- **Bulk Buy**: `BulkBuy`: on by default. After Blizzard's Shift+click on a merchant item (`MerchantItemButton_OnModifiedClick`) opens its `StackSplitFrame`, hides it and opens a frame of its own in the same art, since setting the amount on Blizzard's would taint what its Okay buys with. Stack and Max fill the amount (Max from money, the merchant's stock, and `Bags.Room`); Okay buys `GetMerchantItemMaxStack` at a time, each lot after the bags hold the last. Items with an extended cost, and the controller interface, keep Blizzard's popup.
- **Auction Totals**: sums `C_AuctionHouse.GetOwnedAuctionInfo` into one line of text on a child of the Auctions page's Cancel Auction button.
- **Recipe Shopping**: `RecipeShopping`: off by default. A view of `ns.AuctionPanel` (after Quick Post's) listing `Professions.Missing(Professions.TrackedReagents(), Professions.ReagentCount)` by name, with the lowest price from a fresh check (`ns.AuctionSearch`, `CHECK_AGE` two minutes) or `ns.Prices.Auction`, and `vendor` (QuestieDB's item `vendors`) marking or leaving out what a vendor sells: the mark is Blizzard's vendor gossip icon (file 132060; the build's atlas table has no vendor atlas) on the item icon's bottom right corner, clear of the row's text, with `RECIPESHOPPING_VENDOR_NOTE` in the row's and the Buy button's tooltips. A row's click is `AuctionSearch.Click` (a search of Blizzard's Buy tab, or with Shift, a link in a chat box being typed in), as Quick Post's; its right click is a menu through `ns.Menus` (search, hide; `hidden` per character). Buy opens a box of ours (`DialogBorderDarkTemplate` through `Frames.TemplateBox`, a child of the view) and asks the price in the same click: a commodity's quote (`StartCommoditiesPurchase`, then `COMMODITY_PRICE_UPDATED` / `_UNAVAILABLE`), or an item's search and its cheapest buyout someone else listed (`AuctionSearch.Cheapest`). Buy Now confirms (`ConfirmCommoditiesPurchase`, or `PlaceBid` with that buyout) only while the box shows a total the player can pay; the answers are `COMMODITY_PURCHASE_SUCCEEDED` / `_FAILED`, `AUCTION_HOUSE_PURCHASE_COMPLETED`, and `AUCTION_HOUSE_SHOW_ERROR`, given up after 10 seconds. A quote the game stops holding (`GetQuoteDurationRemaining`) or a new quote shows again and waits for another click. The box hiding (the tab, the panel, the house) cancels the quote (`CancelCommoditiesPurchase`), unless Blizzard's own buy dialog is up; nothing goes while Blizzard's dialog or its buyout and bid popups are up. Searches are held while a quote or purchase is out.
- **Loot Log**: `LootLog`: off by default. A `Frames.StyledBox` of its own (no border, no background by default), click-through, placed and sized in Edit Mode through `ns.EditMode.RegisterModule`, with made-up lines there and in its `module.screenshot`. Each `CHAT_MSG_LOOT`, `CHAT_MSG_CURRENCY`, and `CHAT_MSG_MONEY` line `ns.Loot.ParseCached` reads, and the options want, becomes a pooled line of an icon and text (the link and count, a group member's name, or `ns.Money`), newest at the bottom; the same loot within 10 seconds adds to its line. Each line fades on an alpha animation that waits Show For, so nothing of ours runs while lines are up. Hide Loot in Chat is a `Chat.AddFilter` on the same three events that hides what the log shows, taken away as the module or option turns off.
- **Quick Post**: `QuickPost`: off by default. A view of `ns.AuctionPanel`, the shared panel along the auction house's right edge, with a ScrollBox list of the bag items `ns.Prices.PostPrice` finds worth posting (not bound, not quest items, `C_AuctionHouse.IsSellItemValid`), most worth first. Its Post button calls `C_AuctionHouse.PostCommodity` (all of a commodity) or `PostItem` (one, buyout only) from the click, one post out at a time and only while `IsThrottledMessageSystemReady`, for the duration in Blizzard's `auctionHouseDurationDropdown` CVar; Blizzard's Sell tab is never touched. A post the game wants confirmed is confirmed from a hook on `StaticPopupDialogs.AUCTION_HOUSE_POST_WARNING.OnAccept`, and nothing posts while Blizzard's sell frames hold an unconfirmed `pendingPost` (read only). A row's click or Shift click is `AuctionSearch.Click`, as Recipe Shopping's: a search of Blizzard's Buy tab for the item, to see every listing, or a link in a chat box being typed in. The hidden items are `hidden`, kept per character (`module.perCharacter`); the menu (search, hide) goes through `ns.Menus`. Post Price (`price`: `seen` or `check`) is an option and a dropdown at the panel's bottom (`ns.Menus.SetupDropdown`, set through `ns.SetOption`). A check is the search Blizzard's Sell tab sends for one item (`SendSearchQuery`, or `SendSellSearchQuery` for gear), one out at a time under the throttle, answered by `COMMODITY_SEARCH_RESULTS_UPDATED` / `_RECEIVED` or `ITEM_SEARCH_RESULTS_UPDATED`, given up after 10 seconds; checked prices are kept for the session, good to post at for `CHECK_AGE` (two minutes), and handed to `ns.Prices.Learn`. No check goes out while Blizzard's window shows one item's auctions (an item in a Sell box, an item picked on the Buy or Auctions tab), which redraw on every search answer; hooks on `SetDisplayMode` and the sell frames' `SetItem` say when that changes. Rescan, at the top beside the summary, queues a check of every listed item and of those whose price is too old to list. Events only while the auction house is open.
- **Hide Beta Feedback**: beta/PTR only.
- **Keep Audio Synced**: `KeepAudioSynced`: on by default. On `VOICE_CHAT_OUTPUT_DEVICES_UPDATED` (coalesced), compares `C_VoiceChat.GetAvailableOutputDevices` with the last list and calls `Sound_GameSystem_RestartSoundSystem` when it changed and `Sound_OutputDriverIndex` is 0, waiting out a cinematic, movie, or loading screen. A notice with a button while the Output Device is a named one.
- **Gathering Tracking**
- **Gathering Skill Tooltips**: `ProfessionTooltips`.
- **Auto Stow**
- **Bag Slot Counter**: font strings on frames of ours over Blizzard's bag bar buttons. With the controller interface on (which hides `BagsBar`), Bag Button on Screen shows a frame of its own instead: the backpack's icon, mask, and border art with the total, in Edit Mode through `ns.EditMode.RegisterModule`, and a tooltip of each bag. It takes no clicks.
- **Auto Gossip**: ignores `ForceGossip()`, which Forever sets at most NPCs, except to tell when Blizzard's gossip window picks a `selectOptionWhenOnlyOption` option itself; never picks the binder icon.
- **Auto Quest**: at `QUEST_PROGRESS`, Leave Paid Turn-Ins (`leavePaid`) stops before `CompleteQuest` when `GetQuestMoneyToGet()` or `GetNumQuestCurrencies()` is above 0, the required money and currencies Blizzard's progress window lists.
- **Tooltips**: Item Level and Specialization through `ns.Inspect` for another player, and Health Text as a font string of ours on `GameTooltip.StatusBar`, written from the game's health with `SetFormattedText` so a secret value only goes to the setter.
- **Auto Decline**: party invites through `ns.GroupInvites` as a decliner, the rest on their own events.
- **Auto Accept Invites** (`AutoAcceptInvites`): an accepter of `ns.GroupInvites`. A friend's or guildmate's invite is taken (so no decliner sees it), then `AcceptGroup` runs through `ns.AfterCombat`; once `GROUP_ROSTER_UPDATE` finds the player in a group it closes the popups and says whose invite it was. `PARTY_INVITE_CANCEL` or 10 seconds without joining leave the popup to the player. An invite with roles, into a quest session, or that would drop a queue is taken but left to the player.
- **Auto Confirm**: the enchant popups answered with the C_Item call their own Yes makes, then closed.
- **Auto Release**
- **Skip Cinematics**: Skip Without Asking (`noAsk`) hooks the `OnShow` of `CinematicFrame.closeDialog` and `MovieFrame.CloseDialog` and, a frame later, does what the dialog's Yes does (`StopCinematic()` for a cinematic `CINEMATIC_START` said can be cancelled, `MovieFrame:FinishMovie()` while `movieID` is set).
- **Auto Dismount**
- **Mount Speed Gear** (`MountGear`): swaps a bag slot with an inventory slot (`Equipment.Swap`), so full bags don't matter, and keeps what it replaced per character (`worn`) by `Equipment.ItemKey` (item, enchant, gems, and suffix), so a reload while mounted still puts it back. With `trinketNoUse` (on by default) the trinket goes in an empty slot first, then over a trinket with no Use: effect (`Equipment.HasUse`), and `trinketSlot` breaks a tie; it's worked out from the player's own trinkets (what a record replaced, where ours is still on), so it reads the same before the swap and after, and a record is kept by the slot actually used. Its trinkets and enchants are `ns.GameData` sets seeded from `Data/Items.lua`.
- **Fishing Cast**: Louder Bobber through `ns.FishingSound`, held while a Fishing cast channels and let go 5 seconds after it ends.
- **Fishing Key** (`FishingKey`): its own module beside Fishing Cast, since it's another way in (a key, not a double click) with gear and a game setting of its own, and either works without the other. A fishing mode (`mode`, a local, so a reload or logout ends it): its key in `Bindings.xml` is the right click of one secure action button (`ForeverPlusPlusFishingButton`), whose `PreClick` turns the mode on or off, and Show Button adds a plain `CheckButton` that does the same, drawn with the art and sizes of Blizzard's `ActionButtonTemplate` (a square one where the client lacks it), placed through `ns.EditMode.RegisterModule` and registered only while that option is on. On, the mode starts putting the gear on (the pole by item level, the off-hand into the bags first, then `ns.Data.fishingGear` as an `ns.GameData` set), and the key in `db.key` (a dropdown of Space and three mouse buttons) gets a priority override binding on a frame of ours: `SetOverrideBindingClick` to the button's left click, whose `*type1` is the Fishing spell while a pole is in the main hand (set out of combat in `PreClick`), and `INTERACTTARGET` while the Fishing channel is up, which interacts with the soft interact target, the bobber. The override comes off at `PLAYER_REGEN_DISABLED`, before the lockdown, and goes back at `PLAYER_REGEN_ENABLED`; it's never set on a key the mode's own binding uses (a notice says so). Off, the override is cleared and the gear goes back, main hand before off-hand, on a timer not tied to the module so it finishes after the module turns off; putting on that ends with no pole in hand ends the mode. While on it holds `softTargetInteract` at 3 (and `SoftTargetInteractRange` at least 30), only when the player's value doesn't already have the interact key on, through `ns.CVars` with `saved` tracked so a reload puts them back, and holds Louder Bobber through `ns.FishingSound` while the mode is on; OnEnable puts back anything left in `saved` or `worn`. What the gear replaced is kept per character (`worn`), as Mount Speed Gear does.
- **Auto Weapon Buff**
- **Comprehend Scrolls**
- **Auto Screenshot**
- **Professions**: a folder: the module and a part each for Recipe Colors, Skill-Ups Left, Skill Bar (the selected recipe's yellow, green, and gray levels as a bar, or as colored numbers with Show As, from the generated `Data.lua`), and Crafting Costs with Profit in Recipe List, Sort Recipe List (each category's recipes by profit or cost, or every recipe in one list with Without Categories, also in the window's Filter menu), the merchant prices it learns, and what a recipe item or a Craftsman's Writ costs on its tooltip (the writs' items, recipes, and quests are in the generated `Data.lua`), and Unlearned Recipes (the open profession's recipes not known yet, added to Blizzard's own recipe list and Filter menu, with their learn skill from `Data.lua`). `RecipeList.lua` is the one place that gives Blizzard's recipe list a tree of our own, after Blizzard sets its data provider: Unlearned Recipes adds to it (`internal.RecipeList.adder`) and Sort Recipe List orders it (`.order`), alone or together, and Blizzard's tree goes back to the list when neither applies.
- **Spell Ranks**
- **Train All**: a button of ours beside the trainer window's Train, buying one skill after each answer from the trainer.
- **Buff Timers**
- **Macros**: a folder: the module, which makes and deletes its macros and marks their buttons, its Smart Buff macro as a part (`SmartBuff.lua`), with its Reminder Button, and its Health and Mana macros as another (`Restore.lua`), which `Lib/Consumables.lua` fills with the bags' best healthstone, potion, and food, switched in and out of combat by the macro's own `[combat]`. `SmartBuffGroup.lua` holds Smart Buff's rules for Buff Your Group, whom in the group to buff next and when with a group version (`internal.PlanGroup`), who a buff only worth casting on a tank goes on (`internal.TankBuffFor`), and whether a targeted NPC or pet is buffed (`internal.BuffsTarget`), with no frames or game calls, for the `smartbuffgroup` spec.
- **Class Colors**
- **World Map**: a folder: the module, its quick checkboxes in the world map's filter menu (`Filter.lua`), and a part each for Points of Interest (with its flight points, ley lines, and Blizzard icons in files of their own, and its zone crossing arrows from the generated `ZoneCrossings.lua` with the hand-kept `Data/ZoneCrossings.lua` laid over it, drawn under its other icons), Zone Info, Unexplored Areas, and Coordinates, with their map, zone, and map art data.
- **Flight Timer**
- **Hide Filter Reset**
- **Hide Minimap Buttons**: an alpha on each Button of the minimap (or its backdrop) whose middle is on its edge or past it, HereBeDragons' pins left out, and Blizzard's header buttons with an option; a poll of where the mouse is, since the buttons take it from the minimap. Forever++'s own button is known by itself (Minimap Button offers its frame as the `minimapButton` provider), since it can be dragged anywhere: it stays, and brings the rest back under the mouse, unless its option fades it too.
- **Square Minimap**: a square mask and border in place of the round frame, saying so through `GetMinimapShape`.
- **Waypoints**: `/way` and a waypoint arrow, with the time to arrive from `ns.Arrival`. Show As Marker in the World swaps the arrow for a frame of ours at `C_Navigation.GetFrame()` (on it while on screen, on Blizzard's ellipse with an edge arrow while clamped, faded by `GetTargetState`), sized by its own scale, while Blizzard's `SuperTrackedFrame` parts are set to alpha 0 and put back after; it follows what the game super-tracks, not Follow Selected Quest or Point to Corpse. It declares the `waypointStyle` toggle (`ns.GameToggles`, `game = false`) for Quest Tracker's header button.
- **Compass Bar**: a compass across the top of the screen, sized in Edit Mode, with the selected quest, the map pin, the corpse, the group, and, as the player picks, quests on the map, flight masters, Gathering Map's nodes through its provider, and rares on it.
- **Gathering Map**: a folder: the module, which remembers each herb, vein, chest, and fishing pool gathered for the account, its world map and minimap icons, its kinds in the world map's filter menu (`Filter.lua`), and its page of nodes to show or hide for each character.
- **Townsfolk**: on a continent's map the icons of every zone under it, with On Continent Maps or while the OpenMap addon's stitched map is up (`ns.WorldMap.Stitched`). A folder: the module, with its options, its world map icons, and its kinds in the filter menu (`Townsfolk.lua`), and `Index.lua`, which reads QuestieDB once, a few records a frame, into the townsfolk on each map: NPCs by their flags (`QuestieDB.NpcFlags`) and the English title under their name (`QuestieDB.English`, with `Data/Townsfolk.lua`'s words) for which class or profession one trains and what one sells, and the objects named Mailbox.
- **Combat Alert**
- **Macro Icon Search**: a search box in the macro icon picker, over the icons of the player's spells and items.
- **Movable Windows**: drag Blizzard's windows with a key held, and resize one with a key and the mouse wheel (a frame of our own takes the wheel while the key is held, so no Blizzard frame gets a wheel handler), remembered always, for the session, or until closed. Windows that take turns in one place keep one place and size between them (`SHARED`: the quest window is kept under the NPC greeting's, GossipFrame). A window another addon moves and saves itself is left to it while that addon is there (`OWNED`: the world map with OpenMap, through `ns.WorldMap.OpenMap`), neither hooked nor placed, with its saved place kept.
- **Action Bar Colors**: `ActionBarColors`: the action, controller, and pet buttons' icon colors set again after each of Blizzard's own (`UpdateUsable`, `ActionButton_UpdateRangeIndicator`, `RefreshRange`, `UpdateButtonState`), red out of range before blue short of the cost, and Blizzard's color put back by its own rule when a tint comes off.
- **Hide Stance Bar**: the stance bar faded out, its buttons not taking the mouse.
- **Edit Mode Glow**: `EditModeGlow`: the alpha of the nine-slice pieces on each Edit Mode system's `Selection` and its `MouseOverHighlight` (`ns.EditMode.DimBox`, dimmed again as each shows), our own boxes through `ns.EditMode.SetGlow`, and a row of our own anchored under `EditModeManagerFrame` with a Show Glow checkbox and the slider.
- **Wide Vendor Window**: `WideVendor`: Blizzard's `MERCHANT_ITEMS_PER_PAGE` raised to 20 while the window is closed (the one Blizzard value the addon writes), `MerchantItem13` to `20` made from Blizzard's template, and the window widened, with 11 to 20 laid out beside Blizzard's ten from hooks on each tab's update. Off with the controller interface.
- **Hide Bag and Menu Bars**: `HideMenuBars`: the bag bar and micro menu faded out until the mouse is over them, their buttons not taking the mouse while Show on Mouseover is off.
- **Hide Damage Meter**: `HideDamageMeter`: one alpha on Blizzard's `DamageMeter` frame (after `Blizzard_DamageMeter` loads, through `ns.AddOns.WhenLoaded`), which its session windows and their source windows are children of, faded in and out from a `Frames.Watcher` that looks at where the mouse is while the meter shows, the way Hide Minimap Buttons fades; shown in Edit Mode, with the controller interface, and in combat with Show in Combat. Its alpha from before goes back when it turns off.
- **Hide Zone Text**: `HideZoneText`: the zone, area, and territory font strings of Blizzard's zone text faded out, its two fading frames left to run.
- **Short Keybinds**: each action, pet, and extra action button's `UpdateHotkeys` (`SetHotkeys` on the pet bar) hooked, and its HotKey font string given `Keys.Short` of the bound key after Blizzard writes it; Blizzard's text put back when it turns off.
- **Hide Error Messages**: `HideErrors`: the error frame's UI_ERROR_MESSAGE heard in its place, and only the errors not hidden handed to it.
- **Loot Rolls**: the group loot rolls placed in Edit Mode, with their grow direction, spacing, and preview as Edit Mode settings, and the seconds left and roll counts on each.
- **Movable Framerate**
- **Local Time**: the calendar's and a few other realm times of day in the player's time while the clock's Use Local Time is on.
- **XP Bar Text**
- **Reputation Bar Text**: `RepBarText`: our text over each container's reputation bar as XP Bar Text does it (`StatusBars.Texts`), a tooltip of our own, and the watched faction moved to the one that last gained.
- **AddOns List**
- **Error Catcher**: while the controller interface is on it also checks the controller navigation's tables (`GamepadMode`, `SmartNavigation`) twice a second with an `ns.Taint` watcher, and notes each value an addon wrote for a blocked action's report.
- **Minimap Button**: its menu of quick toggles, picked by the player with the Customize button in its settings. After the modules, a Game Settings group lists `ns.GameToggles` (each until the player takes it out in Customize's Game Settings submenu, kept per profile in `gameToggles`), whichever module declared them and whether or not it's on.
- **Currency Bar**
- **Character Window**: a folder: the module, its durability bars, item details (each slot's item level from `ns.Equipment.ItemLevel`, as Item Levels shows it, and an enchant mark read from the link's enchant field, against `ns.Data.enchantable` as an `ns.GameData` set; the Inspect window's slots too, through a hook on `InspectPaperDollItemSlotButton_Update` once `Blizzard_InspectUI` loads), and equipped weapon skill colors. The slots by the side facing the character, `internal.SIDES`, are shared by the bars and the details.
- **Durability Warning**: once when worn gear drops below a durability the player picks and again when it breaks: a chat line, red error-frame text, and a sound, each an option.
- **Forever Quest Icons**
- **Quest Tracker**: a folder: the module (fonts, the box, fading, the watch list's sorting and filters, and untracking a turned-in quest the client leaves on the watch list, which a reorder would then break the tracker's layout with) and what it adds to the tracker's Quests header (the quest count, a button of ours over the title that opens the zone menu, with Current Zone Only and Hide Completed Quests as checkboxes at its top that set those options through `ns.SetOption`, and a row of buttons left of the collapse button, each behind its option: NPC Names, which sets the NPC Names CVars as Blizzard's dropdown does for Quest NPCs or All NPCs, and Interact Key, which sets `softTargetInteract` as Blizzard's Enable Interact Key checkbox does, 3 or 1). Those two are declared as `ns.GameToggles` at file load, with their keys (the named buttons in Bindings.xml are the Lib's, so the keys work with the header buttons off and with the module off), so the header buttons, the keys, and the Minimap Button's menu share one switch, and their tooltips name the bound key; they read the player's own value (`CVars.Own`), set it as the player's choice (`CVars.Choose`), and save nothing. The buttons are a list laid out right to left, so the count and the zone button sit left of whichever show. A third, Waypoint Style, is Waypoints' `waypointStyle` toggle, found by key (`GameToggles.Get`) since Waypoints loads later; its icon is the toggle's `Icon()`, grayed only while it can't be used, and redrawn on any `ns.OnModuleChanged`. Its line options (dim, progress colors) set only a font string's alpha and color after each update, and the quest tooltip hears `EventRegistry`'s `OnQuestBlockHeader.OnEnter`. It hooks each quest section's own `Update`, never calls the tracker's layout, and writes nothing on Blizzard's frames.
- **Quest Levels**
- **Quest Reputation**: the selected quest's `GetQuestLogRewardFactionInfo` rewards, after `QuestInfo_Display`: buttons of Blizzard's small reputation template in a frame of ours under the map's `MapQuestInfoRewardsFrame` (standing alone, with the panel resized after `QuestMapFrame_ShowQuestDetails`, when the quest has no other rewards), or lines on the end of `QuestInfoDescriptionText`.
- **Quest Item Sparkles**: keeps the CVar for the sparkle on quest items in the world on.
- **Quest Item Button**: a secure action button (`ForeverPlusPlusQuestItemButton`, `*type1` and `type2` set to `"item"`, so a Shift right click has no secure action and its PostClick hides the item instead) clicked by its key in `Bindings.xml`, re-pointed out of combat (`ns.AfterCombat`) to the item of the nearest quest: the quest log's special items, then usable quest items in the bags matched to log quests through QuestieDB when it's there; distance from `C_QuestLog.GetDistanceSqToQuest`, `WorldMap.QuestPoint`, or QuestieDB objective spawns on the zone map (its objectives, the creatures that drop its items, and its extra objectives, where the creature a quest's item is used on is), looked at again every few seconds while there's a choice. Only Near Its Quest leaves out a quest known to be far, the selected one too: further than its slider's yards, on another continent by the game's word, with every place QuestieDB lists for it (spawns and dungeons) on another map than the player's zone, or a dungeon or raid quest (the client's tag, else QuestieDB's raid flag) while the player isn't in an instance; a quest with no place known stays in, as does every quest where the player's own place can't be read. Items With No Known Place (`nowhere`, on by default, nested under it) off leaves out those with no place too (no distance, or no quest), except the selected quest's, and only outside an instance with the player's place readable. Items the player hid are in `hidden` (per character, as Quest Pins' hidden pins) and never candidates, so the key goes to the next one; Show Hidden Items (`module.actions`) opens a menu (`ns.Menus.Open`) of them by name, to show one again or all. The button fades rather than hides, so the key always has it; Edit Mode moves it.
- **Quest Pins**: a folder: the module, its index of quest starts by map read from QuestieDB a few milliseconds a frame, the rules for which quests the player can take, its turn-ins (`TurnIns.lua`: the log's quests ready to hand in, their QuestieDB finishers by map, and the quests Blizzard's own map already marks there, which the ? leaves to it), its world map pins (two `ns.MapPins` layers, the ! and the ?, with their own On Continent Maps; the ! pins' tooltip, while `ns.Keys.Detail()`, adds each quest's QuestieDB objectives text, finisher, and next quest), and its NPC tooltip lines; needs QuestieDB, off by default.
- **Talent Planner**: a folder: the module, reading the tree, drawing on it, the plan bar, and the level-up reminder.
- **Slash Commands**: `Commands`: `/rl`, `/clear`, `/kb` (shows `QuickKeybindFrame`, out of combat and Edit Mode), and `/pull` (`C_PartyInfo.DoCountdown`).
- **Chat Copy**
- **Short Channel Names**
- **Chat Levels**
- **Chat Sounds**: a sound from `ns.Sounds` on `CHAT_MSG_GUILD`, `_OFFICER`, `_PARTY`, and `_RAID` lines that aren't the player's own, each kind heard only while its checkbox is on, one sound to a burst.
- **Chat Filters**: `ChatFilters`: each kind's lines found with `ns.Chat.LinePatterns` from the client's format strings, built when it turns on. `CHAT_MSG_SYSTEM` lines are dropped by a filter (`ns.Chat.AddFilter`); a duel is dropped only when neither name is the player's. A `CHAT_MSG_CHANNEL_NOTICE` can't be dropped, since Blizzard's handler keeps its channel lists after the filters, so its filter only marks the window, and the line that window adds next (`ns.Chat.OnMessage`) is taken out with `RemoveMessagesByPredicate` when it reads as the notice. "Auction created." has no event (`ChatFrameUtil.AddSystemMessage`), so it isn't a kind. Forever++ Messages (`addon`) calls `ns.QuietModules` as it and the module change.
- **Quest Links**: Questie's plain-text quests in chat made Blizzard quest links, and with Show Quest Levels, the quest's tag (`ns.Quests.LevelTag`, the level from `ns.Quests.DifficultyLevel`, then QuestieDB, else asked for with `C_QuestLog.RequestLoadQuestByID` and tagged on `QUEST_DATA_LOAD_RESULT`) put before each of the game's quest links, inside its color but outside the hyperlink, so a Shift click links the game's own link again. The tags it wrote are remembered by quest and tag, to take off again.
- **Chat Font**
- **Chat Border**: a backdrop frame of ours in each chat window, around the window's `Background` texture, its alpha following Blizzard's fade of the window through `ns.Chat.OnFade`. With Include Edit Box, a second one as a child of the window's edit box and a dark texture of ours in it, Blizzard's six art textures there made see-through while it's on, and the border colored after the edit box's own focus calls (`SetFocusRegionsShown`, `SetFocusRegionVertexColors`).
- **Undimmed Edit Box**: `UndimmedEditBox`: each window's edit box set to alpha 1 again after Blizzard's `Deactivate` dims it to 0.35 (IM Style keeps it on screen), the idle ones dimmed again when off, and a notice with a button while Chat Style (`chatStyle`) isn't `im`.
- **Chat Link Tooltips**: `ChatLinkTooltips`: each window's `OnHyperlinkEnter` and `OnHyperlinkLeave` hooked (`module:HookScript`, through `ns.Chat.EachWindow`); a link `ns.Chat.HasTooltip` takes goes to `GameTooltip:SetHyperlink`, at the cursor or through `GameTooltip_SetDefaultAnchor`, and the leave hides the tooltip only while that window still owns it.
- **Edit Box on Top**: each window's edit box anchored above the window's `Background`, past the tabs, and the anchors it had (`ns.Frames.GetPoints`) put back when off. It also takes away the margin Edit Mode keeps under `ChatFrame1` for the edit box (`ns.Chat.SetMargin`), and gives it back when off.
- **Keep Chat Visible**: `PersistentChat`: chat doesn't fade.
- **Chat History**
- **Chat Arrow Keys**: Up and Down in the chat box recall what was sent, without Alt.
- **Social Button**
- **Chat Buttons on Every Tab**: `ChatButtonsEveryTab`: the children of `ChatFrame1`'s button frame (but its minimize button) given to the button frame of the docked tab in front, handed on after `FCFDock_SelectWindow`, and given back when off; our column follows through `ns.Chat.Layout`.
- **Hide Chat Buttons**: an alpha on each chat button, faded after Blizzard's own fade calls for the chat window, and the margin Edit Mode keeps left of `ChatFrame1` for the buttons taken away (`ns.Chat.SetMargin`).
- **Hide Chat Tabs**: an alpha on the art and name regions of each window's tab, following Blizzard's fade through `ns.Chat.OnFade`; the new-message glow is left alone.
- **Hide Combat Log Tab**: the tab scaled to almost nothing while the log is docked.
- **Movable Combat Log Tab**: clears the log window's `isStaticDocked`, so its tab is drawn among the other windows' in the dock's saved order. The one field written on a Blizzard frame.
- **Chat Tab Resizing**: `ChatTabResize`: a hook on `ChatFrame1Tab`'s `OnDragStart`, which Blizzard leaves empty for the main window, sizes `ChatFrame1` from its top (`StartSizing("TOP")`) until the button is let go (`IsMouseButtonDown`, as `FCFTab_OnUpdate` watches it). With Save to Edit Mode (on by default) the new height goes into the Edit Mode layout in use once the drag ends, out of combat, through `ns.EditMode.SaveSettings`; never through `EditModeManagerFrame`, which would taint it. With the option off, or one of Blizzard's preset layouts in use (a notice says so), the height lasts until Edit Mode lays the window out again.
- **Whisper Window**: a folder: the module and its window.

## API.lua

- The public API other addons read, the global `ForeverPlusPlusAPI.v1` (documented in `docs/api.md`): thin, read-only wrappers over `Lib/` (auction prices, disenchanting, players seen, colors, instances, gathering, the map pin, modules and their options, the profile in use) and over what modules offer through `ns.Providers` while they're on (Upgrade Arrows' scores, Flight Timer's times and flights, Waypoints' arrow target, Gathering Map's nodes, Points of Interest's learned flight points), and callbacks (`READY`, `PRICES_UPDATED`, `UPGRADES_UPDATED`, `MODULE_TOGGLED`, `OPTION_CHANGED`, `WAYPOINT_CHANGED`, `GATHERING_NODES_UPDATED`, `GATHERED`, `FLIGHT_STARTED`, `FLIGHT_ENDED`, `PROFILE_CHANGED`, fired through `ns.API.Fire`).
- It reads modules and options but never changes them: they're the player's.
- The one thing a caller adds is a module of its own (`RegisterModule` and `GetPluginKit`, through `Lib/Plugins.lua`): what a plugin may set on its handle and what the kit holds is `docs/api.md`'s Plugins section. It is marked experimental there since 1.6.0 and may still change; once the mark is gone it is part of `v1`'s promise.
- Every call is wrapped so an error of ours returns nil instead of breaking the caller, and returns copies, never our tables.
- `v1` only grows: never rename, remove, or change what a function or return value means.
- A breaking change is a `v2` beside it.
- Add a function here when `Lib/` gains data another addon could want, and to `docs/api.md` and the offline tests with it.

## Changelog.lua

- The release notes as data (`ns.changelog`) for the Changelog page, since the game can't read `CHANGELOG.md` (at the repo root).
- Keep the two the same.
- An entry is `{ name, text }` with a module's title (or `L.CHANGELOG_SETTINGS`, `L.CHANGELOG_COMMANDS`) as its name, which the page's By Module view groups by.
- A plain line goes under General.

## Settings/

- The Settings pages.
- `Settings.lua` has Modules as the top Forever++ entry (a list of the modules with a checkbox each, grouped under a label per category, and the selected one's description and options beside it), a page per module `BuildPage`, and what the other pages share (`ns.SettingsUI`).
- `Profiles.lua` the Profiles page right after it (this character's and new characters' profile, the profiles with who uses each, the preset each is based on (Based On), their characters, and Export and Import), `Debug.lua` draws the Debug module's page, and `Changelog.lua` and `About.lua` (version, link buttons, credits, the addons we work with, and the searchable commands) the rest.

## CI and releases (`check.yml`)

- On every push, checks Lua 5.1 syntax, runs `tests/run.lua`, checks ASCII and that the TOC and the files match, runs wowlua-ls (pinned, Forever flavor) and fails on any finding not in `tests/wowlua-baseline.txt`, then uploads the addon folder as a zip artifact.
- Pushing a `v*` tag also makes a GitHub release with the zip and uploads it to CurseForge (secret `CF_API_KEY`, variables `CF_PROJECT_ID` and `CF_GAME_VERSION_IDS`).
- Bump `## Version` in the TOC to match first, and add the release's notes to `CHANGELOG.md` and `Changelog.lua` (the release stops if any of those is missing).
- A tag with a suffix (`v1.2.0-beta.1`) is a pre-release on GitHub and a beta on CurseForge.
- The GitHub release and the CurseForge upload are separate jobs: re-running the release job replaces the zip and notes, but re-run the CurseForge job only when it failed, or CurseForge gets a second file.
- Wago ([addons.wago.io/addons/foreverplusplus](https://addons.wago.io/addons/foreverplusplus)) imports each GitHub release by itself (its GitHub release import, through a webhook on the repo), so nobody uploads there by hand.

## The description (`docs/description.md`)

- The project description on CurseForge and Wago.
- Nothing syncs it: CurseForge's upload API takes only files, and Wago's description is edited on its site, so paste it into both by hand after it changes.
- Its Modules and Commands sections are the README's tables as lists (without the developer-only commands).
- Keep them the same, with links that work off GitHub.

## Generated data (`tools/datagen/`)

- The generator of data files made from the client's database tables (not shipped).
- `lua5.1 tools/datagen/generate.lua [build]` downloads the tables it needs for a `wowf` build from wago.tools with curl (the latest build when none is given; `--latest` only prints it), caches them in `cache/` (ignored by git), and writes every generated file: Unexplored Areas' `Data.lua` (WorldMapOverlay, WorldMapOverlayTile, UiMapXMapArt, UiMap), Professions' `Data.lua` (SkillLineAbility, SkillLine, ItemEffect, ItemXItemEffect, ItemSparse, TradeSkillCategory, SpellEffect: each recipe's yellow and gray levels, skill line, spell, and teaching item with its skill, the Season of Discovery recipe categories Unlearned Recipes leaves out, and each Craftsman's Writ's item, quest, and recipe), `Lib/Generated/ExplorableMaps.lua` (the same four tables as Unexplored Areas: the map art that has areas to explore, for `ns.WorldMap.Explored`), `Lib/Generated/InstanceLevels.lua` (LFGDungeons, ContentTuning, Map, AreaTable: each instance's dungeon finder level), `Lib/Generated/DisenchantBrackets.lua` (ItemDisenchantLoot), `Lib/Generated/LockboxSkills.lua` (ItemSparse, Lock: each lockbox's Lockpicking), `Lib/Generated/ComprehendScrolls.lua` (ItemSparse: the items that need skill line 3012), `Lib/Generated/WeaponBuffs.lua` (ItemEffect, ItemXItemEffect, SpellEffect, SpellEquippedItems, SpellName: each item whose use puts a temporary buff on a weapon, with the mask of weapon subclasses it goes on), `Lib/Generated/Restores.lua` (Item, ItemSparse, ItemEffect, ItemXItemEffect, SpellEffect, SpellName: each consumable whose use only gives back health or mana, at once or over time, with its kind, amounts, and level; food that makes you Well Fed, potions with a cost, elixirs, and runes left out), `Lib/Generated/TaxiRoutes.lua` (TaxiPath, TaxiPathNode: each direct flight's length and what flying through a stop saves), `Lib/Generated/NewItems.lua` (Item, less the Item table of the Classic Era build `CLASSIC_BUILD` names, the last before Season of Discovery: the items Classic never had, as runs of IDs), and `Reference.txt`, what the tables say about data kept by hand (the Map table's dungeons and raids against `Data/Instances.lua`, TaxiNodes' flight points and TaxiPathNode's transport stops in zone percent, for `Data/PointsOfInterest.lua`), so a new build's diff shows what to check there. It also writes `tests/data/GameText.lua` (GlobalStrings, CreatureType, TaxiNodes, AreaTable, each in every language the TOC has a `Locales/` folder for): the client's text for each tag an enUS key names with `[game: TAG]` or `[quotes: TAG]` (read by `localenotes.lua`), and its names for the places in `Data/PointsOfInterest.lua`, which the `locales` spec holds every language to ([translations.md](translations.md)). A generator lists such tables in `localized`, and the script fetches each with `&locale=<code>`.
- With `--terrain`, it also writes `Lib/Generated/ZoneCrossings.lua` (UiMap, UiMapAssignment, AreaTable, Map, and the continents' own map files: each WDT, every tile's root ADT, and the tex0 and obj0 ADTs of each tile near a border, from wago.tools' CASC file API by file ID, and wowdev's verified listfile for the ground textures' names, kept as `cache/tilesets.csv`). `terrain.lua` reads a tile into cells 25/3 yards across (zone, height, how steep it is to cross each way along its gentlest line, holes, water depth), a tex0 into how much of each cell each ground texture covers (`Textures`) and where a texture lies in ribbons as a road does (`Ribbons`), and an obj0 into the buildings' boxes (`Objects`), and caches each as text in `cache/<build>/terrain/`. `zonecrossings.lua` then finds the crossings in order of how sure they are: where a painted road crosses a border (and which zone it goes on into), tunnels (a building with a hole in the ground in two zones), areas the game names in both zones, the cheapest way over open ground between two zones' cores away from those (marked rough when it climbs or swims and is no ramp), and a road that runs up to a border and stops when nothing surer joins the two zones. It puts an arrow on each side's map, a set share of the map's width inside the zone, back along the road and pointing along it, sets one that would stand on another icon the addon places on that map (`Icons` reads `Data/PointsOfInterest.lua`: dungeons, flight masters, boats, zeppelins, the tram, spirit healers, and capitals, each at its size at 100 percent on a map 700 pixels across) to the nearest clear spot in its zone, beside the icon along the border before deeper in and at most an arrow and a half away (`clearSpot`; one with none stays, and the addon draws it under the icon), and takes out repeats (its header has the steps, and `LIMITS` every threshold). Some 3,900 files at wago.tools' rate limit take about four hours the first time, so without `--terrain` the file is left as it is, and its header names the build it came from. The daily workflow doesn't pass it.
- `BUILD` is the build they came from.
- Never edit a generated file by hand: change the generator (one module per file, listed in `generators.lua`) and run it again.
- Output is sorted, so the same build gives the same bytes.
- `summary.lua` counts the entries added, removed, and changed between two copies.
- `survey.lua [build]` prints what the tables hold for data kept by hand (locks, suffixes, sets, flights, levels, recipes, factions, disenchanting) against the addon's seeds.
- `docs/table-survey.md` is its write-up for one build.

## The table data workflow (`table-data.yml`)

- Daily and by hand, compares wago.tools' latest `wowf` build with `tools/datagen/BUILD`.
- When it's newer, regenerates, runs check.yml's syntax, ASCII, and offline test checks on the result, and opens a pull request from `data/build-<build>` (one per build; an older open one is closed as superseded, and a build whose pull request was closed gets no other until its branch is deleted).
- It alone may write (`contents` and `pull-requests` on its job).
- It needs "Allow GitHub Actions to create and approve pull requests" on (Settings > Actions > General), and Check doesn't run on its branch by itself.
- An unreachable wago.tools is a warning.
- A generator error fails the run.

## The checker (`.wowluarc.json`)

- Settings for [wowlua-ls](https://github.com/TradeSkillMaster/wowlua-ls), TradeSkillMaster's WoW-aware checker: the Forever flavor, so it checks secret values, and the folders it skips.
- It learns the addon's own secret guards (`ns.IsReadable`, `ns.IsText`, `ns.IsNumber`) from their `---@secret-guard` lines in `Lib/Secret.lua`.

## Tests

- `tests/` holds the offline tests: a spec in `tests/spec/` for each area of pure-logic `Lib/` code, named for it (`store`, `talentplan`, `profileshare`, `questiedb` against a made-up stub of its API, `dungeonmaps` against a stub of DungeonJournal, and so on), Core's module lifecycle on stub frames and a stub clock (modules and parts turning on and off, `OnWhile`, dropdown parts, owned timers, `/fpp set`, presets and profiles based on one, switched live), the public API, and checks across the addon: no file writes a global the Lua rules don't allow (plainly or through `_G`), and every global it reads is Lua's or in `.luarc.json` (`globals`, from each file's bytecode), every `L.KEY` the code uses is defined in `Locales/enUS/` (`locales`), every file loads offline without making a frame, hook, timer, or event listener, and every module's settings are well formed, with defaults that fit and `requires`, `slider`, and `conflicts` naming real options (`modules`), every Lib file has a row in `AGENTS.md`'s Lib tables and a place here, and every click hint is written as Blizzard's are (`docs`), the TOC's version, `Changelog.lua`, and `CHANGELOG.md` agree (`release`), and the rules a machine can check exactly hold: each file's first line, no removed Classic globals, no `COMBAT_LOG_EVENT_UNFILTERED`, `WOW_PROJECT_ID`, `print`, and `IsInInstance` only where allowed, no tabs or trailing spaces (`rules`).
- They need only Lua 5.1, no client: `lua5.1 tests/run.lua` from the repo root (CI runs it after the syntax check), or `lua5.1 tests/run.lua store` for the specs with that in their name.
- Each spec gets a fresh copy of the addon with the real `Lib/` and `Locales/enUS/` files against stubbed WoW globals, so specs can't depend on each other.
- A Lib file that caches a global at load needs that global stubbed before it loads (`tests/lib/env.lua`, or `T.load` after the stub).
- `tests/README.md` says how to write one.
- Add a check when you change or add Lib logic that has no frames in it, a spec when you add a Lib file, and a check in the `core_*` specs (each on a fresh real Core, `T.Core()`) when you change how Core turns modules on and off.
- Don't test frame or UI code.
- CI also runs wowlua-ls (`wowlua_ls check .`, release binaries on its GitHub page) for types and secret values.
- `tests/wowlua.lua` compares its findings with `tests/wowlua-baseline.txt` and fails on a new one.
- A new finding is usually a real problem: fix it, or, when it's the checker's mistake, add it with `--update` and say why in the commit.
- Fixing one means taking it out of the baseline too (`--update` does it).

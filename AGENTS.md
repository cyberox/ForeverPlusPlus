# AGENTS.md

Rules for anyone changing this repository, human or AI. `CLAUDE.md` imports this file; edit rules here only.

Keep this file short. It says what exists and what the rules are. The detail is in other docs, and nothing we've learned gets dropped: move it there instead.

| For | Read |
| --- | --- |
| What each `Lib/` file, `Core.lua`, and each module holds, function by function, and the CI, data, and test details | [docs/architecture.md](docs/architecture.md) |
| Every Settings rule in full, with reasons, edge cases, and examples | [docs/settings.md](docs/settings.md) |
| What we know about the Forever client, with sources | [docs/forever-api.md](docs/forever-api.md) |
| What each module does for players, and "Add a module" step by step | [README.md](README.md) |
| Languages: whose words a string is, the notes in the locale files, the checks, and how to change a string | [docs/translations.md](docs/translations.md) |

## What Forever++ is

A World of Warcraft addon for **WoW: Forever** that adds to and changes the default UI in small, separate modules.

- It enhances Blizzard's UI. It is **not** a UI replacement: no new unit frames, action bars, or skins of the whole interface.
- Every change should look like Blizzard shipped it: Blizzard fonts, atlases, templates, colors, and spacing. A player should not be able to tell where Blizzard stops and Forever++ starts.
- Every change should be seamless: no setup, no popups at login, sensible defaults, and nothing that breaks when a module is off.
  - The one exception is a fresh install's first login, which asks once which preset to start from (`ns.OfferPresets`), so a player with a UI replacement can start with nothing on. Cancel keeps Recommended Defaults. Never add another.

| What | Value |
| --- | --- |
| Folder / addon name | `ForeverPlusPlus` |
| Display name | `Forever++` |
| Slash commands | `/fpp`, `/forever++` |
| SavedVariables | `ForeverPlusPlusDB`, `ForeverPlusPlusPlayersDB` (players seen), and `ForeverPlusPlusCharDB` per character |
| Interface | `16001` |

## Project map

There is no build step or library folder. Plain Lua, loaded straight from the TOC; CI only zips the folder.

### Repository

| Path | What it is |
| --- | --- |
| `ForeverPlusPlus/` | The shipped addon, linked into the client's `Interface\AddOns`. |
| `README.md` | For players and contributors: the module list, install, settings, commands, and "Add a module". |
| `CHANGELOG.md` | Each release's notes, read by the release jobs. `ForeverPlusPlus/Changelog.lua` has the same notes for the game. |
| `docs/architecture.md` | The detail behind this project map: what every part of the addon holds. |
| `docs/settings.md` | The Settings rules in full. |
| `docs/settings-audit.md` | Where the modules' look options differed, what was made the same, and what was left and why. |
| `docs/settings-groups.md` | The 2.0 Settings page's map: the nine groups, each one's modules, and which of 1.10.0's modules became their parts. |
| `docs/settings-layout.md` | The 2.0 Settings page's layout, with diagrams: the list and the module's page, in Blizzard's panel, our own window, and with a controller. The panel's page and the window are built; the controller form is not. Its Home tab, Favorites, and What's New tour were built and taken out. |
| `docs/forever-api.md` | What we know about the Forever client API, with sources and how sure we are. |
| `docs/api.md` | The public API for addon authors. Keep it the same as `API.lua`. |
| `docs/questiedb.md` | The QuestieDB addon's API as read from its source, how `Lib/QuestieDB.lua` uses it, and the in-game checks still to do. |
| `docs/stat-weights.md` | Upgrade Arrows' default stat weights, how each was worked out, and the sources. |
| `docs/description.md` | The project description on CurseForge and Wago. Nothing syncs it; paste it into both by hand after it changes. |
| `docs/table-survey.md` | What the client's tables hold for data kept by hand, for one build (`tools/datagen/survey.lua`). |
| `docs/translations.md` | How the languages work: the notes in the locale files, the checks, changing a string, and adding a language. |
| `tests/` | Offline tests (see Verification and `tests/README.md`). |
| `tools/datagen/` | Generates data files from the client's database tables (see Generated data). Not shipped. |
| `tools/board/` | The Forever++ Board, a private Claude artifact: `index.html` is its page, and `build.mjs` (Node) writes its data from git, the release notes and TOC, GitHub, CurseForge, and the inbox task's state into `out/`, which git ignores. Its header says how to run and publish it. Not shipped. |
| `tools/check.sh` | What CI checks, run locally: the offline tests (with CI's syntax, ASCII, and TOC steps in them), and wowlua-ls (the version `check.yml` pins, downloaded once into `tools/check-cache/`, which git ignores) against its baseline. Not shipped. |
| `.githooks/pre-commit` | Runs `tools/check.sh` before every commit. Turned on once per clone, for all its worktrees: `git config core.hooksPath .githooks`. |
| `.github/workflows/check.yml` | CI and releases (see Releases). |
| `.github/workflows/table-data.yml` | Regenerates the table data for a new game build and opens a pull request. |
| `.github/ISSUE_TEMPLATE/` | The bug report and feature request forms. |
| `.luarc.json` | LuaLS settings: Lua 5.1 and the known globals. |
| `.wowluarc.json` | Settings for [wowlua-ls](https://github.com/TradeSkillMaster/wowlua-ls), the WoW-aware checker: Forever flavor, and the folders it skips. |
| `LICENSE` | MIT. |

### The addon folder

Load order is the TOC's: `Core.lua`, `Commands.lua`, `Locales/`, `Data/`, `Lib/`, `Modules/`, `API.lua`, `Changelog.lua`, `Settings/`, `Init.lua`.

| Path | What it is |
| --- | --- |
| `ForeverPlusPlus.toc` | Metadata and load order. |
| `Bindings.xml` | Keys in Blizzard's Key Bindings, in a Forever++ section of their own (`category="BINDING_HEADER_FOREVERPLUSPLUS"`: Target Markers' ring, Quest Item Button, Fishing's Fishing Mode, Lib/GameToggles' switches, Chat Toggle, Quick Disenchant, Bank Snapshot). The game loads it by itself; it isn't in the TOC. |
| `Core.lua` | The shared `ns`: events, modules and parts, saved settings, hooks, timers, migrations, printing, and the locale table `ns.L`. |
| `Commands.lua` | `/fpp` and its subcommands, `/fpp set` and `toggle`, and the Defaults popup's resets (`ns.ApplyPreset`, `ns.UsePreset`). |
| `Locales/<language>/*.lua` | Player-facing text, a file per category. `enUS/` has every key and is the fallback, and its comments say whose words each string is. Another language (`ruRU/`, `zhCN/`, `zhTW/`, `deDE/`, `koKR/`) has every key outside enUS's `[english]` blocks, and `Places.lua` for place names. |
| `Data/*.lua` | Game data kept by hand, in one place so a patch's change is one edit: plain tables on `ns.Data`, with where each came from. `Instances.lua` (the dungeons and raids, and their map art), `Professions.lua` (herbs, veins, chests, pools, fishing gear, tools, skeleton keys), `Spells.lua` (spell IDs more than one file uses, through `ns.Data.Spell`), `Items.lua` (the containers Auto Open Containers leaves, the sleeping bags, and each class's reagents with the spells that use them), `Buffs.lua` (Smart Buff's), `PointsOfInterest.lua` (where dungeon entrances, flight masters, boats, and spirit healers are on each zone's map), `ZoneInfo.lua` (each zone's levels, fishing skill, herbs, and ores), `Townsfolk.lua` (the words in NPC titles that tell trainers and vendors apart), `ZoneCrossings.lua` (Zone Crossings' arrows added by hand, and the generated ones to leave out), `TrainerSpells.lua` (per class, the generated class spells no trainer sells, those a quest teaches, and the few a trainer sells from another skill line), `HitCaps.lua` (the hit caps the game's Hit Chance tooltip states, behind what `Lib/HitCap.lua` reads from it), `Overlaps.lua` (other addons that do the same job as one of our modules or parts, for Settings' notice: `ns.OtherAddons.Overlap`). No logic, but the small reads in `Overlaps.lua` of whether the other addon has that feature on. |
| `Lib/*.lua` | Shared services any module can use. They cost nothing until a module uses them. |
| `Modules/<Category>/` | One change each. |
| `API.lua` | The public API, `ForeverPlusPlusAPI.v1`. |
| `Changelog.lua` | The release notes as data (`ns.changelog`) for the Changelog page. An entry is `{ name, text }`, `name` a module's title (or `L.CHANGELOG_SETTINGS`, `L.CHANGELOG_COMMANDS`); a plain line goes under General. |
| `Settings/` | The Settings pages: `Model.lua` (what the Settings page shows, with no frames: `ns.SettingsModel`), `Settings.lua` (what the pages share as `ns.SettingsUI`, and opening at a place), `Page.lua` (the Settings page: group tabs, the list, a module's page), `Window.lua` (the same page in a window of our own, which `/fpp` opens), `Profiles.lua`, `Debug.lua`, `Changelog.lua`, `About.lua`. |
| `Init.lua` | Loaded last; calls `ns.Start()` at `PLAYER_LOGIN`. |
| `Media/Icon.tga` | The addon icon (64x64, 32-bit uncompressed TGA), made from `docs/project-icon.png`. |

### Core

What `Core.lua` gives every file through `ns`:

- **Events:** `ns.On`, `ns.Off`, `ns.OnUnit` (a UNIT_* event of one or two units), `ns.HasEvent` (before an event a patch may add or drop).
- **Modules:** `ns.NewModule`, `ns.SetEnabled`, `ns.OnModuleChanged`. A module made of parts uses `module:NewPart`; `ns.PartOn` says whether one is on, and `ns.OptionOn` whether an option does anything as things are set (what Settings greys out by). A part declares its notices, buttons, presets, kept data, and availability on itself, as a module does ([docs/settings.md](docs/settings.md#parts)). `ns.Switches` and `ns.Switch(id)` give every module and checkbox part as one kind of thing to list and turn on and off.
- **While a module is on:** `module:On`, `module:OnUnit`, `module:OnWhile(when, events)`, `module:Hook`, `module:HookScript`, `module:TooltipPostCall`, `module:TooltipLinePreCall`. These stop or do nothing while the module is off, and skip a target this client doesn't have.
- **Timers:** `ns.Frames.Timer(module)` and `ns.Frames.Coalesce(fn, delay, module)` are cancelled when their module turns off.
- **Settings:** `module.db`, `ns.Options` (a list of options with groups opened out), `ns.SetOption`, `ns.ResetOption`, `ns.BaseValue`, `ns.Migrate`, `ns.MigrateCharacter`, `ns.MoveSettings`, `ns.ChangeProfile`.
- **Combat:** `ns.AfterCombat(fn)` runs it now or once combat ends.
- **Chat:** `ns.Print`, `module:Print` with `ns.ChatOption` (Global, Off, Forever++ Style, or Game Style, `ns.PrintSystem`; Global is Text Style's choice, `ns.ChatGlobal`), and `ns.QuietModules` (Chat Filters' switch that quiets every `module:Print` at once).

### Lib

One line here says what each file is for. [docs/architecture.md](docs/architecture.md) lists what each one offers, and the file's header comment says how it works.

**Saved data and settings**

| File | `ns` | For |
| --- | --- | --- |
| `Options.lua` | `OptionWith`, `Prefixed`, `IsChoice` | Whether a dropdown takes a value (`IsChoice`: one of its choices, or a color option's `"#rrggbb"`). An option with a module's own fields laid over a helper's, which every option helper builds with: each takes the key (unless it's fixed), then `extra` (`section`, `requires`, `name`, `description`, ...). And a part's settings under its prefix in its module's, declared and read by their plain names (`Prefixed.Defaults`, `Options`, `View`, `Key`), for parts that were modules with the same setting names. First of the Lib files. |
| `OtherAddons.lua` | `OtherAddons` | Whether we work with each other addon the player has, read from the Compatible Addons module's parts (`On`: `bagAddons`, `openMap`, `journal`, `polestar`, `questieDB`, `totalRP3`, `levelingBiS`), whether an item mark shows in another addon's window (`Shows`, `MarkKey`), and being told when one changes (`OnChanged`). And another addon doing the same job as one of our modules or parts, from `Data/Overlaps.lua` (`Overlap`, `Overlaps`, `OverlapOn`). Any Lib file or module that reads another addon asks here first, and a new addon we work with gets a part there. |
| `Store.lua` | `Store` | The saved variables' layout and version, the steps that bring an old one up to date, and the `module.db` each module reads through the profile in use. A merge's or rename's move, written once for login and imports (`Move`, `ApplyMoves`, `MoveModule`, `MoveKeys`, `MergeParts`, `MoveCharacterData`, `Rekey`, and `KeyedByModule` for tables by module name; `Was`, what a gone module read, `Put`, saving only a value that differs from what the profile reads, and `ChoiceToCheckbox`, a dropdown part with an Off made a checkbox part with a dropdown under it), and where a module or option went, for the API and `/fpp` (`ModuleMoved`, `MovedModule`, `MovedOn`, `OptionMoved`, `MovedOption`), and whether the saved file has a module on, read before login (`SavedOn`). |
| `Presets.lua` | `Presets` | Named presets on top of the defaults (today All Modules Off, `off`, which turns every module off with none naming it, and Developer's Defaults, `developer`), each module's part declared in its own `module.presets`, and the popup button that opens a menu of every preset, each with its description as a tooltip (`MenuButton`). |
| `Profiles.lua` | `Profiles` | Profiles: made, copied, based on a preset, renamed, deleted, and switched live. |
| `ProfileShare.lua` | `ProfileShare` | A profile as one line of text, and pasted text checked before it's imported, with the moves since its layout (`Store.ApplyMoves`). |
| `GameData.lua` | `GameData` | Game data a patch can change: a seed the addon ships plus what play taught it, and single IDs Self Test checks. |
| `CVars.lua` | `CVars` | Setting CVars and putting the player's values back, waiting out combat (`Set`, `Restore`, `Bind`, `Hold`, `OffNotice`), the player's own value and choice while a module holds one (`Own`, `Choose`, `SetOwn`), one a module no longer sets let go without undoing the player's choice since (`Forget`, `Release`), each holder's kept values put back at login if it's off (`Track`, with a key for a part's own table), and snapshots of many to put back (`Snapshot`, `Changes`). |
| `FishingSound.lua` | `FishingSound` | Louder Bobber, the sound options for Fishing's two parts (`Options`), and the volumes held while either fishes, put back once none does (`Hold`). |
| `GameToggles.lua` | `GameToggles` | Quick toggles for the game's own settings that a module declares (`New`), or a module's own option (`game = false`), listed for anything to offer (`List`, `Get`), each click waiting out combat (`Click`), a second toggle a button's right click clicks (`right`), a button's click and right click swapped by the player (`SwapClicks`, `ClickedBy`, `IsClick`), a change no event tells of (`Changed`, `OnChanged`), and each one's key in Key Bindings, on a hidden button of the Lib's made at login (`Key`). |
| `Providers.lua` | `Providers` | What a module offers outside itself while it's on, by name, for `API.lua`. |
| `Plugins.lua` | `Plugins` | Modules another addon adds through the public API: a checked handle, never our module table. |
| `StandIns.lua` | `StandIns` | Standing in for an addon that isn't installed, for API Compatibility's Auctionator, Pawn, and TomTom: its globals set only where nothing is and taken away only while still ours (`Claim`, `Release`, `Owns`, `Taken`), our stat weights and an item's stats in Pawn's stat names (`PAWN_KEYS`, `PawnValues`, `PawnStats`, `PawnValue`), a price's age as Auctionator counts it (`AuctionAge`), and an event bus shaped as Auctionator's (`NewBus`). |
| `Players.lua` | `Players` | The class, level, race, and guild of players seen, saved in `ForeverPlusPlusPlayersDB` while a module uses it, each kept by kind (friend, guild, group, other) to a limit of its own so strangers never push out friends or guildmates, a player's level from their GUID or as last seen (`Level`), and what a who result printed in chat says (`ParseWho`). |
| `Characters.lua` | `Characters` | This account's characters, saved in `ForeverPlusPlusDB.inventory` by GUID while a module uses it (`Use`, `Release`): each one's name, realm, class, level, and gold, in order with this realm's first (`List`), how many of an item each holds in its bags and bank (`Count`, and `Here` for this character, live), its bank slot by slot as last seen, for a module that asks (`Use(owner, { bankSlots = true })`, `BankSlots`, `BankOpen`), one dropped (`Forget`, and `ForgetAction`, a module's Forget Character button), being told when one changes (`OnChanged`), and a full name with its surname (`FullName`, `Separator`) in its class color (`Label`), and whether two realms match, one Forever didn't give matching any (`SameRealm`). Took Item Count's bank counts in layout 46. |
| `Prices.lua` | `Prices` | Auction prices and items by name, from Auction House's Auction Prices, what a vendor pays (`Vendor`), the auction house's cut (`CUT`), the price an item is worth posting at (`PostPrice`, `Worth`), the bag items worth posting, by the one rule Quick Post and Mail's Bank Alt share (`BagItems`), the lowest price in one item's search results (`LowestListing`), and keeping a price such a search found (`Learn`), and a price's age as words, to the day for Auctionator's (`AgeText`), and being told when a scan of the whole house finished (`OnScanned`). |

**Values and text**

| File | `ns` | For |
| --- | --- | --- |
| `Secret.lua` | `IsReadable`, `IsText`, `IsNumber`, `IsTrue`, `IsTrueOrSecret`, `AurasReadable`, `EachAura`, `HealthStepCurve`, `EmptyStepCurve` | Guards for values that may be secret, and curves that turn secret health or a secret power into a widget value, a power's at any share of its most (`EmptyStepCurve`'s `from`: whether a cost can be paid). |
| `Colors.lua` | `Colors` | Shared colors: color codes, class, level range, a level's difficulty (`Difficulty`), faction, an NPC's reaction (`Reaction`), an item quality (`Quality`), one per stat, and how bright a color looks with a dark one brightened keeping its hue (`Luminance`, `Lift`). And the color option every color dropdown is (`Option`): its choices each with its color, a square of it before the name (`ChoiceText`, `Swatch`, a rule's in stripes: `RULE_CLASS`, `RULE_REACTION`, `RULE_DIFFICULTY`), a color of the player's own saved as `"#rrggbb"` (`ParseCustom`, `CustomValue`, `IsCustom`), the value read as r, g, b (`Read`), and Blizzard's color picker (`OpenPicker`). |
| `Text.lua` | `Text` | Numbers, durations ("3 Seconds", "12m ago"), yards, version compare, stripping escape codes, lowercase in any language we ship (`Lower`), and the client's format strings as patterns, filled in (`Fill`), and read back from a line (`FormatArgs`). |
| `Money.lua` | `Money`, `MoneyShort` | Copper as coin text. |
| `Fonts.lua` | `Fonts` | The game's fonts a font dropdown offers, and the Outline and Smooth Text (Slug) options every module's text shares (`OutlineOption`, `SmoothOption`, the pair as one group `TextOptions`), turned into `SetFont`'s flags (`Flags`, `Set`, `Apply`, `Restore`), with Global, their default, read from the Text Style module (`GLOBAL`, `Global`, `Outline`, `Smooth`, `Face`, `Follow`, and `OnGlobalChanged` for Lib code). |
| `Keys.lua` | `Keys` | The Skip Key dropdown and whether its key is held, its keys as choices another way (`Choices`: without None, with an Off) and a key's name (`Name`), a key binding in short for a button's label (`Short`), the key labels on our own buttons sized and styled as Keybind Text, else Text Style, says (`Label`), and opening Key Bindings (`OpenBindings`). |
| `Gamepad.lua` | `Gamepad` | The controller interface: whether it's on (`On`), the notices of a module it hides or limits, its buttons by where they sit (`BUTTON`), reading one and a press of one (`Down`, `Press`), how the player's controller labels one, and click hints written for it. |
| `Sounds.lua` | `Sounds` | The alert sounds every Sound dropdown offers, the dropdown itself (`Option`), and playing one, and the game's own whisper sound muted while a module plays one in its place (`MuteWhisper`). |
| `RealmTime.lua` | `RealmTime` | Realm time moved to the player's clock. |
| `Slash.lua` | `Slash` | Slash commands a module adds and takes away live. |
| `Profiler.lua` | `Profiler` | Times calls into each module's code, and counts the memory they make, while the Profiler page records. |
| `Errors.lua` | `Errors` | Error Catcher's counts and window, for the minimap button, and an entry of another kind added to its list (`Report`). And the calls the game may refuse an addon, noted by the module that makes one just before (`Note`), for Error Catcher to name with a blocked action (`Recent`) and for the module to stop repeating one that was refused (`Refused`). |
| `Taint.lua` | `Taint` | Which of Blizzard's stored values an addon wrote: a watcher over a list of tables that notes each one the first time it's seen (`New`, `Check`), for Error Catcher and Taint Watcher. |
| `AddOns.lua` | `AddOns` | Waiting for a load-on-demand addon, and this character's addons as a set to save and put back (`States`, `Changes`, `Apply`). |

**Frames and windows**

| File | `ns` | For |
| --- | --- | --- |
| `Frames.lua` | `Frames` | Atlas and template checks, a tooltip box whose border and background the player sets (`StyledBox`, `StyleBox`, with `BorderOption` and `BackgroundOption`), its border the player frame's bronze rim on black instead (`BorderStyleOption`, `BoxBackground`) and thicker or thinner, growing out from the box (`BorderSizeOption`), all four as one group (`BoxOptions`), every percent size slider's range (`SCALE`, `ScaleOption`), every opacity slider (`OpacityOption`), Blizzard's panel button, saved anchors, our portrait windows (and the frame alone for a preview's second one, `PortraitFrame`), Escape to close, a line in the raid warning's look that never calls Blizzard's (`RaidWarning`, and `NewRaidWarning` and `SetRaidWarning` for a preview's second one), `Coalesce`, `Timer`, `Throttled`, and an alpha held on a frame whatever else sets it meanwhile (`HoldAlpha`, `ReleaseAlpha`, `HeldAlpha`). |
| `Menus.lua` | `Menus` | A context menu at the cursor (`Open`): Blizzard's, or a list of our own while the controller interface is on (`Gamepad.On`), where Blizzard's opened by an addon breaks the controller's focus. A dropdown's menu goes through `SetupDropdown`. Never `MenuUtil.CreateContextMenu` or a dropdown's `SetupMenu` directly. |
| `Confirm.lua` | `Confirm`, `ConfirmChoice`, `ConfirmButtons`, `Prompt`, `PromptName`, `ClosePopup` | Yes/no popups, ones with two or three choices beside a Cancel that can be named for what it keeps, and text popups: Blizzard's, or a frame of our own while the controller interface is on. `ClosePopup` closes one of Blizzard's own, and leaves it up with the controller interface on. Never `StaticPopup_Show` or `StaticPopup_Hide` directly. |
| `EditMode.lua` | `EditMode` | Our own frames in Blizzard's Edit Mode, looking and working like Blizzard's (`RegisterModule`, and the scale slider every one shares, `Scale`, with the same value's Scale on the Settings page, `ScaleOption`), a frame of one line of text sized to hug it at its scale, so its box is no bigger than the text (`FitText`), how strongly any Edit Mode box shows (`DimBox`, `SetGlow`), a box of that look over a sample's frame (`SampleBox`), and Blizzard's own layouts (`Layouts`, `SetLayout`, `OwnLayout`), with a system's settings read from the one in use (`ActiveLayout`, `Setting`) and saved into it (`SaveSettings`), and which one a character switches to so all use the same (`ToShare`, `ToFollow`). |
| `SettingsKit.lua` | `SettingsKit` | What a drawn Settings page is made of, for the Settings pages and a tool's `BuildPage`, the nine groups a module's `group` is one of (`GROUPS`, `GroupOf`), Blizzard's Settings panel art in one place (`ART`) with its list header, plus and minus, expand bar, and row hover wash (`NewListHeader`, `NewListToggle`, `NewExpandBar`, `AddHoverWash`), a tab of a row of them (`NewTab`), and every Blizzard slider and menu dropdown of ours (`NewSlider`, `NewMenuDropdown`, `NewDropdown`, and a color option's, with each color's square and Custom... for Blizzard's color picker, `NewColorDropdown`). |
| `Chat.lua` | `Chat` | The chat windows, whether a link in them has a tooltip (`HasTooltip`), rewriting and filtering their lines, taking a line out by emptying it (`EmptyLines`: never `RemoveMessagesByPredicate`, which taints the window), the client's own lines by its format strings (`LinePatterns`, `MatchLine`), whole words and web addresses in what a line says, never in a link (`FindWords`, `FindURLs`, `PlainSpans`, `ReplaceSpans`), following Blizzard's fade of a window as the mouse comes and goes (`OnFade`, `FadeAmount`), and the column of buttons beside them (`NewButton`, `SetBadge`, and `OnLayout` and `IsFoldedButton` for a module that fades them), the docked tab in front (`FrontTab`), the window the player is looking at, never a closed tab `SELECTED_CHAT_FRAME` still names (`Selected`), the windows that show a kind of message (`FramesFor`: where `ns.PrintSystem` writes), and the margin Edit Mode keeps between the main window and a screen edge (`SetMargin`). |
| `ActionButtons.lua` | `ActionButtons` | Blizzard's action buttons, what each slot holds, our marks over them, a tint over an icon in its rounded shape, under the frame, cooldown, and text (`Tints`: never a mark's frame for a color), and the buttons with a key label, each with the method that writes it (`EachLabeled`, `LabelKey`). |
| `IconStyle.lua` | `IconStyle` | How a module's own icon button is drawn: the Icon Style dropdown (`StyleOption`: the action bar's rounded frame as the main bar has it, the icon cropped square, or as it is) and the Glow dropdown (`GlowOption`: none, the gold edge, or the spell alert), and a button's art and glow drawn and switched live (`New`, `Set`, `Glow`), with a frame for its text above both. |
| `Previews.lua` | `Previews` | A module's preview on its Settings page: stages, each a look-alike of one of Blizzard's frames with made-up content that the modules' own code draws on (`NewStage`, each stage in a file of its own beside this one), a second one of a frame the module puts on screen itself (`frame`, with `preview.build`), or a live one, a real tooltip of ours the game fills in so the modules' tooltip hooks draw on it, left as the game drew it while compared (`Bare`), the situations a stage can be shown in, drawing one again (`Paint`), where each of a module's goes on its page (`Places`: the whole page's in its one place, a part's alone in that part's band), the box a page shows it in (`Has`, `NewShelf`), over the options or, for a tall one (`Tall`), in a column beside them, and what the stages' files share: a sample that answers the mouse (`Hoverable`, `FollowMouse`) and the made-up players (`SPEAKERS`). |
| `PreviewBars.lua` | | The `bag`, `actionbar`, and `buffs` stages of `Previews`: a bag's item buttons, a row of action buttons that can be out of range, out of mana, and on cooldown, one of them a macro with its name, and a row of buffs counting down. |
| `PreviewUnits.lua` | | The `nameplate` and `unitframes` stages of `Previews`: six enemy NPCs' nameplates, and the player, target, and party frames. |
| `PreviewChat.lua` | | The `chat` stage of `Previews`: a chat window with its tabs, its column of buttons, and the box you type in. |
| `PreviewStatus.lua` | | The `statusbar` stage of `Previews`: the reputation bar over the experience bar. |
| `PreviewTracker.lua` | | The `questtracker` stage of `Previews`: the objective tracker's Quests section with made-up quests. |
| `PreviewTooltip.lua` | | The live `unittooltip` and `itemtooltip` stages of `Previews`, the items a page's sample can show (`Previews.ITEM`), an item's link for a module's example of a chat line (`Previews.ItemLink`), and whether a tooltip is the sample, for a line that reads the character's own data to put made-up data on it (`Previews.IsSample`: Item Count's). |
| `PreviewMap.lua` | | The `worldmap` stage of `Previews`: a zone's map in its own art, with the character's explored areas in its west, a player arrow, and a map our layers of icons draw on with their real fill (`stage.Pins`, through `MapPins.NewSample`). |
| `PreviewMinimap.lua` | | The `minimap` stage of `Previews`: Blizzard's minimap in its ring with the header row, the mail icon, the zoom buttons, and buttons on its edge placed by LibDBIcon's rule for its shape, a map with `SetMaskTexture` that Square Minimap's own shape and border code draws on, and buttons by kind that Hide Minimap Buttons fades. |
| `PreviewScreen.lua` | | The `screen` stage of `Previews`: a 16 by 9 sketch of the screen, each of Blizzard's frames drawn small where it sits by default (slots for a bar, a portrait and bars for a unit frame), named by its tooltip and placed on whole pixels, that a module fades (`stage.Fade`, multiplying), with the zone text's and the error frame's lines, for Hide and Fade's parts, and Edit Mode's box over each (`stage.EditBoxes`) for Dim Edit Mode Boxes. |
| `PreviewWindow.lua` | | The `window` stage of `Previews`: one of Blizzard's windows with a list of rows the page's module declares (`preview.kind`, `title`, `rows`), each a frame of ours shaped as Blizzard's row of that kind where our code reads it (`recipe`, a professions window's recipe row; `gossip`, a quest in a quest giver's list; `slot`, a worn item's slot of the character frame; `inbox`, a mail in the mailbox's inbox), painted only by the page's module and its parts (`def.paged`), each on as it is, and a quest giver's made-up quests for a `gossip` list (`GiverQuests`, `GiverTitle`). |
| `Cooldowns.lua` | `Cooldowns` | The game's own cooldown numbers, never their time: the frame a button draws them with (`Of`), their size as a percent and fit to the icon (`Scale`, `ScaleFor`), set and put back (`SetTextScale`, `ResetAll`), and a module's own button's cooldown frame, whose numbers follow Cooldown Numbers (`New`). |
| `StatusBars.lua` | `StatusBars` | Blizzard's experience and reputation bars: the Solid Bar option that takes the divider lines off one, and a font string of ours over each bar of a kind for a module's own bar text (`Texts`, and `NewText` for one bar), and a sample bar's lines by Solid Bar (`SampleSolid`) and the sample bars made wide enough for its text (`FitSample`). |
| `AuctionPanel.lua` | `AuctionPanel` | The one panel beside the auction house that modules share, a view each with a tab under it when more than one is on (`Add`, `Remove`, `Shows`), its reopen button, the panel's frame and title for a view's preview to build a second one (`NewShell`, `SetTitle`), and the layout the views share (`TopRow`, `List`, `BuildRow`, `SetInfo`), which Mail's Bank Alt panel beside the mailbox uses too. |

**Items**

| File | `ns` | For |
| --- | --- | --- |
| `ItemTooltip.lua` | `ItemTooltip` | Our lines on item tooltips, kept together at the sell price (`OnInfo`, `OnPrices`, `AddInfo`, `AddPrice`), a color a module gives an item's tooltip border in place of its quality's (`OnBorderColor`, `BorderColor`), how every price line counts and where its coins go, from Item Tooltips, for a price line of another module's (`SetStyle`, `Style`), the choices of a price line's Color (`COLOR_CHOICES`), and the Alignment dropdown of any module's tooltip lines (`AlignOption`). |
| `Bags.lua` | `Bags` | Walking every slot of the player's bags (`Each`), the free slots and the first of them (`FreeSlot`), how many more of an item fit (`Room`), which bag is the reagent bag, whether a slot's item is for a quest (`IsQuestItem`), whether an item may go as junk (`IsJunk`: gray, or white the game files as junk), and the junk stack worth least to a vendor (`CheapestJunk`). |
| `ItemButtons.lua` | `ItemButtons` | The item buttons in bags (a bag addon's too), bank, merchant, auction house, loot, and rolls, and the slots of Bags' Bank Snapshot window, handed over as it draws them and marked as the bank is (`SnapshotDrawn`, `EachSnapshotSlot`, `HookSnapshot`), and the loot lists of the DungeonJournal addon (`EachJournalRow`, `HookJournal`, `HasJournal`), and the item tiles of the Polestar addon's window (`EachPolestarRow`, `HookPolestar`, `HasPolestar`), our marks on them, a tint in the icon's own shape (`Tint`, `MatchShape`), one walk over all of those for a module that marks items (`Walk`), the options every mark shares (`MarkOptions`: Corner, size, Padding), each under a part's prefix when a module has several marks (`Key`), and the rows that say two marks share a corner, made from what each mark registers (`MarkCorner`). |
| `BagClicks.lua` | `BagClicks` | Secure overlays on bag items whose right-click uses an item or casts on it, in Blizzard's bags and a bag addon's, and which one the mouse is over (`hover`, and `Slot` at the press), for a key that acts on it. |
| `BagAddons.lua` | `BagAddons` | The item buttons of the bag addons that replace Blizzard's bags (Baganator, GW2 UI, Bagnon, Bagnonium, BetterBags, ArkInventory), one adapter each, and when they redraw (`EachButton`, `Watch`), and the total a button stands for when it shows several stacks as one (`MergedCount`, Baganator's grouping). |
| `ItemStats.lua` | `ItemStats` | An item's stats in short keys, and a stat weight score, with a tank's threat weights leaned toward damage or survival (`LeanThreat`). |
| `LevelingBiS.lua` | `LevelingBiS` | The one place we read the Forever Leveling BiS addon, through its public API: its stat weights in our stat keys while Compatible Addons' part for it is on (`Weights`, `Ours`, `KEYS`), whether its own bag arrows are on (`ShowsArrows`), and being told when its weights change (`OnChanged`). |
| `Equipment.lua` | `Equipment` | A piece of gear's level (`ItemLevel`), whether an item binds when equipped (`BindsOnEquip`), slots, what's worn, which item a link is (`ItemKey`), putting gear on from the bags and taking it off (`Swap`, `Unequip`), whether the character can use an item, an armor piece's type and the heaviest the character can wear now, by the armor proficiencies they know (`ArmorType`, `HeaviestArmor`, `IsLighterArmor`), whether it has a Use: effect (`HasUse`), the time left on a weapon's temporary buff (`WeaponBuffLeft`), what an item would replace (`Rivals`), with the hands a hand item may take by how a set of stat weights fights (`HandStyle`, `HandSlots`), and the character's equipment sets, with one put on by name (`HasSets`, `Sets`, `UseSet`). |
| `Durability.lua` | `Durability` | How whole each equipped item is, and when a drop should warn. |
| `Ammo.lua` | `Ammo` | Whether the ranged weapon fires ammo, how much of the ammo slot's ammo the bags hold, and when a drop should warn. |
| `Reagents.lua` | `Reagents` | The class reagents this character's known spells use up (`Needed`, from `Data/Items.lua`), how many the bags hold (`Count`, `StackSize`), how many to buy toward a target within the bags' room, the merchant's stock, and a budget (`ToBuy`), and when a drop should warn (`Level`, `ShouldWarn`). |
| `Disenchant.lua` | `Disenchant` | Which items disenchant, into what, and their average value, and whether an item's tooltip says it can't be (`TooltipAllows`). |
| `NewItems.lua` | `NewItems` | Which items Classic never had (`Has`). |
| `Loot.lua` | `Loot` | Chat's loot, currency, and money lines read back into the item link, count, and whose it is, or the copper, and its reputation lines into the faction and how much (`Parse`, `Copper`), with the client's own format strings in any language. |
| `Consumables.lua` | `Consumables` | The items that only give back health or mana (potions, healthstones and mana gems, plain and conjured food and drink), what each gives (`Info`), those in the bags (`InBags`), the strongest a level can use (`Best`), and what a health or mana macro uses in and out of combat (`Plan`). And bandages: which items are (`IsBandage`), whether a cast is one's (`IsBandageSpell`), and whether the player has Recently Bandaged (`Bandaged`). And the food that makes you Well Fed (`WellFedInfo`), that in the bags (`WellFedInBags`), the best a level can eat (`BestWellFed`), and whether the player is Well Fed (`WellFed`). And elixirs and sharpening stones and weightstones: what each gives (`ElixirInfo`, `StoneInfo`), those in the bags (`ElixirsInBags`, `StonesInBags`), what the player's elixirs raise now (`ElixirKinds`), and the best a level can use that raises nothing already raised, by role (`BestElixir`), or that fits a weapon (`BestStone`). |
| `AuctionSearch.lua` | `AuctionSearch` | Searches of the auction house for one item, one out at a time across modules, under the throttle and never while Blizzard's own list of one item's auctions shows (`Queue`, `Hold`, `Stop`, `ListingsShown`), and what a search's results hold (`Available`, `Cost`, `Cheapest`). A row's click searching Blizzard's Buy tab for an item, or with Shift linking it in a chat box being typed in (`Browse`, `Click`). |

**Character**

| File | `ns` | For |
| --- | --- | --- |
| `Professions.lua` | `Professions` | Profession skills, gathering nodes by name, recipe levels and their bar, a sort order for the recipe list, the recipes that do the same thing kept together and a rank a stronger known one outclasses (`RecipeKind`, `KindOrder`, `IsOutdatedRank`, from the generated `RecipeKinds.lua`), the professions window's recipe rows, and what the tracked recipes still need for as many crafts as asked (`TrackedRecipes`, `TrackedReagents`, `CraftCount`, `ForgetUntracked`, `ReagentCount`, `Missing`). |
| `Spellbook.lua` | `Spellbook` | The spells the player knows, with every rank. |
| `TrainerSpells.lua` | `TrainerSpells` | The class spells a trainer teaches, for the player as available, upcoming, and known (`List`), with their costs learned at a class trainer's window (`ReadTrainer`). |
| `Talents.lua` | `Talents` | The talent tabs and the points in each, the player's or the player last inspected (`INSPECT`), the split as text (`Points`), a tab's icon (`Icon`), and which talent set is in use, primary or secondary (`Group`). |
| `Inspect.lua` | `Inspect` | Another player's item level and talents from an inspect: throttled, one at a time, a new player replacing the one waited on, kept by GUID (`Request`, with `far` to ask past the game's inspect range, `Get`, `Average`), and the last answer however old for the session (`Last`). |
| `HitCap.lua` | `HitCap` | The hit cap: the caps read from the game's own Hit Chance tooltip text in any language we ship (`Parse`, `Caps`), which of melee, dual wield, ranged, or spell hit a character goes by (`Kinds`), and how far a hit is from a cap (`Gap`). And for upgrade scores: the character's hit of a kind now (`Hit`, `CanRead`), the kind whose cap a score uses (`ScoreKind`, `STAT`), and the hit an item adds that still counts on top of the rest of the worn gear (`Counting`, `Excess`). |
| `TalentPlan.lua` | `TalentPlan` | An ordered talent plan checked against the tree's rules, share strings, and build links. |
| `Units.lua` | `Units` | Who a unit is: in my group, a friend, a recent ally, a guildmate. And whether the player is busy (`PlayerBusy`, `PlayerCasting`), for a module that acts by itself, and how a character fights, by class and a Druid's form (`WeaponStyle`). |
| `GroupInvites.lua` | `GroupInvites` | Party invites answered by more than one module, accepters before decliners whichever turned on first (`Add`, `Remove`), who an invite is from (`FromFriend`, `FromGuildmate`), whether accepting would drop a queue (`WouldLeaveQueue`), and closing the invite popups (`Close`). And invites the player sends: whether they may (`CanInvite`), how full the group is (`Group`), the invite by name or Battle.net game account (`Invite`, `InviteGameAccount`), and making a full party a raid (`ConvertToRaid`). |

**Nameplates**

| File | `ns` | For |
| --- | --- | --- |
| `Nameplates.lua` | `Nameplates` | Plate added, removed, and cast callbacks, Forever's plate parts, and Blizzard's nameplate font family for an Outline choice (`FONTS`, `OutlineFont`), which keeps every alphabet. |
| `PlateLabel.lua`, `FriendlyPlates.lua` | `PlateLabel`, `FriendlyPlates` | The name-only friendly plates Player Nameplates and NPC Nameplates share, and the options they share (`NameSizeOption`, `OutlineOption`, `SubtitleOptions`). |

**Maps and the world**

| File | `ns` | For |
| --- | --- | --- |
| `WorldMap.lua` | `WorldMap` | The world map, the map tree, map names and sizes, Blizzard's map pin and its name, whether the pin is still on a spot (`PinAt`), where the player, a quest (`QuestPoint`: the game's spot, else QuestieDB's estimate), and the corpse are, the spot of a list nearest the player (`Nearest`), an area of a zone's map art drawn as the map draws an explored one (`DrawArea`), and our one group in its filter menu (`AddFilter`). |
| `MapTooltip.lua` | `MapTooltip` | How every tooltip over the world map looks. |
| `MapPins.lua` | `MapPins` | Layers of our own icons on the world map, what a click on one does (Ctrl+click for the map pin, as the game's own), a layer's options as one group (`LayerOptions`: its checkbox, Icon Size, Opacity, On Continent Maps), the neighbouring zones' icons across the OpenMap addon's map, a layer's icons on a sample map of our own (`NewSample`), and points grouped for one icon per group of spots close together (`Spread`). |
| `MinimapPins.lua` | `MinimapPins` | What the minimap shows, zone-map spots as minimap spots and yards from the player (`Yards`), a module's layer of icons near the player that take no mouse (`NewLayer`), its gold ring, its shape, its tracking menu (`EachTracking`), and whether a farming HUD holds it (`InHUD`, `OnHUDChanged`). |
| `Instances.lua` | `Instances` | The dungeons and raids with their levels and names, and the kind of instance the player is in (`Here`). |
| `DungeonMaps.lua` | `DungeonMaps` | A dungeon's map over the world map, drawn from the old map art the client still has, or opened in the DungeonJournal addon when it has none. |
| `Gathering.lua` | `Gathering` | What the player gathers as they gather it, a map's remembered nodes, and nodes as shareable text. |
| `Taxi.lua` | `Taxi` | The open flight master's flight points, and a flight's estimated time. |
| `Arrival.lua` | `Arrival` | The time left until the player reaches something, from how fast the distance to it is closing (`New`, `Countdown`). |
| `Quests.lua` | `Quests` | Which quest Blizzard's quest windows show, whether a quest in the log can be handed in (`IsReady`), a quest's level and tag, whether it's a group quest or a dungeon or raid one (`IsInstance`), quest text with its tokens filled in (`Text`), the quest log header each quest is under (`LogHeaders`), and where a list's zones start (`ZoneStarts`). |
| `QuestieDB.lua` | `QuestieDB` | The one place we read the separate QuestieDB addon, at run time (`Require` for a module that needs it), with the quests an item is for (`ItemQuests`), where an item comes from, its vendors the player's side and nearest first (`ItemSources`, `SortVendors`), a quest's race and class masks (`HasRace`, `HasClass`), the experience a quest gives at a level (`QuestXP`, an estimate), and where a quest is: its objectives' spawns and its turn-in's as spots on a map (`QuestSpots`, `TurnInSpots`), with the quest log's own objective lines matched to them (`LogObjectives`) and those it says are finished (`FinishedObjectives`). |

**Generated**, in `Lib/Generated/` (never edit by hand): `InstanceLevels.lua`, `DisenchantBrackets.lua`, `LockboxSkills.lua`, `ComprehendScrolls.lua`, `WeaponBuffs.lua`, `Restores.lua`, `WellFed.lua`, `BuffItems.lua`, `TaxiRoutes.lua`, `NewItems.lua`, `ExplorableMaps.lua`, `ZoneCrossings.lua`, `ClassSpells.lua`, `RecipeKinds.lua`.

### Modules

- The module list, and what each does for players, is the table in `README.md`. What each is in the code's terms is in [docs/architecture.md](docs/architecture.md).
- A module is in `Modules/<Category>/`: `Automation`, `Character`, `Chat`, `Interface`, `Items`, `Map`, `Quests`, `System`, `Units`, or `Tools`. A small module is one file. A bigger one gets a folder of files that share `module.internal`.
- A module made of parts (World Map, Item Tooltips, Professions, Fishing, and Vendors, Mounts, Minimap, Quest Givers, Trainers, Enchanting, Gathering, Gear Warnings, Chat Tools, Invites, XP and Reputation Bars, Action Bars, Edit Mode, Windows, Small Helpers, Loot, Bags, Quest Details, Chat Text, Unit Frames, Auction House, Chat Window, Hide and Fade, Item Marks, Nameplates, API Compatibility, and Smart Macros: Smart Buff, and Health and Mana, and Character Window: Hit Cap, and Mail) has a file per part in its folder.
- A few module names differ from their titles: `Commands` (Slash Commands), `Macros` (Smart Macros), `MountGear` (Mount Speed Gear), `Profiler` (CPU Profiler), `XPRepBars` (XP and Reputation Bars), and the merged module that kept one old module's name: `FishingKey` (Fishing).
- Self Test, Gear Probe, Memory Test, and Screenshots have no toggle: each is a button on the Debug page and a `/fpp` command while Debug is on. A module adds its own screenshot scene with `module.screenshot`.

### The public API

`API.lua` sets the global `ForeverPlusPlusAPI.v1`, documented in `docs/api.md`: thin wrappers over `Lib/` and `ns.Providers`, and callbacks. [docs/architecture.md](docs/architecture.md#apilua) has what it covers.

- It reads modules and options but never changes them: they're the player's. The one thing a caller adds is a module of its own (`RegisterModule`, `GetPluginKit`, through `Lib/Plugins.lua`), experimental since 1.6.0.
- Every call is wrapped, so an error of ours returns nil instead of breaking the caller. It returns copies, never our tables.
- `v1` only grows: never rename, remove, or change what a function or return value means. A breaking change is a `v2` beside it.
- Add a function when `Lib/` gains data another addon could want, and add it to `docs/api.md` and the offline tests too.

### Releases

`check.yml` checks every push (Lua 5.1 syntax, `tests/run.lua`, ASCII, the TOC against the files, and wowlua-ls against `tests/wowlua-baseline.txt`) and uploads the addon folder as a zip artifact. Pushing a `v*` tag also makes a GitHub release and a CurseForge upload, and Wago imports the GitHub release by itself. [docs/architecture.md](docs/architecture.md#ci-and-releases-checkyml) has the jobs, their secrets, and pre-releases.

- Before tagging, bump `## Version` in the TOC to match, and add the release's notes to `CHANGELOG.md` and `Changelog.lua`. The release stops if any of those is missing.
- Re-running the release job replaces the zip and notes. Re-run the CurseForge job only when it failed, or CurseForge gets a second file.

### Generated data

`lua5.1 tools/datagen/generate.lua [build]` downloads the tables a `wowf` build needs from wago.tools and writes every generated file: Unexplored Areas' and Professions' `Data.lua`, the thirteen files in `Lib/Generated/` made from tables (with `--terrain`, also `ZoneCrossings.lua`, worked out from the continents' map files), `tests/data/GameText.lua` (the client's own text in each language we ship, for the locales spec), `Locales/Game.lua` (the keys read from the game at run time), and `Reference.txt` (what the tables say about data kept by hand, so a new build's diff shows what to check). [docs/architecture.md](docs/architecture.md#generated-data-toolsdatagen) has what each comes from, `summary.lua` and `survey.lua`, and the `table-data.yml` workflow that regenerates for a new build and opens a pull request.

- **Never edit a generated file by hand.** Change the generator (one module per file, listed in `generators.lua`) and run it again.
- `BUILD` is the build they came from. Output is sorted, so the same build gives the same bytes.

## The client

- Client folder: `D:\BattleNet\World of Warcraft\_forever_\` (product `wowf`, version 1.60.1).
- `Interface\AddOns\ForeverPlusPlus` there is a link to `ForeverPlusPlus/` in this repo, so edits show up after `/reload`.
- **Treat the client folder as read only.** Never create, edit, or delete anything in it, including `WTF`, `Logs`, `Cache`, and other addons. Reading is fine.
- Useful things to read there:
  - `Logs\FrameXML.log`: Lua and XML load errors.
  - `Interface\AddOns\*`: other Forever addons show which APIs work on this client.
  - `WTF\Account\*\SavedVariables\ForeverPlusPlus.lua`: what the addon saved.

## How Forever differs from Classic

Forever is a Classic+ game (level 60 content) that runs the **modern Mainline (12.x "Midnight") client and UI**, not the Classic Era API. Assume Retail APIs and Retail rules, then check.

- **Detecting Forever.** `WOW_PROJECT_ID` is `WOW_PROJECT_CAMELOT` (18) since build 70170. Don't use it to detect Forever. If a difference matters, use the interface number from `GetBuildInfo()` (range `[16000, 17000)`, never "starts with 1": Classic Era is 11509), or better, probe for the API.
- **Classic-only globals are gone:** `GetItemInfo`, `GetSpellInfo`, `UnitAura`, `SetDesaturation`, and similar. Use `C_Item`, `C_Spell`, `C_UnitAuras`, `C_Container`, `C_AddOns`, `C_Timer`.
- **The UI is Mainline's:** Edit Mode, the Settings panel, the `Menu` / `MenuUtil` context menus (`Menu.ModifyMenu` to add to Blizzard's), `TooltipDataProcessor.AddTooltipPostCall`, `MicroMenu`, `AddonCompartmentFrame`, `ChatFrameUtil`, `BackdropTemplate`.
- **Secret values apply** (`issecretvalue`, `C_Secrets`). Unit health, power, identity, auras, cooldowns, and casts can come back secret, mostly in combat and instances.
  - Never compare, test (`if v then`), do arithmetic on, concatenate, `#`, or use as a table key a value that might be secret.
  - Pass it straight to widget setters (`SetText`, `SetValue`, `SetMinMaxValues`).
  - Don't read state back from Blizzard widgets (`GetText`, `GetValue`, `IsShown`, sizes) and branch on it.
- **`COMBAT_LOG_EVENT_UNFILTERED` never fires for addons.** There is `C_DamageMeter` instead.
- **`UnitName` returns a surname**, not a realm, as its second value. Don't treat it as a realm.
- **Talents and specs** go through `C_SpecializationInfo`.
- **One plain TOC.** Ship `ForeverPlusPlus.toc` with no suffixes; this addon targets Forever only.
- **It is a beta.** APIs appear, change, and break between patches. Probe (`if C_Foo and C_Foo.Bar then`) instead of assuming, and when something only works on Forever, say so in a comment.

When unsure whether an API exists, check it in game (`/dump C_Foo`, `/api`) or find an installed Forever addon that uses it. Don't guess from Classic Era or old Retail documentation. [docs/forever-api.md](docs/forever-api.md) has the evidence behind this section; keep the rules here short and record the detail there.

## Working rules

- Keep changes scoped to the request. Don't reformat or revert unrelated code.
- One module per change the player can see. A module must work, and be removable, on its own.
- Plumbing that a second module could want goes in `Lib/`, not inside a module. Modules never reach into each other; they share only `Lib/`, `Core.lua`, and `Commands.lua`.
- Everything new is off by default: a new module, a new part, and a new option that changes what the player sees or what the addon does. The NEW mark tells players it's there. Players asked for this (CurseForge, 2026-12-04): features turning on by themselves after an update kept causing them problems. A fix to something that's already on isn't a new thing, and what a release shipped on stays on.
- When replacing behavior, delete the old path: no shims or renamed-key fallbacks in module code. Rename or drop a setting freely; the core clears settings for modules and options that no longer exist, and a dropdown whose saved value isn't a choice any more goes back to its default.
- Add a new file to the TOC, after `Core.lua` and `Commands.lua` and before `Init.lua`: `Locales/` first (`enUS/` before other languages), then `Data/`, then `Lib/`, then `Modules/`.
- Record things learned about the Forever client in `docs/forever-api.md`, tagged with how you know. Promote a fact to "How Forever differs from Classic" only when it changes how code must be written.

**Docs to update with a change:**

- A module added, removed, or changed in what it does or its default: its row in `README.md`, and the same text in `docs/description.md`. Keep a row to a sentence or two; options are explained in Settings.
- Commands or install steps: `README.md` and `docs/description.md` (which leaves out the developer-only commands).
- A new `Lib/` file, or one that gains something another module could use: a row in the Lib tables above, and its section in `docs/architecture.md`.
- A new module, or one whose structure changes: its line in `docs/architecture.md`.
- A new Settings rule or option field: the tables under Settings here, and the full rule in `docs/settings.md`.
- The description has no New section; what's new is in the changelog.

**Game data a patch can change** (item, spell, map, and quest IDs, node and NPC names, the skill something needs) goes through `ns.GameData`, not a bare table.

- Read it from the game where an API or tooltip line says it.
- Otherwise ship it as a seed with `ns.GameData.New(name, seed, { kind = "item" })` and `set:Learn` what play shows, so a patch mends itself instead of breaking the module.
- A seed kept by hand is a table in `Data/` (`ns.Data.<name>`), not in the Lib file or module that uses it. That file makes the `ns.GameData` set from it. Never keep the same list or ID in two places.
- A lone ID gets `ns.GameData.Spell(id, "Name")` (or `Item`, `Map`), which Self Test checks. One that a second file needs goes in `Data/Spells.lua` and is read with `ns.Data.Spell("KEY")`.
- Say where a seed came from (build and source) in a comment, beside the data.

**Migrations.** When a release renames or merges a module or setting the player chose, or one holding data they built up, migrate it.

- `ns.Migrate(version, fn)`, in the module that now owns it, moves the old saved values at login, before the core clears them.
- The saved file has a layout version (`Lib/Store.lua`), so each step runs once: give a new step the next version and raise `Store.VERSION` to it.
- Move values in every profile: `for _, root in ipairs(ns.Store.Roots(db))`, each with `root.settings` and `root.data` (`Store.Rename` already does). Data kept per character uses `ns.MigrateCharacter`.
- A merge or rename of modules or options uses `ns.Store.Move(version, fn(root, db))` instead of `ns.Migrate`: written once, it runs on every profile at login and on a profile imported from text exported before that version, so an old export imports as the player had it. Modules that become checkbox parts of another are one `Store.MergeParts` call, which also takes a part out of a module that stays (`stays`, with `Store.MoveKeys`). `Store.MoveModule` takes one module's settings and data into another's; `Store.Rekey` moves its entries in tables kept by module name (`Store.KeyedByModule`: the Minimap Button's quick toggles) and `seenModules`.
- Beside the move, `ns.Store.ModuleMoved(old, to)` says where a module went (a part, a checkbox option, a dropdown's value, or a new name), so the public API and `/fpp` keep answering its old name, and `ns.Store.OptionMoved` the same for an option that left a module still there. [docs/architecture.md](docs/architecture.md#libstorelua-moves) has an example.
- Only migrate from what a release shipped, not from unreleased work. A dropped setting needs nothing.
- Keep every migration, so a player updating from any older release keeps their settings.
- Dropping data that holds the player's own CVar values (a `saved` table) needs a step that puts them back first.

## Lua rules

- Lua 5.1. ASCII only in `.lua` and `.toc` files, except another language's locale files (`Locales/ruRU/`, ...), which are UTF-8. Four-space indents, LF endings (`.editorconfig`).
- Start every file with `local addonName, ns = ...` (or `local _, ns = ...`). Modules share state through `ns`, never `_G`.
- Cache hot globals as file-level locals: `local pairs, CreateFrame = pairs, CreateFrame`.
- Annotate public functions with LuaLS `---@param` / `---@return`. Match the comment style of `Core.lua`: short, plain, and saying why.

**Globals.** The addon sets only these. Add any new client global you read to `.luarc.json`; the `globals` spec fails on a read that isn't Lua's or listed there, and on a write that isn't one of these.

| Global | Why |
| --- | --- |
| `ForeverPlusPlusDB`, `ForeverPlusPlusPlayersDB`, `ForeverPlusPlusCharDB` | Saved variables. |
| `ForeverPlusPlusAPI` | The public API, set only by `API.lua`. |
| `SLASH_FOREVERPLUSPLUS*`, `SlashCmdList.FOREVERPLUSPLUS*` | `/fpp`, and commands a module adds only while its option is on (`/way`, `/rl`). |
| `ForeverPlusPlusScreenshotButton`, `ForeverPlusPlusSmartBuffButton`, `ForeverPlusPlusMarkerButton`, `ForeverPlusPlusQuestItemButton`, `ForeverPlusPlusFishingButton`, `ForeverPlusPlusNPCNamesButton`, `ForeverPlusPlusInteractKeyButton`, `ForeverPlusPlusNPCPlatesButton`, `ForeverPlusPlusWaypointsButton`, `ForeverPlusPlusChatToggleButton`, `ForeverPlusPlusDisenchantButton`, `ForeverPlusPlusBankSnapshotButton` | Buttons a key binding or `/click` needs by name. |
| `BINDING_HEADER_FOREVERPLUSPLUS`, `BINDING_NAME_CLICK ...` | Blizzard's Key Bindings reads them. |
| `ForeverPlusPlusErrorCatcher`, `ForeverPlusPlusChatCopy`, `ForeverPlusPlusWhisperWindow`, `ForeverPlusPlusSettings`, `ForeverPlusPlusBankSnapshot` | Windows Escape closes; `UISpecialFrames` holds names (`ns.Frames.CloseOnEscape`). |
| `ForeverPlusPlusUnitPreview`, `ForeverPlusPlusItemPreview` | The preview tooltips (`Lib/Previews.lua`); a tooltip's lines are found by its name. |
| `GetMinimapShape` | Set by Square Minimap only while it squares the minimap and no other addon defines it. |
| `Auctionator` | Auctionator's, set by API Compatibility's Auctionator only while it's on and Auctionator isn't installed (`ns.StandIns`), so addons made for Auctionator read our prices. |
| `PawnCommon`, `PawnVersion`, `PawnIsReady`, `PawnGetItemData`, `PawnGetItemValue`, ... (the list at the top of `Modules/System/APICompatibility/Pawn.lua`) | Pawn's, set by API Compatibility's Pawn only while it's on and Pawn isn't installed (`ns.StandIns`), so addons made for Pawn read Upgrade Arrows' weights and upgrades. |
| `TomTom` | TomTom's, set by API Compatibility's TomTom only while it's on and TomTom (or another stand-in for it) isn't installed (`ns.StandIns`), so addons that send waypoints to TomTom put the map pin there. It registers no slash, so `/way` stays Waypoints'. |
| `MERCHANT_ITEMS_PER_PAGE` | Blizzard's; set by Wide Vendor Window only while the vendor window is closed, the one way to a bigger page. It taints Blizzard's merchant code, which has nothing protected. |

Another addon's global the addon only reads is in `.luarc.json`, never in this table: `LibQuestieDB` (`Lib/QuestieDB.lua`), `ForeverLevelingBiS_API` (`Lib/LevelingBiS.lua`). Code reads one by name through `_G` (`Lib/BagAddons.lua`, `Lib/LevelingBiS.lua`, `Data/Overlaps.lua`), which wowlua-ls, knowing no other addon's globals, leaves be.

**Events and lifecycle**

- Use `ns.On` / `ns.Off` for events, not a new frame per module. For events a module listens to while it's on, use `self:On(event, fn)`; they stop by themselves when it turns off.
- A module that is off costs nothing: no frames, hooks, events, or `OnUpdate` until `OnEnable`.
- Every module turns on and off live, with no `/reload`: `OnDisable` undoes what `OnEnable` did. A module that only uses `self:On`, `self:OnWhile`, `self:Hook`, and timers given the module needs no `OnDisable`.
- A hook can't be removed, so add it with `self:Hook` / `self:HookScript`, which hook once and do nothing while the module is off. A hook made another way checks `module.enabled` itself.
- For events heard only while an option is on, declare them once at file load with `module:OnWhile(key, { EVENT = fn })` (or a function of `db` for `key`). A handler given to `OnWhile` mustn't also be added with `module:On`.

**Saved settings**

- Read settings from `module.db`, which reads the defaults passed to `ns.NewModule` for anything the player hasn't set.
- What the player sets is saved even when it equals the default, so changing a default in a later release never overrides their choice. Only a reset forgets it (`ns.ResetOption`, the undo arrow, Defaults, `module.db[key] = nil`).
- Code that puts a setting back by itself (a reset button, an invalid value) sets it to nil, never to the default.
- A default that is a table is data the module collects (prices, times): saved apart from settings and never reset by Defaults.
  - List a data key in `module.perCharacter` to save it for each character on its own.
  - List it in `module.perProfile` when it's a choice like a setting that each profile keeps its own of (Movable Windows' positions).
- Settings and `perProfile` data follow the profile in use. A switch turns the modules off and on again, so a module mustn't keep a reference to its settings or profile data past `OnDisable`.

**Text**

- Every player-facing string is `ns.L.KEY`, with the English in `Locales/enUS/` (the file for the module's category). Prefix a module's keys with its name (`FRIENDLYPLATES_...`).
- Use `%s` placeholders instead of joining pieces, since word order differs between languages.
- A string that counts something is a list of forms, `L.KEY = { "%d spot", "%d spots" }`, read with `format(ns.Text.Plural(L.KEY, n), n)`. Never pick a form with `n == 1` or write "(s)": a language can have three forms.
- Don't put a name into a sentence where it would need another case ("%s Territory"): give each name its own string, or write a label and a value ("Source: %s").

**Languages.** The addon ships more than one, and every one is kept whole: a change to `Locales/enUS/` changes every other language in the same commit. The tests fail otherwise. [docs/translations.md](docs/translations.md) has the steps.

- A new key gets its translation in each language, at the same place in the same file. Reworded English means reading each translation of that key again. Then record it: `lua tests/locales.lua --update <code> KEY`. Never run `--update` to quiet the test without reading the string.
- Say whose words a string is, in its comment in enUS:
  - No note: ours. A translator words it.
  - `[game: TAG]`: the game's own text, word for word (a stat, a profession, a Blizzard setting we mirror). At run time it's read from the game in the player's language (`ns.GameText`, from the generated `Locales/Game.lua`), with the language file's copy and then enUS behind it. Not for a general word that happens to match one.
  - `[quotes: TAG]`: a sentence of ours that names something of the game's. Every language writes the client's text for the tag in it.
  - Between `-- [english]` and `-- [/english]`: stays English everywhere. Only what someone debugging reads, or a name that mustn't change.
- Take the game's terms from `tests/data/GameText.lua` or the client's tables (wago.tools, `&locale=<code>`), never from memory. A new tag means running `tools/datagen/generate.lua` so `GameText.lua` has it.
- `lua tests/locales.lua` prints what each language still has to do.
- Player-facing text goes through `ns.Print` and stays short.
- Anything a module says in chat by itself (not in reply to a command) goes through `module:Print`, with `chat = "global"` (`ns.CHAT_GLOBAL`) in its defaults and `ns.ChatOption({ description = ... })` in `module.options`, so the player gets a Chat Messages dropdown: Global (Text Style's Chat Messages Style), Off, Forever++ Style (the addon's name in front), or Game Style (as the game's own system messages).

## Touching Blizzard's UI

The goal is to add to Blizzard frames without tainting or breaking them.

- **Hook, don't replace:** `hooksecurefunc(obj, "Method", fn)`, `frame:HookScript("OnShow", fn)`. Never `SetScript` on a Blizzard object and never overwrite a Blizzard function or mixin method.
- **Never write fields onto Blizzard frames.** Keep per-frame state in a weak-keyed table (`setmetatable({}, { __mode = "k" })`).
- **Add your own regions and child frames** instead of changing Blizzard's. To hide Blizzard art, prefer `SetAlpha(0)` over `Hide()` / `SetParent`.
- **Calling Blizzard's own functions taints.** One of Blizzard's functions or mixin methods runs in our tainted call, so whatever it touches becomes ours. Call one only when nothing else does the job, never one that moves, shows, or sets up Blizzard's frames in combat, and check the source first.
- **Protected frames in combat.** Don't move, resize, reparent, show, or hide action buttons, unit frames, or anything secure in combat. Wrap the change in `ns.AfterCombat(fn)`.
- **Load-on-demand windows.** Many Blizzard windows are `Blizzard_*` addons. Hook them after they load: check `C_AddOns.IsAddOnLoaded` and otherwise wait for `ADDON_LOADED` with that name.
- **Look native:** `GameFontNormal` and related font objects, Blizzard atlases (`SetAtlas`), and Blizzard templates (`UIPanelButtonTemplate`, `UICheckButtonTemplate`, `BackdropTemplate` with Blizzard's own backdrop info), not custom art or fonts.
- **Options live on the Settings page,** which one piece of code draws in two places: Blizzard's Settings panel and the Forever++ window (`Settings/Window.lua`). Every option is in both. A module never makes a settings window or Settings UI of its own.

**Tooltip lines** we add look like Blizzard's Sell Price line:

- A white `Label:` on the left and its value at the right edge (`AddDoubleLine`), with details about the value in gray. The one exception is a module's Alignment option (`ns.ItemTooltip.AlignOption`) set to After the Label (Item Tooltips', Tooltips'), for a narrower tooltip: one line, the value right after the label.
- Color carries meaning only (difficulty, age, class, faction), never decoration. Icons are Blizzard's art at text height (`|A:atlas:0:0|a`).
- On item tooltips, go through `ns.ItemTooltip`: facts with `OnInfo` and `AddInfo`, prices with `OnPrices` and `AddPrice`, so our lines sit together at the sell price.
- Recoloring Blizzard's own line beats adding a second one.

**Icons on the world map** all behave alike, through `ns.MapPins`:

- Ctrl+click puts the map pin on the icon (`waypoint = true`, or `ctrlClick`), as the game's own Ctrl+click does. Never another key for a waypoint.
- A module's own action on an icon is Shift+right-click (`shiftClick`), or a plain click (`click`) when the icon opens something.
- A module's entries in the map's filter menu go through `ns.WorldMap.AddFilter`, under the one Forever++ title. A layer of icons is one checkbox with its kinds in a submenu (`FilterLayer`). Never `Menu.ModifyMenu` on that menu directly.
- Click hints show only while Shift is held, and `ns.MapPins` writes them. A module gives the words for its own action (`shiftHint`, `clickHint`) and never adds hint lines or a hints option itself.

**Click hints**, on any tooltip, are written as Blizzard's own instruction lines are: green (`GREEN_FONT_COLOR`), in angle brackets, the keys and the click as separate words with no hyphen or plus, no full stop, one click to a line. `<Ctrl click to set a map pin>`, `<Shift right click to forget this node>` (the client's own: `<Ctrl click directly on the map>`, `<Right click for Frame Settings>`). On a map tooltip use `ns.MapTooltip.Hint`. Prose in Settings descriptions keeps "Ctrl+click". A tooltip that is a legend of several clicks (the Minimap Button's) lists the action on the left and the click in green on the right, with the same words: "Click", "Right click", "Shift click", "Drag".

## Settings

`Settings/` builds every page from what modules declare. Modules don't create Settings UI themselves, except a `BuildPage` tool page drawn with `ns.SettingsKit`. "Add a module" in `README.md` has the step-by-step, and [docs/settings.md](docs/settings.md) has every rule below in full.

### Pages

- The Settings page is drawn in Blizzard's panel and in the Forever++ window, by the same `S.NewPage` at each one's sizes. `/fpp`, the Minimap Button, and `ns.OpenSettings` open the one that's on screen, else the window. Never write a second copy of a row or a page for one of them.
- Blizzard's sidebar has four entries and gets no more: the Settings page (the top Forever++ entry), Profiles, Changelog, About. A module never gets a sidebar entry, for its options or for a page it draws. The window has the last three as tabs at the right end of its tab row, each the same page built a second time inside it and laid out as the group tabs are (its builder's `shape`).
- The Settings page (`Settings/Page.lua`, drawn from `Settings/Model.lua`) is the only place modules turn on and off. A tab per group across the top with the search box at its end; the open group's modules in a list on the left, the picked one's parts under it; and the module's page on the right: a head (its checkbox and title, "on of total" parts, Defaults) over its `description` (kept to four lines), notices, preview, options, and a band per part. All of it in Blizzard's own Settings panel art (`ns.SettingsKit.ART`, each atlas probed): the list's rows are its category buttons under a plate naming the group, a module's minus folding its parts away, and a band is its expand bar, which folds the part's rows for the session.
- Give every module a `module.group`, one of the nine in `ns.SettingsKit.GROUPS`: `interface`, `units`, `items`, `map`, `quests`, `chat`, `character`, `system`, or `developer` (the tools for finding what's wrong: CPU Profiler, Taint Watcher, Debug, Console Variables). It's often its folder but needn't be: [docs/settings-groups.md](docs/settings-groups.md) has each group's modules. A group holds nine modules at most, and its order in the list is `Model.ORDER`'s, so a new module is added there too.
- A tool page (`BuildPage`, named by `pageTitle` or the title) is a module's, or a part's own. Every one is on the Tools tab, after the nine group tabs (`Model.Tools`): not a tenth group, and no module's `group`. In our window its pages are a list in the list's place, in a group list's own rows (`newListRow`), in the panel a row of small tabs over the page, and the picked one shows beside or under it, in the page order, player-facing before Developer's. A Developer group module's page is listed only while its module is on, with no checkbox: it's turned on on the Developer tab. Every other page is always listed, its row's checkbox the same switch as its module's or part's (`Model.SetToolOn`: off turns off only the part for a part's page); while it's off the page's place says what to turn on, with a Turn On button (`Model.TurnOnTool`), the only way in the panel, whose tabs have no checkbox. A page fills the place it's shown in and follows its size: anchor to its frame's edges, or follow the frame's `OnSizeChanged`, never a fixed width. A locked or unavailable module's or part's page isn't listed. Every way in lands there: the module's Open Page button, the Open row under its part's band, a search result, `ns.OpenPage(name, partKey)`, and each page's `/fpp` command; a page the tab doesn't list opens its module instead. There is no Back and no second place a page shows; a group's tab goes back to the module last picked in it.
- `ns.OpenSettings(name, key)` opens the page at a module and scrolls to a part or option of it. A name or key from any release leads to where it is now (`Model.Resolve`). A notice's Go To and `/fpp <module>` go through it.

### What a module declares

| Field | What it does |
| --- | --- |
| `module.quickToggle = "loot"` | Puts it in that group of the Minimap Button's quick toggles by default (`loot`, `npcs`, `world`, `nameplates`, `gathering`, `other`). |
| `module.presets = { developer = { enabled, options } }` | What each preset does to it. Nothing elsewhere lists modules by name. |
| `module.alwaysOn = true` | A tool with nothing to turn off; no checkbox. |
| `module:IsAvailable()` | False at login keeps it off and out of Settings and `/fpp`. |
| `module.added = "x.y.z"` | The version it first ships in; marks it NEW. |
| `module.notice` | A gray row above its options (see Notices). |
| `module:Problem()` | True while it can't work: its name shows red. |
| `module.locked = true` | The game broke it outright: kept off, a padlock for a checkbox. |
| `module.actions` | Buttons after the options. One with a `section` sits at the top of that section. |
| `module.preview = { stage, paint }` | A sample of what it changes, over its options (`ns.Previews`): `paint(stage, on)` draws on the stage's samples with the code that draws on the real frames. An item mark's is `walk:Preview()`. `situations` lists the stage's situations its page shows (all without it, none with `{}`). `tab` names it on a page with more than one preview, for what the sample is (Quest Givers), where its stage has no name of its own (`def.tab`: Quest Tracker); without either it's named for its module or part. A live stage (`unittooltip`, `itemtooltip`) needs no `paint`; `start = { item = ns.Previews.ITEM.lockbox }` is the item its page starts on, and a part's the item the page's sample goes to when the player picks or turns on the part (New in Forever's). A frame of our own (Currency Bar's box) is `{ stage = "frame", build = fn(parent), paint = fn(stage) }`: `build` makes a second one with the function that makes the real one, and `paint` draws `stage.sample`. A tall one of those sets `side = true`, to go beside the options in the window as the tall stages do (a frame stage goes beside only with it), and `side = false` keeps any preview over them. Only a big preview goes beside: a tall stage, `side = true`, or a stage at least 150 high. A part's goes beside its own band. `show = { mouseover = false }` is what a part's listed `situations` are set to when the player picks the part or turns it on (each on without it). |
| `module:example()` | What a module that acts by itself says in chat, for a row on its page (a part's under its band): the line or lines its own `module:Print` would, from the same function that builds them, with made-up values, or nil when it would say nothing as the options are now. The page shows it in the style Chat Messages picks (`ns.ChatText`) and hides it while that is Off. |
| `module:OnOptionChanged(key)` | Called when an option changes. |

A profile based on a preset reads the preset's values for whatever the player hasn't set. So anything asking whether a setting is "at its default" compares with `ns.BaseValue(module, key)`, never `module.defaults[key]`.

### Options

An option is `{ key, name, description }` in `module.options`, with its default in the defaults table. It is a checkbox, a dropdown with `choices`, or a slider with `min`, `max`, `step`, and `format`. Options are greyed out while the module is off, and one that isn't at its default gets an undo arrow by itself.

| Field | What it does |
| --- | --- |
| `requires = key` | Nests it under a checkbox option (or a dropdown, on while it isn't `"off"`). |
| `slider = key` | Puts a checkbox's slider in its row. |
| `shown = fn(db)` | Shows its row only while true. |
| `available = fn` | Greyed out while `fn()` is false (another addon, module, or client API it needs isn't there). Always give it `needs`. |
| `needs = text` | What an `available` option needs, shown in red in its tooltip while it's greyed out (`L.SETTINGS_NEEDS_ADDON`, `L.SETTINGS_NEEDS_MODULE`, `L.SETTINGS_NEEDS_CLIENT`, `L.SETTINGS_NEEDS_LANGUAGE`, `L.SETTINGS_NEEDS_CLASS`). Greying out by class beats hiding: never `shown` for a class. |
| `section` | The header it sits under (see Sections). |
| `added`, `changed` | The version it first shipped or last changed in; marks it NEW. Options of a new module aren't marked. |
| `cvar = "name"` | A checkbox that is one of Blizzard's own settings: it reads and sets that CVar and saves nothing of ours. Say so in its description. |
| `linked = { get, set }` | Its value is kept somewhere else that isn't a CVar (a setting in Blizzard's Edit Mode layout, another module's checkbox): it reads `get()` and writes `set(value)`, and saves nothing of ours. `set(nil)` is a reset. |
| `debug = true` | Moves it to the Debug page (a checkbox or dropdown only), under its `debugSection`. `section` is only ever a header on the module's own page. |
| `swatches = true` | A color option: a dropdown whose choices are colors, each with its square, and Custom... after them for a color of the player's own, saved in the same key as `"#rrggbb"`. Made with `ns.Colors.Option(key, choices, extra)`, never set by hand, and read with `ns.Colors.Read(choices, value)`. Every dropdown that picks a color is one. |
| `conflicts = { { key, when = fn(db), text } }` | A gray row under it while it and option `key` can't both work as set. With `module = "Name"`, `key` is another module's option. Put it on the newer or rarer of the two. |

- **NEW marks** stay until the player has clicked the module. One not released yet (a version after the last release in `Changelog.lua`) goes on a click too, and comes back when a later build adds or changes something of that module.
- **Debug sections** (`debugSection`) are `L.DEBUG_SECTION_DIAGNOSTICS` (a look at the addon's state), `_TOOLS` (a check or capture that runs), `_PREVIEWS` (made-up content), `_LAYOUT` (guides), and `_LOGGING` (printing what it does). `module.debugActions` takes the same.
- **A `cvar` option** set in combat reads the player's choice until combat ends. Prefer it to a notice when the setting is a plain on/off the module's options would naturally include.
- **Every option is in Settings**, where the panel's search finds it. Edit Mode only places and scales a frame of ours: its dialog has the Scale slider and Reset To Default Position, as Blizzard's frames have. That Scale is in Settings too (`ns.EditMode.ScaleOption`, on the same key). A module with more for its frame (layout, a box's look) puts them under `L.EDITMODE_SECTION`, after its other options.

### Notices, problems, and locks

- **Notice:** a module that silently depends on a Blizzard setting sets `module.notice`, a gray row with a button that turns the setting on. For a CVar, use `ns.CVars.OffNotice`, one notice per CVar. `module.notice` can be a list.
- A notice with no `button` only says why the module does less. One with no `shown` is always there: put a module's warnings and limits (out of combat only, an estimate) in one, not in its description. The page keeps a module's limits in the tooltip of an info icon after its title, and a part's notices under that part's band, so only what needs a look or a click is a row at the top.
- Give each thing one way in: a notice's tooltip says what doesn't work, not where else to turn it on, and a description doesn't repeat a notice.
- A notice about one option of the module's own gives `option = key`: it sits under that option's row, shown while the option is on (or by its `shown`), never at the top.
- A notice about another module's option being off gives `goTo = { module, key }` in place of a `button`: a "Go to" button that opens that module at the option.
- **Overlap:** another addon doing the same job as a module or part is an entry in `Data/Overlaps.lua`, never a notice of the module's own. Settings gives it one gray row (`L.OVERLAP_NOTICE`, `Model.OverlapNotices`) while ours and the other addon's feature are on: no popup, and no setting changed in either addon. An entry's `on` only reads the other addon's own setting.
- **Words:** names, descriptions, choices, notices, and buttons follow the Text style rules in [docs/settings.md](docs/settings.md#text-style): imperative one- or two-sentence descriptions, the shared `L.POSITION_*` choices and notice strings, a notice as one sentence with a period.
- **Problem:** a module that has found it can't work gives `module:Problem()`, with a notice saying why, and calls `ns.RefreshSetting(module.name)` when that changes.
- **Locked:** `module.locked = true` keeps it off whatever was saved. Settings shows only its description and notices. It says nothing in chat about it.
- **QuestieDB:** a module that needs it calls `ns.QuestieDB.Require(module)` as its file loads instead of setting these itself.

### Sliders

Use the same units and steps for the same kind of thing.

| Kind | Unit | Range |
| --- | --- | --- |
| A mark on an item or action button icon | px (`L.ICONMARK_PIXELS`), `ItemButtons.MarkOptions` (or `SizeOption`) | 8 to 32, step 2 |
| Padding | px, `ItemButtons.PaddingOption` | 0 to 10, step 1 |
| Nameplate parts, Edit Mode scale, any size in percent | `%d%%`, `Frames.ScaleOption`, `EditMode.Scale`, `EditMode.ScaleOption` | 50 to 200, step 10 (`Frames.SCALE`) |
| Icons on the world map | `MapPins.LayerOptions` (or `SizeOption`, `OpacityOption`, `ContinentOption` alone) | 50 to 200, step 10; opacity 10 to 100 |
| Opacity | `%d%%`, `Frames.OpacityOption` | 10 to 100 unless the module stops it sooner, step 5 |
| A box's border and background | `Frames.BorderOption`, `BackgroundOption` | 0 to 100, step 5, default 80 |
| A box's border size | `%d%%`, `Frames.BorderSizeOption` | 50 to 200, step 10, default 100 |
| Times | `ns.Text.Seconds`, `Minutes`, `Hours` | |

Pixels are for something on an icon or frame of a known size. A percent is for a size that follows something the game or the player sizes.

Text a module styles takes its outline from `ns.Fonts.OutlineOption` and Slug from `ns.Fonts.SmoothOption`, both defaulting to `ns.Fonts.GLOBAL` (Text Style's choice, each text's own look while it's off), never a list of its own; `ns.Fonts.TextOptions(prefix, extra)` gives the pair, which is how a module lists them. A box of ours whose look the player sets lists `ns.Frames.BoxOptions(prefix, extra)`, both in an `ns.Options` list. It reads them through `ns.Fonts` and calls `ns.Fonts.Follow` so a Text Style change reaches it.

A module's Chat Messages (`ns.ChatOption`) defaults to Global (`ns.CHAT_GLOBAL`), Text Style's Chat Messages Style, which is Forever++ Style while Text Style is off or at its default; a module that's quiet unless asked defaults to Off instead, and Off is never Global's. A choice the player saved, Forever++ Style too, beats Global, and `module:ChatStyle()` resolves it, so `module:Print` and the example rows show the style Global stands for. A plugin's Chat Messages stays a checkbox in Forever++ Style.

An icon button a module draws itself takes Icon Style and Glow from `ns.IconStyle.StyleOption` and `GlowOption` and draws through `ns.IconStyle.New`, never a look of its own.

### Sections

For a module with more than about five options, give them a `section` (an `ns.L` string). A header more than one module uses is a shared string, never a copy of the module's own: `L.SECTION_TOOLTIPS`, `_TEXT`, `_ICONS`, `_MINIMAP`, `_WORLDMAP`, `_CHAT`, `_NAMECOLORS`, `_BAR_TOOLTIP`, `_MORE_LINES`, `L.EDITMODE_SECTION` (Frame), `L.ICONMARK_SECTION_MARK` and `_SHOW`. Each change of section starts a header, and options before the first section go under Options. List options in the order they should show: the general ones first with no section (never a General header), the options most players change before the rare ones, and Chat Messages last.

A part is a band on its module's page, after the module's own options: Blizzard's expand bar with its checkbox (or dropdown) and its name, a click on the bar folding what's under it for the session, with its options, its Open row for a page of its own, and its buttons under it, all greyed out while it's off. Name a part for what it adds, never "Show X": the band and the list's row under the module both show that name. An option's own `section` inside a part is a smaller header in its band. A part with no options is its band and its description in gray under it. [docs/settings.md](docs/settings.md#parts) has the rest.

## Git

- Conventional Commits, lowercase: `type(scope): summary`, for example `feat(tooltip): show item level on gear`. Scopes: `core`, a module name in lowercase, `docs`, `toc`.
- Never commit SavedVariables, zips, or anything from the client folder.
- "Commit" means verify, stage, commit, and confirm a clean tree. Don't push unless asked.
- Every commit passes `tools/check.sh` first. The pre-commit hook runs it (`git config core.hooksPath .githooks`, once per clone); never commit with `--no-verify`. In a checkout where the hook isn't on, run the script by hand before committing.

## Verification

`tests/` holds the offline tests. They need only Lua 5.1, no client:

```
lua5.1 tests/run.lua          # every spec
lua5.1 tests/run.lua store    # the specs with that in their name
```

- A spec in `tests/spec/` covers each area of pure-logic `Lib/` code, Core's module lifecycle on stub frames and a stub clock, and the public API.
- Checks across the addon:
  - `globals`: no file writes a global the Lua rules don't allow, and every global it reads is Lua's or in `.luarc.json`.
  - `locales`: every `L.KEY` the code uses is defined in `Locales/enUS/`, and every other language is whole, translated from the English as it is now, and uses the client's own text where enUS says `[game]` or `[quotes]` (`tests/data/GameText.lua`).
  - `docs`: every Lib file has a row in the Lib tables here and a place in `docs/architecture.md`, and every click hint is written as Blizzard's are.
  - `modules`: every file loads offline, makes no frame, hook, timer, or event listener as it loads, and every module's settings are well formed.
  - `release`: the TOC's version, `Changelog.lua`, and `CHANGELOG.md` agree.
  - `snapshot`: every module, part, option, default, and kept data is what `tests/data/Snapshot.txt` records. Record a change that was meant with `lua tests/snapshot.lua --update`, in the same commit, and read that file's diff first.
  - `fixture`: a saved file as 1.10.0 wrote it, with every setting changed, still reads what the player chose after every step and move, at login, in a profile, and imported, and every 1.10.0 module name still leads somewhere. `fixture_kept` does the same for its settings that are no option (frame places and scales) and every module's data, the account's, a profile's, and each character's.
  - `rules`: each file's first line, no removed Classic globals, no `COMBAT_LOG_EVENT_UNFILTERED`, `WOW_PROJECT_ID`, `print`, and `IsInInstance` only where allowed, no tabs or trailing spaces, and CI's ASCII and Lua 5.1 syntax steps over the same files (`T.RepoFiles`).
- Each spec gets a fresh copy of the addon with the real `Lib/` and `Locales/enUS/` files against stubbed WoW globals, so specs can't depend on each other. A Lib file that caches a global at load needs that global stubbed before it loads. `tests/README.md` says how to write one.
- What to add: a check when you change or add Lib logic that has no frames in it, a spec when you add a Lib file, and a check in the `core_*` specs (each on a fresh real Core, `T.Core()`) when you change how Core turns modules on and off. Don't test frame or UI code.
- `tools/check.sh` and CI also run wowlua-ls (`wowlua_ls check .`) for types and secret values. `tests/wowlua.lua` compares its findings with `tests/wowlua-baseline.txt` and fails on a new one. A new finding is usually a real problem: fix it, or, when it's the checker's mistake, add it with `--update` and say why in the commit. Fixing one means taking it out of the baseline too (`--update` does it).

Before calling a change done:

1. Run `bash tools/check.sh`: the offline tests (which also hold CI's syntax, ASCII, and TOC steps) and wowlua-ls, everything CI fails a push on. It is not optional and "wowlua-ls isn't installed" is not a reason to skip it: the script downloads the pinned version itself.
2. In the Forever client: `/reload`, then check `/fpp` lists the module, toggle it off and on, and check BugSack and `Logs\FrameXML.log` for errors.
3. For anything that touches unit, aura, cast, or combat data, also test in combat, where secret values apply.
4. Report exactly what was checked. Name every step that still needs someone in the live client, and never claim in-game testing that didn't happen.

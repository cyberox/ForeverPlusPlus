# Settings audit: look options across modules

A pass over every module's `module.options` (`Modules/**`) after the player request "standardize all our settings so all stuff added by the addon has the same options". It lists where the look options (text, boxes, icons, sizes, opacity) differ for the same kind of thing, ranked by how much fixing it helps players, and says what was done about each. The rules it measures against are in `AGENTS.md` (Settings) and [settings.md](settings.md).

Each item says what's planned for it; the last section lists what was done.

## What's already the same

Most of the look options already come from one place, and these were left alone:

- **Outline and Smooth Text**: every module that styles its own text offers them through `ns.Fonts.OutlineOption` and `SmoothOption` (20 modules), all defaulting to Global (Text Style).
- **Styled boxes**: every box of ours whose look the player sets (Smart Buff's Reminder Button, Flight Timer's bar, Loot Log, Currency Bar, Compass Bar's Frame background, Quest Tracker's background) has the same Border, Border Style, Border Size, and (but Quest Tracker) Background Opacity, through `ns.Frames`.
- **Icon buttons**: all three a module draws itself (Smart Buff's Reminder Button, Quest Item Button, Fishing Key's button) use `ns.IconStyle`'s Icon Style and Glow.
- **Marks on item buttons**: every mark's size is `ItemButtons.SizeOption` (8 to 32 px, step 2), and Character Window's item level text uses the same range.
- **World map icons**: every layer's size and opacity is `MapPins.SizeOption` and `OpacityOption`.
- **Sounds and skip keys**: every Sound dropdown is `ns.Sounds.Option`, every modifier key `ns.Keys.Option`.
- **Opacity sliders** all step by 5 and show a percent. Their ranges differ by purpose (Hide Unit Frames 0 to 90, Quest Tracker's Finished Opacity 10 to 80, Quest Pins' Faded Opacity 20 to 100), which is right: each stops where the thing would vanish or look unchanged.
- **Scale sliders** (Tooltips, Target Markers, Combo Points, Keybind Text, Party Frames, Player Portrait, Quest Nameplates, Waypoints' marker, Player Nameplates' icons, and every Edit Mode frame's) are all 50 to 200 percent in steps of 10, as `AGENTS.md`'s slider table says.

## What differs, most helpful first

1. **Loot Log draws text in a box of its own with no text options.** Every other frame of ours with text (Currency Bar, Flight Timer, Combat Alert, Compass Bar, Framerate) offers Outline and Smooth Text; Loot Log's lines can't follow Text Style's outline or Slug at all. *Plan:* Outline and Smooth Text on Loot Log, Global by default, so its look is unchanged until the player picks.
2. **Compass Bar's Outline and Smooth Text sit under Bar, not Text.** It has a Text section (Text Size), but the outline options were in the Bar section among the background options. Every other module keeps its text options together (Keybind Text, Item Levels: size, then Outline, then Smooth Text). *Plan:* moved into Text, after Text Size.
3. **The Border checkbox's wording.** Every styled box now nests Border Style under Border, so each passed `L.FRAMES_BORDER_ANY_DESC` by hand and `FRAMES_BORDER_DESC` ("the thin border of the game's tooltips") was left saying something no box does any more. *Plan:* the Border checkbox says the one thing in `Frames.BorderOption` itself, and the old string is gone from every language.
4. **Quest Tracker's box opacity is named "Opacity"**, where every other box calls the same slider "Background Opacity" with the same description. *Plan:* it uses `Frames.BackgroundOption`'s name and description (same key, same 10 to 100 range, still in the Background row), and its own two strings are gone.
5. **The box options are written out by hand six times**, each wiring `requires`, `added`, `editMode`, and the Border description itself, so a box could easily miss one or nest it wrongly. *Plan:* `ns.Frames.BoxOptions(prefix, extra)` returns the set, in the one order, with Border Style and Border Size nested under Border; the six modules use it.
6. **The Outline and Smooth Text pair is written out by hand in 20 modules**, each repeating the section, `requires`, and `added`. *Plan:* `ns.Fonts.TextOptions(prefix, extra)` returns the pair; every module uses it.
7. **Scale sliders and Edit Mode's scale repeat the same numbers in 13 places.** *Plan:* `ns.Frames.ScaleOption` (Settings) and `ns.EditMode.Scale` (Edit Mode's slider and menu) give 50 to 200 in steps of 10 from one place.
8. **Unexplored Areas' Tint Strength steps by 10**, the one percent-of-opacity slider that doesn't step by 5. *Plan:* steps by 5; every saved value stays a step.
9. **Duplicated option plumbing.** `Fonts`, `Frames`, `IconStyle`, `ItemButtons`, `MapPins`, and `Sounds` each had their own copy of "copy `extra`'s fields onto the option". *Plan:* `ns.OptionWith(option, extra)` in Core; and `ns.Options(list)` lets a module's list hold a group of options (what the helpers above return), flattened in place. `part:AddOptions` flattens the same way.

## Left as they are, and why

- **Edit Mode or Settings for a box's look.** Currency Bar, Loot Log, and Flight Timer put their Border, Border Style, Border Size, and Background in Edit Mode, beside the frame; Compass Bar and Smart Buff (both with Edit Mode frames) keep theirs in Settings, and every module keeps Outline and Smooth Text in Settings. One rule would help (my suggestion: a frame of ours that's in Edit Mode keeps its box look there, its text look with Text Style in Settings). But Compass Bar's box options show only with its Frame background (`shown`), which Edit Mode's dialog can't do, and moving options between the two changes where players have learned to find them, so it wants the maintainer's call and a look in game first. Nothing about the saved values would change, so it needs no migration whenever it's done.
- **Text size units.** Compass Bar's Text Size is pixels (12 to 24), Bag Slot Counter's is a dropdown of the game's number fonts (Small, Normal, Large, Huge), Chat Font's is the chat's own sizes, and the rest are percents. Each follows a reason the slider table gives (pixels for our own frame of a known size, the game's own fonts kept native), and turning Bag Slot Counter's dropdown into a slider would need a migration for a released option and change its look between steps. Not worth it.
- **A Font dropdown on every module.** Only Text Style, Chat Font, and Quest Tracker have one. Every other module's text already follows Text Style's Font through Global, so adding a Font dropdown to 20 modules would add 20 rows most players never touch.
- **Scale and size names.** "Scale" (Tooltips), "Size" (Zone Info, Quest Nameplates, Combo Points), and "Ring Size", "Marker Size", "Icon Size", "Level Size" each say what they size, which beats one shared name. The three bare "Size" ones could say what (Zone Info's panel, the quest icon, the combo points), but that's rewording three strings in six languages for little; left.
- **Range outliers.** Zone Info's Size is 70 to 150 and Square Minimap's Border Size 50 to 150: both stop where the art or the map panel stops fitting, which needs checking in game before widening. Forever Quest Icons' 50 to 300 is a share of the text's size, as `settings.md` says.
- **Borders that aren't styled boxes.** Chat Border (Thin, Stone, Gold, with a color and fade, on Blizzard's chat windows), Square Minimap's Border (ten frame arts), Tooltips' border colors, and Disenchant Icons' ring are a different thing from a box of ours: art sets on Blizzard's frames or marks. `Frames.StyledBox` can't draw them.
- **Nameplates' Smooth Text.** Player and NPC Nameplates offer Outline (`PlateLabel.OutlineOption`, limited to the nameplate font's outlines) but no Smooth Text. Whether Slug works on Blizzard's nameplate fonts needs checking in game first.
- **A Scale on every Edit Mode frame.** Every frame registered with `EditMode.RegisterModule` already gets the 50 to 200 scale slider; the two registered by hand (Smart Buff's Reminder Button, Movable Framerate) give the same one. Nothing missing.
- **Opacity helper.** The opacity sliders already agree on step and format, and their ranges rightly differ, so a helper would only move the numbers.

## Commits

See the branch's log; each helper and its conversions is one commit, after this audit.

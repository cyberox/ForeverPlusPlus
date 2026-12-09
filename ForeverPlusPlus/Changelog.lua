-- The release notes the Changelog page in Settings shows, newest first. The game can't read
-- CHANGELOG.md at the repo root, so this is the same notes as data: change both together.
-- Headings and module names come from ns.L; the notes themselves are English, like CHANGELOG.md.
-- Each release: `version`, `date`, and `sections` of `{ heading, entries }`, where an entry is a
-- line of text or `{ name, text }` (a name shown in gold before its text). Changes not released
-- yet go first, with `version = L.CHANGELOG_UNRELEASED` and no date.
local _, ns = ...

local L = ns.L

ns.changelog = {
    {
        version = L.CHANGELOG_UNRELEASED,
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.AUTOCOMPANION_TITLE, "A new module, off by default, that brings out a companion "
                    .. "pet whenever you have none: after logging in, coming back to life, leaving "
                    .. "combat, dismounting, landing, or leaving stealth. Pick the last one you "
                    .. "summoned, a random favorite, or any. It waits while you cast, eat, or drink, "
                    .. "never summons in battlegrounds, and leaves a pet you dismissed yourself alone "
                    .. "until you change zones." },
                { L.RAREALERT_TITLE, "A new module, off by default, that tells you when a rare or "
                    .. "rare elite is near: when its nameplate appears, when you target it or point at "
                    .. "it with the mouse, or when the game marks it on your minimap. It plays a sound, "
                    .. "says in chat which rare it is with its map coordinates, and shows its name at the "
                    .. "top of the screen where raid warnings show, once per rare for the minutes you "
                    .. "pick (10 to start). Each way of finding one is its own checkbox, Rare Elites Only "
                    .. "leaves plain rares alone, and Map Pin puts your map pin on the rare. It stays "
                    .. "quiet in dungeons, raids, and battlegrounds, and skips rares that are dead or "
                    .. "tapped by someone else." },
                { L.SMARTMACROS_TITLE, "Smart Buff's Summon Your Pet, off by default, for Hunters and "
                    .. "Warlocks, makes a missing pet one more thing the macro and its Reminder "
                    .. "Button cast: Call Pet, Revive Pet once the pet is dead, or the demon you "
                    .. "summoned last (the Imp when you have no Soul Shard). It never asks while "
                    .. "you're mounted or flying, or after you dismissed the pet yourself." },
                { L.SMARTMACROS_TITLE, "Smart Buff's Food Buff and Sleeping Bag, off by default, put "
                    .. "your food and sleeping bag in the Smart Buff macro and its Reminder Button, "
                    .. "after the buffs, so one key does it all out of combat. Once nobody needs a buff "
                    .. "from you, Food Buff eats the best food in your bags for your level that makes "
                    .. "you Well Fed while you aren't, for the extra experience while leveling (Only "
                    .. "While Leveling, on, leaves it out at the highest level). After that, Sleeping "
                    .. "Bag unrolls your sleeping bag while you're leveling and don't have its "
                    .. "experience bonus, and with Until Fully Rested, until the bonus has stacked 3 "
                    .. "times. Buffs come first, as a moment's cast, then the food's 10 seconds, then "
                    .. "the bag's minute of rest, so nothing cuts short the one before. Thanks to "
                    .. "xh43k for the idea." },
                { L.SMARTMACROS_TITLE, "Smart Buff's Elixirs and Stones, off by default, puts your "
                    .. "elixirs and sharpening stones or weightstones in the Smart Buff macro and its "
                    .. "Reminder Button, out of combat, before the food. Once nobody needs a buff from "
                    .. "you, it drinks the best elixir in your bags for your level that raises something "
                    .. "none of your elixirs raises now, so one still running is never wasted, and puts "
                    .. "the best stone that fits on a weapon with no temporary buff. Warriors and Rogues "
                    .. "skip elixirs only casters want, and Mages, Priests, and Warlocks those only "
                    .. "fighters want. Thanks to the tester who asked." },
                { L.BANKSNAPSHOT_TITLE, "A new part of the Bags module, off by default, that adds a "
                    .. "small bank button to the title bar of your bag window. It opens a window of "
                    .. "your bank as you last saw it, from anywhere: every slot of the bank and its "
                    .. "bags, with each item's tooltip, count, and quality border, and Shift click to "
                    .. "link one. It says when the bank was last seen, and a dropdown shows the banks "
                    .. "of your other characters that opened theirs with it on. The button can sit at "
                    .. "the title bar's right or left, or not at all, and /fpp bank opens the window "
                    .. "too, for players with a bag addon, as does a key you can set in Key Bindings, "
                    .. "under Forever++. Item Marks' marks show on its items as they do in the bank, "
                    .. "by each mark's Bank checkbox: item levels, upgrade arrows, the red of Unusable "
                    .. "Items Tint, and the rest. Thanks to the CurseForge tester who asked for it." },
                { L.TRAINERSPELLS_TITLE, "A new part of the Trainers module, off by default, that shows the class spells "
                    .. "your trainer teaches in a panel beside the spellbook: what you can learn now, "
                    .. "with what it costs together, what comes at each later level, and what you "
                    .. "already know, set out like another page of the book. Each spell shows its rank, "
                    .. "the level it needs, and its cost, or Quest for one a quest teaches, and its "
                    .. "tooltip has the rank too. Costs show once you've visited a class trainer, and "
                    .. "are what that trainer asked, reputation discount and all. A book tab after "
                    .. "the spellbook's own tabs shows and hides the panel, and it stays closed on that "
                    .. "character until you press it. A Hunter's pet trainer skills aren't listed." },
                { L.SMARTMACROS_TITLE, "Health and Mana's Potion After the Stone, off by default, uses "
                    .. "the Healthstone or mana gem on one press in combat and the potion on the next, "
                    .. "and shows the potion on the button once the stone is used. The sequence starts "
                    .. "over when combat ends, and a stone still cooling down is left out until it's "
                    .. "ready, so the potion comes first meanwhile. Thanks to Bisonsky65995 for the "
                    .. "idea." },
                { L.SMARTMACROS_TITLE, "Health and Mana's Conjure When Out, off by default, for Mages: "
                    .. "out of combat with nothing to eat in your bags, the Health macro casts Conjure "
                    .. "Food at the best rank you know, and with nothing to drink the Mana macro casts "
                    .. "Conjure Water, so the same button makes some and eats or drinks it on the next "
                    .. "press. Food or drink you bought or cooked is still used first, and nothing "
                    .. "changes in combat. Thanks to Bisonsky65995 for the idea." },
                { L.FASTLOOT_TITLE, "Hide Loot Window, off by default, keeps the loot window from "
                    .. "flashing on screen while everything is taken at once. It shows as soon as "
                    .. "anything is left to loot by hand: a roll, master loot, a bind on pickup item "
                    .. "to confirm, or bags too full for the rest." },
                { L.NAMEPLATES_TITLE, "Nameplate Highlight, a new part, off by default, brightens the health "
                    .. "bar of the nameplate under the mouse a little, in the game's own highlight, over "
                    .. "whatever color the bar has. A nameplate showing only a name has its name brightened "
                    .. "instead. Friendly nameplates in dungeons and raids aren't lit, "
                    .. "since the game keeps them from addons there. Thanks to xh43k for the idea." },
                { L.NAMEPLATES_TITLE, "Nameplate Combo Points' Offset moves the points further from the "
                    .. "nameplate, clear of the debuffs above it or the cast bar below it. It starts at "
                    .. "0, where they sit now. Thanks to MalibThalion for the idea." },
                { L.RECIPESHOPPING_TITLE, "Shop for more than one craft of a recipe. The Recipes button "
                    .. "under the list shows your tracked recipes, each with a count to set how many times "
                    .. "you want to make it, and the list shows what's still missing for that many. The "
                    .. "same count sits beside Track Recipe in your professions window while the recipe is "
                    .. "tracked. Each recipe starts at one, and its count is forgotten when you stop "
                    .. "tracking it. Thanks to xh43k for the idea." },
                { L.RECIPESHOPPING_TITLE, "The recipe tracker under your quests counts a recipe's "
                    .. "materials for as many crafts as you set, \"3/50 Linen Cloth\" for ten, and ticks "
                    .. "one off only once you have enough for all of them." },
                { L.QUICKPOST_TITLE, "Quest Items, off by default, lists quest items that can be sold "
                    .. "at auction too, for the ones you no longer need. They were always left out." },
                { L.QUICKPOST_TITLE, "The Post button's tooltip is in three groups (the post, the money, "
                    .. "the vendor's price to compare) and says what you receive after the auction "
                    .. "house's cut. The price's age sits beside the unit price. Auction House Cut and "
                    .. "Vendor Price are options, both on." },
                { L.CHATWINDOW_TITLE, "Chat Toggle, a new part, off by default, adds a button under the "
                    .. "chat buttons, and a key in Key Bindings, that hides the chat windows, their tabs, "
                    .. "and the buttons beside them, and shows them again. The chat shows while you type, "
                    .. "and each character remembers." },
                { L.CHATWINDOW_TITLE, "Keep Chat Visible's Keep For sets how long chat text stays "
                    .. "before it fades, from 10 seconds to 10 minutes, where the game always fades it "
                    .. "after two. Its last step, Always, keeps it on screen for good, as before, and is "
                    .. "where it starts. Thanks to xh43k for the idea." },
                { L.CHATTEXT_TITLE, "Mentions, a new part, off by default, colors your character's "
                    .. "name, and keywords you set with its Set Keywords button, when other players "
                    .. "write them in channels, say, yell, guild, party, raid, or instance chat, and "
                    .. "plays a sound. Only whole words count, in any case, never inside a link or a "
                    .. "web address, and never in your own lines. Pick the color and the sound, and "
                    .. "Flash Taskbar flashes the game's icon on your taskbar too." },
                { L.CHATTOOLS_TITLE, "Web Links, a new part, off by default, makes web addresses in "
                    .. "chat (http://, https://, or www.) links in the game's link color. Click one "
                    .. "and the address shows in a box, selected, ready to copy with Ctrl+C." },
                { L.UNITFRAMES_TITLE, "Click Cast Exceptions, a new part, off by default, leaves the unit "
                    .. "frames you pick out of Blizzard's click casting, the player and target frames to start "
                    .. "with, so a plain left click targets and a right click opens the menu there while "
                    .. "your party and raid frames keep their healing clicks. Clicks with Shift, Ctrl, or "
                    .. "Alt, and the other mouse buttons, still cast on them. A change made in "
                    .. "combat waits for it to end. Thanks to xh43k for the idea." },
                { L.MOVABLEWINDOWS_TITLE, "The click casting window can be moved too. Thanks to xh43k "
                    .. "for the report." },
                { L.MOVABLEWINDOWS_TITLE, "The Cooldown Settings window can be moved and resized "
                    .. "too." },
                { L.HIDEMINIMAPBUTTONS_TITLE, "Day and Night Indicator can hide the sun or moon by "
                    .. "the minimap: with the buttons, until the mouse is over the minimap, or "
                    .. "always. It shows by default." },
                { L.CHATSOUNDS_TITLE, "Whispers, off by default, plays the sound you pick when someone "
                    .. "whispers you, in place of the game's own whisper sound, which is muted while "
                    .. "it's on. So guild chat can keep the Whisper sound and still sound different "
                    .. "from a whisper." },
                { L.SQUAREMINIMAP_TITLE, "Grow Header With Map, off by default, makes the zone name, "
                    .. "tracking, and calendar bigger along with the minimap when Edit Mode makes it "
                    .. "bigger. The game grows only the map." },
                { L.PROFESSIONS_TITLE, "Sort Recipe List can sort by Kind: recipes that do the same "
                    .. "thing stand together, strongest first, so every Mana Potion is in one run and "
                    .. "the Elixirs of Defense sit by the Stoneshield Potions. With Without Categories, "
                    .. "it's one list by kind. Kinds come from what each recipe does in the game's own "
                    .. "data, so they work in every language, for Alchemy, Enchanting (by slot and "
                    .. "stat), Cooking, First Aid, Engineering's explosives, and Blacksmithing's "
                    .. "stones. Thanks to justggman for the idea." },
                { L.PROFESSIONS_TITLE, "Hide Outdated Ranks, off by default, hides a recipe that can't "
                    .. "raise your skill any more once you know a stronger rank of it, and its Filter "
                    .. "menu checkbox says how many it hides. A potion and an elixir aren't ranks of "
                    .. "each other, Fire Protection doesn't replace Frost Protection, a stronger but "
                    .. "shorter elixir replaces nothing, and favorites always show. Thanks to justggman "
                    .. "for the idea." },
                { L.PROFESSIONS_TITLE, "Unlearned Recipes' Where to Get Them, off by default, says in "
                    .. "an unlearned recipe's tooltip in the recipe list where it comes from: the recipe "
                    .. "item that teaches it, or its trainer. With the QuestieDB addon, Vendors, Drops, "
                    .. "and Quests adds the vendors that sell the recipe item, your faction's and the "
                    .. "nearest first, each with its zone and coordinates, then what drops it and the "
                    .. "quests that give it, three of each with how many more. Ctrl+click the recipe's "
                    .. "Learned From line to put your map pin on the nearest vendor." },
                { L.QUESTTRACKER_TITLE, "Zone Headers, off by default, groups your tracked quests by "
                    .. "zone, each zone under its name as the quest log shows it, so you can see which "
                    .. "quests belong where. Sort Quests orders the quests within each zone, and Current "
                    .. "Zone First puts the zone you're in at the top. Click a zone's header to collapse "
                    .. "it: its quests hide but stay tracked, and each character remembers which zones "
                    .. "are collapsed. Each name has a thin line beside it, and under Zone Headers in "
                    .. "Settings you can set its size, color, outline, alignment (left, in line with "
                    .. "the quest names, or centered), the space above and below it, and a count of "
                    .. "the zone's tracked quests after the name or at the right. With more quests "
                    .. "than the tracker has room for, the headers stay and the quests at the bottom "
                    .. "that don't fit are left out, as the game leaves out quests it has no room for." },
                { L.CHANGELOG_SETTINGS, "A Preview at the top of a module's page shows a sample of "
                    .. "what it changes, drawn as your settings are now: a sample bag for Item Levels, "
                    .. "Upgrade Arrows, Already Known, Appearance Icons, Disenchant Icons, and Unusable "
                    .. "Items Tint, and a sample action bar for Keybind Text, Cooldown Numbers, Action "
                    .. "Bar Colors, and Spell Ranks. The action bar can be shown out of range, out of "
                    .. "mana, and on cooldown, and Hold to Compare shows the sample without Forever++. "
                    .. "Tooltips shows a real tooltip, your own or your target's, and Item Tooltips a "
                    .. "real item's, one you pick from a list, as do Gathering Skill Tooltips and "
                    .. "Waylaid Crates, starting on a locked box and a crate. Nameplate Colors, Quest "
                    .. "Nameplates, Nameplate Highlight, and Nameplate Combo Points show sample enemy "
                    .. "nameplates, and Player Nameplates and NPC Nameplates sample friendly ones. Chat "
                    .. "Levels, Short Channel Names, Quest Links, Chat Filters, Chat Font, Chat "
                    .. "Border, Chat Tabs, Chat Buttons, Chat Edit Box, Chat Copy, and Chat Toggle "
                    .. "show a sample chat window with its tabs, buttons, and the box "
                    .. "you type in, Quest Tracker and Quest Details a sample "
                    .. "quest tracker, XP Bar Text and Reputation Bar Text sample experience "
                    .. "and reputation bars, Buff Timers a row of sample buffs counting "
                    .. "down, Bag Slot Counter a sample bag bar, and Class Colors, Portrait Dragons, "
                    .. "Party Frame Text, and Druid Mana Bar sample player, target, and party frames, "
                    .. "with a player, an enemy, or a friendly NPC as the target. "
                    .. "Combat Alert, Compass Bar (which turns from side to "
                    .. "side), Currency Bar, Low Ammo Warning, Durability "
                    .. "Warning, Flight Timer, Quest Item Button, Fishing, Smart Macros, Loot Log, "
                    .. "Loot Rolls, Minimap Button, Movable Framerate, Text Style, and Waypoints "
                    .. "show their own "
                    .. "text, box, bar, arrow, or button, and Target Markers its ring, which follows your mouse. "
                    .. "Whisper Window shows a sample of its window, with made-up conversations to "
                    .. "click through. "
                    .. "The preview stays at the top of the page while you scroll its options, "
                    .. "and a tall one (the quest tracker, a tooltip, the chat window, unit "
                    .. "frames, nameplates, the loot frames) sits beside the options in the "
                    .. "Forever++ window when it's wide enough. The Examples checkbox at the top of "
                    .. "a module's page shows or hides every preview and chat example at once, for "
                    .. "your whole account. "
                    .. "A sample answers the mouse as the real thing does: icons and buttons "
                    .. "light up and show their tooltip, a sample nameplate is highlighted and "
                    .. "a click targets it, the sample chat counts your mouse as Mouse Over "
                    .. "and a click on a tab brings it to the front, and a quest in the sample "
                    .. "tracker brightens." },
                { L.SHAREDEDITMODE_TITLE, "A Layout for Each Profile, off by default, remembers the "
                    .. "Edit Mode layout for each Forever++ profile and switches to a profile's layout "
                    .. "when you switch to that profile, so one switch changes the whole setup. "
                    .. "Characters on the same profile share its layout. Thanks to xh43k for the idea." },
                { L.HIDEANDFADE_TITLE, "Hide Swing Timer, a new part, off by default, hides the "
                    .. "game's swing timer on characters that don't fight in melee: Mages, Priests, "
                    .. "Warlocks, and Druids out of Cat and Bear Form. Hunters Too hides it for "
                    .. "Hunters as well." },
                { L.HIDEANDFADE_TITLE, "Layout Visibility, a new part, off by default, puts what "
                    .. "shows in the Edit "
                    .. "Mode layout in use in one list, each layout with its own choices. The menu, "
                    .. "the bags, and the player and target frames are hidden for a layout through "
                    .. "Hide Bag and Menu Bars and Hide Unit Frames, and come back when you switch to "
                    .. "a layout that shows them. Action Bar 1, which Edit Mode can't hide, is "
                    .. "faded out for a layout here, always, in or out of combat, with its keys still "
                    .. "working. Action bars 2 to 8, the Cooldown Manager, the "
                    .. "Personal Resource Display, the Swing Timer, and the Damage Meter are Edit "
                    .. "Mode's own Visible settings, which the game already keeps in each layout, "
                    .. "set here without opening Edit Mode. Thanks to xh43k for the idea." },
                { L.HIDEANDFADE_TITLE, "Fade Action Bars, a new part, off by default, fades the "
                    .. "action bars you pick, and the pet bar, until you need them: while the "
                    .. "mouse is over one, all through a fight, or while you have a target, each "
                    .. "as you choose, with Faded Opacity for how much of a faded bar still "
                    .. "shows. Their keys still work, and a bar shows while you drag a spell to "
                    .. "it, while the spellbook is open, and while a flyout from it is open. "
                    .. "Where Layout Visibility also sets Action Bar 1, its choice wins. Show All "
                    .. "Together, off by default, shows every faded bar while the mouse is over any "
                    .. "of them, and fades them out together once it leaves. Thanks to xh43k for "
                    .. "the idea." },
                { L.HIDEANDFADE_TITLE, "Hide Unit Frames' Show with a Target, off by default, "
                    .. "shows the player and target frames while you have a target, as Fade Action "
                    .. "Bars' option of that name does for the bars. Thanks to xh43k for the idea." },
                { L.CATEGORY_ACTIONBARS, "Keybind Text's Hide Macro Names, off by default, takes "
                    .. "the macro names off your action buttons." },
                { L.TOOLTIPS_TITLE, "Guild Rank, off by default, adds a player's guild rank to "
                    .. "their guild's line: in brackets, after a dash, or before the guild's name, in "
                    .. "the name's color, gray, or white, and for everyone or only your own guild. "
                    .. "Thanks to xh43k for the idea." },
                { L.WORLDMAP_TITLE, "Fade Map When Moving, the game's own setting, is on the World "
                    .. "Map page too, with Faded Opacity under it to set how solid the map stays "
                    .. "while you move: the game always fades it to 50%." },
                { L.WORLDMAP_TITLE, "Game Icons, a new part, off by default, sets how big and how solid the game's "
                    .. "own icons on the world map are, with a slider for each kind: quests, quest "
                    .. "givers, the map pin, flight masters, dungeon entrances, towns and "
                    .. "landmarks, rares and treasures, and your corpse and graveyards. Player "
                    .. "Arrow and Group Members size your arrow and your group's dots. Everything "
                    .. "starts at 100%, as the game draws it." },
                { L.LOOTLOG_TITLE, "Bag Total shows how many of an item you carry now after its "
                    .. "line, and Sound plays one for an item of a quality you pick or better "
                    .. "(both off by default). Under Frame, Width sets how wide the log is, New "
                    .. "Lines At brings new lines in at the top, and Alignment starts the lines "
                    .. "from the right. Reputation and Experience add a line for what you gain, "
                    .. "Value shows what your items are worth to a vendor or at auction at the "
                    .. "other end of the line, and Keep Good Items Longer holds an item of a "
                    .. "quality you pick up for longer than the rest (all off by default)." },
                { L.MOVABLEWINDOWS_TITLE, "Opacity While Dragging makes a window see-through while "
                    .. "you drag it, so you can see what's behind it as you place it. At 100%, the "
                    .. "default, it doesn't fade." },
                { L.UPGRADEARROWS_TITLE, "Only My Armor Type, off by default, keeps the arrows off "
                    .. "armor lighter than the heaviest your class can wear now, so a Warrior following "
                    .. "them stays in mail, then plate once they learn it at 40, instead of ending up "
                    .. "in leather. Cloaks, rings, necks, trinkets, weapons, and shields are judged as "
                    .. "before. Turn it off to have any armor you can wear judged by its stats alone. "
                    .. "Thanks to xh43k for the idea." },
                { L.UPGRADEARROWS_TITLE, "Attack Power on an item counts as ranged attack power "
                    .. "too, so Hunters' arrows no longer undervalue it. The stat weights page says "
                    .. "which weights Spell Power and Attack Power count toward. Thanks to xh43k for "
                    .. "the report." },
                { L.UPGRADEARROWS_TITLE, "Your primary and secondary talents each keep their own "
                    .. "tree pick on the stat weights page, so switching talents switches the "
                    .. "weights with them. Thanks to xh43k for the idea." },
                { L.MINIMAPBUTTON_TITLE, "Keep On Edge, off by default, keeps the button on the "
                    .. "minimap's border: dragging it slides it around the edge instead of putting "
                    .. "it anywhere." },
                { L.MINIMAPBUTTON_TITLE, "Stat Weights in Menu, off by default, adds a Stat Weights "
                    .. "submenu to the quick toggles for switching the talent tree Upgrade Arrows "
                    .. "judges gear by, such as a Druid's Feral Bear. Thanks to xh43k for the idea." },
                { L.SMALLHELPERS_TITLE, "Talent Gear Sets, a new part, off by default, puts on an "
                    .. "equipment set you pick when you switch between your primary and secondary "
                    .. "talents, one set for each, kept per character. A switch in combat waits for "
                    .. "the fight to end. Thanks to xh43k for the idea." },
                { L.ITEMMARKS_TITLE, "Upgrade Arrows, Unusable Items Tint, Already Known, Appearance "
                    .. "Icons, Item Levels, and Bind on Equip Marks also mark the loot lists of the "
                    .. "DungeonJournal addon, if you have it, each with a checkbox under Compatible "
                    .. "Addons' DungeonJournal, off by default. Thanks to xh43k for the idea." },
                { L.ITEMMARKS_TITLE, "The same marks also go on the items in the Polestar addon's "
                    .. "window, if you have it: a guide's rewards, a dungeon's quest rewards and "
                    .. "boss drops, and the item Lookup shows. Turn on Compatible Addons' Polestar, "
                    .. "off by default, which starts with Upgrade Arrows. Thanks to xh43k for the "
                    .. "idea." },
                { L.CHARACTERWINDOW_TITLE, "Hit Cap, a new part, off by default. The Hit Chance "
                    .. "tooltip shows how far your hit is from the raid boss cap for the way your "
                    .. "class fights: red with what's missing, green once capped." },
                { L.RECIPESHOPPING_TITLE, "Materials You Have, a new option, off by default, lists "
                    .. "the materials you already have enough of too, after those still to buy, "
                    .. "each with how many you have of how many are needed. Thanks to sam-sly for "
                    .. "the idea." },
                { L.QUESTPINS_TITLE, "Show on Minimap, a new option, off by default, puts the ! "
                    .. "and ? pins on the minimap too. They show only past the range where the game "
                    .. "marks quest givers itself, and leave a ? to the game where it marks the "
                    .. "quest." },
                { L.WORLDMAP_TITLE, "Points of Interest has two Show on Minimap options, off by "
                    .. "default: one for dungeon and raid entrances, and one for boats, zeppelins, "
                    .. "and the Deeprun Tram." },
                { L.UNUSABLEITEMSTINT_TITLE, "Bandages, a new option, off by default, tints your "
                    .. "bandages red on your action bars and in your bags while you can't be "
                    .. "bandaged again." },
                { L.ITEMMARKS_TITLE, "Bind on Equip Marks, a new part, off by default, marks the "
                    .. "items that bind when equipped and aren't bound to you yet, in your bags, the "
                    .. "bank, and the loot window, with the letters BoE or a coin. Gray and white "
                    .. "items are left out unless you turn them on. Thanks to xh43k for the idea." },
                { L.ITEMMARKS_TITLE, "Equipment Set Icons, a new part, off by default, puts a small "
                    .. "shield on the items in your bags and bank that are in one of your "
                    .. "equipment sets, in the bottom left corner unless you pick another. Its Icon "
                    .. "option swaps the shield for the Equipment Manager's helm and sword, a "
                    .. "breastplate, a check mark, or a star, and its Color option turns the shield "
                    .. "gold, blue, green, or red. Only the "
                    .. "copy the set uses is marked, not a second one. Thanks to xh43k for the idea." },
                { L.XPREPBARS_TITLE, "Click to Open Reputation, off by default, opens the Reputation "
                    .. "tab of your character window at the watched faction when you click the "
                    .. "reputation bar, out of combat. Thanks to xh43k for the idea." },
                { L.QUESTPINS_TITLE, "Experience, off by default, adds what a quest gives at your "
                    .. "level to the details a pin's tooltip shows with Shift, and what the quests "
                    .. "after it in its chain give together. It's an estimate, and shows nothing at "
                    .. "the level cap. Thanks to xh43k for the idea." },
                { L.WORLDMAP_TITLE, "Points of Interest's Gray Out Undiscovered, off by default, "
                    .. "draws the flight masters you haven't discovered yet in gray, once you've "
                    .. "opened a flight master's map on their continent. Thanks to xh43k for the idea." },
                { L.COMPATIBLEADDONS_TITLE, "A new module with everything Forever++ does with the "
                    .. "other addons you have in one place, a part for each addon, so you can turn "
                    .. "any of it off: the bag addons, DungeonJournal, OpenMap, Polestar, QuestieDB, "
                    .. "and Total RP 3. What already worked with an addon stays on. World Map's "
                    .. "OpenMap checkbox, Icons Across OpenMap's Map, moved here as the OpenMap "
                    .. "part, and keeps your choice." },
                { L.COMPATIBLEADDONS_TITLE, "Turning QuestieDB off here stops Forever++ reading it, "
                    .. "and the modules that need it, such as Quest Pins and Townsfolk, stop working "
                    .. "until you turn it back on." },
                { L.COMPATIBLEADDONS_TITLE, "Forever Leveling BiS, a new part, off by default, has Upgrade Arrows judge gear "
                    .. "by that addon's stat weights for your spec, so both addons' arrows agree, and "
                    .. "the arrows change when its weights do. Your own weights stay as you set them for "
                    .. "when it's off." },
                { L.CHANGELOG_SETTINGS, "When another addon you have does the same job as a module or part, and both are "
                    .. "on, its page in Settings says so in a gray line, such as \"Leatrix Plus does this "
                    .. "too, so turn one of them off.\" Nothing is turned off for you. It knows Leatrix "
                    .. "Plus, Questie, Prat, and Forever Leveling BiS, and the addons Upgrade Arrows, "
                    .. "Trainer Spells, and Gathering Map already named." },
                { L.APICOMPAT_TITLE, "A new module, off by default, that stands in for another addon "
                    .. "while it isn't installed, so addons made to read that addon read Forever++ "
                    .. "instead. It has three parts, each off by default too. Thanks to xh43k for the "
                    .. "idea." },
                { L.APICOMPAT_TITLE, "Auctionator gives other addons Auction House's Auction Prices "
                    .. "through Auctionator's own price functions. Cheap Upgrades takes our scan as "
                    .. "it took Auctionator's, so one scan of the auction house serves both. "
                    .. "Auctionator's searches and shopping lists aren't part of it." },
                { L.APICOMPAT_TITLE, "Pawn gives other addons Upgrade Arrows' stat weights and "
                    .. "upgrades, as one Pawn scale called Forever++. With it on, Cheap Upgrades' "
                    .. "Use Pawn's Stat Weights judges gear by your Forever++ weights, with nothing "
                    .. "to export or import." },
                { L.VENDORS_TITLE, "Auto Restock, a new part, off by default, buys more of the ammo in "
                    .. "your ammo slot and of the reagents your known spells use up when you talk to a "
                    .. "merchant who sells them: up to 1000 shots and one full stack of each reagent "
                    .. "by default, only what fits in your bags, and no more than the Spend Limit for "
                    .. "the visit (10 gold by default). It says in chat what it bought and what it "
                    .. "cost. Hold the Skip Key to skip it; it never buys in combat." },
                { L.GEARWARNINGS_TITLE, "Low Reagents Warning, a new part, off by default, warns once "
                    .. "when a reagent your known spells use up drops below a count you pick (5 by "
                    .. "default) and again when it runs out, on screen, in chat, or with a sound, as "
                    .. "Low Ammo Warning does. A Warlock's Soul Shards count too. Only reagents you've "
                    .. "carried since logging in warn, so a spell you never use is quiet." },
                { L.APICOMPAT_TITLE, "TomTom, a new part, off by default, stands in for the TomTom "
                    .. "addon while it isn't installed, so addons that send waypoints to TomTom, such "
                    .. "as Questie's Set TomTom Target and Ctrl+click on its map icons, put the map pin "
                    .. "there instead, named for what it points to, and Waypoints' arrow follows it. "
                    .. "There's one waypoint at a time, each taking the map pin's place, and TomTom's "
                    .. "own arrow, waypoint list, and options aren't part of it. /way stays "
                    .. "Waypoints'. Polestar's TomTom options need TomTom itself installed." },
                { L.CHANGELOG_SETTINGS, "Color settings show a small swatch of each color in their "
                    .. "dropdown, and a new Custom... choice opens the game's color picker to "
                    .. "choose any color." },
                { L.CHANGELOG_SETTINGS, "All Modules Off, a new preset, turns every module off, so "
                    .. "Forever++ changes nothing until you turn modules on. A fresh install asks "
                    .. "once, at its first login, whether to start from it or from Recommended "
                    .. "Defaults, for players whose UI replacement such as ElvUI already does some "
                    .. "of the same things. Cancel keeps Recommended Defaults, and updating from an "
                    .. "older version asks nothing." },
                { L.ITEMTOOLTIPS_TITLE, "Item Count's Other Characters, off by default, adds a "
                    .. "line for each of your other characters on the same realm that has the item, "
                    .. "its full name in its class color, with what's in its bags and bank as it left "
                    .. "them. A character shows once it has logged in with Item Count on, and the "
                    .. "bank counts Item Count already kept come along. Forget Character drops one "
                    .. "you deleted." },
                { L.CURRENCYBAR_TITLE, "All Characters, off by default, lists each of your "
                    .. "characters' gold in the tooltip, with their total. A character shows once it "
                    .. "has logged in with it on, and Forget Character drops one you deleted." },
                { L.MAIL_TITLE, "A new module in Items, off by default with each of its four "
                    .. "parts. Express Clicks: Shift+click a mail to take everything in it, "
                    .. "Ctrl+click to send it back, and Alt+click an item in your bags to attach "
                    .. "it while you write a mail; a mail's tooltip says so and lists every item "
                    .. "in a mail of more than one. Mail with C.O.D. and mail from a GM are never "
                    .. "taken. Recipients: a button beside To: opens a menu of your characters on "
                    .. "the realm (with their surnames), the names you mailed last there, your "
                    .. "friends, and your guildmates. Select Mail: a checkbox on each mail, and "
                    .. "Open Selected and Return Selected, one mail action at a time as the game's "
                    .. "own Open All Mail goes, stopping when your bags are full. Mail Summary "
                    .. "says in chat the items you took once you leave the mailbox." },
                { L.MAIL_TITLE, "Bank Alt, a fifth part, off by default, shows a panel beside the "
                    .. "mailbox while you write a mail, shaped as Quick Post's, with the items in your "
                    .. "bags that sell at auction for more than a vendor pays, by Quick Post's own "
                    .. "rule, to mail them to a bank alt first. Pick the bank alt from your characters "
                    .. "on the realm at the panel's bottom. Click an item to attach every stack of it "
                    .. "that fits, or Send to mail the list, up to 12 stacks a mail, one mail a click, "
                    .. "each waiting until the game says the last one went. Right click keeps an item "
                    .. "out of Send. Soulbound items are never listed, and nothing goes while you play "
                    .. "the bank alt itself. Thanks to the tester who asked for it." },
                { L.QUESTPINS_TITLE, "Quest Objective Areas, a new part, off by default, puts dots on the world map where "
                    .. "the quests in your log send you: the creatures to kill, the objects to use, and what "
                    .. "drops the items they ask for, one dot for each group of spawns. Finished objectives "
                    .. "are left out, and a dot's tooltip names the quest and its objective. Options pick "
                    .. "which kinds show, whether for every quest, the tracked ones, or only the selected "
                    .. "one, how far apart spawns can share a dot, the dots' size, opacity, and color, each "
                    .. "quest its own or one for all, and whether they show on continent maps and the "
                    .. "minimap, where Minimap Dot Size can size them apart from the map's. Ctrl+click "
                    .. "a dot to set a map pin there." },
                { L.AUTOROLL_TITLE, "A new part of the Loot module, off by default, that rolls for "
                    .. "you on group loot: Greed or Pass on gear your character can't use (Greed to "
                    .. "start with), and Greed on green items that bind when equipped if you like. It "
                    .. "never rolls Need, never on an item that binds when picked up, and by default "
                    .. "never in a raid group; hold the Skip Key as a roll appears to roll yourself. "
                    .. "Chat says what it rolled on each item, and why." },
                "For addon authors: the public API knows a module's parts. IsPartEnabled says "
                    .. "whether one is working, GetModuleInfo lists a module's parts and says which "
                    .. "part each option belongs to, and the PART_TOGGLED callback tells when one "
                    .. "starts or stops.",
                { L.ENCHANTING_TITLE, "Quick Disenchant, a new part, off by default, disenchants "
                    .. "the item in your bags under the mouse with one key, set in Key Bindings under "
                    .. "Forever++." },
                { L.MACROS_TITLE, "Smart Buff's Recast In Combat, off by default, lets a press in "
                    .. "combat recast a buff that ran out mid-fight: Battle Shout, Lightning Shield, "
                    .. "or Inner Fire. A press in combat recasts it even while it's still up." },
                { L.ITEMMARKS_TITLE, "Upgrade Arrows' Hit Cap, off by default, counts an item's hit "
                    .. "only up to your hit cap against raid bosses, on top of the rest of what you "
                    .. "wear." },
                { L.QUICKPOST_TITLE, "A commodity's row has a quantity box, so you can post only "
                    .. "some of a stack. It starts at all of them, as before." },
                { L.CHANGELOG_SETTINGS, "Every tool page (Stat Weights, Gathering Map, Controller "
                    .. "Mode, Console Variables, CPU Profiler, and Debug) is on a new Tools tab after "
                    .. "the groups, two clicks from opening Settings, each filling the window. Stat "
                    .. "Weights, Gathering Map, and Controller Mode have their checkbox there too, and "
                    .. "say so with a button that turns them on while they're off; Console Variables, "
                    .. "CPU Profiler, and Debug are listed while they're on. The search finds them by name, and "
                    .. "new commands open the rest: /fpp nodes, /fpp controller, and, with Debug on, "
                    .. "/fpp debug." },
                { L.CHANGELOG_SETTINGS, "A part's preview sits in that part's section, above its "
                    .. "options, and the preview at the top of a page is only one that belongs to the "
                    .. "whole module, so Vendors no longer shows Bulk Buy's popup over the repair and "
                    .. "junk options. Pages with two parts' previews, such as Gear Warnings and Loot, "
                    .. "show both. Delete Junk for Loot shows its button on a sample loot window, and "
                    .. "Waypoints' sample follows Show As. A preview that only some of a module's "
                    .. "parts change sits under the first of them, such as Quest Details' quest "
                    .. "giver list under Quest Levels, and Fishing Mode's button and Smart Buff's "
                    .. "Reminder Button sit under their own parts. Item Tooltips' sample starts on a "
                    .. "green weapon, so its disenchant value shows, and shows Item Count's lines, "
                    .. "another character's too, with made-up counts when you have none of the "
                    .. "item. Upgrade Arrows' sample shows a downgrade while Show Downgrades is on. "
                    .. "Thanks to xh43k for the ideas." },
                { L.ITEMMARKS_TITLE, "Upgrade Arrows' Tank Damage leans a Protection Warrior's, "
                    .. "Protection Paladin's, or Bear Druid's stat weights toward damage or survival: "
                    .. "from 50% to 200%, it scales attack power, hit, crit, expertise, and weapon "
                    .. "damage, and leaves Stamina, armor, Defense, dodge, parry, and block as they "
                    .. "are. At 100%, the default, the weights are as before. It's greyed out on a "
                    .. "character that isn't a tank, and while Forever Leveling BiS's weights are in "
                    .. "use. Thanks to xh43k for the idea." },
                { L.TOOLTIPS_TITLE, "Quest Lines can Hide Group Members' Progress: your own "
                    .. "objectives stay, and your group members' names and progress are left out. "
                    .. "Thanks to xh43k for the idea." },
                { L.TOOLTIPS_TITLE, "Remember Inspected Players, off by default, keeps showing a "
                    .. "player's item level and specialization once they're too far away to inspect, "
                    .. "with how long ago they were read in gray, as \"(12m ago)\", until a new inspect "
                    .. "replaces them. Inspect From Farther, off by default, asks the server for them "
                    .. "even when the game says the player is out of inspect range, and gives up on a "
                    .. "player it doesn't answer for, for a minute." },
                { L.TOOLTIPS_TITLE, "Anchor to Cursor has Side of Cursor, which puts tooltips above, "
                    .. "below, to the left or right of the mouse, or at a corner of it, and Horizontal "
                    .. "Offset and Vertical Offset, which move them further from it, so a tooltip "
                    .. "doesn't cover what you point at. They start above the mouse with no offset, "
                    .. "where tooltips show now. Thanks to the CurseForge tester who asked for it." },
                { L.TOOLTIPS_TITLE, "Anchor to Cursor has Usual Spot in Combat and Usual Spot in "
                    .. "Instances, both off by default, which show tooltips in their usual spot in "
                    .. "the corner while you're in combat, or in dungeons, raids, and battlegrounds. "
                    .. "A tooltip already at the mouse moves the next time it shows. Thanks to the "
                    .. "CurseForge tester who asked for it." },
                { L.LOOTLOG_TITLE, "Attach to Chat Window, off by default, sits the log on top of the "
                    .. "main chat window's tabs, as wide as the window, or at its right, so it moves "
                    .. "and resizes with the chat window. Set it back to Off and the log goes back to "
                    .. "the place you gave it in Edit Mode. Thanks to the CurseForge tester who asked "
                    .. "for it." },
                { L.TEXTSTYLE_TITLE, "Chat Messages Style sets how every module writes in chat at "
                    .. "once: Forever++ Style, with Forever++ in front, or Game Style, as the game's own "
                    .. "system messages. Each module's Chat Messages has a new choice, Global, that "
                    .. "follows it, and is set to Global unless you picked a style for that module "
                    .. "yourself, which it keeps. Off stays each module's own. Global is Forever++ Style "
                    .. "until you turn Text Style on and pick Game Style, so nothing changes until you "
                    .. "do. Thanks to the CurseForge tester who asked for it." },
            } },
            { L.CHANGELOG_CHANGED, {
                "Forever's new raids, Hyjal Summit and The Barrow Deeps, are in Forever++'s list of "
                    .. "dungeons and raids, as level 60 raids.",
                "A box that shows text for you to copy, such as a chat line, a profile to share, or "
                    .. "debug info, closes by itself once you press Ctrl+C. Thanks to xh43k for the idea.",
                { L.SMARTMACROS_TITLE, "Smart Buff leaves out a buff that costs rage, such as Battle "
                    .. "Shout, out of combat, where you have no rage to cast it. When it's missing as a "
                    .. "fight begins, the macro casts it in combat, and the Reminder Button shows it "
                    .. "there, dimmed until you have the rage for it. Thanks to "
                    .. "the tester who asked." },
                { L.SMARTMACROS_TITLE, "In combat, Smart Buff's macro now always casts a buff that "
                    .. "costs rage, such as Battle Shout, even when it was up as the fight began. The "
                    .. "Reminder Button hides completely while the buff is on you, right after you cast "
                    .. "it in combat too, and comes back only once it's gone: when it runs out in a long "
                    .. "fight, or as soon as you cancel it. While it shows, it's dimmed until you have "
                    .. "the rage for it. Food, the sleeping bag, and elixirs never show on the button in "
                    .. "combat. Thanks to the tester who reported it." },
                { L.CHANGELOG_SETTINGS, "Item Tooltips' Compare Crafted Gear is a checkbox, with a "
                    .. "Recipes dropdown under it for gear you can wear or only your professions' "
                    .. "recipes, in place of one dropdown with Off among its choices. Your choice "
                    .. "carries over." },
                { L.UPGRADEARROWS_TITLE, "Damage of one school (Arcane, Fire, Frost, Holy, Nature, or "
                    .. "Shadow Damage) and Spell Piercing on gear now count toward an item's score. "
                    .. "They counted for nothing before, so a Fire Mage's \"+23 Fire Damage\" robe "
                    .. "looked worse than it is. Each tree weighs a school by how much of its damage "
                    .. "that school does, and the stat weights page has a slider for each. Weights you "
                    .. "set yourself stay as they are. Thanks to the CurseForge commenter who asked." },
                { L.CHANGELOG_SETTINGS, "Every module's Chat Messages is now a choice of three: Off, "
                    .. "Forever++ Style (the line with Forever++ in front, as before, and still the "
                    .. "default), or Game Style, which shows the line as the game shows its own system "
                    .. "messages: in their yellow, or the color you gave them in the chat settings, with "
                    .. "no name in front. Chat Messages you turned off stay off. Thanks to xh43k for the "
                    .. "idea." },
                { L.SMARTMACROS_TITLE, "Smart Buff's Dismiss For has one more step past 30 minutes, "
                    .. "Until Reload, which hides a buff you right click on the Reminder Button for the "
                    .. "rest of the session. Thanks to xh43k for the idea." },
                { L.TOOLTIPS_TITLE, "Item Level and Specialization come sooner when you point at one "
                    .. "player after another: the player under the mouse is asked for right away, "
                    .. "instead of after the last player's answer." },
                { L.VENDORS_TITLE, "Auto Sell Junk no longer says in chat what your junk sold for, "
                    .. "since the game already says \"You gained:\" as you leave the merchant. It still "
                    .. "says when junk was left unsold because the buyback list was full. Thanks to "
                    .. "xh43k for pointing it out." },
                { L.WAYPOINTS_TITLE, "Dismiss For has the same last step, Until Reload: a right "
                    .. "click on the arrow hides it and the marker for the rest of the session, or "
                    .. "until you set a new map pin." },
                { L.CHANGELOG_SETTINGS, "Forever++ has a window of its own. /fpp and the Minimap Button "
                    .. "open the Settings page in it, bigger than the game's options give it, and it "
                    .. "opens in combat. Drag its bottom right corner to resize it. Profiles, "
                    .. "Changelog, and About are tabs at the right of its tab row. The same page is "
                    .. "still under Game Menu > Options > AddOns." },
                { L.CHANGELOG_SETTINGS, "The Settings page is new. A tab per group (Interface, Units, "
                    .. "Items, Map, Quests, Chat, Character, System, Developer) takes the place of the "
                    .. "long list of categories, and each tab lists its modules, with the picked "
                    .. "module's parts under it. A module's page has each part under a checkbox of its "
                    .. "own, and a Defaults button for that module alone. "
                    .. "The search box finds modules, parts, and options in every group and lists them under their module, best match "
                    .. "first, each result can be changed right in the list, and All, On, Off, "
                    .. "Changed, New, and a group's name narrow it.Console Variables, Controller Mode, CPU Profiler, Debug, Gathering Map, "
                    .. "and Upgrade Arrows' stat weights open from a button on their module, not from "
                    .. "the sidebar." },
                { L.VENDORS_TITLE, "Auto Repair, Auto Sell Junk, Bulk Buy, and Wide Vendor Window are "
                    .. "one module, Vendors, each a part of it with its own checkbox. What you had on "
                    .. "and how you had it set carries over." },
                { L.MOUNTS_TITLE, "Auto Dismount and Mount Speed Gear are one module, Mounts, each a "
                    .. "part of it with its own checkbox." },
                { L.MINIMAP_TITLE, "Square Minimap and Hide Minimap Buttons are one module, Minimap, "
                    .. "each a part of it with its own checkbox." },
                { L.QUESTGIVERS_TITLE, "Auto Quest and Auto Gossip are one module, Quest Givers, each "
                    .. "a part of it with its own checkbox." },
                { L.TRAINERS_TITLE, "Train All is a part of the new Trainers module, beside Trainer "
                    .. "Spells." },
                { L.ENCHANTING_TITLE, "Auto Confirm is a part of the new Enchanting module, beside "
                    .. "Quick Disenchant." },
                { L.GATHERING_TITLE, "Keep Tracking On and Gathering Skill Tooltips are one module, "
                    .. "Gathering, each a part of it with its own checkbox." },
                { L.GEARWARNINGS_TITLE, "Durability Warning is a part of the new Gear Warnings "
                    .. "module, beside Low Ammo Warning." },
                { L.WORLDMAP_TITLE, "Hide Filter Reset is a part of World Map, with its own checkbox." },
                { L.CHATTOOLS_TITLE, "Chat Copy, Chat History, and Chat Arrow Keys are one module, "
                    .. "Chat Tools, each a part of it with its own checkbox." },
                { L.XPREPBARS_TITLE, "XP Bar Text and Reputation Bar Text are one module, XP and "
                    .. "Reputation Bars, each a part of it with its own checkbox and its own options." },
                { L.CATEGORY_ACTIONBARS, "Spell Ranks, Action Bar Colors, Keybind Text, and Cooldown "
                    .. "Numbers are one module, Action Bars, each a part of it with its own checkbox "
                    .. "and its own options." },
                { L.EDITMODE_TITLE, "Dim Edit Mode Boxes, Shared Edit Mode Layout, and Movable "
                    .. "Framerate are one module, Edit Mode, each a part of it with its own checkbox." },
                { L.WINDOWS_TITLE, "Movable Windows, AddOns List, Local Time in Calendar, and Macro "
                    .. "Icon Search are one module, Windows, each a part of it with its own checkbox "
                    .. "and its own options." },
                { L.SMALLHELPERS_TITLE, "Auto Stow, Auto Release, Skip Cinematics, Auto Summon "
                    .. "Companion, and Follow Sound Device are one module, Small Helpers, each a part "
                    .. "of it with its own checkbox and its own options." },
                { L.LOOT_TITLE, "Fast Loot, Loot Log, and Loot Rolls are one module, Loot, each a part "
                    .. "of it with its own checkbox and its own options." },
                { L.BAGS_TITLE, "Bag Slot Counter, Auto Open Containers, Easy Delete, Delete Junk for "
                    .. "Loot, Auto Weapon Buff, and Comprehend Scrolls are one module, Bags, each a "
                    .. "part of it with its own checkbox and its own options." },
                { L.QUESTDETAILS_TITLE, "Forever Quest Icons, Quest Levels, Gray Quest Icons, Best Quest "
                    .. "Reward, Quest Reputation, and Quest Item Sparkles are one module, Quest "
                    .. "Details, each a part of it with its own checkbox and its own options." },
                { L.CHATTEXT_TITLE, "Chat Levels, Short Channel Names, Chat Link Tooltips, Quest Links, "
                    .. "and Chat Filters are one module, Chat Text, each a part of it with its own "
                    .. "checkbox and its own options." },
                { L.UNITFRAMES_TITLE, "Class Colors, Druid Mana Bar, Portrait Dragons, and Party Frame "
                    .. "Text are one module, Unit Frames, each a part of it with its own checkbox and "
                    .. "its own options." },
                { L.AUCTIONHOUSE_TITLE, "Item Tooltips' Auction Prices, Auction Totals, Quick Post, Recipe "
                    .. "Shopping, and Waylaid Crates' Bundle Costs and Auction House Category are one "
                    .. "module, Auction House, each a part of it with its own checkbox and its own "
                    .. "options (Bundle Costs' and Auction House Category's Position among them). "
                    .. "Auction Prices' line still counts and sits as Item Tooltips' "
                    .. "Price For and Alignment say." },
                { L.CHATWINDOW_TITLE, "Chat Font, Chat Border, Keep Chat Visible, Resizable Chat Tabs "
                    .. "(now Resizable Tabs), Hide Chat Tabs (now Hide Tabs), Movable Combat Log Tab and "
                    .. "Hide Combat Log Tab (now one Combat Log Tab part, with its Tab: Movable or "
                    .. "Hidden), Chat Buttons on Every Tab, Hide Chat Buttons, Social Button, Edit Box on "
                    .. "Top, and Undimmed Edit Box are one module, Chat Window, each a part of it with "
                    .. "its own checkbox or dropdown and its own options." },
                { L.HIDEANDFADE_TITLE, "Hide Bag and Menu Bars, Hide Stance Bar, Hide Unit Frames, "
                    .. "Hide Damage Meter, Hide Zone Text, Hide Error Messages, and Hide Beta Feedback "
                    .. "are one module, Hide and Fade, each a part of it with its own checkbox and "
                    .. "its own options." },
                { L.ITEMMARKS_TITLE, "Already Known, Unusable Items Tint, Appearance Icons, Upgrade "
                    .. "Arrows, Disenchant Icons, and Item Levels are one module, Item Marks, each a "
                    .. "part of it with its own checkbox and its own options. Upgrade Arrows' page of "
                    .. "stat weights shows while Item Marks is on." },
                { L.NAMEPLATES_TITLE, "Player Nameplates, NPC Nameplates, Quest Nameplates, Nameplate "
                    .. "Colors, Nameplate Combo Points, and Dungeon Nameplates are one module, "
                    .. "Nameplates, each a part of it with its own checkbox and its own options." },
                { L.INVITES_TITLE, "Auto Accept Invites (now Party Invites), Whisper Invite, and Auto "
                    .. "Decline are one module, Invites, each a part of it with its own checkbox and "
                    .. "its own Chat Messages. Auto Decline's Party Invites is now Party Invites' "
                    .. "Decline Other Invites, so Party Invites can be on only to decline." },
                { L.WAYPOINTS_TITLE, "Follow Selected Quest works for Classic quests too. With the "
                    .. "QuestieDB addon, the arrow points at who takes a finished quest back, or else "
                    .. "at the nearest place in your zone where the quest's creatures, objects, or "
                    .. "item drops are, leaving out objectives you've finished. Before, it pointed "
                    .. "only at the few quests of Forever's own the game has map data for." },
                { L.COMPASSBAR_TITLE, "The selected quest shows for Classic quests too, where the "
                    .. "QuestieDB addon says it is, and All on Map adds your other quests nearby the "
                    .. "same way." },
                { L.NAMEPLATECOMBO_TITLE, "Shows in Settings on every class, with a note on a "
                    .. "character that has no combo points. It was left out of Settings for any "
                    .. "class but Rogues and Druids." },
                { L.UNITFRAMES_TITLE, "Druid Mana Bar shows in Settings on every class, with a "
                    .. "note on a character that doesn't change form. It was left out of Settings "
                    .. "for any class but Druids." },
                { L.CHANGELOG_SETTINGS, "An option only some classes have shows greyed out on the "
                    .. "others, its tooltip saying your class doesn't have it, where before it was "
                    .. "left off the page: Bags' Pick Locks, and Smart Buff's Tank Buffs, Summon "
                    .. "Your Pet, and Recast In Combat." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.NAMEPLATES_TITLE, "Quest Nameplates' icon on the left of the bar sits past a "
                    .. "creature's buffs, where a buff's icon covered it. Thanks to xh43k for the "
                    .. "report." },
                { L.ITEMMARKS_TITLE, "Opening your bags no longer stutters. The marks were drawn "
                    .. "over every slot once for each bag as the bags opened, and Appearance Icons "
                    .. "and Already Known read the tooltip of every piece of gear and every recipe "
                    .. "you don't know again each time. Now each bag window is marked once a frame, and an answer "
                    .. "is kept until you wear something, collect an appearance, or learn something. "
                    .. "Thanks to the tester who reported it." },
                { L.AUCTIONHOUSE_TITLE, "Recipe Shopping's buy box stays above a long list, where "
                    .. "the rows under it took the click on Buy Now. Thanks to sam-sly for the "
                    .. "report." },
                { L.WHISPERWINDOW_TITLE, "[Show Message] on a whisper the game held back as "
                    .. "potentially inappropriate shows the message in the window, where the "
                    .. "click did nothing. Thanks to sam-sly for the report." },
                { L.HIDEANDFADE_TITLE, "Hide Unit Frames' Show When Hurt shows the player frame "
                    .. "while you're hurt out of combat, such as while eating, where the game kept "
                    .. "your health from addons and the frame stayed hidden. Thanks to Elboufda for "
                    .. "the report." },
                { L.UPGRADEARROWS_TITLE, "Auto (by talents) follows a change between your primary "
                    .. "and secondary specialization, where it could stay on the old one's tree until "
                    .. "you picked Auto again. The weights page follows too while it's open. Thanks "
                    .. "to xh43k for the report." },
                "In a battleground, \"players have joined the battle\" could print every frame with "
                    .. "a Lua error, after Chat Filters hid a channel notice or the \"Interface action "
                    .. "failed because of an AddOn\" line was taken out of chat. Lines are now emptied "
                    .. "in place instead of removed, which leaves the chat window untainted. Thanks to "
                    .. "boktai1000.",
                { L.XPBARTEXT_TITLE, "Solid Bar keeps the divider lines off after a first login, "
                    .. "when they could come back until a reload. The same for Reputation Bar Text." },
                { L.QUESTTRACKER_TITLE, "Font, Outline, and Smooth Text hold at every Edit Mode Text "
                    .. "Size. An odd size, or 19 and 20 for the header, could leave the tracker in the "
                    .. "game's own font after a layout was applied." },
                { L.CHATWINDOW_TITLE, "Hide Chat Buttons hides a button another module adds after it "
                    .. "at login, such as Whisper Window's, at once, and no longer shows one folded "
                    .. "into the chat menu. Chat Toggle hides such a button too." },
                "Click Cast Exceptions, Hide Bag and Menu Bars, and Layout Visibility each set their "
                    .. "frames again once the world has loaded, and Click Cast Exceptions whenever the "
                    .. "party frames show, so a first login can't leave them as the game set them.",
                { L.WORLDMAP_TITLE, "Points of Interest shows Light's Hope Chapel's flight masters "
                    .. "and Eastern Plaguelands' spirit healers where they are. Forever's map of the "
                    .. "zone is bigger than Classic's, and they sat too far to the south-east." },
                { L.QUESTITEMBUTTON_TITLE, "A quest item in your bags that can't be used, such as "
                    .. "Ancient Moonstone Seal, no longer shows on the button. Thanks to xh43k for "
                    .. "the report." },
                "Right-clicking a potion or other usable item in your bags works when Auto Weapon "
                    .. "Buff, Quick Disenchant, Comprehend Scrolls, or Auto Open Containers' lock "
                    .. "picking has that item marked for its own right-click. The game could refuse "
                    .. "the use with an error.",
                "A box with the Player Frame border style (Smart Buff's Reminder Button by default, "
                    .. "and any box you set to it) has a black background, as the player frame's bars "
                    .. "do, so at Background Opacity 100% it matches the player frame. It was the "
                    .. "tooltip's dark blue. The Tooltip style keeps the tooltip's color.",
                { L.UNUSABLEITEMSTINT_TITLE, "Items in your bank are tinted the first time you open "
                    .. "it. An item the game hadn't loaded yet was taken as usable until a reload. "
                    .. "Thanks to xh43k for the report." },
                { L.UNUSABLEITEMSTINT_TITLE, "A recipe you don't have the profession skill for yet "
                    .. "is tinted red wherever its tooltip puts the requirement. Some cooking recipes "
                    .. "at a vendor were left untinted. Thanks to xh43k for the report." },
                { L.LOOTROLLS_TITLE, "The roll counts at the corners of the Need, Greed, and Pass "
                    .. "buttons are drawn over the buttons. They were drawn under them, so the "
                    .. "buttons covered them." },
                { L.MOUNTGEAR_TITLE, "Your own trinket, gloves, or boots go back on more reliably when "
                    .. "you get off: a swap the game turned down right after dismounting is tried "
                    .. "again, and getting off just as the mount gear was going on no longer leaves "
                    .. "it on." },
                { L.MOUNTGEAR_TITLE, "A trinket that never binds, such as Goblin Jumper Cables, goes "
                    .. "back on when you get off. It was left in your bags with a message that it "
                    .. "couldn't be found. Thanks to sam-sly for the report." },
                { L.ITEMTOOLTIPS_TITLE, "Sell Price no longer adds a second sell price line when "
                    .. "another addon has already drawn its own in place of the game's." },
                { L.QUESTITEMBUTTON_TITLE, "The button shows range and use as an action button does: "
                    .. "its key goes red while your target is out of the item's range, and the icon "
                    .. "goes gray when you can't use the item or blue without the mana. With Action "
                    .. "Bar Colors on, the whole icon takes that module's tints too." },
                { L.QUESTITEMBUTTON_TITLE, "An item in your bags is no longer offered once its quest "
                    .. "is ready to hand in. Skip Finished Quests, on by default, turns that off for "
                    .. "a quest that needs its item at the hand-in." },
                { L.QUESTNAMEPLATES_TITLE, "The count beside the quest icon follows its Outline and "
                    .. "Smooth Text options, and Text Style's font, as soon as you change them. It "
                    .. "kept the look it had until a reload." },
                { L.QUESTNAMEPLATES_TITLE, "The count is outlined like the name on the same "
                    .. "nameplate while its Outline follows a Text Style left at Default. It had no "
                    .. "outline, the one text on the plate without one." },
                { L.COMBATALERT_TITLE, "The box around the alert in Edit Mode fits its text, at any "
                    .. "scale and in any language. It was far wider than the text. Thanks to xh43k "
                    .. "for the report." },
                { L.MINIMAPBUTTON_TITLE, "The button no longer shows on ForeverFarmHUD's or FarmHud's "
                    .. "map in the middle of the screen, and comes back on the minimap's edge when the "
                    .. "HUD is turned off." },
                { L.SQUAREMINIMAP_TITLE, "Leaves the minimap to ForeverFarmHUD or FarmHud while their "
                    .. "HUD is on: no border around the HUD, and the map isn't pulled out of it. The "
                    .. "square map comes back when the HUD is turned off." },
                { L.SQUAREMINIMAP_TITLE, "With Edit Mode's Header Underneath, the map sits where the "
                    .. "round frame's top edge was, and the zone name, tracking, and calendar come up "
                    .. "under it. There was a gap above the map, between it and the edge of the "
                    .. "screen." },
                { L.FASTLOOT_TITLE, "When the game refuses to let an addon take some loot, or a try "
                    .. "takes nothing, Fast Loot leaves that loot to the game's own auto loot instead "
                    .. "of trying again and again. It could raise the same blocked action error many "
                    .. "times in a few seconds." },
                { L.AUTOOPEN_TITLE, "A container the game refuses to let an addon open is left for "
                    .. "you to open, and no longer counted in the Opened message." },
                { L.ERRORCATCHER_TITLE, "A blocked action blamed on Forever++ lists what Forever++ had "
                    .. "just called, such as Fast Loot taking loot, since the game gives no stack for "
                    .. "it." },
                { L.NAMEPLATES_TITLE, "Player Nameplates and NPC Nameplates no longer turn "
                    .. "Blizzard's friendly player and NPC nameplates back on at every login and "
                    .. "reload: hide them with the game's keys and they stay hidden. While they're "
                    .. "hidden, the part's options offer a Turn On button." },
                { L.MOVABLEWINDOWS_TITLE, "The loot window is left at the mouse while the game's "
                    .. "Loot Under Mouse setting is on: it no longer moves to a saved spot, and a drag "
                    .. "isn't saved." },
                { L.ITEMMARKS_TITLE, "Upgrade Arrows compares a tank's one-handed weapons with the "
                    .. "main hand only, never the shield, and doesn't suggest a two-hander over weapon "
                    .. "and shield. Fury Warriors and Rogues aren't offered a shield for their off-hand "
                    .. "weapon." },
                { L.QUESTITEMBUTTON_TITLE, "Only Near Its Quest leaves out a far quest's item on "
                    .. "the Deeprun Tram too, where the game gives no place to measure from. A "
                    .. "Wetlands quest's item showed there. Thanks to xh43k for the report." },
                "Alert sounds play at full volume, in Error Catcher, Durability Warning, Flight "
                    .. "Timer, Combat Alert, and every other Sound choice. Some, such as Error Buzz, "
                    .. "played at half. Thanks to xh43k for the report.",
                { L.CHATTOOLS_TITLE, "Chat Copy copies the chat tab you're looking at. After you "
                    .. "clicked a whisper tab and closed it, the window kept reading that closed tab "
                    .. "and could open empty. Thanks to Bisonsky65995 for the report." },
                { L.MINIMAPBUTTON_TITLE, "The button sits on the minimap's edge in line with "
                    .. "other addons' buttons, the same distance out, and on a square minimap where "
                    .. "theirs go. It sat a little further out. Its icon shows whole while you hold "
                    .. "the button down, as theirs do." },
                { L.CURRENCYBAR_TITLE, "Vertical stacks your gold's coins in a column too, lined "
                    .. "up at the right, so it changes the box when it shows only your gold. It did "
                    .. "nothing until a currency showed beside the gold." },
                "Forever++'s frames in Edit Mode snap as the game's own do: edge to edge and "
                    .. "corner to corner with the frame beside them, the game's frames too (such as "
                    .. "the chat window and the action bars), to the screen's edges and middle, and to "
                    .. "the grid while it shows. Red lines show where a frame will go while you drag "
                    .. "it, and it snaps when you let go, only while Edit Mode's Enable Snap is "
                    .. "checked. They snapped only to each other and to the screen before. The game's "
                    .. "frames still don't snap to ours.",
            } },
        },
    },
    {
        version = "1.10.0", date = "2026-11-29",
        sections = {
            { L.CHANGELOG_ADDED, {
                "Russian, Simplified Chinese, Traditional Chinese, German, and Korean translations, "
                    .. "each shown on a game client in that language. They're machine translations, "
                    .. "with the game's own words taken from the game; anything one doesn't cover "
                    .. "shows in English. A Language dropdown on the About page picks another one, "
                    .. "or English, whatever the client's language is. Thanks to justggman, a native "
                    .. "speaker, who proofread part of the Russian one.",
                { L.NAMEPLATECOLORS_TITLE, "A new module, off by default, that colors an enemy NPC's "
                    .. "nameplate health bar by what it is: a boss, a rare, an elite, or a caster, "
                    .. "each in a color you pick. The game's gray for a tapped mob and its threat "
                    .. "colors come first." },
                { L.NAMEPLATECOMBO_TITLE, "A new module for Rogues and Druids, on by default, that "
                    .. "shows your combo points on your target's nameplate, above its name or below "
                    .. "its health bar, in the game's own combo point art: a red point in a dark "
                    .. "socket, the Rogue bar's points, or a plain light. Nothing shows with no "
                    .. "points." },
                { L.BAGSLOTCOUNTER_TITLE, "Bag Button on Screen (on by default) shows a backpack "
                    .. "button with your free bag slots while the controller interface is on, "
                    .. "since it hides the bag buttons. Move it in Edit Mode, and point at it for "
                    .. "each bag's free slots." },
                { L.TOOLTIPS_TITLE, "Five small tidy options. Icon by Name shows an item's or spell's "
                    .. "icon before its name, and Class and Side on One Row puts a player's class "
                    .. "and Alliance or Horde on one row; both are on by default. Objective Counts at "
                    .. "the Right, off by default, writes \"Tough Wolf Meat\" and \"6 / 8\" in place "
                    .. "of \"6/8 Tough Wolf Meat\". Level Line can leave \"(Player)\" off a player's "
                    .. "level line, or also put their class in it, \"Level 52 Gnome Mage\", in place "
                    .. "of the line with the class alone. Side Icon by Name shows a player's Alliance "
                    .. "or Horde emblem after their name, the one by your portrait while PvP is on, "
                    .. "in place of the line that names their side. Both are off by default." },
                { L.TOOLTIPS_TITLE, "Three new options: Specialization and Health Text on by "
                    .. "default, Item Level off. Item Level and "
                    .. "Specialization add a player's average item level and the talent tree they've "
                    .. "spent the most points in, with the points in each tree; another player's are "
                    .. "asked for when you point at them, out of combat and close by. Color by Gear "
                    .. "Quality (on by default) colors the item level like an item of the quality "
                    .. "most of their gear is. Health Text "
                    .. "writes a unit's health on the tooltip's health bar, as a percentage, a "
                    .. "number, or both, and leaves it off a dead unit or a ghost. On a narrow "
                    .. "tooltip the text is written shorter so it fits on the bar, or with If the "
                    .. "Text Doesn't Fit set to Widen Tooltip, the tooltip widens." },
                { L.TOOLTIPS_TITLE, "Four options for smaller tooltips, each leaving the lines as "
                    .. "they were by default. Hide Class Line leaves a player's class line out. "
                    .. "Specialization Text shows the tree's name alone, its "
                    .. "icon with the points, or the points alone, in place of the name with the "
                    .. "points. Short Labels writes \"Spec:\" and \"iLvl:\" for Specialization and "
                    .. "Item Level. Alignment set to After the Label puts the value of the target, "
                    .. "item level, and specialization lines right after the label instead of at "
                    .. "the tooltip's right edge." },
                { L.ITEMTOOLTIPS_TITLE, "Pair Short Lines (on by default) puts two short lines that "
                    .. "follow each other on one row: how an item binds with \"Unique\", and a "
                    .. "shield's armor with its block. Scan Age has a new choice, Beside the Price, "
                    .. "which shows \"2h ago\" on the Auction line instead of a line of its own. "
                    .. "Quests (on by default, with the QuestieDB addon) names the quests an item is "
                    .. "for, those in your quest log first and those you've done in gray, so old "
                    .. "quest items you can throw away stand out. Lines sets how many are named, and "
                    .. "each kind of quest (in your log, not done yet, done) has its own checkbox; "
                    .. "not done yet is off by default." },
                { L.CHATFILTERS_TITLE, "A new module, off by default, that keeps the game's own "
                    .. "chat noise out of your chat windows, each kind with its own checkbox: "
                    .. "spells and abilities you or your pet learned or unlearned, who won the duels "
                    .. "nearby, channel notices such as General and Trade as you change zones, and "
                    .. "other players getting drunk, all on, and friends coming online or going "
                    .. "offline, and you going away or busy, off. Lines are found in your game's "
                    .. "language. Forever++ Messages, off by default, quiets everything Forever++'s "
                    .. "own modules say in chat at once, and leaves each module's Chat Messages "
                    .. "checkbox as you set it; replies to /fpp commands still show." },
                { L.CHATFONT_TITLE, "Text Size, off by default, sets the text of every chat "
                    .. "window to one size at once, whisper windows and ones opened later too, from "
                    .. "8 (smaller than the game's own 12) up to 27. The game keeps the size, so "
                    .. "turning it off leaves each window as it is. Chat Font now shows on Korean, "
                    .. "Chinese, and Russian clients too, for Text Size; its font options stay greyed "
                    .. "out there." },
                "Outline and Smooth Text options in Chat Font (for the chat windows, and with Chat "
                    .. "Input the text you type), Quest Tracker, Item Levels, Character Window (for "
                    .. "the item levels), and Compass Bar. Outline has the same choices everywhere: "
                    .. "Default, None, Thin, and Thick, and Quest Nameplates' Outline uses the same "
                    .. "names. Smooth Text draws the text with the game's Slug text renderer, as "
                    .. "Blizzard's nameplates are, for smoother edges. Each keeps today's look by "
                    .. "default.",
                { L.UNDIMMEDEDITBOX_TITLE, "A new module, off by default, that keeps the box you "
                    .. "type chat in at full strength while you aren't typing. It needs the game's "
                    .. "Chat Style set to IM Style, which is what keeps the box on screen." },
                { L.CHATLEVELS_TITLE, "Look Up Level (on) in the menu a right click on a name in "
                    .. "chat opens sends a /who for that player, and their level shows on their "
                    .. "lines once the answer comes. A /who you send yourself, or a Shift+click on a "
                    .. "name, teaches Forever++ the level too, and lines already in chat get it." },
                { L.CHATLINKTOOLTIPS_TITLE, "A new module, on by default, that shows the tooltip of "
                    .. "an item, spell, quest, or other link in chat while the mouse is over it, "
                    .. "without clicking it. Position puts it at the cursor (the default) or in the "
                    .. "tooltip's usual spot." },
                { L.CHATBUTTONSEVERYTAB_TITLE, "A new module, on by default, that keeps the buttons "
                    .. "beside the chat window whichever chat tab is in front: the game's chat "
                    .. "menu and channels buttons, and the ones Forever++ adds. The game only "
                    .. "shows them on the first tab." },
                { L.DISENCHANTICONS_TITLE, "A new module, off by default, that marks the items you can "
                    .. "disenchant with the Disenchant icon, in your bags, the bank, the auction house, and loot. By "
                    .. "default only on a character with Enchanting, and Skip Items Worth More Sold "
                    .. "leaves out what a vendor pays more for." },
                { L.COMMANDS_TITLE, "/kb opens Quick Keybind Mode, out of combat, and /pull 10 "
                    .. "starts the game's pull countdown, the one /countdown starts (10 seconds with "
                    .. "no number, /pull 0 stops it). Both are on by default and left to another addon "
                    .. "that already has them, such as a boss mod's /pull." },
                { L.QUESTPINS_TITLE, "A ? on the world map where each quest in your log that's "
                    .. "ready is handed in. It has its own checkbox, Show Turn-In Pins (on by "
                    .. "default), its own entry in the map's filter menu, and its own On Continent "
                    .. "Maps choice, so a continent map can show only where to hand quests in." },
                { L.QUESTPINS_TITLE, "Quest Details with Shift (on by default): hold Shift over a "
                    .. "pin to see what each of its quests asks, who it's turned in to, and the "
                    .. "quest it leads to with its level and difficulty color, from QuestieDB. "
                    .. "Under it: Without Holding Shift, a checkbox for each of the three, and how "
                    .. "many quests get details." },
                { L.CHATTABRESIZE_TITLE, "A new module, on by default, that makes the main chat "
                    .. "window taller or shorter as you drag its General tab up or down. Save to Edit "
                    .. "Mode (on by default) saves the new height in your Edit Mode layout, so it "
                    .. "lasts; one of the game's own layouts can't be changed, so there it lasts "
                    .. "until you reload." },
                { L.EDITMODEGLOW_TITLE, "A new module, off by default, that dims the blue and gold "
                    .. "boxes Edit Mode draws over each frame, so their edges are easier to see and line "
                    .. "up. A Show Glow checkbox and a slider under the Edit Mode window hide or dim "
                    .. "them while you edit." },
                { L.HIDEMINIMAPBUTTONS_TITLE, "A new module, off by default, that hides the buttons "
                    .. "addons put around the minimap until the mouse is over it, and fades them in "
                    .. "and out. Blizzard's Buttons does the same for the calendar, tracking, and "
                    .. "addon compartment buttons, and Forever++'s Button for Forever++'s own, which "
                    .. "otherwise stays and shows the others when you point at it." },
                { L.ACTIONBARCOLORS_TITLE, "A new module, off by default, that tints a whole action "
                    .. "button red while your target is out of its range, and blue while you can't pay "
                    .. "its cost, where the game only reddens the key and tints the icon a faint blue. "
                    .. "Out of range comes first, and the pet bar gets the red too." },
                { L.SHORTKEYBINDS_TITLE, "A new module, off by default, that writes the keys on "
                    .. "your action buttons in short, so they fit: SC for Shift-C, MMB for the middle "
                    .. "mouse button, N1 for number pad 1. On the action bars, the pet bar, and the "
                    .. "extra action button." },
                { L.CHARACTERWINDOW_TITLE, "Equipped Item Levels shows each item's level on its icon, "
                    .. "in its quality's color, and Enchant Marks marks each item that can be enchanted: "
                    .. "green when it is, red when it isn't. Both are off by default, and show in "
                    .. "the Inspect window too. Text Size sets how big the levels are." },
                { L.ITEMLEVELS_TITLE, "A new module, off by default, that shows the level of "
                    .. "weapons and armor on their icons, in their quality's color, in your bags, "
                    .. "the bank, at merchants, and in loot, and in the auction house if you turn "
                    .. "it on. Text Size sets how big the levels are. Baganator's and BetterBags' "
                    .. "bags are left to those addons' own item levels unless you turn In a Bag "
                    .. "Addon's Bags Too on." },
                { L.JUNKDELETE_TITLE, "A new module, off by default, that shows a small red button "
                    .. "in the loot window's top left corner while your bags have no room for "
                    .. "something in it. A click "
                    .. "destroys your gray stack worth least to a vendor, named with its value in the "
                    .. "button's tooltip, so there's room for the loot. It asks first unless you turn "
                    .. "Confirm Before Deleting off. Button moves it below the window as a wider "
                    .. "button, where Item on the Button names the stack on it. White Junk Too, off "
                    .. "by default, lets the pick also be a white item the game files as junk, such "
                    .. "as a fishing trophy or a ruined pelt, never gear, trade goods, food, "
                    .. "reagents, or anything bound, usable, or for a quest. Out of combat only." },
                { L.BULKBUY_TITLE, "A new module, on by default. Shift+click an item at a merchant for "
                    .. "a bigger buying popup in place of the game's: type how many, or press Stack for "
                    .. "one stack or Max for the most your money, bag space, and the merchant's stock "
                    .. "allow, and buy more than one stack at a time." },
                { L.PROFESSIONS_TITLE, "Crafting Costs' Sort Recipe List (off by default) sorts the "
                    .. "recipes in each category of the professions window by Estimated Profit or "
                    .. "Total Cost, and shows that number on each row. Without Categories sorts "
                    .. "every recipe in one list instead. Pick both in Settings or at the bottom of "
                    .. "the window's Filter menu." },
                { L.PROFESSIONS_TITLE, "Skill Bar's Show As can show only the bar's numbers, each "
                    .. "in its color, in place of the bar: the skill each color starts at, or how "
                    .. "many skill points are left until each. The bar stays the default." },
                { L.QUESTITEMBUTTON_TITLE, "A new module, off by default, with a key that uses the "
                    .. "item of the quest you're closest to, set in Key Bindings under Forever++, "
                    .. "and a button showing which item that is, which you can move in Edit Mode. "
                    .. "The quest you selected comes first, and with QuestieDB, quest items in your "
                    .. "bags are matched to their quests. Only Near Its Quest, on by default, "
                    .. "leaves out the item of a quest that is further away than the distance you "
                    .. "set, in another zone, or in a dungeon or raid while you're outside it. "
                    .. "Items With No Known Place, under it, can leave out an item nothing gives a "
                    .. "place for, such as one you can use anywhere. Shift right click the button "
                    .. "to hide an item you don't want on it, and Show Hidden Items in its "
                    .. "settings lists them to bring back." },
                { L.MOUNTGEAR_TITLE, "A new module, off by default, that puts on Carrot on a Stick, "
                    .. "gloves enchanted with Riding Skill, and boots with Mithril Spurs from your "
                    .. "bags when you mount up, and your own gear back on when you get off, once "
                    .. "combat ends. Your own gear is remembered through a reload or logout. "
                    .. "Carrot on a Stick takes the place of a trinket you can't use before one "
                    .. "you can, so that one doesn't come back on cooldown." },
                { L.QUICKPOST_TITLE, "A new module, off by default, that lists beside the auction "
                    .. "house the items in your bags that sell there for more than a vendor pays, "
                    .. "after the auction house's cut, each with a Post button that puts it up at "
                    .. "the lowest price seen in the last day. Click or Shift click an item to "
                    .. "search the auction house for it, and right click one to keep it off the "
                    .. "list. It needs Item Tooltips' Show Auction Prices, never undercuts, "
                    .. "and posts nothing without your click. Its Post Price dropdown can make it "
                    .. "check the price first: one click looks up the lowest price now, the next "
                    .. "posts at it. Rescan at the top checks every price on the list." },
                { L.RECIPESHOPPING_TITLE, "A new module, off by default, that lists beside the "
                    .. "auction house the materials the recipes you track in your professions window "
                    .. "still need, less what you have, with the lowest price known. Buy asks the "
                    .. "auction house for the price of what's missing and shows the total; nothing is "
                    .. "bought until you click Buy Now. Click a material to search the auction house "
                    .. "for it, and right click one to keep it off the list. With the QuestieDB addon, "
                    .. "materials a vendor sells have a vendor's bag on their icon, or are left out. "
                    .. "With Quick Post on too, the "
                    .. "two share one panel, a tab each." },
                { L.WORLDMAP_TITLE, "Points of Interest can show Zone Crossings: arrows where a road, "
                    .. "a tunnel, or open ground leads into the next zone, set on the road and "
                    .. "pointing along it; a click shows that zone's map. Off by default; turn it "
                    .. "on under Cities and Travel or in the map's filter menu, with a choice of "
                    .. "arrow style, opacity, and whether to show rough paths. They also mark the "
                    .. "gates of Ironforge and the Undercity and the portal between Darnassus and "
                    .. "Rut'theran Village, and keep clear of dungeon, flight master, and other "
                    .. "icons." },
                { L.WORLDMAP_TITLE, "With the OpenMap addon, Forever++'s icons show across its whole "
                    .. "map: quests, gathering nodes, townsfolk, and points of interest from the zones "
                    .. "beside the one in the middle of the view too, where only that zone's showed. "
                    .. "Icons Across OpenMap's Map (on by default, shown with OpenMap installed) "
                    .. "turns it off." },
                { L.TOWNSFOLK_TITLE, "A new module, off by default, that needs the QuestieDB addon. "
                    .. "It puts innkeepers, mailboxes, bankers, auctioneers, your class trainers, the "
                    .. "trainers of your professions, repairers, and more on the world map, each kind "
                    .. "with its own checkbox, and the same ones in the map's filter menu. On "
                    .. "Continent Maps (off by default) shows them zoomed out too, and with the "
                    .. "OpenMap addon's map they always show there." },
                { L.KEEPAUDIOSYNCED_TITLE, "A new module, on by default, that restarts the game's "
                    .. "sound when your computer's default sound device changes, as when you plug in "
                    .. "headphones, so the game follows it instead of playing on the old one. It works "
                    .. "while the game's Output Device is the system default, and waits out a "
                    .. "cinematic or loading screen." },
                { L.WIDEVENDOR_TITLE, "A new module, off by default, that shows 20 items on each "
                    .. "page of a vendor's window instead of 10, in a window about twice as wide. "
                    .. "It stays its usual size with the controller interface." },
                { L.MACROS_TITLE, "Smart Buff has two new options, both off by default. Buff "
                    .. "Your Group: with no friendly target to buff, the macro buffs you, then each "
                    .. "member of your party or raid in range who is missing a buff from you. Group "
                    .. "Buffs, under it and on with it, casts a buff's group version, such as "
                    .. "Prayer of Fortitude or a Greater Blessing, when at least 3 in range are "
                    .. "missing it (Group Buffs "
                    .. "At sets how many) and you have its reagent. Reminder Button shows a button "
                    .. "with the next buff and who gets it, out of combat, in a box like a "
                    .. "tooltip's that its Background checkbox turns off, with Border and "
                    .. "Background Opacity under it for the box's look; click it to cast, and "
                    .. "move it in Edit Mode. Its icon shows the macro's key, which Show Key turns "
                    .. "off. Right click it to hide the buff it shows for 5 minutes, which "
                    .. "Dismiss For sets; the macro's key still casts that buff. For Druids, Tank "
                    .. "Buffs sets who gets Thorns when the "
                    .. "macro buffs you or your group: those marked Tank or a raid's Main Tank, or "
                    .. "you when nobody is, with Tanks and You, Only You, and Everyone to choose "
                    .. "instead. A friendly target you choose still always gets it." },
                { L.MACROS_TITLE, "Health and Mana, off by default: two macros that use the best "
                    .. "item in your bags for your level. In combat, a Healthstone or mana gem, "
                    .. "then a potion once it's gone or cooling down; out of combat, a Mage's "
                    .. "conjured food or water, then plain food or drink, never food that also gives "
                    .. "a buff. Each macro has its own checkbox, and Healthstones and Mana Gems "
                    .. "First and Conjured Food First can each be turned off. The macros update "
                    .. "when your bags change, once combat ends." },
                { L.PLAYERPORTRAIT_TITLE, "A new module, off by default, that puts the dragon the "
                    .. "target frame shows around an elite or rare enemy around your own portrait, "
                    .. "the elite's gold one unless you pick the rare's or the rare elite's, and draws "
                    .. "the level circle on the player frame smaller, at 80% unless you pick another "
                    .. "size. Target Dragon puts one around a player you target too, and Target "
                    .. "Level Size sizes the level circle on the target frame, for every target or, "
                    .. "with Target Level Size on Players Only, just for players; the target frame "
                    .. "is left as it is until you set them." },
                { L.QUESTNAMEPLATES_TITLE, "Four new options for how the icon and count look. "
                    .. "Quest Icon can show the quest exclamation mark on every quest creature in "
                    .. "place of an icon for the kind of objective, Text Color makes the count white "
                    .. "instead of gold, Outline draws a thin or thick outline around it, and "
                    .. "Distance from Bar sets how far the icon sits from the health bar. Each "
                    .. "keeps today's look by default." },
                { L.PARTYFRAMES_TITLE, "A new module, off by default, for Blizzard's own party "
                    .. "frames, the regular ones with portraits. Bar Text Size sets the size of "
                    .. "the text on their health and mana bars." },
                { L.NPCNAMEPLATES_TITLE, "Name Color has a new choice, Reaction, now the default, "
                    .. "which colors an NPC's name as its tooltip does: orange for one whose "
                    .. "faction is unfriendly to you, yellow for neutral, and green for friendly. "
                    .. "A color you picked stays." },
                { L.QUESTTRACKER_TITLE, "NPC Names Button (off by default) puts a small button on "
                    .. "the Quests header that switches the game's NPC Names setting between Quest "
                    .. "NPCs and All NPCs, so quest NPCs stand out from afar. Interact Key Button "
                    .. "(off by default) puts one beside it that turns the game's Enable Interact "
                    .. "Key on and off, and with it the icons over what you can interact with. "
                    .. "Switch NPC Names and Switch Enable Interact Key in Key Bindings, under "
                    .. "Forever++, work with or without the buttons." },
                { L.MINIMAPBUTTON_TITLE, "The quick toggles have a Game Settings group with Enable "
                    .. "Interact Key, NPC Names: Quest NPCs, and Friendly NPC Nameplates, which work "
                    .. "without their tracker buttons or modules. Customize can take any of them "
                    .. "out." },
                { L.NPCNAMEPLATES_TITLE, "Switch Friendly NPC Nameplates in Key Bindings, under "
                    .. "Forever++, shows and hides the game's friendly NPC nameplates, the one kind "
                    .. "the game's own nameplate keys leave out. It works with the module on or "
                    .. "off, and waits for combat to end. Each switch says so on screen, as the game's own nameplate keys "
                    .. "do." },
                { L.FISHINGKEY_TITLE, "A new module, off by default, that adds a fishing mode you "
                    .. "turn on and off with one key, set in Key Bindings under Forever++, or with "
                    .. "a button you can show and move in Edit Mode. Turning it on puts on a "
                    .. "fishing pole from your bags, and fishing gear such as a fishing hat, and "
                    .. "makes a key you pick in its settings (Space unless you choose a mouse "
                    .. "button) cast Fishing and, while your bobber is out, loot it. Turning it "
                    .. "off gives that key back what you bound it to and puts your own weapons "
                    .. "and gear back on, remembered through a reload or logout. It loots through "
                    .. "the game's Interact Key: if your Enable Interact Key setting is off, it's "
                    .. "turned on only while the mode is on. Louder Bobber, off by default and the "
                    .. "same as Fishing Cast's, turns sound effects up and the music down while the "
                    .. "mode is on. Your own settings come "
                    .. "back when the mode ends. In a fight the key does what you bound it to, "
                    .. "and gear changes wait until combat ends." },
                { L.HIDEDAMAGEMETER_TITLE, "A new module, off by default, that hides the game's "
                    .. "Damage Meter until the mouse is over it, and fades it in and out. Show in "
                    .. "Combat (on by default) keeps it in sight all through a fight." },
                { L.HIDEUNITFRAMES_TITLE, "A new module, off by default, that hides the game's "
                    .. "player and target frames until the mouse is over them, and fades them in and "
                    .. "out, for playing by the personal resource display and nameplates. A hidden "
                    .. "frame can still be clicked. Show in Combat and Show When Hurt (both on by "
                    .. "default) bring them back for a fight, and the player frame while your health "
                    .. "or mana isn't full. Hidden Opacity leaves some of a hidden frame in sight." },
                { L.LOOTROLLS_TITLE, "Roller Names (on by default) lists who in your group has "
                    .. "picked Need, Greed, or Pass when you point at that button, each name in its "
                    .. "class color and an off spec Need marked as the game's loot history marks "
                    .. "it, and keeps the list up to date while you look." },
                { L.QUESTLINKS_TITLE, "Show Quest Levels, off by default, puts a quest's level "
                    .. "before each quest link in chat, like [60+] for an elite quest, as the quest "
                    .. "tracker shows it. Only you see it: the link itself is left as the game made "
                    .. "it, so what you send or link again is the game's own." },
                { L.AUTOACCEPT_TITLE, "A new module, off by default, that joins the party when a "
                    .. "friend or, with Guildmates on, a guildmate invites you, closes the invite "
                    .. "popup, and says in chat whose invite it was. An invite in a fight is "
                    .. "accepted when the fight ends, and one that would take you out of a queue "
                    .. "is left to you. With Auto Decline's Party Invites on too, everyone else's "
                    .. "invites are turned down, so the popup never shows." },
                { L.WHISPERINVITE_TITLE, "A new module, off by default, that invites a player who "
                    .. "whispers you \"inv\" or \"invite\" and nothing else, or a keyword of your "
                    .. "own, while you can invite. Friends and guildmates by default, or friends "
                    .. "only, or anyone. A full party gets no invite unless Convert to Raid When "
                    .. "Full is on. Nothing is whispered back." },
                { L.CONSOLEVARIABLES_TITLE, "Save and Restore, under the groups. Save keeps every "
                    .. "console variable's value for this character, and Restore shows what changed "
                    .. "since (a Since Saved group lists it too) and puts it back after you say yes, "
                    .. "after combat if you're in a fight. Handy for trying an addon and rolling back "
                    .. "whatever it changed. A setting a Forever++ module holds goes back to your "
                    .. "saved value when the module lets it go, and a locked one stays locked at the "
                    .. "value it's put back to." },
                { L.CONSOLEVARIABLES_TITLE, "A Nameplates group beside Graphics, Network, Game, and "
                    .. "the rest, with every nameplate console variable this client has." },
                { L.LOOTLOG_TITLE, "A new module, off by default, that shows what you loot in a few "
                    .. "lines on screen, like a small chat window of loot alone, so you can see what "
                    .. "Fast Loot just took: each item with its icon and count, money with its coins, "
                    .. "and currencies, the same loot again within a few seconds added to its line. "
                    .. "Each line fades out on its own after Show For (10 seconds by default), or "
                    .. "stays until newer ones push it out. Lowest Quality leaves out what's below "
                    .. "it, and Group Loot (off by default) shows your group's items too, after their "
                    .. "names. Move it in Edit Mode, where it has no border or background unless you "
                    .. "give it one, and Hide Loot in Chat (off by default) takes the lines it shows "
                    .. "out of the chat windows. The log lets clicks through to the world behind it, "
                    .. "unless you turn on Tooltips: then pointing at a line shows its item's or "
                    .. "currency's tooltip and holds the line up, and Shift+click links it in chat." },
                { L.WAYPOINTS_TITLE, "Show As can put a marker in the world over the spot itself, "
                    .. "where the game draws its own waypoint marker, in place of the arrow on "
                    .. "screen, with the same distance, time to arrive, and /way note under it. It "
                    .. "follows what the game tracks, sits at the screen's edge with an arrow when "
                    .. "the spot is off screen, goes away when you arrive, and Marker Size sets how "
                    .. "big it is. A new pin you Ctrl+click on the map is tracked for the marker at "
                    .. "once, as /way's is, taking over from a selected quest, though not from your "
                    .. "corpse while you're a ghost. "
                    .. "Where the game gives no spot for what you follow, the arrow "
                    .. "shows instead, and Waypoints' settings say so. Arrow and Marker shows the "
                    .. "two together: the arrow with the distance under it, and the marker over the "
                    .. "spot while it's on what the arrow points to." },
                { L.WAYPOINTS_TITLE, "Right Click to Dismiss (off by default) lets you right "
                    .. "click the arrow to hide it, and the marker with it, for a few minutes, such "
                    .. "as while another addon leads the way. Dismiss For sets how long (5 minutes "
                    .. "by default), and Show Tooltip (on) says so when you point at the arrow. "
                    .. "Your map pin stays, and a new one shows them again at once." },
                { L.QUESTTRACKER_TITLE, "Waypoint Style Button (off by default) puts a button on "
                    .. "the Quests header that hides Waypoints' arrow and marker, for while another "
                    .. "addon such as a leveling guide leads the way, and grays until you click it "
                    .. "again, as the header's other buttons turn their setting off; nothing else "
                    .. "brings them back, and they stay hidden through a reload, on that character. "
                    .. "A right click switches Waypoints between its arrow, its marker in the world, "
                    .. "and the two together, its icon the arrow, the game's waypoint diamond, or "
                    .. "its map pin. Waypoints' Hide or Show Waypoints key in Key Bindings hides and "
                    .. "shows them too, with or without the button, and Waypoints' Hide the Game's "
                    .. "Marker Too (on by default) hides the game's own marker meanwhile." },
                { L.QUESTTRACKER_TITLE, "Each button on the Quests header has a Swap Click and "
                    .. "Right Click option (off by default) under it: the Waypoint Style Button then "
                    .. "switches the style on a click and hides and shows the waypoints on a right "
                    .. "click, and the NPC Names and Interact Key buttons switch on a right click, "
                    .. "doing nothing on a click. Their tooltips say which click does what, and "
                    .. "their keys in Key Bindings work as before." },
                { L.QUESTTRACKER_TITLE, "Only the Button When Collapsed (off by default) shows just "
                    .. "the + button while the tracker is collapsed, without its title and the bar "
                    .. "behind it." },
                { L.AUTOCONFIRM_TITLE, "Equipping an Item That Binds (off by default) says Okay for "
                    .. "you to the warning that equipping an item will bind it to you, so a bind on "
                    .. "equip item goes straight on. The item binds without asking." },
                { L.MEMORYTEST_TITLE, "A new button on the Debug page, and /fpp memtest, that "
                    .. "finds which module makes Forever++'s memory climb by turning each off for a "
                    .. "few seconds in turn." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.AUTOSCREENSHOT_TITLE, "On by default now. If you never turned it on or off, "
                    .. "it's on after this update." },
                { L.CHATHISTORY_TITLE, "The \"Earlier chat\" line between old and new chat is on "
                    .. "by default now." },
                { L.HIDECHATBUTTONS_TITLE, "The main chat window can sit at the left edge of the "
                    .. "screen in Edit Mode, without the strip kept for the buttons." },
                { L.EDITBOXONTOP_TITLE, "The main chat window can sit at the bottom edge of the "
                    .. "screen in Edit Mode, now the edit box no longer needs the room under it." },
                { L.ERRORCATCHER_TITLE, "A blocked action that the game blames on another addon "
                    .. "says so on its own line, and keeps the stack of the game's code that was "
                    .. "refused, in one entry where there were two." },
                { L.FLIGHTTIMER_TITLE, "The bar has the thin border and see-through background "
                    .. "of Smart Buff's Reminder Button. Border and Background Opacity in its Edit "
                    .. "Mode settings take the border off and set how dark the background is, from "
                    .. "none to the solid box of before." },
                { L.QUESTTRACKER_TITLE, "The Zone Menu has Current Zone Only and Hide Completed "
                    .. "Quests at its top, as checkboxes, so they're a click away from the tracker." },
                { L.QUESTTRACKER_TITLE, "Collapse at Login is now At Login, with a third choice, "
                    .. "As You Left It: the tracker starts collapsed or open as you last left it with "
                    .. "its button on that character, through reloads and logins. If you had "
                    .. "Collapse at Login on, it's set to Collapsed." },
                { L.FISHINGCAST_TITLE, "Louder Bobber has a Music Volume While Fishing slider, "
                    .. "and Fishing Key has the same Louder Bobber. With both modules on, the "
                    .. "volumes change once and your own come back only when neither is fishing." },
                { L.SKIPCINEMATICS_TITLE, "Skip Without Asking, off by default, skips the "
                    .. "cinematic or movie playing as soon as you press Escape (or Space in a "
                    .. "movie), without the game asking if you're sure." },
                { L.AUTOQUEST_TITLE, "Leave Paid Turn-Ins (on by default) leaves a quest that "
                    .. "takes a currency from you, such as tokens or marks, for you to hand in, as "
                    .. "it always did for one that takes gold. Turn it off to have both turned in "
                    .. "too." },
                { L.PROFILER_TITLE, "A KB a Second column shows how much memory each module's code "
                    .. "makes while recording, so the module behind a climbing memory figure can be "
                    .. "found (#62). Copy includes it." },
            } },
            { L.CHANGELOG_FIXED, {
                "Forever++'s keys (Marker Ring, Use Closest Quest Item, Fishing Mode, and the NPC "
                    .. "Names and Enable Interact Key switches) have a Forever++ section of their "
                    .. "own in Key Bindings, instead of sitting in AddOns with no heading. "
                    .. "Keys you bound stay bound.",
                "/fpp profiles <name> ignores case in names written in Cyrillic or with accented "
                    .. "letters too, not only A to Z, and /fpp profiles default picks the Default "
                    .. "profile whatever the client's language.",
                { L.CHANGELOG_SETTINGS, "A module's name the Modules list cuts short shows in full "
                    .. "in a tooltip." },
                { L.BUFFTIMERS_TITLE, "Sort Buffs and Hide Tracking Buffs no longer raise a \"Cannot "
                    .. "anchor to itself\" error with an interface addon that lays the buffs out "
                    .. "itself, such as ShestakUI, and now sort and close up the buffs in that "
                    .. "addon's own layout." },
                { L.MOVABLEWINDOWS_TITLE, "An NPC's greeting window and the quest window it opens "
                    .. "now share one place and size, so a quest giver's window no longer jumps when "
                    .. "you click a quest. One you moved before keeps its place: the greeting's, or "
                    .. "the quest window's if only that one was moved." },
                { L.MOVABLEWINDOWS_TITLE, "The Legacy window moves too." },
                { L.MOVABLEWINDOWS_TITLE, "With the OpenMap addon, the world map is left to "
                    .. "OpenMap, which moves it and keeps its place itself, so its own reset works "
                    .. "again. A place you gave the map here comes back if you remove OpenMap." },
                { L.QUESTTRACKER_TITLE, "A quest you accept is followed by the map and arrow "
                    .. "again, as the game does by itself, instead of being let go when Sort Quests "
                    .. "moves it. The same goes for the quest you follow when Hide Completed Quests "
                    .. "or the Zone Menu untracks it." },
                { L.QUESTTRACKER_TITLE, "Turning in a quest no longer leaves the tracker broken "
                    .. "with a \"Cannot anchor to a region dependent on it\" error (#54, #63). A "
                    .. "quest you turn in is untracked straight away, while the tracker still shows "
                    .. "it leave, so reordering the tracked quests then (by Sort Quests or the game "
                    .. "itself) can't tangle it any more, and Sort Quests waits until it's gone." },
                { L.CHATLEVELS_TITLE, "Far more names show the right level (#56). Two characters "
                    .. "with the same first name and different surnames were kept as one, so a "
                    .. "guildmate could show another character's level; each now keeps a level of "
                    .. "their own. Only the last 5000 players seen were kept, which a busy city "
                    .. "fills in an evening; friends, guildmates, and players you've grouped with "
                    .. "are now kept apart from the strangers seen on nameplates, each with room of "
                    .. "their own, so a crowd never pushes them out. Guildmates' levels are asked "
                    .. "for again as guild chat comes in, so a level they gain shows too. And the "
                    .. "game now tells the level of whoever wrote a chat line, so most names in "
                    .. "Trade and General show one, even players Forever++ has never seen." },
                { L.QUESTNAMEPLATES_TITLE, "Right of Bar shows the icon again, past the level "
                    .. "beside the health bar." },
                { L.MACROS_TITLE, "Smart Buff no longer buffs a friendly NPC or pet you target: it "
                    .. "buffs you or your group instead, unless the new Buff NPCs and Pets option "
                    .. "is on." },
                { L.ITEMTOOLTIPS_TITLE, "On a Baganator button that groups several stacks of an "
                    .. "item, Sell Price and Auction count all of them, not just one stack." },
                { L.ITEMTOOLTIPS_TITLE, "With Use Auctionator's Prices on, a price Auctionator saw "
                    .. "today reads \"today\" instead of \"just now\" hours later. Auctionator only says "
                    .. "how many days old a price is, so the age shown is now to the day. Crafting "
                    .. "Costs, Quick Post, and Recipe Shopping read the same." },
                { L.AUTODECLINE_TITLE, "Allow Friends and Guild really lets a guildmate's party "
                    .. "invite through before your guild roster has loaded, as 0.9.0 meant it to: "
                    .. "the sender was read from the wrong part of the invite, so only names were "
                    .. "checked." },
                { L.AUTOGOSSIP_TITLE, "Other NPCs picks an NPC's only option again where it "
                    .. "used to leave it, since Forever marks nearly every NPC's text as one to "
                    .. "read (#62). An option that costs gold still asks you first, and an inn is "
                    .. "never made your home." },
                { L.CLASSCOLORS_TITLE, "Health bars show their class and reaction colors far "
                    .. "brighter, on Blizzard's plain bar art, so a Warrior's health no longer "
                    .. "looks almost as dark as the empty part of the bar. The green art they were "
                    .. "colored on drew every color about a tenth as bright at low health. Bright "
                    .. "Fill (on by default) turns this off for the old look, and Brighten Dark "
                    .. "Colors (off by default) lifts dark class colors such as the Warrior's, "
                    .. "Shaman's, and Warlock's, keeping their hue." },
                { L.WAYPOINTS_TITLE, "The arrow turns every frame as you turn, as smoothly as "
                    .. "the rest of the screen, instead of about 30 times a second." },
                { L.COMPASSBAR_TITLE, "The bar and its markers slide every frame as you turn, as "
                    .. "smoothly as the rest of the screen, instead of about 30 times a second." },
                { L.WORLDMAP_TITLE, "Clicking a boat, zeppelin, the tram, or another travel icon "
                    .. "to open the map of where it goes no longer taints the world map and the "
                    .. "quest log, and the map's icons and a full redraw asked for in a fight wait "
                    .. "until it ends, instead of doing there what the game blocks in combat. A pin "
                    .. "set with /way is followed even when the game's first ask doesn't stick." },
                "Forever++'s memory climbs far more slowly while the Waypoints arrow follows a "
                    .. "quest, or while you move with Gathering Map's icons on the minimap (#62). Each "
                    .. "of the many looks a second at where you stand made a new copy of the game's "
                    .. "position object; the spot is now kept for a moment instead. Gathering Map "
                    .. "also worked out which zone you're in every frame you moved, from map "
                    .. "information the game hands over as a new copy each time; each map's zone is "
                    .. "now worked out once.",
                { L.BUFFTIMERS_TITLE, "Sets its clocks ten times a second, instead of after each of "
                    .. "Blizzard's updates to each buff, which come every frame: far less work with a "
                    .. "few buffs up." },
                { L.TAINTWATCHER_TITLE, "Makes far less memory to throw away. Each of its checks, "
                    .. "twice a second, built a new list of every table it looked in." },
                { L.QUESTNAMEPLATES_TITLE, "Players' nameplates are no longer read after every quest "
                    .. "update, which made a lot of memory to throw away in a crowd (#62). They never "
                    .. "show a quest." },
                { L.XPBARTEXT_TITLE, "Counting your quests' XP after each quest update makes far less "
                    .. "memory to throw away (#62)." },
                { L.APPEARANCEICONS_TITLE, "What it found out about items, and the stats read for "
                    .. "Item Tooltips' stat colors and Upgrade Arrows, are kept for up to a thousand "
                    .. "items at a time, instead of every item met in a session, such as a long look "
                    .. "through the auction house (#62)." },
            } },
        },
    },
    {
        version = "1.9.1", date = "2026-11-25",
        sections = {
            { L.CHANGELOG_CHANGED, {
                "Baganator, GW2 UI, Bagnon, Bagnonium, BetterBags, and ArkInventory now work with "
                    .. "Forever++. Upgrade Arrows, Already Known, Appearance Icons, and Unusable "
                    .. "Items Tint mark items in their bags and bank, and right clicks for Auto "
                    .. "Open Containers, Comprehend Scrolls, and Auto Weapon Buff work there too, "
                    .. "so Pick Lock no longer says \"Item is locked\".",
            } },
            { L.CHANGELOG_FIXED, {
                { L.WAYPOINTS_TITLE, "Show Time to Arrive shows the whole time (\"6:40\"), not "
                    .. "only its minutes. It also counts down every second and is steadier: it "
                    .. "eases to a new estimate instead of jumping, and stays through a quick "
                    .. "turn." },
            } },
        },
    },
    {
        version = "1.9.0", date = "2026-11-24",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.AUTOOPEN_TITLE, "Pick Locks on Right Click (off by default), for Rogues, casts "
                    .. "Pick Lock on a locked lockbox you right click in your bags, then opens it." },
                { L.AUTOCONFIRM_TITLE, "Binding in a Trade (off by default) closes the warning that "
                    .. "an enchant cast in the trade window may bind the item." },
                "For addon authors: the plugin kit's QuestieDB.Quest has a quest's children, parent, "
                    .. "and the game's quest tag, and QuestsUnlockedBy and QuestsLeadingTo find the quests that come after or before one.",
                { L.PROFESSIONS_TITLE, "Cost to Craft on Recipes (on by default) shows what crafting a "
                    .. "recipe costs on its Plans, Pattern, or Formula's tooltip, before you learn it." },
                { L.PROFESSIONS_TITLE, "Cost to Fill Craftsman's Writs (on by default) shows on a "
                    .. "Craftsman's Writ's tooltip what the item it asks for costs to craft, and to "
                    .. "buy at auction." },
                { L.CONTROLLERMODE_TITLE, "A new module (off by default) with a page in Settings that keeps a setup for the controller "
                    .. "interface and one for keyboard and mouse: a Forever++ profile, an Edit Mode "
                    .. "layout, and a set of addons each. Logging in on the other interface switches to "
                    .. "its profile and layout, and asks to reload only when the addons loaded aren't its set." },
                { L.TAINTWATCHER_TITLE, "A new module (off by default) that watches the quest tracker, "
                    .. "quest log, world map, and the game's list of windows for values an addon wrote "
                    .. "into them, which is what later makes the game say \"Interface action failed "
                    .. "because of an AddOn\". /fpp taint lists what it found, and Error Catcher keeps "
                    .. "each one with what was going on." },
                { L.PLAYERNAMEPLATES_TITLE, "Titles (off by default) writes a player's name with the "
                    .. "title they chose, like \"Name, Master Angler\"." },
                { L.PLAYERNAMEPLATES_TITLE, "Group Member Names (off by default) shows the names of "
                    .. "players in your party or raid in a color you pick, like purple, or their "
                    .. "class color. Health Bar Too colors their health bars the same way." },
                { L.PLAYERNAMEPLATES_TITLE, "Enemy Player Names (off by default) shows enemy "
                    .. "players' names on their nameplates in a color you pick, like red, their "
                    .. "class color, or the color of their level against yours. Health Bar Too "
                    .. "colors their health bars the same way, and Only Flagged Enemies keeps it to "
                    .. "players flagged for PvP." },
                { L.PLAYERNAMEPLATES_TITLE, "Friend Names (off by default) shows the names of your "
                    .. "friends and Battle.net friends in a color you pick, or their class color, "
                    .. "with Health Bar Too for their health bars." },
                { L.PLAYERNAMEPLATES_TITLE, "On Enemy Players Too (off by default), under Class "
                    .. "Icon, shows the class icon beside enemy players' names too." },
                { L.QUESTPINS_TITLE, "Hide in Unexplored Areas (off by default) leaves out the pins in "
                    .. "parts of a zone your character hasn't explored yet." },
                { L.QUESTTRACKER_TITLE, "Hide Completed Quests (off by default) takes a quest off "
                    .. "the tracker once it's ready to turn in, and puts it back when turned off." },
                { L.QUESTTRACKER_TITLE, "Dim Finished Objectives (off by default) fades the text of a "
                    .. "quest's finished objectives, so the ones left stand out, with a slider for "
                    .. "how faint." },
                { L.QUESTTRACKER_TITLE, "Color Titles by Difficulty is the game's own setting, here "
                    .. "with the tracker's other options: it colors each quest's title by its "
                    .. "level against yours." },
                { L.QUESTTRACKER_TITLE, "Quest Tooltip on Mouseover (off by default) shows a quest's "
                    .. "tooltip, with what it asks of you, while the mouse is on its title in the "
                    .. "tracker." },
                { L.QUESTTRACKER_TITLE, "Color Objectives by Progress (off by default) colors an "
                    .. "objective that counts, like \"3/8\", by how far along it is: gray until "
                    .. "it's started, yellow at half, green as it nears done." },
                { L.QUESTTRACKER_TITLE, "Quest Count (off by default) shows how many quests are in "
                    .. "your quest log, and how many it holds, on the tracker's Quests header, like "
                    .. "\"12/25\"." },
                { L.QUESTTRACKER_TITLE, "Zone Menu (off by default) opens a menu of your quest "
                    .. "log's zones when you click the tracker's Quests header, to track or untrack "
                    .. "all of a zone's quests at once." },
                { L.AUCTIONTOTALS_TITLE, "A new module that shows, next to Cancel Auction on the "
                    .. "auction house's Auctions page, what your auctions are listed for in all and how much has sold." },
                { L.ITEMTOOLTIPS_TITLE, "Short Stat Text (on by default) writes an Equip: bonus that is "
                    .. "a plain stat the way the game writes a stat, like \"+29 Spell Power\", "
                    .. "\"+2% Hit\", \"+14 Fire Damage\", or \"+20 Spell Healing and +7 Spell Damage\". "
                    .. "Four checkboxes pick which kinds it shortens: Attack and Defense, Spells and "
                    .. "Healing, Mana and Health Regen, and Skills." },
                { L.ITEMTOOLTIPS_TITLE, "Show New in Forever (off by default) says \"New in Forever\" "
                    .. "on an item Classic never had." },
                { L.PLAYERNAMEPLATES_TITLE, "Three options for the Total RP 3 addon, on by default: "
                    .. "Total RP 3 Names writes a player's roleplay name with its out of character "
                    .. "mark, Total RP 3 Name Colors uses the color on their roleplay profile, and "
                    .. "Total RP 3 Icons shows their profile icon beside the name with the other "
                    .. "icons. Each follows Total RP 3's own nameplate settings, and none needs its "
                    .. "Blizzard Nameplates module turned on." },
                { L.WORLDMAP_TITLE, "Points of Interest shows the entrances of Krol'dok Stronghold, in "
                    .. "the Riverglades, and Alcaz Prison, off Dustwallow Marsh." },
                { L.MOVABLECOMBATLOGTAB_TITLE, "A new module, off by default, that lets you drag the "
                    .. "Combat Log's tab anywhere among your chat tabs, even after the ones you made." },
                { L.QUESTREPUTATION_TITLE, "A new module, off by default, that shows the reputation a "
                    .. "quest gives, and with which faction, in its Rewards in the quest log, or at the "
                    .. "bottom of its description. Thanks to cyberox." },
                { L.CHATBORDER_TITLE, "A new module, off by default, that draws a border around each "
                    .. "chat window in the game's own frame art (Thin, Stone, or Gold), with its own "
                    .. "color (the art's own, your class color, or one of a few of the game's "
                    .. "colors) and opacity. It shows whatever the window's background is set to, and Fade with "
                    .. "Chat (on by default) fades it when the mouse leaves the chat, as the game "
                    .. "fades the tabs, with a slider for how much is left. Include Edit Box (on by "
                    .. "default) draws the box you type in with the same border, joined to the "
                    .. "window's, and Chat Color While Typing (on by default) colors it for the "
                    .. "chat you're typing in." },
                { L.TOOLTIPS_TITLE, "Quest Item Drop Chance (on by default, needs the QuestieDB addon) "
                    .. "shows the chance a creature drops a quest's item after its line on the "
                    .. "creature's tooltip, like \"0/1 Intact Hailstrider Beak (35%)\"." },
                { L.CHATSOUNDS_TITLE, "A new module, off by default, that plays a sound when someone "
                    .. "else writes in guild chat, and in officer, party, or raid chat if you turn "
                    .. "those on. Each has its own sound." },
                { L.WAYPOINTS_TITLE, "Show Time to Arrive (off by default) shows how long until you "
                    .. "reach what the arrow points to, after the distance, like \"120 yds, 0:45\". "
                    .. "It goes by how fast you're closing in, so it works on a mount, and shows "
                    .. "nothing while you aren't getting closer." },
                { L.HIDECHATTABS_TITLE, "A new module, off by default, that hides the chat windows' "
                    .. "tabs until the mouse is over the chat, fading in and out as the game dims "
                    .. "them. A tab with a new message still flashes." },
                { L.EDITBOXONTOP_TITLE, "A new module, off by default, that puts the box you type "
                    .. "chat in above the chat window's tabs instead of under the window." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.PROFTOOLTIPS_TITLE, "The game's minimap dots no longer get the skill line: since "
                    .. "the latest patch the game hides from addons which dot is under the mouse. Herbs "
                    .. "and veins in the world still show it." },
                { L.GATHERINGMAP_TITLE, "The same patch means minimap tooltips no longer add lines to "
                    .. "the game's dots. They show for your own icons, as before." },
                { L.ERRORCATCHER_TITLE, "With the controller interface on, a blocked action's report "
                    .. "also lists what an addon has written into the controller's own state, with "
                    .. "the time it was first seen and the windows open then, to help find what "
                    .. "caused it." },
                { L.QUESTTRACKER_TITLE, "Sort by Level is now Sort Quests, and has a third order, "
                    .. "Current Zone First: the quests of the zone you're in, then the rest grouped "
                    .. "by zone, each lowest level first." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.PROFTOOLTIPS_TITLE, "Spiders and birds no longer show a Skinning skill, since "
                    .. "they can't be skinned, and the corpses you look at teach which other "
                    .. "creatures can and can't be." },
                { L.CHATHISTORY_TITLE, "With another chat addon that rewrites chat lines, such as "
                    .. "vChat, saved lines no longer get its changes added again at every login. A "
                    .. "line with a web address doubled in size each time until the saved file was "
                    .. "gigabytes and the game ran out of memory at login. Lines are now put back "
                    .. "exactly as saved, and one longer than 4,000 letters is not kept. A file that "
                    .. "had grown mends itself the next time you log in and out. If the game still "
                    .. "stops with a memory error at login, close it and delete that character's "
                    .. "SavedVariables\\ForeverPlusPlus.lua, in WTF\\Account\\<account>\\<realm>\\"
                    .. "<character>." },
                { L.AUTOCONFIRM_TITLE, "An enchant cast from the professions window onto the item in "
                    .. "its target slot is answered too, and so is one cast on an item in the trade "
                    .. "window. Each asks with a popup of its own, which was left up." },
                { L.NPCNAMEPLATES_TITLE, "The game's own name no longer shows over ours with the "
                    .. "Total RP 3 addon loaded. The same goes for Player Nameplates." },
                { L.NPCNAMEPLATES_TITLE, "A notice with a Turn On button shows while Blizzard's nameplates "
                    .. "for players' pets are off, which left pets with the game's own name whatever Skip Pets said." },
                { L.QUESTPINS_TITLE, "A quest whose earlier quest QuestieDB marks with a minus sign gets its pin once that quest is done." },
                { L.QUESTPINS_TITLE, "A quest that scales to your level, such as the warlock quest Devourer of Souls, "
                    .. "is no longer treated as far too low for you." },
                { L.FLIGHTTIMER_TITLE, "The druid flights out of Moonglade, to Thunder Bluff and "
                    .. "Rut'theran Village, are timed and show the bar." },
                { L.WAYLAIDCRATES_TITLE, "A crate you've never owned shows each bundle's cost in the auction house too." },
                "Settings saved by a newer version of Forever++ are no longer marked as this version's "
                    .. "when you go back to an older one.",
            } },
        },
    },
    {
        version = "1.8.0", date = "2026-11-16",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.REPBARTEXT_TITLE, "a new module, on by default, that shows your reputation on "
                    .. "the bar all the time, with the percent and your standing, and gives the "
                    .. "bar a tooltip. Watch Faction You Gain With (off by default) moves the bar "
                    .. "to the faction you last gained with." },
                { L.HIDEZONETEXT_TITLE, "a new module, off by default, that hides the zone and area "
                    .. "names shown when you enter one, and the territory line under them." },
                { L.HIDEMENUBARS_TITLE, "a new module, off by default, that hides the bag bar and "
                    .. "the micro menu until the mouse is over them, or always." },
                { L.XPBARTEXT_TITLE, "Solid Bar (off by default) takes the divider lines off the "
                    .. "bar. Reputation Bar Text has it too." },
                { L.AUTOSCREENSHOT_TITLE, "Turn Off HDR for the Shot (off by default) turns HDR off "
                    .. "for a screenshot, so it isn't washed out." },
                { L.TOOLTIPS_TITLE, "Scale, from 50% to 200%, and Hide Chat Tab Tooltips (off by "
                    .. "default)." },
                { L.QUESTPINS_TITLE, "PvP Quests are a kind of their own, in Settings and the "
                    .. "map's filter menu." },
                { L.QUESTTRACKER_TITLE, "Collapse at Login (off by default) starts the tracker "
                    .. "collapsed." },
                { L.CURRENCYBAR_TITLE, "Show on Mouseover (off by default) hides the box until the "
                    .. "mouse is over it." },
            } },
            { L.CHANGELOG_CONTROLLER, {
                "Spell Ranks, Macros, and Auto Weapon Buff work on the controller's action bars.",
                { L.LOOTROLLS_TITLE, "the seconds left and roll counts show on the controller's "
                    .. "roll list, as do item marks." },
                { L.WORLDMAP_TITLE, "our map icons show their tooltip under the map cursor. The "
                    .. "select button clicks one, and pressing the right stick does its second "
                    .. "action, such as forgetting a gathering node. A boat or zeppelin icon opens "
                    .. "its next stop, and Coordinates and Zone Info follow the cursor." },
                "A dungeon's map goes back with the back button and turns floors with the right "
                    .. "stick.",
                { L.TALENTPLANNER_TITLE, "one button adds a point and another removes one." },
                "A held trigger counts as a module's Skip Key, and tooltip lines shown only with "
                    .. "Shift always show.",
                "Hints show each button as your controller draws it, and a module that needs a "
                    .. "mouse or a held key says so in Settings.",
            } },
            { L.CHANGELOG_CHANGED, {
                { L.TALENTPLANNER_TITLE, "a talent at its highest planned rank shows gold, "
                    .. "learned or not." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.LOOTROLLS_TITLE, "in Edit Mode, its preview no longer draws over the Edit "
                    .. "Mode window." },
                { L.WORLDMAP_TITLE, "the zone's area name no longer shows over a dungeon's map." },
            } },
        },
    },
    {
        version = "1.7.0", date = "2026-11-15",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.ITEMTOOLTIPS_TITLE, "Auction Prices' Scan Button (off by default) puts a button "
                    .. "in the auction house's title bar that scans now, and Scan Every sets how long Scan When Opened waits "
                    .. "between scans, from 15 minutes to 2 hours." },
                { L.PROFESSIONS_TITLE, "Crafting Costs shows Vendor Value under an auction value, "
                    .. "and Sell At picks where Estimated Profit counts the item as sold: the "
                    .. "auction house, a vendor, or whichever pays more." },
                { L.AUTOCONFIRM_TITLE, "a new module, off by default, that answers Yes when an "
                    .. "enchant asks to replace the one an item has, and optionally when it would "
                    .. "bind the item." },
                { L.TRAINALL_TITLE, "a new module, off by default, that adds a Train All button to "
                    .. "the trainer window. It learns everything you can learn and afford, except "
                    .. "a new profession." },
                { L.HIDECHATBUTTONS_TITLE, "a new module, off by default, that hides the buttons "
                    .. "beside the chat window until the mouse is over the chat." },
                { L.HIDECOMBATLOGTAB_TITLE, "a new module, off by default, that takes the Combat "
                    .. "Log's tab off the chat window." },
                { L.SPELLRANKS_TITLE, "Use Highest Rank (off by default) puts the highest rank you "
                    .. "know on your action bars in place of lower ones when you learn a spell." },
                { L.GATHERINGTRACKING_TITLE, "a Dwarf gets a Find Treasure checkbox, which keeps it "
                    .. "on and lets it take turns with Find Minerals and Find Herbs." },
                { L.MINIMAPBUTTON_TITLE, "Profiles in Menu (on by default) takes the Profile submenu "
                    .. "off the quick toggles when turned off." },
                { L.GATHERINGMAP_TITLE, "Tooltips Without a Dot (on by default). Turn it off and a "
                    .. "herb or vein on the minimap shows a tooltip only while the game has a dot for it." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.AUTOWEAPONBUFF_TITLE, "knows Forever's own poisons, sharpening stones, baits, "
                    .. "and imbue scrolls, and puts weightstones on fist weapons." },
                { L.GATHERINGTRACKING_TITLE, "Turn Back On puts back another tracking spell, such "
                    .. "as a hunter's Track Beasts, when that was the one on before you died." },
                { L.FLIGHTTIMER_TITLE, "an estimate on the flight map's tooltip reads \"Estimated "
                    .. "Time:\" with no ~ before it, and the Tooltip Line choices say what each "
                    .. "looks like." },
                { L.TOOLTIPS_TITLE, "Hide Right-Click Hint is now Hide Right-Click Hints, and also "
                    .. "takes the \"Right click for tab settings\" line off the chat tabs' tooltips." },
                { L.CHANGELOG_SETTINGS, "the About page is two columns. Links to CurseForge, Wago, "
                    .. "the source, releases, and bug and feature reports are buttons that show the "
                    .. "link to copy, with credits and the addons Forever++ works with under them. "
                    .. "The commands have a search box, sit under the module that adds them, and a "
                    .. "click starts one in chat. /way, /rl, and /clear are listed there and in "
                    .. "/fpp help while they're on." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.CHANGELOG_SETTINGS, "the Changelog page's By Module view lists Commands notes "
                    .. "at the top with General and Settings, not under Other." },
                { L.FLIGHTTIMER_TITLE, "the flight map's tooltips show flight times again." },
                { L.CHATARROWKEYS_TITLE, "Up and Down bring back what you sent again." },
                { L.PROFTOOLTIPS_TITLE, "Solid Chest and Large Solid Chest no longer claim to "
                    .. "need Lockpicking 1." },
                { L.QUESTPINS_TITLE, "a Skyborne no longer sees quests meant for another race "
                    .. "of its side, such as a Dwarf's. Thanks to cyberox." },
            } },
        },
    },
    {
        version = "1.6.1", date = "2026-11-14",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.WORLDMAP_TITLE, "Points of Interest shows the Deeprun Tram's stations in "
                    .. "Stormwind and Ironforge, with a checkbox of their own." },
                { L.WORLDMAP_TITLE, "clicking one of Points of Interest's boats or zeppelins, or "
                    .. "the tram, shows the map of its next stop, out of combat. On a boat that goes round "
                    .. "several stops, clicking on from each takes you round them all. Click for "
                    .. "Next Stop turns it off." },
                { L.FLIGHTTIMER_TITLE, "Bar Color, in the bar's Edit Mode settings, picks the "
                    .. "bar's color: gold as before, your class color, or one of five others." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.WORLDMAP_TITLE, "Points of Interest's Dungeon Maps shows a dungeon's or raid's "
                    .. "map over the world map itself, drawn from the game's own map art, so it "
                    .. "no longer needs the DungeonJournal addon. Previous and Next page through "
                    .. "its floors, and right-click goes back. A dungeon the game has no art for "
                    .. "still opens in DungeonJournal, if you have it, and with it Map From picks "
                    .. "whose map comes first." },
            } },
            { L.CHANGELOG_FIXED, {
                "Auto Weapon Buff and Comprehend Scrolls: with a bag addon that keeps Blizzard's "
                    .. "bags open but out of sight, an item no longer sits unseen where Blizzard's "
                    .. "bag would be, showing its tooltip through other windows.",
                { L.COMPREHENDSCROLLS_TITLE, "every Mage gets the right-click on an undeciphered "
                    .. "scroll. It could do nothing when the game didn't report the spell as known." },
                { L.MOVABLEWINDOWS_TITLE, "the last word of a wrapped tooltip line, such as a Waylaid "
                    .. "Crate's \"Use:\" line in a moved bag, no longer hops between two lines "
                    .. "while you hover." },
                "In Edit Mode, the settings box of one of Forever++'s frames stays put while you "
                    .. "change its scale. It followed the frame as it grew, pulling the slider out "
                    .. "from under the mouse so the value jittered.",
                { L.GATHERINGTRACKING_TITLE, "Mute Swap Sound no longer cuts every other sound for "
                    .. "a moment at each swap." },
            } },
        },
    },
    {
        version = "1.6.0",
        date = "2026-11-14",
        sections = {
            { L.CHANGELOG_ADDED, {
                "For addon authors: another addon can add a module of its own to Forever++ "
                    .. "through the public API (RegisterModule and GetPluginKit). It shows on the "
                    .. "Modules page with its options, follows profiles, and turns on and off like "
                    .. "a built-in one, with a note saying which addon it comes from. It can add "
                    .. "icons to the world map and its filter menu, marks on items, lines on item "
                    .. "tooltips, and a frame in Edit Mode, with the same options Forever++'s own "
                    .. "modules have. This part of the API is experimental and may still change. "
                    .. "Thanks to cyberox.",
                "For addon authors: GetRecipeLevels gives the skill a recipe turns yellow, green, "
                    .. "and gray at, and GetZoneInfo a zone's levels, fishing skill, herbs, ores, "
                    .. "and side.",
                "For addon authors: SetWaypoint takes an optional name for the pin, shown under "
                    .. "the Waypoint arrow and on the Compass Bar, and GetWaypoint returns it.",
                { L.QUESTPINS_TITLE, "A new module, off by default, that needs the QuestieDB addon. "
                    .. "Puts a ! on the world map where each quest you can still take starts, "
                    .. "colored by its kind, and lists the quests an NPC offers or waits for on its "
                    .. "tooltip. Ctrl+click a pin to put the map pin on it, and Shift+right-click "
                    .. "to hide its quests. Options pick the kinds of quest, the levels to hide, "
                    .. "upcoming quests, and the pins' colors, size, and opacity. Thanks to cyberox." },
                { L.HIDEERRORS_TITLE, "A new module, off by default. Keeps the red errors that "
                    .. "repeat while you fight, like Out of range and Not enough energy, off the "
                    .. "top of the screen, along with their sounds. Hide picks Ability Errors or "
                    .. "All Errors." },
                { L.HIDESTANCEBAR_TITLE, "A new module, off by default. Hides the stance bar; its "
                    .. "keys in Key Bindings still work. Show on Mouseover brings it back while the "
                    .. "mouse is over it." },
                { L.CHANGELOG_SETTINGS, "A profile can stay based on a preset. One made from "
                    .. "Developer's Defaults follows it as it changes, keeping the settings you "
                    .. "changed yourself, and Based On on the Profiles page shows or changes what a "
                    .. "profile follows." },
                { L.PROFESSIONS_TITLE, "Skill Bar, on by default, shows under the selected "
                    .. "recipe's name the skill levels it turns yellow, green, and gray at, with your "
                    .. "skill marked, so you know how long it's worth buying materials for." },
                { L.DUNGEONNAMEPLATES_TITLE, "A new module, off by default. Turns on the game's "
                    .. "Simplified nameplates only inside dungeons and raids, for the kinds you pick, "
                    .. "and puts your own setting back outside." },
                { L.PLAYERNAMEPLATES_TITLE, "Health Bar has a new choice, Always." },
                { L.NPCNAMEPLATES_TITLE, "Health Bar has a new choice, Always." },
                { L.GATHERINGTRACKING_TITLE, "Say When Turned Back On (off by default) says in "
                    .. "chat when tracking has been turned back on for you. Its other chat option "
                    .. "is now called Warning Messages." },
                { L.FLIGHTTIMER_TITLE, "Sound on Landing has a Sound dropdown to pick another "
                    .. "sound; it still plays the ready check's unless you change it. Error "
                    .. "Catcher's and Durability Warning's Sound dropdowns offer Ready Check too." },
                { L.COMBATALERT_TITLE, "Entering Sound and Leaving Sound pick the sound each alert "
                    .. "plays, under Play Sound. They're the same two as before unless you change "
                    .. "them, and are now heard with sound effects off." },
                { L.QUESTNAMEPLATES_TITLE, "Item Drops, on by default, also marks creatures that drop "
                    .. "an item one of your quests asks for, with how many you have. Needs the "
                    .. "QuestieDB addon." },
                { L.AUTOQUEST_TITLE, "Low-Level Quests (off by default) also takes quests far below "
                    .. "your level from a quest giver's list, which it used to leave for you." },
                { L.FLIGHTTIMER_TITLE, "Estimated Times, on by default, shows a flight you haven't "
                    .. "taken yet with the time the game's own flight paths give it, marked with ~, on "
                    .. "the bar and the flight map's tooltip, until your own time replaces it." },
                { L.PROFESSIONS_TITLE, "Unlearned Recipes brings back Show Learned and Show "
                    .. "Unlearned in the recipe list's Filter menu: the recipes you don't know yet "
                    .. "show in the list itself, alone or among the ones you know, each with the skill it takes to learn and, on its page, the recipe item that "
                    .. "teaches it with its auction price. An Unlearned submenu filters them by "
                    .. "source, by when you can learn them, and to those whose item is in your bags. "
                    .. "Season of Discovery's recipes, which the game still lists, are left out. "
                    .. "A trainer recipe's skill is learned the first time you open its trainer; "
                    .. "until then it's listed under Unknown." },
                { L.MOVABLEWINDOWS_TITLE, "Drag From picks where a window can be grabbed: anywhere "
                    .. "in it, as before, or only its title bar." },
                { L.MOVABLEWINDOWS_TITLE, "Hold Ctrl and scroll the mouse wheel over a window to "
                    .. "make it bigger or smaller. Resize Key picks another key or turns it off, "
                    .. "and the size is remembered and reset the way a window's position is." },
                { L.WORLDMAP_TITLE, "Clicking a dungeon or raid icon opens its map in "
                    .. "the DungeonJournal addon, if you have it. Points of Interest's Dungeon "
                    .. "Maps turns it off." },
                { L.GATHERINGTRACKING_TITLE, "Mute Swap Sound (off by default) silences the "
                    .. "tracking spell's sound each time Swap Between Both swaps." },
                { L.TOOLTIPS_TITLE, "Hide Right-Click Hint (off by default) leaves the \"Right click "
                    .. "for frame settings\" line off the tooltips of the player, target, focus, "
                    .. "party, and raid frames." },
                { L.TOOLTIPS_TITLE, "Hide Bobber Tooltip (off by default) hides the fishing "
                    .. "bobber's tooltip while you fish, so it doesn't cover the bobber with Anchor "
                    .. "to Cursor on." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.SQUAREMINIMAP_TITLE, "The mail icon sits in the map's top left corner instead "
                    .. "of over its top edge. Mail Icon picks another corner, or Blizzard's place." },
                { L.GATHERINGMAP_TITLE, "Pointing at a minimap icon the game has no dot for shows "
                    .. "the node's tooltip too: a node that's gone or just gathered, a chest, or a "
                    .. "fishing pool. A new Skill Needed option shows the skill line in its "
                    .. "tooltips always, with Shift, or never." },
                { L.WORLDMAP_TITLE, "Ctrl+click an icon on the world map to put the map pin on "
                    .. "it, the same click the game uses anywhere else on the map. It works on "
                    .. "every Points of Interest icon (dungeons, boats, flight masters, and the "
                    .. "rest) and replaces Shift+click on Gathering Map's nodes. "
                    .. "Shift+right-click still forgets a node or hides a quest pin. The pin "
                    .. "is named after what you clicked (the dungeon, the node, the quest giver), "
                    .. "which the Waypoint arrow and the Compass Bar show. Hold "
                    .. "Shift over any of these icons to see what clicks do on it; the hints "
                    .. "are hidden otherwise, so Gathering Map's Click Hints and Quest Pins' "
                    .. "Click Hints on Pins options are gone." },
                { L.WORLDMAP_TITLE, "World Map's, Gathering Map's, and Quest Pins' entries in the "
                    .. "world map's filter menu sit together under one Forever++ heading. "
                    .. "Each layer of icons is one checkbox there with its kinds in a submenu: "
                    .. "Points of Interest (now with Capital Cities and Spirit Healers), Quest "
                    .. "Pins, and Gathering Map." },
                { L.BESTQUESTREWARD_TITLE, "The gold coin sits in the bottom left corner of the "
                    .. "reward's icon, so it no longer covers Upgrade Arrows' arrow in the top "
                    .. "left. A new Corner option moves it." },
                { L.WHISPERWINDOW_TITLE, "The reply box grows as you type, up to four lines, so a "
                    .. "long whisper can be read before it's sent. Drag the divider between the list "
                    .. "and the conversation to make the list wider or narrower. A whisper too long "
                    .. "for the game to send as one still goes out as several, but shows in the "
                    .. "window as the one message you typed." },
                { L.FLIGHTTIMER_TITLE, "A reload in the middle of a flight keeps the bar counting "
                    .. "down, and the flight is still timed when you land." },
                { L.WORLDMAP_TITLE, "Unexplored Areas' map data is up to date with the game's build "
                    .. "70938." },
                { L.PROFESSIONS_TITLE, "Recipe levels are up to date with the game's build 70938, "
                    .. "which changed when 26 recipes turn gray." },
                { L.WORLDMAP_TITLE, "Dungeons' and raids' lowest levels come from the game's "
                    .. "dungeon finder data, so they're right before you've opened the finder "
                    .. "(Uldaman 35, not 41)." },
                "Error Catcher's and Copy Chat's windows open where you last left them, as the "
                    .. "Whisper Window does.",
            } },
            { L.CHANGELOG_FIXED, {
                "With the controller interface on, opening one of Forever++'s menus, dropdowns, "
                    .. "or confirmation popups no longer makes the game block actions and blame "
                    .. "Forever++. They are Forever++'s own frames then, worked with the mouse or "
                    .. "the controller's D-pad, A, and B.",
                { L.MOVABLEWINDOWS_TITLE, "Dragging a character or mount model, as in the "
                    .. "dressing room, turns the model without moving the window too." },
                { L.SHORTCHANNELNAMES_TITLE, "The chat box's cursor sits at the end of what you "
                    .. "typed again. With a channel's name shortened it stood off to the right." },
                { L.ITEMTOOLTIPS_TITLE, "Disenchant knows every item the game can disenchant, "
                    .. "such as blue gear at item level 5-10 and gear above 65. Where what it gives "
                    .. "isn't known yet, the line says so and learns it from your own disenchants." },
                { L.PROFTOOLTIPS_TITLE, "Every lockbox's Lockpicking comes from the game's own "
                    .. "data, so boxes such as the Heavy Junkbox (250, not 175) and the Thorium "
                    .. "Lockbox show the right skill before you've hovered one, and boxes like the "
                    .. "Puzzle Box are known too." },
                { L.UPGRADEARROWS_TITLE, "In the auction house's list, an item with a random suffix "
                    .. "(\"of the Boar\") is judged with the suffix's stats, as its tooltip is. It "
                    .. "could show as a downgrade there and an upgrade in the tooltip." },
                { L.MACROS_TITLE, "Switching profiles, applying a preset, or Defaults no longer "
                    .. "deletes a macro, which emptied its action bar slots. A macro is deleted only "
                    .. "when you turn it off yourself." },
                { L.CHANGELOG_SETTINGS, "The Changelog and About pages no longer drop out of the "
                    .. "sidebar when a preset or a profile switch turns on several modules that "
                    .. "have pages of their own." },
                { L.ERRORCATCHER_TITLE, "It also catches \"Interface action failed because of an "
                    .. "AddOn\" when the game writes it to chat another way." },
                { L.CHANGELOG_SETTINGS, "Opening Forever++'s settings no longer leaves a yellow "
                    .. "\"Interface action failed because of an AddOn\" line in chat. Nothing had "
                    .. "failed." },
            } },
        },
    },
    {
        version = "1.5.0",
        date = "2026-11-11",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.CHANGELOG_SETTINGS, "Profiles. A new Profiles page gives characters their own sets "
                    .. "of settings: modules, options, Edit Mode and Movable Windows positions, and "
                    .. "quick toggles. Everyone starts on Default. Copy, export, and import profiles, "
                    .. "pick one for each character and for new characters, and switch with no reload." },
                { L.PROFESSIONS_TITLE, "A new module, on by default, for everything in the professions "
                    .. "window: Recipe Colors (was its own module), Crafting Costs (was under Item "
                    .. "Tooltips), and two new parts. Your settings carry over." },
                { L.PROFESSIONS_TITLE, "Skill-Ups Left shows how many skill-ups each recipe has left "
                    .. "before it turns gray, or the skill it turns gray at." },
                { L.PROFESSIONS_TITLE, "Profit in Recipe List shows each recipe's estimated profit on "
                    .. "its row, green for a profit and red for a loss." },
                { L.COMPASSBAR_TITLE, "A new module, off by default. A compass across the top of the "
                    .. "screen with your quest, map pin, corpse, and group on it, and how far away they "
                    .. "are. Quests on the map, flight masters, gathering nodes, and rares can go on it "
                    .. "too. Size it in Edit Mode." },
                { L.DURABILITYWARNING_TITLE, "A new module, on by default. Red text on screen when "
                    .. "gear you wear drops below 25% durability (you pick), and again when something "
                    .. "breaks. A chat line and a sound are options." },
                { L.MACROICONSEARCH_TITLE, "A new module, on by default. A search box in the macro "
                    .. "icon picker that finds icons by the names of your spells and items." },
                { L.QUESTLINKS_TITLE, "A new module, on by default. Quests that players with Questie "
                    .. "link in chat, which show as plain text, become quest links you can click." },
                { L.CHATARROWKEYS_TITLE, "A new module, on by default. Up and Down in the chat box "
                    .. "bring back what you sent before, without holding Alt." },
                { L.AUTOOPEN_TITLE, "A new module, off by default. Opens clams, sacks, and unlocked "
                    .. "lockboxes in your bags by themselves, when you're out of combat and no window "
                    .. "is in the way, and keeps a few bag slots free." },
                { L.QUESTITEMSPARKLES_TITLE, "A new module, off by default. Keeps the sparkle on quest "
                    .. "items in the world on, even after you change your graphics settings." },
                { L.TALENTPLANNER_TITLE, "Import Plan takes build links from talentsforever.com and "
                    .. "wowforevertalents.com." },
                { L.FOREVERQUESTICONS_TITLE, "New icons (the blue Forever medallion, a WoW coin, and a "
                    .. "star) and a Color option. The Forever logo in blue is now the default, and it "
                    .. "no longer makes a quest giver's rows taller." },
                { L.WORLDMAP_TITLE, "Zone Info has an Opacity slider, can sit in the middle of any "
                    .. "edge of the map, and can have a Fold Button (off by default) to shrink it." },
                { L.ERRORCATCHER_TITLE, "A blocked action says what was going on: combat, the "
                    .. "instance, what the mouse was over, and the menus open. A Taint Log checkbox "
                    .. "turns on the game's log of the cause. It also catches \"Interface action failed "
                    .. "because of an AddOn\" when the game doesn't name the addon." },
                { L.APPEARANCEICONS_TITLE, "Hide Tooltip Line (off by default) leaves \"You haven't "
                    .. "collected this appearance\" out of item tooltips." },
                { L.CHANGELOG_SETTINGS, "Click a category in the Modules list to fold it. It stays "
                    .. "folded next time." },
                { L.MINIMAPBUTTON_TITLE, "A Profile submenu once you have more than one profile, and "
                    .. "Customize in Menu to take the Customize... line off the quick toggles." },
                { L.CHANGELOG_COMMANDS, "/fpp profiles lists your profiles, and /fpp profiles <name> "
                    .. "switches to one." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.CHANGELOG_SETTINGS, "Clearer names: Persistent Chat is Keep Chat Visible, "
                    .. "Profession Tooltips is Gathering Skill Tooltips, Commands is Slash Commands, "
                    .. "and the Profiler is the CPU Profiler. Your settings are unchanged." },
                { L.CHANGELOG_SETTINGS, "The Tools category is part of System. Auto Quest is under "
                    .. "Automation, and Movable Framerate under Interface." },
                { L.CHANGELOG_COMMANDS, "/fpp profiler opens the CPU Profiler. /fpp profile now lists "
                    .. "your profiles." },
                { L.GATHERINGMAP_TITLE, "Only While Tracking hides herbs and ore on the minimap only. "
                    .. "The world map always shows your nodes." },
                { L.WORLDMAP_TITLE, "Zone Info shows a zone's Fishing skill only on a character who "
                    .. "fishes, unless you pick otherwise." },
                { L.MINIMAPBUTTON_TITLE, "Its settings are in sections, and Swap Clicks is now called "
                    .. "Click Opens Quick Toggles." },
                { L.TALENTPLANNER_TITLE, "Level-Up Reminder is one checkbox instead of two." },
                { L.CURRENCYBAR_TITLE, "Vertical is in the bar's Edit Mode settings." },
                { L.WAYPOINTS_TITLE, "The arrow sits a little lower by default, under the Compass Bar. "
                    .. "If you moved it, it stays where you put it." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.SHORTCHANNELNAMES_TITLE, "The chat box shows the short name of the channel you're "
                    .. "typing to, and Trade (Services) shortens to TS instead of T(S." },
                { L.WHISPERWINDOW_TITLE, "In combat, right-clicking a player's name opens a short menu "
                    .. "with Invite, instead of the game's menu, which the game could block there." },
                { L.ITEMTOOLTIPS_TITLE, "In a quest window, prices count as many items as the quest "
                    .. "asks for or gives, not one." },
            } },
            { L.CHANGELOG_REMOVED, {
                { L.MINIMAPNODEICONS_TITLE, "Removed. The game's update of November 7 stopped it "
                    .. "working. Gathering Map still shows the nodes you gather on the minimap." },
            } },
        },
    },
    {
        version = "1.4.0",
        date = "2026-11-09",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.LOOTROLLS_TITLE, "A new module, off by default. Place the loot rolls in Edit Mode, "
                    .. "and pick there which way they stack, the space between them, and how many "
                    .. "example rolls to show. Each roll shows the seconds left and how many picked Need, "
                    .. "Greed, or Pass, and item marks like Appearance Icons show on them." },
                { L.SQUAREMINIMAP_TITLE, "A new module, off by default. A square minimap with a border "
                    .. "in Blizzard's art (gold by default, or nine others), moved up to the zone name "
                    .. "above it. Shift-drag moves the day and night indicator, and minimap buttons "
                    .. "follow the square edge." },
                { L.CONSOLEVARIABLES_TITLE, "A padlock keeps a CVar at your value every login, until "
                    .. "you change or unlock it. Simplified Nameplate Size is in Popular." },
                { L.MINIMAPBUTTON_TITLE, "Customize picks which modules the quick toggles offer, and "
                    .. "Menu Order sorts them by activity, category, or A to Z. Player and NPC "
                    .. "Nameplates are in a new Nameplates group, and the button drags anywhere around "
                    .. "the minimap." },
                { L.PLAYERNAMEPLATES_TITLE, "Names Only in Dungeons (off by default) hides friendly "
                    .. "players' health bars in dungeons and raids, where Blizzard draws their plates." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.WHISPERWINDOW_TITLE, "On a short chat window, the Chat Button no longer hides under "
                    .. "the speech bubble. Buttons that don't fit go in the speech bubble's menu, which "
                    .. "glows with waiting whispers, and the Chat Button now sits above Chat Copy's. "
                    .. "Thanks to ryansouza." },
            } },
        },
    },
    {
        version = "1.3.1",
        date = "2026-11-09",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.ERRORCATCHER_TITLE, "A Sound option (off by default) plays one of Blizzard's alerts, "
                    .. "like Raid Warning or a war horn, when an error is caught. Thanks to cyberox." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.WHISPERWINDOW_TITLE, "Its settings page no longer errors while another addon hides "
                    .. "the chat buttons. Thanks to cyberox." },
            } },
        },
    },
    {
        version = "1.3.0",
        date = "2026-11-09",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.TARGETMARKERS_TITLE, "A new module, off by default. Hold a key for a ring of raid "
                    .. "icons at your mouse, like the ping wheel, and let go on one to mark your target "
                    .. "(the middle clears it). Hold Shift as you let go for a world marker. Set the key "
                    .. "in Key Bindings under Forever++. Works in combat." },
                { L.LOCALTIME_TITLE, "A new module, on by default. While the clock's Use Local Time is "
                    .. "on, the calendar, guild events, and auction mail show your own time instead of "
                    .. "the realm's." },
                { L.BUFFTIMERS_TITLE, "Hide Tracking Buffs (off by default) keeps Find Herbs, Find "
                    .. "Minerals, and other tracking off the buff bar." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.TALENTPLANNER_TITLE, "Talents a little off their row no longer ask for points they "
                    .. "don't need (Affliction showed 5 and 305)." },
                { L.TALENTPLANNER_TITLE, "The plan's tooltip shows in full the first time you point at "
                    .. "a talent." },
                { L.NPCNAMEPLATES_TITLE, "On name-only plates, a raid icon sits beside the name instead "
                    .. "of far off to the side. Player Nameplates too." },
                { L.PLAYERNAMEPLATES_TITLE, "The level beside a player's name now counts when centering "
                    .. "the name." },
            } },
        },
    },
    {
        version = "1.2.1",
        date = "2026-11-07",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.TOOLTIPS_TITLE, "Quest Lines hides the quest lines (a quest's name and its "
                    .. "objectives) on player and NPC tooltips, or on objects such as chests too. "
                    .. "Quest lines still show until you pick it. Thanks to cyberox." },
                { L.WORLDMAP_TITLE, "Quick checkboxes in the world map's filter menu for Dungeons, "
                    .. "Raids, Flight Masters, Boats and Zeppelins, Unexplored Areas, and Zone Info." },
                { L.WORLDMAP_TITLE, "Forever's new dungeons: The Drowned City, Blackmaw Hold, and "
                    .. "The Shaper's Terrace on the map, and with Krol'dok Stronghold and Alcaz "
                    .. "Prison in their zones' info." },
                "Other addons can read more through ForeverPlusPlusAPI.v1: your talent trees "
                    .. "(GetTalentTabs), any herb, vein, chest, or fishing pool by name "
                    .. "(GetWorldNodeInfo, GetFishingPoolByObject), your profession skills "
                    .. "(GetProfessionSkill), every flight timed (GetFlightTimes), the flight points "
                    .. "you've learned (GetKnownFlightPoints), what each Gathering Map node has given "
                    .. "(loot), and callbacks for each gather and each flight (GATHERED, "
                    .. "FLIGHT_STARTED, FLIGHT_ENDED). GetModuleInfo says when a module is locked.",
            } },
            { L.CHANGELOG_FIXED, {
                { L.WHISPERWINDOW_TITLE, "The Chat Button follows Blizzard's chat buttons when another "
                    .. "addon moves them, and Settings says when another addon hides them, so the "
                    .. "button can't show. The same for Chat Copy's button." },
                { L.GATHERINGMAP_TITLE, "A shared string can't bring colors, textures, or links into "
                    .. "node names." },
                { L.WORLDMAP_TITLE, "Ley Lines no longer finishes reading a cast after being turned "
                    .. "off." },
                { L.WORLDMAP_TITLE, "Blackrock Mountain's tooltip lists only the dungeons or raids "
                    .. "that are turned on, and its icon is the raid one while only Raids is on." },
                { L.AUTOSCREENSHOT_TITLE, "No longer takes a shot it started after being turned off, "
                    .. "and no longer takes one at Neutral reputation (Friendly and up, as it says)." },
                { L.AUTOWEAPONBUFF_TITLE, "An item it learned in play can no longer end up counted as "
                    .. "fitting every weapon." },
                { L.MOVABLEWINDOWS_TITLE, "Turning it off puts back how Blizzard kept each window on "
                    .. "the screen." },
                { L.CHANGELOG_COMMANDS, "/fpp toggle on a locked module says it's off, and the About "
                    .. "page doesn't count one as on." },
                "The public API lists every dungeon and raid, and a callback that registers another "
                    .. "one no longer upsets the rest.",
            } },
        },
    },
    {
        version = "1.2.0",
        date = "2026-11-07",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.GATHERINGMAP_TITLE, "A new module, on by default. It remembers every herb, vein, "
                    .. "treasure chest, and fishing pool you gather, for all your characters, and "
                    .. "shows them on the world map and the minimap as the icon of what they give. "
                    .. "Near you on the minimap a node is an empty ring the game's own tracking dot "
                    .. "shows inside when it's up. One you just gathered is a ring on the minimap and "
                    .. "faded on the world map, and one your skill is too low for is gray. Its page "
                    .. "in Settings shows or hides each node for each character and map, and Export "
                    .. "and Import share nodes as a line of text." },
                { L.APPEARANCEICONS_TITLE, "A new module, on by default. Gear whose appearance you "
                    .. "haven't collected gets Blizzard's transmogrifier icon in a corner, in your bags "
                    .. "and bank, at merchants, in the auction house, and in loot, and so does a "
                    .. "recipe that makes it." },
                { L.BUFFTIMERS_TITLE, "Sort Buffs (off by default) orders your buffs by time left, the "
                    .. "next to run out on the left or right." },
                { L.ALREADYKNOWN_TITLE, "Corner, Check Size, and Padding for the green check." },
                { L.SPELLRANKS_TITLE, "Corner, Badge Size, and Padding for the warning badge." },
                { L.MINIMAPBUTTON_TITLE, "A Gathering group in its quick toggles, with Gathering Map "
                    .. "and the kinds it shows (herbs, ore, and fishing pools only with the "
                    .. "profession)." },
                { L.ADDONSLIST_TITLE, "A Chat Messages checkbox, to stop it saying in chat that a set "
                    .. "was saved or is missing addons." },
                "Other addons can read Gathering Map's nodes through ForeverPlusPlusAPI.v1 "
                    .. "(GetGatheringMaps, GetGatheringNodes, and the GATHERING_NODES_UPDATED callback).",
            } },
            { L.CHANGELOG_CHANGED, {
                { L.MINIMAPNODEICONS_TITLE, "Turned off for now. Since the game's update of November "
                    .. "7, the minimap only says what's under your own mouse, so the module can't find "
                    .. "the dots, and the same goes for every addon that works this way. It shows a "
                    .. "padlock and a red name in the Modules list, and its settings say why. It comes "
                    .. "back if a later update fixes this, or will be removed. Gathering Map still "
                    .. "remembers the nodes you gather." },
                { L.DEBUG, "Its tools and every module's debug options are on a Debug page of their "
                    .. "own in the Settings sidebar again, while it's on." },
                { L.UPGRADEARROWS_TITLE, "The arrow is 18 pixels by default instead of 20, and keeps "
                    .. "in proportion to the icon it's on. A size you picked stays." },
                { L.ALREADYKNOWN_TITLE, "The check is 18 pixels by default instead of 14, and keeps "
                    .. "in proportion to the icon it's on." },
                { L.SPELLRANKS_TITLE, "The badge is 18 pixels by default instead of 16, and keeps in "
                    .. "proportion to the button it's on." },
                { L.QUESTNAMEPLATES_TITLE, "The quest icon grows and shrinks with the game's "
                    .. "nameplate size, and Size is 90% by default instead of 100%. A size you picked "
                    .. "stays." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.UPGRADEARROWS_TITLE, "With a two-hander on, a one-hander or off hand is judged "
                    .. "together with the best item in your bags for the other hand, as the game's own "
                    .. "comparison does, instead of on its own (a cutlass showed +1898%). With Show "
                    .. "Scores on, the tooltip says which item it was paired with." },
                { L.UPGRADEARROWS_TITLE, "Higher Level Gear marks gear you're a few levels too low "
                    .. "for again." },
                { L.UPGRADEARROWS_TITLE, "With Show Scores on, gear you wear shows its own score too, "
                    .. "and scores and percentages show two decimals." },
                { L.SPELLRANKS_TITLE, "A spell the game says is the highest rank you know is never "
                    .. "marked, such as one that shares its name with another spell." },
            } },
        },
    },
    {
        version = "1.1.0",
        date = "2026-11-06",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.CONSOLEVARIABLES_TITLE, "A Popular group of the console variables players look "
                    .. "for, under plain names, such as Max Camera Distance, Screen Glow, and "
                    .. "Nameplate Range." },
                { L.CONSOLEVARIABLES_TITLE, "Star a console variable to keep it in Favorites." },
                { L.CONSOLEVARIABLES_TITLE, "When the game won't take a value (past its range), chat "
                    .. "says what it kept and the box flashes red." },
                { L.ITEMTOOLTIPS_TITLE, "Compare Crafted Gear: a recipe in your bags that makes gear "
                    .. "compares it with what you wear. On by default." },
                { L.PROFILER_TITLE, "A module folds open to show its time by source: each event, "
                    .. "hook, and update." },
                { L.PROFILER_TITLE, "Spikes: the worst frames over 16 ms, with whose call it was and "
                    .. "whether you were in combat." },
                { L.PROFILER_TITLE, "Copy gives the results as one line for a bug report. A bar "
                    .. "shows each module's share, and memory shows how fast it grew." },
                { L.UPGRADEARROWS_TITLE, "Gear for Later: with Higher Level Gear on, upgrades you "
                    .. "can't wear yet get a gray arrow, and the tooltip says at what level." },
                { L.CURRENCYBAR_TITLE, "Gold per Hour, in the tooltip under Session. On by default." },
                { L.XPBARTEXT_TITLE, "Show XP per Hour puts XP per hour and time to level on the "
                    .. "bar. Off by default." },
                { L.WAYPOINTS_TITLE, "Text after the coordinates is a note shown under the arrow: "
                    .. "/way 45 67 Hogger." },
                { L.WAYPOINTS_TITLE, "/way share puts your map pin's link in the chat box." },
                { L.CHATCOPY_TITLE, "A Select All button, ready for Ctrl+C." },
                { L.PLAYERNAMEPLATES_TITLE, "Level Frame puts the level in a square or round badge, "
                    .. "and Level Size sets its size. Off by default." },
                { L.NPCNAMEPLATES_TITLE, "Level Frame puts the level in a square or round badge, and "
                    .. "Level Size sets its size. Off by default." },
                { L.PLAYERNAMEPLATES_TITLE, "Health Bar replaces Health Bar When Hurt and adds Never, "
                    .. "to hide the bar even in combat. Your choice carries over." },
                { L.NPCNAMEPLATES_TITLE, "Health Bar replaces Health Bar When Hurt and adds Never, to "
                    .. "hide the bar even in combat. Your choice carries over." },
                { L.PLAYERNAMEPLATES_TITLE, "Icon Size sizes the class, group, friend, and recent ally "
                    .. "icons apart from the name. If you changed Name Size, the icons stay as they "
                    .. "were." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.PLAYERNAMEPLATES_TITLE, "The gap between the name, level, and icons grows with "
                    .. "the name." },
                { L.NPCNAMEPLATES_TITLE, "The gap between the name, level, and icons grows with the "
                    .. "name." },
                { L.PLAYERNAMEPLATES_TITLE, "The three Class Icon styles are now about the same size." },
                { L.CONSOLEVARIABLES_TITLE, "A note at the top says 0 is usually off and 1 on, and "
                    .. "tooltips say when a value can be something else." },
                { L.CONSOLEVARIABLES_TITLE, "Opens on Favorites, or Popular until you star one, and "
                    .. "search looks through All." },
                { L.UPGRADEARROWS_TITLE, "The talent tree you pick is saved per character, so alts "
                    .. "aren't judged by another character's tree. The first character you log in "
                    .. "with keeps your current pick." },
                { L.WAYPOINTS_TITLE, "You arrive within 10 yards instead of 5, and Clear Pin on "
                    .. "Arrival is on by default." },
                { L.GATHERINGTRACKING_TITLE, "Changing Track applies at once, and Swap Between Both "
                    .. "shows only when Track is set to both." },
                { L.AUTOSELLJUNK_TITLE, "Says in chat when the buyback list is full and junk was "
                    .. "left unsold." },
                { L.CHANGELOG_COMMANDS, "A module's /fpp command is listed only while the module "
                    .. "is on." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.UPGRADEARROWS_TITLE, "Arrows and scores now update after a level-up." },
                { L.MACROS_TITLE, "Turning Smart Buff off and on in combat no longer deletes its "
                    .. "macro or empties its action bar slots." },
                { L.SOCIALBUTTON_TITLE, "Turning it off and on no longer adds an extra hook each "
                    .. "time." },
                { L.CHANGELOG_SETTINGS, "A checkbox for one of the game's settings, clicked in "
                    .. "combat, keeps your pick and applies it once combat ends." },
                { L.WORLDMAP_TITLE, "Points of Interest listens only to your own casts, and only "
                    .. "while ley lines are shown." },
                { L.TALENTPLANNER_TITLE, "Rows no longer ask for impossible point totals (a hunter's "
                    .. "Survival row 2 asked for 300)." },
            } },
        },
    },
    {
        version = "1.0.2",
        date = "2026-11-05",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.DRUIDMANABAR_TITLE, "A new module for druids: your mana in a light blue bar "
                    .. "on the player frame, under your energy or rage, while in Cat or Bear Form. "
                    .. "Show in Every Form keeps it there in caster form too. On by default." },
                { L.TOOLTIPS_TITLE, "Friends List colors friends' tooltips in the friends list: "
                    .. "name and class by class, level by difficulty, and side red or blue. On by "
                    .. "default." },
            } },
        },
    },
    {
        version = "1.0.1",
        date = "2026-11-05",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.ITEMTOOLTIPS_TITLE, "Hide on Junk leaves auction prices off gray items. Off "
                    .. "by default." },
                { L.PLAYERNAMEPLATES_TITLE, "Dim Other Players fades players outside your group, "
                    .. "guild, friends, and recent allies, so NPCs stand out. Your target stays "
                    .. "bright. On by default, at 30%." },
                { L.PLAYERNAMEPLATES_TITLE, "Lighter Rogue Yellow, so rogues don't look like "
                    .. "neutral NPCs. Off by default." },
                { L.PLAYERNAMEPLATES_TITLE, "Class Icon before or after a player's name: ringed, "
                    .. "round, or square, next to the name or past the level. Off by default." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.CHANGELOG_SETTINGS, "An option that can't work with another says so, with a "
                    .. "button to the other one, such as Movable Windows' Reset Key matching its "
                    .. "Move Key." },
                { L.CHANGELOG_SETTINGS, "A module with its own page (Console Variables, "
                    .. "Profiler, Upgrade Arrows) notes that the page shows or goes away once you "
                    .. "pick another page." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.MOVABLEWINDOWS_TITLE, "More windows move: Settings, Friends, the group "
                    .. "finder, currencies, flight maps, chat channels and settings, guild ranks, "
                    .. "quest details, Help, the Escape menu, the zone map (by its tab), and the "
                    .. "world map when it isn't maximized. Grab a window anywhere that isn't a "
                    .. "button or a list." },
                { L.QUESTNAMEPLATES_TITLE, "Quest icons no longer overlap the gold elite dragon "
                    .. "on the left side of a nameplate." },
            } },
        },
    },
    {
        version = "1.0.0",
        date = "2026-11-04",
        sections = {
            { L.CHANGELOG_ADDED, {
                "Forever++'s first full release for WoW: Forever, with everything from the "
                    .. "betas and the additions below. Thanks to everyone who tested it.",
                { L.CLASSCOLORS_TITLE, "When Blizzard's nameplates don't show players in their "
                    .. "class color, its settings say so, with a Turn On button for each of "
                    .. "Blizzard's settings: friendly players' health bars, enemy players' health "
                    .. "bars, and friendly players' names. The names line doesn't show while "
                    .. "Player Nameplates is on, since that draws its own names." },
                { L.DEBUG, "New Testing tools that show a module with made-up data, for seeing "
                    .. "or recording it without what it waits for: Flight Timer's Test Flight (the "
                    .. "bar counting down), Combat Alert's Test Alerts, Chat Levels' Test Chat "
                    .. "(made-up trade chat with levels and class colors), and Quest Nameplates' "
                    .. "Test Quest Icons (progress on every creature's nameplate)." },
                { L.MOVABLEWINDOWS_TITLE, "A new module that lets you hold the move key (Shift "
                    .. "by default) and drag Blizzard's windows, like your character, spellbook, "
                    .. "professions, friends, and bags, to put them where you want. Remember "
                    .. "Position keeps them there always, until you log out or reload, or never, "
                    .. "and Reset puts every window back. Ctrl+Right-click a window to put just "
                    .. "that one back; the click and key are options too. Off by default." },
                { L.QUESTNAMEPLATES_TITLE, "While Blizzard's enemy nameplates are off, its "
                    .. "settings say so, with a Turn On button, since quest icons need them." },
                { L.WORLDMAP_TITLE, "Coordinates has Player Coordinates, Cursor Coordinates, "
                    .. "and Tenths checkboxes. They're Blizzard's own settings, so changing one "
                    .. "here changes it in Blizzard's Interface options too. They replace the "
                    .. "\"Blizzard's map coordinates are off\" line." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.CHANGELOG_SETTINGS, "A setting you pick stays yours, even when it's the same "
                    .. "as the default. If a later version changes that default, your choice is "
                    .. "kept. Only the undo arrow, Defaults, or /fpp reset puts it back, and after "
                    .. "that you get the new default." },
                { L.CHANGELOG_SETTINGS, "A \"Blizzard's ... is off\" line with a Turn On button "
                    .. "no longer shows on a client that doesn't have that setting, and its tooltip "
                    .. "says only what doesn't work, since the button turns it on." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.CHANGELOG_SETTINGS, "Turning on a module with a page of its own (Debug, "
                    .. "Console Variables, Profiler, Upgrade Arrows) no longer makes Blizzard's "
                    .. "Social options fail with an action blocked (C_Discord.IsUserOAuthed). Its "
                    .. "page shows in the sidebar the next time you pick a Forever++ page." },
                "Edit Mode's settings box for Forever++'s frames is wide enough for the scale "
                    .. "slider's value, with room on both sides.",
                "Picking one of Forever++'s frames in Edit Mode during combat no longer gets an "
                    .. "action blocked (PlayerFrame:SetClampRectInsets()) or leaves Blizzard's Edit "
                    .. "Mode open to later errors.",
                { L.MINIMAPNODEICONS_TITLE, "Forever's own kinds of herbs and veins, like Poor "
                    .. "Copper Vein, get the icon of the one they're named after (Copper Vein) "
                    .. "right away, and a node it doesn't know learns its icon when you gather it, "
                    .. "which didn't work before." },
            } },
        },
    },
    {
        version = "1.0.0-beta.2",
        date = "2026-11-04",
        sections = {
            { L.CHANGELOG_ADDED, {
                "Other addons can read what Forever++ knows through ForeverPlusPlusAPI.v1: "
                    .. "auction prices, what disenchanting an item gives and is worth, Upgrade "
                    .. "Arrows' scores, flight times, the class, level, race, and guild of players "
                    .. "it has seen, class and level colors, dungeon and raid levels, gathering "
                    .. "skills, and each module with its options. They can set and clear the map "
                    .. "pin, and get callbacks when these change.",
            } },
        },
    },
    {
        version = "1.0.0-beta.1",
        date = "2026-11-02",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.CHATLEVELS_TITLE, "A new module that shows each player's level before their "
                    .. "name in chat, colored like a quest of that level. Forever++ remembers "
                    .. "players you group with, your guild and friends, your /who results, and "
                    .. "players you see nearby, so the level shows for players far away too. Off "
                    .. "by default." },
                { L.CLASSCOLORS_TITLE, "The new Offline Friends option (on by default) colors "
                    .. "offline friends in the friends list by the class Forever++ last saw them "
                    .. "as." },
                { L.GEARPROBE_TITLE, "A new Run button under Testing in the Debug module's "
                    .. "settings (and /fpp gearprobe) that saves what the client says about your "
                    .. "gear, its item comparison, your talents, and your stats, for the "
                    .. "developers." },
                { L.ITEMTOOLTIPS_TITLE, "The new Disenchant line (off by default) shows what "
                    .. "disenchanting green, blue, and purple gear gives on average, priced from "
                    .. "Auction Prices while that's on, or else the material it most likely "
                    .. "gives. Hold Shift for every outcome and its chance." },
                { L.ITEMTOOLTIPS_TITLE, "The new Color Stats option (on by default) shows each "
                    .. "stat on gear in its own color, including Equip: bonuses like hit and "
                    .. "spell power." },
                { L.ITEMTOOLTIPS_TITLE, "Auction Prices can use Auctionator's prices instead of "
                    .. "scanning: turn on Use Auctionator's Prices. Your own saved prices are "
                    .. "kept for when you turn it off." },
                { L.MACROS_TITLE, "A new module that makes macros shared by your characters, "
                    .. "each with its own checkbox, and deletes them when they're turned off. The "
                    .. "first is Smart Buff: it casts the buff your friendly target (or you) "
                    .. "should get from you at the best rank you know, skips buffs they already "
                    .. "have or a stronger one, buffs you instead when they can't get anything "
                    .. "from you and says why, and warns in combat when it can't change to fit a "
                    .. "new target. Off by default." },
                { L.MINIMAPBUTTON_TITLE, "The new Swap Clicks option (on by default) opens the "
                    .. "quick toggles with a click and settings with a right-click, and Error "
                    .. "Keys on Left-Click picks which click the error keys go on. Menu Side "
                    .. "opens the quick toggles to the left or right of the cursor." },
                { L.UPGRADEARROWS_TITLE, "A new module that puts Blizzard's green arrow on gear "
                    .. "that beats what you wear, judged by stat weights for your class and main "
                    .. "talent tree (or one you pick, with a Feral Bear profile for Druids). It "
                    .. "marks your bags and bank, merchants, loot and loot rolls, the best quest "
                    .. "reward, and the auction house, each with its own checkbox. A ring is "
                    .. "judged against your weaker ring and a two-hander against both hands. "
                    .. "Pick the arrow's corner, size, and padding, and show the percentage beside "
                    .. "it or in the tooltip. Options show every item's score, mark worse gear "
                    .. "with a red arrow, judge gear up to 5 levels above yours, leave profession "
                    .. "tools and the reagent bag unmarked, and hide small differences. The "
                    .. "weights start from a template per talent tree, and the Stat Weights page "
                    .. "(/fpp weights) has a slider per stat, per profile, with Import and Export "
                    .. "of Pawn strings. Off by default." },
            } },
            { L.CHANGELOG_CHANGED, {
                "Item marks, tints, and tooltip lines do much less work, so bags open more "
                    .. "smoothly while leveling.",
                { L.AUTOSTOW_TITLE, "Also puts away weapons you draw yourself, once they've been "
                    .. "out for the Delay. Pressing Sheath starts the Delay again." },
                { L.AUTOWEAPONBUFF_TITLE, "Using a stone, oil, poison, or lure from an action "
                    .. "bar puts it straight on your weapon too. Not in combat." },
                { L.CHATCOPY_TITLE, "The window looks like Forever++'s other windows." },
                { L.ITEMTOOLTIPS_TITLE, "Sell Price also shows on quest reward tooltips, so you "
                    .. "can see what each choice sells for." },
                { L.MINIMAPNODEICONS_TITLE, "Costs much less while you play: it checks the "
                    .. "minimap about once a second instead of ten times, and does nothing while "
                    .. "Find Herbs and Find Minerals are off. A new dot may take a moment longer "
                    .. "to get its icon." },
                { L.PROFILER_TITLE, "Also times work modules put off for a moment, like "
                    .. "redrawing bag marks." },
                { L.QUESTTRACKER_TITLE, "The background is a little darker by default, 40% "
                    .. "instead of 30%, unless you set its Opacity yourself." },
                { L.CHANGELOG_SETTINGS, "A module's warnings and limits sit in a gray line under "
                    .. "its description on the Modules page." },
                { L.CHANGELOG_SETTINGS, "Option names on the Modules page have more room, so "
                    .. "they wrap less, and NEW labels sit just after the checkbox." },
                { L.CHANGELOG_SETTINGS, "Console Variables, Profiler, and Debug are modules "
                    .. "under a new Tools category, off by default (on in Developer's Defaults). "
                    .. "Debug's options and buttons are in its own settings on the Modules page. "
                    .. "Turned off, a tool's page and commands go away, and Debug's options go "
                    .. "back to their defaults." },
                { L.WHISPERWINDOW_TITLE, "Shows the guild of the player you're talking to, and "
                    .. "their level, race, and class from when Forever++ last saw them." },
            } },
            { L.CHANGELOG_FIXED, {
                "An error in one module no longer breaks the Blizzard window or tooltip it "
                    .. "hooks, or other modules' changes to it.",
                "Marks, tints, and arrows on an open loot window show as soon as you turn their "
                    .. "module on.",
                "The buttons Forever++ adds beside the chat window sit below Blizzard's voice chat "
                    .. "Deafen and Mute buttons instead of on top of them.",
                "Updating from 0.8 puts Blizzard's map coordinate settings back the way you had "
                    .. "them, and gives the Quest Tracker's background and the waypoint arrow "
                    .. "today's defaults if you never changed them.",
                "Forever++'s chat messages start with the chat timestamp while timestamps are "
                    .. "on, like the game's own lines.",
                { L.ALREADYKNOWN_TITLE, "Items on a vendor's Buyback tab no longer get the marks "
                    .. "of the vendor's own items." },
                { L.ALREADYKNOWN_TITLE, "Mail in the inbox and open letters get marks again "
                    .. "after a game update broke them." },
                { L.AUTOSCREENSHOT_TITLE, "Reaching Neutral with a faction counts as a step up and "
                    .. "takes a screenshot." },
                { L.AUTOSTOW_TITLE, "No longer draws your ranged weapon when it meant to put "
                    .. "your melee weapon away." },
                { L.CHATCOPY_TITLE, "Turning Click Timestamps off no longer brings back chat lines "
                    .. "that had faded out." },
                { L.CHATFONT_TITLE, "Turning the module off gives the Communities and GM chat "
                    .. "windows their font back too." },
                { L.CHANGELOG_COMMANDS, "/fpp reset turns every module off before it wipes the "
                    .. "settings, so game settings a module changed go back to your own. In "
                    .. "combat, it waits until combat ends." },
                { L.CHANGELOG_COMMANDS, "A /fpp command whose module is off says so in chat "
                    .. "instead of opening Settings." },
                { L.FISHINGCAST_TITLE, "Changing Louder Bobber while the module is off no longer "
                    .. "changes your sound volumes." },
                { L.FLIGHTTIMER_TITLE, "Bag items and action buttons no longer get a Flight Time "
                    .. "line while the old flight map is open." },
                { L.GATHERINGTRACKING_TITLE, "Find Minerals or Find Herbs comes back on after "
                    .. "dying again: it keeps trying for a few seconds after you come back to "
                    .. "life." },
                { L.HIDEBETAFEEDBACK_TITLE, "Turning the module off always brings the feedback "
                    .. "button back." },
                { L.ITEMTOOLTIPS_TITLE, "The Auction Prices scan no longer spins forever when the "
                    .. "auction house stops answering: it asks again, then finishes with the "
                    .. "prices it has." },
                { L.ITEMTOOLTIPS_TITLE, "An auction price over 214,748 gold no longer causes an "
                    .. "error when it's saved." },
                { L.ITEMTOOLTIPS_TITLE, "The lines stay above Forever's \"Press F6\" line on items "
                    .. "like junkboxes." },
                { L.PERSISTENTCHAT_TITLE, "Chat no longer starts fading again after you leave it "
                    .. "with a gamepad." },
                { L.QUESTTRACKER_TITLE, "Turning the module on or off keeps the text size you "
                    .. "set in Edit Mode." },
                { L.CHANGELOG_SETTINGS, "The About page lists the commands of the modules that "
                    .. "are on now, not the ones that were on when it first opened." },
                { L.CHANGELOG_SETTINGS, "The About page's command list scrolls, and a long "
                    .. "description wraps instead of running off the edge." },
                { L.SOCIALBUTTON_TITLE, "Text to Speech and voice chat alerts no longer sit on top "
                    .. "of the chat buttons." },
                { L.SPELLRANKS_TITLE, "Spells in macros on your action bars get the right "
                    .. "badge." },
                { L.SPELLRANKS_TITLE, "The line about action bar spells with a higher rank shows "
                    .. "only after you learn a spell or level up, not at every login." },
                { L.SPELLRANKS_TITLE, "The warning badge sits fully inside the button's corner, "
                    .. "above its icon, border, and cooldown." },
                { L.TOOLTIPS_TITLE, "Class Color colors the class name on Russian, Korean, and "
                    .. "Chinese clients too." },
                { L.WAYPOINTS_TITLE, "The arrow sits a little lower by default and always stays "
                    .. "inside the game window. If you moved it in Edit Mode, it stays where you "
                    .. "put it." },
                { L.WHISPERWINDOW_TITLE, "A whisper you start by a player's name without their "
                    .. "surname goes to your conversation with them, and Hide Whispers in Chat "
                    .. "no longer leaves a whisper tab empty." },
                { L.WORLDMAP_TITLE, "Points of Interest no longer marks a ley line in the wrong "
                    .. "place while an older ley line buff is still on you." },
                { L.WORLDMAP_TITLE, "Unexplored Areas no longer draws straight lines over the "
                    .. "edges of explored areas." },
            } },
        },
    },
    {
        version = "0.9.0",
        date = "2026-10-14",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.ADDONSLIST_TITLE, "The new AddOn Sets option (off by default) adds a Sets "
                    .. "dropdown beside Disable All, to save which addons are on under a name and "
                    .. "turn that set back on later." },
                { L.AUTODECLINE_TITLE, "The new Guild Invites and Guild Charters options (off "
                    .. "by default) turn down guild invites and requests to sign a guild charter, "
                    .. "even from friends and guildmates." },
                { L.COMPREHENDSCROLLS_TITLE, "A new module for Mages: right-click a scroll you "
                    .. "read with Comprehension in your bags to cast Comprehend Scroll on it, "
                    .. "without opening the spellbook. Not in combat. On by default; it does "
                    .. "nothing for characters without the spell." },
                { L.COMBATALERT_TITLE, "The new Play Sound option (off by default) plays the "
                    .. "raid warning sound as you enter combat and a soft chime as you leave, for "
                    .. "when you're looking somewhere else." },
                { L.FISHINGCAST_TITLE, "The new Louder Bobber option (off by default) turns sound "
                    .. "effects up and music down while you fish, so the splash is easy to hear, "
                    .. "and puts your own volumes back after you stop, even after a reload or "
                    .. "disconnect mid-cast." },
                { L.ITEMTOOLTIPS_TITLE, "The new Repair Cost line (off by default) shows what "
                    .. "repairing damaged gear costs, on gear you wear or carry, without a "
                    .. "merchant's repair cursor." },
                { L.FLIGHTTIMER_TITLE, "The new Sound on Landing option (off by default) plays "
                    .. "the ready check sound a few seconds before you land, on a flight you've "
                    .. "taken before, so you can tab out on long flights." },
                { L.FOREVERQUESTICONS_TITLE, "The new Quest Details option (on by default) puts the "
                    .. "icon after the quest's name at the top of its details, in the quest window "
                    .. "and on the map." },
                { L.MINIMAPNODEICONS_TITLE, "A new module that puts the herb's or ore's own icon "
                    .. "on each tracking dot on the minimap while Find Herbs or Find Minerals is "
                    .. "on. Off by default. Its Tint Unusable option (off by default) turns an icon "
                    .. "red while your skill is too low to gather it, and Gray Out Trivial (off by "
                    .. "default) turns it gray once gathering it no longer raises your skill." },
                { L.NPCNAMEPLATES_TITLE, "The new Skip Pets, Skip Totems, and Skip Companions "
                    .. "options (off by default) leave players' pets and minions, totems, or "
                    .. "companions with Blizzard's own nameplate instead of a name and title." },
                { L.PROFILER_TITLE, "A new page in Settings (/fpp profile) that records how "
                    .. "much CPU each module takes, heaviest first, beside Forever++'s total CPU "
                    .. "and memory. A module made of parts folds open to show what each part "
                    .. "takes. Nothing is timed until you press Record." },
                { L.QUESTLEVELS_TITLE, "A new module that shows a quest's level before its name, "
                    .. "like the quest log's [12], in a quest giver's list and at the top of the "
                    .. "quest's details. On by default. Its Color by Difficulty option (off by "
                    .. "default) colors the level gray through red by how it compares with yours." },
                { L.QUESTTRACKER_TITLE, "The new Current Zone Only option (off by default) tracks "
                    .. "only the quests of the zone you're in, and tracks the others again when you "
                    .. "get there. The quest your map follows always shows." },
                { L.TALENTPLANNER_TITLE, "The new Level-Up Reminder option (off by default) says "
                    .. "in chat which talent your plan takes next when you gain a talent point." },
                { L.TOOLTIPS_TITLE, "The new Hide Health Bar option (off by default) hides the "
                    .. "green health bar under player and NPC tooltips." },
                { L.UNUSABLEITEMSTINT_TITLE, "The new Auction House and Loot options (off by "
                    .. "default) tint red the items you can't use in the auction house's search "
                    .. "results, and in the loot window and on loot rolls." },
                { L.WAYLAIDCRATES_TITLE, "A new module for filling Waylaid Crates. Its Waylaid "
                    .. "Crates entry in the auction house's categories lists every item your crates "
                    .. "still need, less what's already in your bags and bank." },
                { L.WAYPOINTS_TITLE, "The new Follow Selected Quest option (on by default) points "
                    .. "the arrow to the quest selected on the map instead of your map pin, and "
                    .. "back to the pin when no quest is selected. Its Show Quest Name option (on "
                    .. "by default) shows the quest's name under the distance." },
                { L.WAYPOINTS_TITLE, "The new Point to Corpse option (on by default) points the "
                    .. "arrow to your corpse while you're a ghost, ahead of a quest or your map "
                    .. "pin, and back to them once you're alive." },
                { L.WAYPOINTS_TITLE, "The new Clear Pin on Arrival option (off by default) takes "
                    .. "your map pin away once you reach it." },
                { L.WHISPERWINDOW_TITLE, "A new module that keeps whispers in a messenger "
                    .. "window of their own: your conversations on the left with unread counts, "
                    .. "and the one you pick on the right with who they are and a box to reply in. "
                    .. "Battle.net whispers and the ones you send from chat go there too, saved "
                    .. "for each character. Open it with /fpp whispers or the button beside the "
                    .. "chat window, which pulses while whispers wait. Off by default." },
                { L.WORLDMAP_TITLE, "Points of Interest's new Ley Line Icon option (Portal by "
                    .. "default) draws ley lines as the blue swirl the minimap shows for one, or "
                    .. "as the purple orb they were before." },
                { L.XPBARTEXT_TITLE, "The new Fill Bar with Ready Quests option (on by default) fills the "
                    .. "experience bar on from your XP in green with what your quests ready to turn "
                    .. "in will give, like rested XP." },
                { L.XPBARTEXT_TITLE, "The new Detailed Tooltip option (on by default) adds to the "
                    .. "bar's tooltip the XP left to level, your rested XP, the XP of your quests, "
                    .. "and your XP per hour and time to level since you logged in." },
                { L.XPBARTEXT_TITLE, "The new Green When Quests Level You option (on by default) turns off "
                    .. "the green quest XP text shown once turning those quests in would level you." },
                { L.AUTORELEASE_TITLE, "The new Skip Key option (None by default) lets you hold "
                    .. "a key while you're dead to stay where you fell." },
                { L.CHANGELOG_SETTINGS, "An option you've changed has an undo arrow at the end of "
                    .. "its row that sets it back to its default, and its tooltip says what the "
                    .. "default is." },
                { L.CHANGELOG_SETTINGS, "The Changelog page has a By Module checkbox (on by "
                    .. "default) that groups a release's notes under their modules instead of "
                    .. "Added, Changed, and Fixed." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.AUTOGOSSIP_TITLE, "Off by default for new installs, and so is Other NPCs. "
                    .. "If you already use it, it stays as you had it." },
                { L.CHARACTERWINDOW_TITLE, "With Colored Title on, the game's own \"Level 18 "
                    .. "Mage\" line at the top of the window is hidden, since the title already "
                    .. "shows your level, and your character's background fills the empty strip it "
                    .. "sat on, with the zoom and rotate buttons and your character moved up into "
                    .. "it. Your pet's line on the pet pane stays." },
                { L.AUTOWEAPONBUFF_TITLE, "An item it doesn't know yet, or a stone on a fist "
                    .. "weapon, works from a right-click too once you've put it on that kind of "
                    .. "weapon by hand, for every character." },
                { L.QUESTTRACKER_TITLE, "Fade in Combat has a Combat Opacity slider, from 0 to "
                    .. "80%, for how faint the tracker gets in combat. It starts at 30%, as before." },
                { L.WAYLAIDCRATES_TITLE, "Item Tooltips' Waylaid Crate Costs option moved here as "
                    .. "Bundle Costs, keeping your choice." },
                { L.WORLDMAP_TITLE, "Coordinates follows Blizzard's coordinate settings under "
                    .. "Gameplay > Interface instead of its own checkboxes, which turned them back on "
                    .. "at every login." },
                { L.WORLDMAP_TITLE, "Dungeon levels come from the game's dungeon finder, and "
                    .. "Forever dungeons it lists that Forever++ didn't know get their names and "
                    .. "levels in map tooltips." },
                { L.WORLDMAP_TITLE, "Zone Info shows the game's own level range for a zone when "
                    .. "it has one. Points of Interest places flight masters where a flight "
                    .. "master's map shows them and adds ones its list lacks, and Unexplored Areas "
                    .. "adds areas its art lacks once one of your characters explores them." },
                { L.QUESTTRACKER_TITLE, "Font Size is gone: Edit Mode's Text Size sets the "
                    .. "tracker's size." },
                { L.PROFTOOLTIPS_TITLE, "On a lockbox whose tooltip already says what "
                    .. "Lockpicking it needs, colors that line instead of adding a second one, and "
                    .. "remembers the skill, so a box Forever changed shows the right number." },
                { L.CHANGELOG_SETTINGS, "The Modules page has new Character, Quests, System, and "
                    .. "Units categories, listed in alphabetical order." },
                { L.CHANGELOG_SETTINGS, "Hold Shift to Skip and Hold Shift to Watch are now Skip "
                    .. "Key and Watch Key dropdowns (Shift, Ctrl, Alt, or None), like Auto Quest's." },
                { L.CHANGELOG_SETTINGS, "Options look and read the same across modules: Item "
                    .. "Tooltips' parts each have an Enabled checkbox, sliders are shorter, buttons "
                    .. "that throw away data say Clear, and modules say when a Blizzard setting "
                    .. "they need is off." },
                { L.CHANGELOG_SETTINGS, "Forever++ saves only the settings you change, so a "
                    .. "better default reaches you, and saves talent plans and learned flight points "
                    .. "for each character. Saved auction prices take about 60% less room. "
                    .. "Everything you had carries over." },
                { L.CHANGELOG_COMMANDS, "/fpp reset asks first, and module names in /fpp match "
                    .. "their titles, such as /fpp toggle BagSlotCounter." },
                { L.CHATCOPY_TITLE, "Copies everything the chat window holds. The Lines slider is "
                    .. "gone, since a window keeps only its last 128 lines." },
                { L.CHATHISTORY_TITLE, "Lines Saved goes up to 125, about all a chat window holds." },
                { L.CHATHISTORY_TITLE, "Saves each character's chat on its own, so an alt doesn't "
                    .. "log in to another character's. The first character you log in with keeps "
                    .. "the chat saved before." },
                { L.AUTOSCREENSHOT_TITLE, "Played Time on Level Up sits under Level Up and works "
                    .. "only while Level Up is on, since it's for that screenshot." },
                { L.ALREADYKNOWN_TITLE, "The Loot option also marks known items on group loot "
                    .. "rolls, before you choose Need or Greed." },
                { L.AUTOSELLJUNK_TITLE, "Keep Everything Buyable Back sells only as much junk as "
                    .. "the buyback list has room for beside what you sold yourself, so an item "
                    .. "sold by mistake stays buyable." },
                { L.AUTOGOSSIP_TITLE, "Learns which kind of NPC an option is for from the "
                    .. "window it opens, so a banker, vendor, trainer, or flight master the game "
                    .. "marks differently is picked by its own checkbox after you pick it once." },
                { L.AUTOGOSSIP_TITLE, "Also picks an NPC's one service when its other options "
                    .. "are only small talk, so weapon masters open their training." },
                { L.BAGSLOTCOUNTER_TITLE, "The count turns orange when 4 or fewer slots are free. "
                    .. "The new Color When Low option sets that number, or turns the colors off." },
                { L.CURRENCYBAR_TITLE, "With nothing to show, it says how to track currencies "
                    .. "instead of showing an empty box." },
                { L.ERRORCATCHER_TITLE, "Says on its Settings page, instead of in chat, when "
                    .. "another addon such as BugGrabber is catching Lua errors, and leaves "
                    .. "Blizzard's error window and blocked action popup to it." },
                { L.FLIGHTTIMER_TITLE, "The flight map tooltip's Flight Time line looks like the "
                    .. "Sell Price line, with the time at the right. The new Tooltip Line option "
                    .. "puts it back on one line, white or gray." },
                { L.PROFTOOLTIPS_TITLE, "Learns herbs and veins it doesn't know, and a skill "
                    .. "Forever changed, from the game's own \"Requires Herbalism\" line, so it "
                    .. "works in any language." },
                { L.MINIMAPBUTTON_TITLE, "Shift-click it, instead of Shift-right-click, to see "
                    .. "the errors, Ctrl-click it to clear this session's, and the new Alt-click "
                    .. "clears every saved error after asking. Each key is an option: Show Errors "
                    .. "Key, Clear Session Key (once Clear Key), and Clear All Key." },
                { L.MINIMAPBUTTON_TITLE, "A tidier tooltip: the version beside the title, the "
                    .. "error counts with the number at the right (this session's in red, saved "
                    .. "ones in gold), then each click's action with its click beside it in green, "
                    .. "such as Shift-Left-Click, leaving out a key set to None." },
                { L.MINIMAPBUTTON_TITLE, "The right-click menu also turns Auto Decline, Auto "
                    .. "Dismount, Auto Gossip, Auto Release, Auto Repair, Auto Screenshot, Minimap "
                    .. "Node Icons, Movable Framerate, and Skip Cinematics on and off, grouped by "
                    .. "what you're doing (Vendors and Loot, NPCs and Quests, Out in the World, and "
                    .. "Other)." },
                { L.SHORTCHANNELNAMES_TITLE, "The Style dropdown also offers initials ([LFG] for "
                    .. "LookingForGroup) and the name without its zone ([General]), alone or after "
                    .. "the number. Number and Initials ([1. LFG]) is the new default." },
                { L.SHORTCHANNELNAMES_TITLE, "The new Guild, Party, and Raid option (on by "
                    .. "default) also shortens [Guild], [Officer], [Party], [Raid], [Raid Warning], "
                    .. "and [Instance] to [GD], [O], [P], [R], [RW], and [I]." },
                "The Error Catcher and Chat Copy windows close with Escape, like Blizzard's "
                    .. "windows.",
                "Buff Timers, Waypoints, Quest Tracker, Quest Nameplates, Player and NPC "
                    .. "Nameplates, and Already Known use less CPU: they look the same and redo "
                    .. "their work only when something changed.",
            } },
            { L.CHANGELOG_FIXED, {
                { L.XPBARTEXT_TITLE, "Blizzard's own XP text no longer shows through under ours "
                    .. "after a reload." },
                { L.CLASSCOLORS_TITLE, "Hostile NPCs' health bars are red, like their names, "
                    .. "instead of sometimes yellow or green." },
                { L.CHANGELOG_COMMANDS, "/fpp toggle on a tool, such as Self Test, says it's always "
                    .. "on, instead of that it's off." },
                { L.PROFTOOLTIPS_TITLE, "Recolors the \"Requires\" line on nodes and creatures in "
                    .. "languages that number its parts (such as \"%1$s\"), which it missed "
                    .. "before." },
                { L.CHARACTERWINDOW_TITLE, "With Side Tabs on, your level shows above your "
                    .. "character again, and your pet's on the pet pane, where the game now puts "
                    .. "them." },
                { L.CHARACTERWINDOW_TITLE, "The Skills tab shows your equipped weapons' skills in "
                    .. "green right after you log in, instead of only once you change a weapon or "
                    .. "reload." },
                { L.CHARACTERWINDOW_TITLE, "Durability bars are read again each time the window "
                    .. "opens, so they're right after you log in." },
                { L.AUTODECLINE_TITLE, "Asks for your guild's roster again once your guild is "
                    .. "known after logging in, so guildmates' duels aren't declined while Allow "
                    .. "Friends and Guild is on." },
                { L.GATHERINGTRACKING_TITLE, "After logging in, waits a few more seconds for the "
                    .. "tracking list to fill before giving up on turning tracking back on." },
                "Chat Font, Persistent Chat, Short Channel Names, and Chat Copy's Click Timestamps "
                    .. "also work in whisper windows popped out into their own tab.",
                { L.PLAYERNAMEPLATES_TITLE, "Battle.net friend icons and guildmate colors update "
                    .. "as those lists change, and names on player and NPC plates get smaller again "
                    .. "when you make nameplates smaller." },
                { L.ADDONSLIST_TITLE, "Shows which addons are on for the character picked in the "
                    .. "dropdown, or for All, instead of always for you." },
                { L.ITEMTOOLTIPS_TITLE, "Auction Prices turned on with the auction house open can "
                    .. "scan it without reopening it." },
                { L.BUFFTIMERS_TITLE, "Edit Mode's example buffs and debuffs don't keep an old "
                    .. "clock." },
                { L.CLASSCOLORS_TITLE, "Turning name backgrounds off puts back the target frame's "
                    .. "own color." },
                { L.AUTOWEAPONBUFF_TITLE, "Right-clicking a stone or oil in your bags at the guild "
                    .. "bank deposits it instead of putting it on your weapon." },
                { L.AUTODECLINE_TITLE, "Allow Friends and Guild lets party invites from "
                    .. "guildmates through even before your guild roster has loaded." },
                { L.WORLDMAP_TITLE, "Points of Interest no longer causes an error each time a "
                    .. "Skyborne casts a spell in combat. A Read Ley Line or Skysight cast in "
                    .. "combat saves its spot once combat ends." },
            } },
        },
    },
    {
        version = "0.8.4",
        date = "2026-10-11",
        sections = {
            { L.CHANGELOG_FIXED, {
                { L.ITEMTOOLTIPS_TITLE, "Waylaid Crate Costs shows each bundle's price again, "
                    .. "instead of No price, which 0.8.2 broke." },
            } },
        },
    },
    {
        version = "0.8.3",
        date = "2026-10-11",
        sections = {
            { L.CHANGELOG_FIXED, {
                { L.AUTOWEAPONBUFF_TITLE, "Right-clicking a stone, oil, poison, or lure in your "
                    .. "bags puts it on your weapon again, which 0.8.2 broke." },
            } },
        },
    },
    {
        version = "0.8.2",
        date = "2026-10-11",
        sections = {
            { L.CHANGELOG_CHANGED, {
                { L.AUTOWEAPONBUFF_TITLE, "When no equipped weapon can take the item, like a "
                    .. "weightstone with only blades, it says so in red at the top of the screen "
                    .. "instead of bringing up a cursor. On by default; turn it off with Warn When "
                    .. "No Weapon Fits." },
                { L.BUFFTIMERS_TITLE, "Show Clock has an Under 1 Minute choice, for a clock only "
                    .. "on auras about to run out." },
                { L.CHARACTERWINDOW_TITLE, "The new Equipped Weapon Skills option (on by "
                    .. "default) colors the Skills tab's bars green for the weapons you have "
                    .. "equipped, instead of blue." },
                { L.CHATHISTORY_TITLE, "No longer saves whispers, so they aren't written to your "
                    .. "saved settings file." },
                { L.CONSOLEVARIABLES_TITLE, "Laid out like the Modules page: Changed, All, and the "
                    .. "game's own categories on the left, each with how many match the search, "
                    .. "and their console variables beside it with each one's help text under its "
                    .. "name. The Changed group replaces the Changed Only checkbox." },
                { L.ITEMTOOLTIPS_TITLE, "The new Waylaid Crate Costs option shows beside each "
                    .. "bundle a Waylaid Crate takes what buying it costs at the auction house, "
                    .. "from your scanned prices. It can go under each bundle instead, or be "
                    .. "turned off." },
                { L.QUESTTRACKER_TITLE, "The new Sort by Level option (off by default) lists "
                    .. "tracked quests by level, lowest or highest first, instead of in the "
                    .. "order you tracked them. It waits for combat to end." },
                { L.CHANGELOG_SETTINGS, "The Changelog page lists the releases on the left, "
                    .. "like the Modules page, with the selected one's notes beside it in larger "
                    .. "text. Releases since the version you last saw are marked NEW, and a "
                    .. "search box shows only the changes that mention what you type." },
                { L.TALENTPLANNER_TITLE, "Counts the Legacy perk Talented: with it, plans get "
                    .. "talent points from level 5 instead of 10, still 51 at most." },
                { L.WORLDMAP_TITLE, "Points of Interest draws spirit healers as a glowing spirit "
                    .. "instead of a tombstone, so they aren't mistaken for your corpse." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.ALREADYKNOWN_TITLE, "The Tint look no longer turns white the red icons of "
                    .. "merchant items you can't use, and the bags only look up items that can be "
                    .. "known, like recipes, mounts, and pets." },
                { L.AUTODECLINE_TITLE, "A friend or guildmate you let through gets Blizzard's "
                    .. "usual invite popup again instead of one showing only their name, and a "
                    .. "declined group finder invite closes its popup too." },
                { L.AUTOSCREENSHOT_TITLE, "A second shot right after another no longer shows the "
                    .. "interface with Hide Interface on, and a shot the game never reports no "
                    .. "longer stops the ones after it." },
                { L.AUTOWEAPONBUFF_TITLE, "A window over your bags no longer has its clicks taken "
                    .. "by a stone, oil, poison, or lure under it." },
                { L.BUFFTIMERS_TITLE, "Never shows a negative time, like -1:59, on an aura about to "
                    .. "go away." },
                { L.COMMANDS_TITLE, "/rl and /clear are left to another addon that has them even "
                    .. "after you've typed a slash command, and turning one on says so in chat." },
                { L.CURRENCYBAR_TITLE, "Stays on screen on smaller screens, and Reset Position puts "
                    .. "it back where it starts." },
                { L.ERRORCATCHER_TITLE, "A link or color in an error shows as plain text in its "
                    .. "chat message, and it keeps the last 100 errors with shorter stacks, so "
                    .. "its saved file stays small." },
                { L.FLIGHTTIMER_TITLE, "Turning Bar on during a flight shows the bar for the rest "
                    .. "of it." },
                { L.HIDEBETAFEEDBACK_TITLE, "Turning it off puts the quest windows' feedback alert back "
                    .. "as it was." },
                { L.HIDEFILTERRESET_TITLE, "Turning it off gives the mouse back only to the parts "
                    .. "that had it before." },
                { L.ITEMTOOLTIPS_TITLE, "Your own auction house searches keep an item's lowest "
                    .. "price instead of the last one listed." },
                { L.PLAYERNAMEPLATES_TITLE, "A player who turns hostile, like in a duel, gets "
                    .. "Blizzard's own nameplate back, health bar and all. So does an NPC that turns "
                    .. "hostile with NPC Nameplates on." },
                { L.PLAYERNAMEPLATES_TITLE, "Puts your game settings back at login if it was turned "
                    .. "off in combat just before a reload. So do NPC Nameplates, Auto Dismount, and "
                    .. "World Map's Coordinates." },
                { L.QUESTNAMEPLATES_TITLE, "An objective that needs 100 of something shows as 37/100, "
                    .. "not 37%. Creatures that showed up during a fight get their quest icon once "
                    .. "it's over." },
                { L.RECIPECOLORS_TITLE, "Turning it off clears the tint from every recipe row, not "
                    .. "only the ones on screen." },
                { L.CHANGELOG_SETTINGS, "The Modules page no longer errors when it opens on a "
                    .. "module marked NEW." },
                { L.CHANGELOG_SETTINGS, "Recommended Defaults and Developer's Defaults keep where you "
                    .. "moved things and their size in Edit Mode, and reset only the options." },
                { L.SHORTCHANNELNAMES_TITLE, "Turning it off gives channels already in chat their full "
                    .. "names again." },
                { L.SOCIALBUTTON_TITLE, "Turning it off no longer leaves Chat Copy's button above "
                    .. "the chat window." },
                { L.TALENTPLANNER_TITLE, "Refuses a shared plan with more than 51 points, which could "
                    .. "freeze the game, and a shared plan's name can't carry colors, icons, or "
                    .. "links." },
                { L.UNUSABLEITEMSTINT_TITLE, "No longer tints recipes you can learn because of the "
                    .. "item they make, such as plans for mail armor or for gear above your level." },
                { L.WAYPOINTS_TITLE, "/way is left to TomTom or another addon that has it even "
                    .. "after you've typed a slash command, and turning Waypoints on says so in "
                    .. "chat." },
                { L.WORLDMAP_TITLE, "Zone Info shows herb and ore names in your language the first "
                    .. "time, instead of in English until the map changed." },
            } },
        },
    },
    {
        version = "0.8.1",
        date = "2026-10-10",
        sections = {
            { L.CHANGELOG_FIXED, {
                { L.AUTOWEAPONBUFF_TITLE, "Puts the buff on your weapon again, since Forever "
                    .. "blocks the way it did before. Right-click a sharpening stone, weightstone, "
                    .. "oil, poison, or fishing lure in your bags and it goes straight onto your "
                    .. "weapon, main hand first as before. Not in combat, when the bags work as usual." },
                { L.CHANGELOG_SETTINGS, "Reset Seen Version on the Debug page goes back to the "
                    .. "release before the one you have, so it marks what changed in this release "
                    .. "instead of nothing." },
            } },
        },
    },
    {
        version = "0.8.0",
        date = "2026-10-10",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.TALENTPLANNER_TITLE, "New, on by default, in Interface: a Plan Talents "
                    .. "button on the talent window. Place talents freely without learning them, "
                    .. "in order, up to the points you have at a level you choose, then follow the "
                    .. "plan as you level: its next talent glows, tooltips say at which level "
                    .. "each rank comes, and hovering the line beside the button lists the plan "
                    .. "in order. A dropdown keeps several named plans, and shares or imports one "
                    .. "as a line of text." },
                { L.COMMANDS_TITLE, "New, on by default, in Interface: short slash commands, "
                    .. "each with its own checkbox. /rl reloads the UI, and /clear empties a chat "
                    .. "window. A command another addon already has is left to it." },
                { L.WAYPOINTS_TITLE, "New, on by default, in Map: /way [zone] x y puts the "
                    .. "game's map pin on a spot and tracks it (/way clear takes it away), unless "
                    .. "TomTom or another addon already has /way. The new Waypoint Arrow option "
                    .. "(on by default) shows an arrow on screen that turns toward the pin, from "
                    .. "/way or a click on the map, with how far it is. Move and resize it in Edit Mode." },
                { L.AUTOQUEST_TITLE, "New, off by default, in Automation: accepts quests and "
                    .. "turns in finished ones as you talk to quest givers, one by one down a "
                    .. "quest giver's list. It never picks a reward when there's a choice. "
                    .. "Accepting and turning in have their own checkboxes, repeatable and shared "
                    .. "quests can be left out, and holding Shift (or Ctrl, Alt, or no key) lets "
                    .. "you do it yourself." },
                { L.AUTOWEAPONBUFF_TITLE, "New, off by default, in Automation: using a "
                    .. "sharpening stone, weightstone, oil, poison, or fishing lure puts it "
                    .. "straight onto your weapon, without clicking the weapon. Main hand first; "
                    .. "the off hand when only it can take it, or when the main hand already has "
                    .. "a buff and the off hand doesn't (or its buff runs out sooner)." },
                { L.BUFFTIMERS_TITLE, "New, on by default, in Interface: the time left under "
                    .. "your buff and debuff icons as a clock, like 1:23, instead of rounded "
                    .. "minutes like 2 m. Choose under 10 minutes (the default), under an hour, "
                    .. "or always. When "
                    .. "the game hides an aura's time in combat, Blizzard's own timer shows." },
                { L.UNUSABLEITEMSTINT_TITLE, "New, on by default, in Items: tints red the items "
                    .. "you can't use, because of your class, armor or weapon skill, level, or "
                    .. "profession, in your bags, the bank, and at merchants, the way merchants "
                    .. "tint them. At merchants it only adds what the merchant doesn't already "
                    .. "tint, such as gear above your level. Bags, bank, and merchants each have "
                    .. "a checkbox." },
                { L.XPBARTEXT_TITLE, "New, on by default, in Interface: the experience bar "
                    .. "shows its numbers all the time, with the percent, your rested XP, and the "
                    .. "XP of the quests in your log that are ready to turn in (or all of them), "
                    .. "in green once turning them in would level you." },
                { L.MINIMAPBUTTON_TITLE, "New, on by default, in Interface: Forever++'s own "
                    .. "button on the minimap, in the addon compartment, or both. Click it to open "
                    .. "Forever++ settings, or right-click it for quick toggles of Fast Loot, Auto "
                    .. "Quest, Auto Sell Junk, Auto Stow, Fishing Cast, Gathering Tracking, and "
                    .. "Hide Beta Feedback. While Error Catcher is on, Shift-right-click it "
                    .. "to see the errors, and it shows how many this session caught. After a "
                    .. "fresh install it wears Blizzard's NEW label, and its first click opens the "
                    .. "About page." },
                { L.CHANGELOG_SETTINGS, "A search box at the top of the Modules page shows only "
                    .. "the modules whose name, description, or options have what you type, with "
                    .. "those options highlighted. The New checkbox beside it shows only the "
                    .. "modules marked NEW." },
                { L.CHANGELOG_SETTINGS, "The Modules page marks new modules, and new or changed "
                    .. "options, with Blizzard's NEW label until you've clicked the module, and "
                    .. "opens on the first module with a marked option." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.ITEMTOOLTIPS_TITLE, "Sell Price, Auction Prices, and Item Count are now one "
                    .. "module, Item Tooltips, in Items, with a checkbox for each. Price For and "
                    .. "Alignment are shared by all its lines, so they always line up. Your "
                    .. "choices, auction prices, and bank counts come along; Sell Price's Price "
                    .. "For and Alignment win if they differed." },
                { L.ITEMTOOLTIPS_TITLE, "Crafting Costs shows Estimated Profit, after the "
                    .. "auction house's 5% cut, and, at the top, how old the oldest auction "
                    .. "price in the totals is." },
                { L.WORLDMAP_TITLE, "Points of Interest, Zone Info, Unexplored Areas, and "
                    .. "Coordinates are now one World Map module, with a section for each in its "
                    .. "options and an Enabled checkbox at the top of each section. Your choices, "
                    .. "learned flight points, and ley lines come along." },
                { L.CLASSCOLORS_TITLE, "New Friends and Who List option (on by default) shows "
                    .. "online friends' names in the friends list and names in the who list in "
                    .. "their class color." },
                { L.CHATCOPY_TITLE, "The window shows chat lines in their chat colors, with "
                    .. "names in their class colors and links in theirs, the way they look in "
                    .. "chat. Copying still gives plain text." },
                { L.CHATCOPY_TITLE, "New Click Timestamps option (off by default): click a chat "
                    .. "line's timestamp to copy that line. Needs the game's chat timestamps "
                    .. "turned on." },
                { L.ERRORCATCHER_TITLE, "Its button is now the Minimap Button module, where a "
                    .. "click opens settings and a Shift-right-click shows the errors. Turn that "
                    .. "module off for no button. Its Clear Key option moved there too: "
                    .. "Ctrl-right-click still clears this session's errors. If you had turned "
                    .. "Error Catcher's button off, the Minimap Button goes in the addon "
                    .. "compartment instead." },
                { L.CHANGELOG_SETTINGS, "Clutch's Default is now Developer's Defaults, and the "
                    .. "welcome page's Defaults button is now Recommended Defaults, matching the "
                    .. "Defaults popup on the Modules and Debug pages." },
                { L.CHANGELOG_SETTINGS, "Forever++ in the AddOns list, /fpp, and the minimap "
                    .. "button open the Modules page. The welcome page is now the About page, "
                    .. "at the bottom of the list, with the version, links, and commands, and the "
                    .. "same Defaults button at the top right as the Modules page." },
                { L.CHANGELOG_SETTINGS, "The Modules page lists every module on the left, each "
                    .. "with its checkbox, and shows the one you click on the right: its title, "
                    .. "what it does, an Enabled checkbox, and its options and buttons. No "
                    .. "more gears or options opening inside the list. Modules with many options "
                    .. "group them under headers, and options that only matter while another is "
                    .. "on sit under it: Player Nameplates, NPC Nameplates, World Map, Quest "
                    .. "Tracker, Profession Tooltips, and Item Tooltips." },
                { L.CHANGELOG_SETTINGS, "Clearer names and descriptions for a few options: Auto "
                    .. "Quest's Skip Key, Item Tooltips' Bag and Bank Labels, Unexplored Areas' Tint "
                    .. "Strength, and Zone Info's Herbs, Ore, and Skinning." },
                { L.CHARACTERWINDOW_TITLE, "Character Frame Enhancements is now Character "
                    .. "Window, so its name fits the Modules list, and Durability Bars is now its "
                    .. "Durability Bars option instead of a module of its own (always, only when "
                    .. "worn, below 50% or 25%, or off), set to what you had." },
                { L.AUTOSCREENSHOT_TITLE, "Now listed under Automation instead of Interface." },
                { L.AUTOSCREENSHOT_TITLE, "New Played Time on Level Up option (off by default) "
                    .. "shows your /played time in chat when you level up, so it's in the "
                    .. "screenshot." },
                { L.AUTOSCREENSHOT_TITLE, "New Your Own Screenshots option (off by default), "
                    .. "under Hide Interface, hides the interface for the screenshots you take with "
                    .. "the Screenshot key (Print Screen) too, not only Auto Screenshot's. Not in "
                    .. "combat." },
                { L.POI_TITLE, "New Ley Lines option shows Skyborne ley lines and elemental "
                    .. "convergences on the map. A spot is saved when a Skyborne gets the "
                    .. "15-minute buff from Read Ley Line or Skysight there, and every character "
                    .. "on the account sees it. Shown to Skyborne for their own kind by default, "
                    .. "or to everyone, or to no one." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.CHARACTERWINDOW_TITLE, "Works with Forever's new Titles tab. Titles gets its "
                    .. "own side tab, the Pet tab opens your pet's stats again instead of Titles, "
                    .. "the titles list starts at the top and runs further down like the stats, "
                    .. "and the pet pane keeps your pet's level and loyalty. Your pet's tab also "
                    .. "comes and goes with your pet while another tab is open, and a tab you "
                    .. "can't use yet (no titles, no pet) says why when you point at it. The side "
                    .. "tabs sit as close together as Blizzard's, and get a little smaller when "
                    .. "needed, so the last one stays on the window." },
                { L.CONSOLEVARIABLES_TITLE, "An empty list says why (nothing matches the search, or "
                    .. "nothing is changed), and a row stays highlighted with its tooltip while "
                    .. "you point at its value box or Default button." },
            } },
        },
    },
    {
        version = "0.7.0",
        date = "2026-10-02",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.BESTQUESTREWARD_TITLE, "New, on by default, in Items: marks the quest reward that "
                    .. "sells to a vendor for the most with a gold coin, in the quest window and "
                    .. "the quest log." },
                { L.ITEMCOUNT_TITLE, "New, off by default, in Items: shows in an item's tooltip "
                    .. "how many you own, in your bags and in your bank." },
                { L.EASYDELETE_TITLE, "New, off by default, in Items: types DELETE for you when "
                    .. "you destroy a good item." },
                { L.MOVABLEFRAMERATE_TITLE, "New, off by default, in Interface: move and resize the "
                    .. "framerate text (Ctrl+R) in Edit Mode." },
                { L.AUCTIONPRICES_TITLE, "New Crafting Costs option shows a recipe's total cost, "
                    .. "value, and profit in the professions window. Reagent tooltips there now "
                    .. "price the amount the recipe needs, for Sell Price too." },
                { L.FISHINGCAST_TITLE, "New Combat Warning option warns you when combat starts "
                    .. "with a fishing pole equipped." },
                { L.POI_TITLE .. ", " .. L.ZONEINFO_TITLE, "Forever's new boats and skyships, "
                    .. "and the Excavation Site and City of Dalaran dungeons." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.POI_TITLE, "Forever's flight masters are named for their places, and its "
                    .. "dungeons show in your language." },
                { L.ERRORCATCHER_TITLE, "A redesigned window with a list of errors and a Copy Bug "
                    .. "Report button. Right-click the minimap button to open Forever++ settings." },
                { L.SPELLRANKS_TITLE, "\"Higher Rank Known:\" in spell tooltips now looks like "
                    .. "the other tooltip lines." },
            } },
            { L.CHANGELOG_FIXED, {
                { "Edit Mode", "The arrow keys nudge Combat Alert, Currency Bar, and Flight Timer "
                    .. "again." },
                { L.AUCTIONPRICES_TITLE, "A price's age is when the item was last seen, not the "
                    .. "last scan. Saved prices are cleared once." },
                { L.SELLPRICE_TITLE, "No more Lua error on a vendor's buyback tab." },
            } },
        },
    },
    {
        version = "0.6.0",
        date = "2026-10-01",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.QUESTTRACKER_TITLE, "New, on by default, in Interface: restyles Blizzard's "
                    .. "quest tracker with a font, size, and outline, a dark box behind it that "
                    .. "fits your quests, and fading in combat. It's still Blizzard's tracker, so "
                    .. "Edit Mode and quest items work as before." },
                { L.ERRORCATCHER_TITLE, "New, on by default, in Interface: catches Lua errors "
                    .. "and blocked actions in place of Blizzard's error popup, saves them per "
                    .. "session, and shows them in a window you can copy from (/fpp errors or the "
                    .. "minimap button). Ctrl-right-click the minimap button to clear this "
                    .. "session's errors." },
                { "Character Frame Enhancements", "New, on by default, in Interface: moves the Character "
                    .. "window's Equipment and Pet tabs to the side with the others, removes the "
                    .. "portrait and level line so the stats start at the top, and shows your "
                    .. "level and name in your class color as the title." },
                { L.FOREVERQUESTICONS_TITLE, "New, on by default, in Interface: marks quests that are "
                    .. "new to Forever with an infinity sign (or the Forever logo) after their "
                    .. "name in the quest log, the objective tracker, and quest givers' lists. "
                    .. "Idea from ForeverQuestTint." },
                { L.QUESTNAMEPLATES_TITLE, "New Party Progress option to count everyone's progress "
                    .. "added up (the default), only yours, or the party member furthest from "
                    .. "done. Creatures only a party member needs now show too." },
                { L.CLASSCOLORS_TITLE, "The Names checkbox is now a Name Color choice (Default, "
                    .. "White, or Class Color), and a new Name Backgrounds option (on by default) "
                    .. "tints the bar behind a player's name on the target and focus frames in "
                    .. "their class color." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.PERSISTENTCHAT_TITLE, "Renamed from Chat Fading, and now on by default." },
                { L.AUTOREPAIR_TITLE, "Holding Shift to skip is now an option (on by default)." },
                { L.AUTOSELLJUNK_TITLE, "Holding Shift to skip is now an option (on by default)." },
                { L.CHANGELOG_SETTINGS, "The Defaults button on the Modules and Debug pages now "
                    .. "offers Clutch's Defaults or Recommended Defaults and resets only "
                    .. "Forever++. Blizzard's All Settings reset no longer touches Forever++." },
                { L.CHANGELOG_SETTINGS, "Clutch's Default also sets Zone Info's Dungeons and "
                    .. "Fishing to Hold Detail Key." },
                { L.CHANGELOG_SETTINGS, "Combat Alert, Currency Bar, and Flight Timer are sized "
                    .. "and reset only in Edit Mode now." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.FISHINGCAST_TITLE, "Double right-click now casts Fishing." },
                { L.TOOLTIPS_TITLE, "Levels and class names are colored again, player titles "
                    .. "show, and the Target line shows the target's name instead of its level." },
                { L.FLIGHTTIMER_TITLE, "No longer draws over other windows." },
            } },
        },
    },
    {
        version = "0.5.0",
        date = "2026-10-01",
        sections = {
            { L.CHANGELOG_ADDED, {
                { "Chat Fading", "New, off by default, in Chat: keeps chat text on screen "
                    .. "instead of fading it out after a while." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.HIDEBETAFEEDBACK_TITLE, "Also hides the beta's feedback buttons on quest windows "
                    .. "(quest, gossip, and quest log), with its own checkbox." },
                { L.QUESTNAMEPLATES_TITLE, "The icon matches the objective: Blizzard's attack, pickup, "
                    .. "or interact icon for kill, item, or object objectives, and the quest icon "
                    .. "for the rest. A creature whose objective is done shows a green check "
                    .. "and its final count (8/8), unless you turn off Show Completed; the count can be "
                    .. "turned off to leave just the check." },
                { L.PLAYERNAMEPLATES_TITLE .. " and " .. L.NPCNAMEPLATES_TITLE, "On name-only plates the "
                    .. "buffs sit centered above the name instead of far off to the left. A Buffs "
                    .. "setting puts them above, before, or after the name, or back in Blizzard's "
                    .. "spot." },
                { L.PROFTOOLTIPS_TITLE, "The game's own bare \"Mining\" line under a vein is "
                    .. "replaced by \"Requires Mining (1)\" in the difficulty color instead of showing "
                    .. "both. When Blizzard already says \"Requires Mining (1)\", a bare name line "
                    .. "below it shows your skill (\"Your Mining skill: 150\")." },
                { L.CHATHISTORY_TITLE, "The \"Earlier chat\" line between old and new chat is "
                    .. "now an option, off by default." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.HIDEBETAFEEDBACK_TITLE, "The feedback box on quest windows no longer fades "
                    .. "back in." },
                { "Forever++", "An error in one module no longer stops the others from loading, "
                    .. "turning on, or turning off." },
            } },
        },
    },
    {
        version = "0.4.0",
        date = "2026-09-30",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.CHANGELOG_SETTINGS, "Defaults and Clutch's Default buttons on the welcome "
                    .. "page, each asking first. Defaults resets every module's settings; "
                    .. "Clutch's Default also turns on Fishing Cast, Skip Cinematics, Auto "
                    .. "Screenshot, Currency Bar, Hide Beta Feedback, and Short Channel Names." },
                { "Edit Mode", "Combat Alert, Currency Bar, and Flight Timer work like "
                    .. "Blizzard's own frames: click one to select it, then drag it (it snaps to "
                    .. "the screen and other frames), nudge it with the arrow keys, or use its "
                    .. "Scale slider and Reset To Default Position, also on right-click." },
                { L.CATEGORY_CHAT, "New category. Chat Copy adds a button beside the chat "
                    .. "window that opens the chat as plain text to copy. Short Channel Names "
                    .. "shows [1] instead of [1. General] (off by default). Chat History shows "
                    .. "each window's latest lines again after a logout or reload. Social Button "
                    .. "moves the Quick Join button beside the chat's other buttons. Chat Font "
                    .. "draws chat, and by default the chat input box, in Friz Quadrata or "
                    .. "another Blizzard font (not on Korean, Chinese, or Russian clients)." },
                { L.CURRENCYBAR_TITLE, "New, off by default, in Interface. A small box showing "
                    .. "your gold and, if you choose, the currencies you show on your Backpack. "
                    .. "Hover it for what this session gained or spent. Move it in Edit Mode." },
                { L.AUTODECLINE_TITLE, "Also turns down party invites, without the invite sound "
                    .. "(off by default). Duels and party invites each have their own checkbox." },
                { L.FISHINGCAST_TITLE, "New, off by default, in Automation. Double right-click "
                    .. "with a fishing pole equipped to cast Fishing." },
                { L.ADDONSLIST_TITLE, "New, in Interface. The AddOns list without category "
                    .. "headers, enabled addons first." },
                { L.SPELLRANKS_TITLE, "New, in Interface. Marks action bar spells that have a "
                    .. "higher rank you already know, and adds the best rank to the tooltip. "
                    .. "/fpp ranks lists them." },
                { L.RECIPECOLORS_TITLE, "New. Colors recipes in the professions window by your "
                    .. "chance of a skill-up, like the old trade skill window." },
                { L.QUESTNAMEPLATES_TITLE, "New. A quest icon and your progress beside the health "
                    .. "bar of creatures you need for a quest." },
                { L.ALREADYKNOWN_TITLE, "New. A green check on recipes, mounts, pets, toys, and "
                    .. "other items you already know, on merchants, the auction house, bags, "
                    .. "mail, and loot." },
                { L.COMBATALERT_TITLE, "New, off by default, in Interface. Floats \"Entering "
                    .. "Combat\" or \"Leaving Combat\" up from the middle of the screen." },
                { L.AUTOSELLJUNK_TITLE, "New, off by default. Sells your gray items when a "
                    .. "merchant opens. Hold Shift to skip it." },
                { L.FLIGHTTIMER_TITLE, "New. Times each flight you take, then counts the next "
                    .. "one down in a bar and shows the flight time on the flight map." },
                { L.PROFTOOLTIPS_TITLE, "Was Gathering Tooltips. Also shows the Lockpicking "
                    .. "skill a lockbox or locked chest needs, and lets blacksmiths see which "
                    .. "skeleton key opens it." },
                { L.ZONEINFO_TITLE, "A Detail Key shows fishing, dungeons, herbs, ore, and "
                    .. "skinning only while you hold it, and the panel can sit in a top corner "
                    .. "of the map." },
                { L.PLAYERNAMEPLATES_TITLE, "An Icon Position option puts the role, friend, and "
                    .. "recent ally icons before or after the name." },
                { L.TOOLTIPS_TITLE, "A Faction Color option colors the Horde or Alliance line on "
                    .. "a unit red or blue." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.PROFTOOLTIPS_TITLE, "Recolors Blizzard's \"Requires Mining (1)\" line "
                    .. "against your skill instead of adding a second one." },
                { L.ZONEINFO_TITLE .. " and " .. L.POI_TITLE, "Map tooltips look the same: white "
                    .. "title, gold kind of place, Horde red and Alliance blue, and each dungeon "
                    .. "or raid on one row with its icon." },
                { L.PLAYERNAMEPLATES_TITLE, "Recent allies get an icon instead of a light blue name. "
                    .. "Recent Allies is a dropdown: Off, Colored Name, or Icon." },
                { L.PLAYERNAMEPLATES_TITLE .. " and " .. L.NPCNAMEPLATES_TITLE, "Name Size is 80% by "
                    .. "default." },
                { L.SKIPCINEMATICS_TITLE, "Forget asks you to confirm first." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.POI_TITLE, "No second icon beside ours for Undercity or for dungeon and "
                    .. "raid entrances. Learned flight points show as learned again, including "
                    .. "with translated names; visit a flight master once to pick yours up." },
                { L.PLAYERNAMEPLATES_TITLE, "No more \"action blocked\" error at login." },
                { L.AUCTIONPRICES_TITLE, "Posting works while a scan runs." },
                { L.PLAYERNAMEPLATES_TITLE .. " and " .. L.NPCNAMEPLATES_TITLE, "The guild or title no "
                    .. "longer overlaps the cast bar." },
                { L.PROFTOOLTIPS_TITLE, "The skill line sits under the name, above quest lines, "
                    .. "also on minimap pins." },
            } },
        },
    },
    {
        version = "0.3.0",
        date = "2026-09-28",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.POI_TITLE, "Dungeons, raids, capitals, flight masters, boats, zeppelins, "
                    .. "and spirit healers on the world map, in a new Map category. Learned "
                    .. "flight masters show in the minimap's white." },
                { L.ZONEINFO_TITLE, "A panel on the world map with the zone's level range, who "
                    .. "holds it, its dungeons, fishing skill, and its herbs, ore, and skinning." },
                { L.UNEXPLORED_TITLE, "Shows the parts of zone maps you haven't explored yet, "
                    .. "with a tint." },
                { L.COORDS_TITLE, "Your coordinates and the cursor's in the world map's title "
                    .. "bar." },
                { L.HIDEFILTERRESET_TITLE, "Hides the reset button on the world map's filter "
                    .. "dropdown." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.CLASSCOLORS_TITLE, "Hostile NPCs' health bars are red, neutral ones yellow, "
                    .. "and tagged ones gray." },
                { L.BAGSLOTCOUNTER_TITLE, "Adds up every bag on the backpack button by default." },
                { L.AUTOSTOW_TITLE, "The delay is a slider." },
                { L.AUTORELEASE_TITLE, "The delay is a slider." },
                { L.GATHERINGTRACKING_TITLE, "Swap is a slider." },
                { L.AUCTIONPRICES_TITLE, "Red After is a slider." },
                { L.PLAYERNAMEPLATES_TITLE, "A Name Size slider." },
                { L.NPCNAMEPLATES_TITLE, "A Name Size slider." },
            } },
            { L.CHANGELOG_FIXED, {
                { L.PLAYERNAMEPLATES_TITLE, "Chinese, Korean, and Cyrillic names show again." },
                { L.NPCNAMEPLATES_TITLE, "Same fix for NPC names and titles." },
            } },
        },
    },
    {
        version = "0.2.0",
        date = "2026-09-27",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.AUTODECLINE_TITLE, "Turns down duel requests and closes the popup. Includes "
                    .. "letting friends and guildmates through, and saying in chat who was "
                    .. "declined. Off by default." },
                { L.AUTODISMOUNT_TITLE, "Gets you off your mount or stands you up when a spell, "
                    .. "flight, loot, or attack fails because you're mounted or sitting. Includes "
                    .. "separate Dismount and Stand Up options, and leaving shapeshift forms (off "
                    .. "by default)." },
                { L.AUTORELEASE_TITLE, "Releases your spirit when you die in a battleground. "
                    .. "Includes a delay, and staying put when a soulstone, reincarnation, or "
                    .. "someone else can resurrect you. Off by default." },
                { L.AUTOSCREENSHOT_TITLE, "Takes a screenshot a moment after you level up, earn an "
                    .. "achievement, or defeat a boss, so Blizzard's toast is in it. Includes "
                    .. "checkboxes for loot of a chosen quality, reputation standings, PvP ranks, "
                    .. "new titles, battleground ends, and deaths, hiding the interface for the "
                    .. "shot, and a chat line saying why. Off by default." },
                { L.BAGSLOTCOUNTER_TITLE, "How many bag slots are free, on the bag buttons. Includes "
                    .. "each bag's own count or the total on the backpack, the reagent bag on its "
                    .. "own button, added to the backpack, or hidden, counting special bags such "
                    .. "as quivers and herb bags, and the text's size and position." },
                { L.CLASSCOLORS_TITLE, "Players' health bars and names in their class color on "
                    .. "the player, target, focus, party, and target-of-target frames. Includes "
                    .. "health bars and names (off by default) separately, and a checkbox for each "
                    .. "frame." },
                { L.PROFTOOLTIPS_TITLE,"The skill a herb, ore, or skinnable beast needs, in "
                    .. "its tooltip in the world or on the minimap, colored red, orange, yellow, "
                    .. "green, or gray against your skill like trainer recipes. Herb, ore, and "
                    .. "stone items say the skill that gathers them. Includes showing it only for "
                    .. "professions you have or always, and a checkbox each for herbs, ore, "
                    .. "creatures, and items." },
                { L.SKIPCINEMATICS_TITLE, "Skips the game's cinematics and movies. Off by "
                    .. "default. Includes skipping only ones already seen on any character or "
                    .. "every one, holding Shift to watch, and a Forget button for the seen list." },
            } },
            { L.CHANGELOG_CHANGED, {
                { L.PLAYERNAMEPLATES_TITLE, "Recent allies' names in the game's light blue, instead "
                    .. "of the Name Color. Includes a checkbox to turn it off." },
                { L.CHANGELOG_SETTINGS, "Fewer entries in the sidebar. Forever++ opens on a "
                    .. "welcome page, and every module is on one Modules page, where the gear "
                    .. "beside a module shows its options under it. About is part of the welcome "
                    .. "page." },
            } },
        },
    },
    {
        version = "0.1.0",
        date = "2026-09-27",
        sections = {
            { L.CHANGELOG_ADDED, {
                { L.AUCTIONPRICES_TITLE, "Scans the auction house when you open it and shows the "
                    .. "lowest buyout in item tooltips. Includes how long ago the item was scanned "
                    .. "(colored by age), the same price options as Sell Price, /fpp scan, and a "
                    .. "Reset button and /fpp resetprices to forget saved prices." },
                { L.AUTOGOSSIP_TITLE, "Picks an NPC's only option when it has nothing else to say "
                    .. "and no quests. Includes a choice for bankers, vendors, trainers, flight "
                    .. "masters, stable masters, and other NPCs, and holding Shift to choose "
                    .. "yourself." },
                { L.AUTOREPAIR_TITLE, "Repairs your gear at merchants and says in chat what it "
                    .. "cost. Includes paying from the guild bank first, the guild bank only, or "
                    .. "your own money, a minimum cost, and holding Shift to skip it." },
                { L.AUTOSTOW_TITLE, "Puts your weapons away after combat. Includes the delay and "
                    .. "leaving them out in dungeons, raids, and battlegrounds." },
                { L.CONSOLEVARIABLES_TITLE, "A Settings page to browse, search, and change the game's "
                    .. "console variables (CVars). Includes a Changed Only filter and "
                    .. "/fpp cvar [search]." },
                { "Durability Bars", "A bar beside each item on the character window with how "
                    .. "worn it is. Includes showing bars always, only when worn, below 50%, or "
                    .. "below 25%." },
                { L.FASTLOOT_TITLE, "With auto loot on, takes everything at once. Includes a warning "
                    .. "in Settings, with a Turn On button, when Blizzard's auto loot is off." },
                { L.GATHERINGTRACKING_TITLE, "Keeps Find Minerals or Find Herbs on. Includes minerals, "
                    .. "herbs, or both, turning tracking back on after logging in, zoning, or dying, "
                    .. "and swapping between the two every few seconds." },
                { L.HIDEBETAFEEDBACK_TITLE, "Hides the beta's \"Press F6 to submit an issue\" tooltip "
                    .. "line and the bug report button, each on its own. Off by default, and only on "
                    .. "beta and PTR clients." },
                { L.NPCNAMEPLATES_TITLE, "Friendly NPCs' names with their title, and a health bar only "
                    .. "when they're hurt or in combat. Includes name color, where the level goes, "
                    .. "and when and in what color titles show." },
                { L.PLAYERNAMEPLATES_TITLE, "Friendly players' names with their guild, and a health bar "
                    .. "only when they're hurt or in combat. Includes class-colored names, where the "
                    .. "level goes, guild line and color, highlighting guildmates, and role icons "
                    .. "for group members and Battle.net icons for friends." },
                { L.SELLPRICE_TITLE, "The vendor price in item tooltips. Includes the whole stack "
                    .. "or one item (Shift shows the other), lining up with other price lines, and "
                    .. "the quantity color." },
                { L.TOOLTIPS_TITLE, "Colors unit and item tooltips. Includes borders by class, "
                    .. "reaction, or item quality, name, guild, level, and class name colors, player "
                    .. "titles, a Target line, anchoring to the cursor, and hiding unit tooltips in "
                    .. "combat." },
                { L.CHANGELOG_SETTINGS, "Forever++ in Game Menu > Options > AddOns. Includes a "
                    .. "checkbox per module grouped by category, a page per module with options, "
                    .. "Debug, Changelog, and About. Every module turns on and off without a "
                    .. "reload." },
                { L.CHANGELOG_COMMANDS, "/fpp or /forever++ opens the settings. Includes list, "
                    .. "toggle, options, set, and reset." },
            } },
        },
    },
}

-- English text for the item modules. Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- AuctionHouse
L.AUCTIONHOUSE_TITLE = "Auction House"
L.AUCTIONHOUSE_DESC = "Add to the auction house: scanned prices in item tooltips, your auctions' "
    .. "totals, a list of what's worth posting, shopping for tracked recipes, and help filling "
    .. "Waylaid Crates."

-- AuctionPrices
L.AUCTIONPRICES_TITLE = "Auction Prices"
L.AUCTIONPRICES_DESC = "Scan the auction house when you open it, and show the lowest buyout "
    .. "under the sell price."
L.AUCTIONPRICES_JUNK = "Hide on Junk"
L.AUCTIONPRICES_JUNK_DESC = "Don't show the auction price on gray (Poor) items."
L.AUCTIONPRICES_SCAN_ON_OPEN = "Scan when Opened"
L.AUCTIONPRICES_SCAN_ON_OPEN_DESC = "Scan the whole auction house when you open it, at most once "
    .. "per Scan Every. Off, prices still update from your own searches."
L.AUCTIONPRICES_SCAN_BUTTON_OPTION = "Scan Button"
L.AUCTIONPRICES_SCAN_BUTTON_DESC = "A small button in the auction house's title bar that scans now, "
    .. "however long ago the last scan was."
L.AUCTIONPRICES_SCAN_INTERVAL = "Scan Every"
L.AUCTIONPRICES_SCAN_INTERVAL_DESC = "How long after a scan before opening the auction house scans again."
L.AUCTIONPRICES_SCAN_BUTTON = "Scan Prices"
L.AUCTIONPRICES_SCAN_BUTTON_NEVER = "Not scanned yet"
L.AUCTIONPRICES_AUCTIONATOR = "Auctionator's Prices"
L.AUCTIONPRICES_AUCTIONATOR_DESC = "Show Auctionator's auction prices in tooltips, Professions' "
    .. "Crafting Costs, and Waylaid Crates, and don't scan. Your own saved prices are kept for when you turn this "
    .. "off."
L.AUCTIONPRICES_USING_AUCTIONATOR = "Auction prices come from Auctionator, so Forever++ doesn't scan. "
    .. "Turn off Auctionator's Prices to scan."
L.AUCTIONPRICES_SCAN_AGE = "Scan Age"
L.AUCTIONPRICES_SCAN_AGE_DESC = "How long ago that item's price was last seen at the auction "
    .. "house: beside the auction price, or on a line of its own under it, at the right edge or "
    .. "after its label."
L.AUCTIONPRICES_SCAN_AGE_PRICE = "Beside the Price"
L.AUCTIONPRICES_SCAN_AGE_OFF = "Off"
L.AUCTIONPRICES_SCAN_AGE_COLOR = "Scan Age Color"
L.AUCTIONPRICES_SCAN_AGE_COLOR_DESC = "The color of the scan age. By Age goes from green when "
    .. "just scanned, through yellow, to red at the Red After age."
L.AUCTIONPRICES_SCAN_AGE_COLOR_AGE = "By Age"
L.AUCTIONPRICES_SCAN_AGE_RED = "Red After"
L.AUCTIONPRICES_SCAN_AGE_RED_DESC = "With Scan Age Color on By Age, how old a scan is when its age "
    .. "turns fully red. It's yellow at half that."
L.AUCTIONPRICES_SCAN_AGE_LINE = "Scanned"
L.AUCTIONPRICES_CHAT_DESC = "Say in chat when a scan finishes after the auction house closed."
L.AUCTIONPRICES_SCANNING ="Scanning prices... %d items" -- count so far
L.AUCTIONPRICES_SCANNED = "Prices updated for %d items" -- count
L.AUCTIONPRICES_PAUSED = "Scan paused while you sell... %d items" -- count so far
L.AUCTIONPRICES_STOPPED = "Scan stopped by a search at %d items" -- count
L.AUCTIONPRICES_NO_ANSWER = "Prices updated for %d items (the auction house stopped answering)" -- count
L.AUCTIONPRICES_AGE = "Prices scanned %d min ago" -- minutes
L.AUCTIONPRICES_COMMAND = "scan the open auction house now"
L.AUCTIONPRICES_IS_OFF = "Scanning needs Auction House's Auction Prices." -- a reply to /fpp scan
-- A gray row, or a greyed-out option's red line, where something can't work without auction prices
L.AUCTIONPRICES_NEEDED = "Needs Auction House's Auction Prices."
L.AUCTIONPRICES_NOT_OPEN = "Open the auction house first."
L.AUCTIONPRICES_LINE = "Auction"
L.AUCTIONPRICES_RESET = "Saved Prices"
L.AUCTIONPRICES_RESET_BUTTON = "Clear"
L.AUCTIONPRICES_RESET_DESC = "Forget every auction price saved for this realm and faction. The "
    .. "next visit to the auction house scans again."
L.AUCTIONPRICES_RESET_CONFIRM = "Forget all saved auction prices for this realm and faction?"
L.AUCTIONPRICES_RESET_DONE = "Auction prices cleared."
L.AUCTIONPRICES_RESET_COMMAND = "forget the saved auction prices"

-- ItemMarks
L.ITEMMARKS_TITLE = "Item Marks"
L.ITEMMARKS_DESC = "Marks on item icons in your bags, bank, and other windows: a check on what you "
    .. "already know, a red tint on what you can't use, an icon on appearances to collect, "
    .. "upgrade arrows, disenchant icons, and item levels."

-- AlreadyKnown
L.ALREADYKNOWN_TITLE = "Already Known"
L.ALREADYKNOWN_PART_LOOKUP = "reading item tooltips" -- its row on the Profiler page
L.ALREADYKNOWN_DESC = "Mark recipes, mounts, pets, toys, and other items you already know or "
    .. "have with a green check on their icon."
-- On another mark's Corner while the check is in that corner too.
L.ALREADYKNOWN_CONFLICT = "Already Known puts its check in this corner too, so the two "
    .. "overlap. Pick another corner, or its Tint."
L.ALREADYKNOWN_CORNER_DESC = "Which corner of the item's icon the check sits in."
L.ALREADYKNOWN_SIZE = "Check Size"
L.ALREADYKNOWN_STYLE = "Mark Style"
L.ALREADYKNOWN_STYLE_DESC = "How an item you already know is marked: a green check on its icon, "
    .. "a tint over the icon, or both."
L.ALREADYKNOWN_STYLE_CHECK = "Green Check"
L.ALREADYKNOWN_STYLE_TINT = "Tint"
L.ALREADYKNOWN_STYLE_BOTH = "Check and Tint"
L.ALREADYKNOWN_TINT = "Tint Color"
L.ALREADYKNOWN_TINT_DESC = "The color of the tint over a known item's icon. Dark with Check and "
    .. "Tint is the easiest to see."
L.ALREADYKNOWN_TINT_GREEN = "Green"
L.ALREADYKNOWN_TINT_DARK = "Dark"
L.ALREADYKNOWN_TINT_RED = "Red"
L.ALREADYKNOWN_TINT_GOLD = "Gold"
L.ALREADYKNOWN_TINT_BLUE = "Blue"
L.ALREADYKNOWN_MERCHANT_DESC = "Mark what a merchant sells that you already know."
L.ALREADYKNOWN_AUCTION_DESC = "Mark known items, and pets you own, in the auction house's "
    .. "browse list."
L.ALREADYKNOWN_BAGS_DESC = "Mark known items in your bags."
L.ALREADYKNOWN_MAIL_DESC = "Mark mail whose attachments you already know, in the inbox and in an "
    .. "open letter."
L.ALREADYKNOWN_LOOT_DESC = "Mark known items in the loot window and on loot rolls."

-- AppearanceIcons
L.APPEARANCEICONS_TITLE = "Appearance Icons"
L.APPEARANCEICONS_PART_LOOKUP = "reading item tooltips" -- its row on the Profiler page
L.APPEARANCEICONS_DESC = "Mark gear whose appearance you haven't collected yet, and the recipes "
    .. "that make it, with the transmogrifier icon."
L.APPEARANCEICONS_CORNER_DESC = "Which corner of the item's icon the transmogrifier icon sits in."
-- On another mark's Corner while the icon is in that corner too.
L.APPEARANCEICONS_CONFLICT = "Appearance Icons puts its icon in this corner too, so the two "
    .. "overlap. Pick another corner for one of them."
L.APPEARANCEICONS_SIZE = "Icon Size"
L.APPEARANCEICONS_BAGS_DESC = "Mark gear in your bags."
L.APPEARANCEICONS_BANK_DESC = "Mark gear in the bank."
L.APPEARANCEICONS_MERCHANT_DESC = "Mark gear a merchant sells."
L.APPEARANCEICONS_AUCTION_DESC = "Mark gear in the auction house's lists."
L.APPEARANCEICONS_LOOT_DESC = "Mark gear in the loot window and on loot rolls."
L.APPEARANCEICONS_PROFESSIONS = "Professions" -- [game: TRADE_SKILLS]
L.APPEARANCEICONS_PROFESSIONS_DESC = "Mark a recipe in the professions window when the gear it makes "
    .. "has an appearance you haven't collected."
L.APPEARANCEICONS_RECIPE_SPOT = "Recipe Icon"
L.APPEARANCEICONS_RECIPE_SPOT_DESC = "Where on a recipe's row the icon sits."
L.APPEARANCEICONS_RECIPE_SPOT_RIGHT = "Right Edge"
L.APPEARANCEICONS_HIDE_LINE = "Hide Tooltip Line"
L.APPEARANCEICONS_HIDE_LINE_DESC = "Leave \"You haven't collected this appearance\" out of item "
    .. "tooltips, since the icon already says so."

-- DisenchantIcons
L.DISENCHANTICONS_TITLE = "Disenchant Icons"
L.DISENCHANTICONS_PART_LOOKUP = "reading item tooltips" -- its row on the Profiler page
L.DISENCHANTICONS_DESC = "Mark the green, blue, and purple weapons and armor you can disenchant with "
    .. "the Disenchant icon."
L.DISENCHANTICONS_SECTION_ITEMS = "Items"
L.DISENCHANTICONS_ENCHANTER = "Only with Enchanting"
L.DISENCHANTICONS_ENCHANTER_DESC = "Show the icons only on a character who knows Enchanting. While "
    .. "they're on, an item your Enchanting skill is too low for isn't marked."
L.DISENCHANTICONS_SKIP_SOLD = "Skip Items Worth More Sold"
L.DISENCHANTICONS_SKIP_SOLD_DESC = "Leave the icon off an item a vendor pays more for than its "
    .. "disenchant materials are worth on average at auction prices. An item whose materials have "
    .. "no price yet is still marked."
L.DISENCHANTICONS_CORNER_DESC = "Which corner of the item's icon the Disenchant icon sits in."
-- On another mark's Corner while the icon is in that corner too.
L.DISENCHANTICONS_CONFLICT = "Disenchant Icons puts its icon in this corner too, so the two "
    .. "overlap. Pick another corner for one of them."
L.DISENCHANTICONS_ICON = "Icon"
L.DISENCHANTICONS_ICON_DESC = "Which art marks an item you can disenchant."
L.DISENCHANTICONS_ICON_ROLL = "Loot Roll Crystal" -- the loot roll's Disenchant button
L.DISENCHANTICONS_ICON_RUNE = "Enchanting Rune" -- the world map's Enchanting quest icon
L.DISENCHANTICONS_ICON_SPELL = "Disenchant Spell"
L.DISENCHANTICONS_ICON_NONE = "None"
L.DISENCHANTICONS_BORDER = "Border"
L.DISENCHANTICONS_BORDER_DESC = "Draw the border of an item you can disenchant in this color "
    .. "instead of its quality's, with the icon or instead of it."
L.DISENCHANTICONS_BORDER_NONE = "None"
L.DISENCHANTICONS_TOOLTIP = "Tooltip Border Too"
L.DISENCHANTICONS_TOOLTIP_DESC = "Color the item's tooltip border the same way. Needs Tooltips' Item "
    .. "Quality Border."
L.DISENCHANTICONS_COLOR_PURPLE = "Purple"
L.DISENCHANTICONS_COLOR_BLUE = "Blue"
L.DISENCHANTICONS_COLOR_GREEN = "Green"
L.DISENCHANTICONS_COLOR_GOLD = "Gold"
L.DISENCHANTICONS_COLOR_WHITE = "White"
L.DISENCHANTICONS_OPACITY = "Icon Opacity"
L.DISENCHANTICONS_OPACITY_DESC = "How solid the icon is. Lower lets the item's icon show through."
L.DISENCHANTICONS_SIZE = "Icon Size"
L.DISENCHANTICONS_BAGS_DESC = "Mark items in your bags you can disenchant."
L.DISENCHANTICONS_BANK_DESC = "Mark items in the bank you can disenchant."
L.DISENCHANTICONS_AUCTION_DESC = "Mark items in the auction house's lists you could buy to disenchant."
L.DISENCHANTICONS_LOOT_DESC = "Mark items in the loot window and on loot rolls you can disenchant."

-- Enchanting (its parts are QuickDisenchant, below, and AutoConfirm, in Automation.lua)
L.ENCHANTING_TITLE = "Enchanting" -- the profession, as the game names it
L.ENCHANTING_DESC = "Disenchant the item under the mouse with one key, and have the popups an "
    .. "enchant asks answered for you."

-- QuickDisenchant
L.QUICKDISENCHANT_TITLE = "Quick Disenchant"
-- [quotes: KEY_BINDINGS]
L.QUICKDISENCHANT_DESC = "Disenchant the item in your bags under the mouse with one key, set in Key "
    .. "Bindings under Forever++."
L.QUICKDISENCHANT_BINDING = "Disenchant Item Under Mouse" -- in Blizzard's Key Bindings
L.QUICKDISENCHANT_NO_KEY = "No key is bound yet." -- a gray row atop the module, with a button
-- [quotes: KEY_BINDINGS]
L.QUICKDISENCHANT_NO_KEY_DESC = "Items are disenchanted with a key you choose in Key Bindings, under "
    .. "Forever++."
L.QUICKDISENCHANT_BIND = "Key Bindings" -- [game: KEY_BINDINGS]
L.QUICKDISENCHANT_COMBAT = "Only out of combat, and only in your bags."
L.QUICKDISENCHANT_COMBAT_DESC = "The game lets the key change which item it's for only out of "
    .. "combat, so in combat it does nothing. Items in the bank aren't disenchanted, nor gear you "
    .. "wear."
L.QUICKDISENCHANT_QUALITY = "Highest Quality"
L.QUICKDISENCHANT_QUALITY_DESC = "The best items the key disenchants. Anything better is left alone, "
    .. "so a slip of the key can't take a blue or purple you meant to keep."
L.QUICKDISENCHANT_QUALITY_GREEN = "Green"
L.QUICKDISENCHANT_QUALITY_BLUE = "Green and Blue"
L.QUICKDISENCHANT_QUALITY_PURPLE = "Green, Blue, and Purple"

-- ItemLevels
L.ITEMLEVELS_TITLE = "Item Levels"
L.ITEMLEVELS_DESC = "Show the level of weapons and armor on their icons, in the color of their "
    .. "quality. Shirts and tabards aren't marked."
L.ITEMLEVELS_CORNER_DESC = "Which corner of the item's icon the level sits in."
L.ITEMLEVELS_SIZE = "Text Size"
L.ITEMLEVELS_BAGS_DESC = "Show the level of gear in your bags."
L.ITEMLEVELS_BANK_DESC = "Show the level of gear in the bank."
L.ITEMLEVELS_MERCHANT_DESC = "Show the level of gear a merchant sells."
L.ITEMLEVELS_AUCTION_DESC = "Show the level of gear in the auction house's lists."
L.ITEMLEVELS_LOOT_DESC = "Show the level of gear in the loot window and on loot rolls."
L.ITEMLEVELS_OVER_ADDON = "In a Bag Addon's Bags Too"
L.ITEMLEVELS_OVER_ADDON_DESC = "Show the levels in Baganator's and BetterBags' bags too, which "
    .. "otherwise show their own."

-- BindMarks
L.BINDMARKS_TITLE = "Bind on Equip Marks"
L.BINDMARKS_DESC = "Mark the items that bind when equipped and aren't bound to you yet, so you can "
    .. "tell what can still be traded or sold at auction."
L.BINDMARKS_STYLE = "Mark"
L.BINDMARKS_STYLE_DESC = "What marks an item: the letters BoE, or a coin."
L.BINDMARKS_STYLE_TEXT = "Text"
L.BINDMARKS_STYLE_COIN = "Coin"
-- The mark itself: the short form players use for "Binds when equipped", a few letters.
L.BINDMARKS_TEXT = "BoE"
L.BINDMARKS_CORNER_DESC = "Which corner of the item's icon the mark sits in."
L.BINDMARKS_SIZE = "Mark Size"
-- On another mark's Corner while the mark is in that corner too.
L.BINDMARKS_CONFLICT = "Bind on Equip Marks puts its mark in this corner too, so the two "
    .. "overlap. Pick another corner for one of them."
L.BINDMARKS_COMMON = "Poor and Common Items"
L.BINDMARKS_COMMON_DESC = "Mark gray and white items too. Without it, only uncommon items and "
    .. "better are marked."
L.BINDMARKS_BAGS_DESC = "Mark items in your bags that bind when equipped."
L.BINDMARKS_BANK_DESC = "Mark items in the bank that bind when equipped."
L.BINDMARKS_LOOT_DESC = "Mark items in the loot window and on loot rolls that bind when equipped."

-- EquipmentSetIcons
L.EQUIPMENTSETICONS_TITLE = "Equipment Set Icons"
L.EQUIPMENTSETICONS_DESC = "Mark the items that are in one of your equipment sets with a small "
    .. "shield or another icon you pick, so you don't sell or bank them by mistake."
L.EQUIPMENTSETICONS_ICON = "Icon"
L.EQUIPMENTSETICONS_ICON_DESC = "Which art marks an item in an equipment set."
L.EQUIPMENTSETICONS_ICON_SHIELD = "Shield"
-- The icon on the equipment sets tab of the character window.
L.EQUIPMENTSETICONS_ICON_MANAGER = "Helm and Sword"
-- The icon of the bags' Equipment category: a breastplate in a gold ring.
L.EQUIPMENTSETICONS_ICON_BAGS = "Breastplate"
L.EQUIPMENTSETICONS_ICON_CHECK = "Check Mark"
L.EQUIPMENTSETICONS_ICON_STAR = "Star"
L.EQUIPMENTSETICONS_COLOR = "Color"
L.EQUIPMENTSETICONS_COLOR_DESC = "The color of the shield."
L.EQUIPMENTSETICONS_COLOR_ART = "Its Own"
L.EQUIPMENTSETICONS_COLOR_GOLD = "Gold"
L.EQUIPMENTSETICONS_COLOR_BLUE = "Blue"
L.EQUIPMENTSETICONS_COLOR_GREEN = "Green"
L.EQUIPMENTSETICONS_COLOR_RED = "Red"
L.EQUIPMENTSETICONS_CORNER_DESC = "Which corner of the item's icon the mark sits in."
L.EQUIPMENTSETICONS_SIZE = "Icon Size"
-- On another mark's Corner while the icon is in that corner too.
L.EQUIPMENTSETICONS_CONFLICT = "Equipment Set Icons puts its icon in this corner too, so the two "
    .. "overlap. Pick another corner for one of them."
L.EQUIPMENTSETICONS_BAGS_DESC = "Mark items in your bags that are in an equipment set."
L.EQUIPMENTSETICONS_BANK_DESC = "Mark items in the bank that are in an equipment set."

-- UnusableItemsTint
L.UNUSABLEITEMSTINT_TITLE = "Unusable Items Tint"
L.UNUSABLEITEMSTINT_PART_LOOKUP = "reading item tooltips" -- its row on the Profiler page
L.UNUSABLEITEMSTINT_DESC = "Tint red the items you can't use, in your bags, the bank, and at "
    .. "merchants."
L.UNUSABLEITEMSTINT_BANDAGES = "Bandages"
L.UNUSABLEITEMSTINT_BANDAGES_DESC = "Tint your bandages red, on your action bars and in your bags, "
    .. "while you can't be bandaged again."
L.UNUSABLEITEMSTINT_BAGS_DESC = "Tint items you can't use in your bags."
L.UNUSABLEITEMSTINT_BANK_DESC = "Tint items you can't use in the bank."
L.UNUSABLEITEMSTINT_MERCHANT_DESC = "Tint items a merchant sells that you can't use, where the "
    .. "merchant doesn't already, such as gear above your level."
L.UNUSABLEITEMSTINT_AUCTION_DESC = "Tint items you can't use in the auction house's search results."
L.UNUSABLEITEMSTINT_LOOT_DESC = "Tint items you can't use in the loot window and on loot rolls."

-- ItemCount
L.ITEMCOUNT_TITLE = "Item Count"
L.ITEMCOUNT_DESC = "Show how many of an item you own, and how many are in your bags and your bank."
L.ITEMCOUNT_BANK = "Count the Bank"
L.ITEMCOUNT_BANK_DESC = "Add what's in your bank. It's counted each time you open the bank, so "
    .. "open it once on each character."
L.ITEMCOUNT_LABELS = "Bag and Bank Labels"
L.ITEMCOUNT_LABELS_DESC = "Show where your items are with Blizzard's bag and bank icons, or in words."
L.ITEMCOUNT_LABELS_ICONS = "Icons"
L.ITEMCOUNT_LABELS_WORDS = "Words"
L.ITEMCOUNT_LINE = "Owned"
L.ITEMCOUNT_TOTAL = "%d %s" -- total, where they are (in parentheses)
L.ITEMCOUNT_WHERE = "(%s)" -- the bag and bank counts
L.ITEMCOUNT_SEPARATOR = "  " -- between the bag and bank counts
L.ITEMCOUNT_ICON_COUNT = "%s %d" -- bag or bank icon, count
L.ITEMCOUNT_IN_BAGS = "%d in bags" -- count
L.ITEMCOUNT_IN_BANK = "%d in bank" -- count
L.ITEMCOUNT_OTHERS = "Other Characters"
L.ITEMCOUNT_OTHERS_DESC = "Add a line for each of your other characters on this realm that has "
    .. "the item, with its name in its class color. A character shows once it has logged in with "
    .. "Item Count on."

-- EasyDelete
L.EASYDELETE_TITLE = "Easy Delete"
-- [quotes: DELETE_ITEM_CONFIRM_STRING]
L.EASYDELETE_DESC = "Type DELETE for you when you destroy a good item."

-- JunkDelete
L.DELETEJUNK_TITLE = "Delete Junk for Loot"
L.JUNKDELETE_TITLE = "Junk Delete Button" -- the module's title up to 1.10.0, for the changelog
L.JUNKDELETE_DESC = "While your bags are full, show a button on the loot window that destroys your "
    .. "cheapest gray stack to make room for the loot."
L.JUNKDELETE_NOTICE_DESC = "The button hides in combat, so a stray click in a fight never destroys "
    .. "anything."
L.JUNKDELETE_LABEL = "Delete Junk" -- the button, kept short: its tooltip names the stack
-- the button with Item on the Button on: the stack (its icon and name), then what a vendor pays
L.JUNKDELETE_BUTTON = "Delete: %s (%s)"
L.JUNKDELETE_HINT = "<Click to destroy this stack>"
-- the stack's item link, then what a vendor pays for it
L.JUNKDELETE_DELETED = "Deleted to make room: %s (%s)."
L.JUNKDELETE_COMMON = "White Junk Too"
L.JUNKDELETE_COMMON_DESC = "Also count white items the game files as junk, such as fishing trophies "
    .. "and ruined pelts. Never gear, trade goods, food, or reagents."
L.JUNKDELETE_CONFIRM = "Confirm before Deleting"
L.JUNKDELETE_CONFIRM_DESC = "Ask before the stack is destroyed. Turn it off to destroy it with one click."
L.JUNKDELETE_CONFIRM_TEXT = "Destroy %s to make room?" -- %s: the item's link
L.JUNKDELETE_PLACE = "Button Position"
L.JUNKDELETE_PLACE_DESC = "Where the button is: a small red button in the loot window's top left corner, "
    .. "across from its close button, or a wider one below the window."
L.JUNKDELETE_PLACE_CORNER = "In the Corner"
L.JUNKDELETE_PLACE_BELOW = "Below the Window"
L.JUNKDELETE_ONBUTTON = "Item on the Button"
L.JUNKDELETE_ONBUTTON_DESC = "Name the stack and its value on the button itself, not only in its "
    .. "tooltip. The button gets wider."
L.JUNKDELETE_CHAT_DESC = "Say in chat which stack was deleted and what it was worth."
-- BulkBuy
L.BULKBUY_TITLE = "Bulk Buy"
L.BULKBUY_DESC = "Shift+click an item at a merchant for a bigger buying popup: type how many, or pick a "
    .. "stack or the most you can afford and carry, and buy more than one stack at a time."
L.BULKBUY_STACK = "Stack" -- a button in the popup: one full stack
L.BULKBUY_STACK_DESC = "One full stack."
L.BULKBUY_MAX = "Max" -- a button in the popup: as many as can be bought
L.BULKBUY_MAX_DESC = "As many as your money, your bag space, and the merchant's stock allow."
L.BULKBUY_NOTICE = "Only for items bought with gold." -- a gray row atop the module
L.BULKBUY_NOTICE_DESC = "Items that cost tokens or other items keep the game's own popup."

-- Vendors (its parts: AutoRepair and AutoSellJunk in Automation.lua, BulkBuy above, and WideVendor
-- in Interface.lua)
L.VENDORS_TITLE = "Vendors"
L.VENDORS_DESC = "Repair your gear, sell your junk, and restock ammo and reagents when you talk to a "
    .. "vendor, buy more than a stack at once, and see 20 items to a page."
L.VENDORS_SECTION_WINDOW = "Vendor Window" -- the header over the parts that change the vendor's window

-- Mail (its parts: Express Clicks, Recipients, Select Mail, Mail Summary, Bank Alt)
L.MAIL_TITLE = "Mail"
L.MAIL_DESC = "Make the mailbox quicker: take or return a mail with one click, pick whom to send to "
    .. "from a menu, open or return many mails at once, see in chat what you took, and send what "
    .. "sells at auction to a bank alt."
L.MAIL_REFUSED = "The game refused a mail action from Forever++, so it stops until you reload."
L.MAIL_REFUSED_DESC = "The game didn't let an addon take, return, or attach mail. Error Catcher shows "
    .. "what was refused."
L.MAIL_ITEM_COUNT = "%s x%d" -- an item, then how many
L.MAIL_EXPRESS_TITLE = "Express Clicks"
L.MAIL_EXPRESS_DESC = "Shift+click a mail to take everything in it, Ctrl+click to send it back, and "
    .. "Alt+click a bag item to attach it to the mail you're writing. Mail you pay for on delivery, "
    .. "and a Game Master's, stay for you to open."
L.MAIL_EXPRESS_ITEMS = "Item List"
L.MAIL_EXPRESS_ITEMS_DESC = "List every item in a mail that holds more than one, in its tooltip."
L.MAIL_EXPRESS_HINT_TAKE = "<Shift click to take everything>"
L.MAIL_EXPRESS_HINT_RETURN = "<Ctrl click to return it>"
L.MAIL_EXPRESS_HINT_ATTACH = "<Alt click to attach it>"
L.MAIL_RECIPIENTS_TITLE = "Recipients"
L.MAIL_RECIPIENTS_DESC = "Put a button beside the box for whom a mail is to, with a menu of your "
    .. "characters on this realm, the names you sent to last, your friends, and your guildmates."
L.MAIL_RECIPIENTS_TIP = "Pick whom to send to."
L.MAIL_RECIPIENTS_CHARACTERS = "Your Characters"
L.MAIL_RECIPIENTS_RECENT = "Recent"
L.MAIL_RECIPIENTS_FRIENDS = "Friends"
L.MAIL_RECIPIENTS_GUILD = "Guild"
L.MAIL_RECIPIENTS_NONE = "No one to list yet."
L.MAIL_RECIPIENTS_CLEAR = "Recent Recipients"
L.MAIL_RECIPIENTS_CLEAR_BUTTON = "Clear"
L.MAIL_RECIPIENTS_CLEAR_DESC = "Forget the names you sent mail to on this realm."
L.MAIL_RECIPIENTS_CLEAR_ASK = "Clear the recent recipients for this realm?"
L.MAIL_RECIPIENTS_CLEAR_MENU = "Clear Recent Recipients"
L.MAIL_SELECT_TITLE = "Select Mail"
L.MAIL_SELECT_DESC = "Put a checkbox on each mail in the inbox, with buttons that open or return every "
    .. "mail checked. Shift+click a checkbox to check every mail from the last one checked, and "
    .. "Ctrl+click to check every mail from that sender."
L.MAIL_SELECT_OPEN = "Open Selected"
L.MAIL_SELECT_RETURN = "Return Selected"
L.MAIL_SELECT_STOP = "Stop"
L.MAIL_SUMMARY_TITLE = "Mail Summary"
L.MAIL_SUMMARY_DESC = "Say in chat the items you took from the mail once you leave the mailbox, each "
    .. "with how many. The gold the game says itself."
L.MAIL_SUMMARY_CHAT_DESC = "Say what a visit to the mailbox took."
L.MAIL_SUMMARY_LINE = "From the mail: %s" -- the items, in a list
L.MAIL_SUMMARY_MORE = { "%d more item", "%d more items" }
L.MAIL_BANKALT_TITLE = "Bank Alt"
L.MAIL_BANKALT_DESC = "Show a panel beside the mailbox while you write a mail, with the items in your bags "
    .. "that sell at auction for more than a vendor pays, as Quick Post judges them, to mail them to your "
    .. "bank alt. Click one to attach it, or Send to mail them all, up to 12 a mail."
L.MAIL_BANKALT_QUEST = "Quest Items"
L.MAIL_BANKALT_QUEST_DESC = "List quest items that can be sold at auction too. Off leaves them out, so one "
    .. "a quest still needs is never mailed away."
L.MAIL_BANKALT_NO_PRICES_DESC = "Without auction prices, Bank Alt can't tell what sells for more than a "
    .. "vendor pays, so its list stays empty."
L.MAIL_BANKALT_LIMITS = "Sends one mail a click, and never a soulbound item."
L.MAIL_BANKALT_LIMITS_DESC = "Each click on Send mails up to 12 items and waits for the game to say it "
    .. "went. Prices of any age count: your bank alt's Quick Post checks them before it posts."
L.MAIL_BANKALT_SEND = "Send"
L.MAIL_BANKALT_SEND_NEXT = { "Mail %d item to %s.", "Mail %d items to %s." } -- how many, the bank alt
L.MAIL_BANKALT_SEND_LEFT = { "%d more mail after this one.", "%d more mails after this one." }
L.MAIL_BANKALT_ATTACH = "Attach"
L.MAIL_BANKALT_ATTACH_TIP = "Attach every stack of it that fits to the mail you're writing, addressed to "
    .. "your bank alt when it has no recipient yet."
L.MAIL_BANKALT_SUMMARY = { "%d item worth posting", "%d items worth posting" }
L.MAIL_BANKALT_MAILS = { "%d mail, %s in all", "%d mails, %s in all" } -- how many mails, their worth
L.MAIL_BANKALT_ROW_INFO = "x%d   %s each" -- how many in the bags, the price for one
L.MAIL_BANKALT_KEPT_INFO = "x%d   kept out of Send"
L.MAIL_BANKALT_HINT_KEEP = "<Right click to keep it out of Send>"
L.MAIL_BANKALT_HINT_SEND = "<Right click to send it again>"
L.MAIL_BANKALT_TO = "Bank Alt: %s" -- a character's name
L.MAIL_BANKALT_PICK = "Pick Your Bank Alt"
L.MAIL_BANKALT_PICK_TIP = "Pick the character on this realm that Send mails to."
L.MAIL_BANKALT_CLEAR = "No Bank Alt"
L.MAIL_BANKALT_NO_CHARACTERS = "Log in on your other characters with this on to list them."
L.MAIL_BANKALT_NO_ALT = "Pick your bank alt below first."
L.MAIL_BANKALT_IS_SELF = "This is your bank alt."
L.MAIL_BANKALT_BUSY = "Waiting for the last mail to go."
L.MAIL_BANKALT_FORM_USED = "The mail you're writing holds items of your own. Send or remove them first."
L.MAIL_BANKALT_FULL = "The mail you're writing is full."
L.MAIL_BANKALT_NO_POSTAGE = "Not enough money for the postage."
L.MAIL_BANKALT_EMPTY = "Nothing in your bags sells at auction for more than a vendor pays."
L.MAIL_BANKALT_EMPTY_NO_PRICES = "No auction prices yet. Turn on Auction House's Auction Prices, and it "
    .. "scans the auction house when you open it."

-- ItemTooltips (a part with options of its own is a section named by its title, its checkbox under
-- it with the same name: SELLPRICE_TITLE, ITEMCOUNT_TITLE, DISENCHANT_TITLE, SHORTSTATS_TITLE,
-- ITEMQUESTS_TITLE, AUCTIONPRICES_TITLE. The rest are rows under SECTION_MORE_LINES.)
L.ITEMTOOLTIPS_TITLE = "Item Tooltips"
L.ITEMTOOLTIPS_DESC = "Add to item tooltips: the sell price, repair cost, how many you own, what "
    .. "disenchanting gives, and the quests an item is for. Shorten and color stats, and compare "
    .. "crafted gear."
L.ITEMTOOLTIPS_SECTION_GENERAL = "Price Lines"
L.PAIRLINES_TITLE = "Pair Short Lines"
L.PAIRLINES_DESC = "Put two short lines that sit one after the other on one row, the first at "
    .. "the left and the second at the right: how an item binds with \"Unique\", and a shield's "
    .. "armor with its block. The tooltip is a row shorter and nothing moves."
L.NEWITEM_TITLE = "New in Forever"
L.NEWITEM_DESC = "Say \"New in Forever\" on an item Classic never had. An item Forever changed but "
    .. "Classic also had isn't marked."
L.NEWITEM_LINE = "New in Forever" -- the tooltip line
L.ITEMQUESTS_TITLE = "Quests"
L.ITEMQUESTS_DESC = "Name the quests an item is for, from QuestieDB: one it starts, asks for, or "
    .. "gives you to use. Quests in your log come first, and done ones are gray."
L.ITEMQUESTS_LINE = "Quest" -- the tooltip line's label
L.ITEMQUESTS_LEVEL_NAME = "%s %s" -- the quest's level ("[12]"), its name
L.ITEMQUESTS_STATE = "%s %s" -- the quest, where it stands (ITEMQUESTS_IN_LOG or ITEMQUESTS_DONE)
L.ITEMQUESTS_IN_LOG = "(in log)" -- in the quest log
L.ITEMQUESTS_DONE = "(done)" -- the quest is done
L.ITEMQUESTS_MORE = { "%d more quest", "%d more quests" } -- after the lines, the quests not named
L.ITEMQUESTS_LINES = "Lines"
L.ITEMQUESTS_LINES_DESC = "The most quests named on one tooltip. The rest are counted on a last line."
L.ITEMQUESTS_SHOW_IN_LOG = "Quests in Your Log"
L.ITEMQUESTS_SHOW_IN_LOG_DESC = "Name the quests that are in your quest log."
L.ITEMQUESTS_SHOW_OPEN = "Quests Not Done Yet"
L.ITEMQUESTS_SHOW_OPEN_DESC = "Name the quests you haven't taken or done yet."
L.ITEMQUESTS_SHOW_DONE = "Quests You've Done"
L.ITEMQUESTS_SHOW_DONE_DESC = "Name the quests you've already done, in gray."
L.ITEMTOOLTIPS_SHORTSTATS = "Short Stat Text"
L.SHORTSTATS_TITLE = "Short Stat Text"
L.SHORTSTATS_DESC = "Write an Equip: bonus as a plain stat: \"+29 Spell Power\" for \"Equip: "
    .. "Increases damage and healing done by magical spells and effects by up to 29.\""
L.SHORTSTATS_COMBAT = "Attack and Defense"
L.SHORTSTATS_COMBAT_DESC = "Shorten attack power, hit, critical strike, haste, expertise, armor "
    .. "piercing, defense, dodge, parry, and block: \"+2% Hit\"."
L.SHORTSTATS_SPELL = "Spells and Healing"
L.SHORTSTATS_SPELL_DESC = "Shorten spell power, spell damage and healing, a school's damage, and "
    .. "spell piercing: \"+29 Spell Power\"."
L.SHORTSTATS_REGEN = "Mana and Health Regen"
L.SHORTSTATS_REGEN_DESC = "Shorten mana and health restored every 5 seconds: \"+4 Mana Per 5 Sec.\""
L.SHORTSTATS_SKILL = "Skills"
L.SHORTSTATS_SKILL_DESC = "Shorten profession and weapon skill bonuses: \"+5 Fishing Skill\"."
L.ITEMTOOLTIPS_STATCOLORS = "Color Stats"
L.STATCOLORS_DESC = "Show each stat on gear in its own color, such as Strength, Agility, Stamina, "
    .. "Intellect, Spirit, and Equip: bonuses like hit and spell power."
L.CRAFTEDCOMPARE_TITLE = "Compare Crafted Gear"
L.CRAFTEDCOMPARE_DESC = "Compare the gear a recipe in your bags makes with what you wear, whenever "
    .. "the game compares gear. Only gear your class can wear."
L.CRAFTEDCOMPARE_USABLE = "Gear You Can Wear"
L.CRAFTEDCOMPARE_PROFESSIONS = "Gear You Can Wear, Your Professions"
L.CRAFTEDCOMPARE_WHICH = "Recipes"
L.CRAFTEDCOMPARE_WHICH_DESC = "Compare every recipe that makes gear you can wear, or only the recipes "
    .. "of professions you have."
L.DISENCHANT_TITLE = "Disenchant"
L.DISENCHANT_DESC = "On green, blue, and purple weapons and armor, show what disenchanting gives on "
    .. "average. Hold Shift for every outcome and its chance."
L.DISENCHANT_ENCHANTER = "Only with Enchanting"
L.DISENCHANT_ENCHANTER_DESC = "Show the line only on a character who knows Enchanting."
L.DISENCHANT_LINE = "Disenchant"
L.DISENCHANT_NOT_KNOWN = "Not known yet"
L.DISENCHANT_SEEN = "Seen in %d of your disenchants" -- how many disenchants the chances come from
L.DISENCHANT_OUTCOME = "%s  %s" -- chance, amount and material
L.DISENCHANT_CHANCE = "%s%%" -- a number such as 75 or 99.5
L.DISENCHANT_AMOUNT = "%s %s" -- amount (such as 1-2), material
L.DISENCHANT_RANGE = "%d-%d" -- fewest, most
L.DISENCHANT_UNKNOWN_ITEM = "Item %d" -- item ID, while its name isn't loaded
L.SELLPRICE_TITLE = "Sell Price" -- [game: SELL_PRICE]
L.SELLPRICE_DESC = "Show the vendor price of the whole stack. Hold Shift to see one item."
L.REPAIRCOST_TITLE = "Repair Cost"
L.REPAIRCOST_DESC = "Show what repairing damaged gear costs, on gear you wear or carry, without "
    .. "needing a merchant's repair cursor."
L.REPAIRCOST_LINE = "Repair Cost"

-- Price lines in item tooltips
L.PRICE_MODE = "Price For"
L.PRICE_MODE_DESC = "Whether prices are for the whole stack or one item. Hold Shift for the other."
L.PRICE_MODE_STACK = "Whole Stack, Shift for One"
L.PRICE_MODE_ONE = "One Item, Shift for Stack"
L.PRICE_ALIGN_DESC = "Where the coins and the item count go: at the tooltip's right edge, or "
    .. "right after the label."
L.PRICE_COLOR = "Quantity Color"
L.PRICE_COLOR_DESC = "The color of the x20 quantity on this line."
L.PRICE_COLOR_GRAY = "Gray"
L.PRICE_COLOR_WHITE = "White"
L.PRICE_COLOR_GOLD = "Gold"
L.PRICE_LINE = "%s %s:" -- line name, quantity
L.PRICE_QUANTITY = "x%d" -- how many items the price is for
L.PRICE_INLINE = "%s  %s" -- padded label, coins
L.PRICE_INFO_LINE = "%s:" -- line name, on a price-style line with text instead of coins

-- AuctionTotals
L.AUCTIONTOTALS_TITLE = "Auction Totals"
L.AUCTIONTOTALS_DESC = "On the auction house's Auctions page, show next to Cancel Auction what your "
    .. "auctions are listed for in all, and how much has sold and is on its way."
L.AUCTIONTOTALS_FORMAT = "Listed: %s   Sold: %s"
L.AUCTIONTOTALS_PARTIAL = "%s +"

-- QuickPost
L.QUICKPOST_TITLE = "Quick Post"
L.QUICKPOST_DESC = "Beside the auction house, list the items in your bags that sell there for more "
    .. "than a vendor pays, each with a Post button."
L.QUICKPOST_NO_PRICES_DESC = "Without auction prices, Quick Post can't tell what sells for more than "
    .. "a vendor pays, so its list stays empty."
L.QUICKPOST_LIMITS = "Posts at the lowest price seen in the last day or checked just now, and only on your "
    .. "click."
L.QUICKPOST_LIMITS_DESC = "An item is listed only when its lowest auction price was seen in the last "
    .. "24 hours, by Auction Prices' scan, your own search, or a check. Post puts up one piece of gear, or "
    .. "all you carry of a trade good, at that price, for the duration you last picked on the Sell tab. It "
    .. "never undercuts, and nothing is posted without your click. A check waits while the auction house "
    .. "shows one item's auctions, since every check's answer would redraw them."
L.QUICKPOST_POST = "Post"
L.QUICKPOST_UNHIDE = "Show"
-- Two lines beside the Rescan button: how many, then what they're worth.
L.QUICKPOST_SUMMARY = { "%d item worth posting\n%s in all", "%d items worth posting\n%s in all" }
L.QUICKPOST_HIDDEN_SUMMARY = { "%d item kept off the list", "%d items kept off the list" }
L.QUICKPOST_EMPTY = "Nothing in your bags sells here for more than a vendor pays, at the prices seen "
    .. "in the last day. A new scan may find more."
L.QUICKPOST_EMPTY_NO_PRICES = "No auction prices yet. Turn on Auction House's Auction Prices, and "
    .. "it scans the auction house when you open it."
L.QUICKPOST_HIDDEN_EMPTY = "No items are kept off the list. Right-click an item in it to keep it off."
L.QUICKPOST_HIDDEN = "Hidden (%d)"
L.QUICKPOST_BACK = "Back"
L.QUICKPOST_ROW_INFO = "x%d   %s each" -- how many in the bags, the price for one
-- After the quantity box: how many in the bags, the price for one.
L.QUICKPOST_ROW_INFO_OF = "/ %d   %s each"
L.QUICKPOST_HIDDEN_INFO = "x%d in your bags"
L.QUICKPOST_ITEM = "Item %d" -- an item ID, while its name loads
L.QUICKPOST_SEARCH_MENU = "Search the Auction House"
L.QUICKPOST_HIDE_MENU = "Hide from List"
L.QUICKPOST_UNHIDE_MENU = "Show in List"
L.QUICKPOST_HINT_SEARCH = "<Click to search the auction house for it>"
L.QUICKPOST_HINT_HIDE = "<Right click to hide it from the list>"
L.QUICKPOST_HINT_UNHIDE = "<Right click to show it in the list again>"
L.QUICKPOST_BUSY = "Waiting for the auction house."
L.QUICKPOST_SELL_TAB = "The Sell tab holds a post you didn't confirm. Post from the Sell tab once, or "
    .. "reload, to clear it."
L.QUICKPOST_PRICE = "Post Price"
L.QUICKPOST_PRICE_DESC = "How Post gets its price: the lowest seen in the last day, or a check of the "
    .. "lowest price now with the first click, then a post with the next."
L.QUICKPOST_PRICE_SEEN = "Last Seen Price"
L.QUICKPOST_PRICE_CHECK = "Check Price First"
L.QUICKPOST_QUEST = "Quest Items"
L.QUICKPOST_QUEST_DESC = "List quest items that can be sold at auction too. Off leaves them out, so one "
    .. "a quest still needs is never a click from sold."
L.QUICKPOST_TIP_CUT = "Auction House Cut"
L.QUICKPOST_TIP_CUT_DESC = "Show the auction house's cut on the Post button's tooltip. What you receive is "
    .. "shown either way."
L.QUICKPOST_VENDOR = "Vendor Price"
L.QUICKPOST_VENDOR_DESC = "Show what a vendor pays for the same items on the Post button's tooltip."
L.QUICKPOST_RECEIVE = "You Receive" -- what a sale pays: the total price less the auction house's cut
L.QUICKPOST_CHECK = "Check"
L.QUICKPOST_CHECKING = "Checking the price."
L.QUICKPOST_NO_LISTINGS = "Nobody else is selling it, so it posts at the price last seen."
L.QUICKPOST_NO_ANSWER = "The auction house didn't answer the last check."
L.QUICKPOST_HINT_CHECK = "<Click to check the lowest price now>"
L.QUICKPOST_CHECK_LISTINGS = "Prices can't be checked while the auction house shows one item's auctions, "
    .. "or the Sell tab holds an item."
L.QUICKPOST_RESCAN = "Rescan"
L.QUICKPOST_STOP = "Stop"
L.QUICKPOST_RESCAN_DESC = "Checks the lowest price of every item listed, and of items whose last price is "
    .. "over a day old, one search each."
L.QUICKPOST_RESCANNING = "Checking prices: %d of %d"
L.QUICKPOST_QUANTITY = "Quantity" -- [game: AUCTION_HOUSE_QUANTITY_LABEL]
L.QUICKPOST_QUANTITY_DESC = "How many to post. It starts at all of them each time you open the auction house."
L.QUICKPOST_UNIT_PRICE = "Unit Price" -- [game: AUCTION_HOUSE_UNIT_PRICE_LABEL]
L.QUICKPOST_TOTAL_PRICE = "Total Price" -- [game: AUCTION_HOUSE_TOTAL_PRICE_LABEL]
L.QUICKPOST_CUT = "Auction House Cut:" -- [game: AUCTION_HOUSE_CUT_COLON]
L.QUICKPOST_DEPOSIT = "Deposit" -- [game: AUCTION_HOUSE_DEPOSIT_LABEL]
L.QUICKPOST_DURATION = "Duration" -- [game: AUCTION_HOUSE_DURATION_LABEL]
L.QUICKPOST_DURATION_1 = "2 Hours" -- [game: AUCTION_DURATION_ONE]
L.QUICKPOST_DURATION_2 = "8 Hours" -- [game: AUCTION_DURATION_TWO]
L.QUICKPOST_DURATION_3 = "24 Hours" -- [game: AUCTION_DURATION_THREE]
L.QUICKPOST_NO_DEPOSIT = "You don't have enough money for the deposit" -- [game: AUCTION_HOUSE_SELL_FRAME_ERROR_DEPOSIT]

-- RecipeShopping
L.RECIPESHOPPING_TITLE = "Recipe Shopping"
L.RECIPESHOPPING_DESC = "Beside the auction house, list the materials the recipes you track still "
    .. "need, less what you have, each with its lowest price and a Buy button."
L.RECIPESHOPPING_VENDOR = "Vendor Materials"
L.RECIPESHOPPING_VENDOR_DESC = "List materials a vendor sells too, with a vendor's bag on their icon, "
    .. "since a vendor is often cheaper. Off leaves them out."
L.RECIPESHOPPING_HAVE_ALL = "Materials You Have"
L.RECIPESHOPPING_HAVE_ALL_DESC = "List materials you already have enough of too, after those still to "
    .. "buy, so the list is everything your tracked recipes need."
L.RECIPESHOPPING_LIMITS ="Buys only on your second click, after showing the real total."
L.RECIPESHOPPING_LIMITS_DESC = "Buy first asks the auction house for the price of what's still needed "
    .. "and shows the total; nothing is bought until you click Buy Now. A trade good is bought all at "
    .. "once at the price the auction house quoted, anything else one auction a click, the cheapest with "
    .. "a buyout. What you have is counted as the game's recipe tracker counts it. A price check waits "
    .. "while the auction house shows one item's auctions, since each answer would redraw them."
L.RECIPESHOPPING_BUY = "Buy"
L.RECIPESHOPPING_UNHIDE = "Show"
L.RECIPESHOPPING_BUY_NOW = "Buy Now"
L.RECIPESHOPPING_GET_PRICE = "Get Price"
L.RECIPESHOPPING_CANCEL = "Cancel"
L.RECIPESHOPPING_SUMMARY = { "%d material to buy", "%d materials to buy" }
L.RECIPESHOPPING_SUMMARY_TOTAL = "About %s in all"
L.RECIPESHOPPING_HIDDEN_SUMMARY = { "%d material kept off the list", "%d materials kept off the list" }
L.RECIPESHOPPING_EMPTY_UNTRACKED = "No tracked recipes. Track a recipe in your professions window, and "
    .. "what it still needs shows here."
L.RECIPESHOPPING_EMPTY_DONE = "You have everything your tracked recipes need. To buy more, set how many "
    .. "to make under Recipes."
L.RECIPESHOPPING_HIDDEN_EMPTY = "No materials are kept off the list. Right-click one in it to keep it off."
L.RECIPESHOPPING_HIDDEN = "Hidden (%d)"
L.RECIPESHOPPING_BACK = "Back"
L.RECIPESHOPPING_RECIPES = "Recipes (%d)" -- the tracked recipes
L.RECIPESHOPPING_RECIPES_SUMMARY = { "%d tracked recipe", "%d tracked recipes" }
L.RECIPESHOPPING_CRAFTS = "Crafts" -- beside a number: how many times to make a recipe
L.RECIPESHOPPING_CRAFTS_DESC = "How many times you want to make it. The shopping list beside the "
    .. "auction house is what's still missing for that many, and the recipe tracker counts to the same."
L.RECIPESHOPPING_CRAFTS_INFO = { "Materials for %d craft", "Materials for %d crafts" }
L.RECIPESHOPPING_ROW_INFO = "Need %d   %s each" -- how many are still needed, the price for one
L.RECIPESHOPPING_ROW_NO_PRICE = "Need %d   No price yet"
L.RECIPESHOPPING_ROW_NONE = "Need %d   None listed"
L.RECIPESHOPPING_ROW_HAVE = "Have %d of %d" -- a material you have enough of: how many, of how many needed
L.RECIPESHOPPING_HIDDEN_INFO = "Kept off the list"
L.RECIPESHOPPING_ITEM = "Item %d" -- an item ID, while its name loads
L.RECIPESHOPPING_SEARCH_MENU = "Search the Auction House"
L.RECIPESHOPPING_HIDE_MENU = "Hide from List"
L.RECIPESHOPPING_UNHIDE_MENU = "Show in List"
L.RECIPESHOPPING_HINT_SEARCH = "<Click to search the auction house for it>"
L.RECIPESHOPPING_HINT_HIDE = "<Right click to hide it from the list>"
L.RECIPESHOPPING_HINT_UNHIDE = "<Right click to show it in the list again>"
L.RECIPESHOPPING_HINT_BUY = "<Click to see the price before buying>"
L.RECIPESHOPPING_NEED = "Still Needed"
L.RECIPESHOPPING_HAVE = "You Have"
L.RECIPESHOPPING_LOWEST = "Lowest Price"
L.RECIPESHOPPING_LISTED = "Listed"
L.RECIPESHOPPING_CHECKED = "Price Checked"
L.RECIPESHOPPING_SEEN = "Price Seen"
L.RECIPESHOPPING_FOR = "For: %s" -- the tracked recipes that need it
L.RECIPESHOPPING_VENDOR_NOTE = "A vendor sells it, likely for less."
L.RECIPESHOPPING_CHECKING = "Checking the price."
L.RECIPESHOPPING_NO_ANSWER = "The auction house didn't answer."
L.RECIPESHOPPING_BUSY = "Waiting for the auction house."
L.RECIPESHOPPING_BUSY_BOX = "Finish or cancel the purchase you started."
L.RECIPESHOPPING_BUSY_BLIZZARD = "Finish the purchase open in the auction house first."
L.RECIPESHOPPING_NONE_LISTED = "None listed with a buyout price."
L.RECIPESHOPPING_BOX_ITEM = "%s x%d" -- an item's name, how many
L.RECIPESHOPPING_WAITING = "Waiting for the price..."
L.RECIPESHOPPING_BUYING = "Buying..."
L.RECIPESHOPPING_ONLY_LISTED = "Only %d of the %d you need are listed."
L.RECIPESHOPPING_RAISED = "%s more than the last check found."
L.RECIPESHOPPING_NO_MONEY = "You don't have enough money."
L.RECIPESHOPPING_EXPIRED = "The price is no longer held. Get it again to buy."
L.RECIPESHOPPING_FAILED = "The purchase didn't go through."
L.RECIPESHOPPING_UNAVAILABLE = "The auction house can't quote that many. Checking how many are listed."
L.RECIPESHOPPING_RETRY = "It sells as a trade good. Get its price again to buy."
L.RECIPESHOPPING_RESCAN = "Rescan"
L.RECIPESHOPPING_STOP = "Stop"
L.RECIPESHOPPING_RESCAN_DESC = "Checks the lowest price, and how many are listed, of every material in the "
    .. "list, one search each."
L.RECIPESHOPPING_RESCANNING = "Checking prices: %d of %d"
L.RECIPESHOPPING_CHECK_LISTINGS = "Prices can't be checked while the auction house shows one item's "
    .. "auctions or the Sell tab holds an item."

-- Bags
L.BAGS_TITLE = "Bags"
L.BAGS_DESC = "Count your free bag slots, open containers by themselves, make deleting quicker, and "
    .. "put a stone, oil, or poison on your weapon with a right click."

-- BagSlotCounter
L.BAGSLOTCOUNTER_TITLE = "Bag Slot Counter"
L.BAGSLOTCOUNTER_DESC = "Show how many bag slots are free on the bag buttons, in orange when few are "
    .. "left and red when none are."
L.BAGSLOTCOUNTER_COLOR = "Color when Low"
L.BAGSLOTCOUNTER_COLOR_DESC = "Turn the count red when no slots are free, and orange when this many "
    .. "or fewer are."
L.BAGSLOTCOUNTER_LOW_SLOTS = "Orange At"
L.BAGSLOTCOUNTER_LOW_SLOTS_DESC = "Turn the count orange when this many slots or fewer are free."
L.BAGSLOTCOUNTER_LOW_SLOTS_OFF = "Off"
L.BAGSLOTCOUNTER_SECTION_COUNT = "Free Slots"
L.BAGSLOTCOUNTER_SHOW = "Show Free Slots"
L.BAGSLOTCOUNTER_SHOW_DESC = "The total on the backpack button, or each bag's own count on its button."
L.BAGSLOTCOUNTER_SHOW_BACKPACK = "All on Backpack"
L.BAGSLOTCOUNTER_SHOW_EACH = "Per Bag"
L.BAGSLOTCOUNTER_SPECIAL = "Count Special Bags"
L.BAGSLOTCOUNTER_SPECIAL_DESC = "Also count bags that only hold some items, such as quivers, ammo "
    .. "pouches, soul bags, and herb bags."
L.BAGSLOTCOUNTER_REAGENT = "Reagent Bag" -- [game: BAG_NAME_BAG_REAGENT]
L.BAGSLOTCOUNTER_REAGENT_DESC = "Where the reagent bag's free slots show: on its own button, added to "
    .. "the backpack's count, or not at all."
L.BAGSLOTCOUNTER_REAGENT_OWN = "On Its Own Button"
L.BAGSLOTCOUNTER_REAGENT_TOTAL = "Added to the Backpack"
L.BAGSLOTCOUNTER_REAGENT_OFF = "Off"
L.BAGSLOTCOUNTER_SIZE = "Text Size"
L.BAGSLOTCOUNTER_SIZE_DESC = "How big the count is, in the game's own number fonts."
L.BAGSLOTCOUNTER_SIZE_SMALL = "Small"
L.BAGSLOTCOUNTER_SIZE_NORMAL = "Normal"
L.BAGSLOTCOUNTER_SIZE_LARGE = "Large"
L.BAGSLOTCOUNTER_SIZE_HUGE = "Huge"
L.BAGSLOTCOUNTER_POSITION = "Text Position"
L.BAGSLOTCOUNTER_POSITION_DESC = "Where on the bag button the count sits."
L.BAGSLOTCOUNTER_CONTROLLER = "Bag Button on Screen"
L.BAGSLOTCOUNTER_CONTROLLER_DESC = "For the controller interface, which hides the bag buttons: show a "
    .. "backpack button with your free bag slots while it's on."
L.BAGSLOTCOUNTER_HUD_TITLE = "Bags" -- the controller button's tooltip title
L.BAGSLOTCOUNTER_HUD_BAG = "Bag %d" -- a bag the game gives no name
L.BAGSLOTCOUNTER_HUD_FREE = "%d of %d free"

-- BankSnapshot
L.BANKSNAPSHOT_TITLE = "Bank Snapshot"
L.BANKSNAPSHOT_DESC = "Add a bank button to your bag window that shows your bank as you last saw it, "
    .. "from anywhere."
L.BANKSNAPSHOT_NOTICE = "Your bank shows once you've opened it with this on."
L.BANKSNAPSHOT_NOTICE_DESC = "The button is in the game's own bag window. With a bag addon, type "
    .. "/fpp bank instead."
L.BANKSNAPSHOT_BUTTON = "Bag Window Button"
L.BANKSNAPSHOT_BUTTON_DESC = "Where the bank button sits in your bag window's title bar."
L.BANKSNAPSHOT_BUTTON_OFF = "No Button"
L.BANKSNAPSHOT_SEEN = "Last seen %s" -- how long ago, such as "3h ago"
L.BANKSNAPSHOT_NEVER = "Not seen yet"
L.BANKSNAPSHOT_EMPTY = "Open your bank once with Bank Snapshot on to see it here."
L.BANKSNAPSHOT_HINT = "<Click to see your bank>"
L.BANKSNAPSHOT_COMMAND = "show your bank as you last saw it"
L.BANKSNAPSHOT_OFF = "Bank Snapshot is off."
L.BANKSNAPSHOT_BINDING = "Show Bank Snapshot" -- in Blizzard's Key Bindings

-- ProfessionTooltips
L.PROFTOOLTIPS_TITLE = "Gathering Skill Tooltips" -- Profession Tooltips up to 1.4.0
-- Headers over its options in Settings
L.PROFTOOLTIPS_SECTION_GATHERING = "Gathering"
L.PROFTOOLTIPS_SECTION_LOCKS = "Locks"
L.PROFTOOLTIPS_SECTION_ITEMS = "In Your Bags"
L.PROFTOOLTIPS_DESC = "Show the skill a herb, ore, skinnable creature, or locked box or chest "
    .. "needs, colored by how hard it is for you, like recipes at a trainer."
L.PROFTOOLTIPS_SHOW = "Show Skills"
L.PROFTOOLTIPS_SHOW_DESC = "Show gathering skills only for professions you have, or always (in red "
    .. "without the profession)."
L.PROFTOOLTIPS_SHOW_KNOWN = "With the Profession"
L.PROFTOOLTIPS_SHOW_ALWAYS = "Always"
L.PROFTOOLTIPS_HERBALISM = "Herbs"
L.PROFTOOLTIPS_HERBALISM_DESC = "Show the Herbalism skill a herb needs when you point at it, in "
    .. "the world or on the minimap."
L.PROFTOOLTIPS_MINING = "Ore"
L.PROFTOOLTIPS_MINING_DESC = "Show the Mining skill a vein or deposit needs when you point at "
    .. "it, in the world or on the minimap."
L.PROFTOOLTIPS_SKINNING = "Creatures"
L.PROFTOOLTIPS_SKINNING_DESC = "Show the Skinning skill a beast needs, from its level."
L.PROFTOOLTIPS_LOCKPICKING = "Lockpicking"
L.PROFTOOLTIPS_LOCKPICKING_DESC = "Show the Lockpicking skill a locked lockbox or chest needs, "
    .. "if you can pick locks."
L.PROFTOOLTIPS_BLACKSMITHING = "Skeleton Keys"
L.PROFTOOLTIPS_BLACKSMITHING_DESC = "Show the lock skill to blacksmiths too, colored against their best "
    .. "skeleton key, and the skill each key opens in its tooltip."
L.PROFTOOLTIPS_KEY = "Opens locks up to %s (%d)" -- profession, skill
L.PROFTOOLTIPS_ITEMS = "Items"
L.PROFTOOLTIPS_ITEMS_DESC = "Show in herb, ore, stone, and lockbox tooltips the skill needed to "
    .. "gather or open them."
L.PROFTOOLTIPS_REQUIRES = "Requires %s (%d)" -- profession, skill [game: ITEM_MIN_SKILL]
L.PROFTOOLTIPS_YOURS = "Your %s skill: %d" -- profession, the player's skill
L.PROFTOOLTIPS_GATHERED = "Gathered with %s (%d)" -- profession, skill
L.PROFTOOLTIPS_HERBALISM_NAME = "Herbalism" -- until the client gives its own name [game: HERBALISM]
L.PROFTOOLTIPS_MINING_NAME = "Mining" -- [game: MINING]
L.PROFTOOLTIPS_SKINNING_NAME = "Skinning" -- [game: SKINNING]
L.PROFTOOLTIPS_LOCKPICKING_NAME = "Lockpicking"
-- Creature types that can be skinned, exactly as the game names them.
L.PROFTOOLTIPS_BEAST = "Beast" -- [game: CreatureType.1]
L.PROFTOOLTIPS_DRAGONKIN = "Dragonkin" -- [game: CreatureType.2]


-- WaylaidCrates
L.WAYLAIDCRATES_TITLE = "Waylaid Crates"
L.WAYLAIDCRATES_DESC = "Help fill your Waylaid Crates: what each bundle a crate takes costs at auction, and an "
    .. "auction house category listing every item your crates still need, priced by Auction "
    .. "Prices."
L.WAYLAIDCRATES_COSTS = "Bundle Costs"
L.WAYLAIDCRATES_COSTS_DESC = "On a Waylaid Crate, show what buying each bundle it takes costs "
    .. "at the auction house (the count times the item's lowest buyout), beside or under each "
    .. "bundle."
L.WAYLAIDCRATES_NO_PRICES = "Bundle Costs needs Auction House's Auction Prices."
L.WAYLAIDCRATES_NO_PRICES_DESC = "Without auction prices, Bundle Costs has nothing to price, so a "
    .. "crate's tooltip shows its bundles as the game does, with no costs."
L.WAYLAIDCRATES_SAMPLE = "To see the costs, pick the crate in Auction Prices' preview."
L.WAYLAIDCRATES_SAMPLE_DESC = "The page shows the item tooltip once, in Auction Prices' band: Bundle Costs "
    .. "draws its costs on the crate there."
L.WAYLAIDCRATES_COSTS_POSITION = "Position"
L.WAYLAIDCRATES_COSTS_POSITION_DESC = "Choose where each bundle's cost goes on the crate's tooltip."
L.WAYLAIDCRATES_COSTS_BELOW = "Under Each Bundle"
L.WAYLAIDCRATES_COSTS_BESIDE = "Beside Each Bundle"
L.WAYLAIDCRATES_NO_PRICE = "No price"
L.WAYLAIDCRATES_LIST = "Auction House Category"
L.WAYLAIDCRATES_LIST_DESC = "Add a Waylaid Crates category to the auction house, at the top or the "
    .. "bottom, listing every item your crates still need, less what's in your bags and bank."
L.WAYLAIDCRATES_LIST_POSITION = "Position"
L.WAYLAIDCRATES_LIST_POSITION_DESC = "Choose where the Waylaid Crates category goes in the auction "
    .. "house's list."
L.WAYLAIDCRATES_LIST_TOP = "Top of the List"
L.WAYLAIDCRATES_LIST_BOTTOM = "Bottom of the List"
L.WAYLAIDCRATES_CATEGORY = "Waylaid Crates"
L.WAYLAIDCRATES_NEEDS = "Waylaid Crate Needs"
L.WAYLAIDCRATES_NO_CRATES = "No Waylaid Crates in your bags."
L.WAYLAIDCRATES_DONE = "Your bags hold everything your crates need."
L.WAYLAIDCRATES_HINT = "<Click to list these items>"
L.WAYLAIDCRATES_NOT_FOUND = "Unknown item" -- an item name not found in the client or saved prices
L.WAYLAIDCRATES_NONE_LISTED = "None listed" -- no auctions up for the item

-- Upgrade Arrows
L.UPGRADEARROWS_TITLE = "Upgrade Arrows"
L.UPGRADEARROWS_DESC = "Put Blizzard's green arrow on gear that beats what you wear, judged by stat weights for "
    .. "your class and talent tree, in your bags, at merchants, on loot, on quest rewards, and "
    .. "in the auction house."
L.UPGRADEARROWS_NOTICE = "A quick guide, not a sim: tune the weights to how you play." -- a gray row atop the module
L.UPGRADEARROWS_NOTICE_DESC = "The default weights are a starting point from Classic stat values. "
    .. "Change them on its own page (/fpp weights)."
L.UPGRADEARROWS_PART_SCORE = "scoring items" -- its row on the Profiler page
L.UPGRADEARROWS_DOWNGRADES = "Downgrades"
L.UPGRADEARROWS_DOWNGRADES_DESC = "Also mark gear that's worse than what you wear, with a red arrow "
    .. "pointing down and its percentage."
L.UPGRADEARROWS_HIGHER = "Higher Level Gear"
L.UPGRADEARROWS_HIGHER_DESC = "Also mark gear you're not high enough level to wear yet, up to Levels "
    .. "Ahead above you, so you know what to keep for later."
L.UPGRADEARROWS_AHEAD = "Levels Ahead"
L.UPGRADEARROWS_AHEAD_DESC = "How many levels above yours an item may need and still be marked."
L.UPGRADEARROWS_AHEAD_FORMAT = "+%d" -- levels above the player's
L.UPGRADEARROWS_LATER = "Gear for Later"
L.UPGRADEARROWS_LATER_DESC = "How to mark an upgrade you're not high enough level to wear yet. Its "
    .. "tooltip says the level it's usable at."
L.UPGRADEARROWS_LATER_GRAY = "Gray Arrow"
L.UPGRADEARROWS_LATER_SAME = "Same as Upgrades"
L.UPGRADEARROWS_LATER_LINE = "Usable At" -- the tooltip line's label for an upgrade you can't wear yet
L.UPGRADEARROWS_LATER_LEVEL = "Level %d" -- the level an upgrade for later is usable at
-- the tooltip line's label for the bag item a hand item is judged with, against a worn two-hander
L.UPGRADEARROWS_PAIRED_LINE = "Paired With"
L.UPGRADEARROWS_ARMOR = "Only My Armor Type"
L.UPGRADEARROWS_ARMOR_DESC = "Leave armor lighter than the heaviest kind you can wear unmarked, so you "
    .. "stay in your class's armor as you level. Cloaks, jewelry, and weapons aren't affected."
L.UPGRADEARROWS_HITCAP = "Hit Cap"
L.UPGRADEARROWS_HITCAP_DESC = "Count an item's hit only up to your hit cap against raid bosses, "
    .. "with the rest of what you wear, so hit you no longer need adds nothing. A dual wielder's cap "
    .. "is the one for auto attacks."
L.UPGRADEARROWS_TANKDAMAGE = "Tank Damage"
L.UPGRADEARROWS_TANKDAMAGE_DESC = "Scale a tank's threat stats (attack power, hit, crit, expertise, "
    .. "weapon damage, and a Protection Paladin's spell damage and mana) against the stats that keep "
    .. "you alive. Below 100% favors survival, above it favors damage."
L.UPGRADEARROWS_TANKDAMAGE_NEEDS = "Needs a tank's talent tree, judged by Forever++'s own stat weights."
L.UPGRADEARROWS_TOOLS ="Ignore Profession Tools"
L.UPGRADEARROWS_TOOLS_DESC = "Leave fishing poles and tools like the Mining Pick, Blacksmith "
    .. "Hammer, and Skinning Knife unmarked, since you carry them for a profession, not to fight with."
L.UPGRADEARROWS_SECTION_ARROW = "Arrow"
L.UPGRADEARROWS_CORNER_DESC = "Which corner of the icon the arrow sits in."
L.UPGRADEARROWS_DOWNCORNER = "Downgrade Corner"
L.UPGRADEARROWS_DOWNCORNER_DESC = "Which corner of the icon a downgrade's red arrow sits in."
L.UPGRADEARROWS_SIZE = "Arrow Size"
L.UPGRADEARROWS_PERCENT_ICON = "Percentage"
L.UPGRADEARROWS_PERCENT_ICON_DESC = "Also write the upgrade beside the arrow on the icon, such as +12%. "
    .. "An upgrade over an empty slot has no percentage."
L.UPGRADEARROWS_PROFILE = "Profile"
L.UPGRADEARROWS_PROFILE_DESC = "Whose stat weights to judge gear by: your talent tree with the most "
    .. "points, or one you pick. Feral Bear is for a Druid who tanks. Your primary and secondary "
    .. "talents each keep their own pick."
L.UPGRADEARROWS_PROFILE_AUTO = "Auto (by talents)"
L.UPGRADEARROWS_PROFILE_TREE = "Tree %d" -- a talent tab, before its name is known
L.UPGRADEARROWS_PROFILE_BEAR = "Feral Bear (Druid)"
L.UPGRADEARROWS_THRESHOLD = "Upgrade Threshold"
L.UPGRADEARROWS_THRESHOLD_DESC = "How much better an item's score must be than what you wear to get "
    .. "an arrow. At 0%, anything better does."
L.UPGRADEARROWS_TOOLTIP = "Tooltip"
L.UPGRADEARROWS_TOOLTIP_DESC = "Where the arrow and the percentage go in the tooltip of an item that "
    .. "beats what you wear: to the right of its name, on an Upgrade line of their own, or nowhere."
L.UPGRADEARROWS_TOOLTIP_NAME = "Beside the Name"
L.UPGRADEARROWS_TOOLTIP_LINE = "Own Line"
L.UPGRADEARROWS_TOOLTIP_OFF = "Off"
L.UPGRADEARROWS_LINE = "Upgrade" -- the Own Line's label
L.UPGRADEARROWS_EMPTY_SLOT = "empty slot" -- an upgrade over nothing worn, on a client without the arrow art
L.UPGRADEARROWS_SCORES = "Scores"
L.UPGRADEARROWS_SCORES_DESC = "Also show every piece of gear's score, and the score of what you "
    .. "wear in its place, to check the weights."
L.UPGRADEARROWS_BAGS_DESC = "Mark upgrades in your bags."
L.UPGRADEARROWS_REAGENT_BAG = "Ignore Reagent Bag"
L.UPGRADEARROWS_REAGENT_BAG_DESC = "Leave everything in your reagent bag unmarked, since it holds "
    .. "tools you carry for a profession, like a Mining Pick, not gear to wear."
L.UPGRADEARROWS_BANK_DESC = "Mark upgrades in the bank."
L.UPGRADEARROWS_MERCHANT_DESC = "Mark upgrades a merchant sells."
L.UPGRADEARROWS_LOOT_DESC = "Mark upgrades in the loot window and on loot rolls, before you pick Need."
L.UPGRADEARROWS_QUESTS_DESC = "Mark the quest reward choice that is the biggest upgrade, at the top "
    .. "right of its icon."
L.UPGRADEARROWS_AUCTION_DESC = "Mark upgrades in the auction house's search results. An item with a "
    .. "random suffix is judged without the suffix's stats there."
L.UPGRADEARROWS_PERCENT = "%+.0f%%" -- the upgrade on an item's icon, such as +12%
L.UPGRADEARROWS_PERCENT_TOOLTIP = "%s%%" -- the upgrade in a tooltip, signed, such as +12.43% or -9.5%
L.UPGRADEARROWS_SCORE_LINE = "Score"
L.UPGRADEARROWS_SCORE_VALUE = "%s (worn %s)" -- the item's score, the score of what it would replace (4.6)
L.UPGRADEARROWS_SCORE_NONE = "%s (nothing worn)"
L.UPGRADEARROWS_SCORE_WORN = "%s (worn)" -- the score of an item you're wearing
L.UPGRADEARROWS_OTHER_ADDON = "The UpgradeArrow addon is on too, so upgrades get two arrows."
L.UPGRADEARROWS_OTHER_ADDON_DESC = "Turn one of the two off to see one arrow on each upgrade."
L.UPGRADEARROWS_LEVELINGBIS = "Gear is judged by Forever Leveling BiS's stat weights for your spec."
L.UPGRADEARROWS_LEVELINGBIS_DESC = "The stat weights you set on this part's page are kept, but not used "
    .. "meanwhile."
L.UPGRADEARROWS_COMMAND = "open Upgrade Arrows' page, with a weight slider per stat for any class and tree"
L.UPGRADEARROWS_PAGE_TITLE = "Stat Weights" -- the part's own page, on the Settings page's Tools tab
L.UPGRADEARROWS_PAGE_USED = "Judging gear by %s now." -- a profile's name
L.UPGRADEARROWS_PAGE_USED_AUTO = "Judging gear by %s now, your tree with the most points (%d)." -- name, points
L.UPGRADEARROWS_PAGE_USED_GUESS = "Judging gear by %s now, a guess until you spend talent points."
L.UPGRADEARROWS_PAGE_NOTE = "A weight is what one point of the stat is worth, or 1% of a chance stat. An "
    .. "item's score is its stats times these weights, and an arrow means a higher score than "
    .. "what you wear."
L.UPGRADEARROWS_PAGE_GUIDE = "The arrows are a quick guide, not a sim: the defaults are a starting point "
    .. "from Classic stat values, so tune them to how you play."
-- An item stat that counts toward two of the page's weights, then those two weights' names. Spell
-- Power is the game's name for the stat (ITEM_MOD_SPELL_POWER_SHORT in English); no tag, since
-- that string is a phrase in Russian and the client's other one is hyphenated in German.
L.UPGRADEARROWS_PAGE_SPELL_POWER = "Spell Power on an item counts toward two weights: %s and %s."
-- [quotes: STAT_ATTACK_POWER]
L.UPGRADEARROWS_PAGE_ATTACK_POWER = "Attack Power on an item counts toward two weights: %s and %s."
L.UPGRADEARROWS_PAGE_CLASS = "Class"
L.UPGRADEARROWS_PAGE_CLASS_DESC = "Whose weights to show. Another class's weights are kept for when "
    .. "you play it."
L.UPGRADEARROWS_PAGE_TREE = "Tree"
L.UPGRADEARROWS_PAGE_PROFILE_NAME = "%s (%s)" -- a talent tree's name, its class
L.UPGRADEARROWS_PAGE_OTHER_CLASS = "These weights apply when you play a %s." -- a class's name
-- The talent trees of each class, for a class the client has no talent data for.
L.UPGRADEARROWS_TAB_WARRIOR_1 = "Arms"
L.UPGRADEARROWS_TAB_WARRIOR_2 = "Fury"
L.UPGRADEARROWS_TAB_WARRIOR_3 = "Protection"
L.UPGRADEARROWS_TAB_PALADIN_1 = "Holy"
L.UPGRADEARROWS_TAB_PALADIN_2 = "Protection"
L.UPGRADEARROWS_TAB_PALADIN_3 = "Retribution"
L.UPGRADEARROWS_TAB_HUNTER_1 = "Beast Mastery"
L.UPGRADEARROWS_TAB_HUNTER_2 = "Marksmanship"
L.UPGRADEARROWS_TAB_HUNTER_3 = "Survival"
L.UPGRADEARROWS_TAB_ROGUE_1 = "Assassination"
L.UPGRADEARROWS_TAB_ROGUE_2 = "Combat"
L.UPGRADEARROWS_TAB_ROGUE_3 = "Subtlety"
L.UPGRADEARROWS_TAB_PRIEST_1 = "Discipline"
L.UPGRADEARROWS_TAB_PRIEST_2 = "Holy"
L.UPGRADEARROWS_TAB_PRIEST_3 = "Shadow"
L.UPGRADEARROWS_TAB_SHAMAN_1 = "Elemental"
L.UPGRADEARROWS_TAB_SHAMAN_2 = "Enhancement"
L.UPGRADEARROWS_TAB_SHAMAN_3 = "Restoration"
L.UPGRADEARROWS_TAB_MAGE_1 = "Arcane"
L.UPGRADEARROWS_TAB_MAGE_2 = "Fire"
L.UPGRADEARROWS_TAB_MAGE_3 = "Frost"
L.UPGRADEARROWS_TAB_WARLOCK_1 = "Affliction"
L.UPGRADEARROWS_TAB_WARLOCK_2 = "Demonology"
L.UPGRADEARROWS_TAB_WARLOCK_3 = "Destruction"
L.UPGRADEARROWS_TAB_DRUID_1 = "Balance"
L.UPGRADEARROWS_TAB_DRUID_2 = "Feral Combat"
L.UPGRADEARROWS_TAB_DRUID_3 = "Restoration"
L.UPGRADEARROWS_PAGE_IMPORT = "Import"
L.UPGRADEARROWS_PAGE_IMPORT_DESC = "Paste a stat weight string in the Pawn format sims and gear sites "
    .. "publish; it replaces every weight of the shown profile."
L.UPGRADEARROWS_PAGE_IMPORT_TEXT = "Paste a stat weight string:"
L.UPGRADEARROWS_PAGE_IMPORT_BAD = "That isn't a stat weight string. One looks like: ( Pawn: v1: "
    .. "\"Name\": Intellect=0.4, SpellPower=1 )"
L.UPGRADEARROWS_PAGE_IMPORTED = "Imported %d weights into %s from \"%s\"." -- count, profile, the string's name
L.UPGRADEARROWS_PAGE_IMPORT_UNKNOWN = "Stats the string had that Forever++ doesn't weigh, skipped: %s"
L.UPGRADEARROWS_PAGE_EXPORT = "Export"
L.UPGRADEARROWS_PAGE_EXPORT_DESC = "The shown profile's weights as a string to copy, in the Pawn format, "
    .. "to share or keep."
L.UPGRADEARROWS_PAGE_EXPORT_TEXT = "The weights of %s, to copy:" -- the profile's name
L.UPGRADEARROWS_PAGE_EXPORT_NAME = "Forever++ %s" -- the string's name: the profile's name
L.UPGRADEARROWS_DERIVED = "From the game, 1 %s gives: %s. Its weight is those times their weights, "
    .. "unless you move it." -- the stat's name, the list
L.UPGRADEARROWS_DERIVED_AP = "%s attack power"
L.UPGRADEARROWS_DERIVED_RAP = "%s ranged attack power"
L.UPGRADEARROWS_DERIVED_CRIT = "%s%% critical strike"
L.UPGRADEARROWS_DERIVED_DODGE = "%s%% dodge"
L.UPGRADEARROWS_DERIVED_ARMOR = "%s armor"
L.UPGRADEARROWS_DERIVED_BLOCKVALUE = "%s shield block value"
L.UPGRADEARROWS_DERIVED_HEALTH = "%s health"
L.UPGRADEARROWS_DERIVED_SPELLCRIT = "%s%% spell critical strike"
L.UPGRADEARROWS_DERIVED_MANA = "%s mana"
L.UPGRADEARROWS_PAGE_SHOW_ALL = "Show All"
L.UPGRADEARROWS_PAGE_SHOW_ALL_DESC = "List every stat, not only the ones this profile weighs."
L.UPGRADEARROWS_PAGE_RESET = "Reset Weights"
L.UPGRADEARROWS_PAGE_RESET_DESC = "Put every weight of the shown profile back to its default."
L.UPGRADEARROWS_PAGE_RESET_CONFIRM = "Put every weight of %s back to its default?" -- the profile's name
L.UPGRADEARROWS_PER_PERCENT = "per 1%"
L.UPGRADEARROWS_GROUP_ATTRIBUTES = "Attributes"
L.UPGRADEARROWS_GROUP_MELEE = "Melee"
L.UPGRADEARROWS_GROUP_RANGED = "Ranged"
L.UPGRADEARROWS_GROUP_SPELL = "Spells"
L.UPGRADEARROWS_GROUP_DEFENSE = "Defense"
L.UPGRADEARROWS_GROUP_WEAPONS = "Weapons"
L.UPGRADEARROWS_GROUP_RESISTANCES = "Resistances"
L.UPGRADEARROWS_STAT_STR = "Strength" -- [game: PRIMARY_STAT1_TOOLTIP_NAME]
L.UPGRADEARROWS_STAT_AGI = "Agility" -- [game: PRIMARY_STAT2_TOOLTIP_NAME]
L.UPGRADEARROWS_STAT_STA = "Stamina" -- [game: PRIMARY_STAT3_TOOLTIP_NAME]
L.UPGRADEARROWS_STAT_INT = "Intellect" -- [game: PRIMARY_STAT4_TOOLTIP_NAME]
L.UPGRADEARROWS_STAT_SPI = "Spirit" -- [game: SPELL_STAT5_NAME]
L.UPGRADEARROWS_STAT_HEALTH = "Health" -- [game: HEALTH]
L.UPGRADEARROWS_STAT_MANA = "Mana" -- [game: MANA]
L.UPGRADEARROWS_STAT_AP = "Attack Power" -- [game: STAT_ATTACK_POWER]
L.UPGRADEARROWS_STAT_RAP = "Ranged Attack Power"
L.UPGRADEARROWS_STAT_HIT = "Hit"
L.UPGRADEARROWS_STAT_CRIT = "Critical Strike" -- [game: STAT_CRITICAL_STRIKE]
L.UPGRADEARROWS_STAT_HASTE = "Haste"
L.UPGRADEARROWS_STAT_EXPERTISE = "Expertise"
L.UPGRADEARROWS_STAT_ARMORPEN = "Armor Penetration"
L.UPGRADEARROWS_STAT_SP = "Spell Damage" -- [game: STAT_SPELLDAMAGE]
L.UPGRADEARROWS_STAT_HEAL = "Healing"
L.UPGRADEARROWS_STAT_SPELLHIT = "Spell Hit"
L.UPGRADEARROWS_STAT_SPELLCRIT = "Spell Critical Strike"
L.UPGRADEARROWS_STAT_SP_ARCANE = "Arcane Damage" -- [game: ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT]
L.UPGRADEARROWS_STAT_SP_FIRE = "Fire Damage" -- [game: ITEM_MOD_FIRE_DAMAGE_DONE_SHORT]
L.UPGRADEARROWS_STAT_SP_FROST = "Frost Damage" -- [game: ITEM_MOD_FROST_DAMAGE_DONE_SHORT]
L.UPGRADEARROWS_STAT_SP_HOLY = "Holy Damage" -- [game: ITEM_MOD_HOLY_DAMAGE_DONE_SHORT]
L.UPGRADEARROWS_STAT_SP_NATURE = "Nature Damage" -- [game: ITEM_MOD_NATURE_DAMAGE_DONE_SHORT]
L.UPGRADEARROWS_STAT_SP_SHADOW = "Shadow Damage" -- [game: ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT]
L.UPGRADEARROWS_STAT_SPELLPEN = "Spell Piercing" -- [game: ITEM_MOD_SPELL_PENETRATION_SHORT]
L.UPGRADEARROWS_STAT_MP5 = "Mana per 5 Seconds"
L.UPGRADEARROWS_STAT_HP5 = "Health per 5 Seconds"
L.UPGRADEARROWS_STAT_ARMOR = "Armor" -- [game: ARMOR]
L.UPGRADEARROWS_STAT_DEF = "Defense"
L.UPGRADEARROWS_STAT_DODGE = "Dodge" -- [game: STAT_DODGE]
L.UPGRADEARROWS_STAT_PARRY = "Parry" -- [game: STAT_PARRY]
L.UPGRADEARROWS_STAT_BLOCK = "Block" -- [game: STAT_BLOCK]
L.UPGRADEARROWS_STAT_BLOCKVALUE = "Block Value"
L.UPGRADEARROWS_STAT_DPS = "Weapon Damage per Second"
L.UPGRADEARROWS_STAT_DPS_OFF = "Off-Hand Damage per Second"
L.UPGRADEARROWS_STAT_DPS_RANGED = "Ranged Damage per Second"
L.UPGRADEARROWS_STAT_RES_FIRE = "Fire Resistance" -- [game: RESISTANCE2_NAME]
L.UPGRADEARROWS_STAT_RES_NATURE = "Nature Resistance" -- [game: RESISTANCE3_NAME]
L.UPGRADEARROWS_STAT_RES_FROST = "Frost Resistance" -- [game: RESISTANCE4_NAME]
L.UPGRADEARROWS_STAT_RES_SHADOW = "Shadow Resistance" -- [game: RESISTANCE5_NAME]
L.UPGRADEARROWS_STAT_RES_ARCANE = "Arcane Resistance" -- [game: RESISTANCE6_NAME]
L.UPGRADEARROWS_UNKNOWN = "Unweighed Stats"
L.UPGRADEARROWS_UNKNOWN_BUTTON = "Print"
L.UPGRADEARROWS_UNKNOWN_DESC = "Print the stats met on items that Upgrade Arrows has no weight for, so "
    .. "they can be added."
L.UPGRADEARROWS_UNKNOWN_NONE = "Every stat met so far has a weight."
L.UPGRADEARROWS_UNKNOWN_LIST = "Stats without a weight: %s"

-- Loot
L.LOOT_TITLE = "Loot"
L.LOOT_DESC = "Take everything at once, see what you loot in a few lines on screen, place the Need, "
    .. "Greed, and Pass rolls where you want them, and have Greed or Pass rolled for you on loot you "
    .. "don't want."

-- AutoRoll
L.AUTOROLL_TITLE = "Auto Roll"
L.AUTOROLL_DESC = "Roll Greed or Pass for you on group loot, by the rules you pick: on gear you can't "
    .. "use, and on green items that bind when equipped."
L.AUTOROLL_NOTICE = "Never rolls Need, or on an item that binds when picked up."
L.AUTOROLL_NOTICE_DESC = "Those rolls are always yours: the game asks you to confirm a roll on an item "
    .. "that binds when picked up."
L.AUTOROLL_REFUSED = "The game blocked Auto Roll from rolling."
L.AUTOROLL_REFUSED_DESC = "It stops until /reload, and every roll is yours meanwhile."
L.AUTOROLL_UNUSABLE = "Gear You Can't Use"
L.AUTOROLL_UNUSABLE_DESC = "What to roll on armor and weapons your character can't use, such as plate "
    .. "for a Mage. Gear you're only too low a level for is left to you."
L.AUTOROLL_GREENS = "Bind on Equip Green Items"
L.AUTOROLL_GREENS_DESC = "What to roll on green items that bind when equipped, even ones you could "
    .. "use. Gear You Can't Use comes first."
L.AUTOROLL_GREED = "Greed" -- a roll
L.AUTOROLL_PASS = "Pass" -- a roll
L.AUTOROLL_OFF = "Off"
L.AUTOROLL_RAIDS = "Not in Raids"
L.AUTOROLL_RAIDS_DESC = "Leave every roll to you while you're in a raid group."
L.AUTOROLL_KEY_DESC = "Hold this key as a roll appears to leave it to you."
L.AUTOROLL_CHAT_DESC = "Say in chat what was rolled on each item, and why."
L.AUTOROLL_GREED_UNUSABLE = "Rolled Greed on %s, which you can't use." -- item link
L.AUTOROLL_PASS_UNUSABLE = "Passed on %s, which you can't use." -- item link
L.AUTOROLL_GREED_GREEN = "Rolled Greed on %s, a green item that binds when equipped." -- item link

-- LootLog
L.LOOTLOG_TITLE = "Loot Log"
L.LOOTLOG_DESC = "Show what you loot in a few lines on screen, each with its icon, that fade out one "
    .. "at a time, like a small chat window of loot alone. Move it in Edit Mode."
L.LOOTLOG_SECTION_SHOW = "What to Show"
L.LOOTLOG_SECTION_LINES = "Lines"
L.LOOTLOG_ITEMS = "Items"
L.LOOTLOG_ITEMS_DESC = "Show the items you loot, and the ones you're given, buy, or make."
L.LOOTLOG_QUALITY = "Lowest Quality"
L.LOOTLOG_QUALITY_DESC = "Leave out items below this quality."
L.LOOTLOG_QUALITY_POOR = "Poor" -- [game: ITEM_QUALITY0_DESC]
L.LOOTLOG_QUALITY_COMMON = "Common" -- [game: ITEM_QUALITY1_DESC]
L.LOOTLOG_QUALITY_UNCOMMON = "Uncommon" -- [game: ITEM_QUALITY2_DESC]
L.LOOTLOG_QUALITY_RARE = "Rare" -- [game: ITEM_QUALITY3_DESC]
L.LOOTLOG_QUALITY_EPIC = "Epic" -- [game: ITEM_QUALITY4_DESC]
L.LOOTLOG_GROUP = "Group Loot"
L.LOOTLOG_GROUP_DESC = "Show the items your party or raid members loot too, after their names."
L.LOOTLOG_CURRENCY = "Currencies"
L.LOOTLOG_CURRENCY_DESC = "Show the currencies you receive."
L.LOOTLOG_MONEY = "Money"
L.LOOTLOG_MONEY_DESC = "Show the gold, silver, and copper you loot, and your share of a group's."
L.LOOTLOG_FADE = "Fade Out"
L.LOOTLOG_FADE_DESC = "Fade each line out on its own after this long. When off, lines stay until "
    .. "newer ones push them out."
L.LOOTLOG_DURATION = "Show For"
L.LOOTLOG_DURATION_DESC = "How long each line stays."
L.LOOTLOG_LINES = "Lines Shown"
L.LOOTLOG_LINES_DESC = "The most lines the log shows at once."
L.LOOTLOG_MOUSE = "Tooltip"
L.LOOTLOG_MOUSE_DESC = "Point at a line for its tooltip and to keep it from fading, and Shift+click "
    .. "it to link it in chat. The lines then take clicks meant for the world behind them."
L.LOOTLOG_HIDE_CHAT = "Hide Loot in Chat"
L.LOOTLOG_HIDE_CHAT_DESC = "Take the lines the log shows out of the chat windows. Loot the log "
    .. "leaves out still shows there."
L.LOOTLOG_COUNT = "%s x%d" -- an item and how many, such as "[Linen Cloth] x4"
L.LOOTLOG_WHO = "%s: %s" -- a group member's name, then the item they looted
L.LOOTLOG_TOTAL = "Bag Total"
L.LOOTLOG_TOTAL_DESC = "Show how many of an item you carry now, in brackets after the line."
L.LOOTLOG_TOTAL_TEXT = "%s (%d)" -- a line, then how many of the item are in the bags
L.LOOTLOG_SOUND_DESC = "Play a sound when you loot an item of the quality under Sound From, or better."
L.LOOTLOG_SOUND_QUALITY = "Sound From"
L.LOOTLOG_SOUND_QUALITY_DESC = "The lowest quality of item that plays the sound."
L.LOOTLOG_CHAT_DOCK = "Attach to Chat Window"
L.LOOTLOG_CHAT_DOCK_DESC = "Attach the log to the main chat window, on top of its tabs or at its "
    .. "right, so it moves and resizes with it. On top, it's as wide as the chat window."
L.LOOTLOG_CHAT_DOCK_OFF = "Off"
L.LOOTLOG_WIDTH_DESC ="How wide the log is. A line longer than that is cut short."
L.LOOTLOG_GROW = "New Lines At"
L.LOOTLOG_GROW_DESC = "Where a new line comes in: at the bottom, pushing the older ones up, or at "
    .. "the top, pushing them down."
L.LOOTLOG_ALIGN_DESC = "Which side of the log the lines start from. On the right, the icon comes "
    .. "last."
L.LOOTLOG_REPUTATION = "Reputation"
L.LOOTLOG_REPUTATION_DESC = "Show the reputation you gain and lose, by faction."
L.LOOTLOG_EXPERIENCE = "Experience" -- [game: COMBAT_XP_GAIN]
L.LOOTLOG_EXPERIENCE_DESC = "Show the experience you gain."
L.LOOTLOG_GAIN = "%s +%s" -- a faction or "Experience", then how much was gained
L.LOOTLOG_LOSS = "%s -%s" -- a faction, then how much reputation was lost
L.LOOTLOG_KEEP = "Keep Good Items Longer"
L.LOOTLOG_KEEP_DESC = "Show an item of the quality under Keep From, or better, for this long instead."
L.LOOTLOG_KEEP_QUALITY = "Keep From"
L.LOOTLOG_KEEP_QUALITY_DESC = "The lowest quality of item that stays longer."
L.LOOTLOG_VALUE = "Value"
L.LOOTLOG_VALUE_DESC = "Show what the items you loot are worth, at the other end of the line: what a "
    .. "vendor pays for them, or their lowest auction price."
L.LOOTLOG_VALUE_OFF = "Off"
L.LOOTLOG_VALUE_VENDOR = "Vendor Price"
L.LOOTLOG_VALUE_AUCTION = "Auction Price"
L.LOOTLOG_NO_PRICES_DESC = "Without auction prices, Value has nothing to show."

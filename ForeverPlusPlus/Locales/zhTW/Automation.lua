local _, ns = ...
local L = ns.NewLocale("zhTW")
if not L then
    return
end

-- FastLoot
L.FASTLOOT_TITLE = "快速拾取"
L.FASTLOOT_DESC = "開啟自動拾取時，不必等待拾取視窗，一次拿走所有物品。"
L.FASTLOOT_BLIZZARD_OFF = "自動拾取已關閉。" -- a gray row under the checkbox, with a button
L.FASTLOOT_BLIZZARD_OFF_DESC = "暴雪的自動拾取已關閉，因此只有按住自動拾取鍵（Shift）拾取時才會加快。"
L.FASTLOOT_HIDE_WINDOW = "隱藏拾取視窗"
L.FASTLOOT_HIDE_WINDOW_DESC = "一次拿走所有物品時隱藏拾取視窗。只要還有需要手動拾取的物品，視窗就會立即顯示。"

-- AutoRepair
L.AUTOREPAIR_TITLE = "自動修理"
L.AUTOREPAIR_DESC = "與可修理的商人交談時，修理你所有的裝備，並在聊天中顯示花費。"
    .. "按住略過按鍵即可略過。"
L.AUTOREPAIR_FUNDS = "付款方式"
L.AUTOREPAIR_FUNDS_DESC = "用誰的錢支付修理費。"
L.AUTOREPAIR_FUNDS_GUILD_FIRST = "先用公會銀行，再用自己的錢"
L.AUTOREPAIR_FUNDS_GUILD = "僅限公會銀行"
L.AUTOREPAIR_FUNDS_OWN = "僅限自己的錢"
L.AUTOREPAIR_MIN_COST = "最低花費"
L.AUTOREPAIR_MIN_COST_DESC = "只在花費至少達到這個金額時才修理，免得每次短暫拜訪商人都花掉幾枚銅幣。"
L.AUTOREPAIR_MIN_COST_ANY = "任何花費"
L.AUTOREPAIR_KEY_DESC = "與商人交談時按住此鍵，就不會修理裝備。"
L.AUTOREPAIR_CHAT_DESC = "在聊天中顯示修理花費，或無法支付的原因。"
L.AUTOREPAIR_REPAIRED = "修理花費%s。" -- cost
L.AUTOREPAIR_REPAIRED_GUILD = "從公會銀行支付修理費%s。" -- cost
L.AUTOREPAIR_NO_MONEY = "金錢不足，無法修理（%s）。" -- cost
L.AUTOREPAIR_NO_GUILD_MONEY = "公會銀行無法支付修理費（%s）。" -- cost

-- AutoOpen
L.AUTOOPEN_TITLE = "自動開啟容器"
L.AUTOOPEN_DESC = "自動打開背包中的蚌殼、袋子、已解鎖的寶箱和其他容器。"
L.AUTOOPEN_NOTICE = "會等戰鬥、潛行、施法和開著的視窗結束。"
L.AUTOOPEN_NOTICE_DESC = "戰鬥、潛行或施法時，或開著拾取、商人、郵件、銀行、交易或拍賣視窗時，"
    .. "不會打開任何東西。"
L.AUTOOPEN_FREE_SLOTS = "保留背包空格"
L.AUTOOPEN_FREE_SLOTS_DESC = "背包空格少於這個數量時不打開任何容器，讓裡面的東西有地方放。"
L.AUTOOPEN_SPECIAL = "打開特殊容器"
L.AUTOOPEN_SPECIAL_DESC = "也打開少數通常留給你自己決定的容器：團隊副本和世界首領的寶石袋、節日禮物，"
    .. "以及裝有任務物品、配方或裝備的箱子。"
L.AUTOOPEN_PICK_LOCKS = "右鍵點擊開鎖"
L.AUTOOPEN_PICK_LOCKS_DESC = "在背包中右鍵點擊上鎖的寶箱，就會對它施放開鎖，然後打開它。"
L.AUTOOPEN_CHAT_DESC = "在聊天中顯示打開了什麼。"
L.AUTOOPEN_OPENED = "已打開%s。" -- one or more item links, each maybe with a count
L.AUTOOPEN_COUNT = "%s x%d" -- item link, how many
-- AutoSellJunk
L.AUTOSELLJUNK_TITLE = "自動出售垃圾"
L.AUTOSELLJUNK_DESC = "與商人交談時，出售背包中的灰色物品，並在聊天中顯示賣得的金額。"
    .. "按住略過按鍵即可略過。"
L.AUTOSELLJUNK_BUYBACK = "確保賣出的物品都能買回"
L.AUTOSELLJUNK_BUYBACK_DESC = "只出售商人買回清單在你自己賣出的物品之外還放得下的垃圾數量，"
    .. "這樣誤賣的東西仍然可以買回。"
L.AUTOSELLJUNK_KEY_DESC = "與商人交談時按住此鍵，就不會出售垃圾。"
L.AUTOSELLJUNK_CHAT_DESC = "在聊天中顯示賣出了幾件物品、賣得多少錢，以及因買回清單已滿而未賣出的數量。"
-- count, money; the forms go by the count
L.AUTOSELLJUNK_SOLD = { "已賣出%d件垃圾物品，獲得%s。" }
-- count, money, how many were left; the forms go by the first count
L.AUTOSELLJUNK_SOLD_FULL = {
    "已賣出%d件垃圾物品，獲得%s。買回清單已滿：%d件未賣出。",
}
L.AUTOSELLJUNK_FULL = { -- count
    "買回清單已滿：%d件垃圾物品未賣出。",
}
-- Restock (Vendors' part)
L.RESTOCK_TITLE = "自動補貨"
L.RESTOCK_DESC = "與出售彈藥或你的法術所需材料的商人交談時，把它們買到你選擇的數量，並在聊天中顯示花費。按住略過按鍵即可略過。"
L.RESTOCK_NOTICE_DESC = "在戰鬥中與商人交談時不會購買，戰鬥開始時會停止購買。"
L.RESTOCK_AMMO = "彈藥"
L.RESTOCK_AMMO_DESC = "補充彈藥欄裡的箭或子彈。"
L.RESTOCK_AMMO_COUNT = "攜帶彈藥"
L.RESTOCK_AMMO_COUNT_DESC = "要攜帶多少箭或子彈（以所有背包合計）。"
L.RESTOCK_REAGENTS = "材料"
L.RESTOCK_REAGENTS_DESC = "補充你已學會的法術所消耗的每種材料。"
L.RESTOCK_STACKS = "攜帶疊數"
L.RESTOCK_STACKS_DESC = "每種材料要攜帶幾整疊。"
L.RESTOCK_STACKS_VALUE = { "%d疊" } -- count
L.RESTOCK_LIMIT = "花費上限"
L.RESTOCK_LIMIT_DESC = "在一位商人那裡最多花費多少。剩下的留到下次再買。"
L.RESTOCK_LIMIT_NONE = "無上限"
L.RESTOCK_KEY_DESC = "與商人交談時按住此鍵，即可不購買任何東西。"
L.RESTOCK_CHAT_DESC = "在聊天中顯示買了什麼、花了多少錢，以及因花費上限或金錢不足而未購買的物品。"
L.RESTOCK_BOUGHT = "已補貨：%s，花費%s。" -- the items bought, money
L.RESTOCK_COUNT = "%s x%d" -- item link, how many
L.RESTOCK_LIMIT_LEFT = "已達花費上限，尚未購買：%s。" -- the items
L.RESTOCK_NO_MONEY = "金錢不足，無法補貨：%s。" -- the items

-- Gathering
L.GATHERING_TITLE = "採集"
L.GATHERING_DESC = "保持尋找礦物或尋找草藥開啟，並在提示資訊中顯示草藥、礦脈、剝皮或開鎖所需的技能。"

-- GatheringTracking
L.KEEPTRACKING_TITLE = "保持追蹤開啟"
L.GATHERINGTRACKING_TITLE = "採集追蹤"
L.GATHERINGTRACKING_DESC = "讓尋找礦物或尋找草藥保持開啟：在登入、切換區域或死亡後重新開啟，"
    .. "也可以在兩者之間輪流切換。矮人還可以加上尋找財寶。"
L.GATHERINGTRACKING_TRACK = "追蹤"
L.GATHERINGTRACKING_TRACK_DESC = "要保持開啟的追蹤。遊戲一次只能追蹤一種，因此兩者會輪流。"
L.GATHERINGTRACKING_TRACK_BOTH = "礦物和草藥"
L.GATHERINGTRACKING_TRACK_MINERALS = "僅限礦物"
L.GATHERINGTRACKING_TRACK_HERBS = "僅限草藥"
L.GATHERINGTRACKING_REAPPLY = "重新開啟"
L.GATHERINGTRACKING_REAPPLY_DESC = "登入、切換區域或復活後，若沒有任何追蹤，就重新開啟追蹤："
    .. "上次開啟的追蹤，否則是你在這裡選擇的追蹤。"
L.GATHERINGTRACKING_TREASURE = "尋找財寶"
L.GATHERINGTRACKING_TREASURE_DESC = "也讓矮人的尋找財寶保持開啟。它會和上方選擇的追蹤輪流，"
    .. "若你兩者都不會，就只保持它開啟。"
L.GATHERINGTRACKING_SWAP = "輪流切換"
L.GATHERINGTRACKING_SWAP_DESC = "當其中一種追蹤開啟時，在你選擇的追蹤之間輪流切換。戰鬥、施法和飛行時會暫停。"
L.GATHERINGTRACKING_SWAP_EVERY_NAME = "切換間隔"
L.GATHERINGTRACKING_SWAP_EVERY_DESC = "每次切換之間等待多久。"
L.GATHERINGTRACKING_MUTE_SWAP = "切換時靜音"
L.GATHERINGTRACKING_MUTE_SWAP_DESC = "每次切換的瞬間暫時關閉遊戲音效，讓追蹤法術不發出聲音。"
    .. "這時正在播放的其他音效可能會被中斷。"
L.GATHERINGTRACKING_ANNOUNCE = "重新開啟時通知"
L.GATHERINGTRACKING_ANNOUNCE_DESC = "追蹤被重新開啟，且遊戲顯示為開啟後，在聊天中通知你。"
    .. "隱藏追蹤增益效果時很有用。"
L.GATHERINGTRACKING_ANNOUNCED = "%s已重新開啟。" -- a tracking spell's name
L.GATHERINGTRACKING_CHAT_DESC = "遊戲阻止它變更追蹤時，在聊天中通知你。"
L.GATHERINGTRACKING_FAILED = "「保持追蹤開啟」無法變更追蹤：%s" -- error
L.GATHERINGTRACKING_BLOCKED = "遊戲阻止「保持追蹤開啟」變更追蹤。它會停止運作，直到/reload。"

-- SmallHelpers
L.SMALLHELPERS_TITLE = "小幫手"
L.SMALLHELPERS_DESC = "收起武器，在戰場中釋放靈魂，跳過過場動畫，讓小寵物一直跟著你，隨天賦更換裝備，並跟隨你的音效裝置。"

-- AutoStow
L.AUTOSTOW_TITLE = "自動收武器"
L.AUTOSTOW_DESC = "非戰鬥狀態下，武器拿出幾秒後就收起來，無論是戰鬥後留著，還是你自己拔出來的。"
L.AUTOSTOW_DELAY = "延遲"
L.AUTOSTOW_DELAY_DESC = "戰鬥結束或你拔出武器後，武器要拿多久才收起來。"
L.AUTOSTOW_OUTSIDE_ONLY = "僅限副本外"
L.AUTOSTOW_OUTSIDE_ONLY_DESC = "在地城、團隊副本和戰場中讓武器保持拿出，因為下一場戰鬥總是近在眼前。"

-- AutoDismount
L.AUTODISMOUNT_TITLE = "自動解除坐騎"
L.AUTODISMOUNT_DESC = "當某個動作因為你騎著坐騎或坐著而失敗時（例如施法、搭乘飛行路線或拾取），"
    .. "自動下坐騎或站起來。"
L.AUTODISMOUNT_DISMOUNT = "解除坐騎"
L.AUTODISMOUNT_DISMOUNT_DESC = "騎乘時施法、與飛行管理員交談或攻擊，就下坐騎。"
L.AUTODISMOUNT_STAND = "站起來"
L.AUTODISMOUNT_STAND_DESC = "坐著時施法、拾取或攻擊，就站起來。"
L.AUTODISMOUNT_UNSHIFT = "離開變形形態"
L.AUTODISMOUNT_UNSHIFT_DESC = "施放無法在變形形態（例如德魯伊的熊形態或獵豹形態）中施放的法術時，離開該形態。"

-- AutoCompanion
L.AUTOCOMPANION_TITLE = "自動召喚小寵物"
L.AUTOCOMPANION_DESC = "身邊沒有小寵物時自動召喚一隻，例如登入、死亡、飛行或下坐騎之後。你親自解散的小寵物在你切換區域前不會再出現。"
L.AUTOCOMPANION_PET = "小寵物"
L.AUTOCOMPANION_PET_DESC = "選擇要召喚哪隻小寵物。「上次召喚」會召回你上次帶出的那隻；在那之前則隨機召喚一隻最喜愛的寵物。"
L.AUTOCOMPANION_PET_LAST = "上次召喚"
L.AUTOCOMPANION_PET_FAVORITE = "隨機最喜愛的寵物"
L.AUTOCOMPANION_PET_RANDOM = "隨機"
L.AUTOCOMPANION_INSTANCES = "在地城和團隊副本中"
L.AUTOCOMPANION_INSTANCES_DESC = "在地城和團隊副本中也召喚。"
L.AUTOCOMPANION_NOTICE = "在你戰鬥、騎乘、潛行、施法、進食或以敵人為目標時等待。"
L.AUTOCOMPANION_NOTICE_DESC = "絕不在戰場或競技場中召喚，也不會在你親自解散後立刻召喚。"
L.AUTOCOMPANION_BLOCKED = "遊戲阻止「自動召喚小寵物」召喚小寵物。"
L.AUTOCOMPANION_BLOCKED_DESC = "它會停止運作，直到/reload。"

-- TalentGear
L.TALENTGEAR_TITLE = "天賦裝備設定"
L.TALENTGEAR_DESC = "在主要天賦和第二天賦之間切換時，穿上你的一套裝備設定。裝備設定在裝備管理員中建立，選擇依角色分別儲存。"
L.TALENTGEAR_PRIMARY = "主要天賦"
L.TALENTGEAR_SECONDARY = "第二天賦"
L.TALENTGEAR_SET_DESC = "選擇切換到此天賦時要穿上的裝備設定。"
L.TALENTGEAR_NONE = "無"
L.TALENTGEAR_NOTICE = "戰鬥中無法更換裝備，因此會在戰鬥結束後再穿上。"
L.TALENTGEAR_CHAT_DESC = "在聊天中顯示穿上了哪一套裝備設定。"
L.TALENTGEAR_EQUIPPED = "已穿上%s。"

-- MountGear
L.MOUNTGEAR_TITLE = "坐騎速度裝備"
L.MOUNTGEAR_DESC = "騎上坐騎時從背包換上提高坐騎速度的裝備，下坐騎時換回你自己的裝備。"
L.MOUNTGEAR_NOTICE_DESC = "戰鬥中無法更換裝備，所以如果你在戰鬥中下坐騎，原本的裝備會在戰鬥結束後換回。"
    .. "重新裝備的飾品在30秒內無法使用，和裝備任何飾品時一樣。只會換上已與你綁定的裝備。"
L.MOUNTGEAR_TRINKET = "飾品"
L.MOUNTGEAR_TRINKET_DESC = "換上「棍子上的胡蘿蔔」。"
L.MOUNTGEAR_TRINKET_SLOT = "飾品欄位"
L.MOUNTGEAR_TRINKET_SLOT_DESC = "「棍子上的胡蘿蔔」取代你兩個飾品中的哪一個。"
L.MOUNTGEAR_TRINKET_UPPER = "上方"
L.MOUNTGEAR_TRINKET_LOWER = "下方"
L.MOUNTGEAR_TRINKET_NO_USE = "保留可使用的飾品"
L.MOUNTGEAR_TRINKET_NO_USE_DESC = "先取代空的飾品欄位，再取代不能使用的飾品，而不是能使用的，"
    .. "讓能使用的飾品保留冷卻。其餘情況由「飾品欄位」決定。"
L.MOUNTGEAR_GLOVES = "手套"
L.MOUNTGEAR_GLOVES_DESC = "換上帶有「附魔手套 - 騎乘」的手套。"
L.MOUNTGEAR_BOOTS = "靴子"
L.MOUNTGEAR_BOOTS_DESC = "換上裝有「秘銀馬刺」的靴子。"
L.MOUNTGEAR_INSTANCES = "在地城和戰場中"
L.MOUNTGEAR_INSTANCES_DESC = "在地城、團隊副本和戰場中也更換裝備。關閉時，你原本的裝備會留在身上。"
L.MOUNTGEAR_CHAT_DESC = "無法換回你原本的裝備時在聊天中顯示。"
L.MOUNTGEAR_MISSING = "無法重新裝備%s：它不在你的背包裡。" -- an item link
L.MOUNTGEAR_BAGS_FULL = "背包已滿，%s仍穿在身上。" -- an item link

-- AutoGossip
L.AUTOGOSSIP_TITLE = "自動對話"
L.AUTOGOSSIP_DESC = "替你選擇NPC唯一的對話選項，讓銀行、商店、訓練師或飛行地圖直接開啟。"
L.AUTOGOSSIP_SECTION_NPCS = "自動選擇"
L.AUTOGOSSIP_BANKER = "銀行職員"
L.AUTOGOSSIP_BANKER_DESC = "開啟銀行。"
L.AUTOGOSSIP_VENDOR = "商人和修理"
L.AUTOGOSSIP_VENDOR_DESC = "開啟商店。"
L.AUTOGOSSIP_TRAINER = "訓練師"
L.AUTOGOSSIP_TRAINER_DESC = "開啟訓練師的清單。"
L.AUTOGOSSIP_TAXI = "飛行管理員"
L.AUTOGOSSIP_TAXI_DESC = "開啟飛行地圖。"
L.AUTOGOSSIP_STABLE = "獸欄管理員"
L.AUTOGOSSIP_STABLE_DESC = "開啟獸欄。"
L.AUTOGOSSIP_OTHER = "其他NPC"
L.AUTOGOSSIP_OTHER_DESC = "選擇其他任何NPC唯一的選項，即使你可能想閱讀它的文字。需要花費金幣的選項仍會先詢問你，也絕不會把旅店設為你的家。"
L.AUTOGOSSIP_KEY_DESC = "與NPC交談時按住此鍵，就由你自己選擇選項。"

-- Invites (its parts are AutoDecline, below, AutoAcceptInvites, and WhisperInvite)
L.INVITES_TITLE = "邀請"
L.INVITES_DESC = "替你回應隊伍邀請，邀請密語你要求組隊的玩家，並拒絕決鬥和公會邀請。"

-- AutoDecline
L.AUTODECLINE_TITLE = "自動拒絕"
L.AUTODECLINE_DESC = "收到決鬥請求時自動拒絕，也可以拒絕公會邀請和公會登記表，讓彈出視窗不再擋路。"
L.AUTODECLINE_DUELS = "決鬥"
L.AUTODECLINE_DUELS_DESC = "拒絕決鬥請求。"
L.AUTODECLINE_GUILD_INVITES = "公會邀請"
L.AUTODECLINE_GUILD_INVITES_DESC = "也拒絕公會邀請，即使來自好友。"
L.AUTODECLINE_GUILD_CHARTERS = "公會登記表"
L.AUTODECLINE_GUILD_CHARTERS_DESC = "也拒絕簽署公會登記表的請求，即使來自好友。你自己的登記表仍會開啟。"
L.AUTODECLINE_ALLOW_FRIENDS = "好友和公會成員除外"
L.AUTODECLINE_ALLOW_FRIENDS_DESC = "放行來自好友、Battle.net好友和公會成員的決鬥。"
L.AUTODECLINE_CHAT_DESC = "在聊天中顯示拒絕了誰的決鬥、邀請或登記表。"
L.AUTODECLINE_DECLINED = "已拒絕%s的決鬥。" -- player name
L.AUTODECLINE_DECLINED_INVITE = "已拒絕%s的隊伍邀請。" -- player name
L.AUTODECLINE_DECLINED_GUILD_INVITE = "已拒絕%s的公會邀請。" -- player name
L.AUTODECLINE_DECLINED_CHARTER = "已拒絕%s的公會登記表。" -- player name
L.AUTODECLINE_SOMEONE = "某人"

-- AutoAcceptInvites (Party Invites)
L.PARTYINVITES_TITLE = "隊伍邀請"
L.PARTYINVITES_DESC = "接受好友和公會成員的隊伍邀請，也可以拒絕其他所有人的邀請。"
L.PARTYINVITES_DECLINE = "拒絕其他邀請"
L.PARTYINVITES_DECLINE_DESC = "收到時自動拒絕上面沒有接受的隊伍邀請，讓彈出視窗不再擋路。"
L.PARTYINVITES_SPARE_DESC = "上面沒有接受時，把來自好友、Battle.net好友和公會成員的邀請留給你處理。"
L.PARTYINVITES_CHAT_DESC = "在聊天中顯示接受或拒絕了誰的邀請，或因為佇列而留給了你。"
L.AUTOACCEPT_TITLE = "自動接受邀請"
L.AUTOACCEPT_FRIENDS = "好友"
L.AUTOACCEPT_FRIENDS_DESC = "接受好友名單中的好友和Battle.net好友的邀請。"
L.AUTOACCEPT_GUILD = "公會成員"
L.AUTOACCEPT_GUILD_DESC = "接受你的公會成員的邀請。"
L.AUTOACCEPT_NOTICE_DESC = "戰鬥中收到的邀請會在戰鬥結束後接受。會讓你離開佇列（例如地城或戰場的佇列）"
    .. "的邀請，以及需要選擇角色職責的邀請，會留給你自己回應。"
L.AUTOACCEPT_JOINED = "已接受%s的隊伍邀請。" -- player name
L.AUTOACCEPT_QUEUED = "%s的隊伍邀請已留給你處理：接受它會讓你離開佇列。" -- player name
L.AUTOACCEPT_SOMEONE = "某人"

-- WhisperInvite
L.WHISPERINVITE_TITLE = "密語邀請"
L.WHISPERINVITE_DESC = "玩家密語你「inv」、「invite」或你自己的關鍵字時，邀請對方加入隊伍。"
L.WHISPERINVITE_FROM = "邀請"
L.WHISPERINVITE_FROM_DESC = "誰的密語會收到邀請。好友指好友名單中的好友和Battle.net好友。"
L.WHISPERINVITE_FROM_KNOWN = "好友和公會成員"
L.WHISPERINVITE_FROM_FRIENDS = "僅好友"
L.WHISPERINVITE_FROM_ANYONE = "任何人"
L.WHISPERINVITE_CONVERT = "滿員時轉為團隊"
L.WHISPERINVITE_CONVERT_DESC = "把滿員的隊伍轉為團隊，讓該玩家能加入。在團隊中大多數任務不計算擊殺和拾取。"
L.WHISPERINVITE_KEYWORD = "自訂關鍵字"
L.WHISPERINVITE_KEYWORD_BUTTON = "設定關鍵字"
L.WHISPERINVITE_KEYWORD_DESC = "除「inv」和「invite」之外也會收到邀請的字，例如「123」。不分大小寫。留空則不設。"
L.WHISPERINVITE_KEYWORD_PROMPT = "除inv和invite之外會收到邀請的關鍵字。留空則不設。"
L.WHISPERINVITE_KEYWORD_SET = "密語邀請：密語「%s」也會收到邀請。" -- the keyword
L.WHISPERINVITE_KEYWORD_CLEARED = "密語邀請：現在只有「inv」和「invite」會收到邀請。"
L.WHISPERINVITE_CHAT_DESC = "在聊天中顯示你邀請了誰，以及誰在隊伍滿員時請求了邀請。"
L.WHISPERINVITE_INVITED = "已邀請密語求組的%s。" -- player name
L.WHISPERINVITE_CONVERTED = "已將隊伍轉為團隊並邀請了%s。" -- player name
L.WHISPERINVITE_FULL = "%s密語請求邀請，但你的隊伍已滿。" -- player name

-- AutoConfirm
L.AUTOCONFIRM_TITLE = "自動確認"
L.AUTOCONFIRM_DESC = "當附魔將取代物品原有的附魔時，自動在詢問視窗中回答「是」，"
    .. "讓練附魔時每次附魔只需點擊一次。也可以確認裝備時會綁定在你身上的物品。"
L.AUTOCONFIRM_REPLACE = "取代附魔"
L.AUTOCONFIRM_REPLACE_DESC = "確認會取代物品原有附魔的附魔。"
L.AUTOCONFIRM_BIND = "綁定物品"
L.AUTOCONFIRM_BIND_DESC = "確認會讓物品綁定在你身上的附魔。之後該物品將無法交易或拍賣。"
L.AUTOCONFIRM_TRADEBIND = "交易中綁定"
L.AUTOCONFIRM_TRADEBIND_DESC = "關閉「在交易視窗中施放的附魔可能會綁定物品」的警告，讓交易繼續進行。"
L.AUTOCONFIRM_EQUIPBIND = "裝備會綁定的物品"
L.AUTOCONFIRM_EQUIPBIND_DESC = "確認「裝備這件物品會將它綁定在你身上」的警告，讓物品直接裝備上。物品會"
    .. "不經詢問就綁定在你身上：之後該物品將無法交易或拍賣。"

-- AutoRelease
L.AUTORELEASE_TITLE = "自動釋放靈魂"
L.AUTORELEASE_DESC = "在戰場中死亡時自動釋放靈魂，除非你能自己復活，或有人正在復活你。"
L.AUTORELEASE_DELAY = "延遲"
L.AUTORELEASE_DELAY_DESC = "死亡後等待多久才釋放靈魂。"
L.AUTORELEASE_NOW = "立即"
L.AUTORELEASE_KEY_DESC = "死亡時按住此鍵，就會留在倒下的地方。"
L.AUTORELEASE_CHAT_DESC = "在聊天中顯示靈魂已釋放，或未釋放的原因。"
L.AUTORELEASE_RELEASED = "已釋放靈魂。"
L.AUTORELEASE_SELF_RES = "未釋放：你可以自己復活。"
L.AUTORELEASE_RES_OFFER = "未釋放：有人正在復活你。"

-- SkipCinematics
L.SKIPCINEMATICS_TITLE = "跳過動畫"
L.SKIPCINEMATICS_DESC = "跳過遊戲的過場動畫和影片，可以全部跳過，或只跳過已經看過的。"
L.SKIPCINEMATICS_SKIP = "跳過"
L.SKIPCINEMATICS_SKIP_DESC = "要跳過哪些過場動畫和影片。已看過的紀錄由你所有角色共用。"
L.SKIPCINEMATICS_SKIP_SEEN = "僅限已看過"
L.SKIPCINEMATICS_SKIP_ALL = "全部"
L.SKIPCINEMATICS_KEY = "觀看按鍵"
L.SKIPCINEMATICS_KEY_DESC = "過場動畫或影片開始時按住此鍵，就會讓它播放。"
L.SKIPCINEMATICS_NOASK = "跳過時不再詢問"
L.SKIPCINEMATICS_NOASK_DESC = "按Esc鍵（影片中也可按空白鍵）跳過正在播放的內容時，立即跳過，不再由遊戲詢問你是否確定。"
L.SKIPCINEMATICS_CHAT_DESC = "跳過過場動畫或影片時，在聊天中通知你。"
L.SKIPCINEMATICS_SKIPPED_CINEMATIC = "已跳過一段過場動畫。"
L.SKIPCINEMATICS_SKIPPED_MOVIE = "已跳過一段影片。"
L.SKIPCINEMATICS_RESET = "已看過的動畫"
L.SKIPCINEMATICS_RESET_BUTTON = "清除"
L.SKIPCINEMATICS_RESET_DESC = "忘記你看過哪些過場動畫和影片，讓每一段都再播放一次。"
L.SKIPCINEMATICS_RESET_CONFIRM = "要忘記你看過哪些過場動畫和影片嗎？"
L.SKIPCINEMATICS_RESET_DONE = "已清除看過的動畫紀錄。"


-- FishingKey (Fishing): Fishing Cast and Fishing Key, its parts
L.FISHING_TITLE = "釣魚"
L.FISHING_DESC = "在世界中雙擊右鍵，或用一個開關釣魚模式的按鍵來釣魚，並在音樂中聽清浮標。"
L.FISHING_DOUBLECLICK = "雙擊拋竿"
L.FISHING_MODEKEY = "釣魚模式按鍵"

-- FishingCast
L.FISHINGCAST_TITLE = "雙擊右鍵拋竿"
L.FISHINGCAST_DESC = "裝備釣魚竿時，在世界中雙擊右鍵即可施放釣魚。"
L.FISHINGCAST_SPEED = "雙擊間隔"
L.FISHINGCAST_SPEED_DESC = "兩次右鍵點擊之間允許的最長時間。"
L.FISHINGCAST_MS = "%d毫秒" -- milliseconds
L.FISHINGCAST_COMBAT = "戰鬥警告"
L.FISHINGCAST_COMBAT_DESC = "裝備著釣魚竿進入戰鬥時，警告一次。"
L.FISHINGCAST_COMBAT_TEXT = "你裝備著釣魚竿。"

-- FishingSound (Lib/FishingSound.lua): the sound options Fishing Cast and Fishing Key share
L.FISHINGSOUND_LOUDER = "加大浮標音量"
L.FISHINGSOUND_LOUDER_DESC = "釣魚時調高音效、調低音樂，讓水花聲更容易聽見。停止釣魚後會恢復你原本的音量。"
L.FISHINGSOUND_MUSIC = "釣魚時的音樂音量"
L.FISHINGSOUND_MUSIC_DESC = "釣魚時音樂播放的音量。如果你的音量已經這麼低，則保持不變。"

-- FishingKey
L.FISHINGKEY_TITLE = "釣魚按鍵"
L.FISHINGKEY_DESC = "用你在「按鍵設定」中Forever++底下設定的按鍵開啟和關閉釣魚模式。"
    .. "它會裝備釣魚竿，「拋竿和拾取按鍵」負責拋竿和拾取。"
L.FISHINGKEY_BINDING = "釣魚模式" -- in Blizzard's Key Bindings, and the button's tooltip
L.FISHINGKEY_NO_KEY = "尚未設定按鍵。" -- a gray row atop the module, with a button
-- [quotes: KEY_BINDINGS]
L.FISHINGKEY_NO_KEY_DESC = "釣魚模式用你在「按鍵設定」中Forever++底下選擇的按鍵開啟和關閉，"
    .. "也可以用「畫面上的按鈕」選項顯示的按鈕。"
L.FISHINGKEY_SAME_KEY = "釣魚模式設定在拋竿按鍵上。" -- a gray row atop the module, with a button
L.FISHINGKEY_SAME_KEY_DESC = "「按鍵設定」中釣魚模式的按鍵就是這裡選擇的拋竿和拾取按鍵，所以釣魚模式不會佔用它："
    .. "否則它會佔用關閉該模式的按鍵。請在這裡選擇其他按鍵，或為釣魚模式設定其他按鍵。"
L.FISHINGKEY_COMBAT = "只在非戰鬥中更換裝備和按鍵。"
L.FISHINGKEY_COMBAT_DESC = "遊戲只允許在非戰鬥中更換裝備和變更按鍵。釣魚模式中進入戰鬥時，拋竿按鍵在戰鬥結束前"
    .. "恢復你設定的作用；在戰鬥中開啟或關閉模式，會在戰鬥結束後更換裝備。"
L.FISHINGKEY_KEY = "拋竿和拾取按鍵"
L.FISHINGKEY_KEY_DESC = "釣魚模式開啟時，用來施放釣魚並拾取浮標的按鍵。只在這段時間借用它：模式結束後，"
    .. "該按鍵恢復你設定的作用。"
L.FISHINGKEY_INTERACT = "開啟互動鍵"
L.FISHINGKEY_INTERACT_DESC = "釣魚模式開啟時打開遊戲的「啟用互動鍵」設定，讓按鍵能拾取浮標。"
    .. "之後恢復你原本的設定。"
L.FISHINGKEY_GEAR = "釣魚裝備"
L.FISHINGKEY_GEAR_DESC = "裝備釣魚竿時，也裝備背包中為了釣魚加成而穿戴的裝備，例如釣魚帽。只限已與你綁定的裝備。"
L.FISHINGKEY_BUTTON = "畫面上的按鈕"
L.FISHINGKEY_BUTTON_DESC = "顯示一個開啟和關閉釣魚模式的按鈕。可以在編輯模式中移動它。"
L.FISHINGKEY_GLOW_DESC = "釣魚模式開啟時按鈕上的光效。"
L.FISHINGKEY_CHAT_DESC = "釣魚模式開啟或關閉、沒有可裝備的釣魚竿，或無法換回你原本的裝備時，在聊天中顯示。"
L.FISHINGKEY_TOOLTIP_KEY = "拋竿和拾取：" -- on the button's tooltip, before the key's name
L.FISHINGKEY_HINT_ON = "<點擊以開啟釣魚模式>"
L.FISHINGKEY_HINT_OFF = "<點擊以關閉釣魚模式>"
L.FISHINGKEY_ON = "釣魚模式已開啟：%s用來拋竿和拾取。" -- the key's name
L.FISHINGKEY_OFF = "釣魚模式已關閉。"
L.FISHINGKEY_NO_POLE = "你的背包裡沒有釣魚竿。"
L.FISHINGKEY_UNBOUND = "%s裝備後會與你綁定，第一次請自己裝備它。" -- an item link
L.FISHINGKEY_BAGS_FULL = "背包已滿，%s仍穿在身上。" -- an item link
L.FISHINGKEY_MISSING = "無法重新裝備%s：它不在你的背包裡。" -- an item link


-- AutoWeaponBuff
L.AUTOWEAPONBUFF_TITLE = "自動武器強化"
L.AUTOWEAPONBUFF_DESC = "在背包中右鍵點擊磨刀石、平衡石、油、毒藥或魚餌，或從快捷列使用，"
    .. "就直接套用到你的武器上：主手，或只有副手適用時套用到副手。"
L.AUTOWEAPONBUFF_NOTICE_DESC = "遊戲不允許插件在戰鬥中變更點擊背包或快捷列的效果，"
    .. "因此戰鬥結束前，它們會和暴雪原本的功能一樣。"
L.AUTOWEAPONBUFF_WARN = "沒有適用武器時警告"
L.AUTOWEAPONBUFF_WARN_DESC = "當沒有任何已裝備的武器能使用該物品時（例如只裝備刀刃武器卻使用平衡石），"
    .. "在畫面上方以紅字提示，而不是出現游標。"
L.AUTOWEAPONBUFF_WARN_TEXT = "沒有已裝備的武器能使用%s。" -- item name
L.AUTOWEAPONBUFF_WARN_TEXT_ANY = "沒有已裝備的武器能使用它。"
L.AUTOWEAPONBUFF_LEARNED_LINE = "已學到武器強化：%s用於%s。" -- item name, weapon type

-- ComprehendScrolls
L.COMPREHENDSCROLLS_TITLE = "理解卷軸"
L.COMPREHENDSCROLLS_DESC = "在背包中右鍵點擊法師的卷軸，就會對它施放理解卷軸，不必先打開法術書。"
L.COMPREHENDSCROLLS_NOTICE_DESC = "遊戲不允許插件在戰鬥中變更點擊背包的效果，"
    .. "因此戰鬥結束前，右鍵點擊會和暴雪原本的功能一樣。"

-- AutoScreenshot
L.AUTOSCREENSHOT_TITLE = "自動擷圖"
L.AUTOSCREENSHOT_DESC = "在你升級、獲得成就、擊敗首領，以及其他值得留念的時刻自動擷圖。"
L.AUTOSCREENSHOT_SECTION_EVENTS = "擷圖時機"
L.AUTOSCREENSHOT_HIDE_UI = "隱藏介面"
L.AUTOSCREENSHOT_HIDE_UI_DESC = "擷圖時隱藏介面，就像按Alt+Z一樣。戰鬥中不會隱藏，因為遊戲不允許。"
L.AUTOSCREENSHOT_HIDE_OWN = "你自己的擷圖也一樣"
L.AUTOSCREENSHOT_HIDE_OWN_DESC = "以擷圖鍵（Print Screen）手動擷圖時也隱藏介面，"
    .. "即使下方的時機全部關閉也一樣。戰鬥中不會隱藏。"
L.AUTOSCREENSHOT_NO_HDR = "擷圖時關閉HDR"
L.AUTOSCREENSHOT_NO_HDR_DESC = "擷圖時關閉HDR，讓擷圖不會泛白。戰鬥中不會套用。"
L.AUTOSCREENSHOT_CHAT_DESC = "在聊天中顯示擷圖的原因。"
L.AUTOSCREENSHOT_PLAYED_TIME = "升級時顯示遊戲時間"
L.AUTOSCREENSHOT_PLAYED_TIME_DESC = "升級時在聊天中顯示你的/played遊戲時間，讓它出現在擷圖中。"
L.AUTOSCREENSHOT_TAKEN = "已擷圖：%s。" -- the checkbox's name, such as Level Up
L.AUTOSCREENSHOT_LEVEL_UP = "升級"
L.AUTOSCREENSHOT_LEVEL_UP_DESC = "當你達到新的等級時。"
L.AUTOSCREENSHOT_ACHIEVEMENT = "成就"
L.AUTOSCREENSHOT_ACHIEVEMENT_DESC = "當你獲得其他角色尚未取得的成就時。"
L.AUTOSCREENSHOT_LOOT = "拾取"
L.AUTOSCREENSHOT_LOOT_DESC = "當你獲得下方品質或更好的物品時。"
L.AUTOSCREENSHOT_LOOT_QUALITY = "拾取品質"
L.AUTOSCREENSHOT_LOOT_QUALITY_DESC = "會觸發擷圖的最低物品品質。"
L.AUTOSCREENSHOT_BOSS_KILL = "擊殺首領"
L.AUTOSCREENSHOT_BOSS_KILL_DESC = "當你的隊伍擊敗地城或團隊副本首領時。"
L.AUTOSCREENSHOT_REPUTATION_DESC = "當你與某個陣營的聲望達到友好、尊敬、崇敬或崇拜時。"
L.AUTOSCREENSHOT_PVP_RANK = "PvP軍銜"
L.AUTOSCREENSHOT_PVP_RANK_DESC = "當你達到新的PvP軍銜時。"
L.AUTOSCREENSHOT_NEW_TITLE = "新頭銜"
L.AUTOSCREENSHOT_NEW_TITLE_DESC = "當你獲得新頭銜時。"
L.AUTOSCREENSHOT_BATTLEGROUND = "戰場結束"
L.AUTOSCREENSHOT_BATTLEGROUND_DESC = "當戰場結束、顯示計分板時。"
L.AUTOSCREENSHOT_DEATH = "死亡"
L.AUTOSCREENSHOT_DEATH_DESC = "當你死亡時。"

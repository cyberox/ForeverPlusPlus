local _, ns = ...
local L = ns.NewLocale("koKR")
if not L then
    return
end

-- FastLoot
L.FASTLOOT_TITLE = "빠른 전리품 획득"
L.FASTLOOT_DESC = "자동 전리품 획득이 켜져 있을 때 전리품창을 기다리지 않고 한 번에 모두 가져옵니다."
L.FASTLOOT_BLIZZARD_OFF = "자동 전리품 획득이 꺼져 있습니다." -- a gray row under the checkbox, with a button
L.FASTLOOT_BLIZZARD_OFF_DESC = "블리자드 자동 전리품 획득이 꺼져 있어, 자동 전리품 획득 키(Shift)를 누른 "
    .. "채 가져오는 전리품만 빠르게 획득합니다."
L.FASTLOOT_HIDE_WINDOW = "전리품창 숨기기"
L.FASTLOOT_HIDE_WINDOW_DESC = "한 번에 모두 가져오는 동안 전리품창을 숨깁니다. 직접 가져와야 할 전리품이 "
    .. "남으면 바로 표시됩니다."

-- AutoRepair
L.AUTOREPAIR_TITLE = "자동 수리"
L.AUTOREPAIR_DESC = "수리할 수 있는 상인과 대화하면 모든 장비를 수리하고 비용을 대화창에 알립니다. 건너뛰려면 "
    .. "건너뛰기 키를 누르고 있으십시오."
L.AUTOREPAIR_FUNDS = "지불 방법"
L.AUTOREPAIR_FUNDS_DESC = "수리 비용을 누구의 돈으로 낼지 정합니다."
L.AUTOREPAIR_FUNDS_GUILD_FIRST = "길드 은행 우선, 부족하면 개인 자금"
L.AUTOREPAIR_FUNDS_GUILD = "길드 은행만"
L.AUTOREPAIR_FUNDS_OWN = "개인 자금만"
L.AUTOREPAIR_MIN_COST = "최소 비용"
L.AUTOREPAIR_MIN_COST_DESC = "비용이 이 금액 이상일 때만 수리하여, 상인에게 잠깐 들를 때마다 동화 몇 닢씩 쓰지 "
    .. "않게 합니다."
L.AUTOREPAIR_MIN_COST_ANY = "금액 무관"
L.AUTOREPAIR_KEY_DESC = "상인과 대화할 때 이 키를 누르고 있으면 장비를 수리하지 않습니다."
L.AUTOREPAIR_CHAT_DESC = "수리 비용이나 비용을 낼 수 없었던 이유를 대화창에 알립니다."
L.AUTOREPAIR_REPAIRED = "수리 비용: %s." -- cost
L.AUTOREPAIR_REPAIRED_GUILD = "길드 은행에서 수리 비용을 냈습니다: %s." -- cost
L.AUTOREPAIR_NO_MONEY = "수리할 돈이 부족합니다 (%s)." -- cost
L.AUTOREPAIR_NO_GUILD_MONEY = "길드 은행으로 수리 비용을 낼 수 없습니다 (%s)." -- cost

-- AutoOpen
L.AUTOOPEN_TITLE = "용기 자동 열기"
L.AUTOOPEN_DESC = "가방에 있는 대합, 자루, 잠금이 풀린 금고와 그 밖의 용기를 저절로 엽니다."
L.AUTOOPEN_NOTICE = "전투, 은신, 시전, 열린 창이 끝날 때까지 기다립니다."
L.AUTOOPEN_NOTICE_DESC = "전투, 은신, 시전 중이거나 전리품, 상인, 우편, 은행, 거래, 경매 창이 열려 "
    .. "있는 동안에는 아무것도 열지 않습니다."
L.AUTOOPEN_FREE_SLOTS = "빈 가방 칸 유지"
L.AUTOOPEN_FREE_SLOTS_DESC = "빈 가방 칸이 이 수보다 적으면 아무것도 열지 않아, 안에 든 물건이 들어갈 자리를 "
    .. "남겨 둡니다."
L.AUTOOPEN_SPECIAL = "특별한 용기도 열기"
L.AUTOOPEN_SPECIAL_DESC = "보통은 직접 결정하도록 남겨 두는 몇몇 용기도 엽니다. 공격대와 필드 우두머리의 보석 "
    .. "자루, 명절 선물, 그리고 퀘스트 아이템이나 제조법, 장비가 든 궤짝과 상자입니다."
L.AUTOOPEN_PICK_LOCKS = "오른쪽 클릭으로 자물쇠 따기"
L.AUTOOPEN_PICK_LOCKS_DESC = "가방에서 잠긴 금고를 오른쪽 클릭하면 자물쇠 따기를 시전하고, 이어서 "
    .. "엽니다."
L.AUTOOPEN_CHAT_DESC = "무엇을 열었는지 대화창에 알립니다."
L.AUTOOPEN_OPENED = "열었습니다: %s." -- one or more item links, each maybe with a count
L.AUTOOPEN_COUNT = "%s x%d" -- item link, how many
-- AutoSellJunk
L.AUTOSELLJUNK_TITLE = "자동 잡동사니 판매"
L.AUTOSELLJUNK_DESC = "상인과 대화하면 가방에 있는 회색 아이템을 팔고, 판매 금액을 대화창에 알립니다. "
    .. "건너뛰려면 건너뛰기 키를 누르고 있으십시오."
L.AUTOSELLJUNK_BUYBACK = "재매입 가능 수량만 판매"
L.AUTOSELLJUNK_BUYBACK_DESC = "직접 판 아이템 외에 상인의 재매입 목록에 남은 자리만큼만 잡동사니를 팔아, 실수로 "
    .. "판 물건도 다시 살 수 있게 합니다."
L.AUTOSELLJUNK_KEY_DESC = "상인과 대화할 때 이 키를 누르고 있으면 잡동사니를 팔지 않습니다."
L.AUTOSELLJUNK_CHAT_DESC = "판 아이템의 개수와 판매 금액, 그리고 재매입 목록이 가득 차서 팔지 못한 개수를 "
    .. "대화창에 알립니다."
-- count, money; the forms go by the count
L.AUTOSELLJUNK_SOLD = { "잡동사니 %d개를 %s에 팔았습니다." }
-- count, money, how many were left; the forms go by the first count
L.AUTOSELLJUNK_SOLD_FULL = {
    "잡동사니 %d개를 %s에 팔았습니다. 재매입 목록이 가득 찼습니다: %d개는 팔지 않았습니다.",
}
L.AUTOSELLJUNK_FULL = { -- count
    "재매입 목록이 가득 찼습니다: 잡동사니 %d개는 팔지 않았습니다.",
}
-- Restock (Vendors' part)
L.RESTOCK_TITLE = "자동 보충"
L.RESTOCK_DESC = "탄약이나 주문에 쓰는 재료를 파는 상인과 대화하면 정한 양까지 사고, 든 비용을 대화창에 알립니다. 건너뛰려면 건너뛰기 키를 누르고 있으십시오."
L.RESTOCK_NOTICE_DESC = "전투 중에 대화한 상인에게서는 사지 않으며, 전투가 시작되면 구매를 멈춥니다."
L.RESTOCK_AMMO = "탄약"
L.RESTOCK_AMMO_DESC = "탄약 칸의 화살이나 탄환을 더 삽니다."
L.RESTOCK_AMMO_COUNT = "지닐 탄약"
L.RESTOCK_AMMO_COUNT_DESC = "모든 가방을 합쳐 화살이나 탄환을 몇 개 지닐지 정합니다."
L.RESTOCK_REAGENTS = "재료"
L.RESTOCK_REAGENTS_DESC = "배운 주문이 소모하는 재료를 종류마다 더 삽니다."
L.RESTOCK_STACKS = "지닐 묶음"
L.RESTOCK_STACKS_DESC = "재료마다 가득 찬 묶음을 몇 개 지닐지 정합니다."
L.RESTOCK_STACKS_VALUE = { "%d묶음" } -- count
L.RESTOCK_LIMIT = "지출 한도"
L.RESTOCK_LIMIT_DESC = "상인 한 곳에서 쓸 수 있는 최대 금액입니다. 남은 것은 다음 방문 때 삽니다."
L.RESTOCK_LIMIT_NONE = "한도 없음"
L.RESTOCK_KEY_DESC = "상인과 대화할 때 이 키를 누르고 있으면 아무것도 사지 않습니다."
L.RESTOCK_CHAT_DESC = "산 물품과 비용, 그리고 지출 한도나 돈이 모자라 사지 못한 물품을 대화창에 알립니다."
L.RESTOCK_BOUGHT = "보충했습니다: %s, 비용 %s." -- the items bought, money
L.RESTOCK_COUNT = "%s x%d" -- item link, how many
L.RESTOCK_LIMIT_LEFT = "지출 한도에 도달했습니다. 사지 못한 물품: %s." -- the items
L.RESTOCK_NO_MONEY = "돈이 부족해 보충하지 못했습니다: %s." -- the items

-- Gathering
L.GATHERING_TITLE = "채집"
L.GATHERING_DESC = "광물 찾기나 약초 찾기를 켜 두고, 약초, 광맥, 무두질, 자물쇠에 필요한 숙련도를 툴팁에 "
    .. "표시합니다."

-- GatheringTracking
L.KEEPTRACKING_TITLE = "추적 유지"
L.GATHERINGTRACKING_TITLE = "채집 추적"
L.GATHERINGTRACKING_DESC = "광물 찾기나 약초 찾기를 켜 둡니다. 접속하거나, 지역을 이동하거나, 죽은 뒤에 다시 "
    .. "켜고, 원하면 둘을 번갈아 씁니다. 드워프는 보물 찾기를 더할 수 있습니다."
L.GATHERINGTRACKING_TRACK = "추적"
L.GATHERINGTRACKING_TRACK_DESC = "켜 둘 추적입니다. 게임은 한 번에 하나만 추적하므로 둘을 고르면 번갈아 "
    .. "켭니다."
L.GATHERINGTRACKING_TRACK_BOTH = "광물과 약초"
L.GATHERINGTRACKING_TRACK_MINERALS = "광물만"
L.GATHERINGTRACKING_TRACK_HERBS = "약초만"
L.GATHERINGTRACKING_REAPPLY = "다시 켜기"
L.GATHERINGTRACKING_REAPPLY_DESC = "접속하거나, 지역을 이동하거나, 되살아난 뒤 아무것도 추적하고 있지 않으면 "
    .. "추적을 다시 켭니다. 마지막에 켜져 있던 추적을, 아니면 여기서 고른 추적을 켭니다."
L.GATHERINGTRACKING_TREASURE = "보물 찾기"
L.GATHERINGTRACKING_TREASURE_DESC = "드워프의 보물 찾기도 켜 둡니다. 위에서 고른 추적과 번갈아 켜며, 둘 다 "
    .. "모르면 보물 찾기만 켜 둡니다."
L.GATHERINGTRACKING_SWAP = "번갈아 켜기"
L.GATHERINGTRACKING_SWAP_DESC = "고른 추적 중 하나가 켜져 있는 동안 둘을 번갈아 켭니다. 전투, 시전, 비행 "
    .. "중에는 기다립니다."
L.GATHERINGTRACKING_SWAP_EVERY_NAME = "전환 간격"
L.GATHERINGTRACKING_SWAP_EVERY_DESC = "전환 사이에 기다리는 시간입니다."
L.GATHERINGTRACKING_MUTE_SWAP = "전환 소리 끄기"
L.GATHERINGTRACKING_MUTE_SWAP_DESC = "전환하는 순간마다 게임의 효과음을 꺼서 추적 주문이 소리 없이 시전되게 "
    .. "합니다. 그 순간에 재생되던 다른 소리가 끊길 수 있습니다."
L.GATHERINGTRACKING_ANNOUNCE = "다시 켜지면 알림"
L.GATHERINGTRACKING_ANNOUNCE_DESC = "추적이 자동으로 다시 켜져 게임에 켜진 것으로 표시되면 대화창에 "
    .. "알립니다. 추적 강화 효과를 숨겨 두었을 때 유용합니다."
L.GATHERINGTRACKING_ANNOUNCED = "다시 켜졌습니다: %s." -- a tracking spell's name
L.GATHERINGTRACKING_CHAT_DESC = "게임이 추적 변경을 막으면 대화창에 알립니다."
L.GATHERINGTRACKING_FAILED = "'추적 유지'가 추적을 바꾸지 못했습니다: %s" -- error
L.GATHERINGTRACKING_BLOCKED = "게임이 '추적 유지'의 추적 변경을 막았습니다. /reload 할 때까지 "
    .. "멈춥니다."

-- SmallHelpers
L.SMALLHELPERS_TITLE = "작은 도우미"
L.SMALLHELPERS_DESC = "무기를 집어넣고, 전장에서 자동으로 이동하며, 동영상을 건너뛰고, 애완동물을 "
    .. "꺼내 두고, 특성에 맞춰 장비를 바꾸고, 소리 장치를 따라갑니다."

-- AutoStow
L.AUTOSTOW_TITLE = "무기 자동 집어넣기"
L.AUTOSTOW_DESC = "전투 중이 아닐 때 무기를 꺼낸 지 몇 초가 지나면 다시 넣습니다. 전투 뒤에 꺼낸 채 남았든 "
    .. "직접 꺼냈든 마찬가지입니다."
L.AUTOSTOW_DELAY = "대기 시간"
L.AUTOSTOW_DELAY_DESC = "전투가 끝나거나 무기를 꺼낸 뒤, 무기를 넣기 전까지 꺼내 둘 시간입니다."
L.AUTOSTOW_OUTSIDE_ONLY = "인스턴스 밖에서만"
L.AUTOSTOW_OUTSIDE_ONLY_DESC = "다음 전투가 늘 가까운 던전, 공격대, 전장에서는 무기를 꺼낸 채로 "
    .. "둡니다."

-- AutoDismount
L.AUTODISMOUNT_TITLE = "탈것 자동 하차"
L.AUTODISMOUNT_DESC = "주문 시전, 비행 경로 이용, 전리품 획득처럼 탈것에 타고 있거나 앉아 있어서 실패하는 "
    .. "행동을 하면 탈것에서 내리거나 일어섭니다."
L.AUTODISMOUNT_DISMOUNT = "탈것에서 내리기"
L.AUTODISMOUNT_DISMOUNT_DESC = "탈것에 탄 채로 주문을 시전하거나, 비행 조련사와 대화하거나, 공격하면 탈것에서 "
    .. "내립니다."
L.AUTODISMOUNT_STAND = "일어서기"
L.AUTODISMOUNT_STAND_DESC = "앉은 채로 주문을 시전하거나, 전리품을 획득하거나, 공격하면 일어섭니다."
L.AUTODISMOUNT_UNSHIFT = "변신 해제"
L.AUTODISMOUNT_UNSHIFT_DESC = "드루이드의 곰 변신이나 표범 변신 등 현재 변신 상태에서 사용할 수 없는 "
    .. "주문을 시전하려 하면 변신을 해제합니다."

-- AutoCompanion
L.AUTOCOMPANION_TITLE = "애완동물 자동 소환"
L.AUTOCOMPANION_DESC = "애완동물이 나와 있지 않으면 접속, 죽음, 비행, 탈것에서 내린 뒤 등에 하나를 "
    .. "소환합니다. 직접 돌려보낸 애완동물은 지역을 옮길 때까지 다시 소환하지 않습니다."
L.AUTOCOMPANION_PET = "애완동물"
L.AUTOCOMPANION_PET_DESC = "소환할 애완동물을 고릅니다. '마지막 소환'은 마지막으로 꺼내 둔 애완동물을 "
    .. "다시 부르고, 그 전에는 무작위로 즐겨찾는 애완동물을 부릅니다."
L.AUTOCOMPANION_PET_LAST = "마지막 소환"
L.AUTOCOMPANION_PET_FAVORITE = "무작위 즐겨찾기"
L.AUTOCOMPANION_PET_RANDOM = "무작위"
L.AUTOCOMPANION_INSTANCES = "던전과 공격대에서"
L.AUTOCOMPANION_INSTANCES_DESC = "던전과 공격대에서도 소환합니다."
L.AUTOCOMPANION_NOTICE = "전투 중이거나, 탈것을 탔거나, 은신 중이거나, 시전 중이거나, 음식을 먹는 "
    .. "중이거나, 적을 대상으로 잡고 있으면 기다립니다."
L.AUTOCOMPANION_NOTICE_DESC = "전장이나 투기장에서는 소환하지 않으며, 직접 돌려보낸 직후에도 "
    .. "소환하지 않습니다."
L.AUTOCOMPANION_BLOCKED = "게임이 '애완동물 자동 소환'의 소환을 막았습니다."
L.AUTOCOMPANION_BLOCKED_DESC = "/reload 할 때까지 멈춥니다."

-- TalentGear
L.TALENTGEAR_TITLE = "특성별 장비 구성"
L.TALENTGEAR_DESC = "특성 1과 특성 2 사이를 전환할 때 장비 구성 하나를 착용합니다. 장비 구성은 "
    .. "장비 관리창에서 만들며, 선택은 캐릭터별로 저장됩니다."
L.TALENTGEAR_PRIMARY = "특성 1"
L.TALENTGEAR_SECONDARY = "특성 2"
L.TALENTGEAR_SET_DESC = "이 특성으로 전환할 때 착용할 장비 구성을 선택합니다."
L.TALENTGEAR_NONE = "없음"
L.TALENTGEAR_NOTICE = "전투 중에는 장비를 바꿀 수 없으므로 전투가 끝난 뒤 착용합니다."
L.TALENTGEAR_CHAT_DESC = "어떤 장비 구성을 착용했는지 대화창에 알립니다."
L.TALENTGEAR_EQUIPPED = "%s 착용."

-- MountGear
L.MOUNTGEAR_TITLE = "탈것 속도 장비"
L.MOUNTGEAR_DESC = "탈것에 오르면 가방에 있는 탈것 속도를 높이는 장비를 착용하고, 내리면 원래 "
    .. "장비를 다시 착용합니다."
L.MOUNTGEAR_NOTICE_DESC = "전투 중에는 장비를 바꿀 수 없으므로, 전투 중에 탈것에서 내리면 전투가 "
    .. "끝난 뒤 원래 장비를 다시 착용합니다. 다시 착용한 장신구는 다른 장신구를 착용할 때처럼 "
    .. "30초 동안 사용할 수 없습니다. 이미 귀속된 장비만 착용합니다."
L.MOUNTGEAR_TRINKET = "장신구"
L.MOUNTGEAR_TRINKET_DESC = "'당근 달린 지팡이' 아이템을 착용합니다."
L.MOUNTGEAR_TRINKET_SLOT = "장신구 칸"
L.MOUNTGEAR_TRINKET_SLOT_DESC = "'당근 달린 지팡이' 아이템이 두 장신구 중 어느 쪽을 대신할지 정합니다."
L.MOUNTGEAR_TRINKET_UPPER = "위"
L.MOUNTGEAR_TRINKET_LOWER = "아래"
L.MOUNTGEAR_TRINKET_NO_USE = "사용할 수 있는 장신구 지키기"
L.MOUNTGEAR_TRINKET_NO_USE_DESC = "빈 칸을 먼저, 그다음 사용할 수 없는 장신구를 사용할 수 있는 "
    .. "장신구보다 먼저 대신해 재사용 대기시간을 지킵니다. 그 밖에는 '장신구 칸' 설정이 정합니다."
L.MOUNTGEAR_GLOVES = "장갑"
L.MOUNTGEAR_GLOVES_DESC = "'장갑 마법부여 - 숙련된 조련술' 마법이 부여된 장갑을 착용합니다."
L.MOUNTGEAR_BOOTS = "장화"
L.MOUNTGEAR_BOOTS_DESC = "'미스릴 박차' 아이템을 붙인 장화를 착용합니다."
L.MOUNTGEAR_INSTANCES = "던전과 전장에서도"
L.MOUNTGEAR_INSTANCES_DESC = "던전, 공격대, 전장 안에서도 장비를 바꿉니다. 끄면 그곳에서는 원래 장비를 "
    .. "그대로 착용합니다."
L.MOUNTGEAR_CHAT_DESC = "원래 장비를 다시 착용하지 못했을 때 대화창에 알립니다."
L.MOUNTGEAR_MISSING = "%s 아이템을 다시 착용하지 못했습니다: 가방에 없습니다." -- an item link
L.MOUNTGEAR_BAGS_FULL = "가방이 가득 차서 %s 아이템을 그대로 착용합니다." -- an item link

-- AutoGossip
L.AUTOGOSSIP_TITLE = "자동 대화"
L.AUTOGOSSIP_DESC = "NPC의 유일한 선택지를 대신 골라 은행, 상점, 기술 목록, 비행 지도가 바로 "
    .. "열리게 합니다."
L.AUTOGOSSIP_SECTION_NPCS = "자동 선택 대상"
L.AUTOGOSSIP_BANKER = "은행원"
L.AUTOGOSSIP_BANKER_DESC = "은행을 엽니다."
L.AUTOGOSSIP_VENDOR = "상인 및 수리"
L.AUTOGOSSIP_VENDOR_DESC = "상점을 엽니다."
L.AUTOGOSSIP_TRAINER = "기술 전문가"
L.AUTOGOSSIP_TRAINER_DESC = "전문가의 기술 목록을 엽니다."
L.AUTOGOSSIP_TAXI = "비행 조련사"
L.AUTOGOSSIP_TAXI_DESC = "비행 지도를 엽니다."
L.AUTOGOSSIP_STABLE = "야수 관리인"
L.AUTOGOSSIP_STABLE_DESC = "야수 우리를 엽니다."
L.AUTOGOSSIP_OTHER = "그 밖의 NPC"
L.AUTOGOSSIP_OTHER_DESC = "다른 NPC의 유일한 선택지를 고릅니다. 읽고 싶을 수도 있는 내용이 있어도 "
    .. "고릅니다. 골드가 드는 선택지는 여전히 먼저 묻고, 여관을 귀환 장소로 정하지는 않습니다."
L.AUTOGOSSIP_KEY_DESC = "NPC와 대화할 때 이 키를 누르고 있으면 선택지를 직접 고릅니다."

-- Invites (its parts are AutoDecline, below, AutoAcceptInvites, and WhisperInvite)
L.INVITES_TITLE = "초대"
L.INVITES_DESC = "파티 초대에 대신 응답하고, 귓속말로 초대를 요청한 플레이어를 초대하며, 결투와 길드 초대를 "
    .. "거절합니다."

-- AutoDecline
L.AUTODECLINE_TITLE = "자동 거절"
L.AUTODECLINE_DESC = "결투 신청과, 원하면 길드 초대와 길드 창단허가서도 오는 즉시 거절해 팝업이 방해하지 "
    .. "않게 합니다."
L.AUTODECLINE_DUELS = "결투"
L.AUTODECLINE_DUELS_DESC = "결투 신청을 거절합니다."
L.AUTODECLINE_GUILD_INVITES = "길드 초대"
L.AUTODECLINE_GUILD_INVITES_DESC = "친구가 보낸 것이라도 길드 초대를 거절합니다."
L.AUTODECLINE_GUILD_CHARTERS = "길드 창단허가서"
L.AUTODECLINE_GUILD_CHARTERS_DESC = "친구가 보낸 것이라도 길드 창단허가서 서명 요청을 거절합니다. 내 "
    .. "창단허가서는 그대로 열립니다."
L.AUTODECLINE_ALLOW_FRIENDS = "친구 및 길드원 제외"
L.AUTODECLINE_ALLOW_FRIENDS_DESC = "친구, Battle.net 친구, 길드원이 보낸 결투 신청은 거절하지 않습니다."
L.AUTODECLINE_CHAT_DESC = "누가 보낸 결투 신청, 초대 또는 길드 창단허가서 서명 요청을 거절했는지 대화창에 "
    .. "알립니다."
L.AUTODECLINE_DECLINED = "결투 신청을 거절했습니다: %s" -- player name
L.AUTODECLINE_DECLINED_INVITE = "파티 초대를 거절했습니다: %s" -- player name
L.AUTODECLINE_DECLINED_GUILD_INVITE = "길드 초대를 거절했습니다: %s" -- player name
L.AUTODECLINE_DECLINED_CHARTER = "길드 창단허가서 서명 요청을 거절했습니다: %s" -- player name
L.AUTODECLINE_SOMEONE = "알 수 없음"

-- AutoAcceptInvites (Party Invites)
L.PARTYINVITES_TITLE = "파티 초대"
L.PARTYINVITES_DESC = "친구와 길드원의 파티 초대를 수락하고, 원하면 그 밖의 사람이 보낸 초대는 "
    .. "거절합니다."
L.PARTYINVITES_DECLINE = "다른 초대 거절"
L.PARTYINVITES_DECLINE_DESC = "위에서 수락하지 않는 파티 초대를 오는 즉시 거절해 팝업이 방해하지 않게 "
    .. "합니다."
L.PARTYINVITES_SPARE_DESC = "위에서 수락하지 않을 때, 친구, Battle.net 친구, 길드원이 보낸 초대는 직접 "
    .. "답하도록 남겨 둡니다."
L.PARTYINVITES_CHAT_DESC = "누구의 초대를 수락하거나 거절했는지, 또는 대기열 때문에 남겨 두었는지 "
    .. "대화창에 알립니다."
L.AUTOACCEPT_TITLE = "초대 자동 수락"
L.AUTOACCEPT_FRIENDS = "친구"
L.AUTOACCEPT_FRIENDS_DESC = "친구 목록의 친구와 Battle.net 친구가 보낸 초대를 수락합니다."
L.AUTOACCEPT_GUILD = "길드원"
L.AUTOACCEPT_GUILD_DESC = "길드원이 보낸 초대를 수락합니다."
L.AUTOACCEPT_NOTICE_DESC = "전투 중에 온 초대는 전투가 끝나면 수락합니다. 던전이나 전장 대기열처럼 "
    .. "대기열에서 빠지게 되는 초대나 역할을 묻는 초대는 직접 답하도록 남겨 둡니다."
L.AUTOACCEPT_JOINED = "파티 초대를 수락했습니다: %s" -- player name
L.AUTOACCEPT_QUEUED = "수락하면 대기열에서 빠지므로 파티 초대를 남겨 두었습니다: %s" -- player name
L.AUTOACCEPT_SOMEONE = "알 수 없음"

-- WhisperInvite
L.WHISPERINVITE_TITLE = "귓속말 초대"
L.WHISPERINVITE_DESC = "플레이어가 \"inv\", \"invite\" 또는 직접 정한 키워드를 귓속말하면 파티에 "
    .. "초대합니다."
L.WHISPERINVITE_FROM = "초대 대상"
L.WHISPERINVITE_FROM_DESC = "누구의 귓속말에 초대를 보낼지 정합니다. 친구는 친구 목록의 친구와 "
    .. "Battle.net 친구입니다."
L.WHISPERINVITE_FROM_KNOWN = "친구와 길드원"
L.WHISPERINVITE_FROM_FRIENDS = "친구만"
L.WHISPERINVITE_FROM_ANYONE = "누구나"
L.WHISPERINVITE_CONVERT = "가득 차면 공격대로 전환"
L.WHISPERINVITE_CONVERT_DESC = "가득 찬 파티를 공격대로 바꿔 그 플레이어가 들어올 수 있게 합니다. "
    .. "공격대에서는 대부분의 퀘스트가 처치와 전리품을 세지 않습니다."
L.WHISPERINVITE_KEYWORD = "직접 정한 키워드"
L.WHISPERINVITE_KEYWORD_BUTTON = "키워드 설정"
L.WHISPERINVITE_KEYWORD_DESC = "\"inv\"와 \"invite\" 말고도 초대를 받는 단어입니다(예: \"123\"). "
    .. "대소문자는 상관없습니다. 비워 두면 없습니다."
L.WHISPERINVITE_KEYWORD_PROMPT = "inv와 invite 말고 초대를 받는 키워드입니다. 비워 두면 없습니다."
L.WHISPERINVITE_KEYWORD_SET = "귓속말 초대: \"%s\"를 귓속말해도 초대합니다." -- the keyword
L.WHISPERINVITE_KEYWORD_CLEARED = "귓속말 초대: 이제 \"inv\"와 \"invite\"만 초대합니다."
L.WHISPERINVITE_CHAT_DESC = "누구를 초대했는지, 그리고 파티가 가득 찼을 때 누가 요청했는지 대화창에 알립니다."
L.WHISPERINVITE_INVITED = "귓속말 요청으로 초대했습니다: %s" -- player name
L.WHISPERINVITE_CONVERTED = "파티를 공격대로 바꾸고 초대했습니다: %s" -- player name
L.WHISPERINVITE_FULL = "귓속말로 초대를 요청했지만 파티가 가득 찼습니다: %s" -- player name

-- AutoConfirm
L.AUTOCONFIRM_TITLE = "자동 확인"
L.AUTOCONFIRM_DESC = "기존 마법부여 효과를 덮어쓸 때 확인 창에서 자동으로 '예'를 선택합니다. 마법부여 숙련도를 "
    .. "올릴 때 마법부여 한 번에 클릭 한 번이면 됩니다. 착용하면 귀속되는 아이템을 착용할 때도 "
    .. "확인할 수 있습니다."
L.AUTOCONFIRM_REPLACE = "마법부여 교체"
L.AUTOCONFIRM_REPLACE_DESC = "기존 마법부여 효과를 덮어쓸 때 확인 창에서 자동으로 '예'를 선택합니다."
L.AUTOCONFIRM_BIND = "아이템 귀속"
L.AUTOCONFIRM_BIND_DESC = "마법부여로 아이템이 캐릭터에 귀속될 때 자동으로 확인합니다. 귀속된 아이템은 거래하거나 "
    .. "경매장에 올릴 수 없습니다."
L.AUTOCONFIRM_TRADEBIND = "거래 중 귀속"
L.AUTOCONFIRM_TRADEBIND_DESC = "거래창에서 시전한 마법부여가 아이템을 귀속시킬 수 있다는 경고를 닫아 거래가 "
    .. "계속되게 합니다."
L.AUTOCONFIRM_EQUIPBIND = "귀속되는 아이템 착용"
L.AUTOCONFIRM_EQUIPBIND_DESC = "아이템을 착용하면 캐릭터에 귀속된다는 경고를 자동으로 확인해 바로 착용합니다. "
    .. "아이템은 묻지 않고 귀속됩니다. 귀속된 아이템은 거래하거나 경매장에 올릴 수 없습니다."

-- AutoRelease
L.AUTORELEASE_TITLE = "사망 시 자동 이동"
L.AUTORELEASE_DESC = "전장에서 사망하면 자동으로 '지금 이동'을 선택합니다. 스스로 부활할 수 있거나 다른 "
    .. "플레이어가 부활시키는 중에는 이동하지 않습니다."
L.AUTORELEASE_DELAY = "대기 시간"
L.AUTORELEASE_DELAY_DESC = "사망한 뒤 '지금 이동'을 선택하기 전까지 기다리는 시간입니다."
L.AUTORELEASE_NOW = "즉시"
L.AUTORELEASE_KEY_DESC = "죽어 있는 동안 이 키를 누르고 있으면 쓰러진 자리에 그대로 있습니다."
L.AUTORELEASE_CHAT_DESC = "무덤으로 이동했을 때나 이동하지 않은 이유를 대화창에 알립니다."
L.AUTORELEASE_RELEASED = "무덤으로 이동했습니다."
L.AUTORELEASE_SELF_RES = "이동하지 않음: 스스로 부활할 수 있습니다."
L.AUTORELEASE_RES_OFFER = "이동하지 않음: 누군가 부활시키고 있습니다."

-- SkipCinematics
L.SKIPCINEMATICS_TITLE = "동영상 건너뛰기"
L.SKIPCINEMATICS_DESC = "게임의 인게임 영상과 동영상을 모두, 또는 이미 본 것만 건너뜁니다."
L.SKIPCINEMATICS_SKIP = "건너뛰기"
L.SKIPCINEMATICS_SKIP_DESC = "건너뛸 인게임 영상과 동영상입니다. 본 영상은 모든 캐릭터에 걸쳐 "
    .. "기록됩니다."
L.SKIPCINEMATICS_SKIP_SEEN = "본 것만"
L.SKIPCINEMATICS_SKIP_ALL = "모두"
L.SKIPCINEMATICS_KEY = "시청 키"
L.SKIPCINEMATICS_KEY_DESC = "인게임 영상이나 동영상이 시작될 때 이 키를 누르고 있으면 재생합니다."
L.SKIPCINEMATICS_NOASK = "묻지 않고 건너뛰기"
L.SKIPCINEMATICS_NOASK_DESC = "재생 중인 영상을 건너뛰려고 Esc 키(동영상에서는 스페이스 바도)를 누르면, "
    .. "게임이 확인을 묻지 않고 바로 건너뜁니다."
L.SKIPCINEMATICS_CHAT_DESC = "인게임 영상이나 동영상을 건너뛰면 대화창에 알립니다."
L.SKIPCINEMATICS_SKIPPED_CINEMATIC = "인게임 영상을 건너뛰었습니다."
L.SKIPCINEMATICS_SKIPPED_MOVIE = "동영상을 건너뛰었습니다."
L.SKIPCINEMATICS_RESET = "본 영상 기록"
L.SKIPCINEMATICS_RESET_BUTTON = "지우기"
L.SKIPCINEMATICS_RESET_DESC = "어떤 인게임 영상과 동영상을 봤는지 잊어, 각각 한 번씩 다시 재생되게 "
    .. "합니다."
L.SKIPCINEMATICS_RESET_CONFIRM = "어떤 인게임 영상과 동영상을 봤는지 기록을 지우시겠습니까?"
L.SKIPCINEMATICS_RESET_DONE = "본 영상 기록을 지웠습니다."


-- FishingKey (Fishing): Fishing Cast and Fishing Key, its parts
L.FISHING_TITLE = "낚시"
L.FISHING_DESC = "세상을 오른쪽 버튼으로 두 번 누르거나, 낚시 모드를 켜고 끄는 키로 낚시를 하고, "
    .. "음악 너머로 찌 소리를 듣습니다."
L.FISHING_DOUBLECLICK = "두 번 클릭으로 던지기"
L.FISHING_MODEKEY = "낚시 모드 키"

-- FishingCast
L.FISHINGCAST_TITLE = "낚시 시전"
L.FISHINGCAST_DESC = "낚싯대를 장착한 상태에서 게임 화면을 마우스 오른쪽 버튼으로 빠르게 두 번 클릭하면 낚시를 "
    .. "시전합니다."
L.FISHINGCAST_SPEED = "두 번 클릭 간격"
L.FISHINGCAST_SPEED_DESC = "첫 번째 오른쪽 클릭 뒤 두 번째 오른쪽 클릭까지 허용하는 최대 간격입니다."
L.FISHINGCAST_MS = "%dms" -- milliseconds
L.FISHINGCAST_COMBAT = "전투 경고"
L.FISHINGCAST_COMBAT_DESC = "낚싯대를 장착한 채 전투가 시작되면 한 번 경고합니다."
L.FISHINGCAST_COMBAT_TEXT = "낚싯대를 장착하고 있습니다."

-- FishingSound (Lib/FishingSound.lua): the sound options Fishing Cast and Fishing Key share
L.FISHINGSOUND_LOUDER = "찌 소리 키우기"
L.FISHINGSOUND_LOUDER_DESC = "낚시하는 동안 효과음을 키우고 배경음악을 줄여 물 튀는 소리를 잘 들리게 합니다. "
    .. "낚시를 멈추면 원래 음량으로 돌아갑니다."
L.FISHINGSOUND_MUSIC = "낚시 중 음악 음량"
L.FISHINGSOUND_MUSIC_DESC = "낚시하는 동안 음악이 나오는 크기입니다. 원래 음량이 이미 그만큼 낮으면 "
    .. "그대로 둡니다."

-- FishingKey
L.FISHINGKEY_TITLE = "낚시 키"
L.FISHINGKEY_DESC = "단축키 설정의 Forever++ 항목에서 정한 키로 낚시 모드를 켜고 끕니다. 낚싯대를 "
    .. "장착하고, '던지기·줍기 키'로 던지고 줍습니다."
L.FISHINGKEY_BINDING = "낚시 모드" -- in Blizzard's Key Bindings, and the button's tooltip
L.FISHINGKEY_NO_KEY = "아직 지정된 키가 없습니다." -- a gray row atop the module, with a button
L.FISHINGKEY_NO_KEY_DESC = "낚시 모드는 단축키 설정의 Forever++ 항목에서 고른 키로 켜고 끄며, 화면 버튼이 "
    .. "화면에 띄우는 버튼으로도 켜고 끌 수 있습니다."
L.FISHINGKEY_SAME_KEY = "낚시 모드가 던지기 키에 지정되어 있습니다." -- a gray row atop the module, with a button
L.FISHINGKEY_SAME_KEY_DESC = "단축키 설정의 낚시 모드 키가 여기서 고른 던지기·줍기 키와 같아서, 낚시 모드는 "
    .. "그 키를 건드리지 않습니다. 그러지 않으면 모드를 끄는 키를 차지하게 됩니다. 여기서 다른 키를 고르거나 "
    .. "낚시 모드에 다른 키를 지정하세요."
L.FISHINGKEY_COMBAT = "장비와 키는 전투 중이 아닐 때만 바꿉니다."
L.FISHINGKEY_COMBAT_DESC = "게임은 전투 중이 아닐 때만 장비와 키를 바꿀 수 있게 합니다. 낚시 모드 중에 전투가 "
    .. "시작되면 전투가 끝날 때까지 던지기 키는 원래 지정한 동작을 하며, 전투 중에 모드를 켜거나 끄면 전투가 "
    .. "끝난 뒤 장비를 바꿉니다."
L.FISHINGKEY_KEY = "던지기·줍기 키"
L.FISHINGKEY_KEY_DESC = "낚시 모드가 켜져 있는 동안 낚시를 시전하고 찌를 줍는 키입니다. 그동안만 빌려 쓰며, "
    .. "모드가 끝나면 키는 원래 지정한 동작으로 돌아갑니다."
L.FISHINGKEY_INTERACT = "상호작용 키 켜기"
L.FISHINGKEY_INTERACT_DESC = "낚시 모드가 켜져 있는 동안 게임의 상호작용 단축키 활성화 설정을 켜서 "
    .. "키로 찌를 주울 수 있게 합니다. 그 뒤 원래 설정으로 되돌립니다."
L.FISHINGKEY_GEAR = "낚시 장비"
L.FISHINGKEY_GEAR_DESC = "낚싯대와 함께, 낚시 보너스 때문에 착용하는 가방 속 장비(낚시 모자 등)도 "
    .. "착용합니다. 이미 귀속된 장비만 착용합니다."
L.FISHINGKEY_BUTTON = "화면 버튼"
L.FISHINGKEY_BUTTON_DESC = "낚시 모드를 켜고 끄는 버튼을 표시합니다. 편집 모드에서 옮길 수 있습니다."
L.FISHINGKEY_GLOW_DESC = "낚시 모드가 켜져 있는 동안 버튼의 빛입니다."
L.FISHINGKEY_CHAT_DESC = "낚시 모드가 켜지거나 꺼질 때, 착용할 낚싯대가 없을 때, 원래 장비를 다시 착용하지 "
    .. "못했을 때 대화창에 알립니다."
L.FISHINGKEY_TOOLTIP_KEY = "던지기·줍기:" -- on the button's tooltip, before the key's name
L.FISHINGKEY_HINT_ON = "<낚시 모드를 켜려면 클릭>"
L.FISHINGKEY_HINT_OFF = "<낚시 모드를 끄려면 클릭>"
L.FISHINGKEY_ON = "낚시 모드가 켜졌습니다: %s 키로 던지고 줍습니다." -- the key's name
L.FISHINGKEY_OFF = "낚시 모드가 꺼졌습니다."
L.FISHINGKEY_NO_POLE = "가방에 낚싯대가 없습니다."
L.FISHINGKEY_UNBOUND = "%s 아이템은 착용하면 귀속되므로 처음에는 직접 착용하세요." -- an item link
L.FISHINGKEY_BAGS_FULL = "가방이 가득 차서 %s 아이템을 그대로 착용합니다." -- an item link
L.FISHINGKEY_MISSING = "%s 아이템을 다시 착용하지 못했습니다: 가방에 없습니다." -- an item link


-- AutoWeaponBuff
L.AUTOWEAPONBUFF_TITLE = "자동 무기 강화"
L.AUTOWEAPONBUFF_DESC = "가방에서 숫돌, 무게추, 오일, 독, 미끼를 오른쪽 클릭하거나 행동 단축바에서 사용하면 "
    .. "바로 무기에 바릅니다. 주장비에 바르며, 보조장비에만 맞으면 보조장비에 바릅니다."
L.AUTOWEAPONBUFF_NOTICE_DESC = "게임은 전투 중에 애드온이 가방이나 행동 단축바 클릭의 동작을 바꾸지 못하게 "
    .. "하므로, 전투가 끝날 때까지는 블리자드 기본 동작대로 작동합니다."
L.AUTOWEAPONBUFF_WARN = "맞는 무기가 없으면 경고"
L.AUTOWEAPONBUFF_WARN_DESC = "날이 있는 무기만 장착한 상태에서 무게추를 사용할 때처럼 적용할 수 있는 무기가 "
    .. "없으면, 적용 대상을 선택하는 대신 화면 위쪽에 붉은 글씨로 경고를 표시합니다."
L.AUTOWEAPONBUFF_WARN_TEXT = "장착한 무기 중 다음을 바를 수 있는 것이 없습니다: %s" -- item name
L.AUTOWEAPONBUFF_WARN_TEXT_ANY = "이 아이템을 적용할 수 있는 무기를 장착하고 있지 않습니다."
L.AUTOWEAPONBUFF_LEARNED_LINE = "무기 강화 학습: %s - %s에 사용." -- item name, weapon type

-- ComprehendScrolls
L.COMPREHENDSCROLLS_TITLE = "두루마리 이해"
L.COMPREHENDSCROLLS_DESC = "가방에 있는 마법사의 두루마리를 오른쪽 클릭하면, 마법책을 열지 않고 바로 두루마리 "
    .. "이해를 시전합니다."
L.COMPREHENDSCROLLS_NOTICE_DESC = "게임은 전투 중에 애드온이 가방 클릭의 동작을 바꾸지 못하게 하므로, 전투가 "
    .. "끝날 때까지는 오른쪽 클릭이 블리자드 기본 동작대로 작동합니다."

-- AutoScreenshot
L.AUTOSCREENSHOT_TITLE = "자동 스크린샷"
L.AUTOSCREENSHOT_DESC = "레벨이 오르거나, 업적을 달성하거나, 우두머리를 처치하는 등 남겨 둘 만한 순간에 "
    .. "스크린샷을 찍습니다."
L.AUTOSCREENSHOT_SECTION_EVENTS = "스크린샷을 찍을 때"
L.AUTOSCREENSHOT_HIDE_UI = "인터페이스 숨기기"
L.AUTOSCREENSHOT_HIDE_UI_DESC = "Alt+Z처럼 스크린샷을 찍는 동안 인터페이스를 숨깁니다. 게임이 허용하지 않는 "
    .. "전투 중에는 숨기지 않습니다."
L.AUTOSCREENSHOT_HIDE_OWN = "직접 찍는 스크린샷도"
L.AUTOSCREENSHOT_HIDE_OWN_DESC = "아래 순간을 모두 꺼 두었더라도, 스크린샷 키(Print Screen)로 직접 찍는 "
    .. "스크린샷에서도 인터페이스를 숨깁니다. 전투 중에는 숨기지 않습니다."
L.AUTOSCREENSHOT_NO_HDR = "찍을 때 HDR 끄기"
L.AUTOSCREENSHOT_NO_HDR_DESC = "스크린샷을 찍는 동안 HDR을 꺼서 뿌옇게 나오지 않게 합니다. 전투 중에는 "
    .. "작동하지 않습니다."
L.AUTOSCREENSHOT_CHAT_DESC = "스크린샷을 찍은 이유를 대화창에 알립니다."
L.AUTOSCREENSHOT_PLAYED_TIME = "레벨업 시 플레이 시간"
L.AUTOSCREENSHOT_PLAYED_TIME_DESC = "레벨이 오르면 /played 플레이 시간을 대화창에 표시해 스크린샷에 함께 "
    .. "담기게 합니다."
L.AUTOSCREENSHOT_TAKEN = "스크린샷을 찍었습니다: %s." -- the checkbox's name, such as Level Up
L.AUTOSCREENSHOT_LEVEL_UP = "레벨업"
L.AUTOSCREENSHOT_LEVEL_UP_DESC = "새 레벨에 도달했을 때."
L.AUTOSCREENSHOT_ACHIEVEMENT = "업적"
L.AUTOSCREENSHOT_ACHIEVEMENT_DESC = "다른 캐릭터로 달성한 적 없는 업적을 달성했을 때."
L.AUTOSCREENSHOT_LOOT = "전리품"
L.AUTOSCREENSHOT_LOOT_DESC = "아래 등급 이상의 아이템을 받았을 때."
L.AUTOSCREENSHOT_LOOT_QUALITY = "전리품 등급"
L.AUTOSCREENSHOT_LOOT_QUALITY_DESC = "스크린샷을 찍는 가장 낮은 아이템 등급입니다."
L.AUTOSCREENSHOT_BOSS_KILL = "우두머리 처치"
L.AUTOSCREENSHOT_BOSS_KILL_DESC = "소속 파티나 공격대가 던전 또는 공격대 우두머리를 처치했을 때."
L.AUTOSCREENSHOT_REPUTATION_DESC = "어떤 진영과 약간 우호적, 우호적, 매우 우호적, 확고한 동맹 관계에 도달했을 "
    .. "때."
L.AUTOSCREENSHOT_PVP_RANK = "PvP 계급"
L.AUTOSCREENSHOT_PVP_RANK_DESC = "새 PvP 계급에 도달했을 때."
L.AUTOSCREENSHOT_NEW_TITLE = "새 칭호"
L.AUTOSCREENSHOT_NEW_TITLE_DESC = "새 칭호를 얻었을 때."
L.AUTOSCREENSHOT_BATTLEGROUND = "전장 종료"
L.AUTOSCREENSHOT_BATTLEGROUND_DESC = "전장이 끝나 점수판이 떠 있을 때."
L.AUTOSCREENSHOT_DEATH = "죽었을 때"
L.AUTOSCREENSHOT_DEATH_DESC = "죽었을 때."

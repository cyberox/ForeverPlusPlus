local _, ns = ...
local L = ns.NewLocale("deDE")
if not L then
    return
end

-- FastLoot
L.FASTLOOT_TITLE = "Schnelles Plündern"
L.FASTLOOT_DESC = "Nimmt mit dem „Schnell-Plündern“ des Spiels alles auf einmal, statt auf das "
    .. "Beutefenster zu warten."
L.FASTLOOT_BLIZZARD_OFF = "Schnell-Plündern ist aus." -- a gray row under the checkbox, with a button
L.FASTLOOT_BLIZZARD_OFF_DESC = "Blizzards Schnell-Plündern ist aus, daher geht nur die Beute schnell, "
    .. "die Ihr mit gehaltener Plündertaste (Umschalt) nehmt."
L.FASTLOOT_HIDE_WINDOW = "Beutefenster ausblenden"
L.FASTLOOT_HIDE_WINDOW_DESC = "Blendet das Beutefenster aus, während alles auf einmal genommen wird. "
    .. "Es erscheint, sobald etwas übrig bleibt, das Ihr von Hand plündern müsst."

-- AutoRepair
L.AUTOREPAIR_TITLE = "Automatisch reparieren"
L.AUTOREPAIR_DESC = "Repariert Eure gesamte Ausrüstung, wenn Ihr mit einem Händler sprecht, der "
    .. "repariert, und nennt die Kosten im Chat. Haltet die Taste zum Überspringen, um es "
    .. "auszulassen."
L.AUTOREPAIR_FUNDS = "Bezahlen mit"
L.AUTOREPAIR_FUNDS_DESC = "Wessen Geld die Reparaturen bezahlt."
L.AUTOREPAIR_FUNDS_GUILD_FIRST = "Gildenbank, dann eigenes Geld"
L.AUTOREPAIR_FUNDS_GUILD = "Nur Gildenbank"
L.AUTOREPAIR_FUNDS_OWN = "Nur eigenes Geld"
L.AUTOREPAIR_MIN_COST = "Mindestkosten"
L.AUTOREPAIR_MIN_COST_DESC = "Repariert nur, wenn es mindestens so viel kostet, damit ein kurzer "
    .. "Halt beim Händler nicht jedes Mal ein paar Kupfer ausgibt."
L.AUTOREPAIR_MIN_COST_ANY = "Beliebige Kosten"
L.AUTOREPAIR_KEY_DESC = "Haltet diese Taste, während Ihr mit dem Händler sprecht, um Eure Ausrüstung "
    .. "nicht zu reparieren."
L.AUTOREPAIR_CHAT_DESC = "Nennt im Chat die Reparaturkosten oder warum sie nicht bezahlt werden "
    .. "konnten."
L.AUTOREPAIR_REPAIRED = "Repariert für %s." -- cost
L.AUTOREPAIR_REPAIRED_GUILD = "Repariert für %s aus der Gildenbank." -- cost
L.AUTOREPAIR_NO_MONEY = "Nicht genug Geld für die Reparatur (%s)." -- cost
L.AUTOREPAIR_NO_GUILD_MONEY = "Die Gildenbank kann die Reparatur nicht bezahlen (%s)." -- cost

-- AutoOpen
L.AUTOOPEN_TITLE = "Behälter automatisch öffnen"
L.AUTOOPEN_DESC = "Öffnet Muscheln, Säcke, aufgeschlossene Schließkassetten und die anderen Behälter "
    .. "in Euren Taschen von selbst."
L.AUTOOPEN_NOTICE = "Wartet Kampf, Verstohlenheit, Zaubern und offene Fenster ab."
L.AUTOOPEN_NOTICE_DESC = "Nichts wird geöffnet, solange Ihr kämpft, schleicht oder zaubert, oder "
    .. "solange ein Beute-, Händler-, Post-, Bank-, Handels- oder Auktionsfenster offen ist."
L.AUTOOPEN_FREE_SLOTS = "Taschenplätze frei halten"
L.AUTOOPEN_FREE_SLOTS_DESC = "Öffnet keine Behälter, solange weniger als die eingestellte "
    .. "Anzahl an Taschenplätzen frei ist, damit der Inhalt Platz hat."
L.AUTOOPEN_SPECIAL = "Besondere Behälter öffnen"
L.AUTOOPEN_SPECIAL_DESC = "Öffnet auch die wenigen Behälter, über die Ihr sonst selbst entscheidet: "
    .. "Edelsteinsäcke von Schlachtzugs- und Weltbossen, Feiertagsgeschenke sowie Truhen und Kisten "
    .. "mit einem Questgegenstand, einem Rezept oder einem Ausrüstungsteil."
L.AUTOOPEN_PICK_LOCKS = "Schlösser per Rechtsklick knacken"
L.AUTOOPEN_PICK_LOCKS_DESC = "Rechtsklickt eine verschlossene Schließkassette in Euren Taschen, um "
    .. "„Schloss knacken“ darauf zu wirken; danach wird sie geöffnet."
L.AUTOOPEN_CHAT_DESC = "Nennt im Chat, was geöffnet wurde."
L.AUTOOPEN_OPENED = "Geöffnet: %s" -- one or more item links, each maybe with a count
L.AUTOOPEN_COUNT = "%s x%d" -- item link, how many
-- AutoSellJunk
L.AUTOSELLJUNK_TITLE = "Plunder automatisch verkaufen"
L.AUTOSELLJUNK_DESC = "Verkauft die grauen Gegenstände in Euren Taschen, wenn Ihr mit einem Händler "
    .. "sprecht, und nennt den Erlös im Chat. Haltet die Taste zum Überspringen, um es auszulassen."
L.AUTOSELLJUNK_BUYBACK = "Rückkaufplätze beachten"
L.AUTOSELLJUNK_BUYBACK_DESC = "Verkauft nur so viel Plunder, wie neben Euren eigenen Verkäufen in die "
    .. "Rückkaufliste des Händlers passt, damit Ihr versehentlich Verkauftes noch zurückkaufen könnt."
L.AUTOSELLJUNK_KEY_DESC = "Haltet diese Taste, während Ihr mit dem Händler sprecht, um Euren Plunder "
    .. "zu behalten."
L.AUTOSELLJUNK_CHAT_DESC = "Nennt im Chat, wie viele Gegenstände verkauft wurden und für wie viel, "
    .. "und wie viele unverkauft blieben, weil die Rückkaufliste voll war."
-- count, money; the forms go by the count
L.AUTOSELLJUNK_SOLD = { "%d Plunderteil für %s verkauft.", "%d Plunderteile für %s verkauft." }
-- count, money, how many were left; the forms go by the first count
L.AUTOSELLJUNK_SOLD_FULL = {
    "%d Plunderteil für %s verkauft. Rückkauf ist voll: %d unverkauft.",
    "%d Plunderteile für %s verkauft. Rückkauf ist voll: %d unverkauft.",
}
L.AUTOSELLJUNK_FULL = { -- count
    "Rückkauf ist voll: %d Plunderteil bleibt unverkauft.",
    "Rückkauf ist voll: %d Plunderteile bleiben unverkauft.",
}
-- Restock (Vendors' part)
L.RESTOCK_TITLE = "Automatisch nachkaufen"
L.RESTOCK_DESC = "Kauft Munition und die Reagenzien Eurer Zauber bis zu den gewählten Mengen nach, "
    .. "wenn Ihr mit einem Händler sprecht, der sie verkauft, und nennt die Kosten im Chat. Haltet "
    .. "die Taste zum Überspringen, um es auszulassen."
L.RESTOCK_NOTICE_DESC = "Ein Händler, mit dem Ihr im Kampf sprecht, wird übergangen, und der Kauf "
    .. "endet, sobald ein Kampf beginnt."
L.RESTOCK_AMMO = "Munition"
L.RESTOCK_AMMO_DESC = "Kauft die Pfeile oder Kugeln in Eurem Munitionsplatz nach."
L.RESTOCK_AMMO_COUNT = "Mitgeführte Munition"
L.RESTOCK_AMMO_COUNT_DESC = "Wie viele Pfeile oder Kugeln Ihr dabeihaben wollt, über alle Taschen "
    .. "gezählt."
L.RESTOCK_REAGENTS = "Reagenzien"
L.RESTOCK_REAGENTS_DESC = "Kauft jedes Reagenz nach, das Eure bekannten Zauber verbrauchen."
L.RESTOCK_STACKS = "Mitgeführte Stapel"
L.RESTOCK_STACKS_DESC = "Wie viele volle Stapel jedes Reagenzes Ihr dabeihaben wollt."
L.RESTOCK_STACKS_VALUE = { "%d Stapel", "%d Stapel" } -- count
L.RESTOCK_LIMIT = "Ausgabenlimit"
L.RESTOCK_LIMIT_DESC = "Wie viel bei einem Händler höchstens ausgegeben wird. Der Rest wartet auf "
    .. "Euren nächsten Besuch."
L.RESTOCK_LIMIT_NONE = "Kein Limit"
L.RESTOCK_KEY_DESC = "Haltet diese Taste, während Ihr mit dem Händler sprecht, um nichts zu kaufen."
L.RESTOCK_CHAT_DESC = "Nennt im Chat, was gekauft wurde und was es kostete, und was das "
    .. "Ausgabenlimit oder Euer Geld ungekauft ließ."
L.RESTOCK_BOUGHT = "Nachgekauft: %s für %s." -- the items bought, money
L.RESTOCK_COUNT = "%s x%d" -- item link, how many
L.RESTOCK_LIMIT_LEFT = "Ausgabenlimit erreicht, noch zu kaufen: %s." -- the items
L.RESTOCK_NO_MONEY = "Nicht genug Geld zum Nachkaufen: %s." -- the items

-- Gathering
L.GATHERING_TITLE = "Sammeln"
L.GATHERING_DESC = "Hält „Mineraliensuche“ oder „Kräutersuche“ an und zeigt im Tooltip die Fertigkeit, "
    .. "die ein Kraut, ein Vorkommen, eine Haut oder ein Schloss braucht."

-- GatheringTracking
L.KEEPTRACKING_TITLE = "Aufspüren an lassen"
L.GATHERINGTRACKING_TITLE = "Rohstoffsuche"
L.GATHERINGTRACKING_DESC = "Hält „Mineraliensuche“ oder „Kräutersuche“ an: schaltet sie nach dem "
    .. "Einloggen, einem Zonenwechsel oder dem Tod wieder ein und wechselt auf Wunsch zwischen "
    .. "beiden. Ein Zwerg kann „Schatzsucher“ dazunehmen."
L.GATHERINGTRACKING_TRACK = "Aufspüren"
L.GATHERINGTRACKING_TRACK_DESC = "Welche Sucharten aktiv bleiben sollen. Im Spiel kann jeweils nur "
    .. "eine Suchart aktiv sein, daher wechseln sich beide ab."
L.GATHERINGTRACKING_TRACK_BOTH = "Mineralien und Kräuter"
L.GATHERINGTRACKING_TRACK_MINERALS = "Nur Mineralien"
L.GATHERINGTRACKING_TRACK_HERBS = "Nur Kräuter"
L.GATHERINGTRACKING_REAPPLY = "Wieder einschalten"
L.GATHERINGTRACKING_REAPPLY_DESC = "Schaltet das Aufspüren nach dem Einloggen, einem Zonenwechsel oder "
    .. "der Wiederbelebung wieder ein, wenn nichts aufgespürt wird: das zuletzt aktive, sonst das "
    .. "hier Gewählte."
L.GATHERINGTRACKING_TREASURE = "Schatzsucher"
L.GATHERINGTRACKING_TREASURE_DESC = "Hält auch „Schatzsucher“ des Zwergs an. Es wechselt sich mit dem "
    .. "oben gewählten Aufspüren ab oder bleibt allein an, wenn Ihr keines davon kennt."
L.GATHERINGTRACKING_SWAP = "Zwischen ihnen wechseln"
L.GATHERINGTRACKING_SWAP_DESC = "Wechselt zwischen den gewählten Sucharten, solange eine davon aktiv "
    .. "ist. Im Kampf, beim Zaubern und während eines Flugs findet kein Wechsel statt."
L.GATHERINGTRACKING_SWAP_EVERY_NAME = "Wechselintervall"
L.GATHERINGTRACKING_SWAP_EVERY_DESC = "Wie lange zwischen zwei Wechseln gewartet wird."
L.GATHERINGTRACKING_MUTE_SWAP = "Wechselgeräusch stumm"
L.GATHERINGTRACKING_MUTE_SWAP_DESC = "Schaltet die Soundeffekte des Spiels für den Moment jedes Wechsels "
    .. "aus, damit der Aufspürzauber still ist. Ein Sound, der genau dann spielt, kann abbrechen."
L.GATHERINGTRACKING_ANNOUNCE = "Wiedereinschalten melden"
L.GATHERINGTRACKING_ANNOUNCE_DESC = "Meldet im Chat, wenn das Aufspüren für Euch wieder eingeschaltet "
    .. "wurde, sobald das Spiel es als an zeigt. Nützlich bei ausgeblendetem Aufspür-Buff."
L.GATHERINGTRACKING_ANNOUNCED = "%s ist wieder an." -- a tracking spell's name
L.GATHERINGTRACKING_CHAT_DESC = "Meldet im Chat, wenn das Spiel es daran hindert, das Aufspüren "
    .. "zu ändern."
L.GATHERINGTRACKING_FAILED = "Aufspüren an lassen konnte das Aufspüren nicht ändern: %s" -- error
L.GATHERINGTRACKING_BLOCKED = "Das Spiel hat Aufspüren an lassen daran gehindert, das Aufspüren zu "
    .. "ändern. Es ruht bis /reload."

-- SmallHelpers
L.SMALLHELPERS_TITLE = "Kleine Helfer"
L.SMALLHELPERS_DESC = "Steckt Eure Waffen weg, lässt Euren Geist auf Schlachtfeldern frei, überspringt "
    .. "Videosequenzen, hält ein Haustier draußen, wechselt die Ausrüstung mit Euren Talenten und "
    .. "folgt Eurem Audiogerät."

-- AutoStow
L.AUTOSTOW_TITLE = "Waffen automatisch wegstecken"
L.AUTOSTOW_DESC = "Steckt Eure Waffen weg, sobald sie außerhalb des Kampfes ein paar Sekunden gezogen "
    .. "waren, ob ein Kampf sie gezogen ließ oder Ihr sie selbst gezogen habt."
L.AUTOSTOW_DELAY = "Verzögerung"
L.AUTOSTOW_DELAY_DESC = "Wie lange Eure Waffen nach dem Kampf oder nach dem Ziehen noch gezogen "
    .. "bleiben, bevor sie weggesteckt werden."
L.AUTOSTOW_OUTSIDE_ONLY = "Nur außerhalb von Instanzen"
L.AUTOSTOW_OUTSIDE_ONLY_DESC = "Lässt Eure Waffen in Dungeons, Schlachtzügen und auf Schlachtfeldern "
    .. "gezogen, wo der nächste Kampf nie weit ist."

-- AutoDismount
L.AUTODISMOUNT_TITLE = "Automatisch absitzen"
L.AUTODISMOUNT_DESC = "Steigt vom Reittier ab oder steht auf, wenn etwas fehlschlägt, weil Ihr "
    .. "reitet oder sitzt, etwa ein Zauber, ein Flug beim Flugmeister oder das Plündern."
L.AUTODISMOUNT_DISMOUNT = "Absitzen"
L.AUTODISMOUNT_DISMOUNT_DESC = "Steigt vom Reittier ab, wenn Ihr beim Reiten einen Zauber wirkt, mit "
    .. "einem Flugmeister sprecht oder angreift."
L.AUTODISMOUNT_STAND = "Aufstehen"
L.AUTODISMOUNT_STAND_DESC = "Steht auf, wenn Ihr im Sitzen einen Zauber wirkt, plündert oder angreift."
L.AUTODISMOUNT_UNSHIFT = "Gestalt verlassen"
L.AUTODISMOUNT_UNSHIFT_DESC = "Verlässt eine Gestalt, etwa die Bären- oder Katzengestalt eines Druiden, "
    .. "wenn Ihr einen Zauber wirkt, der darin nicht gewirkt werden kann."

-- AutoCompanion
L.AUTOCOMPANION_TITLE = "Haustier automatisch beschwören"
L.AUTOCOMPANION_DESC = "Beschwört eines Eurer Haustiere, sobald keines draußen ist, etwa nach dem "
    .. "Einloggen, dem Tod, einem Flug oder dem Absteigen. Eines, das Ihr wegschickt, bleibt weg, bis "
    .. "Ihr die Zone wechselt."
L.AUTOCOMPANION_PET = "Haustier"
L.AUTOCOMPANION_PET_DESC = "Wählt, welches Haustier beschworen wird. Zuletzt beschworen holt das "
    .. "zurück, das Ihr draußen hattet, oder ein zufälliges Lieblingshaustier, bis Ihr eines draußen "
    .. "hattet."
L.AUTOCOMPANION_PET_LAST = "Zuletzt beschworen"
L.AUTOCOMPANION_PET_FAVORITE = "Zufälliges Lieblingshaustier"
L.AUTOCOMPANION_PET_RANDOM = "Zufällig"
L.AUTOCOMPANION_INSTANCES = "In Dungeons und Schlachtzügen"
L.AUTOCOMPANION_INSTANCES_DESC = "Beschwört auch in Dungeons und Schlachtzügen eines."
L.AUTOCOMPANION_NOTICE = "Wartet, solange Ihr im Kampf, beritten oder verstohlen seid, zaubert, "
    .. "esst oder einen Feind im Ziel habt."
L.AUTOCOMPANION_NOTICE_DESC = "Beschwört nie in Schlachtfeldern oder Arenen und nie direkt, nachdem "
    .. "Ihr selbst eines weggeschickt habt."
L.AUTOCOMPANION_BLOCKED = "Das Spiel hat Haustier automatisch beschwören daran gehindert, ein "
    .. "Haustier zu beschwören."
L.AUTOCOMPANION_BLOCKED_DESC = "Es ruht bis /reload."

-- TalentGear
L.TALENTGEAR_TITLE = "Ausrüstungssets nach Talenten"
L.TALENTGEAR_DESC = "Legt eines Eurer Ausrüstungssets an, wenn Ihr zwischen Euren primären und "
    .. "sekundären Talenten wechselt. Sets werden im Ausrüstungsmanager erstellt, und die Auswahl "
    .. "wird für jeden Charakter einzeln gespeichert."
L.TALENTGEAR_PRIMARY = "Erste Talentspezialisierung"
L.TALENTGEAR_SECONDARY = "Sekundäre Talente"
L.TALENTGEAR_SET_DESC = "Wählt das Ausrüstungsset, das beim Wechsel zu diesen Talenten angelegt wird."
L.TALENTGEAR_NONE = "Keins"
L.TALENTGEAR_NOTICE = "Im Kampf kann keine Ausrüstung gewechselt werden, daher wird ein Set erst "
    .. "nach dem Kampf angelegt."
L.TALENTGEAR_CHAT_DESC = "Meldet im Chat, welches Ausrüstungsset angelegt wurde."
L.TALENTGEAR_EQUIPPED = "%s angelegt."

-- MountGear
L.MOUNTGEAR_TITLE = "Reittempo-Ausrüstung"
L.MOUNTGEAR_DESC = "Legt beim Aufsitzen die Ausrüstung aus Euren Taschen an, die Euer Reittier "
    .. "schneller macht, und beim Absitzen wieder Eure eigene."
L.MOUNTGEAR_NOTICE_DESC = "Im Kampf lässt sich keine Ausrüstung wechseln. Sitzt Ihr in einem Kampf "
    .. "ab, wird Eure eigene Ausrüstung daher nach dem Kampf wieder angelegt. Ein wieder angelegter "
    .. "Schmuck kann 30 Sekunden lang nicht benutzt werden, wie jeder Schmuck, den Ihr anlegt. Nur "
    .. "Ausrüstung, die bereits an Euch gebunden ist, wird angelegt."
L.MOUNTGEAR_TRINKET = "Schmuck"
L.MOUNTGEAR_TRINKET_DESC = "Legt „Karotte am Stiel“ an."
L.MOUNTGEAR_TRINKET_SLOT = "Schmuckplatz"
L.MOUNTGEAR_TRINKET_SLOT_DESC = "Welches Eurer beiden Schmuckstücke „Karotte am Stiel“ ersetzt."
L.MOUNTGEAR_TRINKET_UPPER = "Oben"
L.MOUNTGEAR_TRINKET_LOWER = "Unten"
L.MOUNTGEAR_TRINKET_NO_USE = "Benutzbare Schmuckstücke behalten"
L.MOUNTGEAR_TRINKET_NO_USE_DESC = "Ersetzt erst einen leeren Platz, dann ein Schmuckstück, das Ihr "
    .. "nicht benutzen könnt, vor einem benutzbaren, damit dieses seine Abklingzeit behält. Sonst "
    .. "entscheidet „Schmuckplatz“."
L.MOUNTGEAR_GLOVES = "Handschuhe"
L.MOUNTGEAR_GLOVES_DESC = "Legt Handschuhe mit „Handschuhe - Reitfertigkeit“ an."
L.MOUNTGEAR_BOOTS = "Stiefel"
L.MOUNTGEAR_BOOTS_DESC = "Legt Stiefel mit „Mithrilsporen“ an."
L.MOUNTGEAR_INSTANCES = "In Dungeons und Schlachtfeldern"
L.MOUNTGEAR_INSTANCES_DESC = "Wechselt die Ausrüstung auch in Dungeons, Schlachtzügen und auf "
    .. "Schlachtfeldern. Aus, bleibt dort Eure eigene Ausrüstung angelegt."
L.MOUNTGEAR_CHAT_DESC = "Nennt im Chat, wenn Eure eigene Ausrüstung nicht wieder angelegt werden konnte."
L.MOUNTGEAR_MISSING = "%s konnte nicht wieder angelegt werden: Es ist nicht in Euren Taschen." -- an item link
L.MOUNTGEAR_BAGS_FULL = "Eure Taschen sind voll, daher bleibt %s angelegt." -- an item link

-- AutoGossip
L.AUTOGOSSIP_TITLE = "Automatischer Dialog"
L.AUTOGOSSIP_DESC = "Wählt die einzige Option eines NSCs für Euch, damit sich Bank, Händler, Lehrer "
    .. "oder Flugkarte sofort öffnen."
L.AUTOGOSSIP_SECTION_NPCS = "Wählen für"
L.AUTOGOSSIP_BANKER = "Bankiers"
L.AUTOGOSSIP_BANKER_DESC = "Öffnet die Bank."
L.AUTOGOSSIP_VENDOR = "Händler und Reparaturen"
L.AUTOGOSSIP_VENDOR_DESC = "Öffnet den Laden."
L.AUTOGOSSIP_TRAINER = "Lehrer"
L.AUTOGOSSIP_TRAINER_DESC = "Öffnet die Liste des Lehrers."
L.AUTOGOSSIP_TAXI = "Flugmeister"
L.AUTOGOSSIP_TAXI_DESC = "Öffnet die Flugkarte."
L.AUTOGOSSIP_STABLE = "Stallmeister"
L.AUTOGOSSIP_STABLE_DESC = "Öffnet den Stall."
L.AUTOGOSSIP_OTHER = "Andere NSCs"
L.AUTOGOSSIP_OTHER_DESC = "Wählt die einzige Option jedes anderen NSCs, auch wenn Ihr seinen Text "
    .. "vielleicht lesen wollt. Eine Option, die Gold kostet, fragt Euch trotzdem zuerst, und ein "
    .. "Gasthaus wird nie zu Eurem Zuhause gemacht."
L.AUTOGOSSIP_KEY_DESC = "Haltet diese Taste, während Ihr mit einem NSC sprecht, um seine Optionen "
    .. "selbst zu wählen."

-- Invites (its parts are AutoDecline, below, AutoAcceptInvites, and WhisperInvite)
L.INVITES_TITLE = "Einladungen"
L.INVITES_DESC = "Beantwortet Gruppeneinladungen für Euch, lädt Spieler ein, die Euch darum anflüstern, "
    .. "und lehnt Duelle und Gildeneinladungen ab."

-- AutoDecline
L.AUTODECLINE_TITLE = "Automatisch ablehnen"
L.AUTODECLINE_DESC = "Lehnt Duellanfragen und auf Wunsch Gildeneinladungen und Gildensatzungen gleich "
    .. "bei Eingang ab, damit Euch das Fenster nie im Weg ist."
L.AUTODECLINE_DUELS = "Duelle"
L.AUTODECLINE_DUELS_DESC = "Lehnt Duellanfragen ab."
L.AUTODECLINE_GUILD_INVITES = "Gildeneinladungen"
L.AUTODECLINE_GUILD_INVITES_DESC = "Lehnt auch Gildeneinladungen ab, selbst von Freunden."
L.AUTODECLINE_GUILD_CHARTERS = "Gildensatzungen"
L.AUTODECLINE_GUILD_CHARTERS_DESC = "Lehnt auch Bitten ab, eine Gildensatzung zu unterschreiben, "
    .. "selbst von Freunden. Eure eigene Satzung öffnet sich weiterhin."
L.AUTODECLINE_ALLOW_FRIENDS = "Außer Freunden und Gildenmitgliedern"
L.AUTODECLINE_ALLOW_FRIENDS_DESC = "Lässt Duelle von Euren Freunden, Battle.net-Freunden und "
    .. "Gildenmitgliedern durch."
L.AUTODECLINE_CHAT_DESC = "Meldet im Chat, von wem die abgelehnte Duellanfrage, Einladung oder Bitte "
    .. "um eine Unterschrift unter die Gildensatzung kam."
L.AUTODECLINE_DECLINED = "Duell abgelehnt von: %s" -- player name
L.AUTODECLINE_DECLINED_INVITE = "Gruppeneinladung abgelehnt von: %s" -- player name
L.AUTODECLINE_DECLINED_GUILD_INVITE = "Gildeneinladung abgelehnt von: %s" -- player name
L.AUTODECLINE_DECLINED_CHARTER = "Gildensatzung abgelehnt von: %s" -- player name
L.AUTODECLINE_SOMEONE = "Unbekannt"

-- AutoAcceptInvites (Party Invites)
L.PARTYINVITES_TITLE = "Gruppeneinladungen"
L.PARTYINVITES_DESC = "Nimmt Gruppeneinladungen von Freunden und Gildenmitgliedern an und lehnt auf "
    .. "Wunsch die aller anderen ab."
L.PARTYINVITES_DECLINE = "Andere Einladungen ablehnen"
L.PARTYINVITES_DECLINE_DESC = "Lehnt die Gruppeneinladungen, die oben nicht angenommen werden, gleich "
    .. "bei Eingang ab, damit Euch das Fenster nie im Weg ist."
L.PARTYINVITES_SPARE_DESC = "Überlässt Euch Einladungen von Euren Freunden, Battle.net-Freunden und "
    .. "Gildenmitgliedern, wenn sie oben nicht angenommen werden."
L.PARTYINVITES_CHAT_DESC = "Meldet im Chat, wessen Einladung angenommen oder abgelehnt oder wegen "
    .. "einer Warteschlange Euch überlassen wurde."
L.AUTOACCEPT_TITLE = "Einladungen automatisch annehmen"
L.AUTOACCEPT_FRIENDS = "Freunde"
L.AUTOACCEPT_FRIENDS_DESC = "Nimmt Einladungen von Eurer Freundesliste und Euren Battle.net-Freunden an."
L.AUTOACCEPT_GUILD = "Gildenmitglieder"
L.AUTOACCEPT_GUILD_DESC = "Nimmt Einladungen von Mitgliedern Eurer Gilde an."
L.AUTOACCEPT_NOTICE_DESC = "Eine Einladung, die im Kampf kommt, wird angenommen, wenn der Kampf "
    .. "endet. Eine, die Euch aus einer Warteschlange nehmen würde, etwa für einen Dungeon oder ein "
    .. "Schlachtfeld, oder die nach Eurer Rolle fragt, bleibt Euch überlassen."
L.AUTOACCEPT_JOINED = "Gruppeneinladung angenommen von: %s" -- player name
L.AUTOACCEPT_QUEUED = "Gruppeneinladung Euch überlassen, da sie Euch aus einer Warteschlange "
    .. "nehmen würde: %s" -- player name
L.AUTOACCEPT_SOMEONE = "Unbekannt"

-- WhisperInvite
L.WHISPERINVITE_TITLE = "Einladung per Flüstern"
L.WHISPERINVITE_DESC = "Lädt Spieler in Eure Gruppe ein, wenn sie Euch „inv“, „invite“ oder ein "
    .. "eigenes Stichwort zuflüstern."
L.WHISPERINVITE_FROM = "Einladen"
L.WHISPERINVITE_FROM_DESC = "Wessen Flüstern eine Einladung bekommt. Freunde sind Eure "
    .. "Freundesliste und Eure Battle.net-Freunde."
L.WHISPERINVITE_FROM_KNOWN = "Freunde und Gildenmitglieder"
L.WHISPERINVITE_FROM_FRIENDS = "Nur Freunde"
L.WHISPERINVITE_FROM_ANYONE = "Jeden"
L.WHISPERINVITE_CONVERT = "Bei voller Gruppe in Schlachtzug umwandeln"
L.WHISPERINVITE_CONVERT_DESC = "Wandelt eine volle Gruppe in einen Schlachtzug um, damit der Spieler "
    .. "beitreten kann. Die meisten Quests zählen im Schlachtzug keine Tötungen und keine Beute."
L.WHISPERINVITE_KEYWORD = "Eigenes Stichwort"
L.WHISPERINVITE_KEYWORD_BUTTON = "Stichwort festlegen"
L.WHISPERINVITE_KEYWORD_DESC = "Ein Wort, das neben „inv“ und „invite“ ebenfalls eine Einladung "
    .. "bekommt, etwa „123“. Groß- und Kleinschreibung spielt keine Rolle. Leer lassen für keines."
L.WHISPERINVITE_KEYWORD_PROMPT = "Ein Stichwort, das neben inv und invite eine Einladung bekommt. "
    .. "Leer lassen für keines."
L.WHISPERINVITE_KEYWORD_SET = "Einladung per Flüstern: Wer „%s“ flüstert, wird ebenfalls eingeladen." -- the keyword
L.WHISPERINVITE_KEYWORD_CLEARED = "Einladung per Flüstern: Jetzt laden nur „inv“ und „invite“ ein."
L.WHISPERINVITE_CHAT_DESC = "Meldet im Chat, wen Ihr eingeladen habt und wer gefragt hat, während "
    .. "Eure Gruppe voll war."
L.WHISPERINVITE_INVITED = "Eingeladen, nach Bitte im Flüstern: %s" -- player name
L.WHISPERINVITE_CONVERTED = "Gruppe in Schlachtzug umgewandelt und eingeladen: %s" -- player name
L.WHISPERINVITE_FULL = "Bitte um Einladung im Flüstern, aber Eure Gruppe ist voll: %s" -- player name

-- AutoConfirm
L.AUTOCONFIRM_TITLE = "Automatisch bestätigen"
L.AUTOCONFIRM_DESC = "Antwortet mit Ja auf das Fenster, das nachfragt, bevor eine Verzauberung die "
    .. "vorhandene eines Gegenstands ersetzt, damit das Leveln von Verzauberkunst einen Klick pro "
    .. "Verzauberung braucht. Kann auch das Anlegen eines Gegenstands bestätigen, der sich beim "
    .. "Tragen an Euch bindet."
L.AUTOCONFIRM_REPLACE ="Verzauberung ersetzen"
L.AUTOCONFIRM_REPLACE_DESC = "Bestätigt eine Verzauberung, die die vorhandene des Gegenstands ersetzt."
L.AUTOCONFIRM_BIND = "Gegenstand binden"
L.AUTOCONFIRM_BIND_DESC = "Bestätigt eine Verzauberung, die den Gegenstand an Euch bindet. Danach "
    .. "kann er weder gehandelt noch im Auktionshaus verkauft werden."
L.AUTOCONFIRM_TRADEBIND = "Binden beim Handel"
L.AUTOCONFIRM_TRADEBIND_DESC = "Schließt die Warnung, dass eine im Handelsfenster gewirkte "
    .. "Verzauberung den Gegenstand binden kann, damit der Handel weitergehen kann."
L.AUTOCONFIRM_EQUIPBIND = "Gegenstand anlegen, der bindet"
L.AUTOCONFIRM_EQUIPBIND_DESC = "Bestätigt die Warnung, dass das Anlegen eines Gegenstands ihn an "
    .. "Euch bindet, damit er sofort angelegt wird. Der Gegenstand bindet sich ohne Nachfrage an "
    .. "Euch: Danach kann er weder gehandelt noch im Auktionshaus verkauft werden."

-- AutoRelease
L.AUTORELEASE_TITLE = "Geist automatisch freilassen"
L.AUTORELEASE_DESC = "Lässt Euren Geist frei, wenn Ihr auf einem Schlachtfeld sterbt, außer Ihr könnt "
    .. "Euch selbst wiederbeleben oder jemand belebt Euch gerade wieder."
L.AUTORELEASE_DELAY = "Verzögerung"
L.AUTORELEASE_DELAY_DESC = "Wie lange nach dem Tod gewartet wird, bevor der Geist freigelassen wird."
L.AUTORELEASE_NOW = "Sofort"
L.AUTORELEASE_KEY_DESC = "Haltet diese Taste, während Ihr tot seid, um liegen zu bleiben."
L.AUTORELEASE_CHAT_DESC = "Meldet im Chat, wenn Euer Geist freigelassen wurde oder warum nicht."
L.AUTORELEASE_RELEASED = "Geist freigelassen."
L.AUTORELEASE_SELF_RES = "Nicht freigelassen: Ihr könnt Euch selbst wiederbeleben."
L.AUTORELEASE_RES_OFFER = "Nicht freigelassen: Jemand belebt Euch gerade wieder."

-- SkipCinematics
L.SKIPCINEMATICS_TITLE = "Videosequenzen überspringen"
L.SKIPCINEMATICS_DESC = "Überspringt die Videosequenzen und Filme des Spiels, alle oder nur die "
    .. "bereits gesehenen."
L.SKIPCINEMATICS_SKIP = "Überspringen"
L.SKIPCINEMATICS_SKIP_DESC = "Welche Videosequenzen und Filme übersprungen werden. Gesehene zählen über "
    .. "alle Eure Charaktere."
L.SKIPCINEMATICS_SKIP_SEEN = "Nur gesehene"
L.SKIPCINEMATICS_SKIP_ALL = "Alle"
L.SKIPCINEMATICS_KEY = "Taste zum Ansehen"
L.SKIPCINEMATICS_KEY_DESC = "Haltet diese Taste beim Start einer Videosequenz oder eines Films "
    .. "gedrückt, damit die Wiedergabe weiterläuft."
L.SKIPCINEMATICS_NOASK = "Ohne Nachfrage überspringen"
L.SKIPCINEMATICS_NOASK_DESC = "Wenn Ihr Escape (oder in einem Film die Leertaste) drückt, um das "
    .. "Laufende zu überspringen, wird es sofort übersprungen, ohne dass das Spiel nachfragt, ob Ihr "
    .. "sicher seid."
L.SKIPCINEMATICS_CHAT_DESC = "Meldet im Chat, wenn eine Videosequenz oder ein Film übersprungen wird."
L.SKIPCINEMATICS_SKIPPED_CINEMATIC = "Videosequenz übersprungen."
L.SKIPCINEMATICS_SKIPPED_MOVIE = "Film übersprungen."
L.SKIPCINEMATICS_RESET = "Gesehene Videosequenzen"
L.SKIPCINEMATICS_RESET_BUTTON = "Löschen"
L.SKIPCINEMATICS_RESET_DESC = "Vergisst, welche Videosequenzen und Filme Ihr gesehen habt, damit jede "
    .. "noch einmal läuft."
L.SKIPCINEMATICS_RESET_CONFIRM = "Vergessen, welche Videosequenzen und Filme Ihr gesehen habt?"
L.SKIPCINEMATICS_RESET_DONE = "Gesehene Videosequenzen gelöscht."


-- FishingKey (Fishing): Fishing Cast and Fishing Key, its parts
L.FISHING_TITLE = "Angeln"
L.FISHING_DESC = "Wirft mit einem doppelten Rechtsklick in die Welt aus oder mit einer Taste, die "
    .. "einen Angelmodus ein- und ausschaltet, und lässt den Schwimmer über die Musik hören."
L.FISHING_DOUBLECLICK = "Auswerfen per Doppelklick"
L.FISHING_MODEKEY = "Taste für den Angelmodus"

-- FishingCast
L.FISHINGCAST_TITLE = "Angeln per Doppelklick"
L.FISHINGCAST_DESC = "Doppelter Rechtsklick in die Welt mit angelegter Angelrute wirkt „Angeln“."
L.FISHINGCAST_SPEED = "Doppelklick-Intervall"
L.FISHINGCAST_SPEED_DESC = "Wie schnell der zweite Rechtsklick auf den ersten folgen muss."
L.FISHINGCAST_MS = "%d ms" -- milliseconds
L.FISHINGCAST_COMBAT = "Kampfwarnung"
L.FISHINGCAST_COMBAT_DESC = "Warnt einmal, wenn ein Kampf beginnt, während eine Angelrute angelegt ist."
L.FISHINGCAST_COMBAT_TEXT = "Ihr habt eine Angelrute angelegt."

-- FishingSound (Lib/FishingSound.lua): the sound options Fishing Cast and Fishing Key share
L.FISHINGSOUND_LOUDER = "Lauterer Schwimmer"
L.FISHINGSOUND_LOUDER_DESC = "Dreht beim Angeln die Soundeffekte lauter und die Musik leiser, damit "
    .. "das Platschen gut zu hören ist. Eure eigenen Lautstärken kehren zurück, wenn Ihr aufhört."
L.FISHINGSOUND_MUSIC = "Musiklautstärke beim Angeln"
L.FISHINGSOUND_MUSIC_DESC = "Wie laut die Musik spielt, während Ihr angelt. Ist Eure schon so leise, "
    .. "bleibt sie, wie sie ist."

-- FishingKey
L.FISHINGKEY_TITLE = "Angeltaste"
L.FISHINGKEY_DESC = "Schaltet einen Angelmodus mit einer Taste ein und aus, festgelegt in der "
    .. "„Tastaturbelegung“ unter Forever++. Er legt Eure Angelrute an, und „Taste zum Auswerfen und "
    .. "Plündern“ wirft aus und plündert."
L.FISHINGKEY_BINDING = "Angelmodus" -- in Blizzard's Key Bindings, and the button's tooltip
L.FISHINGKEY_NO_KEY = "Noch keine Taste belegt." -- a gray row atop the module, with a button
L.FISHINGKEY_NO_KEY_DESC = "Der Angelmodus wird mit einer Taste ein- und ausgeschaltet, die Ihr in "
    .. "der „Tastaturbelegung“ unter Forever++ wählt, oder mit der Schaltfläche, die „Schaltfläche "
    .. "auf dem Bildschirm“ auf Euren Bildschirm bringt."
L.FISHINGKEY_SAME_KEY = "Angelmodus liegt auf der Wurftaste." -- a gray row atop the module, with a button
L.FISHINGKEY_SAME_KEY_DESC = "Die Taste des Angelmodus in der „Tastaturbelegung“ ist die hier zum "
    .. "Auswerfen und Plündern gewählte Taste, daher lässt der Angelmodus sie in Ruhe: Sonst würde er "
    .. "die Taste übernehmen, die ihn ausschaltet. Wählt hier eine andere Taste oder belegt den "
    .. "Angelmodus mit einer anderen."
L.FISHINGKEY_COMBAT = "Wechselt Ausrüstung und Tasten nur außerhalb des Kampfes."
L.FISHINGKEY_COMBAT_DESC = "Das Spiel lässt Ausrüstung und Tasten nur außerhalb des Kampfes ändern. "
    .. "Beginnt im Angelmodus ein Kampf, tut die Wurftaste bis zu seinem Ende, womit Ihr sie belegt "
    .. "habt, und schaltet Ihr den Modus im Kampf ein oder aus, wechselt Eure Ausrüstung, sobald er "
    .. "vorbei ist."
L.FISHINGKEY_KEY = "Taste zum Auswerfen und Plündern"
L.FISHINGKEY_KEY_DESC = "Die Taste, die „Angeln“ wirkt und Euren Schwimmer plündert, solange der "
    .. "Angelmodus an ist. Nur dann wird sie geliehen: Endet der Modus, tut die Taste wieder, womit "
    .. "Ihr sie belegt habt."
L.FISHINGKEY_INTERACT = "Interaktionstaste einschalten"
L.FISHINGKEY_INTERACT_DESC = "Schaltet die Spieleinstellung „Interaktionstaste aktivieren“ ein, "
    .. "solange der Angelmodus an ist, damit die Taste Euren Schwimmer plündern kann. Danach kehrt "
    .. "Eure eigene Einstellung zurück."
L.FISHINGKEY_GEAR = "Angelausrüstung"
L.FISHINGKEY_GEAR_DESC = "Legt mit der Angelrute auch die Ausrüstung aus Euren Taschen an, die man "
    .. "für ihren Angelbonus trägt, etwa einen Angelhut. Nur Ausrüstung, die bereits an Euch "
    .. "gebunden ist."
L.FISHINGKEY_BUTTON = "Schaltfläche auf dem Bildschirm"
L.FISHINGKEY_BUTTON_DESC = "Zeigt eine Schaltfläche, die den Angelmodus ein- und ausschaltet. "
    .. "Verschiebt sie im Bearbeitungsmodus."
L.FISHINGKEY_GLOW_DESC = "Das Leuchten der Schaltfläche, solange der Angelmodus an ist."
L.FISHINGKEY_CHAT_DESC = "Nennt im Chat, wenn der Angelmodus an- oder ausgeht, wenn keine Angelrute "
    .. "zum Anlegen da ist oder wenn Eure eigene Ausrüstung nicht wieder angelegt werden konnte."
L.FISHINGKEY_TOOLTIP_KEY = "Auswerfen und plündern:" -- on the button's tooltip, before the key's name
L.FISHINGKEY_HINT_ON = "<Klicken, um den Angelmodus zu starten>"
L.FISHINGKEY_HINT_OFF = "<Klicken, um den Angelmodus zu beenden>"
L.FISHINGKEY_ON = "Angelmodus ist an: %s wirft aus und plündert." -- the key's name
L.FISHINGKEY_OFF = "Angelmodus ist aus."
L.FISHINGKEY_NO_POLE = "In Euren Taschen ist keine Angelrute."
L.FISHINGKEY_UNBOUND = "%s würde an Euch gebunden, also legt es beim ersten Mal selbst an." -- an item link
L.FISHINGKEY_BAGS_FULL = "Eure Taschen sind voll, daher bleibt %s angelegt." -- an item link
L.FISHINGKEY_MISSING = "%s konnte nicht wieder angelegt werden: Es ist nicht in Euren Taschen." -- an item link


-- AutoWeaponBuff
L.AUTOWEAPONBUFF_TITLE = "Automatische Waffenbuffs"
L.AUTOWEAPONBUFF_DESC = "Rechtsklickt einen Wetzstein, Gewichtsstein, ein Öl, Gift oder einen Köder "
    .. "in Euren Taschen oder benutzt ihn von einer Aktionsleiste, um ihn direkt auf Eure Waffe zu "
    .. "bringen: auf die Waffenhand oder auf die Schildhand, wenn er nur dort passt."
L.AUTOWEAPONBUFF_NOTICE_DESC = "Das Spiel lässt Addons im Kampf nicht ändern, was ein Klick in "
    .. "Taschen oder Aktionsleisten tut, daher wirken sie bis zum Kampfende wie bei Blizzard."
L.AUTOWEAPONBUFF_WARN = "Warnen, wenn keine Waffe passt"
L.AUTOWEAPONBUFF_WARN_DESC = "Kann keine angelegte Waffe den Gegenstand aufnehmen, etwa ein "
    .. "Gewichtsstein bei reinen Klingen, steht das rot oben im Bild, statt dass ein Zeiger erscheint."
L.AUTOWEAPONBUFF_WARN_TEXT = "%s lässt sich auf keine angelegte Waffe anwenden." -- item name
L.AUTOWEAPONBUFF_WARN_TEXT_ANY = "Das lässt sich auf keine angelegte Waffe anwenden."
L.AUTOWEAPONBUFF_LEARNED_LINE = "Waffenbuff gelernt: %s gehört auf: %s" -- item name, weapon type

-- ComprehendScrolls
L.COMPREHENDSCROLLS_TITLE = "Schriftrollen verstehen"
L.COMPREHENDSCROLLS_DESC = "Rechtsklickt eine Magierschriftrolle in Euren Taschen, um „Schriftrolle "
    .. "verstehen“ darauf zu wirken, ohne vorher das Zauberbuch zu öffnen."
L.COMPREHENDSCROLLS_NOTICE_DESC = "Das Spiel lässt Addons im Kampf nicht ändern, was ein Klick in "
    .. "Taschen tut, daher wirkt ein Rechtsklick bis zum Kampfende wie bei Blizzard."

-- AutoScreenshot
L.AUTOSCREENSHOT_TITLE = "Automatische Screenshots"
L.AUTOSCREENSHOT_DESC = "Macht einen Screenshot, wenn Ihr aufsteigt, einen Erfolg erringt oder einen "
    .. "Boss besiegt, und in anderen Momenten, die es wert sind."
L.AUTOSCREENSHOT_SECTION_EVENTS = "Screenshot machen bei"
L.AUTOSCREENSHOT_HIDE_UI = "Interface verbergen"
L.AUTOSCREENSHOT_HIDE_UI_DESC = "Verbirgt das Interface für den Screenshot, wie Alt+Z. Nicht im Kampf, "
    .. "wo das Spiel es nicht erlaubt."
L.AUTOSCREENSHOT_HIDE_OWN = "Auch eigene Screenshots"
L.AUTOSCREENSHOT_HIDE_OWN_DESC = "Verbirgt das Interface auch bei Screenshots, die Ihr mit der "
    .. "Screenshot-Taste (Druck) macht, selbst wenn alle Momente unten aus sind. Nicht im Kampf."
L.AUTOSCREENSHOT_NO_HDR = "HDR für die Aufnahme aus"
L.AUTOSCREENSHOT_NO_HDR_DESC = "Schaltet HDR für die Aufnahme aus, damit der Screenshot nicht blass "
    .. "wirkt. Nicht im Kampf."
L.AUTOSCREENSHOT_CHAT_DESC = "Nennt im Chat, warum ein Screenshot gemacht wurde."
L.AUTOSCREENSHOT_PLAYED_TIME = "Spielzeit beim Aufstieg"
L.AUTOSCREENSHOT_PLAYED_TIME_DESC = "Zeigt beim Aufsteigen Eure Spielzeit (/played) im Chat, damit sie "
    .. "auf dem Screenshot ist."
L.AUTOSCREENSHOT_TAKEN = "Screenshot gemacht: %s." -- the checkbox's name, such as Level Up
L.AUTOSCREENSHOT_LEVEL_UP = "Aufsteigen"
L.AUTOSCREENSHOT_LEVEL_UP_DESC = "Wenn Ihr eine neue Stufe erreicht."
L.AUTOSCREENSHOT_ACHIEVEMENT = "Erfolg"
L.AUTOSCREENSHOT_ACHIEVEMENT_DESC = "Wenn Ihr einen Erfolg erringt, den Ihr nicht schon auf einem "
    .. "anderen Charakter habt."
L.AUTOSCREENSHOT_LOOT = "Beute"
L.AUTOSCREENSHOT_LOOT_DESC = "Wenn Ihr einen Gegenstand erhaltet, der mindestens die unten gewählte "
    .. "Qualität hat."
L.AUTOSCREENSHOT_LOOT_QUALITY = "Beutequalität"
L.AUTOSCREENSHOT_LOOT_QUALITY_DESC = "Die niedrigste Gegenstandsqualität, die einen Screenshot auslöst."
L.AUTOSCREENSHOT_BOSS_KILL = "Bosssieg"
L.AUTOSCREENSHOT_BOSS_KILL_DESC = "Wenn Eure Gruppe einen Dungeon- oder Schlachtzugsboss besiegt."
L.AUTOSCREENSHOT_REPUTATION_DESC = "Wenn Ihr bei einer Fraktion „Freundlich“, „Wohlwollend“, "
    .. "„Respektvoll“ oder „Ehrfürchtig“ erreicht."
L.AUTOSCREENSHOT_PVP_RANK = "PvP-Rang"
L.AUTOSCREENSHOT_PVP_RANK_DESC = "Wenn Ihr einen neuen PvP-Rang erreicht."
L.AUTOSCREENSHOT_NEW_TITLE = "Neuer Titel"
L.AUTOSCREENSHOT_NEW_TITLE_DESC = "Wenn Ihr einen neuen Titel erringt."
L.AUTOSCREENSHOT_BATTLEGROUND = "Schlachtfeldende"
L.AUTOSCREENSHOT_BATTLEGROUND_DESC = "Beim Ende des Schlachtfelds, sobald die Punkteübersicht angezeigt wird."
L.AUTOSCREENSHOT_DEATH = "Tod"
L.AUTOSCREENSHOT_DEATH_DESC = "Wenn Ihr sterbt."

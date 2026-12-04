// aq33/AquilaStation#758 - szlify z 4.12: kalibracja starego FTL, ostra amunicja żandarmerii, obrazki dań, ewakuacja szpiega i ninji

/datum/test_chamber_kit/pr_758_szlify
	name = "Szlify: FTL, amunicja, kuchnia, ewakuacja"
	pr = "aq33/AquilaStation#758"
	description = "1) Kalibracja FTL: otwórz komputer FTL na mostku albo w maszynowni okrętu (nie w komorze: komputer potrzebuje okrętu). Pod rozkręcaniem są dwa kanały z oscyloskopem. Rozkręć napęd raz rozstrojony, raz zestrojony (zielona i żółta fala pokryte): zestrojony ładuje się wyraźnie szybciej, a szansa wypadku spada do 0%. Po skoku fale losują się od nowa. \
	2) Automat żandarmerii: z kartą ochrony kup „Magazynek VIS” (ostra amunicja) i włóż go do P99. \
	3) PDA kucharza: program „Książka kucharska”, każde danie ma obrazek, sosy i trunki nie. \
	4) Ewakuacja: z panelu antagonistów zrób kogoś szpiegiem (raca w plecaku) i ninją (boja Klanu Pająka). Boja admina z zestawu: w VV ustaw extractable_areas na bieżący obszar, odpal z ręki, po 5 s portal."
	items = list(
		/obj/machinery/vending/security = 1,
		/obj/item/gun/ballistic/automatic/pistol/glock/security = 1,
		/obj/item/modular_computer/tablet/pda/cook = 1,
		/obj/item/aquila_exfiltration_flare/ninja = 1,
		/obj/item/aquila_exfiltration_flare/admin = 1,
	)

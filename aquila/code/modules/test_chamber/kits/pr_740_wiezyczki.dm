// aq33/AquilaStation#740 - Żandarmeria, część 2: wieżyczki wartownicze, program „Sterowanie wieżyczkami” i ochroniarz z kriokapsuły

/datum/test_chamber_kit/pr_740_wiezyczki
	name = "PR 740: wieżyczki wartownicze i ochroniarz z kriokapsuły"
	pr = "aq33/AquilaStation#740"
	description = "Gotowa wieżyczka wartownicza z WT-550 i podajnikiem, rama wieżyczki z częściami, tablet Żandarma, kriokapsuła najemnika i karta kapitana. \
	1) Budowa: rama na podłodze, klucz, 2 arkusze żelaza, klucz, WT-550 (broń palna, wcześniej tylko energetyczna), podajnik amunicji, czujnik zbliżeniowy, śrubokręt, 2 arkusze, spawarka. Stań tyłem do miejsca, które ma pilnować: wieżyczka celuje tam, gdzie patrzysz. Na podstawie widać granice łuku 180°. \
	2) Łuk i obrót: kukła (albo ty bez karty, przy ustawieniu „Wszyscy bez dostępu”) za wieżyczką nie jest celem; przed wieżyczką lufa obraca się przez chwilę (widać promień celowania), dopiero potem strzał. Wieżyczki z map strzelają dookoła jak dotąd. \
	3) Amunicja: każdy strzał zużywa nabój z magazynu i wyrzuca łuskę; magazyn dopełnia podajnik. Kliknij wieżyczkę nabojami, pudełkiem albo magazynem 4.6x30mm, żeby dosypać do podajnika; oględziny pokazują stan magazynu i podajnika. Bez nabojów słychać suchy trzask. \
	4) Tablet Żandarma: program „Sterowanie wieżyczkami” (jest od razu na dysku R.O.B.U.S.T. i w interfejsie SI). Wieżyczki pogrupowane po obszarach: włącz/wyłącz, ogłuszanie/zabijanie, kogo atakować, dziennik strzałów. Bez karty Żandarmerii program się nie uruchamia. \
	5) Kriokapsuła: kliknij ją, duchy dostają ankietę (30 s). Duch budzi się jako Żandarm z wyposażeniem, kartą, kontem w banku i wpisem w manifeście; kapsuła robi się pusta i drugi klik nic nie daje. Bez chętnych kapsuła czeka na kolejną próbę. \
	6) Handel: u White Rapids (handlarz broni NT) jest Kriokapsuła z ochroniarzem, 1 sztuka za 4000 kr; po zakupie przylatuje kapsułą do magazynu. \
	7) Zbrojownia: na każdej mapie rotacji w zbrojowni stoi odkręcona, wyłączona wieżyczka (jak ta druga w zestawie). Przeciągnij ją, przykręć kluczem tyłem do pilnowanego miejsca, kartą z dostępem do zbrojowni odblokuj sterowanie i włącz. \
	8) Przełącz język gry na angielski: program, opisy i komunikaty mają być po angielsku."
	items = list(
		/obj/machinery/porta_turret/aq_sentry/loaded = 1,
		/obj/machinery/porta_turret/aq_sentry/loaded/armory = 1,
		/obj/machinery/porta_turret_construct = 1,
		/obj/item/stack/sheet/iron/ten = 1,
		/obj/item/gun/ballistic/automatic/wt550 = 1,
		/obj/item/aq_turret_ammo_feeder = 1,
		/obj/item/ammo_box/magazine/wt550m9 = 2,
		/obj/item/assembly/prox_sensor = 1,
		/obj/item/wrench = 1,
		/obj/item/screwdriver = 1,
		/obj/item/weldingtool/largetank = 1,
		/obj/item/modular_computer/tablet/pda/security = 1,
		/obj/item/card/id/captains_spare = 1,
		/obj/structure/aq_hired_cryopod = 1,
	)

// aq33/AquilaStation#740 - Żandarmeria, część 2: wieżyczka ST-580, program „Sterowanie wieżyczkami” i ochroniarz z kriokapsuły

/datum/test_chamber_kit/pr_740_wiezyczki
	name = "PR 740: wieżyczka ST-580 i ochroniarz z kriokapsuły"
	pr = "aq33/AquilaStation#740"
	description = "Skrzynia z wieżyczką ST-580, zapasowa skrzynka amunicji, tablet Żandarma, kriokapsuła najemnika i karta kapitana. \
1) Rozstawianie: wyjmij złożoną wieżyczkę ze skrzyni i użyj jej w ręce (albo kliknij nią podłogę obok). Po sekundzie stoi na polu przed tobą i pilnuje sektora w stronę, w którą patrzysz. \
2) Sektor i tryb dookólny: kukła (albo ty bez karty, przy ustawieniu „Personel spoza ochrony i dowództwa”) za wieżyczką nie jest celem, przed nią dostaje serie po 3 pociski. W panelu (kartą odblokuj sterowanie) przełącz tryb ostrzału na „Dookoła”: wieżyczka obraca się do celu, ale strzela tylko na 5 pól. Przełącznika ogłuszania nie ma, ST-580 strzela tylko ostrą amunicją. \
3) IFF: z kartą Żandarmerii możesz stać przed wieżyczką i między nią a celem, pociski przelatują przez ciebie. \
4) Amunicja: oględziny pokazują bęben (300 nabojów). Pusty bęben zmienia sprite i daje alarm na kanale Żandarmerii. Przeładujesz skrzynką amunicji (klikając wieżyczkę albo złożoną wieżyczkę). Skrzynkę drukuje protolathe ochrony. \
5) Przewracanie i alarmy: mocne trafienie (40+ obrażeń naraz, np. z shotguna) przewraca wieżyczkę, a Żandarmeria słyszy to na radiu; kliknij ją, żeby po 2 s ją postawić. Ostrzał wieżyczki, otwarcie ognia i zniszczenie też idą na kanał Żandarmerii. \
6) Składanie: przeciągnij wieżyczkę na siebie (z kartą Żandarmerii), po sekundzie masz ją w ręce razem z resztą amunicji. Bez dostępu odmowa. \
7) Tablet Żandarma: program „Sterowanie wieżyczkami” (jest od razu na dysku R.O.B.U.S.T. i w interfejsie SI). Wieżyczki pogrupowane po obszarach: włącz/wyłącz, tryb ostrzału ST-580, bęben, kogo atakować, dziennik strzałów. Bez karty Żandarmerii program się nie uruchamia. \
8) Kriokapsuła: kliknij ją, duchy dostają ankietę (30 s). Duch budzi się jako Żandarm z wyposażeniem, kartą, kontem w banku i wpisem w manifeście; kapsuła robi się pusta i drugi klik nic nie daje. Bez chętnych kapsuła czeka na kolejną próbę. \
9) Handel i zbrojownia: u White Rapids (handlarz broni NT) jest Kriokapsuła z ochroniarzem, 1 sztuka za 4000 kr. W zbrojowni każdej mapy rotacji leży skrzynia ST-580, a w cargo (dział Zbrojownia) można ją zamówić. \
10) Przełącz język gry na angielski: program, opisy i komunikaty mają być po angielsku."
	items = list(
		/obj/item/storage/aq_st580_case = 1,
		/obj/item/aq_st580_ammo = 1,
		/obj/item/gun/ballistic/shotgun/lethal = 1,
		/obj/item/modular_computer/tablet/pda/security = 1,
		/obj/item/card/id/captains_spare = 1,
		/obj/structure/aq_hired_cryopod = 1,
	)

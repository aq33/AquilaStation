// aq33/AquilaStation#0000 - Żandarmeria cz. 2, grupa „obroże”: maszyna przyjęcia zatrzymanego (A01), obroże więzienne (A25, C05)

/datum/test_chamber_kit/pr_0000_obroze
	name = "PR 0000: przyjęcie zatrzymanego i obroże więzienne"
	pr = "aq33/AquilaStation#0000"
	description = "1) Maszyna przyjęcia: wydrukuj kartę na terminalu GenPop (albo weź kartę więźnia z zestawu), włóż ją do maszyny, wepchnij obiekt testowy z plecakiem i zamknij maszynę. Obiekt ma stanąć w stroju więziennym, z kartą, opaskami i ogłuszeniem na 7 s, plecak ma trafić do stacji odbioru rzeczy, a w konsoli rekordów ochrony status ma być „w areszcie” (osobie bez rekordu maszyna zakłada nowy). Bez karty maszyna przerywa przyjęcie. \
	2) Obroża antymagiczna: załóż ją czarodziejowi, kultyście, wampirowi albo istocie ciemności (panel admina: Traitor Panel). Zaklęcia, runy i talizmany kultu oraz moce wampira mają się nie rzucać. Obroża zatrzaskuje się po założeniu. \
	3) Konsola zarządzania więźniami (zaloguj się kartą Naczelnika): sekcja Obroże pokazuje obroże z nosicielem i położeniem. Odblokuj: obrożę da się zdjąć. Przecięcie: przecinak w głowę noszącego (bez trybu walki), 30 s. \
	4) Obroża wstrząsowa: Poraź z konsoli albo pilota: przewrócenie na 5 s i spowolnienie, przycisk nieaktywny przez 10 s. \
	5) Obroża wybuchowa: tylko zatrzaśnięta i z dostępem do zbrojowni. Detonuj → potwierdzenie → 3 s pisku → obrażenia głowy, bez dziury w podłodze; admini dostają komunikat. Pilot: uderz obrożę pilotem, żeby ją sparować, potem użyj pilota w ręce. \
	6) Szafka z nabojami w zbrojowni (albo szafka z pancerzami na Von Neumannie) ma obrożę wybuchową i pilot, szafka Naczelnika 2 wstrząsowe i pilot, SecTech 3 antymagiczne, cargo paczkę Obroże więzienne, a protolathe ochrony płytkę maszyny przyjęcia. \
	7) Przełącz język gry na angielski: okna konsoli i pilota mają być po angielsku."
	items = list(
		/obj/machinery/gulag_teleporter/intake = 1,
		/obj/machinery/gulag_item_reclaimer = 1,
		/obj/machinery/genpop_interface = 1,
		/obj/machinery/computer/prisoner/management = 1,
		/obj/item/clothing/neck/aq_prisoner_collar/antimagic = 1,
		/obj/item/clothing/neck/aq_prisoner_collar/shock = 1,
		/obj/item/clothing/neck/aq_prisoner_collar/explosive = 1,
		/obj/item/aq_collar_remote = 1,
		/obj/item/wirecutters = 1,
		/obj/item/storage/backpack = 1,
		/obj/item/card/id/job/warden = 1,
	)

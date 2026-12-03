// Nauka B: wykopaliska (dziwne skały, narzędzia, maszyny, głazy, skamieliny, rekonstruktor)

/datum/test_chamber_kit/pr_nauka_b
	name = "Nauka B: wykopaliska"
	pr = "aq33/AquilaStation#0"
	description = "1) Ściany na skraju areny mają stanowiska (dziwne żyłki): rozkuj je kilofem, wypadną dziwne skały, a z jednej głaz. \
	2) Skała: skaner głębokości podaje przedział, taśma pokazuje, ile skuto; młotek (użyj w ręce, żeby ustawić cm) skuwa, pędzel odsłania na dokładnej głębokości. Za głęboko: skała się kruszy. \
	3) Głaz: licznik anomalii wskazuje kierunek; próbnik pobiera próbkę, spektrometr (pusta ręka) drukuje znalezisko i głębokość; przykręć generator pola zawieszenia obok głazu i włącz go przed odsłonięciem. \
	4) Maszyny: kopacz skuwa skały sam, badacz daje punkty badań i odkryć, odzyskiwacz naprawia uszkodzone znaleziska. \
	5) Czaszkę użyj w ręce i dokładaj kości (szkielet, tabliczka długopisem); skamieliny włóż do rekonstruktora: 4 fragmenty genomu dają wymarłe zwierzę, roślina daje nasiona. \
	6) Różdżki i laski to artefakty z ustalonymi cechami: etykieciarka ma je rozpoznać. \
	7) Sprawdź oba tryby sterowania: skuwanie i maszyny to zwykły lewy klik (w combat mode i na intencjach)."
	items = list(
		/obj/item/pickaxe = 1,
		/obj/item/storage/belt/excavation/full = 1,
		/obj/item/storage/bag/excavation = 1,
		/obj/item/excavation_locator = 1,
		/obj/item/excavation_sampler = 1,
		/obj/item/excavation_rock = 4,
		/obj/item/excavation_broken/weapon = 1,
		/obj/item/excavation_broken/tech = 1,
		/obj/item/excavation_fossil/skull/horned = 2,
		/obj/item/excavation_fossil/bone = 5,
		/obj/item/excavation_fossil/plant = 1,
		/obj/item/excavation_wand/teleport = 1,
		/obj/item/clothing/mask/gas/excavation_breather = 1,
		/obj/item/pen = 1,
		/obj/machinery/excavation/digger = 1,
		/obj/machinery/excavation/researcher = 1,
		/obj/machinery/excavation/recoverer = 1,
		/obj/machinery/excavation_spectrometer = 1,
		/obj/machinery/suspension_generator = 1,
		/obj/machinery/excavation_reconstructor = 1,
	)

/datum/test_chamber_kit/pr_nauka_b/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	// Ściany ze stanowiskami na skraju areny: dwie z dziwnymi skałami i jedna z głazem
	for(var/i in 0 to 2)
		var/turf/edge = turfs[length(turfs) - i]
		if(!edge)
			continue
		var/turf/closed/mineral/wall = edge.ChangeTurf(/turf/closed/mineral)
		if(i == 2)
			wall.mark_excavation_site(0, /obj/structure/excavation_artifact/replicator)
		else
			wall.mark_excavation_site(2)

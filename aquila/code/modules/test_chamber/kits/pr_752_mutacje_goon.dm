// Mutacje z Goonstation, CEV-Eris i vgstation: moce, wady i przepisy

/datum/test_chamber_kit/pr_752
	name = "PR 752: mutacje z Goona"
	pr = "aq33/AquilaStation#752"
	description = "Skrzynia z iniektorami nowych mutacji (druga: anty-iniektory). 1) Masowe wymioty: wstrzyknij coś strzykawką i celuj w ścianę 3 kratki dalej, krew ma się opróżnić. 2) Duchowa wędrówka: wyjdź z ciała, przejdź przez ścianę, wróć przyciskiem; ciało leży bezwładne, duch nie mówi i odchodzi najwyżej 15 kratek. 3) Fotokineza i erebokineza: światło i ciemność w celu; przepis Świecenie + Telekineza (iniektory w zestawie). 4) Rozpłynięcie: bez chromosomu synchronizatora wypada ekwipunek, z nim tylko czasem jedna rzecz. 5) Dotyk Midasa: pozłoć kredkę; mebel dopiero z chromosomem mocy. 6) Przenikanie: stań przodem do ściany wewnętrznej (15 s), na zewnętrzną w próżnię ma odmówić. 7) Odwrócony słuch: dźwięki od tyłu; Leniwe i Pośpieszne ucho. 8) Pseudonekroza: skaner zdrowia pokazuje trupa. 9) Pole EM: latarka i radio obok gasną; Nadwrażliwość: granat EMP rani. 10) Pole mutagenne: co kilka minut nowa mutacja. 11) Mgła umysłu: examine pusty, imię Unknown. 12) Noir: postać szara; z chromosomem mocy szary też widok. 13) Metabolizm plazmy: kliknij się arkuszem plazmy, oczy świecą, ogniwo w ręce się ładuje."
	items = list(
		/obj/machinery/dna_scannernew = 1,
		/obj/machinery/computer/scan_consolenew = 1,
		/obj/item/chromosome/power = 2,
		/obj/item/chromosome/synchronizer = 2,
		/obj/item/dnainjector/glow = 1,
		/obj/item/dnainjector/antiglow = 1,
		/obj/item/dnainjector/telemut = 1,
		/obj/item/stack/sheet/mineral/plasma/five = 1,
		/obj/item/stock_parts/cell = 1,
		/obj/item/flashlight = 1,
		/obj/item/radio = 1,
		/obj/item/grenade/empgrenade = 1,
		/obj/item/toy/crayon/red = 1,
		/obj/item/healthanalyzer = 1,
	)

/datum/test_chamber_kit/pr_752/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/obj/structure/closet/crate/plus = new(center)
	plus.name = "iniektory nowych mutacji"
	var/obj/structure/closet/crate/minus = new(center)
	minus.name = "anty-iniektory nowych mutacji"
	for(var/injector_type in subtypesof(/obj/item/dnainjector))
		var/type_text = "[injector_type]"
		if(findtext(type_text, "/obj/item/dnainjector/anti_aq_") == 1)
			new injector_type(minus)
		else if(findtext(type_text, "/obj/item/dnainjector/aq_") == 1)
			new injector_type(plus)
	var/obj/item/reagent_containers/syringe/water = new(center)
	water.name = "strzykawka (woda)"
	water.reagents.add_reagent(/datum/reagent/water, 15)

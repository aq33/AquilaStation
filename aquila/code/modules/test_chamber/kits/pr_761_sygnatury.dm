// aq33/AquilaStation#761 - analiza sygnatury kontaktów (aquila/code/modules/overmap/signature_analysis.dm) i nowe sprite'y
// Hellfire, Nightmare, Aspala i Stalker (aquila/code/modules/overmap/ship_sprites.dm)

/// Nieuzbrojona fregata Syndykatu udająca cywila (fałszywy IFF), do ćwiczenia analizy sygnatury
/obj/structure/overmap/syndicate/ai/gunboat/signature_test
	name = "testowa fregata Syndykatu"
	desc = "Fregata bez uzbrojenia do testów analizy sygnatury. Wykrywa i goni, ale nie strzela."
	missiles = 0
	shots_left = 0
	torpedoes = 0

/obj/structure/overmap/syndicate/ai/gunboat/signature_test/apply_weapons()
	return

/datum/test_chamber_kit/pr_761
	name = "Analiza sygnatury i nowe sprite'y okrętów"
	pr = "aq33/AquilaStation#761"
	description = "Zestaw stawia stanowisko rozpoznania (widzi okręt główny) i przywołuje około 60 pól od okrętu dwa kontakty: prawdziwy niezależny transportowiec i nieuzbrojoną fregatę Syndykatu z fałszywym cywilnym IFF. Z daleka obie wyglądają jak cywile. \
	1) Otwórz stanowisko rozpoznania i kliknij kontakt: karta ma sekcję „Analiza sygnatury” ze słupkami ośmiu pasm i jakością odczytu. Bez obserwacji jakość jest niska, a przycisk klasyfikacji nieaktywny. \
	2) Trzymaj teleskop na kontakcie (tryb Cel): jakość rośnie dwa razy szybciej niż bez niego. Impuls radaru, który sięga kontaktu, daje od razu 100%. \
	3) Kliknij wzorce z katalogu: kreski wzorca nakładają się na słupki. Transportowiec pasuje do wzorca cywilnego, fregata ma wyraźnie wyższe uzbrojenie, reaktor i ruch. \
	4) Sklasyfikuj transportowiec jako cywila: na radarze dostaje niebieski sześciokąt, a nazwa „Kontakt N: ... (sygn.)” pojawia się też na DRADIS. \
	5) Sklasyfikuj fregatę jako cywila: nic się nie demaskuje. Spróbuj od razu zmienić klasę: odmowa (20 s przerwy). Po przerwie sklasyfikuj ją jako fregatę Mako: fałszywy IFF pada (komunikat jak przy podejściu). \
	6) Zdejmij klasyfikację: kontakt wraca do żółtego kwadratu. \
	7) Sprite'y: przywołaj przez Spawn /obj/structure/overmap/syndicate/ai/conflagration, .../conflagration/elite, .../submarine i .../submarine/elite na overmapie i obejrzyj je (uwaga, są uzbrojone). \
	Uwaga: stanowisko z zestawu przejmuje rolę stanowiska z mapy do końca rundy albo do rozebrania."
	items = list(
		/obj/machinery/computer/ship/dradis/sensors = 1,
	)

/datum/test_chamber_kit/pr_761/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/obj/structure/overmap/main = SSstar_system.find_main_overmap()
	if(!main?.current_system || !main.z)
		to_chat(user, "<span class='warning'>Okręt główny nie jest w systemie gwiezdnym, nie przywołano kontaktów.</span>")
		return
	var/list/types = list(
		/obj/structure/overmap/nanotrasen/mining_cruiser/aquila_hex_freighter/civilian/independent = 60,
		/obj/structure/overmap/syndicate/ai/gunboat/signature_test = -60,
	)
	for(var/path in types)
		var/offset = types[path]
		var/turf/spot = locate(clamp(main.x + offset, 10, world.maxx - 10), clamp(main.y + offset / 2, 10, world.maxy - 10), main.z)
		var/obj/structure/overmap/ship = new path(spot)
		main.current_system.add_ship(ship, spot)
		if(istype(ship, /obj/structure/overmap/syndicate/ai/gunboat/signature_test))
			ship.fake_iff_name = pick(GLOB.civilian_fake_iff_names)
		message_admins("[key_name_admin(user)] przywołał kontakt do testu analizy sygnatury: [ADMIN_VERBOSEJMP(ship)].")

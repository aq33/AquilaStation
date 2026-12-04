/// AQUILA - analiza sygnatury (aquila/code/modules/overmap/signature_analysis.dm): wróg z fałszywym cywilnym IFF ma inne
/// widmo niż prawdziwy transportowiec; słaby odczyt nie pozwala klasyfikować; błędna klasa nie demaskuje, a poprawna
/// demaskuje fałszywy IFF; klasyfikacja cywilna daje kontaktowi nazwę klasy z dopiskiem i kolor cywila.
/datum/unit_test/aquila_signature_analysis
	var/old_fake_chance

/datum/unit_test/aquila_signature_analysis/Run()
	old_fake_chance = GLOB.civilian_fake_iff_chance
	var/fail = check_classification()
	if(fail)
		return Fail(fail)

/datum/unit_test/aquila_signature_analysis/Destroy()
	if(!isnull(old_fake_chance))
		GLOB.civilian_fake_iff_chance = old_fake_chance
	return ..()

/datum/unit_test/aquila_signature_analysis/proc/check_classification()
	var/civ_class = /obj/structure/overmap/nanotrasen/mining_cruiser/aquila_hex_freighter/civilian/independent
	var/obj/structure/overmap/civ = allocate(civ_class, run_loc_floor_bottom_left)
	GLOB.civilian_fake_iff_chance = 100
	var/obj/structure/overmap/syndicate/ai/gunboat/morale_test/raider = allocate(/obj/structure/overmap/syndicate/ai/gunboat/morale_test, run_loc_floor_bottom_left)
	GLOB.civilian_fake_iff_chance = 0
	var/obj/structure/overmap/syndicate/ai/gunboat/morale_test/player = allocate(/obj/structure/overmap/syndicate/ai/gunboat/morale_test, run_loc_floor_bottom_left)
	player.faction = "nanotrasen"
	player.ai_controlled = FALSE
	if(!raider.fake_iff_name)
		return "Wrogi okręt nie dostał fałszywego IFF przy szansie 100%"
	if(raider.signature_class() != /obj/structure/overmap/syndicate/ai/gunboat)
		return "Kanonierka ma klasę sygnatury [raider.signature_class()] zamiast /obj/structure/overmap/syndicate/ai/gunboat"

	// Bez obserwacji i impulsu radaru odczyt jest za słaby
	if(player.signature_quality(raider) >= 0.35)
		return "Kontakt bez obserwacji ma jakość odczytu [player.signature_quality(raider)]"
	player.classify_contact(raider, civ_class)
	if(player.get_signature_classification(raider))
		return "Udało się sklasyfikować kontakt przy zbyt słabym odczycie"

	// Pełna obserwacja: czysty odczyt pokazuje różnicę w uzbrojeniu
	LAZYSET(player.signature_observation, raider, 40 SECONDS)
	LAZYSET(player.signature_observation, civ, 40 SECONDS)
	var/list/raider_bands = player.signature_reading(raider)["bands"]
	var/list/civ_bands = player.signature_reading(civ)["bands"]
	if(length(raider_bands) != length(GLOB.signature_band_names))
		return "Odczyt sygnatury ma [length(raider_bands)] pasm zamiast [length(GLOB.signature_band_names)]"
	if(raider_bands[4] - civ_bands[4] < 0.3)
		return "Pasmo uzbrojenia wroga z fałszywym IFF ([raider_bands[4]]) nie odróżnia się od cywila ([civ_bands[4]])"
	// Szum jest stały dla kontaktu: przy słabym odczycie dwa kolejne odczyty są takie same (nie da się ich uśrednić)
	LAZYSET(player.signature_observation, civ, 20 SECONDS)
	var/list/first = player.signature_reading(civ)["bands"]
	var/list/second = player.signature_reading(civ)["bands"]
	for(var/i in 1 to length(first))
		if(first[i] != second[i])
			return "Odczyt przy tej samej jakości zmienia się między aktualizacjami (pasmo [i]: [first[i]] i [second[i]])"
	LAZYSET(player.signature_observation, civ, 40 SECONDS)
	// Kanonierka ma własną klasę, a piracki statek abordażowy wygląda jak ścigacz rakietowy o tej samej nazwie
	if(signature_class_of_type(/obj/structure/overmap/syndicate/ai/gunboat) != /obj/structure/overmap/syndicate/ai/gunboat)
		return "Fregata przeciwlotnicza nie ma własnej klasy sygnatury"
	if(signature_class_of_type(/obj/structure/overmap/spacepirate/ai/boarding) != /obj/structure/overmap/spacepirate/ai/nt_missile)
		return "Piracki statek abordażowy nie ma klasy ścigacza rakietowego"

	// Klasa spoza katalogu nie przechodzi
	if(player.classify_contact(raider, /obj/structure/overmap/syndicate/ai/kadesh) || player.get_signature_classification(raider))
		return "Udało się nadać klasę spoza katalogu"

	// Błędna klasa (cywil) nie demaskuje
	player.classify_contact(raider, civ_class)
	if(player.get_signature_classification(raider) != civ_class)
		return "Klasyfikacja przy pełnym odczycie się nie zapisała"
	if(!raider.fake_iff_name)
		return "Błędna klasyfikacja zdemaskowała fałszywy IFF"
	// Zaraz po klasyfikacji nie da się jej zmienić
	player.classify_contact(raider, /obj/structure/overmap/syndicate/ai)
	if(player.get_signature_classification(raider) != civ_class)
		return "Ponowna klasyfikacja przeszła mimo odczekania"
	// Usunięty kontakt znika z list przy czyszczeniu pamięci sensorów (bez działającego stanowiska rozpoznania)
	var/obj/structure/overmap/syndicate/ai/gunboat/morale_test/doomed = allocate(/obj/structure/overmap/syndicate/ai/gunboat/morale_test, run_loc_floor_bottom_left)
	LAZYSET(player.signature_observation, doomed, 40 SECONDS)
	player.signature_reading(doomed)
	player.classify_contact(doomed, civ_class)
	qdel(doomed)
	player.prune_sensor_memory()
	if(LAZYACCESS(player.signature_observation, doomed) || LAZYACCESS(player.signature_noise, doomed) || LAZYACCESS(player.signature_classes, doomed) || LAZYACCESS(player.signature_class_cooldowns, doomed))
		return "Usunięty kontakt został w listach analizy sygnatury"

	// Mako to inna klasa niż kanonierka: nie demaskuje
	LAZYSET(player.signature_class_cooldowns, raider, 0)
	player.classify_contact(raider, /obj/structure/overmap/syndicate/ai)
	if(!raider.fake_iff_name)
		return "Klasyfikacja jako fregata Mako zdemaskowała kanonierkę"
	// Poprawna klasa (wyuczona po rozpoznaniu kanonierki z bliska) demaskuje
	var/obj/structure/overmap/syndicate/ai/gunboat/morale_test/known = allocate(/obj/structure/overmap/syndicate/ai/gunboat/morale_test, run_loc_floor_bottom_left)
	player.learn_signature_class(known)
	LAZYSET(player.signature_class_cooldowns, raider, 0)
	player.classify_contact(raider, /obj/structure/overmap/syndicate/ai/gunboat)
	if(raider.fake_iff_name)
		return "Poprawna klasyfikacja nie zdemaskowała fałszywego IFF"
	if(!(/obj/structure/overmap/syndicate/ai in player.get_signature_catalog()))
		return "Katalog zgubił klasę startową"

	// Klasyfikacja cywilna: nazwa klasy z dopiskiem i kolor cywila na nierozpoznanym kontakcie
	player.classify_contact(civ, civ_class)
	if(!findtext(player.get_contact_label(civ, FALSE), "(sygn.)"))
		return "Sklasyfikowany kontakt nie ma dopisku o sygnaturze ([player.get_contact_label(civ, FALSE)])"
	if(!player.contact_shown_civilian(civ, FALSE))
		return "Kontakt sklasyfikowany jako cywil nie jest pokazywany jako cywil"
	player.classify_contact(civ, null)
	if(player.get_signature_classification(civ))
		return "Zdjęcie klasyfikacji nie zadziałało"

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
	if(raider.signature_class() != /obj/structure/overmap/syndicate/ai)
		return "Kanonierka ma klasę sygnatury [raider.signature_class()] zamiast przodka /obj/structure/overmap/syndicate/ai"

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

	// Poprawna klasa demaskuje
	LAZYSET(player.signature_class_cooldowns, raider, 0)
	player.classify_contact(raider, /obj/structure/overmap/syndicate/ai)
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

// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// Skrzynie z przeglądu kodów: zawartość każdej skrzyni, pełne racje i grawitacja z przenośnej jednostki
/datum/unit_test/aquila_skrzynie_wybrane

/datum/unit_test/aquila_skrzynie_wybrane/Run()
	var/list/pack_types = list(
		/datum/supply_pack/emergency/inflatable,
		/datum/supply_pack/security/holster,
		/datum/supply_pack/medical/medipens,
		/datum/supply_pack/medical/wheelchair,
		/datum/supply_pack/service/jukebox,
		/datum/supply_pack/organic/mre,
		/datum/supply_pack/service/wedding,
		/datum/supply_pack/engineering/portagrav,
	)
	for(var/pack_type in pack_types)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
		TEST_ASSERT(pack, "[pack_type] nie trafiła do listy skrzyń zaopatrzenia")
		var/obj/structure/closet/crate/crate = pack.generate(run_loc_floor_bottom_left)
		var/list/missing = list()
		var/list/inside = crate.contents.Copy()
		for(var/item_type in pack.contains)
			var/atom/movable/found = locate(item_type) in inside
			if(!found)
				missing += "[item_type]"
				continue
			inside -= found
		var/jukebox_anchored = FALSE
		for(var/obj/machinery/jukebox/jukebox in crate)
			jukebox_anchored = jukebox.anchored
		qdel(crate)
		TEST_ASSERT(!length(missing), "W skrzyni [pack_type] brakuje: [missing.Join(", ")]")
		TEST_ASSERT(!jukebox_anchored, "Szafa grająca z zamówienia jest przykręcona w skrzyni")

	// typ racji => liczba przedmiotów w środku
	var/list/rations = list(
		/obj/item/storage/box/mre = 4,
		/obj/item/storage/box/mre/menu2 = 4,
		/obj/item/storage/box/mre/menu3 = 5,
		/obj/item/storage/box/mre/menu4 = 5,
	)
	for(var/ration_type in rations)
		var/obj/item/storage/box/mre/ration = allocate(ration_type, run_loc_floor_bottom_left)
		TEST_ASSERT(length(ration.contents) == rations[ration_type], "[ration_type] ma [length(ration.contents)] przedmiotów zamiast [rations[ration_type]]")

	var/obj/machinery/power/portagrav/anchored/portagrav = allocate(/obj/machinery/power/portagrav/anchored, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/crew = allocate(/mob/living/carbon/human, locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/base_gravity = crew.has_gravity()
	portagrav.grav_strength = 2
	TEST_ASSERT(portagrav.turn_on(), "Przykręcona jednostka z pełnym ogniwem się nie włącza")
	var/datum/component/gravity_aura/aura = portagrav.GetComponent(/datum/component/gravity_aura)
	TEST_ASSERT(aura, "Włączona jednostka nie ma aury grawitacji")
	aura.process(1)
	TEST_ASSERT(crew.has_gravity() == 2, "Grawitacja obok jednostki ustawionej na 2G wynosi [crew.has_gravity()]")
	var/charge_before = portagrav.cell.charge
	portagrav.process(1)
	TEST_ASSERT(portagrav.cell.charge < charge_before, "Włączona jednostka nie pobiera prądu z ogniwa")

	// Zmiana ustawień działającej jednostki poprawia aurę w miejscu, bez przerwy w grawitacji do następnego ticku
	portagrav.range = 3
	portagrav.update_field()
	TEST_ASSERT(portagrav.GetComponent(/datum/component/gravity_aura) == aura, "Zmiana zasięgu założyła nową aurę zamiast poprawić starą")
	TEST_ASSERT(aura.range == 3, "Aura ma zasięg [aura.range] po ustawieniu 3")
	TEST_ASSERT(crew.has_gravity() == 2, "Po zmianie zasięgu grawitacja wynosi [crew.has_gravity()] zamiast 2")
	portagrav.grav_strength = 0
	portagrav.update_field()
	TEST_ASSERT(crew.has_gravity() == 0, "Po ustawieniu 0G grawitacja wynosi [crew.has_gravity()]")
	portagrav.grav_strength = 2
	portagrav.update_field()

	// Dwie aury o tej samej sile: wyłączenie jednej nie zabiera grawitacji komuś, kto stoi też w drugiej
	var/obj/machinery/power/portagrav/anchored/second = allocate(/obj/machinery/power/portagrav/anchored, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	second.grav_strength = 2
	TEST_ASSERT(second.turn_on(), "Druga jednostka się nie włącza")
	var/datum/component/gravity_aura/second_aura = second.GetComponent(/datum/component/gravity_aura)
	second_aura.process(1)
	TEST_ASSERT(crew in second_aura.current_alerts, "Druga aura nie objęła moba stojącego obok")
	second.turn_off()
	TEST_ASSERT(crew.has_gravity() == 2, "Po wyłączeniu drugiej jednostki grawitacja wynosi [crew.has_gravity()], choć pierwsza dalej daje 2G")
	portagrav.turn_off()
	TEST_ASSERT(!portagrav.GetComponent(/datum/component/gravity_aura), "Wyłączona jednostka dalej ma aurę grawitacji")
	TEST_ASSERT(crew.has_gravity() == base_gravity, "Po wyłączeniu jednostki grawitacja wynosi [crew.has_gravity()] zamiast [base_gravity]")

	var/datum/crafting_recipe/poppybouquet/poppy_recipe = new
	TEST_ASSERT(poppy_recipe.blacklist.Find(/obj/item/food/grown/poppy/lily), "Bukiet maków da się złożyć z lilii")

	var/obj/machinery/power/portagrav/loose = allocate(/obj/machinery/power/portagrav, run_loc_floor_bottom_left)
	TEST_ASSERT(!loose.turn_on(), "Odkręcona jednostka się włącza")

#undef TEST_ASSERT

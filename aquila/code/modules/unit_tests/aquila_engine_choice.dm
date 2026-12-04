// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"] (expected [b], got [a])") }

/// AQUILA - wybór silnika: Główny Inżynier rozstrzyga sam, bez niego większość, a typy spoza slotu się nie liczą
/datum/unit_test/aquila_engine_choice_pick

/datum/unit_test/aquila_engine_choice_pick/Run()
	var/list/all = list(ENGINE_CHOICE_TESLA, ENGINE_CHOICE_STORMDRIVE, ENGINE_CHOICE_SUPERMATTER)
	var/list/votes = list(
		list(JOB_NAME_STATIONENGINEER, ENGINE_CHOICE_SUPERMATTER),
		list(JOB_NAME_STATIONENGINEER, ENGINE_CHOICE_SUPERMATTER),
		list(JOB_NAME_CHIEFENGINEER, ENGINE_CHOICE_TESLA),
	)
	TEST_ASSERT_EQUAL(engine_choice_pick(votes, all), ENGINE_CHOICE_TESLA, "Główny Inżynier powinien przegłosować inżynierów")
	votes.Cut(3)
	TEST_ASSERT_EQUAL(engine_choice_pick(votes, all), ENGINE_CHOICE_SUPERMATTER, "bez Głównego Inżyniera decyduje większość")
	// Slot bez Tesli: wybór Głównego Inżyniera, którego nie da się spełnić, oddaje głos inżynierom
	votes += list(list(JOB_NAME_CHIEFENGINEER, ENGINE_CHOICE_TESLA))
	TEST_ASSERT_EQUAL(engine_choice_pick(votes, list(ENGINE_CHOICE_STORMDRIVE, ENGINE_CHOICE_SUPERMATTER)), ENGINE_CHOICE_SUPERMATTER, "silnik spoza slotu nie może wygrać")
	TEST_ASSERT_EQUAL(engine_choice_pick(list(), all), null, "bez głosów silnik zostaje wylosowany")

/// AQUILA - szablon może spełniać kilka typów: hala Tesli na Atlasie ma też generator singularności,
/// więc wybór singularności tam jej nie podmienia, a statek z własnym szablonem singularności dostaje właśnie ten
/datum/unit_test/aquila_engine_choice_extra_types

/datum/unit_test/aquila_engine_choice_extra_types/Run()
	var/datum/map_template/random_room/atlas_tesla = SSmapping.random_room_templates["sk_rdm_eng_atl_03_atlas_engine_tesla"]
	TEST_ASSERT(atlas_tesla, "brak szablonu Tesli Atlasa")
	TEST_ASSERT(atlas_tesla.provides_engine(ENGINE_CHOICE_SINGULARITY), "hala Tesli Atlasa powinna spełniać wybór singularności")
	TEST_ASSERT(atlas_tesla.provides_engine(ENGINE_CHOICE_TESLA), "hala Tesli Atlasa powinna spełniać wybór Tesli")
	TEST_ASSERT(!atlas_tesla.provides_engine(ENGINE_CHOICE_SUPERMATTER), "hala Tesli Atlasa nie ma supermaterii")
	var/list/atlas = engine_choice_variants(atlas_tesla)
	TEST_ASSERT_EQUAL(atlas[ENGINE_CHOICE_SINGULARITY], atlas_tesla, "wybór singularności na Atlasie powinien dać halę Tesli")
	var/datum/map_template/random_room/snake_tesla = SSmapping.random_room_templates["aq_engine_snk_02_tesla"]
	var/list/snake = engine_choice_variants(snake_tesla)
	TEST_ASSERT_EQUAL(snake[ENGINE_CHOICE_SINGULARITY], SSmapping.random_room_templates["aq_engine_snk_01_singularity"], "Padalec ma własną singularność")
	TEST_ASSERT_EQUAL(snake[ENGINE_CHOICE_TESLA], snake_tesla, "Padalec ma własną Teslę")

/// AQUILA - podmiana wariantu silnika: stary znika z pól, które stawiał, nowy staje, a rzeczy z mapy bazowej
/// (na polach wspólnych i pod szablonem, jak lampy na Atlasie) zostają. Turf wraca do mapy, zanim położy się nowy szablon.
/datum/unit_test/aquila_engine_choice_swap
	/// Pola slotu, sprzątane w Destroy (kryształ supermaterii nie może zostać w świecie testów)
	var/list/area_turfs

/datum/unit_test/aquila_engine_choice_swap/Run()
	var/datum/map_template/random_room/tesla = engine_choice_test_template(/datum/map_template/random_room/aq_engine_snk_02)
	var/datum/map_template/random_room/supermatter = engine_choice_test_template(/datum/map_template/random_room/aq_engine_snk_03)
	// Bez Release(): zwolnione pola od razu bierze komora testowa (wzór: aquila_mining_asteroids)
	var/datum/turf_reservation/reservation = SSmapping.RequestBlockReservation(tesla.width + 1, tesla.height + 1)
	TEST_ASSERT(reservation, "brak miejsca na rezerwację pod szablon silnika")
	var/turf/origin = locate(reservation.bottom_left_coords[1], reservation.bottom_left_coords[2], reservation.bottom_left_coords[3])
	area_turfs = tesla.get_affected_turfs(origin)
	var/list/owned = tesla.engine_owned_turfs(origin)
	var/list/owned_new = supermatter.engine_owned_turfs(origin)
	TEST_ASSERT(length(owned) && length(owned) < length(area_turfs), "szablon powinien mieć pola własne i wspólne (template_noop): [length(owned)] z [length(area_turfs)]")
	var/turf/shared
	var/turf/under
	for(var/turf/T as anything in area_turfs)
		if(!shared && !(T in owned) && !(T in owned_new))
			shared = T
		if(!under && (T in owned) && (T in owned_new))
			under = T
	TEST_ASSERT(shared && under, "brak pola wspólnego albo pola własnego obu wariantów")
	// Rzeczy z mapy bazowej: na polu wspólnym i pod szablonem (jak lampy i szafka z gaśnicą pod silnikiem Atlasa)
	var/obj/item/pen/shared_marker = new(shared)
	var/obj/item/pen/under_marker = new(under)
	// Przykręcone: pole rezerwacji to kosmos, a luźny przedmiot odpłynąłby po przywróceniu turfu
	shared_marker.anchored = TRUE
	under_marker.anchored = TRUE
	var/list/slot = engine_choice_snapshot(tesla, origin)
	TEST_ASSERT(tesla.load(origin, centered = FALSE), "nie wczytał się szablon Tesli")
	var/layers = islist(under.baseturfs) ? length(under.baseturfs) : 1
	var/mob/living/basic/mouse/mouse = new(under)

	TEST_ASSERT(engine_choice_swap(slot, supermatter), "podmiana na supermaterię się nie udała")
	TEST_ASSERT_EQUAL(slot[ENGINE_SLOT_TEMPLATE], supermatter, "slot powinien pamiętać nowy wariant")
	var/generators = 0
	var/crystals = 0
	for(var/turf/T as anything in area_turfs)
		for(var/obj/O in T)
			if(istype(O, /obj/machinery/the_singularitygen/tesla))
				generators++
			if(istype(O, /obj/machinery/power/supermatter_crystal))
				crystals++
	TEST_ASSERT_EQUAL(generators, 0, "po podmianie został generator Tesli")
	TEST_ASSERT_EQUAL(crystals, 1, "po podmianie powinien stać jeden kryształ supermaterii")
	TEST_ASSERT(!QDELETED(shared_marker) && shared_marker.loc == shared, "podmiana ruszyła rzecz na polu wspólnym")
	TEST_ASSERT(!QDELETED(under_marker) && under_marker.loc == under, "podmiana skasowała rzecz z mapy bazowej pod szablonem")
	TEST_ASSERT(QDELETED(mouse), "mysz z hali starego wariantu została w nowym")
	TEST_ASSERT_EQUAL(islist(under.baseturfs) ? length(under.baseturfs) : 1, layers, "pod nowym szablonem został turf starego wariantu")
	TEST_ASSERT(findtext(GLOB.ship_structure_room_turfs[origin], supermatter.room_id), "trwała struktura nie wie o nowym wariancie na polach silnika")

/datum/unit_test/aquila_engine_choice_swap/Destroy()
	for(var/turf/T as anything in area_turfs)
		for(var/atom/movable/AM as anything in T)
			if(isobj(AM) || isliving(AM))
				qdel(AM)
	area_turfs = null
	return ..()

/// Osobna instancja szablonu: test nie rusza stanu szablonów z SSmapping (stock, spawned)
/datum/unit_test/aquila_engine_choice_swap/proc/engine_choice_test_template(template_type)
	var/datum/map_template/random_room/template = new template_type()
	return template

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

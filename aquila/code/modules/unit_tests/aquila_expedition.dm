// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - wyprawa: każda zagadka rozwiązuje się poprawną akcją i nie rozwiązuje złą, a rygiel czeka na wszystkie zagadki ze swoim id
/datum/unit_test/expedition_puzzles

/datum/unit_test/expedition_puzzles/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/mob/living/carbon/human/tester = allocate(/mob/living/carbon/human, spot)

	// Przewody: zła akcja karze i losuje panel od nowa, poprawne akcje rozwiązują
	var/obj/machinery/computer/expedition_puzzle/wires/wires = allocate(/obj/machinery/computer/expedition_puzzle/wires, spot)
	wires.lock_id = "test_wyprawa"
	TEST_ASSERT(length(wires.required), "The wire panel requires nothing")
	var/wrong_position
	for(var/i in 1 to length(wires.wire_colors))
		if(!wires.required["[i]"])
			wrong_position = i
			break
	if(wrong_position)
		wires.use_wire(wrong_position, "cut", tester)
		TEST_ASSERT(!wires.solved, "A wrong wire solved the panel")
	for(var/key in wires.required)
		wires.use_wire(text2num(key), wires.required[key], tester)
	TEST_ASSERT(wires.solved, "Following the manual didn't solve the wire panel")
	TEST_ASSERT(length(wires.manual_lines()) >= 3, "The wire manual is empty")

	// Pokrętła: ten sam lock_id, więc rygiel czeka na oba rozwiązania
	var/obj/machinery/computer/expedition_puzzle/dials/dials = allocate(/obj/machinery/computer/expedition_puzzle/dials, spot)
	dials.lock_id = "test_wyprawa"
	TEST_ASSERT(!expedition_try_open_locks("test_wyprawa", spot.z), "The lock opened with an unsolved puzzle sharing its id")
	var/list/code = dials.codes[dials.current_phrase]
	for(var/i in 1 to length(code))
		dials.set_dial(i, code[i])
	TEST_ASSERT(dials.solved, "Setting the dials from the manual didn't solve them")
	TEST_ASSERT(expedition_try_open_locks("test_wyprawa", spot.z), "The lock stayed shut with every puzzle solved")

	// Kondensatory: rozwiązane dopiero, gdy obie baterie grupy trzymają pas
	var/obj/machinery/computer/expedition_puzzle/capacitor/bank_a = allocate(/obj/machinery/computer/expedition_puzzle/capacitor, spot)
	var/obj/machinery/computer/expedition_puzzle/capacitor/bank_b = allocate(/obj/machinery/computer/expedition_puzzle/capacitor, spot)
	bank_a.lock_id = "test_wyprawa_cap"
	bank_b.lock_id = "test_wyprawa_cap"
	bank_a.active = TRUE
	bank_b.active = TRUE
	bank_a.charge = 100
	bank_a.process(1)
	TEST_ASSERT_EQUAL(bank_a.charge, 0, "An overcharged bank didn't discharge")
	// Rozładowanie poza pas przerywa utrzymanie, w pasie (75 -> 45) je zostawia
	bank_b.charge = 50
	bank_b.stable_time = 44
	bank_b.discharge()
	TEST_ASSERT_EQUAL(bank_b.stable_time, 0, "Discharging out of the band kept the hold timer")
	bank_b.charge = 75
	bank_b.stable_time = 44
	bank_b.discharge()
	TEST_ASSERT_EQUAL(bank_b.stable_time, 44, "Discharging inside the band reset the hold timer")
	bank_a.charge = 50
	bank_a.stable_time = 1000
	bank_b.stable_time = 0
	TEST_ASSERT(!bank_a.check_group(), "The capacitors solved with one bank out of the band")
	bank_b.stable_time = 1000
	TEST_ASSERT(bank_a.check_group(), "The capacitors didn't solve with both banks holding")
	TEST_ASSERT(bank_a.solved && bank_b.solved, "Not every bank of the group was solved")

	// Krzyżówka: zła odpowiedź blokuje, dobra (bez polskich znaków albo po angielsku) zalicza
	var/obj/machinery/computer/expedition_puzzle/crossword/crossword = allocate(/obj/machinery/computer/expedition_puzzle/crossword, spot)
	TEST_ASSERT(!crossword.answer(1, "zupełnie nie to", tester), "A wrong answer was accepted")
	TEST_ASSERT(!COOLDOWN_FINISHED(crossword, lockout), "A wrong answer didn't lock the terminal")
	for(var/i in 1 to length(crossword.riddles))
		var/list/answers = crossword.riddle_pool[crossword.riddles[i]]
		TEST_ASSERT(crossword.answer(i, " [uppertext(answers[length(answers)])] ", tester), "The answer [answers[length(answers)]] wasn't accepted")
	TEST_ASSERT(crossword.solved, "Answering every riddle didn't solve the terminal")
	TEST_ASSERT_EQUAL(expedition_normalize_answer(" Śluza "), "sluza", "Polish letters aren't normalised")

	// Terminal instrukcji widzi zagadki obok
	var/obj/machinery/computer/expedition_manual/manual = allocate(/obj/machinery/computer/expedition_manual, spot)
	TEST_ASSERT(length(manual.linked_puzzles()) >= 5, "The manual doesn't list the nearby puzzles")

/// AQUILA - wyprawa: każda placówka się wczytuje i ma zagadkę, instrukcję, rdzeń danych i rygle pasujące do zagadek
/datum/unit_test/expedition_templates

/datum/unit_test/expedition_templates/Run()
	for(var/template_type in subtypesof(/datum/map_template/expedition_ruin))
		var/datum/map_template/expedition_ruin/template = new template_type()
		TEST_ASSERT(template.width && template.height, "[template_type] has no map")
		// Bez Release(): zwolnione pola od razu bierze komora testowa (wzór: aquila_engine_choice)
		var/datum/turf_reservation/reservation = SSmapping.RequestBlockReservation(template.width + 1, template.height + 1)
		TEST_ASSERT(reservation, "No reservation for [template_type]")
		var/turf/origin = locate(reservation.bottom_left_coords[1], reservation.bottom_left_coords[2], reservation.bottom_left_coords[3])
		TEST_ASSERT(template.load(origin, centered = FALSE), "[template_type] didn't load")
		var/list/turfs = template.get_affected_turfs(origin)
		var/failure = check_site(template_type, turfs)
		for(var/turf/T as anything in turfs)
			T.empty(RESERVED_TURF_TYPE, RESERVED_TURF_TYPE, null, TRUE)
		if(failure)
			return Fail(failure)

/// Opis braku w placówce albo null
/datum/unit_test/expedition_templates/proc/check_site(template_type, list/turfs)
	var/list/lock_ids = list()
	var/list/door_ids = list()
	var/manuals = 0
	var/cores = 0
	for(var/turf/T as anything in turfs)
		for(var/obj/machinery/computer/expedition_puzzle/puzzle in T)
			lock_ids |= puzzle.lock_id
		for(var/obj/machinery/door/poddoor/expedition/door in T)
			door_ids |= door.id
		for(var/obj/machinery/computer/expedition_manual/manual in T)
			manuals++
		for(var/obj/machinery/expedition_data_core/core in T)
			cores++
	if(!length(lock_ids))
		return "[template_type] has no puzzle"
	if(!manuals)
		return "[template_type] has no manual terminal"
	if(cores != 1)
		return "[template_type] has [cores] data cores instead of one"
	for(var/id in lock_ids)
		if(!(id in door_ids))
			return "[template_type]: puzzles with lock_id [id] have no lock to open"
	for(var/id in door_ids)
		if(!(id in lock_ids))
			return "[template_type]: the lock [id] has no puzzle"

/// AQUILA - wyprawa: odczyt rdzenia bieżącej placówki prowadzi do następnej, a skarbiec kończy misję
/datum/unit_test/expedition_mission

/datum/unit_test/expedition_mission/Run()
	var/datum/overmap_objective/expedition/mission = new()
	mission.generate_sites = FALSE
	TEST_ASSERT_EQUAL(length(mission.stop_templates), 3, "The expedition doesn't have three stops")
	TEST_ASSERT_EQUAL(mission.stop_templates[3], /datum/map_template/expedition_ruin/vault, "The last stop isn't the vault")
	TEST_ASSERT(mission.stop_templates[1] != mission.stop_templates[2], "The expedition repeats a ruin")
	mission.instance()
	TEST_ASSERT_EQUAL(mission.stop_index, 1, "The first stop wasn't set up")
	TEST_ASSERT(mission.target_system, "The first stop has no star system")
	var/obj/machinery/expedition_data_core/core = allocate(/obj/machinery/expedition_data_core, run_loc_floor_bottom_left)
	TEST_ASSERT(!mission.core_read(core), "A core counted before its site finished loading")
	for(var/stop in 1 to 3)
		mission.site_z = core.z
		core.data_read = FALSE
		TEST_ASSERT(core.read_data(), "Reading the core of stop [stop] wasn't accepted")
		if(stop < 3)
			TEST_ASSERT_EQUAL(mission.stop_index, stop + 1, "Reading the core didn't move to the next stop")
			TEST_ASSERT_EQUAL(mission.status, 0, "The mission finished early")
	TEST_ASSERT_EQUAL(mission.status, 1, "Opening the vault didn't complete the mission")
	TEST_ASSERT(!mission.core_read(core), "A finished expedition accepted another core")
	qdel(mission)

/// Wyprawa, dla której raz nie ma wolnego układu (test)
/datum/overmap_objective/expedition/no_system_test
	var/systems_available = FALSE

/datum/overmap_objective/expedition/no_system_test/pick_expedition_system()
	return systems_available ? ..() : null

/// AQUILA - wyprawa bez wolnego układu nie kończy się po cichu, tylko czeka i potem wyznacza placówkę
/datum/unit_test/expedition_no_system

/datum/unit_test/expedition_no_system/Run()
	var/datum/overmap_objective/expedition/no_system_test/mission = new()
	mission.generate_sites = FALSE
	mission.instance()
	TEST_ASSERT_EQUAL(mission.status, 0, "The expedition completed without a star system for its first stop")
	TEST_ASSERT_EQUAL(mission.stop_index, 0, "The expedition set up a stop without a star system")
	mission.systems_available = TRUE
	TEST_ASSERT(mission.next_stop(null, TRUE), "The retry didn't set up the stop once a star system was free")
	TEST_ASSERT_EQUAL(mission.stop_index, 1, "The retry didn't move to the first stop")
	// Pierwsza placówka znaleziona dopiero przy ponowieniu też jest ogłaszana (odprawa mówiła wcześniej tylko o szukaniu)
	TEST_ASSERT(mission.stop_announcement(null, TRUE), "The first stop found on a retry is not announced")
	TEST_ASSERT(!mission.stop_announcement(null, FALSE), "The first stop found right away should not be announced")
	qdel(mission)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

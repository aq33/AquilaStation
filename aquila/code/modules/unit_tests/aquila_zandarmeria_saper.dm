// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - Żandarmeria cz. 2, grupa „saper”: saper w celi (C20) i zlecenie „prom z więźniami” (F10)
/datum/unit_test/aquila_zandarmeria_saper
	var/datum/aq_contract/prisoners/contract
	var/list/prisoner_names = list()

/datum/unit_test/aquila_zandarmeria_saper/Destroy()
	if(contract)
		contract.UnregisterSignal(SSdcs, COMSIG_GLOB_AQ_CRIMINAL_STATUS_CHANGED)
		QDEL_NULL(contract)
	for(var/name in prisoner_names)
		var/datum/data/record/general = find_record("name", name, GLOB.data_core.general)
		var/datum/data/record/security = find_record("name", name, GLOB.data_core.security)
		GLOB.data_core.general -= general
		GLOB.data_core.security -= security
		qdel(general)
		qdel(security)
	return ..()

/datum/unit_test/aquila_zandarmeria_saper/Run()
	check_minesweeper()
	if(!succeeded)
		return
	check_contract()

/datum/unit_test/aquila_zandarmeria_saper/proc/count_mines(datum/aq_minesweeper/game)
	. = 0
	for(var/y in 1 to game.height)
		for(var/x in 1 to game.width)
			if(game.is_mine(x, y))
				.++

/datum/unit_test/aquila_zandarmeria_saper/proc/check_minesweeper()
	var/datum/aq_minesweeper/game = new

	// Pierwsze kliknięcie nigdy nie trafia w minę, a min jest tyle, ile zapowiedziano
	for(var/i in 1 to 20)
		game.setup_game(10, 8, 15)
		var/x = rand(1, 10)
		var/y = rand(1, 8)
		TEST_ASSERT(game.button_press(x, y), "Pierwsze kliknięcie ([x], [y]) trafiło w minę")
		TEST_ASSERT(game.is_revealed(x, y), "Pierwsze kliknięcie nie odkryło pola")
		TEST_ASSERT_EQUAL(count_mines(game), 15, "Liczba min na planszy")
		TEST_ASSERT_EQUAL(game.blanks, 10 * 8 - 15, "Liczba pól bez min")

	// Kaskada: puste pole odsłania sąsiadów aż do pól z liczbami
	game.setup_game(5, 5, 2)
	game.mines_placed = TRUE
	game.set_mine(1, 1)
	game.set_mine(5, 5)
	TEST_ASSERT(game.button_press(2, 1), "Kliknięcie obok miny przegrało")
	TEST_ASSERT_EQUAL(game.pressed, 1, "Pole z liczbą odkryło sąsiadów")
	TEST_ASSERT_EQUAL(game.grid[1][2]["nearest"], 1, "Liczba min wokół pola (2, 1)")

	// Flaga blokuje odkrycie, a zdjęta flaga już nie
	TEST_ASSERT(game.button_flag(3, 3), "Nie dało się postawić flagi")
	TEST_ASSERT(game.button_press(3, 3), "Kliknięcie w flagę przegrało")
	TEST_ASSERT(!game.is_revealed(3, 3), "Flaga nie zablokowała odkrycia")
	TEST_ASSERT_EQUAL(game.ui_grid()[3][3], "F", "Flaga w danych okna")
	TEST_ASSERT(game.button_flag(3, 3), "Nie dało się zdjąć flagi")
	TEST_ASSERT(game.button_press(3, 3), "Kliknięcie w puste pole przegrało")
	TEST_ASSERT_EQUAL(game.pressed, 23, "Kaskada nie odkryła wszystkich pól bez min")
	TEST_ASSERT(game.check_complete(), "Odkryte wszystkie pola bez min, a gra niezakończona")
	TEST_ASSERT_EQUAL(game.ui_grid()[1][1], "", "Położenie miny trafiło do okna")

	// Mina przegrywa
	game.setup_game(5, 5, 1)
	game.mines_placed = TRUE
	game.set_mine(4, 4)
	TEST_ASSERT(!game.button_press(4, 4), "Kliknięcie w minę nie przegrało")
	qdel(game)

	// Automat: wygrana wydaje żeton i zaczyna nową planszę, ruch spoza planszy nic nie robi
	var/obj/machinery/computer/arcade/minesweeper/machine = allocate(/obj/machinery/computer/arcade/minesweeper)
	TEST_ASSERT(machine.game?.grid, "Automat nie ma planszy po Initialize")
	TEST_ASSERT(!machine.play(null, "press", 99, 99), "Ruch spoza planszy przeszedł")
	machine.game.setup_game(2, 1, 1)
	machine.game.mines_placed = TRUE
	machine.game.set_mine(2, 1)
	var/mob/living/carbon/human/player = allocate(/mob/living/carbon/human)
	machine.play(player, "press", 1, 1)
	var/obj/item/coin/arcade_token/token = locate() in machine.drop_location()
	TEST_ASSERT(token, "Wygrana nie wydała żetonu")
	allocated += token
	TEST_ASSERT_EQUAL(machine.last_result, "Plansza rozminowana!", "Komunikat po wygranej")
	TEST_ASSERT(!machine.game.mines_placed, "Po wygranej nie ma nowej planszy")

/datum/unit_test/aquila_zandarmeria_saper/proc/make_prisoner(datum/aq_prisoner_order/order, index)
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human)
	prisoner.real_name = "Więzień Testowy [index] [rand(1000, 9999)]"
	while(find_record("name", prisoner.real_name, GLOB.data_core.general) || find_record("name", prisoner.real_name, GLOB.data_core.security)) // Destroy usuwa rekordy po nazwie: tylko własne
		prisoner.real_name = "Więzień Testowy [index] [rand(1000, 9999)]"
	prisoner.name = prisoner.real_name
	prisoner_names += prisoner.real_name
	contract.assign_prisoner(order, prisoner)
	return prisoner

/datum/unit_test/aquila_zandarmeria_saper/proc/make_card(name, crime, sentence)
	return allocate(/obj/item/card/id/prisoner, run_loc_floor_bottom_left, sentence / 10, crime, name)

/datum/unit_test/aquila_zandarmeria_saper/proc/check_contract()
	contract = new /datum/aq_contract/prisoners(null)

	// Rozkazy: 3–5 więźniów, zarzuty z kodeksu, wyrok jak w terminalu GenPop
	var/list/known_crimes = list()
	for(var/list/category as anything in get_space_law_catalog())
		for(var/list/crime as anything in category["crimes"])
			known_crimes += crime["name"]
	TEST_ASSERT(contract.amount >= 3 && contract.amount <= 5, "Liczba więźniów: [contract.amount]")
	TEST_ASSERT_EQUAL(length(contract.orders), contract.amount, "Liczba rozkazów")
	for(var/datum/aq_prisoner_order/order as anything in contract.orders)
		TEST_ASSERT(length(order.crimes), "Rozkaz bez zarzutów")
		for(var/crime in order.crimes)
			TEST_ASSERT(crime in known_crimes, "Zarzut spoza kodeksu: [crime]")
		TEST_ASSERT(order.sentence > 0, "Rozkaz z zerowym wyrokiem")
		TEST_ASSERT_EQUAL(order.sentence, aq_sentence_for_crimes(order.crimes), "Wyrok rozkazu inny niż suma z kodeksu")

	// Trzech więźniów w pokoju testowym (bez kapsuły)
	while(length(contract.orders) > 3)
		var/datum/aq_prisoner_order/extra = contract.orders[length(contract.orders)]
		contract.orders -= extra
		qdel(extra)
	var/datum/aq_prisoner_order/good = contract.orders[1]
	var/datum/aq_prisoner_order/short = contract.orders[2]
	var/datum/aq_prisoner_order/wrong = contract.orders[3]
	make_prisoner(good, 1)
	make_prisoner(short, 2)
	var/mob/living/carbon/human/wrong_prisoner = make_prisoner(wrong, 3)
	TEST_ASSERT(find_record("name", good.name, GLOB.data_core.security), "Więzień nie dostał rekordu ochrony")

	// Karta GenPop z zarzutami z rozkazu (dopiski terminala nie przeszkadzają) i właściwym czasem: 100%
	make_card(good.name, "[good.crimes_text()] (recydywa)", good.sentence)
	TEST_ASSERT(contract.evaluate_sentence(good.name), "Nie znaleziono karty więźnia")
	TEST_ASSERT_EQUAL(good.percent, 100, "Ocena zgodnego wyroku ([good.reason])")

	// Za krótko: 50%
	make_card(short.name, short.crimes_text(), short.sentence / 2)
	contract.evaluate_sentence(short.name)
	TEST_ASSERT_EQUAL(short.percent, 50, "Ocena za krótkiego wyroku ([short.reason])")

	// Inne zarzuty, ten sam czas: 90%
	var/other_crime
	for(var/crime in known_crimes)
		if(!(crime in wrong.crimes))
			other_crime = crime
			break
	make_card(wrong.name, "Usiłowanie: [other_crime]", wrong.sentence)
	contract.evaluate_sentence(wrong.name)
	TEST_ASSERT_EQUAL(wrong.percent, 90, "Ocena wyroku z innymi zarzutami ([wrong.reason])")

	// Koniec wyroku przychodzi sygnałem zmiany statusu z kartoteki
	contract.RegisterSignal(SSdcs, COMSIG_GLOB_AQ_CRIMINAL_STATUS_CHANGED, TYPE_PROC_REF(/datum/aq_contract/prisoners, on_status_changed))
	var/datum/data/record/good_record = find_record("name", good.name, GLOB.data_core.security)
	GLOB.data_core.set_criminal_status(good_record, "Discharged", "Test", announce = FALSE)
	TEST_ASSERT(good.served, "Status „po odbyciu kary” nie zaliczył odsiadki")

	// Nagroda: 7500 na więźnia razy średnia ocena; martwy więzień ją obniża
	var/list/result = contract.calculate_reward()
	TEST_ASSERT_EQUAL(result["reward"], 18000, "Nagroda za żywych więźniów (100%, 50%, 90%)")
	wrong_prisoner.death()
	result = contract.calculate_reward()
	TEST_ASSERT_EQUAL(result["reward"], 14125, "Nagroda z martwym więźniem (kara 25% i 2000 kr)")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

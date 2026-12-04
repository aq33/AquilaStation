// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - skaner pomiarowy: skan przy punkcie zapisuje jego dane w skanerze i zużywa punkt, drugi skan tego samego
/// punktu nic nie daje, a oddanie danych daje punkty badań albo kredyty zaopatrzenia (survey_scanner.dm)
/datum/unit_test/aquila_survey_scanner

/datum/unit_test/aquila_survey_scanner/Run()
	var/datum/techweb_node/base = SSresearch.techweb_node_by_id("base")
	TEST_ASSERT("aquila_survey_scanner" in base.design_ids, "The survey scanner can't be printed from the starting research node")

	var/mob/living/carbon/human/scientist = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/pinpointer/survey/scanner = allocate(/obj/item/pinpointer/survey, run_loc_floor_bottom_left)
	// do_after z zerowym czasem kończy się od razu: test sprawdza skutek skanu, nie czas
	scanner.scan_time = 0
	scientist.put_in_active_hand(scanner)

	// Z daleka skaner tylko wskazuje punkt
	var/turf/far = locate(run_loc_floor_bottom_left.x + 4, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/effect/survey_point/far_point = allocate(/obj/effect/survey_point, far)
	scanner.attack_self(scientist)
	TEST_ASSERT(scanner.active, "The scanner didn't turn on away from survey points")
	TEST_ASSERT_EQUAL(scanner.target, far_point, "The scanner doesn't point at the survey point")
	TEST_ASSERT_EQUAL(scanner.stored_scans, 0, "The scanner collected data from a survey point four tiles away")
	scanner.attack_self(scientist)
	TEST_ASSERT(!scanner.active, "The scanner didn't turn off")

	// Przy punkcie użycie w ręce zbiera dane i zużywa punkt
	var/turf/next = get_step(run_loc_floor_bottom_left, NORTH)
	var/obj/effect/survey_point/point = allocate(/obj/effect/survey_point, next)
	var/value = point.research_value
	TEST_ASSERT(value > 0, "The survey point is worth no research")
	scanner.attack_self(scientist)
	TEST_ASSERT_EQUAL(scanner.stored_scans, 1, "Using the scanner next to a survey point didn't collect its data")
	TEST_ASSERT_EQUAL(scanner.stored_research, value, "The scanner stored the wrong research value")
	TEST_ASSERT(point.scanned, "The surveyed point isn't marked as scanned")
	TEST_ASSERT(QDELETED(point), "The surveyed point stayed on the map")
	TEST_ASSERT(!scanner.survey(scientist, point), "The same survey point was surveyed twice")
	var/obj/effect/survey_point/second_scanner_point = allocate(/obj/effect/survey_point, next)
	second_scanner_point.scanned = TRUE
	TEST_ASSERT(!scanner.survey(scientist, second_scanner_point), "A point already surveyed by another scanner gave data again")
	TEST_ASSERT_EQUAL(scanner.stored_scans, 1, "A repeated survey added data")
	TEST_ASSERT_EQUAL(scanner.stored_research, value, "A repeated survey added research")

	// Oddanie za punkty badań
	var/research_before = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] || 0
	TEST_ASSERT_EQUAL(scanner.hand_in(scientist, FALSE), value, "Handing in for research paid the wrong amount")
	var/research_after = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] || 0
	// Punkty badań to liczby zmiennoprzecinkowe: różnica dwóch dużych sum bywa o ułamek inna niż wartość (np. 1950 vs 1949.9999)
	TEST_ASSERT(abs((research_after - research_before) - value) < 0.01, "Handing in for research didn't add the research points (got [research_after - research_before], expected [value])")
	TEST_ASSERT_EQUAL(scanner.stored_research, 0, "The scanner kept its data after handing it in")
	TEST_ASSERT_EQUAL(scanner.hand_in(scientist, FALSE), 0, "The same data was handed in twice")

	// Oddanie za kredyty zaopatrzenia
	var/obj/effect/survey_point/credit_point = allocate(/obj/effect/survey_point, next)
	var/credit_value = credit_point.research_value
	TEST_ASSERT(scanner.survey(scientist, credit_point), "The scanner didn't survey a fresh point")
	var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
	TEST_ASSERT(cargo, "No cargo budget")
	var/money_before = cargo.account_balance
	research_before = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] || 0
	var/paid = scanner.hand_in(scientist, TRUE)
	TEST_ASSERT(paid > 0, "Handing in for credits paid nothing")
	TEST_ASSERT_EQUAL(cargo.account_balance - money_before, paid, "The cargo budget didn't get the credits")
	TEST_ASSERT_EQUAL(paid, credit_value * 2, "Handing in for credits paid the wrong amount")
	research_after = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] || 0
	TEST_ASSERT_EQUAL(research_after, research_before, "Handing in for credits also gave research points")
	TEST_ASSERT_EQUAL(scanner.stored_scans, 0, "The scanner kept its data after selling it")
	cargo.adjust_money(-paid)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

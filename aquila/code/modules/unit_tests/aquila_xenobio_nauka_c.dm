// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C (BIO10): karmnik karmi głodnego szlama w zasięgu kostką małpią, w trybie utrzymania nie ponad próg wzrostu
/datum/unit_test/aquila_slime_feeder

/datum/unit_test/aquila_slime_feeder/Run()
	var/obj/machinery/slime_feeder/feeder = allocate(/obj/machinery/slime_feeder, run_loc_floor_bottom_left)
	var/mob/living/simple_animal/slime/slime = allocate(/mob/living/simple_animal/slime, get_step(run_loc_floor_bottom_left, NORTH))
	slime.toggle_ai(AI_OFF)
	slime.set_nutrition(100)
	feeder.stored_cubes = 3
	TEST_ASSERT(feeder.feed_once(), "Feeder did not feed a hungry slime next to it")
	TEST_ASSERT(slime.nutrition > 100, "Slime nutrition did not rise after feeding")
	TEST_ASSERT_EQUAL(feeder.stored_cubes, 2, "Feeder did not use up a monkey cube")
	for(var/i in 1 to 10)
		feeder.feed_once()
	TEST_ASSERT(slime.nutrition < slime.get_grow_nutrition(), "Maintenance mode fed the slime up to its growth threshold")

	// Hodowla karmi do wzrostu, ale nie przy limicie szlamów
	feeder.mode = "hodowla"
	feeder.stored_cubes = 10
	slime.set_nutrition(slime.get_grow_nutrition() - 1)
	TEST_ASSERT(feeder.feed_once(), "Breeding mode did not feed a slime at the growth threshold")
	TEST_ASSERT(slime.nutrition >= slime.get_grow_nutrition(), "Breeding mode did not push the slime over the growth threshold")
	feeder.breed_limit = 1
	slime.set_nutrition(100)
	TEST_ASSERT(!feeder.feed_once(), "Breeding mode fed slimes although the slime limit in range was reached")

	// Szlam poza zasięgiem nie jest karmiony
	feeder.mode = "utrzymanie"
	var/turf/far = locate(run_loc_floor_bottom_left.x + 4, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	slime.forceMove(far)
	TEST_ASSERT(!feeder.feed_once(), "Feeder fed a slime 4 tiles away")

/// AQUILA - NAUKA C (BIO3): dorosły szlam starzeje się do starego i prastarego (więcej PŻ i rdzeni), stary dzieli się na więcej młodych,
/// śmierć prastarego w trakcie ankiety duchów unieważnia jej wynik
/datum/unit_test/aquila_slime_age

/datum/unit_test/aquila_slime_age/Run()
	var/mob/living/simple_animal/slime/slime = allocate(/mob/living/simple_animal/slime, run_loc_floor_bottom_left, "grey", TRUE)
	slime.toggle_ai(AI_OFF)
	TEST_ASSERT(slime.age_up(), "Adult slime did not age")
	TEST_ASSERT_EQUAL(slime.slime_age, 1, "Slime is not old after one aging")
	TEST_ASSERT_EQUAL(slime.maxHealth, 300, "Old slime has wrong max health")
	TEST_ASSERT_EQUAL(slime.cores, 4, "Old slime has wrong core count")
	TEST_ASSERT(findtext(slime.name, "stary szlam"), "Old slime name does not say it is old: [slime.name]")
	TEST_ASSERT(slime.age_up(), "Old slime did not age")
	TEST_ASSERT_EQUAL(slime.cores, 8, "Elder slime has wrong core count")
	TEST_ASSERT(!slime.age_up(), "Elder slime aged past the last stage")
	// kolejne odświeżenie nazwy (np. zmiana koloru) nie dokleja przedrostka drugi raz
	slime.update_name()
	slime.update_name()
	TEST_ASSERT(findtext(slime.name, "prastary szlam") && !findtext(slime.name, "praprastary"), "Elder slime name broke after renaming: [slime.name]")
	// śmierć odmładza szlama, więc cofa też wiek
	slime.death()
	TEST_ASSERT(!slime.is_adult, "Test setup: a dead adult slime did not rejuvenate")
	TEST_ASSERT_EQUAL(slime.slime_age, 0, "A rejuvenated slime kept its age")
	TEST_ASSERT_EQUAL(slime.cores, 1, "A rejuvenated slime kept the extra cores of its age")
	TEST_ASSERT(!findtext(slime.name, "stary szlam"), "A rejuvenated slime is still named old: [slime.name]")
	for(var/mob/living/simple_animal/slime/rabid in range(1, run_loc_floor_bottom_left))
		if(rabid != slime)
			qdel(rabid)

	// śmierć prastarego w trakcie ankiety duchów unieważnia jej wynik: odmłodzony szlam nie zmienia się w szlamoczłowieka
	// (3 kafle dalej, żeby odmłodzony szlam i jego wściekłe młode nie wpadły do liczenia podziału niżej)
	var/turf/poll_turf = get_step(get_step(get_step(run_loc_floor_bottom_left, EAST), EAST), EAST)
	var/mob/living/carbon/human/candidate = allocate(/mob/living/carbon/human, poll_turf)
	var/mob/living/simple_animal/slime/dying_elder = allocate(/mob/living/simple_animal/slime, poll_turf, "grey", TRUE)
	dying_elder.toggle_ai(AI_OFF)
	dying_elder.age_up()
	dying_elder.age_up()
	var/poll_serial = ++dying_elder.slimeman_poll_serial // jak poll_slimeperson() przed ankietą
	dying_elder.death()
	TEST_ASSERT(!dying_elder.is_adult, "Test setup: a dead elder slime did not rejuvenate")
	TEST_ASSERT(!dying_elder.finish_slimeperson_poll(candidate, poll_serial), "A slime that died and rejuvenated during the ghost poll still became a slimeperson")
	TEST_ASSERT(!QDELETED(dying_elder), "A slime that rejuvenated during the ghost poll was deleted by its result")
	// prastary z aktualną ankietą nadal przyjmuje wybranego ducha
	var/mob/living/simple_animal/slime/elder = allocate(/mob/living/simple_animal/slime, poll_turf, "grey", TRUE)
	elder.toggle_ai(AI_OFF)
	elder.age_up()
	elder.age_up()
	poll_serial = ++elder.slimeman_poll_serial
	var/mob/living/carbon/human/slimeperson = elder.finish_slimeperson_poll(candidate, poll_serial)
	TEST_ASSERT(istype(slimeperson), "An elder slime did not become a slimeperson after a valid ghost poll")
	TEST_ASSERT(QDELETED(elder), "The elder slime stayed after turning into a slimeperson")
	qdel(slimeperson)

	// Stary szlam dzieli się na 6 młodych (4 zwykłe + 2)
	var/mob/living/simple_animal/slime/old_slime = allocate(/mob/living/simple_animal/slime, run_loc_floor_bottom_left, "grey", TRUE)
	old_slime.toggle_ai(AI_OFF)
	old_slime.age_up()
	old_slime.mutation_chance = 0
	var/before = 0
	for(var/mob/living/simple_animal/slime/existing in run_loc_floor_bottom_left)
		before++
	old_slime.amount_grown = SLIME_EVOLUTION_THRESHOLD
	old_slime.slimeman_declined = TRUE
	// bez starzenia w tym przebiegu: stary szlam może się postarzeć z szansą 25%, więc ustawiamy go od razu na podział
	for(var/attempt in 1 to 20)
		if(QDELETED(old_slime))
			break
		old_slime.amount_grown = SLIME_EVOLUTION_THRESHOLD
		old_slime.Reproduce()
	var/after = 0
	for(var/mob/living/simple_animal/slime/existing in range(1, run_loc_floor_bottom_left))
		if(!QDELETED(existing))
			after++
	TEST_ASSERT(after - before >= 5, "An old (or elder) slime split into [after - before + 1] slimes instead of at least 6")
	for(var/mob/living/simple_animal/slime/baby in range(1, run_loc_floor_bottom_left))
		qdel(baby)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

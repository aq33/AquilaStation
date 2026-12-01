// Makra asercji z core są #undef na końcu code/modules/unit_tests/_unit_tests.dm, test modularny ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Expected [isnull(a) ? "null" : a] to be equal to [isnull(b) ? "null" : b].[message ? " [message]" : ""]") }

/// AQUILA - Tajemniczy Pozaziemscy (pomysł z vgstation-coders/vgstation13#22239): jedna rola dla całej grupy,
/// cele zależne od roli, rozstrzyganie celów, ciało i język kosmity oraz nauka języka przez słuchanie
/datum/unit_test/aquila_enigmatic

/datum/unit_test/aquila_enigmatic/Run()
	var/turf/open/corner = run_loc_floor_bottom_left
	var/turf/open/east = locate(corner.x + 1, corner.y, corner.z)
	var/turf/open/north = locate(corner.x, corner.y + 1, corner.z)

	// Ciało i język: kosmita mówi tylko po Enigmatycznemu, a Wspólny tylko rozumie
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human, corner)
	first.mind_initialize()
	first.grant_language(/datum/language/narsie, TRUE, TRUE, LANGUAGE_CULTIST) // język z innego źródła niż umysł
	aq_enigmatic_transform(first)
	TEST_ASSERT(istype(first.dna.species, /datum/species/abductor/aq_enigmatic), "The alien should get the alien body")
	TEST_ASSERT(first.can_speak_language(/datum/language/aq_enigmatic), "The alien should speak its own language")
	TEST_ASSERT(!first.can_speak_language(/datum/language/common), "The alien must not speak Common")
	TEST_ASSERT(first.has_language(/datum/language/common), "The alien should understand Common")
	TEST_ASSERT(!first.can_speak_language(/datum/language/narsie), "The alien still speaks a language granted by its earlier role")
	TEST_ASSERT(first.has_language(/datum/language/narsie), "The alien should still understand a language granted by its earlier role")
	TEST_ASSERT_EQUAL(first.get_selected_language(), /datum/language/aq_enigmatic, "The alien should talk in its own language by default")
	TEST_ASSERT(locate(/obj/item/aq_enigmatic_sampler) in first.GetAllContents(), "The alien should carry the sampler")
	TEST_ASSERT(locate(/obj/item/aq_enigmatic_gift) in first.GetAllContents(), "The alien should carry the gift")

	// Jedna rola i jedne cele dla całej grupy
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, east)
	var/mob/living/carbon/human/third = allocate(/mob/living/carbon/human, north)
	second.mind_initialize()
	third.mind_initialize()
	var/datum/antagonist/aq_enigmatic/first_alien = first.mind.add_antag_datum(/datum/antagonist/aq_enigmatic)
	var/datum/team/aq_enigmatic/team = first_alien.team
	TEST_ASSERT(istype(team), "The first alien should create the group")
	var/datum/antagonist/aq_enigmatic/second_alien = second.mind.add_antag_datum(/datum/antagonist/aq_enigmatic, team)
	var/datum/antagonist/aq_enigmatic/third_alien = third.mind.add_antag_datum(/datum/antagonist/aq_enigmatic, team)
	TEST_ASSERT(second_alien.team == team && third_alien.team == team, "All aliens should share one group")
	TEST_ASSERT_EQUAL(length(team.members), 3, "The group should have three members")
	TEST_ASSERT(length(team.objectives) >= 1 && length(team.objectives) <= 2, "The group should get one or two objectives")
	for(var/datum/antagonist/aq_enigmatic/alien as anything in list(first_alien, second_alien, third_alien))
		for(var/datum/objective/objective as anything in team.objectives)
			TEST_ASSERT(objective in alien.objectives, "Every alien should get the group objectives")
	var/list/peaceful_types = list(/datum/objective/aq_enigmatic/culture, /datum/objective/aq_enigmatic/samples, /datum/objective/aq_enigmatic/gift)
	for(var/datum/objective/objective as anything in team.objectives)
		TEST_ASSERT_EQUAL(objective.type in peaceful_types, !team.hostile, "The objectives should match the group role: [objective.type]")

	// Cele zależą od roli: pokojowa ma zawsze dwa cele z puli pokojowej, wroga nigdy nie dostaje pokojowych
	var/datum/team/aq_enigmatic/peaceful_team = new
	peaceful_team.hostile = FALSE
	peaceful_team.forge_objectives()
	TEST_ASSERT_EQUAL(length(peaceful_team.objectives), 2, "A peaceful group should get two objectives")
	for(var/datum/objective/objective as anything in peaceful_team.objectives)
		TEST_ASSERT(objective.type in peaceful_types, "A peaceful group got [objective.type]")
	var/datum/team/aq_enigmatic/hostile_team = new
	hostile_team.hostile = TRUE
	hostile_team.forge_objectives()
	TEST_ASSERT(length(hostile_team.objectives) >= 1, "A hostile group should always get an objective")
	var/list/hostile_types = list(/datum/objective/break_machinery/aq_enigmatic, /datum/objective/aq_enigmatic/abduct, /datum/objective/steal/aq_enigmatic, /datum/objective/aq_enigmatic/survive)
	for(var/datum/objective/objective as anything in hostile_team.objectives)
		TEST_ASSERT(objective.type in hostile_types, "A hostile group got [objective.type]")

	// Nauka języka: słuchacz rozumie po learn_threshold wypowiedziach, ale sam nie mówi
	var/mob/living/carbon/human/listener = allocate(/mob/living/carbon/human, locate(corner.x + 1, corner.y + 1, corner.z))
	listener.mind_initialize()
	TEST_ASSERT(!listener.has_language(/datum/language/aq_enigmatic), "The crew should not understand the aliens at first")
	first.say("Kli kla tik tok")
	TEST_ASSERT_EQUAL(team.heard_counts[listener.mind], 1, "Alien speech should count as a lesson for the listener")
	for(var/i in 2 to team.learn_threshold - 1)
		team.teach_listeners(first, list(listener, second))
	TEST_ASSERT(!listener.has_language(/datum/language/aq_enigmatic), "One lesson too few should not teach the language")
	TEST_ASSERT(!(second.mind in team.heard_counts), "Aliens do not learn their own language")
	team.teach_listeners(first, list(listener))
	TEST_ASSERT(listener.has_language(/datum/language/aq_enigmatic), "The listener should understand the language after enough lessons")
	TEST_ASSERT(!listener.can_speak_language(/datum/language/aq_enigmatic), "The listener should not speak the alien language")
	TEST_ASSERT(listener.mind in team.learned_minds, "The group should count the listener")

	// Szept uczy tylko osoby tuż obok, zwykła mowa całe pole widzenia
	var/mob/living/carbon/human/far_listener = allocate(/mob/living/carbon/human, locate(corner.x + 3, corner.y, corner.z))
	far_listener.mind_initialize()
	first_alien.on_say(first, "kli", "kli", list(WHISPER_MODE = MODE_WHISPER), /datum/language/aq_enigmatic)
	TEST_ASSERT(!(far_listener.mind in team.heard_counts), "A whisper taught a listener three tiles away")
	first_alien.on_say(first, "kli", "kli", list(), /datum/language/aq_enigmatic)
	TEST_ASSERT_EQUAL(team.heard_counts[far_listener.mind], 1, "Plain speech did not teach a listener three tiles away")

	// Wymiana kulturowa
	var/datum/objective/aq_enigmatic/culture/culture = new
	culture.team = team
	culture.target_amount = 2
	TEST_ASSERT(!culture.check_completion(), "One learner is not enough for two")
	culture.target_amount = 1
	TEST_ASSERT(culture.check_completion(), "One learner should complete the cultural exchange")

	// Dobrowolne próbki: każdy dawca raz, bez kosmitów
	var/datum/objective/aq_enigmatic/samples/samples = new
	samples.team = team
	samples.target_amount = 2
	TEST_ASSERT(team.add_sample(listener.mind), "A crew sample should count")
	TEST_ASSERT(!team.add_sample(listener.mind), "A second sample from the same donor should not count as new")
	TEST_ASSERT(!team.add_sample(second.mind), "An alien sample must not count")
	TEST_ASSERT_EQUAL(length(team.sample_donors), 1, "The same donor counts once")
	TEST_ASSERT(!samples.check_completion(), "One donor is not enough for two")
	samples.target_amount = 1
	TEST_ASSERT(samples.check_completion(), "One donor should complete one sample")

	// Dar: liczy się tylko u żywego członka dowództwa
	var/datum/objective/aq_enigmatic/gift/gift_objective = new
	gift_objective.team = team
	TEST_ASSERT(!gift_objective.check_completion(), "Gifts carried by the aliens do not count")
	var/obj/item/aq_enigmatic_gift/gift = allocate(/obj/item/aq_enigmatic_gift)
	listener.mind.assigned_role = JOB_NAME_CAPTAIN
	listener.put_in_hands(gift)
	TEST_ASSERT(gift_objective.check_completion(), "The gift in the captain's hands should complete the contact")
	listener.dropItemToGround(gift)
	TEST_ASSERT(!gift_objective.check_completion(), "A gift on the floor does not count")
	listener.put_in_hands(gift)
	listener.mind.assigned_role = JOB_NAME_ASSISTANT
	TEST_ASSERT(!gift_objective.check_completion(), "A gift with a non-command crew member does not count")

	// Porwanie: cel żyje i jest w kapsule kosmitów
	var/datum/objective/aq_enigmatic/abduct/abduct = new
	abduct.team = team
	abduct.set_target(listener.mind)
	abduct.update_explanation_text()
	team.home_turf = get_turf(listener)
	TEST_ASSERT(abduct.check_completion(), "A living target in the capsule should complete the abduction")
	team.home_turf = locate(listener.x + 4, listener.y, listener.z)
	TEST_ASSERT(!abduct.check_completion(), "A target far from the capsule does not count")
	team.home_turf = get_turf(listener)
	listener.death()
	TEST_ASSERT(!abduct.check_completion(), "A dead target does not count")

	// Przetrwanie
	var/datum/objective/aq_enigmatic/survive/survive = new
	survive.team = team
	TEST_ASSERT(survive.check_completion(), "Living aliens survive")

	// Raport końca rundy podaje rolę grupy
	TEST_ASSERT(findtext(team.roundend_report(), team.hostile ? "wroga" : "pokojowa"), "The round end report should name the group role")

	for(var/datum/objective/objective as anything in list(culture, samples, gift_objective, abduct, survive))
		qdel(objective)
	qdel(peaceful_team)
	qdel(hostile_team)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

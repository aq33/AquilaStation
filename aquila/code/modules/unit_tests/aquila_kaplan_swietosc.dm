// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - kapłan przeciw nadprzyrodzonym (religion/): uświęcona kaplica, odporność kapłana na wampira, woda święcona
/// na wampira i jego sługę, święty implant, test krwi okultystycznej i konfesjonał
/datum/unit_test/aquila_kaplan_swietosc
	/// Pole przeniesione na czas testu do kaplicy, przywracane w Destroy także po porażce
	var/turf/chapel_turf
	var/area/chapel_turf_old_area

/datum/unit_test/aquila_kaplan_swietosc/Destroy()
	if(chapel_turf && chapel_turf_old_area)
		var/area/chapel_area = chapel_turf.loc
		chapel_turf_old_area.contents += chapel_turf
		chapel_turf.change_area(chapel_area, chapel_turf_old_area)
	chapel_turf = null
	chapel_turf_old_area = null
	return ..()

/datum/unit_test/aquila_kaplan_swietosc/Run()
	var/runtimes_before = GLOB.total_runtimes
	var/turf/outside = run_loc_floor_top_right

	// Jedno pole testowe staje się kaplicą
	var/area/chapel/main/chapel_area = GLOB.areas_by_type[/area/chapel/main]
	if(!chapel_area)
		chapel_area = new /area/chapel/main
	chapel_turf = run_loc_floor_bottom_left
	chapel_turf_old_area = chapel_turf.loc
	chapel_area.contents += chapel_turf
	chapel_turf.change_area(chapel_turf_old_area, chapel_area)
	TEST_ASSERT(aq_on_holy_ground(chapel_turf), "Pole przeniesione do /area/chapel/main nie jest świętą ziemią")
	TEST_ASSERT(!aq_on_holy_ground(outside), "Pole poza kaplicą jest świętą ziemią")

	// --- Kult: kaplica i święty implant odcinają od magii ---
	var/mob/living/carbon/human/cultist_mob = allocate(/mob/living/carbon/human, outside)
	cultist_mob.mind_initialize()
	var/datum/antagonist/cult/new_cultist = new
	new_cultist.ignore_implant = TRUE
	cultist_mob.mind.add_antag_datum(new_cultist)
	TEST_ASSERT(IS_CULTIST(cultist_mob), "Nie udało się zrobić kultysty")
	TEST_ASSERT(!cultist_mob.occult_muted(), "Kultysta poza kaplicą bez wody święconej jest wyciszony")
	cultist_mob.forceMove(chapel_turf)
	TEST_ASSERT(cultist_mob.occult_muted(), "Kultysta w kaplicy może używać magii krwi")
	cultist_mob.forceMove(outside)
	var/obj/item/implant/aq_holy/holy_implant = new
	TEST_ASSERT(holy_implant.implant(cultist_mob, null, TRUE), "Święty implant się nie wszczepił")
	TEST_ASSERT(cultist_mob.occult_muted(), "Kultysta ze świętym implantem może używać magii krwi")

	// --- Test krwi okultystycznej: krew żywego kultysty daje płomienie, zwykła krew tylko rozpuszcza sól ---
	var/obj/item/reagent_containers/glass/beaker/cult_beaker = allocate(/obj/item/reagent_containers/glass/beaker, outside)
	cult_beaker.reagents.add_reagent(/datum/reagent/blood, 10, cultist_mob.get_blood_data(/datum/reagent/blood))
	cult_beaker.reagents.add_reagent(/datum/reagent/holy_salt, 5)
	TEST_ASSERT(!cult_beaker.reagents.has_reagent(/datum/reagent/holy_salt), "Sól święcona nie przereagowała z krwią kultysty")
	TEST_ASSERT(cult_beaker.reagents.has_reagent(/datum/reagent/blood, 10), "Test zużył krew, a powinien tylko sól")
	TEST_ASSERT(locate(/obj/effect/temp_visual/fire/aq_occult) in outside, "Krew kultysty nie dała płomieni")
	for(var/obj/effect/temp_visual/fire/aq_occult/flame in outside)
		qdel(flame)
	var/mob/living/carbon/human/innocent = allocate(/mob/living/carbon/human, outside)
	innocent.mind_initialize()
	var/obj/item/reagent_containers/glass/beaker/plain_beaker = allocate(/obj/item/reagent_containers/glass/beaker, outside)
	plain_beaker.reagents.add_reagent(/datum/reagent/blood, 10, innocent.get_blood_data(/datum/reagent/blood))
	plain_beaker.reagents.add_reagent(/datum/reagent/holy_salt, 5)
	TEST_ASSERT(!plain_beaker.reagents.has_reagent(/datum/reagent/holy_salt), "Sól święcona nie rozpuściła się w zwykłej krwi")
	TEST_ASSERT(!(locate(/obj/effect/temp_visual/fire/aq_occult) in outside), "Zwykła krew dała płomienie")

	// --- Wampir ---
	var/mob/living/carbon/human/vampire_mob = allocate(/mob/living/carbon/human, outside)
	vampire_mob.mind_initialize()
	var/datum/antagonist/vampire/vampire = new
	vampire.silent = TRUE
	vampire_mob.mind.add_antag_datum(vampire)

	// Moce (poza żerowaniem) nie działają w kaplicy, dopóki wampir nie ma pełnej siły
	var/datum/action/vampire/masquerade/masquerade = new
	masquerade.Grant(vampire_mob)
	TEST_ASSERT(masquerade.can_use(), "Maskarada nie działa poza kaplicą")
	vampire_mob.forceMove(chapel_turf)
	TEST_ASSERT(!masquerade.can_use(), "Maskarada działa w kaplicy")
	TEST_ASSERT(!masquerade.continue_active(), "Moc włączona przed wejściem do kaplicy działa w niej dalej")
	var/datum/action/vampire/targeted/feed/feed = locate() in vampire.powers
	TEST_ASSERT(feed?.can_use(), "Żerowanie nie działa w kaplicy")
	vampire.vampire_level = AQ_VAMPIRE_FULL_POWER_LEVEL
	TEST_ASSERT(masquerade.can_use(), "Wampir z pełną siłą nie może użyć mocy w kaplicy")
	TEST_ASSERT(masquerade.continue_active(), "Wampirowi z pełną siłą kaplica gasi moce")
	vampire.vampire_level = 0
	vampire_mob.forceMove(outside)
	masquerade.Remove(vampire_mob)
	qdel(masquerade)

	// Kapłan opiera się mocom umysłu, dopóki wampir nie ma pełnej siły; z kijem kapłańskim zawsze
	var/mob/living/carbon/human/chaplain = allocate(/mob/living/carbon/human, outside)
	chaplain.mind_initialize()
	chaplain.mind.holy_role = HOLY_ROLE_PRIEST
	TEST_ASSERT(chaplain.aq_resists_vampire(vampire), "Kapłan nie opiera się słabemu wampirowi")
	TEST_ASSERT(!innocent.aq_resists_vampire(vampire), "Zwykła osoba opiera się wampirowi")
	vampire.vampire_level = AQ_VAMPIRE_FULL_POWER_LEVEL
	TEST_ASSERT(!chaplain.aq_resists_vampire(vampire), "Kapłan bez kija opiera się wampirowi z pełną siłą")
	var/obj/item/nullrod/rod = allocate(/obj/item/nullrod)
	chaplain.put_in_active_hand(rod)
	TEST_ASSERT(chaplain.aq_resists_vampire(vampire), "Kapłan z kijem nie opiera się wampirowi z pełną siłą")
	vampire.vampire_level = 0

	// Próba zniewolenia kapłana parzy wampira
	TEST_ASSERT(!vampire.can_make_vassal(chaplain), "Wampir może zniewolić kapłana")
	TEST_ASSERT(vampire_mob.getFireLoss() >= 30, "Próba zniewolenia kapłana nie poparzyła wampira ([vampire_mob.getFireLoss()])")
	vampire_mob.fully_heal(TRUE)

	// Krew kapłana odbiera vitae zamiast je dawać
	var/vitae_before = vampire.current_vitae
	feed.handle_feeding(chaplain, 1)
	TEST_ASSERT(vampire.current_vitae < vitae_before, "Picie krwi kapłana nie odebrało vitae ([vitae_before] -> [vampire.current_vitae])")
	TEST_ASSERT(vampire_mob.getFireLoss() > 0, "Krew kapłana nie poparzyła wampira")
	vampire_mob.fully_heal(TRUE)

	// Woda święcona wypala vitae
	vampire_mob.reagents.add_reagent(/datum/reagent/water/holywater, 10)
	var/datum/reagent/water/holywater/holy_water = locate() in vampire_mob.reagents.reagent_list
	vitae_before = vampire.current_vitae
	holy_water.on_mob_life(vampire_mob)
	TEST_ASSERT(vampire.current_vitae < vitae_before, "Woda święcona nie odebrała wampirowi vitae")
	vampire_mob.reagents.clear_reagents()

	// Ochlapanie wodą święconą parzy
	holy_water = new
	holy_water.reaction_mob(vampire_mob, TOUCH, 10, TRUE, 1)
	TEST_ASSERT(vampire_mob.getFireLoss() == 0, "Woda święcona parzy wampira przez szczelny kombinezon")
	holy_water.reaction_mob(vampire_mob, TOUCH, 10)
	TEST_ASSERT(vampire_mob.getFireLoss() > 0, "Ochlapanie wodą święconą nie poparzyło wampira")
	qdel(holy_water)
	vampire_mob.fully_heal(TRUE)

	// Sługa odzyskuje wolną wolę, zanim zejdzie z niego 30 j. wody święconej (dwie pełne strzykawki)
	var/mob/living/carbon/human/vassal_mob = allocate(/mob/living/carbon/human, outside)
	vassal_mob.mind_initialize()
	vampire.make_vassal(vassal_mob)
	TEST_ASSERT(IS_VASSAL(vassal_mob), "make_vassal nie zrobił sługi")
	vassal_mob.reagents.add_reagent(/datum/reagent/water/holywater, 30)
	for(var/i in 1 to 100)
		holy_water = locate() in vassal_mob.reagents.reagent_list
		if(!holy_water || !IS_VASSAL(vassal_mob))
			break
		holy_water.on_mob_life(vassal_mob)
	TEST_ASSERT(!IS_VASSAL(vassal_mob), "30 j. wody święconej nie uwolniło sługi")
	vassal_mob.reagents.clear_reagents()

	// --- Upiór: zdolności nie działają w kaplicy, zbieranie esencji tak ---
	var/mob/living/simple_animal/revenant/revenant = allocate(/mob/living/simple_animal/revenant, outside)
	TEST_ASSERT(revenant.castcheck(-1), "Upiór nie może użyć zdolności poza kaplicą")
	revenant.forceMove(chapel_turf)
	TEST_ASSERT(!revenant.castcheck(-1), "Upiór może użyć zdolności w kaplicy")
	TEST_ASSERT(revenant.castcheck(0), "Upiór w kaplicy nie może zbierać esencji")

	// --- Konfesjonał ---
	var/obj/item/radio/intercom/chapel/confessional = allocate(/obj/item/radio/intercom/chapel, outside)
	TEST_ASSERT(confessional.anonymize && confessional.freqlock, "Interkom konfesjonału nie ukrywa głosu albo nie blokuje częstotliwości")
	TEST_ASSERT(confessional.aq_frame_type == /obj/item/wallframe/intercom/aq_confessional, "Interkom konfesjonału zostawia zwykłą ramę")
	confessional.emag_act(null)
	TEST_ASSERT(!confessional.freqlock, "Emag nie zdjął blokady częstotliwości")
	var/datum/outfit/job/chaplain/outfit = new
	TEST_ASSERT(outfit.backpack_contents[/obj/item/wallframe/intercom/aq_confessional] == 2, "Kapłan nie dostaje dwóch ram konfesjonału")
	qdel(outfit)

	TEST_ASSERT(GLOB.total_runtimes == runtimes_before, "Kod świętości kapłana wywołał runtime'y")

#undef TEST_ASSERT

// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define LEFT_CLICK_PARAMS "icon-x=16;icon-y=16;left=1;button=left"

/// AQUILA - trauma psychiczna (medical/psych_trauma.dm): reanimacja, krytyczny stan, utrata kończyny i porażenie podnoszą
/// licznik, próg daje uraz z puli, licznik spada sam i z psykodyną, rozmowa terapeutyczna w obu trybach sterowania go obniża
/datum/unit_test/aquila_psych_trauma

/datum/unit_test/aquila_psych_trauma/Run()
	var/turf/T = run_loc_floor_bottom_left

	// Reanimacja: +40, ożywienie przez admina nic nie dodaje
	var/mob/living/carbon/human/revived = allocate(/mob/living/carbon/human, T)
	revived.death()
	revived.revive()
	TEST_ASSERT(revived.stat != DEAD, "A dead human with no damage could not be revived")
	TEST_ASSERT(abs(revived.aq_psych_trauma - 40) < 1, "Revival gave [revived.aq_psych_trauma] trauma instead of 40")
	revived.death()
	revived.revive(full_heal = TRUE, admin_revive = TRUE)
	TEST_ASSERT(revived.aq_psych_trauma == 0, "An admin revive left [revived.aq_psych_trauma] trauma instead of clearing it")

	// Krytyczny stan: +15 raz na epizod
	var/mob/living/carbon/human/critted = allocate(/mob/living/carbon/human, T)
	critted.adjustOxyLoss(120)
	critted.aq_psych_check_crit()
	critted.aq_psych_check_crit()
	TEST_ASSERT(abs(critted.aq_psych_trauma - 15) < 1, "Entering crit gave [critted.aq_psych_trauma] trauma instead of 15 once")
	critted.setOxyLoss(0)
	critted.aq_psych_check_crit()
	critted.adjustOxyLoss(120)
	critted.aq_psych_check_crit()
	TEST_ASSERT(abs(critted.aq_psych_trauma - 30) < 1, "A second crit episode gave [critted.aq_psych_trauma] trauma instead of 30 in total")
	critted.setOxyLoss(0)

	// Utrata kończyny: +25
	var/mob/living/carbon/human/maimed = allocate(/mob/living/carbon/human, T)
	var/obj/item/bodypart/arm = maimed.get_bodypart(BODY_ZONE_L_ARM)
	TEST_ASSERT(arm.dismember(), "The left arm could not be dismembered")
	TEST_ASSERT(abs(maimed.aq_psych_trauma - 25) < 1, "Losing an arm gave [maimed.aq_psych_trauma] trauma instead of 25")
	qdel(arm)

	// Porażenie: słabe nic, silne połowę obrażeń (najwyżej 25)
	var/mob/living/carbon/human/shocked = allocate(/mob/living/carbon/human, T)
	shocked.electrocute_act(5, src)
	TEST_ASSERT(shocked.aq_psych_trauma == 0, "A weak shock gave [shocked.aq_psych_trauma] trauma")
	var/dealt = shocked.electrocute_act(30, src)
	TEST_ASSERT(dealt >= 20, "A 30 damage shock dealt only [dealt]")
	TEST_ASSERT(abs(shocked.aq_psych_trauma - min(25, round(dealt / 2))) < 1, "A shock of [dealt] damage gave [shocked.aq_psych_trauma] trauma")

	// Próg: uraz z puli i licznik spada o 60
	var/mob/living/carbon/human/broken = allocate(/mob/living/carbon/human, T)
	broken.aq_psych_trauma = 95
	var/datum/brain_trauma/gained = broken.aq_add_psych_trauma(10)
	TEST_ASSERT(gained, "Crossing the threshold gave no brain trauma")
	var/in_pool = FALSE
	for(var/pool_type in GLOB.aq_psych_trauma_pool)
		if(istype(gained, pool_type))
			in_pool = TRUE
	TEST_ASSERT(in_pool, "The threshold gave [gained.type], which is not in the psychological pool")
	TEST_ASSERT(gained.resilience == TRAUMA_RESILIENCE_BASIC, "The threshold trauma has resilience [gained.resilience], so brain medicine cannot cure it")
	TEST_ASSERT(abs(broken.aq_psych_trauma - 45) < 1, "After the threshold trauma the counter is [broken.aq_psych_trauma] instead of 45")

	// Spadek sam z siebie i szybszy z psykodyną
	var/mob/living/carbon/human/calm = allocate(/mob/living/carbon/human, T)
	calm.aq_psych_trauma = 10
	calm.aq_psych_trauma_decay()
	var/natural_drop = 10 - calm.aq_psych_trauma
	TEST_ASSERT(natural_drop > 0 && natural_drop < 0.5, "The counter dropped by [natural_drop] in one Life on its own")
	calm.reagents.add_reagent(/datum/reagent/medicine/psicodine, 5)
	var/before = calm.aq_psych_trauma
	calm.aq_psych_trauma_decay()
	TEST_ASSERT(before - calm.aq_psych_trauma >= 0.5, "Psicodine sped the drop up only to [before - calm.aq_psych_trauma]")

	// Analizator zdrowia
	calm.aq_psych_trauma = 80
	TEST_ASSERT(findtext(jointext(calm.get_wound_scan_lines(), ""), "poważny stres pourazowy"), "The health scan does not show severe post-traumatic stress at 80")
	calm.aq_psych_trauma = 0
	TEST_ASSERT(!findtext(jointext(calm.get_wound_scan_lines(), ""), "stres pourazowy"), "The health scan shows post-traumatic stress at 0")

	// Rozmowa terapeutyczna
	var/mob/living/carbon/human/doctor = allocate(/mob/living/carbon/human, T)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human, get_step(T, EAST))
	var/obj/item/aq_therapy_folder/folder = allocate(/obj/item/aq_therapy_folder, T)
	folder.toolspeed = 0.01
	doctor.put_in_active_hand(folder)
	set_test_controls(doctor, FALSE)
	doctor.mind.assigned_role = JOB_NAME_ASSISTANT
	patient.aq_psych_trauma = 50
	TEST_ASSERT(!folder.do_therapy(patient, doctor), "A non-medic held a therapy session")
	TEST_ASSERT(patient.aq_psych_trauma == 50, "A refused therapy session changed the counter")
	doctor.mind.assigned_role = JOB_NAME_PSYCHIATRIST
	TEST_ASSERT(doctor.aq_can_do_therapy(), "The psychiatrist cannot hold therapy sessions")
	doctor.mind.assigned_role = JOB_NAME_PARAMEDIC
	TEST_ASSERT(doctor.aq_can_do_therapy(), "A paramedic cannot hold therapy sessions")

	for(var/legacy in list(FALSE, TRUE))
		var/mode = legacy ? "legacy intents" : "combat mode"
		set_test_controls(doctor, legacy)
		patient.aq_psych_trauma = 50
		patient.aq_psych_next_therapy = 0
		// W trybie walki teczka nie prowadzi rozmowy
		doctor.next_click = 0
		doctor.next_move = 0
		if(legacy)
			doctor.a_intent_change(INTENT_HARM)
		else
			doctor.set_combat_mode(TRUE)
		doctor.ClickOn(patient, LEFT_CLICK_PARAMS)
		TEST_ASSERT(!LAZYLEN(doctor.do_afters), "[mode]: a harm click with the folder started a therapy session")
		patient.fully_heal()
		doctor.next_click = 0
		doctor.next_move = 0
		if(legacy)
			doctor.a_intent_change(INTENT_HELP)
		else
			doctor.set_combat_mode(FALSE)
		doctor.ClickOn(patient, LEFT_CLICK_PARAMS)
		TEST_ASSERT(LAZYLEN(doctor.do_afters), "[mode]: a help click with the folder did not start a therapy session")
		for(var/i in 1 to 20)
			if(!LAZYLEN(doctor.do_afters))
				break
			stoplag(1)
		TEST_ASSERT(abs(patient.aq_psych_trauma - 15) < 1, "[mode]: therapy left the counter at [patient.aq_psych_trauma] instead of 15")
		TEST_ASSERT(!folder.do_therapy(patient, doctor), "[mode]: a second therapy session right away was not refused")

	// Rozmowa może wyleczyć łagodny uraz z puli stresu (50% na rozmowę), ale nie uraz od obrażeń mózgu
	patient.gain_trauma(/datum/brain_trauma/mild/dumbness, TRAUMA_RESILIENCE_BASIC)
	patient.gain_trauma(/datum/brain_trauma/mild/stuttering, TRAUMA_RESILIENCE_BASIC)
	for(var/i in 1 to 20)
		patient.aq_psych_next_therapy = 0
		folder.do_therapy(patient, doctor)
		if(!patient.has_trauma_type(/datum/brain_trauma/mild/stuttering))
			break
	TEST_ASSERT(!patient.has_trauma_type(/datum/brain_trauma/mild/stuttering), "20 therapy sessions did not cure a mild brain trauma")
	for(var/i in 1 to 10)
		patient.aq_psych_next_therapy = 0
		folder.do_therapy(patient, doctor)
	TEST_ASSERT(patient.has_trauma_type(/datum/brain_trauma/mild/dumbness), "Therapy cured a brain trauma that is not from the stress pool")
	doctor.mock_client = null

#undef TEST_ASSERT
#undef LEFT_CLICK_PARAMS

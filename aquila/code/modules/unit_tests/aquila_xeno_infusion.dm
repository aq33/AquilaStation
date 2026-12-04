// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C (BIO6): każdy wpis ksenobiologiczny infusera daje narząd, megakarp nie jest karpiem, próbka tkanki pasuje do bossa,
/// pierwsza infuzja wpisu daje pełną nagrodę, kolejna 25%
/datum/unit_test/aquila_xeno_infusion

/datum/unit_test/aquila_xeno_infusion/Run()
	for(var/entry_type in subtypesof(/datum/infuser_entry/xeno))
		var/datum/infuser_entry/xeno/entry = GLOB.infuser_entries[entry_type]
		TEST_ASSERT(entry, "[entry_type] is not in GLOB.infuser_entries")
		TEST_ASSERT(entry.analyzer_price > 0, "[entry_type] has no analyzer price")
		var/mob/living/carbon/human/lab_rat = allocate(/mob/living/carbon/human)
		TEST_ASSERT(lab_rat.infuse_organ(entry, null), "[entry_type] gave no organ to a human")
		// każdy narząd specjalny da się wszczepić
		for(var/organ_type in entry.special_organs)
			var/mob/living/carbon/human/organ_rat = allocate(/mob/living/carbon/human)
			var/obj/item/organ/organ = new organ_type()
			organ.replace_into(organ_rat)
			TEST_ASSERT_EQUAL(organ.owner, organ_rat, "[organ_type] could not be inserted into a human")
			for(var/action_type in organ.xeno_action_types)
				var/datum/action/organ_action = locate(action_type) in organ.xeno_actions
				TEST_ASSERT(organ_action, "[organ_type] did not create its action [action_type]")
				TEST_ASSERT_EQUAL(organ_action.owner, organ_rat, "[organ_type] did not grant its action [action_type]")

	// zestaw „Fauna lawy”: trzy sloty (wyrostek, serce, nerki) wystarczają do premii
	var/mob/living/carbon/human/lava_rat = allocate(/mob/living/carbon/human)
	for(var/organ_type in list(/obj/item/organ/appendix/xeno_tendril, /obj/item/organ/heart/xeno_hyperactive, /obj/item/organ/kidneys/xeno_sinew))
		var/obj/item/organ/lava_organ = new organ_type()
		lava_organ.replace_into(lava_rat)
	var/datum/status_effect/organ_set_bonus/lava_fauna/lava_bonus = lava_rat.has_status_effect(/datum/status_effect/organ_set_bonus/lava_fauna)
	TEST_ASSERT(lava_bonus?.bonus_active, "Three lava fauna organs did not activate the lava fauna set bonus")

	// megakarp ma własny wpis
	var/mob/living/basic/carp/mega/megacarp = allocate(/mob/living/basic/carp/mega)
	TEST_ASSERT_EQUAL(megacarp.get_infusion_entry()?.type, /datum/infuser_entry/xeno/megacarp, "A megacarp does not give the megacarp entry")

	// próbka tkanki kolosa daje wpis kolosa
	var/obj/item/infuser_sample/sample = allocate(/obj/item/infuser_sample)
	sample.source_type = /mob/living/simple_animal/hostile/megafauna/colossus
	TEST_ASSERT(HAS_TRAIT(sample, TRAIT_VALID_DNA_INFUSION), "A tissue sample is not a valid infusion sample")
	TEST_ASSERT_EQUAL(sample.get_infusion_entry()?.type, /datum/infuser_entry/xeno/colossus, "A colossus tissue sample does not give the colossus entry")

	// nagroda: pełna, potem 25%
	var/obj/machinery/dna_infuser/infuser = allocate(/obj/machinery/dna_infuser)
	var/datum/infuser_entry/xeno/goliath = GLOB.infuser_entries[/datum/infuser_entry/xeno/goliath]
	GLOB.xeno_infusions_studied -= goliath.type
	var/first = infuser.grant_xeno_study_reward(goliath)
	var/second = infuser.grant_xeno_study_reward(goliath)
	TEST_ASSERT(first > 0, "The first goliath infusion gave no research points")
	TEST_ASSERT_EQUAL(second, round(first / 4), "The second goliath infusion did not give 25% of the reward")
	for(var/obj/item/paper/report in infuser.drop_location())
		qdel(report)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

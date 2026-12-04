// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C (BIO7): każdy rodzaj rdzenia daje anomalita z mocą, moc działa na cel, rdzeń wypada po śmierci
/datum/unit_test/aquila_anomalites

/datum/unit_test/aquila_anomalites/Run()
	for(var/core_type in GLOB.anomalite_powers)
		var/obj/item/assembly/signaler/anomaly/core = allocate(core_type, run_loc_floor_bottom_left)
		var/mob/living/basic/anomalite/critter = core.create_anomalite(run_loc_floor_bottom_left)
		TEST_ASSERT(critter, "[core_type] did not create an anomalite")
		TEST_ASSERT_EQUAL(core.loc, critter, "[core_type] core is not inside its anomalite")
		TEST_ASSERT_EQUAL(critter.power_name, GLOB.anomalite_powers[core_type], "[core_type] anomalite has the wrong power")
		qdel(critter)
		TEST_ASSERT(!QDELETED(core) && isturf(core.loc), "[core_type] core was not dropped when its anomalite was deleted")

	// Wyładowanie rani cel
	var/obj/item/assembly/signaler/anomaly/flux/flux_core = allocate(/obj/item/assembly/signaler/anomaly/flux, run_loc_floor_bottom_left)
	var/mob/living/basic/anomalite/sparky = flux_core.create_anomalite(run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(sparky.anomalite_power(victim), "Flux anomalite power did not work on a human")
	TEST_ASSERT(victim.getFireLoss() > 0, "Flux anomalite power did not hurt the human")

	// Puls życia leczy
	victim.adjustBruteLoss(30)
	var/obj/item/assembly/signaler/anomaly/heartbeat/heart_core = allocate(/obj/item/assembly/signaler/anomaly/heartbeat, run_loc_floor_bottom_left)
	var/mob/living/basic/anomalite/healer = heart_core.create_anomalite(run_loc_floor_bottom_left)
	var/brute_before = victim.getBruteLoss()
	TEST_ASSERT(healer.anomalite_power(victim), "Heartbeat anomalite power did not work on a human")
	TEST_ASSERT(victim.getBruteLoss() < brute_before, "Heartbeat anomalite power did not heal the human")

	// Śmierć zostawia rdzeń
	sparky.death()
	TEST_ASSERT(isturf(flux_core.loc), "Flux core was not dropped on anomalite death")
	qdel(healer)

	// Transfuzja uzupełnia krew, ale nie obcina nadwyżki (szlamoczłowiek zbiera ją do podziału)
	var/obj/item/assembly/signaler/anomaly/transfusion/blood_core = allocate(/obj/item/assembly/signaler/anomaly/transfusion, run_loc_floor_bottom_left)
	var/mob/living/basic/anomalite/bleeder = blood_core.create_anomalite(run_loc_floor_bottom_left)
	victim.blood_volume = BLOOD_VOLUME_NORMAL * 2
	TEST_ASSERT(!bleeder.anomalite_power(victim), "Transfusion worked on someone with more blood than normal")
	TEST_ASSERT_EQUAL(victim.blood_volume, BLOOD_VOLUME_NORMAL * 2, "Transfusion cut down a surplus of blood")
	victim.blood_volume = BLOOD_VOLUME_NORMAL - 100
	TEST_ASSERT(bleeder.anomalite_power(victim), "Transfusion did not work on someone low on blood")
	TEST_ASSERT_EQUAL(victim.blood_volume, BLOOD_VOLUME_NORMAL - 60, "Transfusion did not add 40 blood")
	qdel(bleeder)

/// AQUILA - NAUKA C (BIO8): skan trzech gatunków odblokowuje neuromod fotoregeneracji, który leczy w świetle
/datum/unit_test/aquila_psychotronics

/datum/unit_test/aquila_psychotronics/Run()
	var/datum/techweb/web = allocate(/datum/techweb)
	var/list/species = list(/mob/living/basic/pet/dog/corgi, /mob/living/basic/mouse, /mob/living/basic/pet/cat)
	for(var/creature_type in species)
		var/mob/living/creature = allocate(creature_type, run_loc_floor_bottom_left)
		TEST_ASSERT(!web.isDesignResearchedID("neuromod_photoregen"), "Neuromod design unlocked before three species were scanned")
		TEST_ASSERT(web.record_psychotronic_scan(creature), "Scan of [creature_type] was not recorded")
	TEST_ASSERT(web.isDesignResearchedID("neuromod_photoregen"), "Three scanned species did not unlock the photoregeneration neuromod")
	var/mob/living/basic/pet/cat/again = allocate(/mob/living/basic/pet/cat, run_loc_floor_bottom_left)
	TEST_ASSERT(!web.record_psychotronic_scan(again), "The same species was recorded twice")

	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/neuromod/photoregen/mod = allocate(/obj/item/neuromod/photoregen, run_loc_floor_bottom_left)
	TEST_ASSERT(mod.apply_neuromod(patient), "Photoregeneration neuromod did not apply")
	TEST_ASSERT(patient.has_status_effect(/datum/status_effect/neuromod_photoregen), "Photoregeneration neuromod gave no effect")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C: regresje z przeglądu high aq33/AquilaStation#748 (raport/nauka_12_review_c.md): mignięcie nie przechodzi
/// przez okna, rozproszenie nie liczy klikniętego moba dwa razy, przyciągnięcie bierze tylko z podłogi, drugie rzucenie w trakcie
/// rzucania nic nie robi, pancerz gaśnie przy tłumieniu, przesterowanie nie psuje nowego gatunku, tłumik zabiera gen
/datum/unit_test/aquila_psionics_review_high

/datum/unit_test/aquila_psionics_review_high/Run()
	var/mob/living/carbon/human/psion = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	psion.give_psionic_potential()
	psion.psi_rank = 3

	// mignięcie zatrzymuje się na oknie (i śluzie), a bez przeszkody nadal skacze
	var/turf/start = get_turf(psion)
	var/obj/structure/window/reinforced/fulltile/glass = allocate(/obj/structure/window/reinforced/fulltile, get_step(start, EAST))
	var/datum/action/cooldown/spell/psionic/shift/blink = new(psion)
	blink.Grant(psion)
	psion.setDir(EAST)
	blink.cast(psion)
	TEST_ASSERT_EQUAL(get_turf(psion), start, "Psionic shift passed through a closed window")
	qdel(glass)
	var/obj/structure/window/reinforced/thin = allocate(/obj/structure/window/reinforced, start)
	thin.setDir(EAST)
	blink.cast(psion)
	TEST_ASSERT_EQUAL(get_turf(psion), start, "Psionic shift passed through a directional window on the edge of its own tile")
	qdel(thin)
	blink.cast(psion)
	TEST_ASSERT(get_turf(psion) != start, "Test setup: psionic shift does not move the psion without an obstacle")
	qdel(blink)
	psion.forceMove(start)

	// rozproszenie: kliknięty stwór dostaje 40 obrażeń raz, nie dwa razy
	var/mob/living/basic/psionic_construct/summon = allocate(/mob/living/basic/psionic_construct, get_step(start, NORTH))
	summon.maxHealth = 200
	summon.health = 200
	var/datum/action/cooldown/spell/psionic/dispel/dispel = new(psion)
	dispel.Grant(psion)
	dispel.cast(summon)
	TEST_ASSERT_EQUAL(summon.health, 160, "Dispel hit the clicked summon more than once")
	qdel(dispel)

	// przyciągnięcie nie wyjmuje przedmiotu z pojemnika
	var/datum/action/cooldown/spell/psionic/pull/pull = new(psion)
	pull.Grant(psion)
	var/obj/item/storage/box/box = allocate(/obj/item/storage/box, get_step(start, NORTHEAST))
	var/obj/item/toy/crayon/red/inside = new(box)
	TEST_ASSERT(!pull.is_valid_target(inside), "Psionic pull can take an item out of a container")
	qdel(pull)

	// drugie rzucenie w trakcie pierwszego (okno wyboru, do_after) nic nie robi
	var/datum/action/cooldown/spell/psionic/psionic_regeneration/regen = new(psion)
	regen.Grant(psion)
	INVOKE_ASYNC(regen, TYPE_PROC_REF(/datum/action/cooldown/spell, PreActivate), psion) // pierwsze rzucenie śpi w do_after skupienia
	TEST_ASSERT(regen.psi_casting, "Test setup: the first psionic regeneration is not waiting in its do_after")
	TEST_ASSERT(!regen.PreActivate(psion), "A psionic power can be cast again while its first cast is still running")
	psion.forceMove(get_step(start, EAST)) // ruch przerywa pierwsze skupienie przy następnym ticku (psion zostaje na nowym kaflu)
	qdel(regen)

	// pancerz psioniczny gaśnie przy tłumieniu mocy
	psion.apply_status_effect(/datum/status_effect/psionic_armor)
	var/datum/status_effect/psionic_armor/armor = psion.has_status_effect(/datum/status_effect/psionic_armor)
	TEST_ASSERT(armor, "Test setup: the psionic armor did not apply")
	ADD_TRAIT(psion, TRAIT_PSIONIC_SUPPRESSED, "aquila_test")
	armor.tick()
	REMOVE_TRAIT(psion, TRAIT_PSIONIC_SUPPRESSED, "aquila_test")
	TEST_ASSERT(!psion.has_status_effect(/datum/status_effect/psionic_armor), "The psionic armor stays on while powers are suppressed")

	// przesterowanie: zmiana gatunku w trakcie nie zostawia nowemu gatunkowi kary do ciosów
	var/mob/living/carbon/human/brawler = allocate(/mob/living/carbon/human, get_step(start, NORTHEAST))
	brawler.apply_status_effect(/datum/status_effect/psionic_overdrive)
	brawler.set_species(/datum/species/lizard)
	var/new_punch = brawler.dna.species.punchdamage
	brawler.remove_status_effect(/datum/status_effect/psionic_overdrive)
	TEST_ASSERT_EQUAL(brawler.dna.species.punchdamage, new_punch, "Overdrive took its punch bonus away from the new species")

	// tłumik psioniczny zabiera gen wylosowany przed nadaniem quirków
	var/mob/living/carbon/human/dampened = allocate(/mob/living/carbon/human, get_step(start, NORTHEAST))
	TEST_ASSERT(dampened.give_psionic_potential(), "Test setup: could not give the potential gene")
	dampened.add_quirk(/datum/quirk/psionic_dampener)
	TEST_ASSERT(!dampened.has_psionic_potential(), "The psionic dampener quirk kept the potential gene rolled before it")

/// AQUILA - NAUKA C: sondy migotania dzielą się punktami, forma ryby kończy się bez akcji narządu, macka-iniektor nie kończy
/// wstrzyknięcia po rozpadzie (raport/nauka_12_review_c.md)
/datum/unit_test/aquila_nauka_c_review_high
	var/old_glimmer

/datum/unit_test/aquila_nauka_c_review_high/Destroy()
	if(!isnull(old_glimmer))
		SSpsionics.adjust_glimmer(old_glimmer - SSpsionics.glimmer, null)
	return ..()

/datum/unit_test/aquila_nauka_c_review_high/Run()
	old_glimmer = SSpsionics.glimmer

	// dwie sondy dają razem tyle punktów co jedna
	var/obj/machinery/psionic_prober/first = allocate(/obj/machinery/psionic_prober)
	first.set_machine_stat(NONE)
	var/points_before = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC]
	first.process(10)
	var/single = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] - points_before
	SSpsionics.adjust_glimmer(old_glimmer - SSpsionics.glimmer, null)
	var/obj/machinery/psionic_prober/second = allocate(/obj/machinery/psionic_prober)
	second.set_machine_stat(NONE)
	points_before = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC]
	first.process(10)
	second.process(10)
	var/both = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] - points_before
	TEST_ASSERT(single > 0, "Test setup: a glimmer prober gave no points")
	TEST_ASSERT(abs(both - single) < 1, "Two glimmer probers gave [both] points where one gave [single]")

	// forma ryby kończy się sama, także gdy akcja narządu zniknęła w trakcie
	var/mob/living/carbon/human/fish = allocate(/mob/living/carbon/human)
	var/old_brute_mod = fish.physiology.brute_mod
	var/datum/action/cooldown/mob_cooldown/xeno_organ/fish_form/form = new(fish)
	form.Grant(fish)
	TEST_ASSERT(form.Activate(fish), "Test setup: the fish form did not activate")
	TEST_ASSERT(fish.has_status_effect(/datum/status_effect/xeno_fish_form), "The fish form is not a status effect that ends on its own")
	TEST_ASSERT(HAS_TRAIT(fish, TRAIT_SPACEWALK), "The fish form did not give space movement")
	qdel(form)
	var/datum/action/cooldown/mob_cooldown/xeno_organ/fish_form/second_form = new(fish)
	second_form.Grant(fish)
	TEST_ASSERT(!second_form.Activate(fish), "A second fish form stacked on the first one")
	qdel(second_form)
	fish.remove_status_effect(/datum/status_effect/xeno_fish_form)
	TEST_ASSERT_EQUAL(fish.physiology.brute_mod, old_brute_mod, "The fish form did not restore the brute modifier")
	TEST_ASSERT(!HAS_TRAIT(fish, TRAIT_SPACEWALK), "The fish form left space movement behind")

	// macka-iniektor, która się rozpadła w trakcie wbijania, nie kończy wstrzyknięcia
	var/mob/living/carbon/human/donor = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human)
	donor.AddComponent(/datum/component/nanites, 500)
	var/datum/component/nanites/nanos = donor.GetComponent(/datum/component/nanites)
	var/obj/item/nanite_injection_tentacle/tentacle = allocate(/obj/item/nanite_injection_tentacle)
	qdel(tentacle)
	TEST_ASSERT(!tentacle.transfer_nanites(patient, donor, nanos, FALSE), "A dissolved nanite tentacle still finished the injection")
	TEST_ASSERT_EQUAL(nanos.nanite_volume, 500, "A dissolved nanite tentacle took the donor's nanites")
	TEST_ASSERT(!patient.GetComponent(/datum/component/nanites), "A dissolved nanite tentacle gave the patient nanites")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

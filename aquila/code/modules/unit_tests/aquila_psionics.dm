// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C (PSI1, PSI2): uraz budzi tylko istniejący gen potencjału, limit 3 prób i 3 mocy, folia blokuje moce,
/// implant lojalności nie, przebudzenie podnosi migotanie, prekognicja zapamiętuje przewidziany event
/datum/unit_test/aquila_psionics

/datum/unit_test/aquila_psionics/Run()
	// bez genu uraz nic nie daje
	var/mob/living/carbon/human/mundane = allocate(/mob/living/carbon/human)
	TEST_ASSERT(!mundane.has_psionic_potential(), "A fresh human already has the psionic potential gene")
	TEST_ASSERT(!mundane.psionic_trauma_trigger("test", 100), "A trauma awakened a human without the potential gene")
	TEST_ASSERT_EQUAL(mundane.psi_rank, 0, "A human without the gene got a psionic rank")
	TEST_ASSERT_EQUAL(mundane.psi_trauma_attempts, 0, "A human without the gene used up an awakening attempt")

	// z genem uraz budzi: ranga, moc, trwała trauma, migotanie
	var/mob/living/carbon/human/psion = allocate(/mob/living/carbon/human)
	TEST_ASSERT(psion.give_psionic_potential(), "Could not write the psionic potential gene into a genome")
	TEST_ASSERT(psion.has_psionic_potential(), "The potential gene is not in the genome after writing it")
	TEST_ASSERT_EQUAL(length(psion.dna.mutation_index), length(mundane.dna.mutation_index), "Writing the gene changed the number of genome blocks")
	var/glimmer_before = SSpsionics.glimmer
	TEST_ASSERT(psion.psionic_trauma_trigger("test", 100), "A certain trauma did not awaken a gene carrier")
	TEST_ASSERT(psion.psi_rank >= 2, "The awakened psion has no rank")
	TEST_ASSERT_EQUAL(length(psion.psi_powers), 1, "The first awakening did not give exactly one power")
	TEST_ASSERT(SSpsionics.glimmer > glimmer_before || glimmer_before >= GLIMMER_MAX, "The awakening did not raise the glimmer")
	TEST_ASSERT(psion.has_trauma_type(/datum/brain_trauma/severe, TRAUMA_RESILIENCE_SURGERY), "A successful awakening left no lasting trauma")

	// blokada po sukcesie i limit 3 prób na rundę
	TEST_ASSERT(!psion.psionic_trauma_trigger("test", 100), "A second trauma awakened during the cooldown")
	COOLDOWN_RESET(psion, psi_next_attempt)
	psion.psi_trauma_attempts = PSI_MAX_TRAUMA_ATTEMPTS
	TEST_ASSERT(!psion.psionic_trauma_trigger("test", 100), "A trauma awakened after the round limit of attempts")

	// najwyżej 3 moce
	for(var/i in 1 to 6)
		psion.psionic_awaken("test")
	TEST_ASSERT_EQUAL(length(psion.psi_powers), PSI_MAX_POWERS, "Repeated awakenings did not stop at the power limit")
	TEST_ASSERT(psion.psi_rank <= PSI_MAX_RANK, "The rank went over the maximum")

	// folia blokuje moce, implant lojalności nie (D38)
	var/datum/action/cooldown/spell/psionic/power = new /datum/action/cooldown/spell/psionic/psionic_radar(psion)
	power.Grant(psion)
	TEST_ASSERT(power.can_cast_spell(FALSE), "An awakened psion cannot use a power")
	var/obj/item/implant/mindshield/implant = new(psion)
	implant.implant(psion, null, TRUE)
	TEST_ASSERT(!psion.psionic_shielded(), "The loyalty implant shields from psionics")
	TEST_ASSERT(power.can_cast_spell(FALSE), "The loyalty implant blocks psionic powers")
	var/obj/item/clothing/head/foilhat/foil = allocate(/obj/item/clothing/head/foilhat)
	psion.equip_to_slot_if_possible(foil, ITEM_SLOT_HEAD)
	TEST_ASSERT(psion.psionic_shielded(), "A foil hat does not shield from psionics")
	TEST_ASSERT(!power.can_cast_spell(FALSE), "A psion with a foil hat can still use powers")
	qdel(power)

	// prekognicja: wizja zapamiętuje event, który pójdzie jako następny
	var/datum/round_event_control/old_foreseen = SSevents.foreseen_event
	SSevents.foreseen_event = null
	var/datum/round_event_control/foreseen = SSevents.foresee_next_event()
	if(foreseen)
		TEST_ASSERT_EQUAL(SSevents.foresee_next_event(), foreseen, "A second vision foresaw a different event")
	SSevents.foreseen_event = old_foreseen

/// AQUILA - NAUKA C (PSI1): każda moc ma dziedzinę i nazwę, 6 mocy jest tylko dla antagonistów i załoga ich nie losuje,
/// naprawa ciała leczy, wyssanie ucisza moce celu, zerwanie zabiera gen bez psucia genomu
/datum/unit_test/aquila_psionic_powers

/datum/unit_test/aquila_psionic_powers/Run()
	var/antag_powers = 0
	for(var/datum/action/cooldown/spell/psionic/power_path as anything in subtypesof(/datum/action/cooldown/spell/psionic))
		TEST_ASSERT(initial(power_path.psi_domain), "[power_path] has no psionic domain")
		TEST_ASSERT(initial(power_path.name) != "Moc psioniczna", "[power_path] has no name of its own")
		if(initial(power_path.psi_antag_only))
			antag_powers++
			TEST_ASSERT(!(power_path in GLOB.psionic_power_domains), "The antagonist-only power [power_path] is in the crew pool")
			TEST_ASSERT(power_path in GLOB.psionic_antag_power_domains, "The antagonist-only power [power_path] is not in the antagonist pool")
	TEST_ASSERT_EQUAL(antag_powers, 6, "Wrong number of antagonist-only psionic powers")

	var/mob/living/carbon/human/healer = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human)
	healer.give_psionic_potential()
	healer.psi_rank = 3
	for(var/i in 1 to 20)
		TEST_ASSERT(!(healer.pick_psionic_power() in GLOB.psionic_antag_power_domains), "A crew psion rolled an antagonist-only power")

	// naprawa ciała leczy rany osoby obok
	patient.adjustBruteLoss(30)
	var/datum/action/cooldown/spell/psionic/mend/mend = new(healer)
	mend.Grant(healer)
	mend.Activate(patient)
	TEST_ASSERT(patient.getBruteLoss() < 30, "Body mending did not heal the patient")
	qdel(mend)

	// wyssanie ucisza moce przebudzonego celu
	patient.give_psionic_potential()
	patient.psi_rank = 2
	var/datum/action/cooldown/spell/psionic/psionic_radar/victim_power = new(patient)
	victim_power.Grant(patient)
	TEST_ASSERT(victim_power.can_cast_spell(FALSE), "An awakened psion cannot use a power before the drain")
	var/datum/action/cooldown/spell/psionic/psi_drain/drain = new(healer)
	drain.Grant(healer)
	drain.Activate(patient)
	TEST_ASSERT(!victim_power.can_cast_spell(FALSE), "A drained psion can still use powers")
	qdel(drain)
	qdel(victim_power)

	// zerwanie zabiera gen, a genom zostaje tej samej długości
	var/blocks = length(patient.dna.mutation_index)
	patient.remove_psionic_potential()
	TEST_ASSERT(!patient.has_psionic_potential(), "Sundering left the potential gene")
	TEST_ASSERT_EQUAL(length(patient.dna.mutation_index), blocks, "Sundering changed the number of genome blocks")

/// AQUILA - NAUKA C (PSI3–PSI5, PSI7): migotanie w granicach, cisza mocy ucisza psioników, sonda daje punkty i podnosi
/// migotanie, drenaż je obniża, toksyna łamiąca umysł odbiera moce, olej lotofagów losuje tyle samo mocy od nowa,
/// tłumik psioniczny chroni
/datum/unit_test/aquila_glimmer

/datum/unit_test/aquila_glimmer/Run()
	var/old_glimmer = SSpsionics.glimmer
	SSpsionics.adjust_glimmer(-GLIMMER_MAX * 2, null)
	TEST_ASSERT_EQUAL(SSpsionics.glimmer, 0, "The glimmer went below zero")
	SSpsionics.adjust_glimmer(GLIMMER_MAX * 2, null)
	TEST_ASSERT_EQUAL(SSpsionics.glimmer, GLIMMER_MAX, "The glimmer went over the maximum")

	// cisza mocy
	var/mob/living/carbon/human/psion = allocate(/mob/living/carbon/human)
	psion.give_psionic_potential()
	psion.psionic_awaken("test")
	psion.psionic_awaken("test")
	var/datum/action/cooldown/spell/psionic/psionic_radar/power = new(psion)
	power.Grant(psion)
	SSpsionics.adjust_glimmer(-GLIMMER_MAX, null)
	SSpsionics.adjust_glimmer(500, null)
	TEST_ASSERT_EQUAL(SSpsionics.run_noosphere_event("cisza mocy"), "cisza mocy", "The forced noosphere event did not run")
	TEST_ASSERT(SSpsionics.glimmer < 500, "The noosphere event did not lower the glimmer")
	TEST_ASSERT(!power.can_cast_spell(FALSE), "A psion can use powers during the noosphere silence")
	REMOVE_TRAIT(psion, TRAIT_PSIONIC_SUPPRESSED, "noosphere_silence")
	qdel(power)

	// sonda i drenaż
	var/obj/machinery/psionic_prober/prober = allocate(/obj/machinery/psionic_prober)
	prober.set_machine_stat(NONE)
	var/points_before = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC]
	var/glimmer_before = SSpsionics.glimmer
	prober.process(20)
	TEST_ASSERT(SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] > points_before, "The glimmer prober gave no research points")
	TEST_ASSERT_EQUAL(SSpsionics.glimmer, glimmer_before + 2, "The glimmer prober did not raise the glimmer by 1 per 10 s")
	var/obj/machinery/psionic_drain/drain = allocate(/obj/machinery/psionic_drain)
	drain.set_machine_stat(NONE)
	drain.process(30)
	TEST_ASSERT_EQUAL(SSpsionics.glimmer, glimmer_before - 1, "The glimmer drain did not lower the glimmer by 1 per 10 s")

	// olej lotofagów losuje tyle samo mocy od nowa
	var/powers_before = length(psion.psi_powers)
	TEST_ASSERT(lotophagoi_effect(psion), "Lotophagoi oil did nothing to an awakened psion")
	TEST_ASSERT_EQUAL(length(psion.psi_powers), powers_before, "Lotophagoi oil changed the number of powers")
	var/mob/living/carbon/human/sleeper = allocate(/mob/living/carbon/human)
	sleeper.give_psionic_potential()
	TEST_ASSERT(lotophagoi_effect(sleeper) && sleeper.psi_rank >= 2, "Lotophagoi oil did not awaken a dormant carrier")

	// toksyna łamiąca umysł odbiera moce, gen zostaje
	psion.reagents.add_reagent(/datum/reagent/toxin/mindbreaker, 10)
	var/datum/reagent/toxin/mindbreaker/toxin = psion.reagents.has_reagent(/datum/reagent/toxin/mindbreaker)
	toxin.on_mob_life(psion)
	TEST_ASSERT(!length(psion.psi_powers), "Mindbreaker toxin did not remove psionic powers")
	TEST_ASSERT(psion.has_psionic_potential(), "Mindbreaker toxin removed the potential gene")

	// tłumik psioniczny
	var/mob/living/carbon/human/dampened = allocate(/mob/living/carbon/human)
	dampened.add_quirk(/datum/quirk/psionic_dampener)
	TEST_ASSERT(dampened.psionic_shielded(), "The psionic dampener quirk does not shield")
	TEST_ASSERT(!dampened.give_psionic_potential(), "A psionic dampener got the potential gene")

	SSpsionics.adjust_glimmer(old_glimmer - SSpsionics.glimmer, null)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

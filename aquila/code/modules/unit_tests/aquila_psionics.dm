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

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

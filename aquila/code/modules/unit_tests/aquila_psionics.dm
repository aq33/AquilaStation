// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C (PSI1, PSI2): uraz budzi tylko istniejący gen potencjału, limit 3 prób i 3 mocy, folia blokuje moce,
/// implant lojalności nie, przebudzenie podnosi migotanie, prekognicja zapamiętuje przewidziany event
/datum/unit_test/aquila_psionics
	/// Migotanie sprzed testu (przebudzenia je podnoszą), przywracane w Destroy, także gdy asercja przerwie test
	var/old_glimmer

/datum/unit_test/aquila_psionics/Destroy()
	if(!isnull(old_glimmer))
		SSpsionics.adjust_glimmer(old_glimmer - SSpsionics.glimmer, null)
	return ..()

/datum/unit_test/aquila_psionics/Run()
	old_glimmer = SSpsionics.glimmer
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
	// losowe przebudzenia mogły dać mutację odporności psionicznej, która osłania z założenia
	if(psion.dna.check_mutation(/datum/mutation/psy_resist))
		psion.dna.remove_mutation(/datum/mutation/psy_resist)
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
	// (losowanie zależy od trybu gry i configu, więc test ustawia przewidziany event sam i zawsze coś sprawdza)
	var/datum/round_event_control/old_foreseen = SSevents.foreseen_event
	var/datum/round_event_control/foreseen = SSevents.control[1]
	TEST_ASSERT(foreseen, "There are no event controllers to foresee")
	SSevents.foreseen_event = foreseen
	var/datum/round_event_control/second_vision = SSevents.foresee_next_event()
	SSevents.foreseen_event = old_foreseen // przed asercją, żeby porażka nie zostawiła przewidzianego eventu kolejnym testom
	TEST_ASSERT_EQUAL(second_vision, foreseen, "A second vision foresaw a different event")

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
	/// Migotanie sprzed testu, przywracane w Destroy, także gdy asercja przerwie test
	var/old_glimmer

/datum/unit_test/aquila_glimmer/Destroy()
	if(!isnull(old_glimmer))
		SSpsionics.adjust_glimmer(old_glimmer - SSpsionics.glimmer, null)
	return ..()

/datum/unit_test/aquila_glimmer/Run()
	old_glimmer = SSpsionics.glimmer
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

/// AQUILA - NAUKA C: regresje z review aq33/AquilaStation#748: pocisk psioniczny omija osłoniętego na klikniętym kaflu,
/// rzut psychokinetyczny rani tylko trafieniem, przyciągnięcie nie łapie przedmiotu w locie, zniewolenie tylko ofiary po oczekiwaniu
/// (nie po przeniesieniu chwytu, nie przy tłumieniu, nie przez osłonę), pancerz znika razem z mocami,
/// samookaleczenie blokuje tylko świeży uraz, cisza noosfery ucisza moc z mutacji, odporność psioniczna z losowania nie blokuje własnych mocy, quirk Telepata nie zabiera cudzej telepatii,
/// kolejne Wyssanie trwa swój pełny czas, event noosfery respektuje limit wystąpień, raport skryby nie przepada, osobliwość trwa 10 s
/datum/unit_test/aquila_psionics_review

/datum/unit_test/aquila_psionics_review/Run()
	var/mob/living/carbon/human/psion = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(get_step(run_loc_floor_bottom_left, EAST), EAST))
	psion.give_psionic_potential()
	psion.psi_rank = 3

	// pocisk psioniczny rozprasza się na osłoniętym umyśle, także gdy celem był kafel
	var/obj/item/projectile/psionic_bolt/bolt = allocate(/obj/item/projectile/psionic_bolt)
	TEST_ASSERT(bolt.prehit_pierce(victim) != PROJECTILE_DELETE_WITHOUT_HITTING, "The psionic bolt does not hit an unshielded person")
	ADD_TRAIT(victim, TRAIT_PSY_RESIST, "aquila_test")
	TEST_ASSERT_EQUAL(bolt.prehit_pierce(victim), PROJECTILE_DELETE_WITHOUT_HITTING, "The psionic bolt hit a shielded person")
	REMOVE_TRAIT(victim, TRAIT_PSY_RESIST, "aquila_test")

	// rzut psychokinetyczny: szyba zatrzymuje przedmiot, więc cel nie dostaje obrażeń, a throwforce wraca po lądowaniu
	allocate(/obj/structure/window/reinforced/fulltile, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)
	psion.put_in_active_hand(toolbox)
	var/old_force = toolbox.throwforce
	var/datum/action/cooldown/spell/psionic/kinetic_throw/hurl = new(psion)
	hurl.Grant(psion)
	hurl.cast(victim)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 0, "The kinetic throw hurt a target that the item never reached")
	toolbox.throwing?.finalize()
	TEST_ASSERT_EQUAL(toolbox.throwforce, old_force, "The kinetic throw did not restore the item's throw force after landing")
	qdel(hurl)

	// przyciągnięcie nie przejmuje przedmiotu w locie (nowy rzut zgubiłby przywrócenie throwforce poprzedniego)
	var/datum/action/cooldown/spell/psionic/pull/pull = new(psion)
	pull.Grant(psion)
	var/obj/item/flier = allocate(/obj/item/toy/crayon/red, get_step(run_loc_floor_bottom_left, NORTH))
	TEST_ASSERT(pull.is_valid_target(flier), "Psionic pull cannot target an item lying on the floor")
	flier.throw_at(get_ranged_target_turf(flier, NORTH, 5), 5, 1, quickstart = FALSE)
	TEST_ASSERT(flier.throwing, "Test setup: the item is not in flight")
	var/pull_in_flight = pull.is_valid_target(flier)
	flier.throwing?.finalize()
	TEST_ASSERT(!pull_in_flight, "Psionic pull can target an item that is already in flight")
	qdel(pull)

	// zniewolenie: kto nie przeszedł 8 s oczekiwania (np. chwyt zmieniony w trakcie), nie zostaje sługą
	var/mob/living/carbon/human/grabbed = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTH))
	var/mob/living/carbon/human/second_victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTHEAST))
	psion.mind_initialize()
	grabbed.mind_initialize()
	second_victim.mind_initialize()
	psion.start_pulling(grabbed)
	TEST_ASSERT_EQUAL(psion.pulling, grabbed, "Test setup: the psion could not grab the target")
	var/datum/action/cooldown/spell/psionic/enthrall/thrall_power = new(psion)
	thrall_power.Grant(psion)
	thrall_power.cast(grabbed)
	TEST_ASSERT(!grabbed.mind.has_antag_datum(/datum/antagonist/psionic_thrall), "Enthralling worked on someone who did not go through the wait")
	// oczekiwanie przeszła ofiara A, potem chwyt przeszedł na ofiarę B: B nie zostaje sługą (A też nie, bo już jej nie trzymamy)
	TEST_ASSERT(thrall_power.still_holding(grabbed), "The enthrall wait breaks while the psion still holds the victim")
	thrall_power.enthrall_target = WEAKREF(grabbed)
	psion.start_pulling(second_victim)
	TEST_ASSERT_EQUAL(psion.pulling, second_victim, "Test setup: the psion could not move the grab to the second victim")
	TEST_ASSERT(!thrall_power.still_holding(grabbed), "The enthrall wait goes on after the grab moved to someone else")
	thrall_power.cast(second_victim)
	TEST_ASSERT(!second_victim.mind.has_antag_datum(/datum/antagonist/psionic_thrall), "Enthralling worked on victim B grabbed after victim A went through the wait")
	TEST_ASSERT(!grabbed.mind.has_antag_datum(/datum/antagonist/psionic_thrall), "Enthralling worked on victim A after the grab moved to victim B")
	psion.start_pulling(grabbed)
	TEST_ASSERT_EQUAL(psion.pulling, grabbed, "Test setup: the psion could not grab the first victim again")
	// tłumienie mocy w trakcie oczekiwania przerywa je
	ADD_TRAIT(psion, TRAIT_PSIONIC_SUPPRESSED, "aquila_test")
	var/holding_while_suppressed = thrall_power.still_holding(grabbed)
	REMOVE_TRAIT(psion, TRAIT_PSIONIC_SUPPRESSED, "aquila_test")
	TEST_ASSERT(!holding_while_suppressed, "The enthrall wait goes on while the psion's powers are suppressed")
	// osłona założona przez ofiarę w trakcie oczekiwania chroni ją przed zniewoleniem
	ADD_TRAIT(grabbed, TRAIT_PSY_RESIST, "aquila_test")
	thrall_power.enthrall_target = WEAKREF(grabbed)
	thrall_power.cast(grabbed)
	REMOVE_TRAIT(grabbed, TRAIT_PSY_RESIST, "aquila_test")
	TEST_ASSERT(!grabbed.mind.has_antag_datum(/datum/antagonist/psionic_thrall), "Enthralling worked on a victim who got psionic shielding during the wait")
	thrall_power.enthrall_target = WEAKREF(grabbed)
	thrall_power.cast(grabbed)
	TEST_ASSERT(grabbed.mind.has_antag_datum(/datum/antagonist/psionic_thrall), "Enthralling did not work on the target that went through the wait")
	grabbed.mind.remove_antag_datum(/datum/antagonist/psionic_thrall)
	psion.stop_pulling()
	qdel(thrall_power)

	// pancerz psioniczny znika razem z mocami
	var/mob/living/carbon/human/armored = allocate(/mob/living/carbon/human)
	armored.give_psionic_potential()
	armored.psi_rank = 2
	var/brute_mod = armored.physiology.brute_mod
	TEST_ASSERT(armored.add_psionic_power(/datum/action/cooldown/spell/psionic/psi_armor), "Could not give the psionic armor power")
	armored.apply_status_effect(/datum/status_effect/psionic_armor)
	armored.remove_psionic_powers()
	TEST_ASSERT(!armored.has_status_effect(/datum/status_effect/psionic_armor), "The psionic armor stayed after losing the power")
	TEST_ASSERT(abs(armored.physiology.brute_mod - brute_mod) < 0.01, "Losing the psionic armor power did not restore damage resistance")

	// samookaleczenie blokuje tylko świeży uraz, nie każdy późniejszy
	var/mob/living/carbon/human/self_harmer = allocate(/mob/living/carbon/human)
	self_harmer.give_psionic_potential()
	self_harmer.key = "aqtestpsiselfharm"
	self_harmer.lastattackerckey = self_harmer.ckey
	self_harmer.last_attacked_time = world.time
	self_harmer.psionic_trauma_trigger("test", 0)
	TEST_ASSERT_EQUAL(self_harmer.psi_trauma_attempts, 0, "A fresh self-inflicted injury counted as an awakening attempt")
	self_harmer.last_attacked_time = world.time - PSI_SELF_HARM_WINDOW - 1
	self_harmer.psionic_trauma_trigger("test", 0)
	TEST_ASSERT_EQUAL(self_harmer.psi_trauma_attempts, 1, "An old self-inflicted attack still blocks awakening from a later injury")
	self_harmer.key = null

	// cisza noosfery ucisza też moc z mutacji (telepatię)
	var/mob/living/carbon/human/telepath = allocate(/mob/living/carbon/human)
	telepath.give_psionic_potential()
	telepath.psi_rank = 2
	TEST_ASSERT(telepath.add_psionic_power(/datum/mutation/telepathy), "Could not give telepathy as a psionic power")
	var/obj/effect/proc_holder/spell/targeted/telepathy/whisper = locate() in telepath.mob_spell_list
	TEST_ASSERT(whisper, "Psionic telepathy gave no spell")
	ADD_TRAIT(telepath, TRAIT_PSIONIC_SUPPRESSED, "aquila_test")
	TEST_ASSERT(!whisper.cast_check(TRUE, telepath), "Telepathy from a psionic mutation works during the noosphere silence")
	REMOVE_TRAIT(telepath, TRAIT_PSIONIC_SUPPRESSED, "aquila_test")

	// odporność psioniczna wylosowana jako moc osłania przed cudzymi mocami, ale nie blokuje własnych
	var/mob/living/carbon/human/resistant = allocate(/mob/living/carbon/human)
	resistant.give_psionic_potential()
	resistant.psi_rank = 2
	TEST_ASSERT(resistant.add_psionic_power(/datum/mutation/psy_resist), "Could not give psionic resistance as a psionic power")
	TEST_ASSERT(resistant.psionic_shielded(), "Psionic resistance from a psionic power does not shield from other psions")
	var/datum/action/cooldown/spell/psionic/psionic_radar/resistant_power = new(resistant)
	resistant_power.Grant(resistant)
	TEST_ASSERT(resistant_power.can_cast_spell(FALSE), "Psionic resistance rolled as a power blocks the psion's own powers")
	qdel(resistant_power)

	// quirk Telepata nie zabiera telepatii z innego źródła
	var/mob/living/carbon/human/born_telepath = allocate(/mob/living/carbon/human)
	born_telepath.dna.add_mutation(/datum/mutation/telepathy, MUT_OTHER)
	born_telepath.add_quirk(/datum/quirk/psionic_telepath)
	born_telepath.remove_quirk(/datum/quirk/psionic_telepath)
	TEST_ASSERT(born_telepath.dna.check_mutation(/datum/mutation/telepathy), "Removing the Telepath quirk took away telepathy from another source")

	// timer pierwszego Wyssania nie kończy tłumienia z drugiego
	var/mob/living/carbon/human/drained = allocate(/mob/living/carbon/human)
	drained.give_psionic_potential()
	drained.psi_rank = 2
	var/datum/action/cooldown/spell/psionic/psi_drain/drain = new(psion)
	drain.Grant(psion)
	drain.cast(drained)
	drain.cast(drained)
	REMOVE_TRAIT(drained, TRAIT_PSIONIC_SUPPRESSED, "[REF(drain)]_1")
	TEST_ASSERT(HAS_TRAIT(drained, TRAIT_PSIONIC_SUPPRESSED), "The first drain's timer ended the suppression of the second drain")
	qdel(drain)

	// event noosfery respektuje limit wystąpień (zjawa najwyżej raz na rundę)
	var/datum/round_event_control/revenant/revenant_control = locate() in SSevents.control
	TEST_ASSERT(revenant_control, "There is no revenant event controller")
	var/old_occurrences = revenant_control.occurrences
	revenant_control.occurrences = revenant_control.max_occurrences
	var/revenant_ran = SSpsionics.run_existing_event(/datum/round_event_control/revenant)
	revenant_control.occurrences = old_occurrences // przed asercją, żeby porażka nie zostawiła licznika kolejnym testom
	TEST_ASSERT(!revenant_ran, "A noosphere event ran the revenant over its occurrence limit")

	// bez skryby raport nie przepada (poziom nie zostaje zapisany jako ogłoszony)
	var/old_tier = SSpsionics.last_announced_tier
	var/list/old_scribes = GLOB.noosphere_scribes.Copy()
	GLOB.noosphere_scribes.Cut()
	SSpsionics.last_announced_tier = null
	SSpsionics.scribe_check()
	var/tier_after_check = SSpsionics.last_announced_tier
	GLOB.noosphere_scribes += old_scribes // przed asercją, żeby porażka nie zostawiła pustego rejestru skrybów
	SSpsionics.last_announced_tier = old_tier
	TEST_ASSERT(isnull(tier_after_check), "The scribe report was used up with no scribe to announce it")

	// osobliwość trwa 10 sekund niezależnie od tempa SSobj (wywołania co 2 s): po 8 s działa, w 10. sekundzie znika
	var/obj/effect/psionic_singularity/vortex = new(run_loc_floor_bottom_left, psion)
	for(var/i in 1 to 4)
		vortex.process(2)
	TEST_ASSERT(!QDELETED(vortex), "The psionic singularity vanished before 10 seconds")
	vortex.process(2)
	TEST_ASSERT(QDELETED(vortex), "The psionic singularity still works at 10 seconds")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

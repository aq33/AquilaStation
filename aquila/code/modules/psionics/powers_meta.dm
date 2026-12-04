// NAUKA C (PSI1): moce z dziedziny „Metapsionika” (wykrywanie, tłumienie, odbieranie). Delta-V, Aurora, Sojourn.
// Tłumienie (osłonę umysłu) daje mutacja odporności psionicznej.

/// Rozproszenie (Delta-V, Dispel): rozprasza rzeczy przywołane i magiczne
/datum/action/cooldown/spell/psionic/dispel
	name = "Rozproszenie"
	desc = "Rozprasza kliknięte rzeczy przywołane i magiczne: ściany sił, sieci, przywołane stwory i duchy-strażników."
	button_icon_state = "summons"
	psi_domain = PSI_DOMAIN_META
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 45 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/dispel/before_cast(atom/cast_on)
	// Osłona celu nie chroni przed rozproszeniem: rozprasza się właśnie magię
	var/old_range = psi_range
	psi_range = 0
	. = ..()
	psi_range = old_range
	if(get_dist(owner, cast_on) > psi_range)
		cast_on.balloon_alert(owner, "za daleko!")
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/psionic/dispel/cast(atom/cast_on)
	. = ..()
	var/static/list/dispellable = typecacheof(list(
		/obj/effect/forcefield,
		/obj/structure/psionic_stasis,
		/obj/effect/psionic_singularity,
		/obj/effect/timestop,
		/mob/living/basic/psionic_construct,
		/mob/living/simple_animal/hostile/construct,
		/mob/living/simple_animal/hostile/guardian,
		/mob/living/basic/anomalite,
		/mob/living/simple_animal/hostile/illusion,
	))
	var/turf/target_turf = get_turf(cast_on)
	var/dispelled = 0
	for(var/atom/movable/thing in target_turf.contents | cast_on) // kliknięty mob jest już w zawartości kafla, nie liczymy go dwa razy
		if(!is_type_in_typecache(thing, dispellable))
			continue
		dispelled++
		if(isliving(thing))
			var/mob/living/summon = thing
			summon.apply_damage(40, BRUTE)
		else
			qdel(thing)
	to_chat(owner, dispelled ? span_notice("Rozpraszasz obce sploty mocy.") : span_warning("Nie ma tu nic do rozproszenia."))

/// Wyssanie (Aurora, Psi-Drain): blokuje moce psionika na 30–60 s i zadaje ból
/datum/action/cooldown/spell/psionic/psi_drain
	name = "Wyssanie"
	desc = "Wysysa z celu moc psioniczną: jego moce milkną na pół minuty albo dłużej, a on czuje ból."
	button_icon_state = "soultap"
	psi_domain = PSI_DOMAIN_META
	psi_range = 7
	cooldown_time = 30 SECONDS
	glimmer_min = 3
	glimmer_max = 8
	/// Licznik rzutów: każdy rzut ma własne źródło cechy, więc timer wcześniejszego nie zdejmuje późniejszego tłumienia
	var/drain_count = 0

/datum/action/cooldown/spell/psionic/psi_drain/cast(mob/living/cast_on)
	. = ..()
	cast_on.adjustStaminaLoss(20)
	var/mob/living/carbon/victim = cast_on
	if(!istype(victim) || victim.psi_rank < 2)
		to_chat(owner, span_warning("[cast_on] nie ma w sobie mocy do wyssania."))
		return
	var/duration = rand(30, 60) SECONDS
	var/source = "[REF(src)]_[++drain_count]"
	ADD_TRAIT(victim, TRAIT_PSIONIC_SUPPRESSED, source)
	addtimer(TRAIT_CALLBACK_REMOVE(victim, TRAIT_PSIONIC_SUPPRESSED, source), duration)
	to_chat(victim, span_userdanger("Ktoś wysysa z ciebie moc! Noosfera milknie."))
	to_chat(owner, span_notice("Wysysasz moc z [victim]."))
	log_combat(owner, victim, "psionically drained")

/// Zerwanie (Aurora, Sunder): trwale niszczy potencjał celu. Tylko dla antagonistów (D74).
/datum/action/cooldown/spell/psionic/sunder
	name = "Zerwanie"
	desc = "Trwale niszczy potencjał psioniczny celu razem z jego mocami."
	button_icon_state = "gib"
	psi_domain = PSI_DOMAIN_META
	psi_antag_only = TRUE
	psi_range = 3
	cooldown_time = 180 SECONDS
	glimmer_min = 15
	glimmer_max = 30

/datum/action/cooldown/spell/psionic/sunder/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/victim = cast_on
	if(!istype(victim) || !victim.has_psionic_potential())
		to_chat(owner, span_warning("W umyśle [cast_on] nie ma czego zerwać."))
		return
	victim.remove_psionic_potential()
	victim.adjustOrganLoss(ORGAN_SLOT_BRAIN, 20)
	to_chat(victim, span_userdanger("Coś w twojej głowie pęka na zawsze. Noosfera cichnie."))
	log_combat(owner, victim, "psionically sundered")

/// Zabiera gen potencjału razem z mocami (moc Zerwanie). Na miejsce genu wchodzi losowa nieszkodliwa sekwencja.
/mob/living/carbon/proc/remove_psionic_potential()
	remove_psionic_powers()
	psi_rank = 0
	psi_domain = null
	if(!has_dna())
		return
	dna.remove_mutation(/datum/mutation/psionic_potential)
	if(!(/datum/mutation/psionic_potential in dna.mutation_index))
		return
	dna.mutation_index -= /datum/mutation/psionic_potential
	dna.default_mutation_genes -= /datum/mutation/psionic_potential
	var/list/fillers = list()
	for(var/datum/mutation/candidate as anything in GLOB.not_good_mutations)
		if(candidate.type != RACEMUT && !(candidate.type in dna.mutation_index))
			fillers += candidate
	if(length(fillers))
		var/datum/mutation/filler = pick(fillers)
		var/sequence = create_sequence(filler.type, FALSE, filler.difficulty)
		dna.mutation_index[filler.type] = sequence
		dna.default_mutation_genes[filler.type] = sequence

/// Odporność na koszmary (Sojourn, Nightmarish Mind): koniec halucynacji i 5 minut odporności na nie
/datum/action/cooldown/spell/psionic/nightmare_ward
	name = "Odporność na koszmary"
	desc = "Usuwa halucynacje i przez 5 minut chroni przed nowymi."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_META
	cooldown_time = 300 SECONDS
	glimmer_min = 2
	glimmer_max = 5

/datum/action/cooldown/spell/psionic/nightmare_ward/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	psion.adjust_hallucinations(-600 SECONDS)
	psion.apply_status_effect(/datum/status_effect/psionic_nightmare_ward)
	to_chat(psion, span_notice("Twój umysł zamyka się przed koszmarami."))

/datum/status_effect/psionic_nightmare_ward
	id = "psionic_nightmare_ward"
	duration = 5 MINUTES
	tick_interval = 2 SECONDS
	alert_type = null

/datum/status_effect/psionic_nightmare_ward/tick()
	owner.adjust_hallucinations(-600 SECONDS)

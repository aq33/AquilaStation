/*
 * NAUKA C (PSI1, PSI2, PSI3): psionika jako warstwa na genetyce (D58).
 * - Gen „Potencjał psioniczny” (/datum/mutation/psionic_potential, poza pulą losową) dostaje przy wejściu do gry ok. 15% załogi
 *   jako uśpioną sekwencję w genomie. Budzi go genetyk (aktywacja sekwencji w konsoli DNA) albo uraz (awakening.dm), ale tylko
 *   u nosiciela genu (D73).
 * - Przebudzenie daje rangę 2–5 i moc z dziedziny; najwyżej 3 moce na postać i 3 próby budzenia urazem na rundę (D72).
 * - Moce to akcje /datum/action/cooldown/spell/psionic (pliki powers_*.dm). 14 mocy, które genetyka już ma (telepatia,
 *   telekineza, pirokineza...), daje istniejąca mutacja, bez dublowania.
 * - Każde użycie mocy podnosi migotanie (SSpsionics), które samo powoli spada.
 * - Folia na głowie i odporność psioniczna chronią przed mocami i blokują własne (D38: implant lojalności nie chroni).
 * Źródła mocy i liczb: Bay, Nebula, Aurora, Sojourn, Nyanotrasen, Delta-V, Neekothing (raport/nauka_07_dane/02).
 */

#define PSI_DOMAIN_TELEPATHY "Telepatia i porozumienie"
#define PSI_DOMAIN_MINDREAD "Odczyt umysłu i jasnowidzenie"
#define PSI_DOMAIN_COERCION "Przymus"
#define PSI_DOMAIN_MIND "Umysł innych"
#define PSI_DOMAIN_KINESIS "Psychokineza"
#define PSI_DOMAIN_TRANSLOCATION "Przemieszczenie"
#define PSI_DOMAIN_ENERGISTICS "Energetyka"
#define PSI_DOMAIN_REDACTION "Redakcja"
#define PSI_DOMAIN_CONSTRUCTS "Konstrukty"
#define PSI_DOMAIN_META "Metapsionika"
#define PSI_DOMAIN_BODY "Ciało i walka"

/// Szansa na gen potencjału przy wejściu do gry
#define PSI_POTENTIAL_CHANCE 15
/// Najwięcej mocy na postać (D72)
#define PSI_MAX_POWERS 3
/// Najwięcej prób budzenia urazem na rundę (D72)
#define PSI_MAX_TRAUMA_ATTEMPTS 3
/// Uraz w tym czasie od ataku zadanego samemu sobie nie budzi (samookaleczenie)
#define PSI_SELF_HARM_WINDOW (10 SECONDS)
#define PSI_MAX_RANK 5

#define GLIMMER_MAX 1000

/// Moce psioniczne nie działają (toksyna łamiąca umysł, cisza noosfery)
#define TRAIT_PSIONIC_SUPPRESSED "psionic_suppressed"

GLOBAL_VAR_INIT(psionics_enabled, TRUE)

/mob/living/carbon
	/// Ranga psioniczna: 0 brak genu albo uśpiony, 2–5 po przebudzeniu
	var/psi_rank = 0
	/// Moce psioniczne (typy akcji albo mutacji)
	var/list/psi_powers
	/// Akcje mocy psionicznych
	var/list/psi_actions
	/// Dziedzina pierwszej mocy (kolejne z tej samej, jeśli się da)
	var/psi_domain
	/// Próby budzenia urazem w tej rundzie
	var/psi_trauma_attempts = 0
	COOLDOWN_DECLARE(psi_next_attempt)

//-- Gen potencjału --//

/datum/mutation/psionic_potential
	name = "Potencjał psioniczny"
	desc = "Uśpiona zdolność umysłu do oddziaływania na noosferę. Aktywacja budzi moc psioniczną."
	quality = POSITIVE
	locked = TRUE
	instability = 0
	difficulty = 12
	can_chromosome = CHROMOSOME_NEVER
	mutadone_proof = TRUE
	text_gain_indication = "<span class='notice'>Coś w twojej głowie otwiera się i zaczyna słyszeć cichy szum cudzych myśli.</span>"

/datum/mutation/psionic_potential/on_acquiring(mob/living/carbon/C)
	. = ..()
	if(.)
		return
	if(C.psi_rank < 2)
		C.psionic_awaken("genetyka")

/// Czy postać ma gen potencjału (uśpiony w sekwencji albo aktywny)
/mob/living/carbon/proc/has_psionic_potential()
	if(!has_dna())
		return FALSE
	return (/datum/mutation/psionic_potential in dna.mutation_index) || dna.check_mutation(/datum/mutation/psionic_potential)

/// Wpisuje gen potencjału w genom w miejsce losowego bloku (uśpiona sekwencja do odkrycia w konsoli DNA)
/mob/living/carbon/proc/give_psionic_potential()
	if(!has_dna() || has_psionic_potential() || HAS_TRAIT(src, TRAIT_PSY_RESIST) || isipc(src))
		return FALSE
	var/list/blocks = dna.mutation_index.Copy() - RACEMUT
	if(!length(blocks))
		return FALSE
	var/replaced = pick(blocks)
	dna.mutation_index -= replaced
	dna.default_mutation_genes -= replaced
	var/sequence = create_sequence(/datum/mutation/psionic_potential, FALSE, 12)
	dna.mutation_index[/datum/mutation/psionic_potential] = sequence
	dna.default_mutation_genes[/datum/mutation/psionic_potential] = sequence
	return TRUE

/// Losowanie genu przy wejściu do gry
/proc/psionic_roll_on_spawn(datum/source, datum/job/job, mob/living/spawned, client/player_client)
	SIGNAL_HANDLER
	if(!GLOB.psionics_enabled || !iscarbon(spawned))
		return
	if(prob(PSI_POTENTIAL_CHANCE))
		var/mob/living/carbon/carbon_spawned = spawned
		carbon_spawned.give_psionic_potential()

//-- Moce --//

/// Moce do wylosowania: typ => dziedzina (budowane z podtypów i listy mutacji, które już mamy)
GLOBAL_LIST_INIT(psionic_power_domains, build_psionic_power_list(FALSE))
/// Moce tylko dla antagonistów (D74)
GLOBAL_LIST_INIT(psionic_antag_power_domains, build_psionic_power_list(TRUE))

/// Istniejące mutacje, które są mocami psionicznymi (bez dublowania, PSI1)
GLOBAL_LIST_INIT(psionic_mutation_powers, list(
	/datum/mutation/telepathy = PSI_DOMAIN_TELEPATHY,
	/datum/mutation/mindreader = PSI_DOMAIN_MINDREAD,
	/datum/mutation/remote_view = PSI_DOMAIN_MINDREAD,
	/datum/mutation/telekinesis = PSI_DOMAIN_KINESIS,
	/datum/mutation/space_adaptation = PSI_DOMAIN_TRANSLOCATION,
	/datum/mutation/cryokinesis/pyrokinesis = PSI_DOMAIN_ENERGISTICS,
	/datum/mutation/cryokinesis = PSI_DOMAIN_ENERGISTICS,
	/datum/mutation/shock = PSI_DOMAIN_ENERGISTICS,
	/datum/mutation/laser_eyes = PSI_DOMAIN_ENERGISTICS,
	/datum/mutation/radiantburst = PSI_DOMAIN_ENERGISTICS,
	/datum/mutation/adaptation/thermal = PSI_DOMAIN_ENERGISTICS,
	/datum/mutation/psy_resist = PSI_DOMAIN_META,
))

/proc/build_psionic_power_list(antag_only)
	var/list/powers = list()
	for(var/datum/action/cooldown/spell/psionic/power as anything in subtypesof(/datum/action/cooldown/spell/psionic))
		if(!initial(power.psi_domain) || initial(power.psi_antag_only) != antag_only)
			continue
		powers[power] = initial(power.psi_domain)
	if(!antag_only)
		for(var/mutation_type in list(/datum/mutation/telepathy, /datum/mutation/mindreader, /datum/mutation/remote_view, /datum/mutation/telekinesis, /datum/mutation/space_adaptation, /datum/mutation/cryokinesis/pyrokinesis, /datum/mutation/cryokinesis, /datum/mutation/shock, /datum/mutation/laser_eyes, /datum/mutation/radiantburst, /datum/mutation/adaptation/thermal, /datum/mutation/psy_resist))
			powers[mutation_type] = "mutacja"
	return powers

/// Czy mob ma ochronę psioniczną (folia, antymagia umysłu, odporność psioniczna). D38: implant lojalności nie chroni.
/mob/proc/psionic_shielded()
	if(HAS_TRAIT(src, TRAIT_PSY_RESIST))
		return TRUE
	return can_block_magic(MAGIC_RESISTANCE_MIND)

/// Daje moc psioniczną (typ akcji albo mutacji). TRUE, gdy dodano.
/mob/living/carbon/proc/add_psionic_power(power_type)
	if(!power_type || (power_type in psi_powers) || length(psi_powers) >= PSI_MAX_POWERS)
		return FALSE
	if(ispath(power_type, /datum/mutation))
		if(!has_dna() || dna.check_mutation(power_type))
			return FALSE
		dna.add_mutation(power_type, MUT_OTHER) // zwraca null także przy sukcesie, więc sprawdzamy wynik
		if(!dna.check_mutation(power_type))
			return FALSE
	else
		var/datum/action/cooldown/spell/psionic/power = new power_type(src)
		power.Grant(src)
		LAZYADD(psi_actions, power)
	LAZYADD(psi_powers, power_type)
	if(!psi_domain)
		if(ispath(power_type, /datum/mutation))
			psi_domain = GLOB.psionic_mutation_powers[power_type]
		else
			var/datum/action/cooldown/spell/psionic/power_path = power_type
			psi_domain = initial(power_path.psi_domain)
	log_game("[key_name(src)] gained the psionic power [power_type]")
	return TRUE

/// Odbiera wszystkie moce (toksyna łamiąca umysł, olej lotofagów). Gen zostaje.
/mob/living/carbon/proc/remove_psionic_powers()
	for(var/power_type in psi_powers)
		if(ispath(power_type, /datum/mutation) && has_dna())
			dna.remove_mutation(power_type)
	for(var/datum/action/power as anything in psi_actions)
		qdel(power)
	var/removed = length(psi_powers)
	psi_powers = null
	psi_actions = null
	return removed

/// Losuje moc: z dziedziny pierwszej mocy, jeśli się da; antagoniści mogą dostać moce tylko dla antagów (D42, D74)
/mob/living/carbon/proc/pick_psionic_power()
	var/list/pool = GLOB.psionic_power_domains.Copy()
	if(mind?.special_role || length(mind?.antag_datums))
		pool |= GLOB.psionic_antag_power_domains
	pool -= psi_powers
	for(var/power_type in pool.Copy())
		if(ispath(power_type, /datum/mutation) && has_dna() && dna.check_mutation(power_type))
			pool -= power_type
	if(!length(pool))
		return null
	if(psi_domain)
		var/list/same_domain = list()
		for(var/power_type in pool)
			var/domain = ispath(power_type, /datum/mutation) ? GLOB.psionic_mutation_powers[power_type] : pool[power_type]
			if(domain == psi_domain)
				same_domain += power_type
		if(length(same_domain))
			return pick(same_domain)
	return pick(pool)

/// Przebudzenie: ranga i nowa moc. `source` to opis do logu. TRUE, gdy dało moc albo rangę.
/mob/living/carbon/proc/psionic_awaken(source)
	if(!has_psionic_potential())
		return FALSE
	var/first = psi_rank < 2
	if(first)
		psi_rank = text2num(pickweight(list("2" = 50, "3" = 30, "4" = 15, "5" = 5)))
	else
		psi_rank = min(psi_rank + 1, PSI_MAX_RANK)
	var/new_power
	for(var/attempt in 1 to 5) // mutacja może się nie przyjąć (rasa, konflikt), wtedy losujemy inną moc
		if(length(psi_powers) >= PSI_MAX_POWERS)
			break
		var/candidate = pick_psionic_power()
		if(candidate && add_psionic_power(candidate))
			new_power = candidate
			break
	to_chat(src, span_boldnotice("[first ? "Twój umysł budzi się." : "Twój umysł sięga głębiej."] Czujesz noosferę wokół siebie[new_power ? " i nową moc" : ""]. Ranga psioniczna: [psi_rank]."))
	SSpsionics.adjust_glimmer(rand(20, 40), "przebudzenie ([source])")
	log_game("[key_name(src)] psionically awakened (rank [psi_rank], source: [source], new power: [new_power || "none"])")
	return TRUE

//-- Bazowa moc --//

/datum/action/cooldown/spell/psionic
	name = "Moc psioniczna"
	desc = "Moc umysłu."
	icon_icon = 'icons/mob/actions/actions_spells.dmi'
	button_icon_state = "spell_default"
	background_icon_state = "bg_spell"
	spell_requirements = NONE
	antimagic_flags = MAGIC_RESISTANCE_MIND
	cooldown_time = 30 SECONDS
	/// Dziedzina (null = typ abstrakcyjny)
	var/psi_domain
	/// Tylko dla antagonistów (D74)
	var/psi_antag_only = FALSE
	/// Przyrost migotania za użycie
	var/glimmer_min = 1
	var/glimmer_max = 5
	/// Zasięg celu: 0 = bez celu, 1 = dotyk, więcej = kliknięcie na odległość
	var/psi_range = 0
	/// Cel musi być innym żywym mobem (FALSE = dowolny atom)
	var/psi_target_living = TRUE
	/// Trwa rzucanie (okno wyboru albo do_after przed StartCooldown), drugie użycie w tym czasie nic nie robi
	var/psi_casting = FALSE

/datum/action/cooldown/spell/psionic/can_cast_spell(feedback = TRUE)
	. = ..()
	if(!.)
		return FALSE
	var/mob/living/carbon/psion = owner
	if(!istype(psion) || psion.psi_rank < 2 || !psion.has_psionic_potential())
		if(feedback)
			to_chat(owner, span_warning("Twój umysł nie odpowiada."))
		return FALSE
	if(HAS_TRAIT(owner, TRAIT_PSIONIC_SUPPRESSED))
		if(feedback)
			to_chat(owner, span_warning("Noosfera milczy. Nie możesz teraz użyć mocy."))
		return FALSE
	// odporność psioniczna wylosowana jako moc osłania przed cudzymi mocami, ale nie blokuje własnych (folia nadal blokuje)
	var/self_blocked = (/datum/mutation/psy_resist in psion.psi_powers) ? owner.can_block_magic(MAGIC_RESISTANCE_MIND) : owner.psionic_shielded()
	if(self_blocked)
		if(feedback)
			to_chat(owner, span_warning("Coś na twojej głowie albo w twoim umyśle tłumi moc."))
		return FALSE
	return TRUE

/// Cisza noosfery i wyssanie uciszają też moce psioniczne z mutacji (telepatia, piro- i kriokineza itd.), nie tylko akcje psioniczne
/obj/effect/proc_holder/spell/cast_check(skipcharge = 0, mob/user = usr)
	if(user && HAS_TRAIT(user, TRAIT_PSIONIC_SUPPRESSED) && is_psionic_power_of(user))
		to_chat(user, span_warning("Noosfera milczy. Nie możesz teraz użyć mocy."))
		return FALSE
	return ..()

/// Czy to zaklęcie pochodzi z mutacji, którą psionik dostał jako moc
/obj/effect/proc_holder/spell/proc/is_psionic_power_of(mob/living/carbon/psion)
	if(!istype(psion))
		return FALSE
	for(var/datum/mutation/power_type as anything in psion.psi_powers)
		if(ispath(power_type, /datum/mutation) && initial(power_type.power) == type)
			return TRUE
	return FALSE

/datum/action/cooldown/spell/psionic/after_cast(atom/cast_on)
	. = ..()
	SSpsionics.adjust_glimmer(rand(glimmer_min, glimmer_max), name)

/// Ranga rzucającego (siła mocy)
/datum/action/cooldown/spell/psionic/proc/psi_rank()
	var/mob/living/carbon/psion = owner
	return istype(psion) ? max(psion.psi_rank, 2) : 2

/// Czy cel można dosięgnąć mocą; z komunikatem dla rzucającego
/datum/action/cooldown/spell/psionic/proc/psi_can_affect(mob/living/target)
	if(!istype(target))
		return FALSE
	if(target.psionic_shielded())
		to_chat(owner, span_warning("Umysł [target] jest osłonięty. Moc się ześlizguje."))
		to_chat(target, span_notice("Czujesz, jak coś muska twój umysł i odbija się od osłony."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/psionic/New(Target)
	. = ..()
	if(psi_range)
		click_to_activate = TRUE

/datum/action/cooldown/spell/psionic/set_click_ability(mob/on_who)
	. = ..()
	to_chat(on_who, span_notice("Skupiasz umysł: [name]. <b>Kliknij cel.</b>"))

/datum/action/cooldown/spell/psionic/unset_click_ability(mob/on_who, refund_cooldown = TRUE)
	. = ..()
	if(refund_cooldown && on_who)
		to_chat(on_who, span_notice("Rozluźniasz umysł."))

/// Kliknięcie w pole celuje w moba na nim. Kliknięcie zawsze jest zużyte, żeby nieudana moc nie zamieniła się w cios.
/datum/action/cooldown/spell/psionic/InterceptClickOn(mob/living/clicker, params, atom/click_target)
	var/atom/target = click_target
	if(psi_target_living && isturf(click_target))
		target = (locate(/mob/living/carbon/human) in click_target) || (locate(/mob/living) in click_target) || click_target
	clicker.face_atom(target)
	if(!..(clicker, params, target) && clicker.click_intercept == src && next_use_time > world.time)
		unset_click_ability(clicker, refund_cooldown = FALSE)
	return TRUE

/// Rzucanie śpi przed odnowieniem (okna wyboru, do_after w before_cast), więc blokujemy drugie rzucenie w tym czasie
/datum/action/cooldown/spell/psionic/PreActivate(atom/target)
	if(psi_casting)
		return FALSE
	psi_casting = TRUE
	try
		. = ..()
	catch(var/exception/error)
		psi_casting = FALSE // runtime w mocy nie może jej zablokować na zawsze
		throw error
	psi_casting = FALSE

/datum/action/cooldown/spell/psionic/is_valid_target(atom/cast_on)
	if(!psi_range)
		return TRUE
	if(psi_target_living && (!isliving(cast_on) || cast_on == owner))
		to_chat(owner, span_warning("Ta moc działa tylko na innych żywych."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/psionic/before_cast(atom/cast_on)
	. = ..()
	if((. & SPELL_CANCEL_CAST) || !psi_range || cast_on == owner)
		return
	if(get_dist(get_turf(owner), get_turf(cast_on)) > psi_range || (psi_range == 1 && !owner.Adjacent(cast_on)))
		cast_on.balloon_alert(owner, "za daleko!")
		return . | SPELL_CANCEL_CAST
	if(isliving(cast_on) && !psi_can_affect(cast_on))
		StartCooldown(cooldown_time / 2)
		return . | SPELL_CANCEL_CAST

/// Osoba trzymana w chwycie, a bez niej sam rzucający (moce „na siebie albo na trzymanego”)
/datum/action/cooldown/spell/psionic/proc/held_or_self()
	var/mob/living/held = owner.pulling
	if(isliving(held) && owner.Adjacent(held) && !held.psionic_shielded())
		return held
	return owner

//-- Podsystem migotania --//

SUBSYSTEM_DEF(psionics)
	name = "Psionika"
	wait = 6 SECONDS
	flags = SS_BACKGROUND
	runlevels = RUNLEVEL_GAME
	init_order = INIT_ORDER_DEFAULT
	/// Migotanie noosfery 0–1000 (D43: „migotanie”)
	var/glimmer = 0
	/// Historia co minutę (do raportu skryby)
	var/list/glimmer_history = list()
	var/next_history = 0

/datum/controller/subsystem/psionics/Initialize(start_timeofday)
	RegisterSignal(SSdcs, COMSIG_GLOB_JOB_AFTER_SPAWN, GLOBAL_PROC_REF(psionic_roll_on_spawn))
	return ..()

/datum/controller/subsystem/psionics/fire(resumed)
	// Delta-V: losowy spadek, średnio 0,05/s
	if(glimmer > 0)
		adjust_glimmer(-rand(0, round(wait / 10 * 0.1 + 0.5)), null)
	if(world.time >= next_history)
		next_history = world.time + 1 MINUTES
		glimmer_history += glimmer
		if(length(glimmer_history) > 60)
			glimmer_history.Cut(1, 2)
	process_noosphere()

/// Jedyny sposób zmiany migotania. `source` trafia do logu (null = spadek naturalny).
/datum/controller/subsystem/psionics/proc/adjust_glimmer(amount, source)
	var/old_glimmer = glimmer
	glimmer = clamp(glimmer + amount, 0, GLIMMER_MAX)
	if(source && glimmer != old_glimmer)
		log_game("Glimmer [old_glimmer] -> [glimmer] ([source])")
	return glimmer - old_glimmer

/// Poziom migotania słownie (progi Delta-V)
/datum/controller/subsystem/psionics/proc/glimmer_tier_name(value = glimmer)
	switch(value)
		if(0 to 49)
			return "minimalne"
		if(50 to 99)
			return "niskie"
		if(100 to 299)
			return "umiarkowane"
		if(300 to 499)
			return "wysokie"
		if(500 to 899)
			return "niebezpieczne"
	return "krytyczne"

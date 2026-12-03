/*
 * NAUKA C (PSI1): budzenie potencjału urazem (model Baya, raport/nauka_07_dane/02 B.6). Uraz budzi tylko istniejący gen (D73).
 * Limity (D72): 3 próby z urazów na rundę na postać, blokada 10 min po porażce i 30 min × ranga po sukcesie,
 * rany zadane sobie się nie liczą. Udane przebudzenie zostawia trwałą ciężką traumę (do wyleczenia chirurgią) i podnosi migotanie.
 */

/// Próba przebudzenia z urazu. `trigger` do logu, `chance` w procentach.
/mob/living/carbon/proc/psionic_trauma_trigger(trigger, chance)
	if(!GLOB.psionics_enabled || stat == DEAD || !has_psionic_potential())
		return FALSE
	if(psionic_shielded() || isipc(src))
		return FALSE
	// antagoniści, dla których ciało jest zasobem, nie budzą się z urazów (B.6)
	if(mind?.has_antag_datum(/datum/antagonist/changeling) || mind?.has_antag_datum(/datum/antagonist/darkspawn))
		return FALSE
	// samookaleczenie się nie liczy; lastattackerckey nie jest zerowane, więc liczy się tylko świeży atak (ten uraz)
	if(lastattackerckey && lastattackerckey == ckey && world.time - last_attacked_time < PSI_SELF_HARM_WINDOW)
		return FALSE
	if(psi_trauma_attempts >= PSI_MAX_TRAUMA_ATTEMPTS || !COOLDOWN_FINISHED(src, psi_next_attempt))
		return FALSE
	psi_trauma_attempts++
	if(!prob(chance))
		COOLDOWN_START(src, psi_next_attempt, 10 MINUTES)
		log_game("[key_name(src)] psionic awakening attempt failed ([trigger], [chance]%, attempt [psi_trauma_attempts])")
		return FALSE
	if(!psionic_awaken(trigger))
		return FALSE
	COOLDOWN_START(src, psi_next_attempt, 30 MINUTES * psi_rank)
	adjustOrganLoss(ORGAN_SLOT_BRAIN, rand(20, 40))
	// część losowych traum odrzuca nosiciela (np. brak kończyny albo odporność), więc losuj ponownie
	for(var/attempt in 1 to 5)
		gain_trauma_type(BRAIN_TRAUMA_SEVERE, TRAUMA_RESILIENCE_SURGERY)
		if(has_trauma_type(BRAIN_TRAUMA_SEVERE, TRAUMA_RESILIENCE_SURGERY))
			break
	return TRUE

/// Ponad 100 obrażeń mózgu: 20%
/obj/item/organ/brain/check_damage_thresholds(mob/M)
	var/old_damage = prev_damage
	. = ..()
	if(iscarbon(owner) && old_damage <= BRAIN_DAMAGE_SEVERE && damage > BRAIN_DAMAGE_SEVERE)
		var/mob/living/carbon/carbon_owner = owner
		carbon_owner.psionic_trauma_trigger("uraz mózgu", 20)

/// Nowa ciężka albo specjalna trauma: 10% (bez traum z operacji i hipnozy)
/obj/item/organ/brain/brain_gain_trauma(datum/brain_trauma/trauma, resilience, list/arguments)
	. = ..()
	var/datum/brain_trauma/gained = .
	if(!istype(gained) || !iscarbon(owner) || resilience == TRAUMA_RESILIENCE_SURGERY || resilience == TRAUMA_RESILIENCE_LOBOTOMY)
		return
	if(!istype(gained, /datum/brain_trauma/severe) && !istype(gained, /datum/brain_trauma/special))
		return
	if(istype(gained, /datum/brain_trauma/hypnosis))
		return
	var/mob/living/carbon/carbon_owner = owner
	INVOKE_ASYNC(carbon_owner, TYPE_PROC_REF(/mob/living/carbon, psionic_trauma_trigger), "ciężka trauma", 10)

/// Pęknięta lub wgnieciona czaszka: 10%
/datum/wound/blunt/apply_wound(obj/item/bodypart/new_limb, silent = FALSE)
	. = ..()
	if(is_skull() && iscarbon(victim))
		victim.psionic_trauma_trigger("rana czaszki", 10)

/// Przeżycie co najmniej 30 s w stanie krytycznym: 15%
/mob/living/carbon
	var/psi_crit_since = 0

/mob/living/carbon/set_stat(new_stat)
	var/old_stat = stat
	. = ..()
	if(old_stat == stat)
		return
	if(stat == SOFT_CRIT || (stat == UNCONSCIOUS && health <= crit_threshold))
		if(!psi_crit_since)
			psi_crit_since = world.time
	else if(stat == CONSCIOUS && psi_crit_since)
		var/crit_time = world.time - psi_crit_since
		psi_crit_since = 0
		if(crit_time >= 30 SECONDS)
			psionic_trauma_trigger("przeżyty stan krytyczny", 15)
	else if(stat == DEAD)
		psi_crit_since = 0

/// Przedawkowanie narkotyku: ok. 5% na minutę
/datum/reagent/drug/overdose_process(mob/living/M)
	. = ..()
	if(iscarbon(M) && prob(0.2))
		var/mob/living/carbon/carbon_target = M
		carbon_target.adjustOrganLoss(ORGAN_SLOT_BRAIN, 1)
		carbon_target.psionic_trauma_trigger("przedawkowanie", 100)

/*
	Wspólne narzędzia nowych cech artefaktów (nauka, PR A: efekty, właściwości i usterki z innych kodów)

	Cechy w traits/majors/aquila_*.dm, traits/minors/aquila_minors.dm i traits/malfunction/aquila_*.dm
	korzystają z tych procedur, żeby nie powtarzać szukania celów, siły i trzymającego.
*/

/// Siła cechy jako ułamek (0–1), także bez artefaktu (np. przy budowie słownika etykieciarki)
/datum/xenoartifact_trait/proc/xenoa_power()
	return (component_parent?.trait_strength || XENOA_TRAIT_STRENGTH_STRONG) / 100

/// Kafel artefaktu
/datum/xenoartifact_trait/proc/xenoa_turf()
	RETURN_TYPE(/turf)
	return get_turf(component_parent?.parent)

/// Żywe istoty w zasięgu artefaktu (domyślnie zasięg celowania artefaktu), bez martwych
/datum/xenoartifact_trait/proc/xenoa_living_in_range(range, include_dead = FALSE)
	. = list()
	var/turf/center = xenoa_turf()
	if(!center)
		return
	if(isnull(range))
		range = component_parent.target_range
	for(var/mob/living/victim in range(range, center))
		if(victim.stat == DEAD && !include_dead)
			continue
		if(HAS_TRAIT(victim, TRAIT_ARTIFACT_IGNORE))
			continue
		. += victim

/// Istota, która trzyma albo nosi artefakt (idzie po łańcuchu loc)
/datum/xenoartifact_trait/proc/xenoa_holder()
	var/atom/movable/current = component_parent?.parent
	while(current && !isturf(current))
		if(isliving(current) && current != component_parent.parent)
			return current
		current = current.loc
	return null

/// Żywe cele z focus (po wywołaniu ..() w trigger)
/datum/xenoartifact_trait/proc/xenoa_focus_living(include_dead = FALSE)
	. = list()
	for(var/mob/living/victim in focus)
		if(victim.stat == DEAD && !include_dead)
			continue
		. += victim

/// Koniec działania celowanej cechy
/datum/xenoartifact_trait/proc/xenoa_finish()
	dump_targets()
	clear_focus()

/// Wspólny log działań groźnych cech
/datum/xenoartifact_trait/proc/xenoa_log(atom/target, what)
	var/atom/log_atom = component_parent?.parent
	log_game("[label_name] w [log_atom] [what] [target ? key_name(target) : ""] w [AREACOORD(log_atom)]")

/*
	Ogólny efekt statusu nakładany przez artefakty: lista cech moba i czas trwania.
	Podtypy dokładają własne on_apply/on_remove (szybkość, odporność, niewidzialność).
*/
/datum/status_effect/xenoa_buff
	id = "xenoa_buff"
	duration = 30 SECONDS
	tick_interval = -1
	status_type = STATUS_EFFECT_REPLACE
	alert_type = null
	///Cechy moba nadawane na czas efektu
	var/list/buff_traits = list()
	///Komunikat na start
	var/start_message
	///Komunikat na koniec
	var/end_message

/datum/status_effect/xenoa_buff/on_creation(mob/living/new_owner, set_duration)
	if(isnum(set_duration))
		duration = set_duration
	return ..()

/datum/status_effect/xenoa_buff/on_apply()
	for(var/trait in buff_traits)
		ADD_TRAIT(owner, trait, "xenoa_[id]")
	if(start_message)
		to_chat(owner, start_message)
	return TRUE

/datum/status_effect/xenoa_buff/on_remove()
	for(var/trait in buff_traits)
		REMOVE_TRAIT(owner, trait, "xenoa_[id]")
	if(end_message)
		to_chat(owner, end_message)

/datum/mood_event/xenoa_good_feeling
	description = "<span class='nicegreen'>Czuję dziwny, ciepły spokój.</span>\n"
	mood_change = 4
	timeout = 3 MINUTES

/datum/mood_event/xenoa_bad_feeling
	description = "<span class='warning'>Coś jest bardzo nie tak. Czuję to w kościach.</span>\n"
	mood_change = -4
	timeout = 3 MINUTES

/datum/mood_event/xenoa_cannibal_feeling
	description = "<span class='warning'>Nie mogę przestać myśleć o smaku ludzkiego mięsa.</span>\n"
	mood_change = -3
	timeout = 3 MINUTES

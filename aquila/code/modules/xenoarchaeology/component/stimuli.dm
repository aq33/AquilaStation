/*
	Bodźce z maszyn pracowni (nauka, PR A)

	Maszyny pracowni mają TRAIT_ARTIFACT_IGNORE, więc zwykły kontakt ich nie widzi. Bodziec idzie osobną drogą:
	maszyna woła apply_stimulus() na komponencie, a ten szuka aktywatora z pasującym bodźcem.
	Artefakt w zamkniętym kontenerze anomalii nie działa wcale (is_contained()).
*/

/// Podaje artefaktowi bodziec z maszyny. Zwraca XENOA_STIMULUS_RESULT_*.
/datum/component/xenoartifact/proc/apply_stimulus(stimulus, atom/source)
	if(calcified || is_contained())
		return XENOA_STIMULUS_RESULT_BLOCKED
	var/datum/xenoartifact_trait/activator/matched
	for(var/datum/xenoartifact_trait/activator/activator in traits_catagories[TRAIT_PRIORITY_ACTIVATOR])
		if(activator.stimulus == stimulus)
			matched = activator
			break
	if(!matched)
		return XENOA_STIMULUS_RESULT_NONE
	if(use_cooldown_timer || cooldown_override)
		return XENOA_STIMULUS_RESULT_RESTING
	matched.on_stimulus(source)
	return XENOA_STIMULUS_RESULT_REACTED

/// Czy artefakt leży (choćby pośrednio) w zamkniętym kontenerze anomalii
/datum/component/xenoartifact/proc/is_contained()
	var/atom/movable/movable_parent = parent
	if(!istype(movable_parent))
		return FALSE
	for(var/atom/holder = movable_parent.loc; holder && !isturf(holder); holder = holder.loc)
		if(HAS_TRAIT(holder, TRAIT_XENOA_CONTAINER))
			return TRUE
	return FALSE

/// Mikrofalówka podaje bodziec każdemu artefaktowi w środku
/datum/component/xenoartifact/proc/on_microwave(datum/source, obj/machinery/microwave/oven)
	SIGNAL_HANDLER

	apply_stimulus(XENOA_STIMULUS_MICROWAVE, oven)
	return COMPONENT_SUCCESFUL_MICROWAVE

/// Tekst wyniku bodźca do komunikatu maszyny
/proc/xenoa_stimulus_result_text(result)
	switch(result)
		if(XENOA_STIMULUS_RESULT_REACTED)
			return "Artefakt reaguje na bodziec!"
		if(XENOA_STIMULUS_RESULT_RESTING)
			return "Słaba reakcja: artefakt reaguje na ten bodziec, ale jeszcze się nie naładował."
		if(XENOA_STIMULUS_RESULT_BLOCKED)
			return "Artefakt jest bezwładny albo odizolowany."
	return "Brak reakcji na bodziec."

/// Podaje bodziec wszystkim artefaktom w podanym miejscu (kafel albo wnętrze maszyny). Zwraca listę: artefakt = wynik.
/proc/xenoa_stimulate_contents(atom/location, stimulus, atom/source)
	. = list()
	for(var/atom/movable/thing in location)
		var/datum/component/xenoartifact/artifact_component = thing.GetComponent(/datum/component/xenoartifact)
		if(!artifact_component)
			continue
		.[thing] = artifact_component.apply_stimulus(stimulus, source)

/*
	Strona aktywatora
*/

/datum/xenoartifact_trait/activator
	///Bodziec z maszyny pracowni, który budzi ten aktywator (XENOA_STIMULUS_*), null = żaden
	var/stimulus

/// Reakcja na bodziec z maszyny: celem jest najbliższa niechroniona żywa istota w zasięgu, a bez niej artefakt działa bez celu
/datum/xenoartifact_trait/activator/proc/on_stimulus(atom/source)
	if(!component_parent)
		return
	var/mob/living/target = find_stimulus_target()
	if(target)
		component_parent.register_target(target, TRUE)
	component_parent.trigger()

/datum/xenoartifact_trait/activator/proc/find_stimulus_target()
	var/turf/artifact_turf = get_turf(component_parent?.parent)
	if(!artifact_turf)
		return
	for(var/mob/living/candidate in oview(component_parent.target_range, artifact_turf))
		if(candidate.stat == DEAD)
			continue
		if(component_parent.anti_check(candidate, XENOA_ACTIVATION_CONTACT))
			continue
		return candidate

/// Podpowiedź do słownika etykieciarki: którą maszyną obudzić ten aktywator
/datum/xenoartifact_trait/activator/proc/stimulus_hint()
	switch(stimulus)
		if(XENOA_STIMULUS_IMPACT)
			return list(XENOA_TRAIT_HINT_MACHINE("płyta udarowa"))
		if(XENOA_STIMULUS_THROW)
			return list(XENOA_TRAIT_HINT_MACHINE("wyrzutnia"))
		if(XENOA_STIMULUS_PRESSURE)
			return list(XENOA_TRAIT_HINT_MACHINE("waga przemysłowa"))
		if(XENOA_STIMULUS_HEAT)
			return list(XENOA_TRAIT_HINT_MACHINE("mata grzewcza w trybie grzania"))
		if(XENOA_STIMULUS_COLD)
			return list(XENOA_TRAIT_HINT_MACHINE("mata grzewcza w trybie chłodzenia"))
		if(XENOA_STIMULUS_SHOCK)
			return list(XENOA_TRAIT_HINT_MACHINE("zapper"))
		if(XENOA_STIMULUS_RADIATION)
			return list(XENOA_TRAIT_HINT_MACHINE("rentgen artefaktów"))
		if(XENOA_STIMULUS_GAS)
			return list(XENOA_TRAIT_HINT_MACHINE("E.X.P.E.R.I-MENTOR, przycisk „Gaz”"))
		if(XENOA_STIMULUS_MICROWAVE)
			return list(XENOA_TRAIT_HINT_MACHINE("mikrofalówka"))
	return list()

/datum/xenoartifact_trait/activator/get_dictionary_hint()
	return stimulus_hint()

//Istniejące aktywatory dostają swój bodziec
/datum/xenoartifact_trait/activator/sturdy
	stimulus = XENOA_STIMULUS_IMPACT

/datum/xenoartifact_trait/activator/pitched
	stimulus = XENOA_STIMULUS_THROW

/datum/xenoartifact_trait/activator/weighted
	stimulus = XENOA_STIMULUS_PRESSURE

/datum/xenoartifact_trait/activator/flammable
	stimulus = XENOA_STIMULUS_HEAT

/datum/xenoartifact_trait/activator/item_key/cell
	stimulus = XENOA_STIMULUS_SHOCK

//Zegar uderzeniem tylko się włącza albo wyłącza, jak przy dotyku
/datum/xenoartifact_trait/activator/sturdy/timed/on_stimulus(atom/source)
	searching = !searching
	indicator_hint(searching)

/*
	Nowe aktywatory: każdy budzi tylko bodziec z maszyny
*/

/datum/xenoartifact_trait/activator/cold
	material_desc = "szronisty"
	label_name = "Cold"
	label_desc = "Cold: artefakt wygląda na wykonany z materiału wrażliwego na chłód. Materiał ten zdaje się aktywować pod wpływem zimna."
	flags = XENOA_BLUESPACE_TRAIT | XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	stimulus = XENOA_STIMULUS_COLD
	weight = 24

/datum/xenoartifact_trait/activator/radioactive
	material_desc = "fosforyzujący"
	label_name = "Radioactive"
	label_desc = "Radioactive: artefakt wygląda na wykonany z materiału pochłaniającego promieniowanie. Materiał ten zdaje się aktywować pod wpływem promieni."
	flags = XENOA_BLUESPACE_TRAIT | XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	stimulus = XENOA_STIMULUS_RADIATION
	weight = 40
	conductivity = 16

/datum/xenoartifact_trait/activator/gaseous
	material_desc = "porowaty"
	label_name = "Gaseous"
	label_desc = "Gaseous: artefakt wygląda na wykonany z gąbczastego materiału chłonącego gazy. Materiał ten zdaje się aktywować w zetknięciu z gazem."
	flags = XENOA_BLUESPACE_TRAIT | XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	stimulus = XENOA_STIMULUS_GAS
	weight = -16

/datum/xenoartifact_trait/activator/microwave
	label_name = "Microwave"
	label_desc = "Microwave: artefakt wygląda na wykonany z materiału rezonującego z mikrofalami. Materiał ten zdaje się aktywować w mikrofalówce."
	flags = XENOA_BLUESPACE_TRAIT | XENOA_PLASMA_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	stimulus = XENOA_STIMULUS_MICROWAVE
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	weight = 8
	conductivity = 24

/*
	Sturdy
	This trait activates the artifact when it's used, like a generic item
*/
/datum/xenoartifact_trait/activator/sturdy
	material_desc = "wytrzymały"
	label_name = "Sturdy"
	label_desc = "Sturdy: artefakt wygląda na wykonany z wytrzymałego materiału. Materiał ten zdaje się aktywować przy fizycznym kontakcie."
	flags = XENOA_BLUESPACE_TRAIT | XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	weight = 16

/datum/xenoartifact_trait/activator/sturdy/register_parent(datum/source)
	. = ..()
	if(!component_parent?.parent)
		return
	//Register all the relevant signals we trigger from
	RegisterSignal(component_parent?.parent, COMSIG_PARENT_ATTACKBY, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_b))
	RegisterSignal(component_parent?.parent, COMSIG_MOVABLE_IMPACT, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_a))
	RegisterSignal(component_parent?.parent, COMSIG_ITEM_ATTACK_SELF, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_a))
	RegisterSignal(component_parent?.parent, COMSIG_ITEM_AFTERATTACK, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_c))
	RegisterSignal(component_parent?.parent, COMSIG_ATOM_ATTACK_HAND, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_d))

/datum/xenoartifact_trait/activator/sturdy/remove_parent(datum/source, pensive)
	if(!component_parent?.parent)
		return ..()
	UnregisterSignal(component_parent?.parent, COMSIG_PARENT_ATTACKBY)
	UnregisterSignal(component_parent?.parent, COMSIG_MOVABLE_IMPACT)
	UnregisterSignal(component_parent?.parent, COMSIG_ITEM_ATTACK_SELF)
	UnregisterSignal(component_parent?.parent, COMSIG_ITEM_AFTERATTACK)
	UnregisterSignal(component_parent?.parent, COMSIG_ATOM_ATTACK_HAND)
	return ..()

/datum/xenoartifact_trait/activator/sturdy/translation_type_b(datum/source, atom/item, atom/target)
	if(check_item_safety(item))
		return
	trigger_artifact(target, XENOA_ACTIVATION_TOUCH)

/datum/xenoartifact_trait/activator/sturdy/translation_type_d(datum/source, atom/item, atom/target)
	var/atom/atom_parent = component_parent?.parent
	if(!isliving(atom_parent?.loc) && !atom_parent?.density || check_item_safety(item))
		return
	//aquila: COMSIG_ATOM_ATTACK_HAND podaje tu listę modyfikatorów, nie atom
	trigger_artifact(isatom(target) ? target : item, XENOA_ACTIVATION_TOUCH)

/datum/xenoartifact_trait/activator/sturdy/translation_type_a(datum/source, atom/target)
	var/atom/atom_parent = component_parent?.parent
	if(isliving(atom_parent?.loc))
		trigger_artifact(target, XENOA_ACTIVATION_TOUCH)
		return
	trigger_artifact(target)

/datum/xenoartifact_trait/activator/sturdy/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_MATERIAL) + stimulus_hint()

/*
	Timed
	This trait activates the artifact on a timer, which can be toggled on & off
*/
/datum/xenoartifact_trait/activator/sturdy/timed
	label_name = "Timed"
	label_desc = "Timed: artefakt wygląda na wykonany z harmonizującego materiału. Materiał ten zdaje się aktywować według zegara, który można włączać i wyłączać."
	material_desc = null
	flags = XENOA_BLUESPACE_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	weight = 32
	///Are we looking for targets
	var/searching = FALSE
	///Search cooldown logic
	var/search_cooldown = 4 SECONDS
	var/search_cooldown_timer

/datum/xenoartifact_trait/activator/sturdy/timed/New(atom/_parent)
	. = ..()
	search_cooldown_timer = addtimer(CALLBACK(src, PROC_REF(reset_timer)), search_cooldown, TIMER_STOPPABLE)
	START_PROCESSING(SSobj, src)

/datum/xenoartifact_trait/activator/sturdy/timed/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/datum/xenoartifact_trait/activator/sturdy/timed/trigger_artifact(atom/target, type, force, do_real_trigger)
	if(do_real_trigger)
		return ..()
	else
		if(HAS_TRAIT(target, TRAIT_ARTIFACT_IGNORE))
			return FALSE
		if(component_parent.anti_check(target, type))
			return FALSE
		searching = !searching
		indicator_hint(searching)

/datum/xenoartifact_trait/activator/sturdy/timed/process(delta_time)
	if(!searching || search_cooldown_timer || !component_parent)
		return
	playsound(get_turf(component_parent?.parent), 'sound/effects/clock_tick.ogg', 60, TRUE)
	for(var/atom/target in oview(component_parent.target_range, get_turf(component_parent?.parent)))
		//Only add mobs
		if(!ismob(target))
			continue
		trigger_artifact(target, XENOA_ACTIVATION_CONTACT, FALSE, TRUE)
		break
	if(!length(component_parent.targets))
		component_parent.trigger()
	search_cooldown_timer = addtimer(CALLBACK(src, PROC_REF(reset_timer)), search_cooldown, TIMER_STOPPABLE)

/datum/xenoartifact_trait/activator/sturdy/timed/get_dictionary_hint()
	. = ..()
	return list(list("icon" = "exclamation", "desc" = "Ta cecha po czasie uzbrajania będzie cyklicznie aktywować się na najbliższym żywym celu.")) + stimulus_hint()

/datum/xenoartifact_trait/activator/sturdy/timed/proc/reset_timer()
	if(search_cooldown_timer)
		deltimer(search_cooldown_timer)
	search_cooldown_timer = null

/datum/xenoartifact_trait/activator/sturdy/timed/proc/indicator_hint(engaging = FALSE)
	var/atom/atom_parent = component_parent?.parent
	atom_parent?.balloon_alert_to_viewers("[atom_parent] [!engaging ? "przestaje tykać" : "zaczyna tykać"]!")

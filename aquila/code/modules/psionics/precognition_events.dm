// NAUKA C (PSI2, D41): prekognicja przewiduje każdy losowy event. Pierwsza wizja losuje następny event tymi samymi wagami co
// SSevents.spawnEvent() i zapamiętuje go; hook w spawnEvent() (AQ EDIT) odpala go jako następny, więc wizja się sprawdza,
// chyba że w międzyczasie event przestał spełniać warunki (limit, mapa hex): wtedy losowanie idzie zwykłym trybem.

/datum/controller/subsystem/events
	/// Event przewidziany prekognicją, odpali się jako następny losowy
	var/datum/round_event_control/foreseen_event

/// Losuje następny event (bez odpalania) i zapamiętuje go. Zwraca event albo null, gdy nic nie może się zdarzyć.
/datum/controller/subsystem/events/proc/foresee_next_event()
	if(foreseen_event)
		return foreseen_event
	if(!CONFIG_GET(flag/allow_random_events) || !SSticker.mode)
		return null
	var/gamemode = SSticker.mode.config_tag
	var/players_amt = get_active_player_count(alive_check = 1, afk_check = 1, human_check = 1)
	var/obj/structure/overmap/mainship = SSstar_system.find_main_overmap()
	var/list/system_events = mainship?.current_system?.possible_events
	var/list/possible_events = list()
	for(var/datum/round_event_control/event_control in control)
		if(event_control.weight < 0 || !event_control.canSpawnEvent(players_amt, gamemode) || !hex_random_event_allowed(event_control))
			continue
		var/event_weight = event_control.get_random_weight()
		if(event_weight <= 0 && (event_control.type in system_events))
			event_weight = 10
		if(event_weight > 0)
			possible_events[event_control] = event_weight
	if(!length(possible_events))
		return null
	foreseen_event = pickweight(possible_events)
	return foreseen_event

/// Hook z spawnEvent(): odpala przewidziany event. TRUE, gdy odpalił (wtedy zwykłe losowanie się nie odbywa).
/datum/controller/subsystem/events/proc/aq_run_foreseen_event()
	if(!foreseen_event)
		return FALSE
	var/datum/round_event_control/event_control = foreseen_event
	foreseen_event = null
	if(!event_control.canSpawnEvent(get_active_player_count(alive_check = 1, afk_check = 1, human_check = 1), SSticker.mode?.config_tag) || !hex_random_event_allowed(event_control))
		return FALSE
	return !!TriggerEvent(event_control)

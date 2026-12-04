// AQUILA - zbrojownia na dwie karty (plan Żandarmerii, G18; pomysł z Goonstation armory_control_computer.dm).
// Nowe zdarzenie w urządzeniu uwierzytelniania kartą: dwie różne karty (pierwsza z dostępem dowództwa albo zbrojowni)
// nadają ochronie dostęp do zbrojowni okrętu gracza. Ogłoszenie na cały okręt, odwołanie tak samo, najwcześniej po 5 minutach.
// Alarm czerwony ani GQ nie otwierają zbrojowni same. Flaga żyje tylko w pamięci świata, więc nie przetrwa rundy.

/// Nazwa zdarzenia w keycard_auth (widać ją w logach i w deadchacie)
#define AQ_KEYCARD_ARMORY_AUTH "Autoryzacja zbrojowni"
/// Najkrótszy czas między nadaniem a odwołaniem autoryzacji
#define AQ_ARMORY_REVOKE_DELAY (5 MINUTES)

/// Czy ochrona ma teraz dostęp do zbrojowni
GLOBAL_VAR_INIT(aq_armory_authorized, FALSE)
/// world.time nadania autoryzacji
GLOBAL_VAR_INIT(aq_armory_authorized_at, 0)

/// Czy atom stoi w zbrojowni okrętu gracza (statki Syndykatu i inne poziomy się nie liczą)
/proc/aq_is_station_armory(atom/target)
	var/turf/target_turf = get_turf(target)
	if(!target_turf || !istype(target_turf.loc, /area/ai_monitored/security/armory))
		return FALSE
	return is_station_level(target_turf.z)

/// Czy autoryzację można już odwołać
/proc/aq_armory_can_revoke()
	return world.time >= GLOB.aq_armory_authorized_at + AQ_ARMORY_REVOKE_DELAY

/// Nadaje albo odwołuje autoryzację zbrojowni. Zwraca TRUE, gdy stan się zmienił.
/proc/aq_set_armory_authorization(state, mob/triggerer, mob/confirmer)
	state = !!state
	if(state == GLOB.aq_armory_authorized)
		return FALSE
	if(!state && !aq_armory_can_revoke())
		return FALSE
	GLOB.aq_armory_authorized = state
	if(state)
		GLOB.aq_armory_authorized_at = world.time
		priority_announce("Dowództwo autoryzowało otwarcie zbrojowni. Funkcjonariusze ochrony mają dostęp do zbrojowni okrętu.", "Autoryzacja zbrojowni")
	else
		priority_announce("Autoryzacja zbrojowni została odwołana. Dostęp do zbrojowni wraca do zwykłych uprawnień.", "Autoryzacja zbrojowni")
	log_game("Armory authorization [state ? "granted" : "revoked"] by [key_name(triggerer)] and [key_name(confirmer)]")
	SSblackbox.record_feedback("nested tally", "keycard_auths", 1, list("armory authorization", state ? "granted" : "revoked"))
	return TRUE

// ---- Sprawdzanie dostępu ----
// Gorąca ścieżka (każde drzwi i szafka), więc najpierw tanie wyjścia: wynik ..() i flaga.

/obj/check_access_list(list/access_list)
	. = ..()
	if(. || !GLOB.aq_armory_authorized || !islist(access_list))
		return
	if(!(ACCESS_SECURITY in access_list) || (ACCESS_ARMORY in access_list))
		return
	if(!(ACCESS_ARMORY in req_access) && !(ACCESS_ARMORY in req_one_access))
		return
	if(!aq_is_station_armory(src))
		return
	return ..(access_list + ACCESS_ARMORY)

// Wejście do zbrojowni dzięki autoryzacji jest w logu dostępu oznaczone osobno (access_log.dm)
/obj/aq_log_access(mob/user, action)
	if(GLOB.aq_armory_authorized && user && aq_is_station_armory(src))
		var/obj/item/card/id/card = user.get_idcard(TRUE)
		if(istype(card) && !(ACCESS_ARMORY in card.GetAccess()) && (ACCESS_SECURITY in card.GetAccess()))
			action = "[action] (autoryzacja zbrojowni)"
	return ..(user, action)

// ---- Urządzenie uwierzytelniania kartą ----

/obj/machinery/keycard_auth
	/// Stan zbrojowni, o który prosi żądanie z tego urządzenia
	var/aq_armory_target = FALSE
	/// Żądanie z tego urządzenia zostało już potwierdzone
	var/aq_armory_request_used = FALSE

/// Wywoływane z ui_act (AQ EDIT w keycard_authentication.dm). Pierwsza karta musi mieć dostęp dowództwa albo zbrojowni.
/obj/machinery/keycard_auth/proc/aq_request_armory_auth(obj/item/card/id/swipe_id)
	if(event_source)
		return FALSE
	var/list/card_access = swipe_id.GetAccess()
	if(!(ACCESS_HEADS in card_access) && !(ACCESS_ARMORY in card_access))
		to_chat(usr, "<span class='warning'>Autoryzację zbrojowni rozpoczyna karta dowództwa albo zbrojowni.</span>")
		return FALSE
	if(GLOB.aq_armory_authorized && !aq_armory_can_revoke())
		to_chat(usr, "<span class='warning'>Autoryzację zbrojowni można odwołać najwcześniej 5 minut po jej nadaniu.</span>")
		return FALSE
	aq_armory_target = !GLOB.aq_armory_authorized
	aq_armory_request_used = FALSE
	sendEvent(AQ_KEYCARD_ARMORY_AUTH, swipe_id)
	return TRUE

/obj/machinery/keycard_auth/trigger_event(confirmer)
	var/armory_event = (event == AQ_KEYCARD_ARMORY_AUTH)
	if(armory_event)
		if(aq_armory_request_used) // kolejne potwierdzenie tego samego żądania z innego urządzenia: bez logu i ogłoszeń
			return
		aq_armory_request_used = TRUE
	. = ..()
	if(armory_event)
		aq_set_armory_authorization(aq_armory_target, triggerer, confirmer) // stan z żądania: drugie potwierdzenie tego samego żądania nic nie zmienia

/obj/machinery/keycard_auth/ui_data(mob/user)
	. = ..()
	.["armory_authorized"] = GLOB.aq_armory_authorized

#undef AQ_KEYCARD_ARMORY_AUTH
#undef AQ_ARMORY_REVOKE_DELAY

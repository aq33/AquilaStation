// AQUILA - wyprawa z zagadkami (plan wybranych pomysłów, etap D 15; pomysł z niescalonych Skyrat-SS13/Skyrat-tg#21847
// i Skyrat-SS13/Skyrat-tg#15876 „Outbound Expedition”). Zagadki to maszyny stawiane w ruinach: rozwiązanie otwiera rygle
// (/obj/machinery/door/poddoor/expedition) z tym samym lock_id na tym samym poziomie Z, gdy wszystkie zagadki z tym lock_id
// są rozwiązane. Instrukcja do zagadek stoi w terminalu instrukcji w innym pomieszczeniu: jedna osoba czyta, druga robi.

/// Jak daleko terminal instrukcji szuka zagadek (ruiny mają najwyżej ok. 21 kratek)
#define EXPEDITION_MANUAL_RANGE 30

/obj/machinery/computer/expedition_puzzle
	name = "zabezpieczenie"
	desc = "Stare zabezpieczenie placówki. Instrukcja obsługi musi być gdzieś w pobliżu."
	circuit = null
	use_power = NO_POWER_USE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	/// Rygle z tym id na tym samym poziomie Z otwierają się, gdy wszystkie zagadki z tym id są rozwiązane
	var/lock_id
	/// Zagadka rozwiązana
	var/solved = FALSE
	/// Nagłówek zagadki w terminalu instrukcji
	var/manual_title = "Zabezpieczenie"

/obj/machinery/computer/expedition_puzzle/Initialize(mapload)
	. = ..()
	generate()

/// Losuje dane zagadki (każda runda inna)
/obj/machinery/computer/expedition_puzzle/proc/generate()
	return

/// Linie instrukcji do terminala instrukcji
/obj/machinery/computer/expedition_puzzle/proc/manual_lines()
	return list()

/obj/machinery/computer/expedition_puzzle/examine(mob/user)
	. = ..()
	. += solved ? span_notice("Zabezpieczenie jest zwolnione.") : span_notice("Zabezpieczenie jest aktywne.")

/obj/machinery/computer/expedition_puzzle/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, tgui_id, name)
		ui.open()

/obj/machinery/computer/expedition_puzzle/ui_data(mob/user)
	return list("solved" = solved)

/// Rozwiązana zagadka nie przyjmuje już akcji
/obj/machinery/computer/expedition_puzzle/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(solved)
		return TRUE

/// Zwalnia zabezpieczenie i otwiera rygle, jeśli to była ostatnia zagadka z tym lock_id
/obj/machinery/computer/expedition_puzzle/proc/solve()
	if(solved)
		return
	solved = TRUE
	playsound(src, 'sound/machines/ping.ogg', 50, TRUE)
	say("Zabezpieczenie zwolnione.")
	update_appearance()
	SStgui.update_uis(src)
	expedition_try_open_locks(lock_id, z)

/// Kara za błąd: iskry i porażenie osoby przy maszynie
/obj/machinery/computer/expedition_puzzle/proc/punish(mob/user)
	playsound(src, 'sound/machines/buzz-sigh.ogg', 50, TRUE)
	do_sparks(3, FALSE, src)
	var/mob/living/victim = user
	if(istype(victim) && victim.Adjacent(src))
		victim.electrocute_act(10, src, 1, stun = FALSE)

/// Otwiera rygle z tym id na poziomie Z, gdy wszystkie zagadki z tym id są rozwiązane. TRUE, gdy otworzył.
/proc/expedition_try_open_locks(lock_id, z)
	if(isnull(lock_id))
		return FALSE
	for(var/obj/machinery/computer/expedition_puzzle/puzzle in GLOB.machines)
		if(puzzle.lock_id == lock_id && puzzle.z == z && !puzzle.solved)
			return FALSE
	for(var/obj/machinery/door/poddoor/expedition/door in GLOB.machines)
		if(door.id == lock_id && door.z == z)
			INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, open))
	return TRUE

/// Rygiel placówki: otwiera go tylko rozwiązana zagadka
/obj/machinery/door/poddoor/expedition
	name = "rygiel zabezpieczenia"
	desc = "Gruby rygiel z płyt pancernych. Otworzy się dopiero po zwolnieniu zabezpieczenia placówki."
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	id = "wyprawa"

// ===== terminal instrukcji =====

/obj/machinery/computer/expedition_manual
	name = "terminal instrukcji"
	desc = "Terminal serwisowy z instrukcjami obsługi zabezpieczeń placówki."
	icon_screen = "comm_logs"
	icon_keyboard = "tech_key"
	circuit = null
	use_power = NO_POWER_USE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/machinery/computer/expedition_manual/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ExpeditionManual", name)
		ui.open()
		ui.set_autoupdate(TRUE) // instrukcja przewodów zmienia się po błędzie przy panelu

/obj/machinery/computer/expedition_manual/ui_data(mob/user)
	var/list/sections = list()
	for(var/obj/machinery/computer/expedition_puzzle/puzzle as anything in linked_puzzles())
		sections += list(list(
			"title" = puzzle.manual_title,
			"solved" = puzzle.solved,
			"lines" = puzzle.manual_lines(),
		))
	return list("sections" = sections)

/// Zagadki placówki, które opisuje ten terminal
/obj/machinery/computer/expedition_manual/proc/linked_puzzles()
	. = list()
	for(var/obj/machinery/computer/expedition_puzzle/puzzle in GLOB.machines)
		if(puzzle.z == z && get_dist(puzzle, src) <= EXPEDITION_MANUAL_RANGE)
			. += puzzle

// ===== rdzeń danych =====

/// Cel przystanku wyprawy: odczyt rdzenia daje współrzędne kolejnej placówki
/obj/machinery/expedition_data_core
	name = "rdzeń danych"
	desc = "Szafa z rdzeniem danych placówki. Odczyt zajmie chwilę."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "server-on"
	density = TRUE
	use_power = NO_POWER_USE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	/// Dane już odczytano
	var/data_read = FALSE

/obj/machinery/expedition_data_core/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(data_read)
		to_chat(user, span_notice("Dane z rdzenia zostały już odczytane."))
		return TRUE
	to_chat(user, span_notice("Podłączasz się do rdzenia danych i zaczynasz odczyt..."))
	if(!do_after(user, 5 SECONDS, target = src) || data_read)
		return TRUE
	read_data(user)
	return TRUE

/// Odczyt rdzenia: zalicza przystanek wyprawy, która czeka na ten poziom Z
/obj/machinery/expedition_data_core/proc/read_data(mob/user)
	data_read = TRUE
	icon_state = "server-off"
	playsound(src, 'sound/machines/terminal_success.ogg', 50, TRUE)
	for(var/datum/overmap_objective/expedition/mission as anything in GLOB.expedition_missions)
		if(mission.core_read(src))
			if(user)
				to_chat(user, span_notice("Odczyt zakończony. Dane przesłano na okręt."))
			return TRUE
	if(user)
		to_chat(user, span_warning("Odczyt zakończony, ale dane nie prowadzą do żadnej aktywnej wyprawy."))
	return FALSE

#undef EXPEDITION_MANUAL_RANGE

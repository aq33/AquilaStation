// AQUILA - teleskop kwantowy i teleporter dalekiego zasięgu (MA1, D50, D79 planu nauki).
// Na podstawie Goonstation (goonstation/code/modules/telescience/telescope/quantumTelescope.dm, telescopeEvents.dm,
// telescopeMisc.dm), https://github.com/goonstation/goonstation, licencja CC-BY-NC-SA 3.0 US
// (https://creativecommons.org/licenses/by-nc-sa/3.0/us/). Sprite teleportera: aquila/icons/goonstation/long_range_teleporter.dmi.
// Zmiany względem Goona: zamiast stałych zdarzeń z mapy stacji teleskop namierza to, co jest wokół okrętu: planety
// i wraki w układzie oraz ukryte układy w pobliżu na mapie hex. Odkrycie odsłania cel (planeta dostaje dane jak po skanie,
// ukryty układ pojawia się na mapie FTL), a dla planet i wraków teleskop drukuje dysk ze współrzędnymi
// (goonstation/goonstation#28281). Teleporter dalekiego zasięgu czyta dyski i przerzuca ekipę na odkryte miejsce w układzie.

/// Bok kwadratowej mapy nieba w oknie teleskopu
#define TELESCOPE_SKY_SIZE 100
/// Ile kafli mapy hex od okrętu teleskop widzi ukryte układy
#define TELESCOPE_HEX_RANGE 3
/// Ile ostatnich namiarów zostaje na mapie
#define TELESCOPE_MAX_PINGS 8

/// Sygnał na niebie: nieznany, dopóki teleskop nie trafi w jego krąg
/datum/telescope_signal
	var/id
	/// Nazwa przed odkryciem
	var/name_unknown = "Słaby sygnał"
	/// Nazwa po odkryciu
	var/name
	var/loc_x
	var/loc_y
	/// Promień kręgu, w który trzeba trafić
	var/size = 12
	var/discovered = FALSE
	/// Cel: planeta, wrak (overmapa) albo układ gwiezdny
	var/datum/weakref/target_ref
	/// "planet", "wreck" albo "system"
	var/kind

/datum/telescope_signal/New(datum/target, new_kind)
	target_ref = WEAKREF(target)
	kind = new_kind
	loc_x = rand(10, TELESCOPE_SKY_SIZE - 10)
	loc_y = rand(10, TELESCOPE_SKY_SIZE - 10)
	size = rand(8, 14)
	switch(kind)
		if("planet")
			var/obj/structure/overmap/planet/P = target
			name_unknown = "Ciało niebieskie"
			name = "Planeta [P.name]"
		if("wreck")
			var/obj/structure/overmap/OM = target
			name_unknown = "Sygnał energetyczny"
			name = "Wrak: [OM.name]"
		if("system")
			var/datum/star_system/S = target
			name_unknown = "Odległe źródło promieniowania"
			name = "Układ [S.name]"
	id = "[kind]:[REF(target)]"

/datum/telescope_signal/proc/get_target()
	return target_ref?.resolve()

/// Odsłania cel na mapach okrętu
/datum/telescope_signal/proc/reveal()
	discovered = TRUE
	var/datum/target = get_target()
	if(kind == "planet" && istype(target, /obj/structure/overmap/planet))
		var/obj/structure/overmap/planet/P = target
		P.set_scanned()
		name = "Planeta [P.name]"
	else if(kind == "system" && istype(target, /datum/star_system))
		var/datum/star_system/S = target
		S.hidden = FALSE

/// Sygnały, które teleskop może teraz namierzyć wokół okrętu (nowe dopisuje, stare zostawia z pozycją i stanem)
GLOBAL_LIST_EMPTY(telescope_signals)

/proc/telescope_refresh_signals(obj/structure/overmap/ship)
	var/list/wanted = list()
	if(ship?.current_system)
		for(var/obj/structure/overmap/planet/P in ship.current_system.system_contents)
			if(P.planet_type?.can_land)
				wanted["planet:[REF(P)]"] = list(P, "planet")
		for(var/obj/structure/overmap/OM in ship.current_system.system_contents)
			if(OM == ship || istype(OM, /obj/structure/overmap/planet) || !length(OM.occupying_levels))
				continue
			wanted["wreck:[REF(OM)]"] = list(OM, "wreck")
		if(GLOB.hexmap?.built)
			var/datum/hex/here = GLOB.hexmap.hex_of_system(ship.current_system)
			if(here)
				for(var/datum/star_system/S as anything in SSstar_system.systems)
					if(!S.hidden)
						continue
					var/datum/hex/there = GLOB.hexmap.hex_of_system(S)
					if(there && GLOB.hexmap.distance(here, there) <= TELESCOPE_HEX_RANGE)
						wanted["system:[REF(S)]"] = list(S, "system")
	for(var/id in wanted)
		if(GLOB.telescope_signals[id])
			continue
		var/list/entry = wanted[id]
		var/datum/telescope_signal/signal = new(entry[1], entry[2])
		GLOB.telescope_signals[signal.id] = signal
	. = list()
	for(var/id in GLOB.telescope_signals)
		var/datum/telescope_signal/signal = GLOB.telescope_signals[id]
		if(!signal.get_target())
			GLOB.telescope_signals -= id
			continue
		if(wanted[id] || signal.discovered)
			. += signal

/obj/machinery/computer/telescope
	name = "teleskop kwantowy"
	desc = "Wyszukuje na niebie słabe sygnały: planety, wraki i ukryte układy. Namiar daje odległość od celu, a kilka namiarów pozwala go zlokalizować."
	icon_screen = "solar"
	icon_keyboard = "teleport_key"
	circuit = /obj/item/circuitboard/computer/telescope
	/// Śledzony sygnał
	var/tracking_id
	/// Namiary na mapie: list(x, y, promień)
	var/list/pings = list()

/obj/machinery/computer/telescope/proc/ship()
	return get_overmap() || SSstar_system.find_main_overmap()

/obj/machinery/computer/telescope/proc/signals()
	return telescope_refresh_signals(ship())

/// Namiar na punkt nieba. Trafienie w krąg sygnału go odkrywa; zwraca TRUE przy odkryciu
/obj/machinery/computer/telescope/proc/ping(px, py, mob/user)
	var/datum/telescope_signal/signal = GLOB.telescope_signals[tracking_id]
	if(!signal || signal.discovered)
		return FALSE
	px = clamp(round(px), 0, TELESCOPE_SKY_SIZE)
	py = clamp(round(py), 0, TELESCOPE_SKY_SIZE)
	var/dist = sqrt((px - signal.loc_x) ** 2 + (py - signal.loc_y) ** 2)
	if(dist <= signal.size)
		signal.reveal()
		tracking_id = null
		pings.Cut()
		playsound(src, 'sound/machines/ping.ogg', 50, TRUE)
		say("Odkryto: [signal.name].")
		log_game("[key_name(user)] discovered [signal.name] with a quantum telescope at [AREACOORD(src)]")
		return TRUE
	// Krąg odległości jak w Goonie: 100–120% prawdziwej odległości od środka kręgu
	pings += list(list(px, py, round((dist + signal.size) * rand(100, 120) / 100, 0.1)))
	if(length(pings) > TELESCOPE_MAX_PINGS)
		pings.Cut(1, 2)
	playsound(src, 'sound/machines/terminal_prompt.ogg', 30, TRUE)
	return FALSE

/// Dysk ze współrzędnymi odkrytego miejsca (planeta albo wrak)
/obj/machinery/computer/telescope/proc/print_disk(datum/telescope_signal/signal, mob/user)
	if(!signal?.discovered || signal.kind == "system")
		return
	var/obj/item/disk/telescope_coords/disk = new(drop_location(), signal)
	if(user)
		user.put_in_hands(disk)
	playsound(src, 'sound/machines/terminal_insert_disc.ogg', 40, TRUE)
	return disk

/obj/machinery/computer/telescope/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "QuantumTelescope")
		ui.open()

/obj/machinery/computer/telescope/ui_data(mob/user)
	var/list/data = list()
	var/list/unknown = list()
	var/list/found = list()
	for(var/datum/telescope_signal/signal as anything in signals())
		if(signal.discovered)
			found += list(list("id" = signal.id, "name" = signal.name, "can_print" = signal.kind != "system"))
		else
			unknown += list(list("id" = signal.id, "name" = signal.name_unknown, "tracking" = signal.id == tracking_id))
	data["unknown"] = unknown
	data["found"] = found
	data["tracking"] = tracking_id
	data["pings"] = pings
	data["sky_size"] = TELESCOPE_SKY_SIZE
	return data

/obj/machinery/computer/telescope/ui_act(action, params)
	. = ..()
	if(.)
		return
	switch(action)
		if("track")
			var/datum/telescope_signal/signal = GLOB.telescope_signals[params["id"]]
			if(signal && !signal.discovered)
				tracking_id = signal.id
				pings.Cut()
			return TRUE
		if("ping")
			var/px = text2num("[params["x"]]")
			var/py = text2num("[params["y"]]")
			if(isnum(px) && isnum(py))
				ping(px, py, usr)
			return TRUE
		if("clear")
			pings.Cut()
			return TRUE
		if("print")
			print_disk(GLOB.telescope_signals[params["id"]], usr)
			return TRUE

/obj/item/circuitboard/computer/telescope
	name = "teleskop kwantowy (płytka komputera)"
	icon_state = "science"
	build_path = /obj/machinery/computer/telescope

/datum/design/board/telescope
	name = "Projekt komputera (teleskop kwantowy)"
	desc = "Płytka drukowana: teleskop kwantowy, który odkrywa planety, wraki i ukryte układy."
	id = "quantum_telescope"
	build_path = /obj/item/circuitboard/computer/telescope
	category = list("Computer Boards")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/// Dysk ze współrzędnymi miejsca odkrytego teleskopem
/obj/item/disk/telescope_coords
	name = "dysk ze współrzędnymi"
	desc = "Współrzędne miejsca odkrytego teleskopem kwantowym. Teleporter dalekiego zasięgu wczytuje je jako cel."
	icon_state = "datadisk1"
	var/datum/weakref/target_ref
	var/place_name
	var/kind

/obj/item/disk/telescope_coords/Initialize(mapload, datum/telescope_signal/signal)
	. = ..()
	if(signal)
		target_ref = WEAKREF(signal.get_target())
		place_name = signal.name
		kind = signal.kind
		name = "dysk ze współrzędnymi ([place_name])"

/obj/item/disk/telescope_coords/examine(mob/user)
	. = ..()
	if(place_name)
		. += span_notice("Zapisane miejsce: [place_name].")

/// Teleporter dalekiego zasięgu (Goon: /obj/machinery/lrteleporter). Wczytane dyski są jego celami
/obj/machinery/long_range_teleporter
	name = "eksperymentalny teleporter dalekiego zasięgu"
	desc = "Wygląda dość niebezpiecznie. Przerzuca stojących na nim w miejsca odkryte teleskopem, bez lotu promem."
	icon = 'aquila/icons/goonstation/long_range_teleporter.dmi'
	icon_state = "lrport"
	anchored = TRUE
	density = FALSE
	layer = LOW_OBJ_LAYER
	use_power = IDLE_POWER_USE
	idle_power_usage = 200
	active_power_usage = 5000
	circuit = /obj/item/circuitboard/machine/long_range_teleporter
	/// Wczytane miejsca: nazwa => weakref celu
	var/list/destinations = list()
	/// Kratka, na którą ostatnio wysłano ekipę do danego miejsca: ściąganie bierze z niej, a nie z nowo wylosowanej
	var/list/sent_turfs = list()
	var/busy = FALSE

/obj/machinery/long_range_teleporter/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/disk/telescope_coords))
		var/obj/item/disk/telescope_coords/disk = I
		if(!disk.target_ref?.resolve())
			to_chat(user, span_warning("Dysk jest pusty albo miejsce już nie istnieje."))
			return
		destinations[disk.place_name] = disk.target_ref
		to_chat(user, span_notice("Teleporter wczytuje współrzędne: [disk.place_name]."))
		ui_update()
		return
	if(default_deconstruction_screwdriver(user, "lrport", "lrport", I))
		return
	if(default_deconstruction_crowbar(I))
		return
	return ..()

/// Pole lądowania w odkrytym miejscu. Planeta musi być w tym samym układzie co okręt; pierwsza wizyta buduje powierzchnię
/obj/machinery/long_range_teleporter/proc/destination_turf(place)
	var/datum/weakref/ref = destinations[place]
	var/datum/target = ref?.resolve()
	if(!target)
		return
	var/obj/structure/overmap/ship = get_overmap() || SSstar_system.find_main_overmap()
	if(istype(target, /obj/structure/overmap/planet))
		var/obj/structure/overmap/planet/P = target
		if(!P.z || (ship && P.current_system != ship.current_system))
			return
		if(!P.ensure_surface() || !length(P.surface.landing_zones))
			return
		var/turf/zone = P.surface.landing_zones[1]
		return get_teleport_turf(zone, 2)
	if(istype(target, /obj/structure/overmap))
		var/obj/structure/overmap/OM = target
		if(ship && OM.current_system != ship.current_system)
			return
		if(length(OM.docking_points))
			return get_turf(OM.docking_points[1])
		if(length(OM.occupying_levels))
			var/datum/space_level/SL = OM.occupying_levels[1]
			var/turf/center = locate(round(world.maxx / 2), round(world.maxy / 2), SL.z_value)
			// Środek poziomu bywa ścianą albo próżnią: pierwsze wolne pole z podłogą w promieniu 7 kratek
			for(var/turf/open/floor/F in RANGE_TURFS(7, center))
				if(!is_blocked_turf(F, TRUE))
					return F
			return center

/// Czy pole nadal należy do miejsca (planeta: jej obecna powierzchnia, okręt albo wrak: jego poziomy). Zapamiętana kratka
/// sprzed zniknięcia powierzchni może leżeć w cudzej rezerwacji na tym samym poziomie
/obj/machinery/long_range_teleporter/proc/place_contains(place, turf/T)
	var/datum/weakref/ref = destinations[place]
	var/datum/target = ref?.resolve()
	if(!T || !target)
		return FALSE
	if(istype(target, /obj/structure/overmap/planet))
		var/obj/structure/overmap/planet/P = target
		return P.surface?.state == PLANET_SURFACE_READY && P.surface.contains(T)
	if(istype(target, /obj/structure/overmap))
		var/obj/structure/overmap/OM = target
		for(var/datum/space_level/SL as anything in OM.occupying_levels)
			if(SL.z_value == T.z)
				return TRUE
		var/datum/turf_reservation/R = OM.roomReservation
		return R && SSmapping.used_turfs[T] == R
	return FALSE

/obj/machinery/long_range_teleporter/proc/teleport(place, receiving, mob/user, instant = FALSE)
	if(busy || (machine_stat & (NOPOWER|BROKEN)) || panel_open)
		return FALSE
	var/turf/target = destination_turf(place)
	if(!target)
		say("Brak połączenia z celem: [place]. Miejsce musi być w tym samym układzie, a powierzchnia planety gotowa.")
		return FALSE
	var/turf/sent = sent_turfs[place]
	if(receiving)
		if(place_contains(place, sent))
			target = sent
	else
		sent_turfs[place] = target
	busy = TRUE
	flick("lrport-act", src)
	playsound(src, 'sound/magic/blink.ogg', 60, TRUE)
	use_power(active_power_usage)
	if(instant)
		finish_teleport(target, receiving, user)
	else
		addtimer(CALLBACK(src, PROC_REF(finish_teleport), target, receiving, user), 0.6 SECONDS)
	return TRUE

/obj/machinery/long_range_teleporter/proc/finish_teleport(turf/target, receiving, mob/user)
	busy = FALSE
	ui_update()
	if(receiving)
		telesci_move_stuff(target, get_turf(src), user, list(src), "received", src)
	else
		telesci_move_stuff(get_turf(src), target, user, list(src), "sent", src)
	new /obj/effect/temp_visual/telesci_residual(target)

/obj/machinery/long_range_teleporter/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "LongRangeTeleporter")
		ui.open()

/obj/machinery/long_range_teleporter/ui_data(mob/user)
	var/list/places = list()
	for(var/place in destinations)
		places += list(list("name" = place))
	return list("destinations" = places, "busy" = busy)

/obj/machinery/long_range_teleporter/ui_act(action, params)
	. = ..()
	if(.)
		return
	var/place = "[params["name"]]"
	if(!(place in destinations))
		return
	switch(action)
		if("send")
			teleport(place, FALSE, usr)
			return TRUE
		if("receive")
			teleport(place, TRUE, usr)
			return TRUE
		if("forget")
			destinations -= place
			return TRUE

/obj/item/circuitboard/machine/long_range_teleporter
	name = "teleporter dalekiego zasięgu (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/long_range_teleporter
	req_components = list(
		/obj/item/stack/ore/bluespace_crystal = 4,
		/obj/item/stock_parts/capacitor = 2,
		/obj/item/stack/sheet/plasteel = 5,
		/obj/item/stack/cable_coil = 5,
	)
	def_components = list(/obj/item/stack/ore/bluespace_crystal = /obj/item/stack/ore/bluespace_crystal/artificial)

/datum/design/board/long_range_teleporter
	name = "Projekt maszyny (teleporter dalekiego zasięgu)"
	desc = "Płytka drukowana: teleporter dalekiego zasięgu, który przerzuca ekipę w miejsca odkryte teleskopem."
	id = "long_range_teleporter"
	build_path = /obj/item/circuitboard/machine/long_range_teleporter
	category = list("Teleportation Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/bluespace_travel/New()
	. = ..()
	design_ids += list("quantum_telescope", "long_range_teleporter")

#undef TELESCOPE_SKY_SIZE
#undef TELESCOPE_HEX_RANGE
#undef TELESCOPE_MAX_PINGS

// AQUILA - telenauka: konsola z oknem TGUI.
// Port konsoli telenauki Goonstation (goonstation/code/modules/networks/computer3/mainframe2/telesci.dm, /obj/machinery/networked/teleconsole,
// i wzór z os_drivers.dm, komenda set_coords), https://github.com/goonstation/goonstation,
// licencja CC-BY-NC-SA 3.0 US (https://creativecommons.org/licenses/by-nc-sa/3.0/us/).
// Zmiany względem Goona: okno TGUI zamiast terminala, sektor z listy zamiast ukrytego Z, druga zakładka z nadajnikami
// (teleport dokładnie na kratkę nadajnika, bez wzoru), dziennik strzałów i skanów w oknie.

/// Czas od wciśnięcia przycisku do teleportu (Goon: ok. 1 s z odpowiedzią mainframe'u)
#define TELESCI_WARMUP (1 SECONDS)
/// Czas ładowania padu po teleporcie
#define TELESCI_RECHARGE (2 SECONDS)
/// Ile wpisów trzyma dziennik
#define TELESCI_LOG_SIZE 12

#define TELESCI_SEND "send"
#define TELESCI_RECEIVE "receive"
#define TELESCI_PORTAL "portal"

/obj/machinery/computer/telescience
	name = "konsola telenauki"
	desc = "Steruje telepadem: przelicza wpisane współrzędne na kratkę celu w wybranym sektorze i wysyła, ściąga albo otwiera portal."
	icon = 'aquila/icons/goonstation/telescience.dmi'
	icon_state = "s_teleport0"
	icon_screen = "s_teleport_screen"
	icon_keyboard = null
	circuit = /obj/item/circuitboard/computer/telescience
	/// Połączony telepad
	var/obj/machinery/telesci_pad/pad
	/// "coords" albo "beacon"
	var/tab = "coords"
	/// Klucz wybranego sektora (/datum/telesci_sector/proc/key)
	var/sector_key
	/// Wpisane współrzędne (z dokładnością do 0,01 jak w Goonie)
	var/entered_x = 0
	var/entered_y = 0
	/// Wybrany nadajnik
	var/datum/weakref/beacon_ref
	/// Ostatnie strzały i skany, najnowszy na początku
	var/list/shot_log = list()
	/// Rośnie przy każdej zmianie połączenia z telepadem; strzał z rozgrzewki odpala się tylko przy tej samej wartości (także po A → B → A)
	var/link_serial = 0

/obj/machinery/computer/telescience/Destroy()
	if(pad)
		pad.console = null
		pad.update_appearance()
	pad = null
	return ..()

/obj/machinery/computer/telescience/multitool_act(mob/living/user, obj/item/tool)
	if(!multitool_check_buffer(user, tool))
		return TRUE
	var/obj/item/multitool/M = tool
	if(!istype(M.buffer, /obj/machinery/telesci_pad))
		to_chat(user, span_warning("W buforze [tool.name] nie ma telepadu."))
		return TRUE
	link_pad(M.buffer)
	M.buffer = null
	to_chat(user, span_notice("Wgrywasz dane telepadu z bufora [tool.name]. Konsola łączy się z padem."))
	return TRUE

/obj/machinery/computer/telescience/proc/link_pad(obj/machinery/telesci_pad/new_pad)
	if(pad && pad != new_pad)
		pad.console = null
		pad.update_appearance()
	if(new_pad.console && new_pad.console != src)
		new_pad.console.pad = null
		new_pad.console.link_serial++
	pad = new_pad
	link_serial++
	pad.console = src
	pad.update_appearance()
	ui_update()

/obj/machinery/computer/telescience/proc/pad_deleted(obj/machinery/telesci_pad/old_pad)
	if(pad == old_pad)
		pad = null
		link_serial++
		ui_update()

/obj/machinery/computer/telescience/proc/add_log(text)
	shot_log.Insert(1, "[station_time_timestamp("hh:mm:ss")] [text]")
	if(length(shot_log) > TELESCI_LOG_SIZE)
		shot_log.Cut(TELESCI_LOG_SIZE + 1)
	ui_update()

/obj/machinery/computer/telescience/proc/current_sectors()
	return telesci_sectors_for(src)

/// Wybrany sektor. Pierwszy z listy tylko przy pierwszym wyborze; gdy wybrany zniknął, null do ponownego wyboru
/obj/machinery/computer/telescience/proc/current_sector(list/sectors)
	if(!sectors)
		sectors = current_sectors()
	for(var/datum/telesci_sector/S as anything in sectors)
		if(S.get_key() == sector_key)
			return S
	if(isnull(sector_key) && length(sectors))
		var/datum/telesci_sector/first = sectors[1]
		sector_key = first.get_key()
		return first

/// Kratka z wpisanych współrzędnych. Na złe osie zwraca listę: "X", "Y" albo obie (Goon: doturfcheck)
/obj/machinery/computer/telescience/proc/coords_target(datum/telesci_sector/sector, list/bad_axes)
	var/datum/telesci_calibration/C = GLOB.telesci_calibration
	var/real_x = C.real_coord(entered_x, C.x_mult, C.x_off)
	var/real_y = C.real_coord(entered_y, C.y_mult, C.y_off)
	if(isnull(real_x) || !sector || real_x < sector.x1 || real_x > sector.x2)
		bad_axes += "X"
	if(isnull(real_y) || !sector || real_y < sector.y1 || real_y > sector.y2)
		bad_axes += "Y"
	if(length(bad_axes))
		return
	return locate(real_x, real_y, sector.z)

/obj/machinery/computer/telescience/proc/get_beacon()
	var/obj/item/beacon/B = beacon_ref?.resolve()
	if(QDELETED(B) || !(B in GLOB.teleportbeacons) || !get_turf(B))
		return
	return B

/// Włączone nadajniki z polem na mapie, poza CentComem
/proc/telesci_beacons()
	. = list()
	for(var/obj/item/beacon/B as anything in GLOB.teleportbeacons)
		var/turf/T = get_turf(B)
		if(!T || is_centcom_level(T.z))
			continue
		. += B

/obj/machinery/computer/telescience/proc/coords_text()
	return "X [entered_x], Y [entered_y]"

/**
 * Strzał: tryb wysłania, ściągnięcia albo portalu na wpisane współrzędne albo na nadajnik.
 * instant pomija rozgrzewkę i ładowanie (testy). Zwraca FALSE, gdy pad nie mógł zacząć.
 */
/obj/machinery/computer/telescience/proc/fire(mode, mob/user, instant = FALSE)
	if(QDELETED(pad))
		add_log("Błąd: brak połączonego telepadu.")
		return FALSE
	if(mode == TELESCI_PORTAL && length(pad.portals))
		pad.remove_portals()
		add_log("Portal zamknięty.")
		return TRUE
	if(!pad.is_ready())
		add_log("Błąd: telepad nie jest gotowy (ładuje się, brak zasilania albo otwarty panel).")
		return FALSE
	var/datum/telesci_sector/sector
	var/turf/target
	var/atom/exclude
	var/list/bad_axes = list()
	var/label
	if(tab == "beacon")
		var/obj/item/beacon/B = get_beacon()
		if(!B)
			add_log("Błąd: wybrany nadajnik nie odpowiada.")
			return FALSE
		target = get_turf(B)
		exclude = B
		label = "nadajnik [B.name]"
		sector = telesci_sector_of_turf(target, current_sectors())
	else
		sector = current_sector()
		if(!sector)
			add_log("Błąd: wybrany sektor jest niedostępny. Wybierz sektor ponownie.")
			return FALSE
		target = coords_target(sector, bad_axes)
		label = "[coords_text()] ([sector ? sector.name : "brak sektora"])"
	var/obj/machinery/telesci_pad/firing_pad = pad
	firing_pad.recharging = TRUE
	flick("pad1", firing_pad)
	playsound(firing_pad, 'sound/weapons/flash.ogg', 25, TRUE)
	if(instant)
		finish_fire(firing_pad, link_serial, mode, user, target, bad_axes, sector, exclude, label)
		firing_pad.recharging = FALSE
	else
		addtimer(CALLBACK(src, PROC_REF(finish_fire), firing_pad, link_serial, mode, user, target, bad_axes, sector, exclude, label), TELESCI_WARMUP)
		addtimer(CALLBACK(src, PROC_REF(recharged), firing_pad), TELESCI_WARMUP + TELESCI_RECHARGE)
	return TRUE

/// Koniec ładowania telepadu, który strzelał (nie tego, który jest teraz połączony)
/obj/machinery/computer/telescience/proc/recharged(obj/machinery/telesci_pad/firing_pad)
	if(!QDELETED(firing_pad))
		firing_pad.recharging = FALSE
	ui_update()

/obj/machinery/computer/telescience/proc/finish_fire(obj/machinery/telesci_pad/firing_pad, serial, mode, mob/user, turf/target, list/bad_axes, datum/telesci_sector/sector, atom/exclude, label)
	if(QDELETED(firing_pad))
		return
	if(pad != firing_pad || serial != link_serial)
		add_log("Strzał przerwany: konsolę połączono z innym telepadem w trakcie rozgrzewki.")
		return
	var/mode_text = mode == TELESCI_SEND ? "Wysłanie" : (mode == TELESCI_RECEIVE ? "Ściągnięcie" : "Portal")
	if(!target)
		var/effect = mode == TELESCI_SEND ? pad.bad_send(user, sector) : pad.bad_receive(user, sector)
		add_log("[mode_text]: [label]: błędna współrzędna [jointext(bad_axes, " i ")]. Telepad zawodzi ([effect]).")
		return
	switch(mode)
		if(TELESCI_SEND)
			var/list/moved = pad.teleport_send(target, user)
			add_log("[mode_text]: [label]: przeniesiono [length(moved)].")
		if(TELESCI_RECEIVE)
			var/list/moved = pad.teleport_receive(target, user, exclude)
			add_log("[mode_text]: [label]: przeniesiono [length(moved)].")
		if(TELESCI_PORTAL)
			if(pad.teleport_portal(target, user))
				add_log("[mode_text]: [label]: portal otwarty.")
			else
				add_log("[mode_text]: [label]: portal się nie otworzył.")

/// Skan atmosfery w celu (Goon: scan). Złe współrzędne zwracają tylko oś, bez efektów ubocznych
/obj/machinery/computer/telescience/proc/scan(mob/user)
	var/datum/telesci_sector/sector
	var/turf/target
	var/list/bad_axes = list()
	var/label
	if(tab == "beacon")
		var/obj/item/beacon/B = get_beacon()
		target = get_turf(B)
		label = B ? "nadajnik [B.name]" : "nadajnik"
	else
		sector = current_sector()
		target = coords_target(sector, bad_axes)
		label = coords_text()
	if(!target)
		add_log("Skan [label]: błędna współrzędna [length(bad_axes) ? jointext(bad_axes, " i ") : "celu"].")
		return
	add_log("Skan [label]: [telesci_atmos_report(target)]")

/// Krótki opis atmosfery na polu
/proc/telesci_atmos_report(turf/T)
	if(isspaceturf(T))
		return "brak atmosfery (próżnia)."
	if(isclosedturf(T))
		return "lity materiał, brak atmosfery."
	var/datum/gas_mixture/air = T.return_air()
	if(!air)
		return "brak atmosfery."
	var/pressure = air.return_pressure()
	var/total = air.total_moles()
	var/list/parts = list("ciśnienie [round(pressure, 0.1)] kPa", "temperatura [round(air.return_temperature(), 0.1)] K")
	if(total > 0)
		for(var/gas_id in air.get_gases())
			var/share = air.get_moles(gas_id) / total
			if(share >= 0.01)
				parts += "[GLOB.gas_data.names[gas_id]] [round(share * 100)]%"
	if(locate(/obj/effect/hotspot) in T)
		parts += "OGIEŃ"
	return "[parts.Join(", ")]."

/obj/machinery/computer/telescience/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/computer/telescience/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "TelescienceConsole")
		ui.open()
		ui.set_autoupdate(TRUE)

/obj/machinery/computer/telescience/ui_data(mob/user)
	var/list/data = list()
	var/list/sectors = current_sectors()
	var/datum/telesci_sector/selected = current_sector(sectors)
	data["connected"] = !QDELETED(pad)
	data["pad_ready"] = !QDELETED(pad) && pad.is_ready()
	data["portal_open"] = !QDELETED(pad) && length(pad.portals) > 0
	data["tab"] = tab
	data["x"] = entered_x
	data["y"] = entered_y
	data["sector"] = selected?.get_key()
	var/list/sector_data = list()
	for(var/datum/telesci_sector/S as anything in sectors)
		sector_data += list(list("key" = S.get_key(), "name" = S.name))
	data["sectors"] = sector_data
	var/obj/item/beacon/chosen = get_beacon()
	data["beacon"] = chosen ? REF(chosen) : null
	var/list/beacon_data = list()
	for(var/obj/item/beacon/B as anything in telesci_beacons())
		var/datum/telesci_sector/S = telesci_sector_of_turf(get_turf(B), sectors)
		beacon_data += list(list("ref" = REF(B), "name" = B.name, "sector" = S ? S.name : "poza zasięgiem czujników"))
	data["beacons"] = beacon_data
	data["log"] = shot_log
	return data

/obj/machinery/computer/telescience/ui_act(action, params)
	. = ..()
	if(.)
		return
	switch(action)
		if("set_tab")
			tab = params["tab"] == "beacon" ? "beacon" : "coords"
			return TRUE
		if("set_sector")
			sector_key = "[params["key"]]"
			return TRUE
		if("set_x")
			var/value = text2num("[params["value"]]")
			if(isnum(value))
				entered_x = round(clamp(value, -10000, 10000), 0.01)
			return TRUE
		if("set_y")
			var/value = text2num("[params["value"]]")
			if(isnum(value))
				entered_y = round(clamp(value, -10000, 10000), 0.01)
			return TRUE
		if("select_beacon")
			var/obj/item/beacon/B = locate(params["ref"]) in GLOB.teleportbeacons
			beacon_ref = B ? WEAKREF(B) : null
			return TRUE
		if("scan")
			playsound(src, 'sound/machines/terminal_prompt_confirm.ogg', 30, TRUE)
			scan(usr)
			return TRUE
		if("send")
			fire(TELESCI_SEND, usr)
			return TRUE
		if("receive")
			fire(TELESCI_RECEIVE, usr)
			return TRUE
		if("portal")
			fire(TELESCI_PORTAL, usr)
			return TRUE

/obj/item/circuitboard/computer/telescience
	name = "konsola telenauki (płytka komputera)"
	icon_state = "science"
	build_path = /obj/machinery/computer/telescience

/datum/design/board/telescience_console
	name = "Projekt komputera (konsola telenauki)"
	desc = "Płytka drukowana: konsola telenauki, która steruje telepadem."
	id = "telesci_console"
	build_path = /obj/item/circuitboard/computer/telescience
	category = list("Teleportation Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/bluespace_travel/New()
	. = ..()
	design_ids += list("telesci_pad", "telesci_console", "telesci_manual")

/// Podręcznik: zasada wzoru bez liczb, liczby wyznacza gracz
/obj/item/book/manual/telescience_goon
	name = "Telenauka dla początkujących"
	icon_state = "book7"
	author = "Wydział Bluespace Nanotrasen"
	title = "Telenauka dla początkujących"
	dat = {"<h2>Telenauka dla początkujących</h2>
	<p>Konsola telenauki nie przyjmuje prawdziwych współrzędnych. Każdą wpisaną liczbę najpierw <b>mnoży</b> przez ukryty mnożnik,
	a potem <b>odejmuje</b> od wyniku ukryte przesunięcie. Oś X i oś Y mają własny mnożnik i własne przesunięcie.</p>
	<p>Mnożnik to zawsze 1, 2 albo 4. Przesunięcie to liczba całkowita od 0 do 100. Wynik musi być liczbą całkowitą
	i musi leżeć w wybranym sektorze, inaczej telepad zawodzi, a skutki bywają bardzo nieprzyjemne.</p>
	<h3>Jak wyznaczyć wartości</h3>
	<ol>
	<li>Postaw w sektorze celu GPS i odczytaj jego prawdziwe współrzędne.</li>
	<li>Wyślij na dwie różne wpisane wartości coś niewinnego (np. kartkę) i sprawdź GPS-em, gdzie wylądowało.
	Ślad energii w miejscu lądowania znika po kilku sekundach.</li>
	<li>Dwa strzały dają dwa równania na każdą oś: różnica prawdziwych współrzędnych podzielona przez różnicę wpisanych to mnożnik,
	a z niego wyliczysz przesunięcie.</li>
	<li>Skan konsoli powie ci, czy w celu jest powietrze, jaka temperatura i czy coś płonie, zanim kogoś tam wyślesz.</li>
	</ol>
	<p><b>Uwaga:</b> po każdym skoku FTL i przy niestabilności napędu konsola gubi kalibrację i trzeba liczyć od nowa.
	Rzadko konsola „strzela” w trakcie pracy i też losuje nowe przesunięcia.</p>
	<h3>Nadajniki</h3>
	<p>Włączony nadajnik lokalizacyjny pojawia się w zakładce „Nadajniki”. Teleport na nadajnik trafia dokładnie w jego kratkę
	bez żadnych obliczeń, a ściąganie bierze to, co na tej kratce stoi.</p>"}

/datum/design/telesci_manual
	name = "Podręcznik telenauki"
	desc = "Książka z zasadą działania konsoli telenauki."
	id = "telesci_manual"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 100, /datum/material/glass = 100)
	build_path = /obj/item/book/manual/telescience_goon
	category = list("Bluespace Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

#undef TELESCI_WARMUP
#undef TELESCI_RECHARGE
#undef TELESCI_LOG_SIZE

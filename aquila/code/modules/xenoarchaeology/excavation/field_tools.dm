// AQUILA - wykopaliska (nauka, PR B, XA5): licznik anomalii, próbnik, spektrometr (jeden przycisk).
// Pomysł z Baystation12 (code/modules/xenoarchaeology/tools/: ano_device_locator, core_sampler, AGPLv3) i jego
// spektrometru (tu bez minigry: jeden przycisk drukuje wynik). Sprite'y Baya xenoarcheology_scanner.dmi i Novy
// xenoarch_machines.dmi (CC-BY-SA 3.0) w aquila/icons/obj/excavation/.

/// Licznik anomalii: wskazuje najbliższy głaz z dużym artefaktem
/obj/item/excavation_locator
	name = "licznik anomalii"
	desc = "Ręczny wykrywacz anomalii w skale. Wskazuje kierunek i odległość do najbliższego głazu z dużym artefaktem."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "wave_scanner"
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = ITEM_SLOT_BELT
	/// Zasięg w polach
	var/range = 100
	var/static/list/direction_names = list(
		"[NORTH]" = "na północ",
		"[SOUTH]" = "na południe",
		"[EAST]" = "na wschód",
		"[WEST]" = "na zachód",
		"[NORTHEAST]" = "na północny wschód",
		"[NORTHWEST]" = "na północny zachód",
		"[SOUTHEAST]" = "na południowy wschód",
		"[SOUTHWEST]" = "na południowy zachód",
	)

/obj/item/excavation_locator/attack_self(mob/user)
	var/turf/here = get_turf(user)
	if(!here)
		return
	var/atom/target = excavation_nearest_anomaly(here, range)
	playsound(src, 'sound/machines/twobeep.ogg', 30, TRUE)
	if(!target)
		to_chat(user, span_notice("[src] milczy: w promieniu [range] m nie ma żadnej anomalii."))
		return
	var/distance = get_dist(here, target)
	if(!distance)
		to_chat(user, span_notice("[src] piszczy bez przerwy: anomalia jest tuż pod tobą."))
		return
	to_chat(user, span_notice("[src] wskazuje anomalię ok. [distance] m [direction_names["[get_dir(here, target)]"]]."))

/// Najbliższa ściana z głazem albo głaz na tym samym poziomie
/proc/excavation_nearest_anomaly(turf/here, range)
	var/atom/best
	var/best_distance = range + 1
	for(var/turf/closed/mineral/wall as anything in GLOB.excavation_boulder_walls)
		if(!istype(wall) || !wall.excavation_boulder || wall.z != here.z)
			continue
		var/distance = get_dist(here, wall)
		if(distance < best_distance)
			best = wall
			best_distance = distance
	for(var/obj/structure/excavation_boulder/boulder as anything in GLOB.excavation_boulders)
		var/turf/T = get_turf(boulder)
		if(!T || T.z != here.z)
			continue
		var/distance = get_dist(here, T)
		if(distance < best_distance)
			best = boulder
			best_distance = distance
	return best

/// Próbnik: pobiera próbkę z głazu albo dziwnej skały do spektrometru
/obj/item/excavation_sampler
	name = "próbnik rdzeniowy"
	desc = "Wiertło z rurką na próbkę. Próbkę ze skały albo głazu bada się w spektrometrze."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "sampler"
	w_class = WEIGHT_CLASS_SMALL

/obj/item/excavation_sampler/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag)
		return
	var/datum/component/excavatable/dig = target.GetComponent(/datum/component/excavatable)
	if(!dig)
		return
	to_chat(user, span_notice("Wbijasz [src] w [target]."))
	if(!do_after(user, 2 SECONDS, target = target))
		return
	if(QDELETED(target) || QDELETED(dig))
		return
	var/obj/item/excavation_sample/sample = new(get_turf(user))
	sample.take_from(target, dig)
	user.put_in_hands(sample)
	to_chat(user, span_notice("Pobierasz próbkę z [target]."))

/// Próbka skały: niesie dane o znalezisku dla spektrometru
/obj/item/excavation_sample
	name = "próbka skały"
	desc = "Fiolka z rdzeniem skały. Spektrometr powie, co kryje skała, z której ją pobrano."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "vial"
	w_class = WEIGHT_CLASS_TINY
	/// Nazwa skały, z której pobrano próbkę
	var/source_name
	/// Co kryje skała
	var/find_name
	/// Głębokość znaleziska
	var/find_depth = 0
	/// Czy znalezisko jest kruche
	var/delicate = FALSE

/obj/item/excavation_sample/proc/take_from(atom/source, datum/component/excavatable/dig)
	source_name = source.name
	delicate = dig.delicate
	find_depth = dig.item_depth
	if(ispath(dig.find_type, /atom))
		var/atom/find_type = dig.find_type
		find_name = initial(find_type.name)
	name = "próbka skały ([source_name])"

/// Spektrometr: jednym przyciskiem bada próbkę i drukuje wynik
/obj/machinery/excavation_spectrometer
	name = "spektrometr"
	desc = "Maszyna, która rozkłada próbkę skały na widmo i drukuje, co skała kryje, jak głęboko i czy trzeba pola zawieszenia."
	icon = 'aquila/icons/obj/excavation/machines.dmi'
	icon_state = "spectrometer"
	density = TRUE
	anchored = TRUE
	use_power = IDLE_POWER_USE
	idle_power_usage = 50
	active_power_usage = 1000
	circuit = /obj/item/circuitboard/machine/excavation_spectrometer
	/// Włożona próbka
	var/obj/item/excavation_sample/sample
	var/busy = FALSE

/obj/machinery/excavation_spectrometer/Destroy()
	QDEL_NULL(sample)
	return ..()

/obj/machinery/excavation_spectrometer/examine(mob/user)
	. = ..()
	. += span_notice(sample ? "W środku jest [sample.name]. Pusta ręka uruchamia badanie." : "Włóż próbkę z próbnika rdzeniowego.")

/obj/machinery/excavation_spectrometer/attackby(obj/item/I, mob/living/user, params)
	if(default_deconstruction_screwdriver(user, icon_state, icon_state, I))
		return
	if(default_deconstruction_crowbar(I))
		return
	if(istype(I, /obj/item/excavation_sample))
		if(sample)
			balloon_alert(user, "już jest próbka")
			return
		if(!user.transferItemToLoc(I, src))
			return
		sample = I
		balloon_alert(user, "włożono próbkę")
		return
	return ..()

/obj/machinery/excavation_spectrometer/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || busy)
		return
	if(machine_stat & (NOPOWER|BROKEN))
		balloon_alert(user, "brak zasilania")
		return
	if(!sample)
		balloon_alert(user, "brak próbki")
		return
	busy = TRUE
	use_power = ACTIVE_POWER_USE
	icon_state = "spectrometer_processing"
	playsound(src, 'sound/machines/terminal_processing.ogg', 30, TRUE)
	addtimer(CALLBACK(src, PROC_REF(finish_analysis)), 5 SECONDS)

/obj/machinery/excavation_spectrometer/proc/finish_analysis()
	busy = FALSE
	use_power = IDLE_POWER_USE
	icon_state = initial(icon_state)
	if(QDELETED(sample))
		sample = null
		return
	var/obj/item/paper/report = new(get_turf(src))
	report.name = "wynik spektrometru ([sample.source_name])"
	report.add_raw_text(excavation_spectrometer_report(sample))
	report.update_appearance()
	QDEL_NULL(sample)
	playsound(src, 'sound/machines/terminal_insert_disc.ogg', 50, TRUE)
	say("Badanie zakończone.")

/// Treść wydruku spektrometru
/proc/excavation_spectrometer_report(obj/item/excavation_sample/sample)
	var/list/lines = list("<b>Wynik spektrometru</b>", "Źródło próbki: [sample.source_name]")
	lines += "Prawdopodobne znalezisko: [sample.find_name || "nieznane"]"
	lines += "Głębokość znaleziska: [max(0, sample.find_depth - 2)]–[sample.find_depth + 2] cm"
	if(sample.delicate)
		lines += "Struktura krucha: przed odsłanianiem rozstaw pole zawieszenia, inaczej znalezisko może się rozsypać."
	else
		lines += "Struktura stabilna: pole zawieszenia nie jest potrzebne."
	return jointext(lines, "<br>")

/obj/item/circuitboard/machine/excavation_spectrometer
	name = "spektrometr (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/excavation_spectrometer
	req_components = list(
		/obj/item/stock_parts/scanning_module = 2,
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stack/sheet/glass = 1,
	)

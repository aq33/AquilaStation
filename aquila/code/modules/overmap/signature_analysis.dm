/// AQUILA - analiza sygnatury: minigra operatora rozpoznania.
/// Każdy wykryty kontakt, także nierozpoznany i daleki, ma widmo sygnatury: 8 pasm (masa, napęd, reaktor, uzbrojenie,
/// radar, tarcza, hangar, ruch). Podstawą jest wzorzec klasy okrętu (GLOB.signature_profiles), na który nakładają się
/// bieżące zachowania (praca silników, strzały, manewry). Widmo jest zaszumione: szum maleje z czasem obserwacji, szybciej
/// w teleskopie i podczerwieni, a impuls radaru daje czysty odczyt od razu (i zdradza nas nasłuchowi wroga).
/// Operator porównuje widmo z katalogiem wzorców okrętu i klasyfikuje kontakt. Klasyfikacja jest wspólna dla konsol okrętu:
/// nadaje kontaktowi nazwę klasy i kolor na radarze (cywil albo wróg), zanim okręt podejdzie na odległość rozpoznania.
/// Poprawna klasyfikacja okrętu z fałszywym cywilnym IFF demaskuje go (civilians.dm). Klasyfikacja nie daje namiaru
/// ani zasięgu broni i nie zdejmuje kary za ostrzał prawdziwego cywila.
/// Katalog na starcie zna cywilów i kilka podstawowych klas, a każdą klasę rozpoznaną z bliska dopisuje sam.

/// Obserwacja (dziesiąte części sekundy), po której widmo jest czyste
#define SIGNATURE_FULL_OBSERVATION (40 SECONDS)
/// Teleskop albo podczerwień trzymające kontakt przyspieszają obserwację tyle razy
#define SIGNATURE_FOCUSED_RATE 2
/// Najmniejsza jakość odczytu, przy której wolno sklasyfikować kontakt
#define SIGNATURE_MIN_QUALITY 0.35
/// Ile trzeba odczekać, zanim ten sam kontakt da się sklasyfikować ponownie
#define SIGNATURE_RECLASSIFY_COOLDOWN (20 SECONDS)
/// Największe odchylenie pasma przy zerowej jakości odczytu
#define SIGNATURE_NOISE 0.55

/// Nazwy pasm widma, w kolejności wartości wzorca
GLOBAL_LIST_INIT(signature_band_names, list("Masa", "Napęd", "Reaktor", "Uzbrojenie", "Radar", "Tarcza", "Hangar", "Ruch"))

/// Wzorce sygnatur klas okrętów: typ => 8 wartości 0-1 (kolejność jak w GLOB.signature_band_names).
/// Podtypy bez własnego wpisu mają wzorzec i nazwę klasy najbliższego przodka z tej listy.
/// Cywil i okręt wojenny podobnej wielkości różnią się reaktorem, uzbrojeniem i ruchem: tak wychodzi fałszywy IFF.
GLOBAL_LIST_INIT(signature_profiles, list(
	// Cywile
	/obj/structure/overmap/nanotrasen/mining_cruiser/aquila_hex_freighter/civilian = list(0.58, 0.30, 0.28, 0.08, 0.12, 0, 0, 0.10),
	/obj/structure/overmap/nanotrasen/mining_cruiser/aquila_hex_freighter/civilian/independent = list(0.55, 0.38, 0.22, 0.05, 0.05, 0, 0, 0.14),
	// Syndykat
	/obj/structure/overmap/syndicate/ai = list(0.32, 0.60, 0.45, 0.55, 0.30, 0, 0, 0.60),
	/obj/structure/overmap/syndicate/ai/mako_carrier = list(0.36, 0.50, 0.50, 0.30, 0.30, 0, 0.60, 0.45),
	/obj/structure/overmap/syndicate/ai/mako_flak = list(0.42, 0.55, 0.55, 0.70, 0.40, 0, 0, 0.50),
	/obj/structure/overmap/syndicate/ai/gunboat = list(0.40, 0.66, 0.50, 0.78, 0.45, 0, 0, 0.62),
	/obj/structure/overmap/syndicate/ai/destroyer = list(0.55, 0.55, 0.62, 0.82, 0.45, 0, 0, 0.50),
	/obj/structure/overmap/syndicate/ai/destroyer/flak = list(0.62, 0.50, 0.62, 0.90, 0.50, 0, 0, 0.45),
	/obj/structure/overmap/syndicate/ai/destroyer/elite = list(0.55, 0.62, 0.76, 0.93, 0.45, 0, 0, 0.56),
	/obj/structure/overmap/syndicate/ai/cruiser = list(0.70, 0.50, 0.70, 0.85, 0.55, 0, 0, 0.40),
	/obj/structure/overmap/syndicate/ai/cruiser/elite = list(0.72, 0.55, 0.84, 0.95, 0.55, 0, 0, 0.45),
	/obj/structure/overmap/syndicate/ai/assault_cruiser = list(0.66, 0.45, 0.68, 0.78, 0.40, 0, 0, 0.35),
	/obj/structure/overmap/syndicate/ai/assault_cruiser/boarding_frigate = list(0.62, 0.55, 0.55, 0.45, 0.35, 0, 0.35, 0.55),
	/obj/structure/overmap/syndicate/ai/carrier = list(0.80, 0.48, 0.68, 0.40, 0.45, 0, 0.85, 0.30),
	/obj/structure/overmap/syndicate/ai/carrier/elite = list(0.82, 0.50, 0.78, 0.50, 0.45, 0, 0.95, 0.32),
	/obj/structure/overmap/syndicate/ai/conflagration = list(0.40, 0.45, 0.80, 0.90, 0.30, 0, 0, 0.40),
	/obj/structure/overmap/syndicate/ai/conflagration/elite = list(0.42, 0.48, 0.92, 0.96, 0.30, 0, 0, 0.42),
	/obj/structure/overmap/syndicate/ai/submarine = list(0.50, 0.15, 0.48, 0.60, 0.05, 0, 0, 0.38),
	/obj/structure/overmap/syndicate/ai/submarine/elite = list(0.52, 0.15, 0.58, 0.72, 0.05, 0, 0, 0.40),
	/obj/structure/overmap/syndicate/ai/kadesh = list(0.75, 0.50, 0.90, 0.75, 0.70, 0, 0, 0.40),
	/obj/structure/overmap/syndicate/ai/battleship = list(0.90, 0.50, 0.88, 0.92, 0.60, 0, 0.20, 0.25),
	/obj/structure/overmap/syndicate/ai/fistofsol = list(0.95, 0.55, 0.95, 0.95, 0.70, 0, 0.90, 0.30),
	/obj/structure/overmap/syndicate/ai/fighter = list(0.10, 0.85, 0.20, 0.40, 0.10, 0, 0, 0.95),
	/obj/structure/overmap/syndicate/ai/bomber = list(0.14, 0.75, 0.22, 0.55, 0.10, 0, 0, 0.85),
	// Piraci
	/obj/structure/overmap/spacepirate/ai = list(0.34, 0.72, 0.40, 0.50, 0.15, 0, 0, 0.78),
	/obj/structure/overmap/spacepirate/ai/nt_missile = list(0.36, 0.75, 0.42, 0.64, 0.15, 0, 0, 0.80),
	/obj/structure/overmap/spacepirate/ai/syndie_gunboat = list(0.45, 0.62, 0.48, 0.66, 0.20, 0, 0, 0.70),
	/obj/structure/overmap/spacepirate/ai/dreadnought = list(0.92, 0.45, 0.85, 0.92, 0.40, 0, 0.30, 0.25),
	// Inni
	/obj/structure/overmap/hostile/ai/alicorn = list(0.88, 0.55, 0.95, 0.90, 0.75, 0.40, 0.80, 0.40),
))

/// Typy bez własnego wzorca, które wyglądają jak inna klasa (ta sama nazwa okrętu): typ => klasa z GLOB.signature_profiles
GLOBAL_LIST_INIT(signature_class_aliases, list(
	/obj/structure/overmap/spacepirate/ai/boarding = /obj/structure/overmap/spacepirate/ai/nt_missile,
))

/// Klasy, które katalog okrętu gracza zna od startu rundy
GLOBAL_LIST_INIT(signature_catalog_start, list(
	/obj/structure/overmap/nanotrasen/mining_cruiser/aquila_hex_freighter/civilian,
	/obj/structure/overmap/nanotrasen/mining_cruiser/aquila_hex_freighter/civilian/independent,
	/obj/structure/overmap/syndicate/ai,
	/obj/structure/overmap/syndicate/ai/gunboat,
	/obj/structure/overmap/syndicate/ai/destroyer,
	/obj/structure/overmap/syndicate/ai/cruiser,
	/obj/structure/overmap/syndicate/ai/carrier,
	/obj/structure/overmap/spacepirate/ai,
))

/obj/structure/overmap
	/// AQUILA - lazy list, kontakt => czas obserwacji (dziesiąte części sekundy) do analizy sygnatury
	var/list/signature_observation
	/// AQUILA - lazy list, kontakt => klasa (typ z GLOB.signature_profiles), którą nadał mu operator rozpoznania
	var/list/signature_classes
	/// AQUILA - lazy list, kontakt => world.time, od którego wolno go znowu sklasyfikować
	var/list/signature_class_cooldowns
	/// AQUILA - lazy list klas (typów), które zna katalog wzorców tego okrętu
	var/list/signature_catalog
	/// AQUILA - lazy list, kontakt => stałe przesunięcia szumu pasm (-1..1), skalowane przez słabość odczytu
	var/list/signature_noise

/// Klasa sygnatury typu: on sam albo najbliższy przodek z wzorcem; null, gdy żaden nie ma wzorca
/proc/signature_class_of_type(path)
	for(var/current = path; current && current != /obj/structure/overmap; current = type2parent(current))
		if(GLOB.signature_profiles[current])
			return current
		if(GLOB.signature_class_aliases[current])
			return GLOB.signature_class_aliases[current]
	return null

/// Nazwa klasy sygnatury w katalogu: nazwa typu z definicji
/proc/signature_class_name(path)
	var/obj/structure/overmap/prototype = path
	return initial(prototype.name)

/// Czy klasa jest cywilna (katalog pokazuje ją na niebiesko, kontakt dostaje kolor cywila)
/proc/signature_class_civilian(path)
	var/obj/structure/overmap/prototype = path
	return initial(prototype.civilian)

/// Klasa sygnatury tego okrętu (prawdziwa, bez względu na transponder)
/obj/structure/overmap/proc/signature_class()
	return signature_class_of_type(type)

/// Bieżące widmo okrętu bez szumu: wzorzec klasy plus to, co okręt właśnie robi
/obj/structure/overmap/proc/signature_spectrum()
	var/list/profile = GLOB.signature_profiles[signature_class()]
	if(!profile)
		var/size = clamp(get_base_signature() / 1.3, 0, 1)
		profile = list(size, 0.5, size * 0.8, 0.4, 0.2, 0, 0, 0.4)
	var/list/bands = profile.Copy()
	bands[2] = min(1, bands[2] + thrust_heat * 0.35)
	if(world.time < last_weapon_fire + 10 SECONDS)
		bands[4] = min(1, bands[4] + 0.25)
	if(last_radar_pulse && world.time < last_radar_pulse + RADAR_VISIBILITY_PENALTY)
		bands[5] = min(1, bands[5] + 0.3)
	bands[8] = min(1, bands[8] + clamp(abs(angular_velocity) / 8, 0, 0.3))
	return bands

/// Jakość odczytu sygnatury target przez nasze sensory, 0 (sam szum) do 1 (czysty odczyt)
/obj/structure/overmap/proc/signature_quality(obj/structure/overmap/target)
	// Impuls radaru, który sięga kontaktu, daje czysty odczyt od razu
	if(last_radar_pulse)
		var/lidar = get_player_lidar_range(target)
		if(lidar > 0 && lidar >= overmap_dist(src, target))
			return 1
	var/quality = clamp(LAZYACCESS(signature_observation, target) / SIGNATURE_FULL_OBSERVATION, 0, 1)
	// Słaby sygnał (daleki kontakt) nie wyostrzy się do końca
	if(target.is_sensor_visible(src) < SENSOR_VISIBILITY_TARGETABLE)
		quality = min(quality, 0.6)
	// Zamaskowany okręt (maska tarczy, okręt podprzestrzenny) zostaje mglisty
	if(target.sensor_signature < 0.5)
		quality *= 0.75
	return round(quality, 0.01)

/// Widmo target tak, jak je widzą nasze sensory: wartości pasm z szumem zależnym od jakości odczytu
/obj/structure/overmap/proc/signature_reading(obj/structure/overmap/target)
	var/quality = signature_quality(target)
	var/noise = (1 - quality) * SIGNATURE_NOISE
	// Szum jest stały dla kontaktu (losowany raz) i maleje z jakością: odczyt zbiega do prawdziwego widma,
	// a patrzenie na kolejne aktualizacje i uśrednianie nic nie daje
	var/list/offsets = LAZYACCESS(signature_noise, target)
	if(!offsets)
		offsets = list()
		for(var/i in 1 to length(GLOB.signature_band_names))
			offsets += rand(-100, 100) / 100
		LAZYSET(signature_noise, target, offsets)
	var/list/spectrum = target.signature_spectrum()
	var/list/bands = list()
	for(var/i in 1 to length(spectrum))
		bands += round(clamp(spectrum[i] + offsets[i] * noise, 0.02, 1), 0.01)
	return list("bands" = bands, "quality" = quality)

/// Obserwacja kontaktów przez stanowisko rozpoznania: rośnie dla widocznych, znika dla tych, których już nie widać
/obj/structure/overmap/proc/update_signature_observation(delta_time)
	// Kontakt, którego chwilowo nie widać, traci obserwację stopniowo, a nie od razu (migotanie na granicy zasięgu)
	for(var/obj/structure/overmap/target as anything in signature_observation?.Copy())
		if(QDELETED(target) || target.z != z)
			LAZYREMOVE(signature_observation, target)
			LAZYREMOVE(signature_noise, target)
		else if(target.is_sensor_visible(src) < SENSOR_VISIBILITY_FAINT)
			var/left = signature_observation[target] - delta_time * 10 * SIGNATURE_FOCUSED_RATE
			if(left <= 0)
				LAZYREMOVE(signature_observation, target)
				LAZYREMOVE(signature_noise, target)
			else
				signature_observation[target] = left
	for(var/obj/structure/overmap/target as anything in current_system?.system_contents)
		if(!istype(target) || target == src || QDELETED(target) || target.z != z || target.faction == faction || istype(target, /obj/structure/overmap/asteroid))
			continue
		if(target.is_sensor_visible(src) < SENSOR_VISIBILITY_FAINT)
			continue
		var/held_by = LAZYACCESS(sensor_contact_suites, target)
		var/rate = (held_by == SENSOR_TELESCOPE || held_by == SENSOR_INFRARED) ? SIGNATURE_FOCUSED_RATE : 1
		LAZYSET(signature_observation, target, min(SIGNATURE_FULL_OBSERVATION, LAZYACCESS(signature_observation, target) + delta_time * 10 * rate))
	for(var/obj/structure/overmap/target as anything in signature_classes?.Copy())
		if(QDELETED(target) || target.z != z)
			LAZYREMOVE(signature_classes, target)
			LAZYREMOVE(signature_class_cooldowns, target)

// Listy analizy sygnatury trzymają okręty jako klucze: czyścimy usunięte co slowprocess każdego okrętu, także bez
// działającego stanowiska rozpoznania (inaczej zniszczony kontakt nie przechodził GC)
/obj/structure/overmap/prune_sensor_memory()
	. = ..()
	for(var/datum/target as anything in signature_observation?.Copy())
		if(QDELETED(target))
			LAZYREMOVE(signature_observation, target)
	for(var/datum/target as anything in signature_noise?.Copy())
		if(QDELETED(target))
			LAZYREMOVE(signature_noise, target)
	for(var/datum/target as anything in signature_classes?.Copy())
		if(QDELETED(target))
			LAZYREMOVE(signature_classes, target)
	for(var/datum/target as anything in signature_class_cooldowns?.Copy())
		if(QDELETED(target))
			LAZYREMOVE(signature_class_cooldowns, target)

/// Katalog wzorców tego okrętu (tworzony przy pierwszym użyciu z klas startowych)
/obj/structure/overmap/proc/get_signature_catalog()
	if(!signature_catalog)
		signature_catalog = GLOB.signature_catalog_start.Copy()
	return signature_catalog

/// Dopisuje do katalogu klasę okrętu rozpoznanego z bliska (prawdziwa tożsamość, nie transponder)
/obj/structure/overmap/proc/learn_signature_class(obj/structure/overmap/target)
	if(target.fake_iff_name)
		return
	var/class = target.signature_class()
	if(class)
		var/list/catalog = get_signature_catalog()
		catalog |= class

/// Klasa, którą operator nadał kontaktowi, albo null
/obj/structure/overmap/proc/get_signature_classification(obj/structure/overmap/target)
	return LAZYACCESS(signature_classes, target)

/// Operator nadaje kontaktowi klasę z katalogu. Zwraca komunikat dla operatora albo null, gdy się nie da.
/obj/structure/overmap/proc/classify_contact(obj/structure/overmap/target, class)
	if(!istype(target) || QDELETED(target) || target.z != z || target == src)
		return null
	if(!class)
		LAZYREMOVE(signature_classes, target)
		return "Kontakt [get_contact_number(target)]: klasyfikacja zdjęta."
	if(!(class in get_signature_catalog()))
		return null
	if(world.time < LAZYACCESS(signature_class_cooldowns, target))
		return "Kontakt [get_contact_number(target)]: sygnatura jeszcze się nie zmieniła, poczekaj przed ponowną klasyfikacją."
	if(signature_quality(target) < SIGNATURE_MIN_QUALITY)
		return "Kontakt [get_contact_number(target)]: za słaby odczyt sygnatury. Obserwuj go dłużej albo oświetl radarem."
	LAZYSET(signature_classes, target, class)
	LAZYSET(signature_class_cooldowns, target, world.time + SIGNATURE_RECLASSIFY_COOLDOWN)
	if(target.fake_iff_name && target.signature_class() == class)
		target.reveal_fake_iff("analiza sygnatury")
	return "Kontakt [get_contact_number(target)] sklasyfikowany jako [signature_class_name(class)]."

/// Czy kontakt wygląda teraz na cywila: rozpoznany cywil (albo fałszywy IFF) lub klasyfikacja cywilna
/obj/structure/overmap/proc/contact_shown_civilian(obj/structure/overmap/target, identified)
	if(identified)
		return !!target.looks_civilian()
	var/class = get_signature_classification(target)
	return class && signature_class_civilian(class)

// Nierozpoznany kontakt z klasyfikacją nosi nazwę klasy z dopiskiem, że to odczyt sygnatury
/obj/structure/overmap/get_contact_label(obj/structure/overmap/target, identified)
	if(!identified)
		var/class = get_signature_classification(target)
		if(class)
			return "Kontakt [get_contact_number(target)]: [signature_class_name(class)] (sygn.)"
	return ..()

/obj/machinery/computer/ship/dradis/sensors/process(delta_time)
	. = ..()
	if(. && linked && !linked.ai_controlled)
		linked.update_signature_observation(delta_time)

/obj/machinery/computer/ship/dradis/sensors/ui_act(action, params)
	if(action == "classify" && !is_sensor_readonly(usr) && linked && !isobserver(usr))
		var/obj/structure/overmap/target = locate(params["id"])
		var/class = params["class"] ? text2path(params["class"]) : null
		var/message = linked.classify_contact(target, class)
		if(message)
			to_chat(usr, "<span class='notice'>[message]</span>")
		return TRUE
	return ..()

/obj/machinery/computer/ship/dradis/add_scope_data(list/data)
	. = ..()
	if(!linked || linked.ai_controlled)
		return
	var/analysis = !QDELETED(linked.sensor_console)
	data["signature_analysis"] = analysis
	if(!analysis)
		return
	for(var/list/contact as anything in data["contacts"])
		var/obj/structure/overmap/OM = locate(contact["id"])
		if(!istype(OM))
			continue
		var/identified = contact["identified"]
		if(identified)
			linked.learn_signature_class(OM)
		var/class = linked.get_signature_classification(OM)
		contact["civilian"] = linked.contact_shown_civilian(OM, identified)
		contact["classified"] = class ? signature_class_name(class) : null
		contact["classified_id"] = class ? "[class]" : null
		contact["classified_hostile"] = class ? !signature_class_civilian(class) : FALSE
		contact["class_wait"] = max(0, round((LAZYACCESS(linked.signature_class_cooldowns, OM) - world.time) / 10))
		if(OM.faction != linked.faction)
			contact["signature"] = linked.signature_reading(OM)
	var/list/catalog = list()
	for(var/class in linked.get_signature_catalog())
		catalog += list(list(
			"id" = "[class]",
			"name" = signature_class_name(class),
			"civilian" = !!signature_class_civilian(class),
			"bands" = GLOB.signature_profiles[class],
		))
	data["signature_catalog"] = catalog
	data["signature_bands"] = GLOB.signature_band_names
	data["signature_min_quality"] = SIGNATURE_MIN_QUALITY

#undef SIGNATURE_FULL_OBSERVATION
#undef SIGNATURE_FOCUSED_RATE
#undef SIGNATURE_MIN_QUALITY
#undef SIGNATURE_RECLASSIFY_COOLDOWN
#undef SIGNATURE_NOISE

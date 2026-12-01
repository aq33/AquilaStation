// AQUILA - powierzchnia planety. Powstaje przy pierwszym lądowaniu (jak w Shiptest: planeta, której nikt nie odwiedza,
// nic nie kosztuje) w kwadracie surface_size typu planety w rezerwacji turfów (większym, gdy wypadnie duża ruina główna). Kolejność jak w Shiptest: krawędź, teren
// z generatora, lądowiska, ruiny, rośliny i zwierzęta, pogoda. Znika, kiedy okręt odlatuje z układu, a na powierzchni
// nie został nikt żywy (planet_lifecycle.dm).

/datum/planet_surface
	var/obj/structure/overmap/planet/planet
	var/datum/planet_type/planet_type
	var/datum/turf_reservation/reservation
	var/area/planet/surface/surface_area
	var/area/planet/surface/cave_area
	var/state = PLANET_SURFACE_NONE
	/// Bok kwadratu bieżącej powierzchni
	var/size = PLANET_SURFACE_SIZE
	/// Siatki prefiksowe do oceny lądowisk (tylko podczas wyznaczania)
	var/list/landing_safe_sums
	var/list/landing_blocked_sums
	/// Bez ruin (testy mechanik, które nie dotyczą ruin: mała, szybka powierzchnia)
	var/skip_ruins = FALSE
	/// Ruina główna wybrana przed rezerwacją (od niej zależy rozmiar)
	var/datum/map_template/ruin/main_ruin
	/// Środki lądowisk -> nazwa lądowiska
	var/list/landing_zones = list()
	/// Pola lądowisk (pole -> TRUE): generator nie stawia na nich roślin ani zwierząt
	var/list/landing_zone_turfs = list()
	/// Ruiny wczytane na tej powierzchni (szablony)
	var/list/loaded_ruins = list()
	/// Obszary ruin na tej powierzchni (pod dachem: pogoda słychać tu stłumioną)
	var/list/ruin_areas = list()
	/// Rezerwacja zwalniana w tle po unload() (testy czekają, aż zniknie)
	var/datum/turf_reservation/releasing_reservation
	/// Bieżąca pogoda i timer następnej
	var/datum/weather/current_weather
	var/weather_timer

/// Rezerwacja pod powierzchnię planety bez zmiany pól na kosmos: zwykła rezerwacja robi ChangeTurf na każdym z ok.
/// 36 tys. pól w jednej pętli bez CHECK_TICK (kilka sekund zawieszenia serwera), a generator i tak nadpisuje każde pole
/// (krawędź i teren) już z oddawaniem czasu. ChangeTurf(null) kończy się od razu.
/datum/turf_reservation/planet
	turf_type = null

// Reserve() i Release() bez ..(): bazowe robią na każde pole liniowe |= i -= na listach dziesiątek tysięcy pól (n² porównań,
// 1-4 s zawieszenia serwera przy każdej powierzchni). Tu listy są budowane raz (LEGACY_OVERRIDES.md).
/datum/turf_reservation/planet/Reserve(width, height, zlevel)
	if(width > world.maxx || height > world.maxy || width < 1 || height < 1)
		return FALSE
	var/list/avail = SSmapping.unused_turfs["[zlevel]"]
	var/turf/BL
	var/turf/TR
	var/list/turf/final
	var/passing = FALSE
	for(var/turf/candidate as anything in avail)
		CHECK_TICK
		BL = candidate
		if(!(BL.flags_1 & UNUSED_RESERVATION_TURF_1))
			continue
		if(BL.x + width > world.maxx || BL.y + height > world.maxy)
			continue
		TR = locate(BL.x + width - 1, BL.y + height - 1, BL.z)
		if(!(TR.flags_1 & UNUSED_RESERVATION_TURF_1))
			continue
		final = block(BL, TR)
		if(!final)
			continue
		passing = TRUE
		for(var/turf/checking as anything in final)
			if(!(checking.flags_1 & UNUSED_RESERVATION_TURF_1))
				passing = FALSE
				break
		if(passing)
			break
	if(!passing || !istype(BL) || !istype(TR))
		return FALSE
	bottom_left_coords = list(BL.x, BL.y, BL.z)
	top_right_coords = list(TR.x, TR.y, TR.z)
	reserved_turfs = final.Copy()
	for(var/turf/T as anything in final)
		T.flags_1 &= ~UNUSED_RESERVATION_TURF_1
		SSmapping.used_turfs[T] = src
	// Wolne pola poziomu bez naszych: jedno przejście zamiast usuwania pole po polu
	var/list/still_free = list()
	for(var/turf/T as anything in avail)
		if(T.flags_1 & UNUSED_RESERVATION_TURF_1)
			still_free += T
	SSmapping.unused_turfs["[zlevel]"] = still_free
	src.width = width
	src.height = height
	return TRUE

/datum/turf_reservation/planet/Release()
	var/list/turfs = reserved_turfs
	reserved_turfs = list()
	if(!length(turfs))
		return
	// Wpisy tej rezerwacji z used_turfs: jedno przejście zamiast -= pole po polu
	var/list/kept = list()
	for(var/turf/T as anything in SSmapping.used_turfs)
		var/datum/turf_reservation/owner = SSmapping.used_turfs[T]
		if(owner != src)
			kept[T] = owner
	SSmapping.used_turfs = kept
	for(var/turf/T as anything in turfs)
		T.empty(RESERVED_TURF_TYPE, RESERVED_TURF_TYPE, null, TRUE)
		T.flags_1 |= UNUSED_RESERVATION_TURF_1
		T.flags_1 &= ~NO_RUINS_1
		GLOB.areas_by_type[world.area].contents += T
		CHECK_TICK
	// Wolne pola wracają do puli poziomu jednym dopisaniem: Reserve() usunęło je z puli, więc nie ma duplikatów
	var/z_key = "[bottom_left_coords[3]]"
	if(!SSmapping.unused_turfs[z_key])
		SSmapping.unused_turfs[z_key] = list()
	var/list/free = SSmapping.unused_turfs[z_key]
	free += turfs

/// Zwolnienie rezerwacji powierzchni poza Destroy (zwalnianie usypia na tysiącach pól, a spanie w Destroy jest zabronione)
/proc/planet_release_reservation(datum/turf_reservation/reservation)
	if(QDELETED(reservation))
		return
	for(var/turf/T as anything in reservation.reserved_turfs)
		for(var/obj/effect/landmark/L in T)
			qdel(L)
		// turf/empty pomija porty dokowania: wolne miejsca do lądowania nie mogą zostać w zwolnionej rezerwacji
		for(var/obj/docking_port/stationary/port in T)
			if(!port.docked)
				qdel(port, TRUE)
		PLANET_CHECK_TICK
	reservation.Release()
	qdel(reservation)

/datum/planet_surface/New(obj/structure/overmap/planet/new_planet)
	. = ..()
	planet = new_planet
	planet_type = new_planet.planet_type

/datum/planet_surface/Destroy(force)
	unload()
	releasing_reservation = null
	planet = null
	planet_type = null
	return ..()

/// Lewy dolny róg kwadratu
/datum/planet_surface/proc/bottom_left()
	if(!reservation)
		return
	return locate(reservation.bottom_left_coords[1], reservation.bottom_left_coords[2], reservation.bottom_left_coords[3])

/// Czy pole leży na powierzchni tej planety (krawędź też się liczy)
/datum/planet_surface/proc/contains(turf/T)
	return T && reservation && SSmapping.used_turfs[T] == reservation

/// Środek powierzchni
/datum/planet_surface/proc/center()
	var/turf/bl = bottom_left()
	if(bl)
		return locate(bl.x + round(size / 2), bl.y + round(size / 2), bl.z)

/// Pola wewnątrz krawędzi
/datum/planet_surface/proc/inner_turfs()
	var/turf/bl = bottom_left()
	if(!bl)
		return list()
	return block(locate(bl.x + PLANET_EDGE_WIDTH, bl.y + PLANET_EDGE_WIDTH, bl.z), locate(bl.x + size - 1 - PLANET_EDGE_WIDTH, bl.y + size - 1 - PLANET_EDGE_WIDTH, bl.z))

/// Buduje powierzchnię. Może trwać kilka sekund (PLANET_CHECK_TICK), więc wołać asynchronicznie.
/datum/planet_surface/proc/generate()
	if(state != PLANET_SURFACE_NONE)
		return state == PLANET_SURFACE_READY
	state = PLANET_SURFACE_GENERATING
	var/start_time = REALTIMEOFDAY
	main_ruin = skip_ruins ? null : pick_main_ruin()
	size = planet_type.surface_size
	if(main_ruin && !main_ruin_fits(main_ruin, size))
		size = PLANET_SURFACE_SIZE_LARGE
	reservation = SSmapping.RequestBlockReservation(size, size, null, /datum/turf_reservation/planet)
	if(!reservation || QDELETED(src))
		state = PLANET_SURFACE_NONE
		reservation = null
		message_admins("Planeta [planet]: brak miejsca na powierzchnię w rezerwacji.")
		if(planet)
			SEND_SIGNAL(planet, COMSIG_PLANET_SURFACE_READY, FALSE)
		return FALSE
	reservation.overmap_fallback = planet
	planet.roomReservation = reservation
	surface_area = new planet_type.surface_area_type
	surface_area.setup("[surface_area.name] ([planet.name])")
	surface_area.always_unpowered = TRUE
	cave_area = new planet_type.cave_area_type
	cave_area.setup("[cave_area.name] ([planet.name])")
	cave_area.always_unpowered = TRUE

	var/turf/bl = bottom_left()
	var/list/all_turfs = block(bl, locate(bl.x + size - 1, bl.y + size - 1, bl.z))
	var/list/inner = inner_turfs()
	var/edge_high = size - 1 - PLANET_EDGE_WIDTH
	// Krawędź: nieprzebyte skały (z współrzędnych: odejmowanie list tej wielkości to n² porównań w jednym ticku).
	// Flaga ruin/lądowisk z poprzedniej powierzchni w tym miejscu nie może zostać (ChangeTurf na ten sam typ jej nie czyści).
	for(var/turf/T as anything in all_turfs)
		T.flags_1 &= ~NO_RUINS_1
		var/local_x = T.x - bl.x
		var/local_y = T.y - bl.y
		if(local_x >= PLANET_EDGE_WIDTH && local_x <= edge_high && local_y >= PLANET_EDGE_WIDTH && local_y <= edge_high)
			continue
		var/area/old_area = T.loc
		surface_area.contents += T
		T.change_area(old_area, surface_area)
		T.ChangeTurf(planet_type.edge_turf_type, planet_type.edge_turf_type, CHANGETURF_IGNORE_AIR | CHANGETURF_DEFER_CHANGE)
		PLANET_CHECK_TICK
	// Czasy etapów do logu (generowanie potrafiło trwać minutami: widać, który etap)
	var/list/phase_times = list()
	var/phase_start = REALTIMEOFDAY
	var/datum/planet_generator/generator = new planet_type.generator_type(inner[1], size - 2 * PLANET_EDGE_WIDTH, surface_area, cave_area)
	generator.generate_turfs(inner)
	for(var/turf/T as anything in all_turfs)
		T.AfterChange(CHANGETURF_IGNORE_AIR)
		PLANET_CHECK_TICK
	phase_times["terrain"] = REALTIMEOFDAY - phase_start
	phase_start = REALTIMEOFDAY
	// Jak w Shiptest: najpierw główna ruina przy górnej krawędzi, potem lądowiska z dala od niej, potem małe ruiny
	place_main_ruin()
	phase_times["main ruin"] = REALTIMEOFDAY - phase_start
	phase_start = REALTIMEOFDAY
	make_landing_zones(inner)
	phase_times["landing zones"] = REALTIMEOFDAY - phase_start
	phase_start = REALTIMEOFDAY
	if(!skip_ruins)
		place_ruins(inner)
	phase_times["small ruins"] = REALTIMEOFDAY - phase_start
	phase_start = REALTIMEOFDAY
	generator.populate_turfs(inner, landing_zone_turfs)
	qdel(generator)
	phase_times["population"] = REALTIMEOFDAY - phase_start
	phase_start = REALTIMEOFDAY
	// Greeble z biomów po ruinach i populacji (nie stają na ruinach ani lądowiskach). Atmosfera serwera stoi tylko na czas
	// wczytywania szablonów (podmuchy przesuwały niezainicjalizowane przedmioty), a nie przez całe generowanie.
	lazy_template_load_started()
	load_greebles()
	lazy_template_load_finished()
	phase_times["greebles"] = REALTIMEOFDAY - phase_start
	phase_start = REALTIMEOFDAY
	for(var/turf/T as anything in all_turfs)
		T.air_update_turf()
		PLANET_CHECK_TICK
	phase_times["air"] = REALTIMEOFDAY - phase_start
	if(QDELETED(src))
		return FALSE
	// Punkty pomiarowe dla skanera naukowców (survey_scanner.dm): przy żyłach, anomaliach i ruinach
	place_survey_points(inner)
	state = PLANET_SURFACE_READY
	schedule_weather()
	var/list/phase_text = list()
	for(var/phase in phase_times)
		phase_text += "[phase] [phase_times[phase] / 10]"
	log_mapping("Planet [planet] surface generated in [(REALTIMEOFDAY - start_time) / 10] s at [AREACOORD(bl)] ([jointext(phase_text, ", ")] s)")
	SEND_SIGNAL(planet, COMSIG_PLANET_SURFACE_READY, TRUE)
	return TRUE

/// Wyznacza lądowiska: kwadraty 31 × 31 z gruntem bez lawy, skał i zwierząt (jak w Bayu). Najpierw szuka miejsc,
/// które już są w większości przejezdne, a jeśli takich nie ma, czyści teren pod lądowisko. Najpierw wybiera komplet
/// miejsc, dopiero potem czyści teren: na małej powierzchni (planety karłowate) pierwsze lądowisko na środku blokowało
/// resztę, więc kolejne podejścia zaczynają od rogu.
/datum/planet_surface/proc/make_landing_zones(list/inner)
	var/static/list/zone_names = list("Lądowisko Alfa", "Lądowisko Bravo", "Lądowisko Charlie", "Lądowisko Delta")
	var/turf/bl = bottom_left()
	var/radius = round(PLANET_LANDING_ZONE_SIZE / 2)
	var/min_coord = PLANET_EDGE_WIDTH + radius + 2
	var/max_coord = size - 1 - PLANET_EDGE_WIDTH - radius - 2
	build_landing_grid()
	var/list/best_layout = list()
	// Każde lądowisko z przeglądu całej siatki (ocena z sum prefiksowych jest tania): losowo spośród miejsc z oceną
	// bliską najlepszej, a w kolejnych podejściach pierwsze lądowisko idzie w róg, żeby zostawić miejsce na resztę
	for(var/layout_attempt in 1 to 8)
		landing_zones = list()
		for(var/i in 1 to PLANET_LANDING_ZONES)
			var/list/candidates = list()
			var/best_score = -1
			for(var/x_offset = min_coord; x_offset <= max_coord; x_offset += 3)
				for(var/y_offset = min_coord; y_offset <= max_coord; y_offset += 3)
					if(layout_attempt > 1 && i == 1 && min(x_offset - min_coord, max_coord - x_offset) > 3 && min(y_offset - min_coord, max_coord - y_offset) > 3)
						continue
					var/turf/candidate = locate(bl.x + x_offset, bl.y + y_offset, bl.z)
					var/score = landing_zone_score(candidate, radius)
					if(score < 0)
						continue
					candidates[candidate] = score
					best_score = max(best_score, score)
				PLANET_CHECK_TICK
			if(!length(candidates))
				break
			var/list/good = list()
			for(var/turf/candidate as anything in candidates)
				if(candidates[candidate] >= best_score * 0.9)
					good += candidate
			landing_zones[pick(good)] = zone_names[i]
		if(length(landing_zones) > length(best_layout))
			best_layout = landing_zones
		if(length(best_layout) >= PLANET_LANDING_ZONES)
			break
	landing_zones = list()
	landing_safe_sums = null
	landing_blocked_sums = null
	for(var/turf/zone as anything in best_layout)
		clear_landing_zone(zone, radius)
		landing_zones[zone] = best_layout[zone]
	if(length(landing_zones) < PLANET_LANDING_ZONES)
		log_mapping("Planet [planet]: only [length(landing_zones)] of [PLANET_LANDING_ZONES] landing zones fit")
		message_admins("Planeta [planet]: wyznaczono tylko [length(landing_zones)] z [PLANET_LANDING_ZONES] lądowisk.")

/// Sumy prefiksowe pól bezpiecznych i pól ruin na kwadracie powierzchni: ocena kandydata na lądowisko kosztuje stałą
/// liczbę operacji zamiast przeglądania ~1200 pól (na dużej powierzchni z ciasnym miejscem przegląd siatki trwał minuty)
/datum/planet_surface/proc/build_landing_grid()
	var/turf/bl = bottom_left()
	var/side = size + 1
	landing_safe_sums = new /list(side * side)
	landing_blocked_sums = new /list(side * side)
	for(var/i in 1 to side)
		landing_safe_sums[i] = 0
		landing_blocked_sums[i] = 0
	for(var/y in 1 to size)
		var/row = y * side
		var/previous_row = (y - 1) * side
		landing_safe_sums[row + 1] = 0
		landing_blocked_sums[row + 1] = 0
		var/safe_run = 0
		var/blocked_run = 0
		for(var/x in 1 to size)
			var/turf/T = locate(bl.x + x - 1, bl.y + y - 1, bl.z)
			if(T.flags_1 & NO_RUINS_1)
				blocked_run++
			if(!is_planet_hazard_turf(T))
				safe_run++
			landing_safe_sums[row + x + 1] = landing_safe_sums[previous_row + x + 1] + safe_run
			landing_blocked_sums[row + x + 1] = landing_blocked_sums[previous_row + x + 1] + blocked_run
		PLANET_CHECK_TICK

/// Suma z siatki prefiksowej w prostokącie (współrzędne lokalne od 0, włącznie, przycinane do kwadratu)
/datum/planet_surface/proc/landing_grid_sum(list/sums, x1, y1, x2, y2)
	x1 = clamp(x1, 0, size - 1)
	y1 = clamp(y1, 0, size - 1)
	x2 = clamp(x2, 0, size - 1)
	y2 = clamp(y2, 0, size - 1)
	var/side = size + 1
	return sums[(y2 + 1) * side + x2 + 2] - sums[y1 * side + x2 + 2] - sums[(y2 + 1) * side + x1 + 1] + sums[y1 * side + x1 + 1]

/// Ocena miejsca na lądowisko: ile pól jest już przejezdnych, -1 gdy za blisko innego lądowiska albo nachodzi na ruinę
/datum/planet_surface/proc/landing_zone_score(turf/candidate, radius)
	if(!candidate)
		return -1
	for(var/turf/other as anything in landing_zones)
		if(get_dist(other, candidate) < PLANET_LANDING_ZONE_SIZE + 4)
			return -1
	if(!landing_safe_sums)
		build_landing_grid()
	var/turf/bl = bottom_left()
	var/x = candidate.x - bl.x
	var/y = candidate.y - bl.y
	var/reach = radius + 2
	if(landing_grid_sum(landing_blocked_sums, x - reach, y - reach, x + reach, y + reach))
		return -1
	return landing_grid_sum(landing_safe_sums, x - reach, y - reach, x + reach, y + reach)

/// Czyści lądowisko: skały, lawa i przepaści zamieniają się w grunt, rośliny i obiekty bez właściciela znikają
/datum/planet_surface/proc/clear_landing_zone(turf/zone_center, radius)
	for(var/turf/T as anything in RANGE_TURFS(radius, zone_center))
		if(!contains(T))
			continue
		if(is_planet_hazard_turf(T))
			T = make_ground(T)
		T.flags_1 |= NO_RUINS_1
		landing_zone_turfs[T] = TRUE
		for(var/atom/movable/AM as anything in T)
			if(isobj(AM) && AM.density && !istype(AM, /obj/docking_port))
				qdel(AM)
			else if(isanimal_or_basicmob(AM))
				var/mob/living/animal = AM
				if(!animal.client)
					qdel(animal)
		if(T.loc != surface_area)
			var/area/old_area = T.loc
			surface_area.contents += T
			T.change_area(old_area, surface_area)
		PLANET_CHECK_TICK
	planet_type.decorate_landing_zone(src, zone_center, radius)

/// Zamienia pole w grunt planety (lądowiska, miejsca misji). Zwraca nowe pole.
/datum/planet_surface/proc/make_ground(turf/T)
	var/turf/ground_type = planet_type.ground_turf_type
	return T.ChangeTurf(ground_type, initial(ground_type.baseturfs), CHANGETURF_IGNORE_AIR)

/// Czy ruina główna mieści się na kwadracie o boku side: do szerokości wnętrza bez marginesów i do połowy jego wysokości
/datum/planet_surface/proc/main_ruin_fits(datum/map_template/ruin/ruin, side)
	var/inner_size = side - 2 * PLANET_EDGE_WIDTH
	return ruin.width <= inner_size - 12 && ruin.height <= inner_size / 2

/// Główna ruina jak w Shiptest: jedna, losowa (z wagami) z ruin głównych typu planety. Za duża na zwykły kwadrat
/// powiększa powierzchnię do PLANET_SURFACE_SIZE_LARGE.
/datum/planet_surface/proc/pick_main_ruin()
	var/list/available = list()
	var/list/templates = planet_type.get_main_ruin_templates()
	for(var/key in templates)
		var/datum/map_template/ruin/ruin = templates[key]
		// Waga 0 = nie wypada losowo (pickweight zamienia 0 na 1)
		if(!istype(ruin) || ruin.unpickable || ruin.always_place || ruin.cost <= 0 || ruin.placement_weight <= 0 || ruin_in_use(ruin))
			continue
		if(!main_ruin_fits(ruin, max(planet_type.surface_size, PLANET_SURFACE_SIZE_LARGE)))
			continue
		available[ruin] = ruin.placement_weight
	if(length(available))
		return pickweight(available)

/// Stawia wybraną ruinę główną przy górnej krawędzi w losowym miejscu w poziomie
/datum/planet_surface/proc/place_main_ruin()
	var/datum/map_template/ruin/ruin = main_ruin
	main_ruin = null
	if(!ruin)
		return
	var/turf/bl = bottom_left()
	var/low_x = bl.x + PLANET_EDGE_WIDTH + 6
	var/high_x = bl.x + size - PLANET_EDGE_WIDTH - 6 - ruin.width
	var/top_y = bl.y + size - PLANET_EDGE_WIDTH - 6 - ruin.height
	var/turf/corner = locate(rand(low_x, max(low_x, high_x)), top_y, bl.z)
	// Zostaje zapisana tylko wczytana ruina (test lądowisk dopuszcza wtedy o jedno mniej, bo ruina zabiera im miejsce)
	if(load_ruin(ruin, corner, FALSE))
		main_ruin = ruin

/// Wczytuje ruinę i oznacza jej pola (bez nowych roślin, zwierząt i lądowisk). Zwraca, czy szablon się wczytał.
/datum/planet_surface/proc/load_ruin(datum/map_template/ruin/ruin, turf/where, centered)
	for(var/turf/T as anything in ruin.get_affected_turfs(where, centered))
		for(var/atom/movable/AM as anything in T)
			if(isanimal_or_basicmob(AM) || istype(AM, /obj/structure/flora) || istype(AM, /obj/structure/spawner))
				qdel(AM)
	lazy_template_load_started()
	var/loaded = ruin.load(where, centered = centered)
	lazy_template_load_finished()
	if(!loaded)
		log_mapping("Planet [planet] ruin [ruin.name] failed to load at [AREACOORD(where)]")
		return FALSE
	ruin.loaded++
	loaded_ruins |= ruin
	for(var/turf/T as anything in ruin.get_affected_turfs(where, centered))
		T.flags_1 |= NO_RUINS_1
		// Ruiny Lavalandu mają kawałki pustkowi Lavalandu: na planecie to jej powierzchnia (światło, pogoda)
		if(istype(T.loc, /area/lavaland/surface/outdoors) || istype(T.loc, /area/space))
			var/area/old_area = T.loc
			surface_area.contents += T
			T.change_area(old_area, surface_area)
		else if(T.loc != surface_area && T.loc != cave_area)
			var/area/ruin_area = T.loc
			// Każde wczytanie ruiny tworzy własne obszary, więc na planecie zagłuszającej radio zagłuszają też jej ruiny
			// (w tym te z gołym /area/ruin/unpowered)
			if(surface_area.planet_radio_jamming)
				ruin_area.planet_radio_jamming = TRUE
			ruin_areas |= ruin_area
	log_game("Planet [planet] ruin [ruin.name] placed at [AREACOORD(where)]")
	return TRUE

/// Czy ruina stoi już na innej istniejącej powierzchni. Większość obszarów ruin nie ma UNIQUE_AREA, więc każde wczytanie
/// dostaje własne instancje, ale ruiny kosmiczne (/area/ruin/space) mają UNIQUE_AREA: dwie kopie dzieliłyby jeden obszar
/// (jedno APC, wspólne zasilanie i alarmy). Do tego id przycisków i drzwi z mapy byłyby wspólne.
/datum/planet_surface/proc/ruin_in_use(datum/map_template/ruin/ruin)
	for(var/obj/structure/overmap/planet/other as anything in GLOB.overmap_planets)
		var/datum/planet_surface/other_surface = other.surface
		if(other_surface && other_surface != src && other_surface.state != PLANET_SURFACE_NONE && (ruin in other_surface.loaded_ruins))
			return TRUE
	return FALSE

/// Małe ruiny z budżetu typu planety w wolnych miejscach, z dala od lądowisk i głównej ruiny
/datum/planet_surface/proc/place_ruins(list/inner)
	var/budget = planet_type.ruin_budget
	if(budget <= 0)
		return
	var/list/available = list()
	var/list/templates = planet_type.get_ruin_templates()
	for(var/key in templates)
		var/datum/map_template/ruin/ruin = templates[key]
		if(!istype(ruin) || ruin.unpickable || ruin.always_place || ruin.cost <= 0 || ruin.placement_weight <= 0 || ruin.cost > budget || ruin_in_use(ruin))
			continue
		if(ruin.width > size / 2.5 || ruin.height > size / 2.5)
			continue
		available[ruin] = ruin.placement_weight
	while(budget > 0 && length(available))
		var/datum/map_template/ruin/ruin = pickweight(available)
		available -= ruin
		if(ruin.cost > budget)
			continue
		if(place_ruin(ruin))
			budget -= ruin.cost
		PLANET_CHECK_TICK

/// Próbuje postawić jedną ruinę; TRUE, jeśli stanęła
/datum/planet_surface/proc/place_ruin(datum/map_template/ruin/ruin)
	var/turf/bl = bottom_left()
	var/margin = PLANET_EDGE_WIDTH + 2
	for(var/attempt in 1 to 20)
		var/x = bl.x + rand(margin + round(ruin.width / 2), size - 1 - margin - round(ruin.width / 2))
		var/y = bl.y + rand(margin + round(ruin.height / 2), size - 1 - margin - round(ruin.height / 2))
		var/turf/central = locate(x, y, bl.z)
		var/list/affected = ruin.get_affected_turfs(central, TRUE)
		var/valid = TRUE
		for(var/turf/T as anything in affected)
			if(!contains(T) || (T.flags_1 & NO_RUINS_1) || (T.loc != surface_area && T.loc != cave_area))
				valid = FALSE
				break
		if(!valid)
			continue
		return load_ruin(ruin, central, TRUE)
	return FALSE

/// Następna burza za kilka minut
/datum/planet_surface/proc/schedule_weather()
	if(!length(planet_type.weather_types) || state != PLANET_SURFACE_READY)
		return
	weather_timer = addtimer(CALLBACK(src, PROC_REF(start_weather)), rand(planet_type.weather_delay_min, planet_type.weather_delay_max), TIMER_STOPPABLE)

/datum/planet_surface/proc/start_weather()
	weather_timer = null
	if(state != PLANET_SURFACE_READY || QDELETED(surface_area))
		return
	var/weather_type = pickweight(planet_type.weather_types)
	current_weather = new weather_type(list())
	current_weather.planet_area = surface_area
	current_weather.planet_indoor_areas = list(cave_area) + ruin_areas
	current_weather.telegraph()
	weather_timer = addtimer(CALLBACK(src, PROC_REF(start_weather)), current_weather.telegraph_duration + current_weather.weather_duration + current_weather.end_duration + rand(planet_type.weather_delay_min, planet_type.weather_delay_max), TIMER_STOPPABLE)

/// Żywi gracze na powierzchni (z umysłem; martwi i potwory się nie liczą)
/datum/planet_surface/proc/living_players()
	. = list()
	if(!reservation)
		return
	for(var/mob/living/M as anything in GLOB.mob_living_list)
		if(M.stat == DEAD || !M.mind)
			continue
		if(contains(get_turf(M)))
			. += M

/// Promy zadokowane na powierzchni (ich mobilne porty dokowania)
/datum/planet_surface/proc/docked_shuttle_ports()
	. = list()
	if(!reservation)
		return
	for(var/obj/docking_port/mobile/port as anything in SSshuttle.mobile)
		if(contains(get_turf(port)))
			. += port

/// Usuwa powierzchnię razem z zawartością
/datum/planet_surface/proc/unload()
	if(weather_timer)
		deltimer(weather_timer)
		weather_timer = null
	if(current_weather)
		current_weather.end()
		current_weather.planet_area = null
		current_weather.planet_indoor_areas = null
		current_weather = null
	landing_zones = list()
	landing_zone_turfs = list()
	loaded_ruins = list()
	ruin_areas = list()
	main_ruin = null
	if(planet?.roomReservation == reservation)
		planet.roomReservation = null
	// Najpierw odpinamy rezerwację: jej zwalnianie usypia, a w tym czasie ktoś inny mógłby ją usunąć drugi raz
	var/datum/turf_reservation/old_reservation = reservation
	reservation = null
	// Obszary też odpinamy przed uśpieniem: w tym czasie może ruszyć nowa generacja z własnymi obszarami
	var/list/old_areas = list(surface_area, cave_area)
	surface_area = null
	cave_area = null
	state = PLANET_SURFACE_NONE
	if(old_reservation)
		// W tle: czyszczenie dziesiątek tysięcy pól usypia, a unload() wołają też Destroy i timer planety
		releasing_reservation = old_reservation
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(planet_release_reservation), old_reservation)
	// Puste obszary nie wiszą na listach obszarów (teleporty, admin)
	for(var/area/A as anything in old_areas)
		if(!A)
			continue
		GLOB.sortedAreas -= A
		for(var/z_key in SSmapping.areas_in_z)
			SSmapping.areas_in_z[z_key] -= A

// AQUILA - telenauka: sektory celu i kalibracja konsoli.
// Na podstawie telenauki Goonstation (goonstation/code/modules/networks/computer3/mainframe2/telesci.dm i os_drivers.dm),
// https://github.com/goonstation/goonstation, licencja CC-BY-NC-SA 3.0 US (https://creativecommons.org/licenses/by-nc-sa/3.0/us/).
// Zmiany względem Goona: zamiast ukrytego Z gracz wybiera sektor z listy (u nas poziomy mapy tworzą się w trakcie rundy),
// a wartości wzoru losują się od nowa po skoku FTL i przy niestabilności napędu, nie raz na rundę.

/// Kratka celu = wpisane × mnożnik − przesunięcie, osobno dla X i Y (Goon: XMULTIPLY/XSUBTRACT)
/datum/telesci_calibration
	var/x_mult = 1
	var/y_mult = 1
	var/x_off = 0
	var/y_off = 0

/datum/telesci_calibration/New()
	randomize()

/// Nowe wartości wzoru. Mnożnik 3 odpada jak w Goonie: ułamki okresowe nie dałyby trafić w kratkę
/datum/telesci_calibration/proc/randomize(reason)
	x_mult = pick(1, 2, 4)
	y_mult = pick(1, 2, 4)
	x_off = rand(0, 100)
	y_off = rand(0, 100)
	if(reason)
		log_game("Telescience calibration randomized ([reason]): x*[x_mult]-[x_off], y*[y_mult]-[y_off]")

/// Prawdziwa współrzędna z wpisanej. Zwraca null, gdy wynik nie jest całkowity (ułamek po przeliczeniu)
/datum/telesci_calibration/proc/real_coord(entered, mult, off)
	var/real = entered * mult - off
	var/rounded = round(real, 1)
	if(abs(real - rounded) > 0.001)
		return null
	return rounded

/// Wpisana wartość, która trafia w podaną prawdziwą współrzędną (dla testów i podglądu admina)
/datum/telesci_calibration/proc/entered_for(real, mult, off)
	return (real + off) / mult

GLOBAL_DATUM_INIT(telesci_calibration, /datum/telesci_calibration, new)

/// Skok FTL okrętu głównego rozkalibrowuje konsole telenauki: każdy nowy układ to nowe liczenie
/datum/star_system/after_enter(obj/structure/overmap/OM)
	. = ..()
	telesci_ship_jumped(OM, src)

/// Okręt główny wszedł do układu po skoku: nowe wartości wzoru
/proc/telesci_ship_jumped(obj/structure/overmap/OM, datum/star_system/system)
	if(OM?.role == MAIN_OVERMAP)
		GLOB.telesci_calibration.randomize("FTL jump to [system ? system.name : "unknown system"]")

/// Niestabilność napędu (mapa hex) też miesza w kalibracji
/datum/round_event/aquila_hex_drive_instability/start()
	. = ..()
	GLOB.telesci_calibration.randomize("drive instability")

/// Prostokąt mapy, w który celuje konsola: pokład okrętu, powierzchnia planety, wrak, wnętrze innego okrętu
/datum/telesci_sector
	var/name
	var/z
	var/x1 = 1
	var/y1 = 1
	var/x2
	var/y2
	/// Planeta, jeśli sektor to jej powierzchnia (fauna do przywołania przy złych współrzędnych)
	var/datum/weakref/planet_ref

/datum/telesci_sector/New(new_name, new_z, new_x1 = 1, new_y1 = 1, new_x2 = world.maxx, new_y2 = world.maxy, obj/structure/overmap/planet/planet)
	name = new_name
	z = new_z
	x1 = new_x1
	y1 = new_y1
	x2 = new_x2
	y2 = new_y2
	if(planet)
		planet_ref = WEAKREF(planet)

/// Klucz, który przetrwa przebudowę listy sektorów
/datum/telesci_sector/proc/get_key()
	return "[z]:[x1]:[y1]"

/datum/telesci_sector/proc/contains_xy(tx, ty)
	return isnum(tx) && isnum(ty) && tx >= x1 && tx <= x2 && ty >= y1 && ty <= y2

/datum/telesci_sector/proc/contains_turf(turf/T)
	return T && T.z == z && contains_xy(T.x, T.y)

/datum/telesci_sector/proc/random_turf()
	return locate(rand(x1, x2), rand(y1, y2), z)

/datum/telesci_sector/proc/get_planet()
	return planet_ref?.resolve()

/// Sektor z pełnym poziomem mapy
/proc/telesci_level_sector(sector_name, z)
	return new /datum/telesci_sector(sector_name, z, 1, 1, world.maxx, world.maxy)

/// Sektor powierzchni planety (kwadrat jej rezerwacji)
/proc/telesci_planet_sector(obj/structure/overmap/planet/planet)
	var/datum/turf_reservation/R = planet?.surface?.reservation
	if(!R || planet.surface.state != PLANET_SURFACE_READY)
		return
	return new /datum/telesci_sector("Planeta: [planet.name]", R.bottom_left_coords[3], R.bottom_left_coords[1], R.bottom_left_coords[2], R.top_right_coords[1], R.top_right_coords[2], planet)

/**
 * Sektory dostępne z miejsca konsoli: pokłady okrętu, planety układu z powierzchnią, wraki i misje, inne okręty układu
 * (ich poziomy albo wnętrze w rezerwacji). Pełny system bez ograniczeń: lista bierze wszystko, co jest teraz na mapie.
 * Poziom samej konsoli jest zawsze na liście, nawet gdy nie należy do żadnego okrętu.
 */
/proc/telesci_sectors_for(atom/origin)
	. = list()
	var/list/seen = list()
	var/turf/here = get_turf(origin)
	var/obj/structure/overmap/ship = origin?.get_overmap()
	if(!ship)
		ship = SSstar_system.find_main_overmap()
	var/list/overmaps = list()
	if(ship)
		overmaps += ship
		if(ship.current_system)
			for(var/obj/structure/overmap/OM in ship.current_system.system_contents)
				overmaps |= OM
	for(var/obj/structure/overmap/OM as anything in overmaps)
		if(QDELETED(OM))
			continue
		if(istype(OM, /obj/structure/overmap/planet))
			var/datum/telesci_sector/planet_sector = telesci_planet_sector(OM)
			if(planet_sector && !seen[planet_sector.get_key()])
				seen[planet_sector.get_key()] = TRUE
				. += planet_sector
			continue
		var/level_index = 0
		var/many = length(OM.occupying_levels) > 1
		for(var/datum/space_level/SL as anything in OM.occupying_levels)
			level_index++
			var/datum/telesci_sector/level_sector = telesci_level_sector(many ? "[OM.name]: pokład [level_index]" : "[OM.name]", SL.z_value)
			if(seen[level_sector.get_key()])
				continue
			seen[level_sector.get_key()] = TRUE
			. += level_sector
		var/datum/turf_reservation/R = OM.roomReservation
		if(R && OM.interior_status == INTERIOR_READY && length(R.bottom_left_coords) == 3)
			var/datum/telesci_sector/interior = new /datum/telesci_sector("[OM.name]: wnętrze", R.bottom_left_coords[3], R.bottom_left_coords[1], R.bottom_left_coords[2], R.top_right_coords[1], R.top_right_coords[2])
			if(!seen[interior.get_key()])
				seen[interior.get_key()] = TRUE
				. += interior
	if(here && !telesci_sector_of_turf(here, .))
		var/datum/telesci_sector/local = telesci_local_sector(here)
		if(local)
			. += local

/// Sektor miejsca konsoli spoza listy. Na zarezerwowanym poziomie tylko własna rezerwacja: cały poziom obejmowałby cudze
/// rezerwacje (inne planety, wnętrza okrętów)
/proc/telesci_local_sector(turf/here)
	var/obj/structure/overmap/planet/local_planet = get_planet_of(here)
	if(local_planet)
		return telesci_planet_sector(local_planet)
	var/datum/turf_reservation/R = SSmapping.used_turfs[here]
	if(R && length(R.bottom_left_coords) == 3)
		return new /datum/telesci_sector("Bieżący poziom", R.bottom_left_coords[3], R.bottom_left_coords[1], R.bottom_left_coords[2], R.top_right_coords[1], R.top_right_coords[2])
	return telesci_level_sector("Bieżący poziom", here.z)

/// Sektor z listy, w którym leży pole (najmniejszy prostokąt wygrywa: planeta w rezerwacji przed całym poziomem)
/proc/telesci_sector_of_turf(turf/T, list/sectors)
	if(!T)
		return
	var/datum/telesci_sector/best
	for(var/datum/telesci_sector/S as anything in sectors)
		if(!S.contains_turf(T))
			continue
		if(!best || (S.x2 - S.x1) * (S.y2 - S.y1) < (best.x2 - best.x1) * (best.y2 - best.y1))
			best = S
	return best

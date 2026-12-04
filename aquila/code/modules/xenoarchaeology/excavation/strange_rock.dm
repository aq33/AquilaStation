// AQUILA - wykopaliska (nauka, PR B, XA2): dziwne skały w ścianach planet i asteroid.
// Pomysł z Nova Sector (dziwna skała jako ruda, AGPLv3) i Baystation12 (stanowiska w ścianach, misc_late.dm
// init_xenoarch, AGPLv3). Górnicy rozkuwają ścianę ze stanowiskiem zwykłym kilofem i dostają 1–2 dziwne skały, a nauka
// skuwa je narzędziami z tools.dm albo w kopaczu. Stanowiska losujemy po wygenerowaniu powierzchni planety i po
// wczytaniu asteroidy magnesu, a nie przeglądem całego świata jak Bay.
// Sprite skały: Nova Sector xenoarch_items.dmi „rock” (CC-BY-SA 3.0); nakładka na ścianie: Baystation12
// icons/turf/excavation_overlays.dmi (CC-BY-SA 3.0), obie w aquila/icons/obj/excavation/.

/obj/item/excavation_rock
	name = "dziwna skała"
	desc = "Bryła skały o dziwnej, warstwowej strukturze. W środku coś jest: trzeba to ostrożnie skuć młotkiem wykopaliskowym i odsłonić pędzlem."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "rock"
	w_class = WEIGHT_CLASS_NORMAL
	force = 8
	throwforce = 10
	/// Stopień znaleziska (EXCAVATION_TIER_*)
	var/tier
	/// Planeta, z której pochodzi skała (misja Wykopaliska)
	var/datum/weakref/origin_planet

/obj/item/excavation_rock/Initialize(mapload, forced_find, forced_tier)
	. = ..()
	tier = forced_tier || excavation_roll_tier()
	var/find = forced_find || excavation_pick_find(tier)
	var/max_depth = rand(21, 22 * tier)
	var/safe_depth = rand(2, 8)
	AddComponent(/datum/component/excavatable, find, max_depth, safe_depth, rand(0, 8))
	RegisterSignal(src, COMSIG_EXCAVATION_REVEALED, PROC_REF(on_revealed))
	pixel_x = rand(-6, 6)
	pixel_y = rand(-6, 6)

/obj/item/excavation_rock/proc/on_revealed(datum/source, atom/movable/found, mob/user)
	SIGNAL_HANDLER
	excavation_mark_origin(found, origin_planet?.resolve())

/// Zapamiętuje planetę pochodzenia na znalezisku (misja Wykopaliska liczy znaleziska z celu)
/proc/excavation_mark_origin(atom/movable/found, obj/structure/overmap/planet, from_boulder = FALSE)
	if(!found || !planet)
		return
	var/datum/component/excavation_origin/origin = found.GetComponent(/datum/component/excavation_origin)
	if(!origin)
		found.AddComponent(/datum/component/excavation_origin, planet, from_boulder)

/// Planeta, na której leży pole (powierzchnia planety w rezerwacji)
/proc/excavation_planet_at(turf/T)
	if(!T)
		return null
	var/datum/turf_reservation/reservation = SSmapping.used_turfs[T]
	var/obj/structure/overmap/planet/planet = reservation?.overmap_fallback
	return istype(planet) ? planet : null

/// Znaleziska z zapisaną planetą pochodzenia (misja Wykopaliska)
GLOBAL_LIST_EMPTY(excavation_origin_finds)

/// Pochodzenie znaleziska z planety
/datum/component/excavation_origin
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/datum/weakref/planet_ref
	/// Duży artefakt z głazu (sam zalicza misję Wykopaliska)
	var/from_boulder = FALSE

/datum/component/excavation_origin/Initialize(obj/structure/overmap/planet, from_boulder = FALSE)
	if(!ismovable(parent))
		return COMPONENT_INCOMPATIBLE
	planet_ref = WEAKREF(planet)
	src.from_boulder = from_boulder
	GLOB.excavation_origin_finds += src

/datum/component/excavation_origin/Destroy(force)
	GLOB.excavation_origin_finds -= src
	return ..()

/datum/component/excavation_origin/proc/get_planet()
	return planet_ref?.resolve()

// ---------------------------------------------------------------- ściany

/turf/closed/mineral
	/// AQUILA (wykopaliska): ile dziwnych skał wypadnie przy rozkuciu tej ściany
	var/excavation_rocks = 0
	/// AQUILA (wykopaliska): typ dużego artefaktu, którego głaz wypadnie z tej ściany
	var/excavation_boulder

/turf/closed/mineral/gets_drilled(mob/user)
	if(excavation_rocks || excavation_boulder)
		drop_excavation_finds()
	return ..()

/// Wysypuje dziwne skały i głaz ze stanowiska
/turf/closed/mineral/proc/drop_excavation_finds()
	var/obj/structure/overmap/planet/planet = excavation_planet_at(src)
	for(var/i in 1 to excavation_rocks)
		var/obj/item/excavation_rock/rock = new(src)
		if(planet)
			rock.origin_planet = WEAKREF(planet)
	if(excavation_boulder)
		drop_excavation_boulder(planet)
	excavation_rocks = 0
	excavation_boulder = null

/// Głaz z dużym artefaktem (boulder.dm)
/turf/closed/mineral/proc/drop_excavation_boulder(obj/structure/overmap/planet/planet)
	return

/// Oznacza ścianę jako stanowisko: nakładka widoczna dla górników
/turf/closed/mineral/proc/mark_excavation_site(rocks = 1, boulder_type)
	excavation_rocks = rocks
	if(boulder_type)
		excavation_boulder = boulder_type
		GLOB.excavation_boulder_walls += src
	var/mutable_appearance/marking = mutable_appearance('aquila/icons/obj/excavation/finds.dmi', "overlay_archaeo[rand(1, 3)]")
	// Skała jest przesunięta o -4 px (minerals.dm Initialize), nakładka ma leżeć na środku pola
	marking.pixel_x = 4
	marking.pixel_y = 4
	add_overlay(marking)

/turf/closed/mineral/examine(mob/user)
	. = ..()
	if(excavation_rocks || excavation_boulder)
		. += span_notice("W skale widać dziwne, warstwowe żyłki. Po rozkuciu wypadnie z niej coś ciekawego dla naukowców.")

/// Ściany z głazem (licznik anomalii, spektrometr). Wpisy sprawdzane leniwie: po rozkuciu pole przestaje być skałą.
GLOBAL_LIST_EMPTY(excavation_boulder_walls)

/// Losuje stanowiska wśród ścian (sites: ile stanowisk, każde 2–6 sąsiednich ścian po 1–2 skały)
/proc/seed_excavation_sites(list/turfs, sites, list/boulder_types, boulders = 0)
	var/list/candidates = list()
	for(var/turf/closed/mineral/wall in turfs)
		if(wall.excavation_rocks || wall.excavation_boulder)
			continue
		candidates += wall
		CHECK_TICK
	if(!length(candidates))
		return 0
	var/placed = 0
	for(var/i in 1 to sites)
		if(!length(candidates))
			break
		var/turf/closed/mineral/start = pick_n_take(candidates)
		var/list/site = list(start)
		var/site_size = rand(2, 6)
		for(var/turf/closed/mineral/neighbour in RANGE_TURFS(2, start))
			if(length(site) >= site_size)
				break
			if(neighbour == start || neighbour.excavation_rocks || neighbour.excavation_boulder || !(neighbour in candidates))
				continue
			site += neighbour
			candidates -= neighbour
		for(var/turf/closed/mineral/wall as anything in site)
			wall.mark_excavation_site(rand(1, 2))
			placed++
		CHECK_TICK
	// Duże artefakty w głazach: osobne ściany, najlepiej głęboko w skale
	if(boulders && length(boulder_types))
		for(var/i in 1 to boulders)
			if(!length(candidates))
				break
			var/turf/closed/mineral/wall = pick_n_take(candidates)
			wall.mark_excavation_site(0, pick(boulder_types))
	return placed

// Planeta: stanowiska po wygenerowaniu powierzchni (przed punktami skanera naukowców)
/datum/planet_surface/place_survey_points(list/inner)
	seed_planet_excavation(inner)
	return ..()

/datum/planet_surface/proc/seed_planet_excavation(list/inner)
	var/wall_count = 0
	for(var/turf/closed/mineral/wall in inner)
		wall_count++
	if(!wall_count)
		return
	var/sites = clamp(round(wall_count / 500), 3, 15)
	var/list/boulder_types = planet_type?.get_excavation_artifacts()
	seed_excavation_sites(inner, sites, boulder_types, rand(1, 3))

/// Duże artefakty, które mogą siedzieć w głazach na tym typie planety (boulder.dm, XA5, D21)
/datum/planet_type/proc/get_excavation_artifacts()
	return null

// Asteroida magnesu: połowa asteroid ma 1–2 stanowiska, bez głazów
/datum/map_template/asteroid/load(turf/T, centered = FALSE, magnet_load = FALSE)
	. = ..()
	if(!. || !prob(50))
		return
	var/turf/bottom_left = centered ? locate(T.x - round(width / 2), T.y - round(height / 2), T.z) : T
	if(!bottom_left)
		return
	var/turf/top_right = locate(min(world.maxx, bottom_left.x + width - 1), min(world.maxy, bottom_left.y + height - 1), bottom_left.z)
	seed_excavation_sites(block(bottom_left, top_right), rand(1, 2))

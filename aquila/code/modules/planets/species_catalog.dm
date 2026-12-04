// AQUILA - katalog gatunków planet (PL3, decyzja D63 planu nauki: jeden skaner, punkty za gatunki i dane do misji).
// Pomysł z porzuconych szkiców Shiptesta i Nebuli: ręczny skaner zapisuje nowe gatunki zwierząt i roślin z planet,
// a za każdy nowy gatunek są punkty badań. U nas to drugi tryb istniejącego skanera pomiarowego
// (aquila/code/modules/planets/survey_scanner.dm): dane gatunku idą do tej samej puli co punkty pomiarowe i oddaje się je
// na konsoli badań albo zaopatrzenia. Katalog jest wspólny dla całej załogi i trwa przez rundę.

/// Punkty badań za nowy gatunek zwierzęcia i rośliny
#define SPECIES_CATALOG_FAUNA_POINTS 150
#define SPECIES_CATALOG_FLORA_POINTS 75
/// Ile ostatnich wpisów pokazuje skaner przy oglądaniu
#define SPECIES_CATALOG_SHOWN 8
/// Zasięg skanu gatunku
#define SPECIES_CATALOG_RANGE 7

/// Katalog gatunków: typ => list(nazwa, planeta, czas)
GLOBAL_LIST_EMPTY(planet_species_catalog)

/// Planeta, na której powierzchni (razem z jaskiniami i ruinami) leży pole
/proc/species_catalog_planet(turf/T)
	if(!is_planet_surface_turf(T))
		return
	var/datum/turf_reservation/R = SSmapping.used_turfs[T]
	var/obj/structure/overmap/planet/planet = R.overmap_fallback
	if(istype(planet) && planet.surface?.reservation == R)
		return planet

/mob/living/basic
	/// AQUILA - stworzenie pojawiło się na powierzchni planety (generator, gniazdo, ruina), a nie przyjechało z okrętu
	var/aq_planet_native = FALSE

/mob/living/simple_animal
	/// AQUILA - stworzenie pojawiło się na powierzchni planety (generator, gniazdo, ruina), a nie przyjechało z okrętu
	var/aq_planet_native = FALSE

/mob/living/basic/Initialize(mapload)
	. = ..()
	aq_planet_native = is_planet_surface_turf(loc)

/mob/living/simple_animal/Initialize(mapload)
	. = ..()
	aq_planet_native = is_planet_surface_turf(loc)

/// Czy cel to stworzenie albo roślina z planety, którą można zapisać w katalogu. Zwierzę musi pochodzić z planety:
/// przywiezione z okrętu (cargo, złoty ekstrakt szlama) nie jest nowym gatunkiem planety
/proc/species_catalog_candidate(atom/target)
	if(!species_catalog_planet(get_turf(target)))
		return FALSE
	if(isbasicmob(target))
		var/mob/living/basic/B = target
		return !B.mind && B.aq_planet_native
	if(isanimal(target))
		var/mob/living/simple_animal/A = target
		return !A.mind && A.aq_planet_native
	return istype(target, /obj/structure/flora)

/// Zapisuje gatunek w katalogu. Zwraca punkty za nowy gatunek albo 0, gdy już był
/proc/species_catalog_add(atom/target)
	if(!species_catalog_candidate(target) || GLOB.planet_species_catalog[target.type])
		return 0
	var/obj/structure/overmap/planet/planet = species_catalog_planet(get_turf(target))
	GLOB.planet_species_catalog[target.type] = list(initial(target.name), planet ? planet.name : "?", station_time_timestamp("hh:mm"))
	return isliving(target) ? SPECIES_CATALOG_FAUNA_POINTS : SPECIES_CATALOG_FLORA_POINTS

/obj/item/pinpointer/survey/examine(mob/user)
	. = ..()
	var/count = length(GLOB.planet_species_catalog)
	. += span_notice("Katalog gatunków: [count]. Wskaż skanerem zwierzę albo roślinę na planecie, żeby zapisać nowy gatunek.")
	if(!count)
		return
	var/list/lines = list()
	for(var/i in max(1, count - SPECIES_CATALOG_SHOWN + 1) to count)
		var/list/entry = GLOB.planet_species_catalog[GLOB.planet_species_catalog[i]]
		lines += "[entry[1]] ([entry[2]], [entry[3]])"
	. += span_notice("Ostatnie wpisy: [lines.Join("; ")].")

/obj/item/pinpointer/survey/proc/catalog_species(mob/living/user, atom/target)
	if(scanning)
		return FALSE
	if(GLOB.planet_species_catalog[target.type])
		to_chat(user, span_warning("[target] jest już w katalogu gatunków."))
		return FALSE
	scanning = TRUE
	to_chat(user, span_notice("Skanujesz [target]..."))
	var/success = do_after(user, 3 SECONDS, TRUE, get_turf(user))
	scanning = FALSE
	if(!success || QDELETED(target) || get_dist(user, target) > SPECIES_CATALOG_RANGE)
		return FALSE
	var/points = species_catalog_add(target)
	if(!points)
		return FALSE
	stored_research += points
	playsound(src, 'sound/machines/ping.ogg', 30)
	to_chat(user, span_notice("Nowy gatunek w katalogu: [initial(target.name)]. Dane warte [points] punktów badań zapisane w skanerze."))
	return TRUE

/obj/item/pinpointer/survey/pre_attack(atom/A, mob/living/user, params)
	if(species_catalog_candidate(A))
		INVOKE_ASYNC(src, PROC_REF(catalog_species), user, A)
		return FALSE
	return ..()

/obj/item/pinpointer/survey/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag && get_dist(user, target) <= SPECIES_CATALOG_RANGE && species_catalog_candidate(target))
		INVOKE_ASYNC(src, PROC_REF(catalog_species), user, target)

#undef SPECIES_CATALOG_FAUNA_POINTS
#undef SPECIES_CATALOG_FLORA_POINTS
#undef SPECIES_CATALOG_SHOWN
#undef SPECIES_CATALOG_RANGE

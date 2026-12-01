// AQUILA - szablon wczytywany w trakcie rundy (ruina, losowy pokój, silnik do wyboru) inicjalizuje atomy z CHECK_TICK,
// a sieć rur buduje mu dopiero setup_template_machinery() na końcu initTemplateBounds(). Włączone urządzenie dostaje
// przetwarzanie atmosfery już w Initialize, więc gdy SSair odpalił w tej przerwie, process_atmos() czytał pusty
// parents[i] („Cannot modify null.update” w mieszaczu, misja Opuszczona stacja), a przebudowa zgłoszona przez
// update_parents() wchodziła w sąsiada bez atmos_init() („list index out of bounds” w set_pipenet(), filtry w szablonie
// silnika HFR). Atmosfera stoi na czas całej inicjalizacji szablonu: ten sam licznik co wnętrza okrętów i bitrunning.

/datum/map_template/initTemplateBounds(list/bounds, init_atmos = TRUE)
	lazy_template_load_started()
	try
		. = ..()
	catch(var/exception/error)
		lazy_template_load_finished()
		throw error
	lazy_template_load_finished()

/// Samo can_fire = FALSE nie wystarcza: Master wznawia w RunQueue() podsystem, który był już w kolejce albo wstrzymany
/// w połowie przebiegu, bez ponownego sprawdzenia flagi. Taki przebieg czeka do końca ładowania (pause zachowuje miejsce).
/datum/controller/subsystem/air/fire(resumed = 0)
	if(GLOB.lazy_template_loads)
		pause()
		return
	return ..()

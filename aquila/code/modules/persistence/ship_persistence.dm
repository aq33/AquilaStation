/*
 * Modułowy podsystem trwałego stanu statku (SSaquila_ship_persistence).
 * Spinane są z nim lekkie moduły przypisane do katalogu bieżącego statku oraz hooki
 * kasowania statku (głosowanie na nowy statek, zniszczenie, reset kampanii).
 */

/proc/cmp_aquila_ship_persistence_priority(datum/aquila_ship_persistence_module/first, datum/aquila_ship_persistence_module/second)
	return first.priority - second.priority

/// Bazowy moduł trwałego stanu statku rejestrowany automatycznie w SSaquila_ship_persistence.
/datum/aquila_ship_persistence_module
	var/id
	var/schema_version = 1
	/// Niższy priorytet ładuje i zapisuje się wcześniej.
	var/priority = 100

/// Względna nazwa pliku w katalogu statku (null oznacza moduł bez pliku w katalogu statku).
/datum/aquila_ship_persistence_module/proc/get_filename()
	return id ? "[id].json" : null

/// Pełna ścieżka pliku modułu dla wskazanego katalogu statku.
/datum/aquila_ship_persistence_module/proc/get_save_path(ship_dir)
	var/filename = get_filename()
	if(!ship_dir || !filename)
		return null
	return "[ship_dir][filename]"

/// Odtwarza stan modułu z katalogu statku na starcie rundy. Zwraca TRUE przy powodzeniu.
/datum/aquila_ship_persistence_module/proc/load_from_dir(ship_dir)
	return TRUE

/// Zapisuje stan modułu do katalogu statku na koniec rundy. Zwraca TRUE przy powodzeniu.
/datum/aquila_ship_persistence_module/proc/save_to_dir(ship_dir)
	return TRUE

/// Czyści pliki modułu w podanym katalogu statku przy kasowaniu zapisu statku.
/datum/aquila_ship_persistence_module/proc/wipe_dir(ship_dir)
	var/path = get_save_path(ship_dir)
	if(!path)
		return TRUE
	return aquila_persistence_wipe_file(path)

SUBSYSTEM_DEF(aquila_ship_persistence)
	name = "Aquila Ship Persistence"
	init_order = -62
	flags = SS_NO_FIRE

	var/list/datum/aquila_ship_persistence_module/modules = list()
	var/active_map_key
	var/active_ship_dir
	var/skip_save = FALSE
	var/loaded_this_round = FALSE
	var/saved_this_round = FALSE

/datum/controller/subsystem/aquila_ship_persistence/Initialize()
	register_modules()
	active_map_key = aquila_persistence_map_key()
	active_ship_dir = aquila_persistence_ship_dir(active_map_key)
	if(CONFIG_GET(flag/aquila_ship_persistence) && active_ship_dir)
		load_all(active_ship_dir)
	return ..()

/// Rejestruje wszystkie aktywne podtypy /datum/aquila_ship_persistence_module posortowane po priority.
/datum/controller/subsystem/aquila_ship_persistence/proc/register_modules()
	modules = list()
	for(var/mod_type in subtypesof(/datum/aquila_ship_persistence_module))
		var/datum/aquila_ship_persistence_module/mod = new mod_type()
		if(!mod.id)
			qdel(mod)
			continue
		modules += mod
	sortTim(modules, GLOBAL_PROC_REF(cmp_aquila_ship_persistence_priority))

/// Zwraca zarejestrowany moduł po jego identyfikatorze albo null.
/datum/controller/subsystem/aquila_ship_persistence/proc/get_module(module_id)
	for(var/datum/aquila_ship_persistence_module/mod as anything in modules)
		if(mod.id == module_id)
			return mod
	return null

/// Ładuje wszystkie zarejestrowane moduły ze wskazanego katalogu statku.
/datum/controller/subsystem/aquila_ship_persistence/proc/load_all(ship_dir = active_ship_dir)
	if(!CONFIG_GET(flag/aquila_ship_persistence) || !ship_dir)
		return FALSE
	var/all_ok = TRUE
	for(var/datum/aquila_ship_persistence_module/mod as anything in modules)
		try
			if(!mod.load_from_dir(ship_dir))
				all_ok = FALSE
		catch(var/exception/err)
			all_ok = FALSE
			log_game("Aquila ship persistence: load failed in module [mod.id] ([err])")
	if(ship_dir == active_ship_dir)
		loaded_this_round = TRUE
	return all_ok

/// Sprawdza, czy bieżąca runda powinna zapisać trwały stan statku na koniec zmiany.
/datum/controller/subsystem/aquila_ship_persistence/proc/should_save()
	if(!CONFIG_GET(flag/aquila_ship_persistence))
		return FALSE
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return FALSE
	if(skip_save)
		return FALSE
	if(SSship_structure?.structure?.skip_save)
		return FALSE
	if(!active_ship_dir)
		return FALSE
	return TRUE

/// Zapisuje wszystkie zarejestrowane moduły do katalogu statku.
/datum/controller/subsystem/aquila_ship_persistence/proc/save_all(ship_dir = active_ship_dir, force = FALSE)
	if(!ship_dir)
		return FALSE
	if(!force && !should_save())
		return FALSE
	var/all_ok = TRUE
	for(var/datum/aquila_ship_persistence_module/mod as anything in modules)
		try
			if(!mod.save_to_dir(ship_dir))
				all_ok = FALSE
		catch(var/exception/err)
			all_ok = FALSE
			log_game("Aquila ship persistence: save failed in module [mod.id] ([err])")
	if(ship_dir == active_ship_dir)
		saved_this_round = TRUE
	return all_ok

/// Kasuje zapis statku o podanym kluczu mapy (zostawia w spokoju data/persistence/global/ i media/).
/datum/controller/subsystem/aquila_ship_persistence/proc/wipe_ship(map_key = active_map_key, reason = "manual")
	var/resolved_key = isnull(map_key) ? active_map_key : map_key
	if(!resolved_key)
		return FALSE
	if(resolved_key == active_map_key)
		skip_save = TRUE
		saved_this_round = FALSE
	var/ship_dir = aquila_persistence_ship_dir(resolved_key)
	if(!ship_dir)
		return FALSE
	for(var/datum/aquila_ship_persistence_module/mod as anything in modules)
		mod.wipe_dir(ship_dir)
	aquila_persistence_wipe_dir(ship_dir)
	log_game("Aquila ship persistence: wiped ship [resolved_key] ([reason])")
	return TRUE

/// Kasuje zapisy wszystkich statków (np. podczas resetu kampanii); nie rusza global/ ani media/.
/datum/controller/subsystem/aquila_ship_persistence/proc/wipe_all_ships(reason = "campaign_reset")
	skip_save = TRUE
	saved_this_round = FALSE
	if(!fexists(AQUILA_PERSISTENCE_SHIP_DIR))
		log_game("Aquila ship persistence: all ships wiped ([reason])")
		return TRUE
	for(var/entry in flist(AQUILA_PERSISTENCE_SHIP_DIR))
		if(entry == "./" || entry == "../")
			continue
		if(copytext(entry, -1) == "/")
			var/ship_dir = "[AQUILA_PERSISTENCE_SHIP_DIR][entry]"
			for(var/datum/aquila_ship_persistence_module/mod as anything in modules)
				mod.wipe_dir(ship_dir)
			aquila_persistence_wipe_dir(ship_dir)
		else
			fdel("[AQUILA_PERSISTENCE_SHIP_DIR][entry]")
	log_game("Aquila ship persistence: all ships wiped ([reason])")
	return TRUE

/// Czy główny okręt został w tej rundzie zniszczony (jego zapis trzeba skasować).
/proc/aquila_ship_was_destroyed()
	return SSticker.news_report == SHIP_DESTROYED || QDELETED(SSstar_system.main_overmap)

/datum/controller/subsystem/persistence/CollectData()
	. = ..()
	// Kasowanie po zniszczeniu robimy tutaj, a nie tylko w trwałej strukturze statku, bo ta może być wyłączona w configu
	if(CONFIG_GET(flag/aquila_ship_persistence) && !CONFIG_GET(flag/aquila_persistence_non_canon) && aquila_ship_was_destroyed())
		SSaquila_ship_persistence?.wipe_ship(SSaquila_ship_persistence.active_map_key, "the ship was destroyed")
		return
	SSaquila_ship_persistence?.save_all()

/// Sprawdza, czy wskazany turf należy do właściwego obszaru statku i nie podlega pomijaniu (np. prom/klatka).
/proc/aquila_ship_is_valid_turf(turf/T)
	if(!istype(T))
		return FALSE
	if(SSship_structure?.structure)
		var/area/A = get_area(T)
		return SSship_structure.structure.is_ship_area(A) && !SSship_structure.structure.skip_turf(T)
	return is_station_level(T.z) && !isspaceturf(T)

/// Zwraca stabilny klucz współrzędnych "x;y;z_index" dla turfa statku albo null.
/proc/aquila_ship_turf_key(turf/T)
	if(!istype(T))
		return null
	if(SSship_structure?.structure)
		return SSship_structure.structure.key_for(T)
	if(!is_station_level(T.z))
		return null
	var/list/z_levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	var/z_idx = z_levels.Find(T.z)
	return z_idx ? "[T.x];[T.y];[z_idx]" : null

/// Odtwarza turf statku na podstawie klucza "x;y;z_index" albo null przy błędnych współrzędnych.
/proc/aquila_ship_turf_from_key(key)
	if(!istext(key) || !length(key))
		return null
	var/list/parts = splittext(key, ";")
	if(length(parts) != 3)
		return null
	var/tx = text2num(parts[1])
	var/ty = text2num(parts[2])
	var/tz_idx = text2num(parts[3])
	if(!isnum(tx) || !isnum(ty) || !isnum(tz_idx))
		return null
	tx = round(tx)
	ty = round(ty)
	tz_idx = round(tz_idx)
	if(tx < 1 || tx > world.maxx || ty < 1 || ty > world.maxy || tz_idx < 1)
		return null
	if(SSship_structure?.structure)
		if(tz_idx > length(SSship_structure.structure.z_levels))
			return null
		return SSship_structure.structure.turf_for(key)
	var/list/z_levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	if(tz_idx > length(z_levels))
		return null
	return locate(tx, ty, z_levels[tz_idx])

/// Zwraca listę pól statku do skanowania przy zapisie modułów.
/proc/aquila_ship_get_turfs()
	if(SSship_structure?.structure)
		return SSship_structure.structure.get_turfs()
	var/list/result = list()
	for(var/z in SSmapping.levels_by_trait(ZTRAIT_STATION))
		for(var/turf/T as anything in Z_TURFS(z))
			if(!isspaceturf(T))
				result += T
	return result


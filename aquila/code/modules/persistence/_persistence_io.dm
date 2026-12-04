/*
 * Wspólna warstwa bezpiecznego I/O (JSON z kopertą wersji, atomowym zapisem i kopią .bak)
 * dla modułów trwałości Aquila NSV. Wszystkie ścieżki leżą pod data/persistence/.
 */

#define AQUILA_PERSISTENCE_ROOT "data/persistence/"
#define AQUILA_PERSISTENCE_SHIP_DIR "data/persistence/ships/"
#define AQUILA_PERSISTENCE_GLOBAL_DIR "data/persistence/global/"
#define AQUILA_PERSISTENCE_MEDIA_DIR "data/persistence/media/"

/// Wyznacza stabilny klucz mapy statku (ckey z map_path) na potrzeby katalogu statku.
/proc/aquila_persistence_map_key(map_path)
	var/resolved_path = isnull(map_path) ? SSmapping.config?.map_path : map_path
	if(!istext(resolved_path) || !length(resolved_path))
		return null
	return ckey(resolved_path)

/// Zwraca katalog danych statku pod data/persistence/ships/<map_key>/ albo null bez mapy.
/proc/aquila_persistence_ship_dir(map_key)
	var/resolved_key = isnull(map_key) ? aquila_persistence_map_key() : map_key
	if(!istext(resolved_key) || !length(resolved_key))
		return null
	return "[AQUILA_PERSISTENCE_SHIP_DIR][resolved_key]/"

/// Wewnętrznie dekoduje i waliduje pojedynczy plik koperty JSON. Zwraca listę data albo null.
/proc/_aquila_persistence_decode_file(file_path, expected_version = 1, list/out_error)
	if(!fexists(file_path))
		if(out_error)
			out_error["missing"] = TRUE
		return null
	var/raw = rustg_file_read(file_path)
	if(!istext(raw) || !length(raw))
		if(out_error)
			out_error["reason"] = "empty file"
		return null
	var/decoded
	try
		decoded = json_decode(raw)
	catch(var/exception/err)
		if(out_error)
			out_error["reason"] = "invalid json ([err])"
		return null
	if(!islist(decoded))
		if(out_error)
			out_error["reason"] = "root value is not an object"
		return null
	if(decoded["version"] != expected_version)
		if(out_error)
			out_error["reason"] = "version mismatch (got [decoded["version"]], expected [expected_version])"
			out_error["version_mismatch"] = TRUE
		return null
	var/list/data = decoded["data"]
	if(!islist(data))
		if(out_error)
			out_error["reason"] = "missing data list"
		return null
	return data

/// Atomowo zapisuje kopertę JSON (version, saved_at, round_id, data) przez plik .tmp i kopię .bak.
/proc/aquila_persistence_write_json(path, list/payload, version = 1)
	if(!istext(path) || !length(path) || !islist(payload))
		return FALSE
	var/list/envelope = list(
		"version" = version,
		"saved_at" = time2text(world.realtime, "YYYY-MM-DD hh:mm:ss"),
		"round_id" = GLOB.round_id,
		"data" = payload,
	)
	var/encoded = json_encode(envelope)
	var/temp_path = "[path].tmp"
	fdel(temp_path)
	var/write_result = rustg_file_write(encoded, temp_path)
	if(!fexists(temp_path))
		// BYOND text2file tworzy brakujące katalogi nadrzędne; rustg_file_write ich sam nie zakłada
		text2file("", temp_path)
		fdel(temp_path)
		write_result = rustg_file_write(encoded, temp_path)
	if(!fexists(temp_path))
		fdel(temp_path)
		log_game("Aquila persistence: failed to write temp file [temp_path] ([write_result])")
		return FALSE
	if(rustg_file_read(temp_path) != encoded)
		fdel(temp_path)
		log_game("Aquila persistence: verification mismatch after writing [temp_path]")
		return FALSE
	// BYOND nie ma atomowej podmiany pliku. Gdy serwer padnie w trakcie fcopy, plik główny może być ucięty:
	// odczyt odłoży go wtedy do .broken i weźmie .bak, więc tracimy najwyżej ten jeden zapis.
	if(fexists(path))
		fcopy(path, "[path].bak")
	var/copied = fcopy(temp_path, path)
	fdel(temp_path)
	if(!copied || !fexists(path))
		log_game("Aquila persistence: failed to commit [temp_path] to [path]")
		return FALSE
	return TRUE

/// Odczytuje i waliduje kopertę JSON z obsługą kwarantanny (.broken) oraz zapasowego pliku .bak.
/proc/aquila_persistence_read_json(path, expected_version = 1, quarantine_on_error = TRUE)
	if(!istext(path) || !length(path))
		return null
	var/list/primary_err = list()
	var/list/primary_data = _aquila_persistence_decode_file(path, expected_version, primary_err)
	if(!isnull(primary_data))
		return primary_data
	if(!primary_err["missing"])
		if(primary_err["version_mismatch"])
			log_game("Aquila persistence: skipped [path] due to [primary_err["reason"]]")
		else if(quarantine_on_error)
			aquila_persistence_quarantine(path, primary_err["reason"] || "invalid payload")

	var/bak_path = "[path].bak"
	if(!fexists(bak_path))
		return null
	var/list/bak_err = list()
	var/list/bak_data = _aquila_persistence_decode_file(bak_path, expected_version, bak_err)
	if(!isnull(bak_data))
		log_game("Aquila persistence: loaded backup [bak_path] for [path]")
		return bak_data
	if(!bak_err["missing"])
		if(bak_err["version_mismatch"])
			log_game("Aquila persistence: skipped backup [bak_path] due to [bak_err["reason"]]")
		else if(quarantine_on_error)
			aquila_persistence_quarantine(bak_path, bak_err["reason"] || "invalid backup payload")
	return null

/// Przenosi uszkodzony plik do .broken zamiast tracić zawartość albo zawiesić start.
/proc/aquila_persistence_quarantine(path, reason = "corrupt")
	if(!istext(path) || !length(path) || !fexists(path))
		return FALSE
	var/broken_path = "[path].broken"
	// Źródło kasujemy dopiero, gdy kopia w kwarantannie naprawdę powstała
	if(!fcopy(path, broken_path) || !fexists(broken_path))
		log_game("Aquila persistence: failed to quarantine [path] to [broken_path] ([reason]), file left in place")
		return FALSE
	var/deleted = fdel(path)
	log_game("Aquila persistence: quarantined [path] to [broken_path] ([reason])")
	return deleted

/// Usuwa plik danych oraz jego pliki towarzyszące (.bak, .tmp).
/proc/aquila_persistence_wipe_file(path)
	if(!istext(path) || !length(path))
		return FALSE
	for(var/suffix in list("", ".bak", ".tmp"))
		var/candidate = "[path][suffix]"
		if(fexists(candidate))
			fdel(candidate)
	return TRUE

/// Rekurencyjnie usuwa zawartość wskazanego podkatalogu wewnątrz data/persistence/.
/proc/aquila_persistence_wipe_dir(dir_path)
	if(!istext(dir_path) || !length(dir_path))
		return FALSE
	var/normalized = copytext(dir_path, -1) == "/" ? dir_path : "[dir_path]/"
	// Bezpiecznik: nie pozwalamy na skasowanie niczego spoza data/persistence/ ani samego korzenia
	if(copytext(normalized, 1, length(AQUILA_PERSISTENCE_ROOT) + 1) != AQUILA_PERSISTENCE_ROOT)
		return FALSE
	if(normalized == AQUILA_PERSISTENCE_ROOT)
		return FALSE
	for(var/entry in flist(normalized))
		if(entry == "./" || entry == "../")
			continue
		var/full_entry = "[normalized][entry]"
		if(copytext(entry, -1) == "/")
			aquila_persistence_wipe_dir(full_entry)
		else
			fdel(full_entry)
	fdel(normalized)
	return TRUE

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); } } while (FALSE)

/datum/aquila_ship_persistence_module/unit_test_probe
	id = "_unit_test_probe"
	priority = 999
	var/probe_active = FALSE
	var/load_calls = 0
	var/save_calls = 0
	var/wipe_calls = 0
	var/last_loaded_value

/datum/aquila_ship_persistence_module/unit_test_probe/load_from_dir(ship_dir)
	if(!probe_active)
		return TRUE
	load_calls++
	var/list/loaded = aquila_persistence_read_json(get_save_path(ship_dir), schema_version)
	last_loaded_value = islist(loaded) ? loaded["token"] : null
	return TRUE

/datum/aquila_ship_persistence_module/unit_test_probe/save_to_dir(ship_dir)
	if(!probe_active)
		return TRUE
	save_calls++
	return aquila_persistence_write_json(get_save_path(ship_dir), list("token" = "round_saved"), schema_version)

/datum/aquila_ship_persistence_module/unit_test_probe/wipe_dir(ship_dir)
	if(!probe_active)
		return TRUE
	wipe_calls++
	return ..()

/datum/unit_test/aquila_persistence_core

/datum/unit_test/aquila_persistence_core/Run()
	var/runtimes_before = GLOB.total_runtimes
	var/test_root = "[AQUILA_PERSISTENCE_ROOT]_unit_test_tmp/"
	aquila_persistence_wipe_dir(test_root)

	// 1. Klucze mapy i katalogi statków
	TEST_ASSERT_EQUAL(aquila_persistence_map_key(""), null, "Empty map_path should produce null key")
	TEST_ASSERT_EQUAL(aquila_persistence_map_key("_maps/nsv/NSV_Triumph.dmm"), "mapsnsvnsvtriumphdmm", "Map key should normalize via ckey")
	TEST_ASSERT_EQUAL(aquila_persistence_ship_dir(""), null, "Empty map_key should produce null ship_dir")
	TEST_ASSERT_EQUAL(aquila_persistence_ship_dir("testship"), "[AQUILA_PERSISTENCE_SHIP_DIR]testship/", "ship_dir should resolve under AQUILA_PERSISTENCE_SHIP_DIR")

	// 2. Atomowy zapis do nieistniejącego podkatalogu + odczyt
	var/nested_file = "[test_root]nested/deep/state.json"
	TEST_ASSERT(aquila_persistence_write_json(nested_file, list("count" = 1, "label" = "alpha"), 1), "First atomic JSON write should succeed into nested dir")
	TEST_ASSERT(!fexists("[nested_file].tmp"), "Temporary .tmp file should be cleaned after atomic commit")
	TEST_ASSERT(!fexists("[nested_file].bak"), "First write should not create a .bak file")

	var/list/first_read = aquila_persistence_read_json(nested_file, 1)
	TEST_ASSERT(islist(first_read), "First read should return a valid payload list")
	TEST_ASSERT_EQUAL(first_read["count"], 1, "First read should preserve integer payload")
	TEST_ASSERT_EQUAL(first_read["label"], "alpha", "First read should preserve string payload")

	// 3. Drugi zapis rotuje .bak, a uszkodzony główny plik spada do .broken i wraca z .bak
	TEST_ASSERT(aquila_persistence_write_json(nested_file, list("count" = 2, "label" = "beta"), 1), "Second atomic JSON write should succeed")
	TEST_ASSERT(fexists("[nested_file].bak"), "Second write should rotate previous file to .bak")

	var/list/second_read = aquila_persistence_read_json(nested_file, 1)
	TEST_ASSERT_EQUAL(second_read["count"], 2, "Second read should return latest payload")

	fdel(nested_file)
	rustg_file_write("{corrupt json", nested_file)
	var/list/recovered = aquila_persistence_read_json(nested_file, 1)
	TEST_ASSERT(islist(recovered), "Corrupt primary should fall back to valid .bak")
	TEST_ASSERT_EQUAL(recovered["count"], 1, "Fallback should return backup payload")
	TEST_ASSERT(fexists("[nested_file].broken"), "Corrupt primary should be quarantined to .broken")
	TEST_ASSERT(!fexists(nested_file), "Quarantined corrupt primary should be removed from active path")

	// 4. Gdy i .bak jest uszkodzony, odczyt zwraca null bez runtime'ów
	fdel("[nested_file].bak")
	rustg_file_write("not-json", "[nested_file].bak")
	TEST_ASSERT_EQUAL(aquila_persistence_read_json(nested_file, 1), null, "Corrupt backup with missing primary should return null")
	TEST_ASSERT(fexists("[nested_file].bak.broken"), "Corrupt backup should also be quarantined to .broken")

	// 5. Niezgodność wersji schematu zwraca null
	var/versioned_file = "[test_root]versioned/state.json"
	TEST_ASSERT(aquila_persistence_write_json(versioned_file, list("flag" = TRUE), 2), "Version 2 write should succeed")
	TEST_ASSERT_EQUAL(aquila_persistence_read_json(versioned_file, 1), null, "Mismatched schema version should return null")

	// 6. Subsystem SSaquila_ship_persistence: moduły, flagi should_save() oraz wipe_ship()
	var/datum/aquila_ship_persistence_module/unit_test_probe/probe = SSaquila_ship_persistence.get_module("_unit_test_probe")
	TEST_ASSERT(istype(probe), "Probe module should be registered in SSaquila_ship_persistence")

	var/old_enabled = CONFIG_GET(flag/aquila_ship_persistence)
	var/old_non_canon = CONFIG_GET(flag/aquila_persistence_non_canon)
	var/old_skip_save = SSaquila_ship_persistence.skip_save
	var/old_active_dir = SSaquila_ship_persistence.active_ship_dir
	var/old_active_key = SSaquila_ship_persistence.active_map_key
	var/old_saved_round = SSaquila_ship_persistence.saved_this_round
	var/datum/ship_structure/old_structure = SSship_structure.structure
	var/old_struct_skip = old_structure ? old_structure.skip_save : FALSE
	var/old_struct_saved = old_structure ? old_structure.saved_this_round : FALSE
	var/old_struct_heavy = old_structure ? old_structure.heavy_damage : FALSE

	var/test_ship_key = "_unit_test_ship"
	var/test_ship_dir = aquila_persistence_ship_dir(test_ship_key)
	aquila_persistence_wipe_dir(test_ship_dir)

	var/datum/ship_structure/mock_structure = old_structure || new /datum/ship_structure(list(1), list(1, 1, 2, 2))
	var/old_mock_save_path = mock_structure.save_path
	mock_structure.save_path = "data/ship_structure/[test_ship_key].json"
	SSship_structure.structure = mock_structure

	var/global_sentinel = "[AQUILA_PERSISTENCE_GLOBAL_DIR]_unit_test_sentinel.json"
	// Sprawdzenia w osobnej procedurze: nieudana asercja kończy tylko ją, a sprzątanie poniżej i tak przywraca stan serwera
	check_ship_persistence(probe, mock_structure, test_ship_key, test_ship_dir, global_sentinel)

	// Sprzątanie stanu i plików testowych
	probe.probe_active = FALSE
	aquila_persistence_wipe_file(global_sentinel)
	aquila_persistence_wipe_dir(test_ship_dir)
	aquila_persistence_wipe_dir(test_root)

	mock_structure.save_path = old_mock_save_path
	mock_structure.skip_save = old_struct_skip
	mock_structure.saved_this_round = old_struct_saved
	mock_structure.heavy_damage = old_struct_heavy
	if(old_structure != mock_structure)
		SSship_structure.structure = old_structure
		qdel(mock_structure)

	CONFIG_SET(flag/aquila_ship_persistence, old_enabled)
	CONFIG_SET(flag/aquila_persistence_non_canon, old_non_canon)
	SSaquila_ship_persistence.skip_save = old_skip_save
	SSaquila_ship_persistence.active_ship_dir = old_active_dir
	SSaquila_ship_persistence.active_map_key = old_active_key
	SSaquila_ship_persistence.saved_this_round = old_saved_round

	TEST_ASSERT_EQUAL(GLOB.total_runtimes, runtimes_before, "aquila_persistence_core caused runtime errors")

/// Część testu na żywym SSaquila_ship_persistence. Wywołujący przywraca stan niezależnie od wyniku.
/datum/unit_test/aquila_persistence_core/proc/check_ship_persistence(datum/aquila_ship_persistence_module/unit_test_probe/probe, datum/ship_structure/mock_structure, test_ship_key, test_ship_dir, global_sentinel)
	TEST_ASSERT_EQUAL(mock_structure.ship_map_key(), test_ship_key, "ship_map_key should strip dir prefix and .json suffix")

	probe.probe_active = TRUE
	probe.load_calls = 0
	probe.save_calls = 0
	probe.wipe_calls = 0
	probe.last_loaded_value = null

	CONFIG_SET(flag/aquila_ship_persistence, TRUE)
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)
	SSaquila_ship_persistence.skip_save = FALSE
	mock_structure.skip_save = FALSE
	SSaquila_ship_persistence.active_map_key = test_ship_key
	SSaquila_ship_persistence.active_ship_dir = test_ship_dir

	TEST_ASSERT(SSaquila_ship_persistence.should_save(), "should_save should be TRUE when all save flags allow saving")

	SSaquila_ship_persistence.skip_save = TRUE
	TEST_ASSERT(!SSaquila_ship_persistence.should_save(), "should_save should be FALSE when SSaquila_ship_persistence.skip_save is TRUE")
	SSaquila_ship_persistence.skip_save = FALSE

	CONFIG_SET(flag/aquila_persistence_non_canon, TRUE)
	TEST_ASSERT(!SSaquila_ship_persistence.should_save(), "should_save should be FALSE when aquila_persistence_non_canon is TRUE")
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)

	mock_structure.skip_save = TRUE
	TEST_ASSERT(!SSaquila_ship_persistence.should_save(), "should_save should be FALSE when SSship_structure.structure.skip_save is TRUE")
	mock_structure.skip_save = FALSE

	CONFIG_SET(flag/aquila_ship_persistence, FALSE)
	TEST_ASSERT(!SSaquila_ship_persistence.should_save(), "should_save should be FALSE when aquila_ship_persistence config flag is FALSE")
	CONFIG_SET(flag/aquila_ship_persistence, TRUE)

	// Zapis -> odczyt przez SSaquila_ship_persistence
	TEST_ASSERT(SSaquila_ship_persistence.save_all(test_ship_dir), "save_all should persist active ship modules")
	TEST_ASSERT_EQUAL(probe.save_calls, 1, "save_all should invoke save_to_dir on registered modules")
	TEST_ASSERT(fexists(probe.get_save_path(test_ship_dir)), "Module JSON file should exist in test ship dir")

	TEST_ASSERT(SSaquila_ship_persistence.load_all(test_ship_dir), "load_all should load active ship modules")
	TEST_ASSERT_EQUAL(probe.load_calls, 1, "load_all should invoke load_from_dir on registered modules")
	TEST_ASSERT_EQUAL(probe.last_loaded_value, "round_saved", "load_all should read back token saved by save_all")

	// Kasowanie statku przez ship_structure.wipe() kasuje też pliki modułów w ships/<test_ship_key>/
	TEST_ASSERT(aquila_persistence_write_json(global_sentinel, list("keep" = TRUE), 1), "Global sentinel write should succeed")

	mock_structure.wipe("unit test wipe")
	TEST_ASSERT(probe.wipe_calls >= 1, "ship_structure.wipe should invoke module wipe_dir via SSaquila_ship_persistence")
	TEST_ASSERT(!fexists(probe.get_save_path(test_ship_dir)), "Ship module save file should be removed after wipe")
	TEST_ASSERT(!fexists(test_ship_dir), "Ship directory should be removed after wipe")
	TEST_ASSERT(fexists(global_sentinel), "Wiping ship persistence must never delete files in global/")

	// Sprawdzenie hooka apply_vote() dla nowego statku
	SSaquila_ship_persistence.skip_save = FALSE
	mock_structure.skip_save = FALSE
	SSaquila_ship_persistence.save_all(test_ship_dir)
	TEST_ASSERT(fexists(probe.get_save_path(test_ship_dir)), "Module JSON file should be recreated before vote wipe check")
	mock_structure.saved_this_round = TRUE
	mock_structure.heavy_damage = TRUE
	mock_structure.apply_vote()
	TEST_ASSERT(!fexists(probe.get_save_path(test_ship_dir)), "apply_vote losing keep vote on heavy damage should wipe ship persistence")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

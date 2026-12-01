/*
 * #20: Trwałe blizny bojowe i operacyjne postaci (SS13_character_scars + fallback JSON).
 * Preferencja gracza zapisuje się w SS13_preferences pod PREFERENCE_TAG_PERSISTENT_SCARS ("92").
 * Śmierć postaci albo zmiana ciała przed końcem rundy czyści blizny zapisane dla slotu;
 * wyjście przez kriokomórę zapisuje blizny od razu na żywym ciele i oznacza umysł jako sfinalizowany.
 */

#define PREFERENCE_TAG_PERSISTENT_SCARS "92"
#define AQUILA_SCARS_FALLBACK_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]character_scars.json"

GLOBAL_VAR_INIT(aquila_scars_table_ready, FALSE)

/datum/preferences
	/// Czy blizny mają przechodzić między zmianami dla zapisanego slotu (domyślnie TRUE)
	var/persistent_scars = TRUE
	/// Ostatni stan w bazie: zapis tylko po zmianie
	var/persistent_scars_saved = TRUE

/datum/preference/toggle/player/persistent_scars
	db_key = "persistent_scars"
	player_var = "persistent_scars"

/datum/preferences/load_from_database()
	. = ..()
	load_persistent_scars_pref()

/datum/preferences/proc/load_persistent_scars_pref()
	if(!SSdbcore.IsConnected() || !parent?.ckey)
		return
	var/datum/DBQuery/query = SSdbcore.NewQuery(
		"SELECT preference_value FROM [format_table_name("preferences")] WHERE ckey=:ckey AND preference_tag=:ptag",
		list("ckey" = parent.ckey, "ptag" = PREFERENCE_TAG_PERSISTENT_SCARS)
	)
	if(query.Execute() && query.NextRow())
		persistent_scars = !!text2num(query.item[1])
	else
		persistent_scars = initial(persistent_scars)
	qdel(query)
	persistent_scars_saved = persistent_scars

/datum/preferences/save_preferences()
	. = ..()
	if(persistent_scars == persistent_scars_saved || !SSdbcore.IsConnected() || !parent?.ckey || IS_GUEST_KEY(parent.ckey))
		return
	var/raw_value = persistent_scars ? "1" : "0"
	var/datum/DBQuery/query = SSdbcore.NewQuery(
		"INSERT INTO [format_table_name("preferences")] (ckey, preference_tag, preference_value) VALUES (:ckey, :ptag, :pvalue) ON DUPLICATE KEY UPDATE preference_value=:pvalue2",
		list("ckey" = parent.ckey, "ptag" = PREFERENCE_TAG_PERSISTENT_SCARS, "pvalue" = raw_value, "pvalue2" = raw_value)
	)
	if(query.Execute())
		persistent_scars_saved = persistent_scars
	qdel(query)

/mob/living/carbon/human
	var/aquila_persistence_ckey
	var/aquila_persistence_slot = 0
	var/aquila_persistent_scars_enabled = FALSE

/datum/mind
	var/datum/weakref/aquila_original_body_ref
	var/aquila_persistence_slot = 0
	var/aquila_persistent_scars_enabled = FALSE
	/// Krytyczne: trzymane na mind (nie na human), bo kriokapsuła kasuje ciało przed końcem rundy
	var/aquila_scars_finalized = FALSE
	/// Blizny zebrane przy nieudanym zapisie, do ponowienia na końcu rundy (ciało mogło już zniknąć)
	var/list/aquila_scars_pending_rows

/// Tworzy tabelę blizn, jeśli jeszcze nie istnieje w bazie (jak w SQL/aquila_persistence_v1.sql).
/proc/aquila_scars_ensure_table()
	if(!SSdbcore.IsConnected())
		return FALSE
	if(GLOB.aquila_scars_table_ready)
		return TRUE
	var/datum/DBQuery/query_create = SSdbcore.NewQuery({"
		CREATE TABLE IF NOT EXISTS [format_table_name("character_scars")] (
			`id` INT(11) UNSIGNED NOT NULL AUTO_INCREMENT,
			`ckey` VARCHAR(64) NOT NULL,
			`slot` INT(11) UNSIGNED NOT NULL,
			`body_zone` VARCHAR(32) NOT NULL,
			`description` VARCHAR(255) NOT NULL,
			`severity` TINYINT(3) UNSIGNED NOT NULL DEFAULT 1,
			`round_id` INT(11) UNSIGNED NULL,
			`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
			PRIMARY KEY (`id`),
			INDEX `idx_char_scars_owner` (`ckey`, `slot`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	"})
	var/success = query_create.Execute()
	qdel(query_create)
	GLOB.aquila_scars_table_ready = success
	return success

/// Zbiera listę blizn z kończyn żywego człowieka w formacie gotowym do zapisu.
/proc/aquila_scars_collect_from_human(mob/living/carbon/human/H)
	. = list()
	if(!istype(H))
		return
	for(var/obj/item/bodypart/limb as anything in H.bodyparts)
		if(!LAZYLEN(limb.scars))
			continue
		for(var/datum/scar/scar as anything in limb.scars)
			if(!istext(scar.description) || !length(scar.description))
				continue
			. += list(list(
				"body_zone" = "[limb.body_zone]",
				"description" = copytext_char(scar.description, 1, 256),
				"severity" = clamp(round(scar.severity), 1, 255),
			))

/// Nakłada listę zapisanych blizn na odpowiadające strefy ciała człowieka.
/proc/aquila_scars_apply_list(mob/living/carbon/human/H, list/scar_rows)
	if(!istype(H) || !islist(scar_rows) || !length(scar_rows))
		return 0
	var/applied = 0
	for(var/list/row as anything in scar_rows)
		if(!islist(row) || !istext(row["body_zone"]) || !istext(row["description"]))
			continue
		var/obj/item/bodypart/limb = H.get_bodypart(row["body_zone"])
		if(!limb)
			continue
		var/sev = isnum(row["severity"]) ? clamp(round(row["severity"]), 1, 255) : WOUND_SEVERITY_SEVERE
		limb.add_scar(row["description"], sev)
		applied++
	return applied

/// Wczytuje blizny postaci dla (ckey, slot) z SQL albo pliku zapasowego JSON. Null, gdy odczyt się nie udał (to nie to samo co brak blizn).
/proc/aquila_scars_load_for_slot(player_ckey, slot, fallback_file = AQUILA_SCARS_FALLBACK_FILE)
	if(!istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey) || !isnum(slot) || slot <= 0)
		return list()
	var/norm_ckey = ckey(player_ckey)
	if(fallback_file == AQUILA_SCARS_FALLBACK_FILE && SSdbcore.IsConnected() && aquila_scars_ensure_table())
		var/list/rows = list()
		var/datum/DBQuery/query = SSdbcore.NewQuery(
			"SELECT body_zone, description, severity FROM [format_table_name("character_scars")] WHERE ckey=:ckey AND slot=:slot ORDER BY id ASC",
			list("ckey" = norm_ckey, "slot" = round(slot))
		)
		if(!query.Execute())
			qdel(query)
			return null
		while(query.NextRow())
			rows += list(list(
				"body_zone" = query.item[1],
				"description" = query.item[2],
				"severity" = text2num(query.item[3]) || WOUND_SEVERITY_SEVERE,
			))
		qdel(query)
		return rows

	if(!fexists(fallback_file) && !fexists("[fallback_file].bak"))
		return list()
	var/list/all_data = aquila_persistence_read_json(fallback_file, 1)
	if(!islist(all_data))
		return null
	var/list/saved = all_data["[norm_ckey]:[round(slot)]"]
	return islist(saved) ? saved : list()

/// Nadpisuje blizny postaci dla (ckey, slot) w SQL albo w atomowym pliku JSON.
/proc/aquila_scars_save_for_slot(player_ckey, slot, list/scar_rows, fallback_file = AQUILA_SCARS_FALLBACK_FILE)
	if(!istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey) || !isnum(slot) || slot <= 0)
		return FALSE
	var/norm_ckey = ckey(player_ckey)
	var/slot_num = round(slot)
	var/list/rows = islist(scar_rows) ? scar_rows : list()

	if(fallback_file == AQUILA_SCARS_FALLBACK_FILE && SSdbcore.IsConnected() && aquila_scars_ensure_table())
		var/datum/DBQuery/query_del = SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("character_scars")] WHERE ckey=:ckey AND slot=:slot",
			list("ckey" = norm_ckey, "slot" = slot_num)
		)
		var/ok = query_del.Execute()
		qdel(query_del)
		if(!ok)
			return FALSE
		var/rid = GLOB.round_id ? text2num(GLOB.round_id) : null
		for(var/list/row as anything in rows)
			var/datum/DBQuery/query_ins = SSdbcore.NewQuery(
				"INSERT INTO [format_table_name("character_scars")] (ckey, slot, body_zone, description, severity, round_id) VALUES (:ckey, :slot, :zone, :desc, :sev, :rid)",
				list(
					"ckey" = norm_ckey,
					"slot" = slot_num,
					"zone" = "[row["body_zone"]]",
					"desc" = copytext_char("[row["description"]]", 1, 256),
					"sev" = clamp(round(row["severity"] || WOUND_SEVERITY_SEVERE), 1, 255),
					"rid" = rid,
				)
			)
			if(!query_ins.Execute())
				ok = FALSE
			qdel(query_ins)
		return ok

	var/list/all_data = aquila_persistence_read_json(fallback_file, 1) || list()
	var/slot_key = "[norm_ckey]:[slot_num]"
	if(length(rows))
		all_data[slot_key] = rows
	else
		all_data -= slot_key
	return aquila_persistence_write_json(fallback_file, all_data, 1)

/// Czyści wszystkie zapisane blizny dla (ckey, slot) np. po śmierci postaci.
/proc/aquila_scars_clear_for_slot(player_ckey, slot, fallback_file = AQUILA_SCARS_FALLBACK_FILE)
	if(!istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey) || !isnum(slot) || slot <= 0)
		return FALSE
	var/norm_ckey = ckey(player_ckey)
	var/slot_num = round(slot)

	if(fallback_file == AQUILA_SCARS_FALLBACK_FILE && SSdbcore.IsConnected() && aquila_scars_ensure_table())
		var/datum/DBQuery/query_del = SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("character_scars")] WHERE ckey=:ckey AND slot=:slot",
			list("ckey" = norm_ckey, "slot" = slot_num)
		)
		var/ok = query_del.Execute()
		qdel(query_del)
		return ok

	if(!fexists(fallback_file) && !fexists("[fallback_file].bak"))
		return TRUE
	var/list/all_data = aquila_persistence_read_json(fallback_file, 1)
	if(!islist(all_data))
		return FALSE
	var/slot_key = "[norm_ckey]:[slot_num]"
	if(!(slot_key in all_data))
		return TRUE
	all_data -= slot_key
	return aquila_persistence_write_json(fallback_file, all_data, 1)

/// Wiąże nowo utworzonego człowieka ze slotem postaci i ładuje blizny, jeśli opcja jest włączona.
/proc/aquila_scars_bind_character(mob/living/carbon/human/H, player_ckey, slot, enabled = TRUE, fallback_file = AQUILA_SCARS_FALLBACK_FILE)
	if(!istype(H) || !istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey) || !isnum(slot) || slot <= 0)
		return FALSE
	var/norm_ckey = ckey(player_ckey)
	var/slot_num = round(slot)
	H.aquila_persistence_ckey = norm_ckey
	H.aquila_persistence_slot = slot_num
	H.aquila_persistent_scars_enabled = !!enabled
	if(H.mind)
		H.mind.aquila_original_body_ref = WEAKREF(H)
		H.mind.aquila_persistence_slot = slot_num
		H.mind.aquila_persistent_scars_enabled = !!enabled
		H.mind.aquila_scars_finalized = FALSE
	if(!enabled)
		return TRUE
	var/list/saved_scars = aquila_scars_load_for_slot(norm_ckey, slot_num, fallback_file)
	if(!islist(saved_scars))
		// Nie wiemy, jakie blizny ma slot: koniec rundy nie może ich nadpisać stanem tego ciała
		H.aquila_persistent_scars_enabled = FALSE
		if(H.mind)
			H.mind.aquila_persistent_scars_enabled = FALSE
		return FALSE
	aquila_scars_apply_list(H, saved_scars)
	return TRUE

/// Zapisuje (gdy oryginalne ciało żyje) albo kasuje blizny (śmierć / zmiana ciała) raz na umysł.
/proc/aquila_scars_finalize_mind(datum/mind/M, mob/living/carbon/human/forced_body, fallback_file = AQUILA_SCARS_FALLBACK_FILE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon) || !M?.key || !M.aquila_persistence_slot || !M.aquila_persistent_scars_enabled || M.aquila_scars_finalized)
		return FALSE
	var/player_ckey = ckey(M.key)
	. = FALSE
	if(islist(M.aquila_scars_pending_rows))
		// Poprzedni zapis (np. z kriokomory) się nie udał, a ciała już nie ma: ponawiamy zebrane wtedy blizny
		. = aquila_scars_save_for_slot(player_ckey, M.aquila_persistence_slot, M.aquila_scars_pending_rows, fallback_file)
	else
		var/mob/living/carbon/human/original = M.aquila_original_body_ref?.resolve()
		// Kriokomora podaje ciało, które zaraz zniknie, ale liczy się tylko oryginalne ciało slotu
		var/body_ok = forced_body ? (forced_body == original) : (M.current == original)
		if(istype(original) && !QDELETED(original) && original.stat != DEAD && body_ok)
			var/list/rows = aquila_scars_collect_from_human(original)
			. = aquila_scars_save_for_slot(player_ckey, M.aquila_persistence_slot, rows, fallback_file)
			if(!.)
				M.aquila_scars_pending_rows = rows
		else
			. = aquila_scars_clear_for_slot(player_ckey, M.aquila_persistence_slot, fallback_file)
	if(.)
		M.aquila_scars_finalized = TRUE
		M.aquila_scars_pending_rows = null

/mob/dead/new_player/create_character(transfer_after)
	var/client/player_client = client
	var/datum/preferences/prefs = player_client?.prefs
	var/datum/character_save/char_save = prefs?.active_character
	var/slot = char_save?.slot_number || 0
	var/eligible = player_client && prefs && char_save && slot > 0 && !IS_GUEST_KEY(player_client.ckey) && !char_save.be_random_name && !char_save.be_random_body && !CONFIG_GET(flag/force_random_names) && !is_banned_from(ckey, "Appearance")
	var/scars_on = !!prefs?.persistent_scars
	var/player_ckey = player_client?.ckey
	. = ..()
	var/mob/living/carbon/human/H = .
	if(!istype(H) || !eligible)
		return .
	aquila_scars_bind_character(H, player_ckey, slot, scars_on)

/obj/machinery/cryopod/despawn_occupant()
	var/mob/living/carbon/human/human_occupant = occupant
	if(istype(human_occupant) && human_occupant.mind)
		aquila_scars_finalize_mind(human_occupant.mind, human_occupant)
	return ..()

/datum/controller/subsystem/persistence/CollectData()
	. = ..()
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return
	for(var/datum/mind/M as anything in SSticker.minds)
		aquila_scars_finalize_mind(M)

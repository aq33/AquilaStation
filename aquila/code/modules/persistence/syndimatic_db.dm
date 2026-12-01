/*
 * #45: Syndimatic — globalny, międzykampaniowy serwis fotograficzny (MariaDB + fallback JSON).
 * Działa w domenie GLOBAL: profile, obserwujący, blokady i posty nigdy nie są usuwane przez
 * zniszczenie statku czy reset kampanii. Posty bez profilu wygasają po 5 rundach.
 */

#define SYNDIMATIC_FALLBACK_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]syndimatic.json"
#define SYNDIMATIC_LEGACY_POST_LIFETIME 5
#define SYNDIMATIC_MAX_POSTS_PER_ROUND 3
#define SYNDIMATIC_POST_COOLDOWN (5 MINUTES)
#define SYNDIMATIC_MAX_CAPTION_LEN 512
#define SYNDIMATIC_MAX_COMMENT_LEN 280
#define SYNDIMATIC_MAX_BIO_LEN 255
#define SYNDIMATIC_MAX_HANDLE_LEN 32
#define SYNDIMATIC_MAX_DISPLAY_LEN 64
#define SYNDIMATIC_MAX_REASON_LEN 128
#define SYNDIMATIC_FEED_PAGE_SIZE 10
#define SYNDIMATIC_MAX_JSON_POSTS 250

GLOBAL_VAR_INIT(aquila_syndimatic_tables_ready, FALSE)
GLOBAL_DATUM(syndimatic_service, /datum/syndimatic_service)
GLOBAL_LIST_EMPTY(syndimatic_round_posts_by_ckey)
GLOBAL_LIST_EMPTY(syndimatic_last_post_time_by_ckey)

/// Zwraca globalny singleton serwisu Syndimatic.
/proc/aquila_syndimatic_service()
	if(!istype(GLOB.syndimatic_service))
		GLOB.syndimatic_service = new /datum/syndimatic_service()
	return GLOB.syndimatic_service

/// Komparator sortowania komentarzy malejąco po score, z remisem po kolejności comment_id.
/proc/cmp_aquila_syndimatic_comment(list/A, list/B)
	var/sa = isnum(A["score"]) ? A["score"] : 0
	var/sb = isnum(B["score"]) ? B["score"] : 0
	if(sa != sb)
		return sb - sa
	var/ia = isnum(A["comment_id"]) ? A["comment_id"] : 0
	var/ib = isnum(B["comment_id"]) ? B["comment_id"] : 0
	return ia - ib

/datum/syndimatic_service
	/// Ścieżka pliku zapasowego JSON, gdy baza SQL jest wyłączona (lub w testach jednostkowych).
	var/fallback_file
	/// Opcjonalne nadpisanie numeru rundy na potrzeby deterministycznych testów jednostkowych.
	var/current_round_override = null
	/// Numer rundy w trybie bez bazy (GLOB.round_id jest wtedy pusty): licznik z pliku stanu, zwiększany raz na rundę.
	var/json_round_counter = null

/datum/syndimatic_service/New()
	fallback_file = SYNDIMATIC_FALLBACK_FILE
	return ..()

/// Wyznacza bieżący numer rundy jako liczbę całkowitą.
/datum/syndimatic_service/proc/get_current_round()
	if(isnum(current_round_override))
		return current_round_override
	var/db_round = text2num("[GLOB.round_id]")
	if(db_round)
		return db_round
	if(isnull(json_round_counter))
		var/list/state = _load_json_state()
		json_round_counter = state["round_counter"]
	return json_round_counter

/// Bez numeru rundy z bazy liczymy rundy sami, inaczej wpisy bez profilu nigdy by nie wygasły.
/datum/syndimatic_service/proc/uses_json_round_counter()
	return !isnum(current_round_override) && !text2num("[GLOB.round_id]")

/// Blokada zmian w rundzie niekanonicznej. Zwraca odpowiedź z błędem albo null, gdy zmiana jest dozwolona.
/datum/syndimatic_service/proc/non_canon_error()
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return list("ok" = FALSE, "error" = "Tryb non-canon jest aktywny — zmiany w Syndimatic nie są zapisywane.")
	if(sql_lost())
		return list("ok" = FALSE, "error" = "Baza danych Syndimatic jest chwilowo niedostępna. Spróbuj później.")
	return null

/// Baza działała w tej rundzie, a teraz nie ma połączenia. Zapis do pliku zapasowego rozjechałby się z bazą, więc zmiany czekają.
/datum/syndimatic_service/proc/sql_lost()
	return fallback_file == SYNDIMATIC_FALLBACK_FILE && GLOB.aquila_syndimatic_tables_ready && !SSdbcore.IsConnected()

/// Zwraca bieżącą nazwę kampanii/mapy do oznaczania i filtrowania wpisów.
/datum/syndimatic_service/proc/get_campaign_tag()
	var/raw_tag = SSmapping.config?.map_name || "Aquila"
	return sanitize_plain(raw_tag, 64)

/// Sprawdza, czy serwis ma aktywne i gotowe połączenie MariaDB (wyłączane przy izolowanym fallback_file).
/datum/syndimatic_service/proc/use_sql()
	if(fallback_file != SYNDIMATIC_FALLBACK_FILE)
		return FALSE
	return SSdbcore.IsConnected() && ensure_tables()

/// Tworzy tabele SQL Syndimatic zgodne z SQL/aquila_persistence_v1.sql, jeśli jeszcze nie istnieją.
/datum/syndimatic_service/proc/ensure_tables()
	if(!SSdbcore.IsConnected())
		return FALSE
	if(GLOB.aquila_syndimatic_tables_ready)
		return TRUE

	var/list/ddl_queries = list(
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_profiles")] (
				`profile_id` CHAR(64) NOT NULL,
				`ckey` VARCHAR(64) NOT NULL,
				`slot` INT(11) UNSIGNED NULL,
				`handle` VARCHAR(64) NOT NULL,
				`display_name` VARCHAR(96) NOT NULL,
				`avatar_media_id` VARCHAR(64) NULL,
				`bio` VARCHAR(255) NULL,
				`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
				PRIMARY KEY (`profile_id`),
				UNIQUE KEY `uniq_syndimatic_handle` (`handle`),
				INDEX `idx_syndimatic_ckey` (`ckey`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_posts")] (
				`post_id` CHAR(36) NOT NULL,
				`profile_id` CHAR(64) NOT NULL,
				`ckey` VARCHAR(64) NOT NULL,
				`campaign_tag` VARCHAR(64) NULL,
				`media_id` VARCHAR(64) NOT NULL,
				`caption` VARCHAR(512) NOT NULL,
				`round_id` INT(11) UNSIGNED NOT NULL,
				`likes_count` INT(10) UNSIGNED NOT NULL DEFAULT 0,
				`is_deleted` TINYINT(1) NOT NULL DEFAULT 0,
				`expires_round` INT(11) UNSIGNED NULL,
				`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
				PRIMARY KEY (`post_id`),
				INDEX `idx_syndimatic_posts_recent` (`is_deleted`, `created_at` DESC),
				INDEX `idx_syndimatic_posts_profile` (`profile_id`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_comments")] (
				`comment_id` BIGINT(20) UNSIGNED NOT NULL AUTO_INCREMENT,
				`post_id` CHAR(36) NOT NULL,
				`profile_id` CHAR(64) NOT NULL,
				`body` VARCHAR(280) NOT NULL,
				`score` INT(11) NOT NULL DEFAULT 0,
				`is_deleted` TINYINT(1) NOT NULL DEFAULT 0,
				`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
				PRIMARY KEY (`comment_id`),
				INDEX `idx_syndimatic_comments_post` (`post_id`, `is_deleted`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_follows")] (
				`follower_profile_id` CHAR(64) NOT NULL,
				`target_profile_id` CHAR(64) NOT NULL,
				`notify_mode` TINYINT(3) UNSIGNED NOT NULL DEFAULT 1,
				`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
				PRIMARY KEY (`follower_profile_id`, `target_profile_id`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_blocks")] (
				`blocker_ckey` VARCHAR(64) NOT NULL,
				`target_profile_id` CHAR(64) NOT NULL,
				`reason` VARCHAR(128) NULL,
				`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
				PRIMARY KEY (`blocker_ckey`, `target_profile_id`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_likes")] (
				`post_id` CHAR(36) NOT NULL,
				`ckey` VARCHAR(64) NOT NULL,
				`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
				PRIMARY KEY (`post_id`, `ckey`),
				INDEX `idx_syndimatic_likes_ckey` (`ckey`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
		{"
			CREATE TABLE IF NOT EXISTS [format_table_name("syndimatic_comment_votes")] (
				`comment_id` BIGINT(20) UNSIGNED NOT NULL,
				`ckey` VARCHAR(64) NOT NULL,
				`vote` TINYINT(4) NOT NULL,
				PRIMARY KEY (`comment_id`, `ckey`),
				INDEX `idx_syndimatic_votes_ckey` (`ckey`)
			) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
		"},
	)

	var/list/table_names = list("syndimatic_profiles", "syndimatic_posts", "syndimatic_comments", "syndimatic_follows", "syndimatic_blocks", "syndimatic_likes", "syndimatic_comment_votes")
	var/list/existing = list()
	var/list/params = list()
	var/list/full_names = list()
	for(var/table in table_names)
		full_names += format_table_name(table)
	var/in_list = _sql_in_list(full_names, "t", params)
	var/datum/DBQuery/Q_exist = SSdbcore.NewQuery(
		"SELECT table_name FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name IN ([in_list])",
		params
	)
	if(Q_exist.Execute())
		while(Q_exist.NextRow())
			existing["[Q_exist.item[1]]"] = TRUE
	qdel(Q_exist)

	for(var/i in 1 to length(ddl_queries))
		if(existing[full_names[i]])
			continue
		var/datum/DBQuery/Q = SSdbcore.NewQuery(ddl_queries[i])
		var/ok = Q.Execute()
		qdel(Q)
		if(!ok)
			return FALSE

	GLOB.aquila_syndimatic_tables_ready = TRUE
	return TRUE

/// Bezpiecznie czyści tekst przeznaczony do wyświetlenia w React TGUI (bez podwójnego kodowania HTML).
/datum/syndimatic_service/proc/sanitize_plain(raw_text, max_len = 255)
	if(!istext(raw_text))
		return ""
	var/cleaned = strip_html_simple(raw_text, (max_len * 4) + 1)
	cleaned = sanitize_simple(cleaned, list("\n" = " ", "\t" = " "))
	cleaned = trim(cleaned, max_len * 4)
	if(length_char(cleaned) > max_len)
		cleaned = copytext_char(cleaned, 1, max_len + 1)
	return cleaned

/// Normalizuje nazwę uchwytu @handle do małych liter, cyfr i podkreśleń (minimum 3 znaki).
/datum/syndimatic_service/proc/sanitize_handle(raw_handle)
	if(!istext(raw_handle))
		return null
	var/text_val = lowertext(trim(raw_handle, SYNDIMATIC_MAX_HANDLE_LEN * 2))
	if(copytext(text_val, 1, 2) == "@")
		text_val = copytext(text_val, 2)
	var/static/regex/bad_chars = regex(@"[^a-z0-9_]", "g")
	text_val = bad_chars.Replace(text_val, "_")
	var/static/regex/multi_under = regex(@"_+", "g")
	text_val = multi_under.Replace(text_val, "_")
	while(length(text_val) && copytext(text_val, 1, 2) == "_")
		text_val = copytext(text_val, 2)
	if(length(text_val) > SYNDIMATIC_MAX_HANDLE_LEN)
		text_val = copytext(text_val, 1, SYNDIMATIC_MAX_HANDLE_LEN + 1)
	while(length(text_val) && copytext(text_val, length(text_val)) == "_")
		text_val = copytext(text_val, 1, length(text_val))
	if(length(text_val) < 3)
		return null
	return text_val

/// Wyznacza deterministyczne 64-znakowe ID profilu dla pary (ckey, slot).
/datum/syndimatic_service/proc/make_profile_id(user_ckey, slot = 0)
	var/norm_ckey = ckey(user_ckey)
	if(!length(norm_ckey))
		return null
	var/norm_slot = isnum(slot) ? max(0, round(slot)) : 0
	return rustg_hash_string(RUSTG_HASH_SHA256, "[norm_ckey]:[norm_slot]")

/// Generuje unikalne ID wpisu mieszczące się w CHAR(36).
/datum/syndimatic_service/proc/make_post_id(user_ckey)
	return "p_[md5("[ckey(user_ckey)]-[world.realtime]-[world.time]-[rand(1, 999999)]")]"

/// Wczytuje stan globalny Syndimatic z pliku fallback JSON.
/datum/syndimatic_service/proc/_load_json_state()
	var/list/payload = aquila_persistence_read_json(fallback_file, 1, quarantine_on_error = FALSE)
	var/list/state = islist(payload) ? payload : list()
	var/load_failed = !islist(payload) && (fexists(fallback_file) || fexists("[fallback_file].bak"))
	var/list/raw_profiles = state["profiles"]
	var/list/raw_posts = state["posts"]
	var/list/raw_comments = state["comments"]
	var/list/raw_follows = state["follows"]
	var/list/raw_blocks = state["blocks"]
	var/list/raw_likes = state["likes"]
	var/list/raw_votes = state["comment_votes"]
	return list(
		"profiles" = islist(raw_profiles) ? raw_profiles.Copy() : list(),
		"posts" = islist(raw_posts) ? raw_posts.Copy() : list(),
		"comments" = islist(raw_comments) ? raw_comments.Copy() : list(),
		"follows" = islist(raw_follows) ? raw_follows.Copy() : list(),
		"blocks" = islist(raw_blocks) ? raw_blocks.Copy() : list(),
		"likes" = islist(raw_likes) ? raw_likes.Copy() : list(),
		"comment_votes" = islist(raw_votes) ? raw_votes.Copy() : list(),
		"next_comment_id" = isnum(state["next_comment_id"]) ? max(1, round(state["next_comment_id"])) : 1,
		"round_counter" = isnum(state["round_counter"]) ? max(0, round(state["round_counter"])) : 0,
		"load_failed" = load_failed,
	)

/// Buduje listę miejsc na parametry zapytania IN (:prefix1, :prefix2...) i dopisuje wartości do params.
/datum/syndimatic_service/proc/_sql_in_list(list/values, prefix, list/params)
	var/list/holders = list()
	var/i = 0
	for(var/value in values)
		i++
		holders += ":[prefix][i]"
		params["[prefix][i]"] = value
	return jointext(holders, ", ")

/// Zwraca zbiór post_id (klucz -> TRUE) spośród podanych, które gracz polubił.
/datum/syndimatic_service/proc/_liked_post_ids(norm_ckey, list/post_ids)
	var/list/out = list()
	if(!length(norm_ckey) || !length(post_ids))
		return out
	if(use_sql())
		var/list/params = list("ck" = norm_ckey)
		var/in_list = _sql_in_list(post_ids, "p", params)
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT post_id FROM [format_table_name("syndimatic_likes")] WHERE ckey=:ck AND post_id IN ([in_list])",
			params
		)
		if(Q.Execute())
			while(Q.NextRow())
				out["[Q.item[1]]"] = TRUE
		qdel(Q)
		return out
	var/list/likes = _load_json_state()["likes"]
	for(var/post_id in post_ids)
		var/list/likers = likes[post_id]
		if(islist(likers) && likers[norm_ckey])
			out[post_id] = TRUE
	return out

/// Zwraca głosy gracza na podane komentarze ("comment_id" -> 1 / -1).
/datum/syndimatic_service/proc/_comment_votes(norm_ckey, list/comment_ids)
	var/list/out = list()
	if(!length(norm_ckey) || !length(comment_ids))
		return out
	if(use_sql())
		var/list/params = list("ck" = norm_ckey)
		var/in_list = _sql_in_list(comment_ids, "c", params)
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT comment_id, vote FROM [format_table_name("syndimatic_comment_votes")] WHERE ckey=:ck AND comment_id IN ([in_list])",
			params
		)
		if(Q.Execute())
			while(Q.NextRow())
				out["[text2num("[Q.item[1]]")]"] = text2num("[Q.item[2]]") || 0
		qdel(Q)
		return out
	var/list/votes = _load_json_state()["comment_votes"]
	for(var/cid in comment_ids)
		var/list/voters = votes["[cid]"]
		if(islist(voters) && voters[norm_ckey])
			out["[cid]"] = voters[norm_ckey]
	return out

/// Atomowo zapisuje stan globalny Syndimatic do pliku fallback JSON.
/datum/syndimatic_service/proc/_save_json_state(list/state)
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return FALSE
	if(state["load_failed"])
		return FALSE
	var/list/to_save = state.Copy()
	to_save -= "load_failed"
	return aquila_persistence_write_json(fallback_file, to_save, 1)

/// Konwertuje wiersz profilu SQL lub JSON do ujednoliconego słownika.
/datum/syndimatic_service/proc/_normalize_profile(list/raw)
	if(!islist(raw))
		return null
	return list(
		"profile_id" = "[raw["profile_id"]]",
		"ckey" = ckey(raw["ckey"]),
		"slot" = isnum(text2num("[raw["slot"]]")) ? text2num("[raw["slot"]]") : 0,
		"handle" = "[raw["handle"]]",
		"display_name" = "[raw["display_name"]]",
		"avatar_media_id" = istext(raw["avatar_media_id"]) && length(raw["avatar_media_id"]) ? raw["avatar_media_id"] : null,
		"bio" = istext(raw["bio"]) ? raw["bio"] : "",
		"created_at" = istext(raw["created_at"]) ? raw["created_at"] : "",
	)

/// Pobiera profil po jego profile_id.
/datum/syndimatic_service/proc/get_profile_by_id(profile_id)
	if(!istext(profile_id) || !length(profile_id))
		return null
	if(use_sql())
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT profile_id, ckey, slot, handle, display_name, avatar_media_id, bio, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') FROM [format_table_name("syndimatic_profiles")] WHERE profile_id=:pid LIMIT 1",
			list("pid" = profile_id)
		)
		var/list/prof = null
		if(Q.Execute() && Q.NextRow())
			prof = _normalize_profile(list(
				"profile_id" = Q.item[1],
				"ckey" = Q.item[2],
				"slot" = text2num("[Q.item[3]]"),
				"handle" = Q.item[4],
				"display_name" = Q.item[5],
				"avatar_media_id" = Q.item[6],
				"bio" = Q.item[7],
				"created_at" = Q.item[8],
			))
		qdel(Q)
		return prof

	var/list/state = _load_json_state()
	for(var/list/entry in state["profiles"])
		if(islist(entry) && entry["profile_id"] == profile_id)
			return _normalize_profile(entry)
	return null

/// Pobiera profil przypisany do (user_ckey, slot).
/datum/syndimatic_service/proc/get_profile_by_ckey(user_ckey, slot = 0)
	var/pid = make_profile_id(user_ckey, slot)
	if(!pid)
		return null
	return get_profile_by_id(pid)

/// Zwraca listę zarejestrowanych profili Syndimatic.
/datum/syndimatic_service/proc/list_profiles(limit = 50)
	var/list/results = list()
	if(use_sql())
		var/safe_limit = clamp(round(limit), 1, 200)
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT profile_id, ckey, slot, handle, display_name, avatar_media_id, bio, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') FROM [format_table_name("syndimatic_profiles")] ORDER BY created_at DESC LIMIT [safe_limit]"
		)
		if(Q.Execute())
			while(Q.NextRow())
				results += list(_normalize_profile(list(
					"profile_id" = Q.item[1],
					"ckey" = Q.item[2],
					"slot" = text2num("[Q.item[3]]"),
					"handle" = Q.item[4],
					"display_name" = Q.item[5],
					"avatar_media_id" = Q.item[6],
					"bio" = Q.item[7],
					"created_at" = Q.item[8],
				)))
		qdel(Q)
		return results

	var/list/state = _load_json_state()
	var/list/profiles = state["profiles"]
	var/count = 0
	for(var/i = length(profiles), i >= 1 && count < limit, i--)
		var/list/entry = profiles[i]
		if(islist(entry))
			results += list(_normalize_profile(entry))
			count++
	return results

/// Tworzy lub aktualizuje profil Syndimatic gracza dla danego (ckey, slot).
/datum/syndimatic_service/proc/upsert_profile(user_ckey, slot, raw_handle, raw_display_name, raw_bio = "", avatar_media_id = null)
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return list("ok" = FALSE, "error" = "Tryb non-canon jest aktywny — zmiany profili są zablokowane.")
	var/list/write_blocked = non_canon_error()
	if(write_blocked)
		return write_blocked
	var/norm_ckey = ckey(user_ckey)
	var/norm_slot = isnum(slot) ? max(0, round(slot)) : 0
	var/pid = make_profile_id(norm_ckey, norm_slot)
	if(!pid)
		return list("ok" = FALSE, "error" = "Nieprawidłowy klucz konta użytkownika.")

	var/clean_handle = sanitize_handle(raw_handle)
	if(!clean_handle)
		return list("ok" = FALSE, "error" = "Uchwyt @handle musi mieć co najmniej 3 znaki (litery, cyfry lub _).")

	var/clean_name = sanitize_plain(raw_display_name, SYNDIMATIC_MAX_DISPLAY_LEN)
	if(!length(clean_name))
		clean_name = clean_handle
	var/clean_bio = sanitize_plain(raw_bio, SYNDIMATIC_MAX_BIO_LEN)

	var/datum/syndimatic_media_cache/media_cache = aquila_syndimatic_media()
	var/valid_avatar = (istext(avatar_media_id) && media_cache.is_valid_media_id(avatar_media_id)) ? avatar_media_id : null

	if(use_sql())
		var/datum/DBQuery/Q_dup = SSdbcore.NewQuery(
			"SELECT profile_id FROM [format_table_name("syndimatic_profiles")] WHERE handle=:handle AND profile_id != :pid LIMIT 1",
			list("handle" = clean_handle, "pid" = pid)
		)
		var/taken = Q_dup.Execute() && Q_dup.NextRow()
		qdel(Q_dup)
		if(taken)
			return list("ok" = FALSE, "error" = "Wybrany uchwyt @[clean_handle] jest już zajęty przez inny profil.")

		// Osobno INSERT i UPDATE po profile_id: ON DUPLICATE KEY łapał też UNIQUE(handle) i nadpisywał cudzy profil
		var/datum/DBQuery/Q_up
		if(islist(get_profile_by_id(pid)))
			Q_up = SSdbcore.NewQuery(
				"UPDATE [format_table_name("syndimatic_profiles")] SET handle=:handle, display_name=:dname, avatar_media_id=COALESCE(:avatar, avatar_media_id), bio=:bio WHERE profile_id=:pid",
				list("pid" = pid, "handle" = clean_handle, "dname" = clean_name, "avatar" = valid_avatar, "bio" = clean_bio)
			)
		else
			Q_up = SSdbcore.NewQuery(
				"INSERT INTO [format_table_name("syndimatic_profiles")] (profile_id, ckey, slot, handle, display_name, avatar_media_id, bio) VALUES (:pid, :ckey, :slot, :handle, :dname, :avatar, :bio)",
				list(
					"pid" = pid,
					"ckey" = norm_ckey,
					"slot" = norm_slot,
					"handle" = clean_handle,
					"dname" = clean_name,
					"avatar" = valid_avatar,
					"bio" = clean_bio,
				)
			)
		var/ok = Q_up.Execute()
		qdel(Q_up)
		if(!ok)
			return list("ok" = FALSE, "error" = "Nie udało się zapisać profilu w bazie danych.")
		return list("ok" = TRUE, "profile" = get_profile_by_id(pid))

	var/list/state = _load_json_state()
	var/list/profiles = state["profiles"]
	var/list/existing = null
	for(var/list/entry in profiles)
		if(!islist(entry))
			continue
		if(entry["handle"] == clean_handle && entry["profile_id"] != pid)
			return list("ok" = FALSE, "error" = "Wybrany uchwyt @[clean_handle] jest już zajęty przez inny profil.")
		if(entry["profile_id"] == pid)
			existing = entry

	var/now_text = time2text(world.realtime, "YYYY-MM-DD hh:mm")
	if(islist(existing))
		existing["handle"] = clean_handle
		existing["display_name"] = clean_name
		if(valid_avatar)
			existing["avatar_media_id"] = valid_avatar
		existing["bio"] = clean_bio
	else
		existing = list(
			"profile_id" = pid,
			"ckey" = norm_ckey,
			"slot" = norm_slot,
			"handle" = clean_handle,
			"display_name" = clean_name,
			"avatar_media_id" = valid_avatar,
			"bio" = clean_bio,
			"created_at" = now_text,
		)
		profiles += list(existing)
	if(!_save_json_state(state))
		return list("ok" = FALSE, "error" = "Nie udało się zapisać profilu do pliku.")
	return list("ok" = TRUE, "profile" = _normalize_profile(existing))

/// Zwraca liczbę pozostałych publikacji dostępnych dla gracza w bieżącej rundzie.
/datum/syndimatic_service/proc/get_remaining_posts(user_ckey)
	var/norm_ckey = ckey(user_ckey)
	var/used = GLOB.syndimatic_round_posts_by_ckey[norm_ckey] || 0
	return max(0, SYNDIMATIC_MAX_POSTS_PER_ROUND - used)

/// Komunikat, gdy gracz wyczerpał limit publikacji w rundzie albo nie odczekał przerwy. Null, gdy może publikować.
/datum/syndimatic_service/proc/post_limit_error(user_ckey)
	var/norm_ckey = ckey(user_ckey)
	var/used = GLOB.syndimatic_round_posts_by_ckey[norm_ckey] || 0
	if(used >= SYNDIMATIC_MAX_POSTS_PER_ROUND)
		return "Osiągnięto limit publikacji w tej rundzie ([SYNDIMATIC_MAX_POSTS_PER_ROUND])."
	var/last_time = GLOB.syndimatic_last_post_time_by_ckey[norm_ckey]
	if(isnum(last_time) && (world.time - last_time) < SYNDIMATIC_POST_COOLDOWN)
		var/secs_left = max(1, round((SYNDIMATIC_POST_COOLDOWN - (world.time - last_time)) / 10))
		return "Odczekaj jeszcze [secs_left] s przed kolejną publikacją."
	return null

/// Tworzy nowy wpis Syndimatic z opcjonalnym trybem bez konta (wygasającym po 5 rundach).
/datum/syndimatic_service/proc/create_post(user_ckey, profile_id, media_id, raw_caption, campaign_tag = null, legacy_anonymous = FALSE, bypass_limits = FALSE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return list("ok" = FALSE, "error" = "Tryb non-canon jest aktywny — publikacja wpisów jest zablokowana.")
	var/list/write_blocked = non_canon_error()
	if(write_blocked)
		return write_blocked
	var/norm_ckey = ckey(user_ckey)
	if(!length(norm_ckey))
		return list("ok" = FALSE, "error" = "Brak poprawnego klucza autora.")

	var/datum/syndimatic_media_cache/media_cache = aquila_syndimatic_media()
	if(!media_cache.is_valid_media_id(media_id))
		return list("ok" = FALSE, "error" = "Do publikacji wymagane jest ważne zdjęcie.")

	var/clean_caption = sanitize_plain(raw_caption, SYNDIMATIC_MAX_CAPTION_LEN)
	if(!length(clean_caption))
		clean_caption = "Bez opisu."

	var/used = GLOB.syndimatic_round_posts_by_ckey[norm_ckey] || 0
	if(!bypass_limits)
		var/limit_err = post_limit_error(norm_ckey)
		if(limit_err)
			return list("ok" = FALSE, "error" = limit_err)
		// Rezerwacja przed zapytaniami: drugie żądanie w trakcie zapisu widzi już zajęty limit
		GLOB.syndimatic_round_posts_by_ckey[norm_ckey] = used + 1
		GLOB.syndimatic_last_post_time_by_ckey[norm_ckey] = world.time

	var/resolved_profile_id = ""
	if(!legacy_anonymous && istext(profile_id) && length(profile_id))
		var/list/author_prof = get_profile_by_id(profile_id)
		if(islist(author_prof) && author_prof["ckey"] == norm_ckey)
			resolved_profile_id = profile_id

	var/curr_round = get_current_round()
	var/expires_round = length(resolved_profile_id) ? null : (curr_round + SYNDIMATIC_LEGACY_POST_LIFETIME)
	var/clean_campaign = sanitize_plain(campaign_tag || get_campaign_tag(), 64)
	var/post_id = make_post_id(norm_ckey)
	var/now_text = time2text(world.realtime, "YYYY-MM-DD hh:mm")

	if(use_sql())
		var/datum/DBQuery/Q_ins = SSdbcore.NewQuery(
			{"
				INSERT INTO [format_table_name("syndimatic_posts")]
					(post_id, profile_id, ckey, campaign_tag, media_id, caption, round_id, likes_count, is_deleted, expires_round)
				VALUES
					(:pid, :profid, :ckey, :ctag, :mid, :caption, :rid, 0, 0, :exr)
			"},
			list(
				"pid" = post_id,
				"profid" = resolved_profile_id,
				"ckey" = norm_ckey,
				"ctag" = length(clean_campaign) ? clean_campaign : null,
				"mid" = media_id,
				"caption" = clean_caption,
				"rid" = max(0, round(curr_round)),
				"exr" = expires_round,
			)
		)
		var/ok = Q_ins.Execute()
		qdel(Q_ins)
		if(!ok)
			release_post_reservation(norm_ckey, bypass_limits)
			return list("ok" = FALSE, "error" = "Błąd zapisu wpisu w bazie danych.")
	else
		var/list/state = _load_json_state()
		var/list/posts = state["posts"]
		var/list/new_post = list(
			"post_id" = post_id,
			"profile_id" = resolved_profile_id,
			"ckey" = norm_ckey,
			"campaign_tag" = clean_campaign,
			"media_id" = media_id,
			"caption" = clean_caption,
			"round_id" = curr_round,
			"likes_count" = 0,
			"is_deleted" = FALSE,
			"expires_round" = expires_round,
			"created_at" = now_text,
		)
		posts += list(new_post)
		if(length(posts) > SYNDIMATIC_MAX_JSON_POSTS)
			posts.Cut(1, length(posts) - SYNDIMATIC_MAX_JSON_POSTS + 1)
		if(!_save_json_state(state))
			release_post_reservation(norm_ckey, bypass_limits)
			return list("ok" = FALSE, "error" = "Nie udało się zapisać wpisu do pliku.")

	return list("ok" = TRUE, "post_id" = post_id, "expires_round" = expires_round)

/// Oddaje miejsce w limicie publikacji po nieudanym zapisie wpisu.
/datum/syndimatic_service/proc/release_post_reservation(norm_ckey, bypass_limits)
	if(bypass_limits)
		return
	GLOB.syndimatic_round_posts_by_ckey[norm_ckey] = max(0, (GLOB.syndimatic_round_posts_by_ckey[norm_ckey] || 1) - 1)
	GLOB.syndimatic_last_post_time_by_ckey -= norm_ckey

/// Oznacza jako wygasłe wpisy bez profilu, których expires_round <= bieżąca runda.
/datum/syndimatic_service/proc/purge_expired_posts()
	var/curr_round = get_current_round()
	if(use_sql())
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"UPDATE [format_table_name("syndimatic_posts")] SET is_deleted=1 WHERE is_deleted=0 AND expires_round IS NOT NULL AND expires_round > 0 AND expires_round <= :crid",
			list("crid" = curr_round)
		)
		Q.Execute()
		qdel(Q)
		return TRUE

	if(!fexists(fallback_file))
		return FALSE
	var/list/state = _load_json_state()
	var/changed = FALSE
	// Wołane raz na rundę przy starcie SSpersistence: bez bazy to jest nasz znacznik nowej rundy
	if(uses_json_round_counter())
		state["round_counter"] = state["round_counter"] + 1
		json_round_counter = state["round_counter"]
		curr_round = json_round_counter
		changed = TRUE
	for(var/list/post in state["posts"])
		if(!islist(post) || post["is_deleted"])
			continue
		var/exp_r = text2num("[post["expires_round"]]")
		if(isnum(exp_r) && exp_r > 0 && exp_r <= curr_round)
			post["is_deleted"] = TRUE
			changed = TRUE
	if(changed)
		_save_json_state(state)
	return changed

/// Wyszukuje profil z podanej listy mapowań profile_id -> profil (albo dociąga go z bazy).
/datum/syndimatic_service/proc/_resolve_profile_cached(profile_id, list/profile_map)
	if(!istext(profile_id) || !length(profile_id))
		return null
	if(profile_id in profile_map)
		return profile_map[profile_id]
	var/list/loaded = get_profile_by_id(profile_id)
	profile_map[profile_id] = loaded
	return loaded

/// Zwraca listę profile_id obserwowanych przez follower_profile_id.
/datum/syndimatic_service/proc/get_following_ids(follower_profile_id)
	var/list/out = list()
	if(!istext(follower_profile_id) || !length(follower_profile_id))
		return out
	if(use_sql())
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT target_profile_id FROM [format_table_name("syndimatic_follows")] WHERE follower_profile_id=:fid",
			list("fid" = follower_profile_id)
		)
		if(Q.Execute())
			while(Q.NextRow())
				out += "[Q.item[1]]"
		qdel(Q)
		return out

	var/list/state = _load_json_state()
	for(var/list/entry in state["follows"])
		if(islist(entry) && entry["follower_profile_id"] == follower_profile_id)
			out += "[entry["target_profile_id"]]"
	return out

/// Zwraca słownik zablokowanych profile_id (klucz -> powód) dla danego blocker_ckey.
/datum/syndimatic_service/proc/get_blocked_map(blocker_ckey)
	var/list/out = list()
	var/norm_ckey = ckey(blocker_ckey)
	if(!length(norm_ckey))
		return out
	if(use_sql())
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT target_profile_id, reason FROM [format_table_name("syndimatic_blocks")] WHERE blocker_ckey=:bckey",
			list("bckey" = norm_ckey)
		)
		if(Q.Execute())
			while(Q.NextRow())
				out["[Q.item[1]]"] = Q.item[2] || ""
		qdel(Q)
		return out

	var/list/state = _load_json_state()
	for(var/list/entry in state["blocks"])
		if(islist(entry) && ckey(entry["blocker_ckey"]) == norm_ckey)
			out["[entry["target_profile_id"]]"] = entry["reason"] || ""
	return out

/// Zwraca listę profili zablokowanych przez blocker_ckey z ich metadanymi.
/datum/syndimatic_service/proc/get_blocked_profiles(blocker_ckey)
	var/list/blocked_map = get_blocked_map(blocker_ckey)
	var/list/out = list()
	for(var/pid in blocked_map)
		var/list/prof = get_profile_by_id(pid)
		out += list(list(
			"profile_id" = pid,
			"handle" = islist(prof) ? prof["handle"] : "nieznany",
			"display_name" = islist(prof) ? prof["display_name"] : pid,
			"reason" = blocked_map[pid],
		))
	return out

/// Oblicza statystyki profilu (liczba postów, obserwujących i obserwowanych).
/datum/syndimatic_service/proc/get_profile_stats(profile_id)
	var/list/stats = list("posts_count" = 0, "followers_count" = 0, "following_count" = 0)
	if(!istext(profile_id) || !length(profile_id))
		return stats
	var/curr_round = get_current_round()
	if(use_sql())
		var/datum/DBQuery/Q_p = SSdbcore.NewQuery(
			"SELECT COUNT(*) FROM [format_table_name("syndimatic_posts")] WHERE profile_id=:pid AND is_deleted=0 AND (expires_round IS NULL OR expires_round > :crid)",
			list("pid" = profile_id, "crid" = curr_round)
		)
		if(Q_p.Execute() && Q_p.NextRow())
			stats["posts_count"] = text2num("[Q_p.item[1]]") || 0
		qdel(Q_p)

		var/datum/DBQuery/Q_f1 = SSdbcore.NewQuery(
			"SELECT COUNT(*) FROM [format_table_name("syndimatic_follows")] WHERE target_profile_id=:pid",
			list("pid" = profile_id)
		)
		if(Q_f1.Execute() && Q_f1.NextRow())
			stats["followers_count"] = text2num("[Q_f1.item[1]]") || 0
		qdel(Q_f1)

		var/datum/DBQuery/Q_f2 = SSdbcore.NewQuery(
			"SELECT COUNT(*) FROM [format_table_name("syndimatic_follows")] WHERE follower_profile_id=:pid",
			list("pid" = profile_id)
		)
		if(Q_f2.Execute() && Q_f2.NextRow())
			stats["following_count"] = text2num("[Q_f2.item[1]]") || 0
		qdel(Q_f2)
		return stats

	var/list/state = _load_json_state()
	for(var/list/post in state["posts"])
		if(!islist(post) || post["is_deleted"] || post["profile_id"] != profile_id)
			continue
		var/exp_r = text2num("[post["expires_round"]]")
		if(isnum(exp_r) && exp_r > 0 && exp_r <= curr_round)
			continue
		stats["posts_count"]++
	for(var/list/fol in state["follows"])
		if(!islist(fol))
			continue
		if(fol["target_profile_id"] == profile_id)
			stats["followers_count"]++
		if(fol["follower_profile_id"] == profile_id)
			stats["following_count"]++
	return stats

/// Przełącza polubienie wpisu (+1 / -1) przez danego gracza. Polubienie jest trwałe (jedno na gracza i wpis).
/datum/syndimatic_service/proc/toggle_like(viewer_ckey, post_id)
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	var/norm_ckey = ckey(viewer_ckey)
	if(!length(norm_ckey) || !istext(post_id) || !length(post_id))
		return list("ok" = FALSE, "error" = "Nieprawidłowe parametry polubienia.")

	if(use_sql())
		var/datum/DBQuery/Q_post = SSdbcore.NewQuery(
			"SELECT post_id FROM [format_table_name("syndimatic_posts")] WHERE post_id=:pid AND is_deleted=0 LIMIT 1",
			list("pid" = post_id)
		)
		var/post_exists = Q_post.Execute() && Q_post.NextRow()
		qdel(Q_post)
		if(!post_exists)
			return list("ok" = FALSE, "error" = "Nie znaleziono wskazanego wpisu.")
		var/already_liked = length(_liked_post_ids(norm_ckey, list(post_id))) > 0
		var/datum/DBQuery/Q_like = already_liked ? SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("syndimatic_likes")] WHERE post_id=:pid AND ckey=:ck",
			list("pid" = post_id, "ck" = norm_ckey)
		) : SSdbcore.NewQuery(
			"INSERT IGNORE INTO [format_table_name("syndimatic_likes")] (post_id, ckey) VALUES (:pid, :ck)",
			list("pid" = post_id, "ck" = norm_ckey)
		)
		var/ok = Q_like.Execute()
		qdel(Q_like)
		if(!ok)
			return list("ok" = FALSE, "error" = "Nie udało się zaktualizować polubienia.")
		var/datum/DBQuery/Q_count = SSdbcore.NewQuery(
			"UPDATE [format_table_name("syndimatic_posts")] SET likes_count = (SELECT COUNT(*) FROM [format_table_name("syndimatic_likes")] WHERE post_id=:pid) WHERE post_id=:pid",
			list("pid" = post_id)
		)
		Q_count.Execute()
		qdel(Q_count)
		return list("ok" = TRUE, "liked" = !already_liked)

	var/list/state = _load_json_state()
	var/list/target_post
	for(var/list/post in state["posts"])
		if(islist(post) && post["post_id"] == post_id && !post["is_deleted"])
			target_post = post
			break
	if(!target_post)
		return list("ok" = FALSE, "error" = "Nie znaleziono wskazanego wpisu.")
	var/list/likes = state["likes"]
	var/list/likers = islist(likes[post_id]) ? likes[post_id] : list()
	var/already_liked = !!likers[norm_ckey]
	if(already_liked)
		likers -= norm_ckey
	else
		likers[norm_ckey] = 1
	if(length(likers))
		likes[post_id] = likers
	else
		likes -= post_id
	target_post["likes_count"] = length(likers)
	if(!_save_json_state(state))
		return list("ok" = FALSE, "error" = "Nie udało się zapisać polubienia.")
	return list("ok" = TRUE, "liked" = !already_liked)

/// Dodaje komentarz do aktywnego wpisu (wymaga posiadania własnego profilu).
/datum/syndimatic_service/proc/add_comment(user_ckey, profile_id, post_id, raw_body)
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return list("ok" = FALSE, "error" = "Tryb non-canon jest aktywny — komentarze są zablokowane.")
	var/list/write_blocked = non_canon_error()
	if(write_blocked)
		return write_blocked
	var/norm_ckey = ckey(user_ckey)
	var/list/author_prof = get_profile_by_id(profile_id)
	if(!islist(author_prof) || author_prof["ckey"] != norm_ckey)
		return list("ok" = FALSE, "error" = "Aby komentować, najpierw utwórz profil na zakładce Profil.")
	if(!istext(post_id) || !length(post_id))
		return list("ok" = FALSE, "error" = "Brak identyfikatora wpisu.")

	var/clean_body = sanitize_plain(raw_body, SYNDIMATIC_MAX_COMMENT_LEN)
	if(!length(clean_body))
		return list("ok" = FALSE, "error" = "Komentarz nie może być pusty.")

	if(use_sql())
		var/datum/DBQuery/Q_check = SSdbcore.NewQuery(
			"SELECT post_id FROM [format_table_name("syndimatic_posts")] WHERE post_id=:pid AND is_deleted=0 LIMIT 1",
			list("pid" = post_id)
		)
		var/exists = Q_check.Execute() && Q_check.NextRow()
		qdel(Q_check)
		if(!exists)
			return list("ok" = FALSE, "error" = "Ten wpis nie istnieje lub został usunięty.")

		var/datum/DBQuery/Q_ins = SSdbcore.NewQuery(
			"INSERT INTO [format_table_name("syndimatic_comments")] (post_id, profile_id, body, score, is_deleted) VALUES (:pid, :profid, :body, 0, 0)",
			list("pid" = post_id, "profid" = profile_id, "body" = clean_body)
		)
		var/ok = Q_ins.Execute()
		var/cid = text2num("[Q_ins.last_insert_id]")
		qdel(Q_ins)
		if(!ok)
			return list("ok" = FALSE, "error" = "Nie udało się zapisać komentarza w bazie.")
		return list("ok" = TRUE, "comment_id" = cid)

	var/list/state = _load_json_state()
	var/post_ok = FALSE
	for(var/list/post in state["posts"])
		if(islist(post) && post["post_id"] == post_id && !post["is_deleted"])
			post_ok = TRUE
			break
	if(!post_ok)
		return list("ok" = FALSE, "error" = "Ten wpis nie istnieje lub został usunięty.")

	var/next_id = state["next_comment_id"] || 1
	state["next_comment_id"] = next_id + 1
	var/list/comments = state["comments"]
	comments += list(list(
		"comment_id" = next_id,
		"post_id" = post_id,
		"profile_id" = profile_id,
		"body" = clean_body,
		"score" = 0,
		"is_deleted" = FALSE,
		"created_at" = time2text(world.realtime, "YYYY-MM-DD hh:mm"),
	))
	if(!_save_json_state(state))
		return list("ok" = FALSE, "error" = "Nie udało się zapisać komentarza.")
	return list("ok" = TRUE, "comment_id" = next_id)

/// Głosuje na komentarz (+1 / -1) zmieniając jego pozycję rankingową pod postem. Głos jest trwały.
/datum/syndimatic_service/proc/vote_comment(viewer_ckey, comment_id, delta)
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	var/norm_ckey = ckey(viewer_ckey)
	var/cid = isnum(comment_id) ? round(comment_id) : text2num("[comment_id]")
	if(!length(norm_ckey) || !isnum(cid) || cid <= 0)
		return list("ok" = FALSE, "error" = "Nieprawidłowy komentarz.")
	var/target_vote = (delta >= 0) ? 1 : -1

	if(use_sql())
		var/datum/DBQuery/Q_check = SSdbcore.NewQuery(
			"SELECT comment_id FROM [format_table_name("syndimatic_comments")] WHERE comment_id=:cid AND is_deleted=0 LIMIT 1",
			list("cid" = cid)
		)
		var/comment_exists = Q_check.Execute() && Q_check.NextRow()
		qdel(Q_check)
		if(!comment_exists)
			return list("ok" = FALSE, "error" = "Nie znaleziono komentarza.")
		var/prev_vote = _comment_votes(norm_ckey, list(cid))["[cid]"] || 0
		var/new_vote = (prev_vote == target_vote) ? 0 : target_vote
		var/datum/DBQuery/Q_vote = new_vote ? SSdbcore.NewQuery(
			"INSERT INTO [format_table_name("syndimatic_comment_votes")] (comment_id, ckey, vote) VALUES (:cid, :ck, :vote) ON DUPLICATE KEY UPDATE vote=:vote",
			list("cid" = cid, "ck" = norm_ckey, "vote" = new_vote)
		) : SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("syndimatic_comment_votes")] WHERE comment_id=:cid AND ckey=:ck",
			list("cid" = cid, "ck" = norm_ckey)
		)
		var/ok = Q_vote.Execute()
		qdel(Q_vote)
		if(!ok)
			return list("ok" = FALSE, "error" = "Nie udało się zapisać głosu.")
		var/datum/DBQuery/Q_score = SSdbcore.NewQuery(
			"UPDATE [format_table_name("syndimatic_comments")] SET score = (SELECT COALESCE(SUM(vote), 0) FROM [format_table_name("syndimatic_comment_votes")] WHERE comment_id=:cid) WHERE comment_id=:cid",
			list("cid" = cid)
		)
		Q_score.Execute()
		qdel(Q_score)
		return list("ok" = TRUE, "my_vote" = new_vote)

	var/list/state = _load_json_state()
	var/list/target_comment
	for(var/list/comment in state["comments"])
		if(islist(comment) && comment["comment_id"] == cid && !comment["is_deleted"])
			target_comment = comment
			break
	if(!target_comment)
		return list("ok" = FALSE, "error" = "Nie znaleziono komentarza.")
	var/list/votes = state["comment_votes"]
	var/list/voters = islist(votes["[cid]"]) ? votes["[cid]"] : list()
	var/prev_vote = voters[norm_ckey] || 0
	var/new_vote = (prev_vote == target_vote) ? 0 : target_vote
	if(new_vote)
		voters[norm_ckey] = new_vote
	else
		voters -= norm_ckey
	if(length(voters))
		votes["[cid]"] = voters
	else
		votes -= "[cid]"
	var/score = 0
	for(var/voter in voters)
		score += voters[voter]
	target_comment["score"] = score
	if(!_save_json_state(state))
		return list("ok" = FALSE, "error" = "Nie udało się zapisać głosu.")
	return list("ok" = TRUE, "my_vote" = new_vote)

/// Przełącza obserwowanie wybranego profilu przez profil użytkownika.
/datum/syndimatic_service/proc/toggle_follow(follower_profile_id, target_profile_id)
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	if(!istext(follower_profile_id) || !length(follower_profile_id))
		return list("ok" = FALSE, "error" = "Najpierw utwórz własny profil na zakładce Profil.")
	if(!istext(target_profile_id) || !length(target_profile_id))
		return list("ok" = FALSE, "error" = "Ten wpis jest anonimowy i nie ma przypisanego profilu.")
	if(follower_profile_id == target_profile_id)
		return list("ok" = FALSE, "error" = "Nie można obserwować własnego profilu.")

	if(use_sql())
		var/datum/DBQuery/Q_check = SSdbcore.NewQuery(
			"SELECT follower_profile_id FROM [format_table_name("syndimatic_follows")] WHERE follower_profile_id=:fid AND target_profile_id=:tid LIMIT 1",
			list("fid" = follower_profile_id, "tid" = target_profile_id)
		)
		var/exists = Q_check.Execute() && Q_check.NextRow()
		qdel(Q_check)
		if(exists)
			var/datum/DBQuery/Q_del = SSdbcore.NewQuery(
				"DELETE FROM [format_table_name("syndimatic_follows")] WHERE follower_profile_id=:fid AND target_profile_id=:tid",
				list("fid" = follower_profile_id, "tid" = target_profile_id)
			)
			var/del_ok = Q_del.Execute()
			qdel(Q_del)
			if(!del_ok)
				return list("ok" = FALSE, "error" = "Nie udało się przestać obserwować profilu.")
			return list("ok" = TRUE, "following" = FALSE)
		var/datum/DBQuery/Q_ins = SSdbcore.NewQuery(
			"INSERT INTO [format_table_name("syndimatic_follows")] (follower_profile_id, target_profile_id, notify_mode) VALUES (:fid, :tid, 1)",
			list("fid" = follower_profile_id, "tid" = target_profile_id)
		)
		var/ok = Q_ins.Execute()
		qdel(Q_ins)
		return list("ok" = ok, "following" = ok)

	var/list/state = _load_json_state()
	var/list/follows = state["follows"]
	for(var/i = 1, i <= length(follows), i++)
		var/list/entry = follows[i]
		if(islist(entry) && entry["follower_profile_id"] == follower_profile_id && entry["target_profile_id"] == target_profile_id)
			follows.Cut(i, i + 1)
			if(!_save_json_state(state))
				return list("ok" = FALSE, "error" = "Nie udało się przestać obserwować profilu.")
			return list("ok" = TRUE, "following" = FALSE)
	follows += list(list(
		"follower_profile_id" = follower_profile_id,
		"target_profile_id" = target_profile_id,
		"notify_mode" = 1,
	))
	var/saved = _save_json_state(state)
	return list("ok" = saved, "following" = saved)

/// Blokuje lub odblokowuje wskazany profil dla konta gracza (z automatycznym usunięciem follow).
/datum/syndimatic_service/proc/toggle_block(blocker_ckey, target_profile_id, raw_reason = "")
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	var/norm_ckey = ckey(blocker_ckey)
	if(!length(norm_ckey) || !istext(target_profile_id) || !length(target_profile_id))
		return list("ok" = FALSE, "error" = "Ten wpis nie posiada profilu do zablokowania.")
	var/list/target_prof = get_profile_by_id(target_profile_id)
	if(islist(target_prof) && target_prof["ckey"] == norm_ckey)
		return list("ok" = FALSE, "error" = "Nie możesz zablokować własnego profilu.")
	var/clean_reason = sanitize_plain(raw_reason, SYNDIMATIC_MAX_REASON_LEN)

	if(use_sql())
		var/datum/DBQuery/Q_check = SSdbcore.NewQuery(
			"SELECT target_profile_id FROM [format_table_name("syndimatic_blocks")] WHERE blocker_ckey=:bckey AND target_profile_id=:tid LIMIT 1",
			list("bckey" = norm_ckey, "tid" = target_profile_id)
		)
		var/exists = Q_check.Execute() && Q_check.NextRow()
		qdel(Q_check)
		if(exists)
			var/datum/DBQuery/Q_del = SSdbcore.NewQuery(
				"DELETE FROM [format_table_name("syndimatic_blocks")] WHERE blocker_ckey=:bckey AND target_profile_id=:tid",
				list("bckey" = norm_ckey, "tid" = target_profile_id)
			)
			var/del_ok = Q_del.Execute()
			qdel(Q_del)
			if(!del_ok)
				return list("ok" = FALSE, "error" = "Nie udało się odblokować profilu.")
			return list("ok" = TRUE, "blocked" = FALSE)

		var/datum/DBQuery/Q_ins = SSdbcore.NewQuery(
			"INSERT INTO [format_table_name("syndimatic_blocks")] (blocker_ckey, target_profile_id, reason) VALUES (:bckey, :tid, :reason)",
			list("bckey" = norm_ckey, "tid" = target_profile_id, "reason" = length(clean_reason) ? clean_reason : null)
		)
		var/ok = Q_ins.Execute()
		qdel(Q_ins)
		if(ok)
			var/datum/DBQuery/Q_unfol = SSdbcore.NewQuery(
				{"
					DELETE f FROM [format_table_name("syndimatic_follows")] f
					INNER JOIN [format_table_name("syndimatic_profiles")] p ON p.profile_id = f.follower_profile_id
					WHERE p.ckey=:bckey AND f.target_profile_id=:tid
				"},
				list("bckey" = norm_ckey, "tid" = target_profile_id)
			)
			var/unfol_ok = Q_unfol.Execute()
			qdel(Q_unfol)
			if(!unfol_ok)
				// Blokada bez usuniętej obserwacji: wycofujemy ją, żeby ponowienie znowu blokowało, a nie odblokowywało
				var/datum/DBQuery/Q_undo = SSdbcore.NewQuery(
					"DELETE FROM [format_table_name("syndimatic_blocks")] WHERE blocker_ckey=:bckey AND target_profile_id=:tid",
					list("bckey" = norm_ckey, "tid" = target_profile_id)
				)
				Q_undo.Execute()
				qdel(Q_undo)
				return list("ok" = FALSE, "error" = "Nie udało się zablokować profilu.")
		return list("ok" = ok, "blocked" = ok)

	var/list/state = _load_json_state()
	var/list/blocks = state["blocks"]
	for(var/i = 1, i <= length(blocks), i++)
		var/list/entry = blocks[i]
		if(islist(entry) && ckey(entry["blocker_ckey"]) == norm_ckey && entry["target_profile_id"] == target_profile_id)
			blocks.Cut(i, i + 1)
			if(!_save_json_state(state))
				return list("ok" = FALSE, "error" = "Nie udało się odblokować profilu.")
			return list("ok" = TRUE, "blocked" = FALSE)

	blocks += list(list(
		"blocker_ckey" = norm_ckey,
		"target_profile_id" = target_profile_id,
		"reason" = clean_reason,
	))
	var/list/own_pids = list()
	for(var/list/prof in state["profiles"])
		if(islist(prof) && ckey(prof["ckey"]) == norm_ckey)
			own_pids += prof["profile_id"]
	var/list/follows = state["follows"]
	for(var/j = length(follows), j >= 1, j--)
		var/list/fol = follows[j]
		if(islist(fol) && (fol["follower_profile_id"] in own_pids) && fol["target_profile_id"] == target_profile_id)
			follows.Cut(j, j + 1)

	var/saved = _save_json_state(state)
	return list("ok" = saved, "blocked" = saved)

/// Miękko usuwa wpis (dozwolone dla autora lub moderatora/admina).
/datum/syndimatic_service/proc/delete_post(actor_ckey, post_id, is_admin = FALSE)
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	var/norm_ckey = ckey(actor_ckey)
	if(!istext(post_id) || !length(post_id))
		return list("ok" = FALSE, "error" = "Nieprawidłowy identyfikator wpisu.")
	if(use_sql())
		var/datum/DBQuery/Q_get = SSdbcore.NewQuery(
			"SELECT ckey, is_deleted FROM [format_table_name("syndimatic_posts")] WHERE post_id=:pid LIMIT 1",
			list("pid" = post_id)
		)
		if(!Q_get.Execute() || !Q_get.NextRow())
			qdel(Q_get)
			return list("ok" = FALSE, "error" = "Nie znaleziono wpisu.")
		var/owner_ckey = ckey(Q_get.item[1])
		qdel(Q_get)
		if(!is_admin && owner_ckey != norm_ckey)
			return list("ok" = FALSE, "error" = "Brak uprawnień do usunięcia tego wpisu.")
		var/datum/DBQuery/Q_del = SSdbcore.NewQuery(
			"UPDATE [format_table_name("syndimatic_posts")] SET is_deleted=1 WHERE post_id=:pid",
			list("pid" = post_id)
		)
		var/ok = Q_del.Execute()
		qdel(Q_del)
		return list("ok" = ok)

	var/list/state = _load_json_state()
	for(var/list/post in state["posts"])
		if(!islist(post) || post["post_id"] != post_id)
			continue
		if(!is_admin && ckey(post["ckey"]) != norm_ckey)
			return list("ok" = FALSE, "error" = "Brak uprawnień do usunięcia tego wpisu.")
		post["is_deleted"] = TRUE
		if(!_save_json_state(state))
			return list("ok" = FALSE, "error" = "Nie udało się zapisać zmiany.")
		return list("ok" = TRUE)
	return list("ok" = FALSE, "error" = "Nie znaleziono wpisu.")

/// Przywraca ukryty wpis w panelu moderacji (wyłącznie admin).
/datum/syndimatic_service/proc/restore_post(actor_ckey, post_id, is_admin = FALSE)
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	if(!is_admin)
		return list("ok" = FALSE, "error" = "Przywracanie wpisów wymaga uprawnień administratora.")
	if(!istext(post_id) || !length(post_id))
		return list("ok" = FALSE, "error" = "Nieprawidłowy identyfikator wpisu.")
	var/curr_round = get_current_round()
	var/expired_error = list("ok" = FALSE, "error" = "Ten wpis już wygasł i nie wróci do kanału.")
	if(use_sql())
		var/datum/DBQuery/Q_get = SSdbcore.NewQuery(
			"SELECT expires_round FROM [format_table_name("syndimatic_posts")] WHERE post_id=:pid LIMIT 1",
			list("pid" = post_id)
		)
		if(!Q_get.Execute() || !Q_get.NextRow())
			qdel(Q_get)
			return list("ok" = FALSE, "error" = "Nie znaleziono wpisu.")
		var/sql_exp = text2num("[Q_get.item[1]]")
		qdel(Q_get)
		if(isnum(sql_exp) && sql_exp > 0 && sql_exp <= curr_round)
			return expired_error
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"UPDATE [format_table_name("syndimatic_posts")] SET is_deleted=0 WHERE post_id=:pid",
			list("pid" = post_id)
		)
		var/ok = Q.Execute()
		qdel(Q)
		return list("ok" = ok)

	var/list/state = _load_json_state()
	for(var/list/post in state["posts"])
		if(!islist(post) || post["post_id"] != post_id)
			continue
		var/exp_r = text2num("[post["expires_round"]]")
		if(isnum(exp_r) && exp_r > 0 && exp_r <= curr_round)
			return expired_error
		post["is_deleted"] = FALSE
		if(!_save_json_state(state))
			return list("ok" = FALSE, "error" = "Nie udało się zapisać zmiany.")
		return list("ok" = TRUE)
	return list("ok" = FALSE, "error" = "Nie znaleziono wpisu.")

/// Miękko usuwa komentarz (dozwolone dla autora komentarza lub moderatora/admina).
/datum/syndimatic_service/proc/delete_comment(actor_ckey, comment_id, is_admin = FALSE)
	var/list/blocked = non_canon_error()
	if(blocked)
		return blocked
	var/norm_ckey = ckey(actor_ckey)
	var/cid = isnum(comment_id) ? round(comment_id) : text2num("[comment_id]")
	if(!isnum(cid) || cid <= 0)
		return list("ok" = FALSE, "error" = "Nieprawidłowy komentarz.")
	if(use_sql())
		var/datum/DBQuery/Q_get = SSdbcore.NewQuery(
			"SELECT profile_id FROM [format_table_name("syndimatic_comments")] WHERE comment_id=:cid LIMIT 1",
			list("cid" = cid)
		)
		if(!Q_get.Execute() || !Q_get.NextRow())
			qdel(Q_get)
			return list("ok" = FALSE, "error" = "Nie znaleziono komentarza.")
		var/prof_id = Q_get.item[1]
		qdel(Q_get)
		var/list/author_prof = get_profile_by_id(prof_id)
		if(!is_admin && (!islist(author_prof) || author_prof["ckey"] != norm_ckey))
			return list("ok" = FALSE, "error" = "Brak uprawnień do usunięcia komentarza.")
		var/datum/DBQuery/Q_del = SSdbcore.NewQuery(
			"UPDATE [format_table_name("syndimatic_comments")] SET is_deleted=1 WHERE comment_id=:cid",
			list("cid" = cid)
		)
		var/ok = Q_del.Execute()
		qdel(Q_del)
		return list("ok" = ok)

	var/list/state = _load_json_state()
	for(var/list/comment in state["comments"])
		if(!islist(comment) || comment["comment_id"] != cid)
			continue
		var/list/author_prof = get_profile_by_id(comment["profile_id"])
		if(!is_admin && (!islist(author_prof) || author_prof["ckey"] != norm_ckey))
			return list("ok" = FALSE, "error" = "Brak uprawnień do usunięcia komentarza.")
		comment["is_deleted"] = TRUE
		if(!_save_json_state(state))
			return list("ok" = FALSE, "error" = "Nie udało się zapisać zmiany.")
		return list("ok" = TRUE)
	return list("ok" = FALSE, "error" = "Nie znaleziono komentarza.")

/// Wczytuje komentarze dla podanych post_id, filtruje zablokowanych i sortuje po rankingu score.
/datum/syndimatic_service/proc/_load_comments_by_post(list/post_ids, viewer_ckey, viewer_profile_id, list/blocked_map, list/profile_map, include_deleted = FALSE)
	var/list/grouped = list()
	if(!length(post_ids))
		return grouped
	var/norm_ckey = ckey(viewer_ckey)
	var/datum/syndimatic_media_cache/media_cache = aquila_syndimatic_media()
	var/list/raw_comments = list()

	if(use_sql())
		// Tylko komentarze wpisów z bieżącej strony, bez globalnego limitu, który ucinał nowe komentarze
		var/list/params = list()
		var/in_list = _sql_in_list(post_ids, "p", params)
		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT comment_id, post_id, profile_id, body, score, is_deleted, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') FROM [format_table_name("syndimatic_comments")] WHERE is_deleted=0 AND post_id IN ([in_list]) ORDER BY score DESC, comment_id ASC",
			params
		)
		if(Q.Execute())
			while(Q.NextRow())
				var/pid_post = "[Q.item[2]]"
				raw_comments += list(list(
					"comment_id" = text2num("[Q.item[1]]"),
					"post_id" = pid_post,
					"profile_id" = "[Q.item[3]]",
					"body" = Q.item[4],
					"score" = text2num("[Q.item[5]]") || 0,
					"is_deleted" = !!text2num("[Q.item[6]]"),
					"created_at" = Q.item[7] || "",
				))
		qdel(Q)
	else
		var/list/state = _load_json_state()
		for(var/list/c in state["comments"])
			if(!islist(c) || c["is_deleted"] || !(c["post_id"] in post_ids))
				continue
			raw_comments += list(c)

	var/list/comment_ids = list()
	for(var/list/c in raw_comments)
		comment_ids += text2num("[c["comment_id"]]") || 0
	var/list/my_votes = _comment_votes(norm_ckey, comment_ids)

	for(var/list/c in raw_comments)
		var/author_pid = "[c["profile_id"]]"
		if(!include_deleted && islist(blocked_map) && (author_pid in blocked_map))
			continue
		var/list/author_prof = _resolve_profile_cached(author_pid, profile_map)
		var/cid = text2num("[c["comment_id"]]") || 0
		var/list/hydrated = list(
			"comment_id" = cid,
			"post_id" = c["post_id"],
			"profile_id" = author_pid,
			"author_handle" = islist(author_prof) ? author_prof["handle"] : "anonim",
			"author_display_name" = islist(author_prof) ? author_prof["display_name"] : "Anonim",
			"author_avatar_base64" = (islist(author_prof) && author_prof["avatar_media_id"]) ? media_cache.get_thumbnail_base64(author_prof["avatar_media_id"]) : null,
			"body" = c["body"],
			"score" = isnum(c["score"]) ? c["score"] : 0,
			"my_vote" = my_votes["[cid]"] || 0,
			"can_delete" = (islist(author_prof) && author_prof["ckey"] == norm_ckey) || (viewer_profile_id == author_pid),
			"created_at" = c["created_at"] || "",
		)
		var/pid_key = c["post_id"]
		if(!islist(grouped[pid_key]))
			grouped[pid_key] = list()
		grouped[pid_key] += list(hydrated)

	for(var/pid_key in grouped)
		var/list/clist = grouped[pid_key]
		if(length(clist) > 1)
			sortTim(clist, GLOBAL_PROC_REF(cmp_aquila_syndimatic_comment))
	return grouped

/// Pobiera stronicowany feed Syndimatic z filtrami obserwowanych, profilu, kampanii, blokad i wygasania.
/datum/syndimatic_service/proc/get_feed(viewer_ckey, viewer_profile_id = null, tab = "all", target_profile_id = null, campaign_filter = null, page = 1, page_size = SYNDIMATIC_FEED_PAGE_SIZE, include_deleted = FALSE)
	var/norm_ckey = ckey(viewer_ckey)
	var/curr_round = get_current_round()
	var/list/blocked_map = include_deleted ? list() : get_blocked_map(norm_ckey)
	var/list/following_ids = istext(viewer_profile_id) && length(viewer_profile_id) ? get_following_ids(viewer_profile_id) : list()
	var/clean_camp = sanitize_plain(campaign_filter, 64)
	var/safe_size = clamp(round(page_size), 1, 25)
	var/total = 0
	var/pages = 1
	var/safe_page = 1
	var/list/page_raw = list()

	if(use_sql())
		// Filtry zakładek, blokad i kampanii są w zapytaniu: wcześniej szły po LIMIT 250 i gubiły starsze wpisy
		var/list/conditions = list()
		var/list/params = list()
		if(!include_deleted)
			conditions += "is_deleted=0 AND (expires_round IS NULL OR expires_round > :crid)"
			params["crid"] = curr_round
			if(length(norm_ckey))
				conditions += "profile_id NOT IN (SELECT target_profile_id FROM [format_table_name("syndimatic_blocks")] WHERE blocker_ckey=:bckey)"
				params["bckey"] = norm_ckey
		if(tab == "following")
			conditions += "profile_id IN (SELECT target_profile_id FROM [format_table_name("syndimatic_follows")] WHERE follower_profile_id=:fid)"
			params["fid"] = istext(viewer_profile_id) ? viewer_profile_id : ""
		else if(tab == "profile")
			conditions += "profile_id=:tpid"
			params["tpid"] = istext(target_profile_id) ? target_profile_id : ""
		if(length(clean_camp))
			conditions += "LOCATE(:camp, campaign_tag) > 0"
			params["camp"] = clean_camp
		var/where_sql = length(conditions) ? "WHERE [jointext(conditions, " AND ")]" : ""

		var/datum/DBQuery/Q_count = SSdbcore.NewQuery("SELECT COUNT(*) FROM [format_table_name("syndimatic_posts")] [where_sql]", params)
		if(Q_count.Execute() && Q_count.NextRow())
			total = text2num("[Q_count.item[1]]") || 0
		qdel(Q_count)
		pages = max(1, ceil(total / safe_size))
		safe_page = clamp(round(page), 1, pages)
		var/offset = (safe_page - 1) * safe_size

		var/datum/DBQuery/Q = SSdbcore.NewQuery(
			"SELECT post_id, profile_id, ckey, campaign_tag, media_id, caption, round_id, likes_count, is_deleted, expires_round, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') FROM [format_table_name("syndimatic_posts")] [where_sql] ORDER BY created_at DESC, post_id DESC LIMIT [safe_size] OFFSET [offset]",
			params
		)
		if(Q.Execute())
			while(Q.NextRow())
				page_raw += list(list(
					"post_id" = "[Q.item[1]]",
					"profile_id" = "[Q.item[2]]",
					"ckey" = ckey(Q.item[3]),
					"campaign_tag" = Q.item[4] || "",
					"media_id" = "[Q.item[5]]",
					"caption" = Q.item[6] || "",
					"round_id" = text2num("[Q.item[7]]") || 0,
					"likes_count" = text2num("[Q.item[8]]") || 0,
					"is_deleted" = !!text2num("[Q.item[9]]"),
					"expires_round" = isnull(Q.item[10]) ? null : text2num("[Q.item[10]]"),
					"created_at" = Q.item[11] || "",
				))
		qdel(Q)
	else
		var/list/state = _load_json_state()
		var/list/json_posts = state["posts"]
		var/list/filtered = list()
		for(var/i = length(json_posts), i >= 1, i--)
			var/list/p = json_posts[i]
			if(!islist(p))
				continue
			if(!include_deleted)
				if(p["is_deleted"])
					continue
				var/exp_r = text2num("[p["expires_round"]]")
				if(isnum(exp_r) && exp_r > 0 && exp_r <= curr_round)
					continue
				if(p["profile_id"] && (p["profile_id"] in blocked_map))
					continue
			if(tab == "following")
				if(!p["profile_id"] || !(p["profile_id"] in following_ids))
					continue
			else if(tab == "profile")
				if(!target_profile_id || p["profile_id"] != target_profile_id)
					continue
			if(length(clean_camp))
				if(!istext(p["campaign_tag"]) || !findtext(p["campaign_tag"], clean_camp))
					continue
			filtered += list(p)

		total = length(filtered)
		pages = max(1, ceil(total / safe_size))
		safe_page = clamp(round(page), 1, pages)
		var/start_idx = ((safe_page - 1) * safe_size) + 1
		var/end_idx = min(total, start_idx + safe_size - 1)
		if(total > 0 && start_idx <= end_idx)
			for(var/idx = start_idx, idx <= end_idx, idx++)
				page_raw += list(filtered[idx])

	var/list/page_post_ids = list()
	for(var/list/item_post in page_raw)
		page_post_ids += item_post["post_id"]
	var/list/liked_ids = _liked_post_ids(norm_ckey, page_post_ids)

	var/list/profile_map = list()
	var/list/comments_by_post = _load_comments_by_post(page_post_ids, norm_ckey, viewer_profile_id, blocked_map, profile_map, include_deleted)
	var/datum/syndimatic_media_cache/media_cache = aquila_syndimatic_media()

	var/list/out_posts = list()
	for(var/list/p in page_raw)
		var/prof_id = "[p["profile_id"]]"
		var/list/author_prof = _resolve_profile_cached(prof_id, profile_map)
		var/is_legacy = !length(prof_id)
		var/post_ckey = ckey(p["ckey"])
		var/exp_r = isnull(p["expires_round"]) ? null : text2num("[p["expires_round"]]")
		out_posts += list(list(
			"post_id" = p["post_id"],
			"profile_id" = prof_id,
			"author_ckey" = include_deleted ? post_ckey : null,
			"author_handle" = islist(author_prof) ? author_prof["handle"] : null,
			"author_display_name" = islist(author_prof) ? author_prof["display_name"] : "Konto Gościa",
			"author_avatar_base64" = (islist(author_prof) && author_prof["avatar_media_id"]) ? media_cache.get_thumbnail_base64(author_prof["avatar_media_id"]) : null,
			"campaign_tag" = p["campaign_tag"] || "",
			"media_id" = p["media_id"],
			"image_base64" = media_cache.get_thumbnail_base64(p["media_id"]),
			"caption" = p["caption"] || "",
			"round_id" = p["round_id"] || 0,
			"likes_count" = p["likes_count"] || 0,
			"liked_by_me" = !!liked_ids[p["post_id"]],
			"is_following_author" = (prof_id && (prof_id in following_ids)) ? TRUE : FALSE,
			"is_own_post" = (post_ckey == norm_ckey) || (viewer_profile_id && prof_id == viewer_profile_id),
			"is_legacy" = is_legacy,
			"is_deleted" = !!p["is_deleted"],
			"expires_round" = exp_r,
			"created_at" = p["created_at"] || "",
			"comments" = islist(comments_by_post[p["post_id"]]) ? comments_by_post[p["post_id"]] : list(),
		))

	return list(
		"posts" = out_posts,
		"total" = total,
		"page" = safe_page,
		"pages" = pages,
	)

/datum/controller/subsystem/persistence/Initialize()
	. = ..()
	var/datum/syndimatic_service/svc = aquila_syndimatic_service()
	svc.purge_expired_posts()

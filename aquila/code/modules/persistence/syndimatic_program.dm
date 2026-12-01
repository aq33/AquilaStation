/*
 * #45: Program Syndimatic dla PDA oraz komputerów modułowych + automatyczna preinstalacja.
 */

/datum/computer_file/program/syndimatic
	filename = "syndimatic"
	filedesc = "Syndimatic"
	category = PROGRAM_CATEGORY_CREW
	program_icon_state = "generic"
	extended_desc = "Trwała sieć fotograficzna załóg sektora: profile postaci, zdjęcia z kamer, obserwacje, blokady i komentarze między zmianami."
	size = 0
	requires_ntnet = TRUE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	tgui_id = "NtosSyndimatic"
	program_icon = "camera"

	/// Aktualnie wybrana zakładka interfejsu ("all", "following", "publish", "profile", "blocks", "moderation").
	var/current_tab = "all"
	/// Identyfikator przeglądanego profilu na zakładce "profile".
	var/viewing_profile_id = null
	/// Aktywny filtr tagu kampanii/mapy.
	var/campaign_filter = ""
	/// Aktualna strona paginacji feedu.
	var/current_page = 1
	/// Tymczasowo załadowane zdjęcie do publikacji albo ustawienia jako awatar.
	var/datum/picture/staged_picture = null
	/// Ostatni komunikat zwrotny wyświetlany w interfejsie programu.
	var/status_message = null
	/// Czy ostatni komunikat ma charakter błędu.
	var/status_is_error = FALSE
	/// Gotowe dane feedu, profili i katalogu. Zapytania do bazy idą w osobnym wywołaniu, nie w każdym ui_data
	var/list/cached_view
	/// ckey gracza, dla którego policzono cached_view
	var/cached_view_ckey
	/// Kiedy ostatnio policzono cached_view (world.time)
	var/cached_view_time = 0
	/// Numer zmiany stanu: każda akcja go zwiększa, a przebudowa sprawdza, czy po niej nic się nie zmieniło
	var/view_generation = 1
	/// Numer zmiany, dla którego policzono cached_view
	var/cached_view_generation = 0
	/// Czy przebudowa danych właśnie trwa
	var/view_rebuilding = FALSE
	/// Zdjęcie, dla którego policzono staged_b64
	var/datum/picture/staged_b64_source
	/// Miniatura przygotowanego zdjęcia (base64), liczona tylko po zmianie zdjęcia
	var/staged_b64
	/// Zdjęcie z pamięci PDA, które gracz wyczyścił: nie wraca samo do podglądu
	var/datum/picture/dismissed_picture
	/// Licznik udanych wysłań (wpis, komentarz): okno czyści szkic dopiero, gdy wzrośnie
	var/sent_serial = 0

/datum/computer_file/program/syndimatic/Destroy()
	staged_picture = null
	staged_b64_source = null
	dismissed_picture = null
	cached_view = null
	return ..()

#define SYNDIMATIC_VIEW_REFRESH (30 SECONDS)

/// Oznacza dane okna do przeliczenia (po akcji gracza).
/datum/computer_file/program/syndimatic/proc/invalidate_view()
	view_generation++

/// Liczy feed, profile, katalog i blokady (zapytania do bazy) i odświeża okno, gdy skończy.
/datum/computer_file/program/syndimatic/proc/rebuild_view(mob/user, is_admin)
	var/generation = view_generation
	var/datum/syndimatic_service/svc = aquila_syndimatic_service()
	var/user_ckey = user?.ckey ? ckey(user.ckey) : ""
	var/user_slot = get_user_slot(user)

	var/list/raw_my_profile = length(user_ckey) ? svc.get_profile_by_ckey(user_ckey, user_slot) : null
	var/my_pid = islist(raw_my_profile) ? raw_my_profile["profile_id"] : null
	var/list/my_following_ids = my_pid ? svc.get_following_ids(my_pid) : list()

	var/target_pid = viewing_profile_id || my_pid
	var/list/raw_viewed_prof = target_pid ? svc.get_profile_by_id(target_pid) : null

	var/feed_mode = "all"
	var/include_del = FALSE
	if(current_tab == "following")
		feed_mode = "following"
	else if(current_tab == "profile")
		feed_mode = "profile"
	else if(current_tab == "moderation" && is_admin)
		feed_mode = "moderation"
		include_del = TRUE

	var/list/feed_payload = svc.get_feed(
		viewer_ckey = user_ckey,
		viewer_profile_id = my_pid,
		tab = feed_mode,
		target_profile_id = (feed_mode == "profile") ? target_pid : null,
		campaign_filter = campaign_filter,
		page = current_page,
		page_size = SYNDIMATIC_FEED_PAGE_SIZE,
		include_deleted = include_del,
	)

	var/list/directory = list()
	for(var/list/prof_entry in svc.list_profiles(20))
		directory += list(list(
			"profile_id" = prof_entry["profile_id"],
			"handle" = prof_entry["handle"],
			"display_name" = prof_entry["display_name"],
			"is_following" = (prof_entry["profile_id"] in my_following_ids),
			"is_own" = (prof_entry["profile_id"] == my_pid),
		))

	var/list/view = list(
		"page" = feed_payload["page"],
		"pages" = feed_payload["pages"],
		"total_posts" = feed_payload["total"],
		"posts" = feed_payload["posts"],
		"current_campaign" = svc.get_campaign_tag(),
		"my_profile" = decorate_profile(raw_my_profile, my_following_ids, user_ckey, my_pid),
		"viewing_profile" = decorate_profile(raw_viewed_prof, my_following_ids, user_ckey, my_pid),
		"blocked_profiles" = length(user_ckey) ? svc.get_blocked_profiles(user_ckey) : list(),
		"directory_profiles" = directory,
	)
	view_rebuilding = FALSE
	if(QDELETED(src))
		return
	cached_view = view
	cached_view_ckey = user_ckey
	cached_view_time = world.time
	cached_view_generation = generation
	if(computer)
		SStgui.update_uis(computer)

/datum/computer_file/program/syndimatic/proc/view_outdated(user_ckey)
	return !cached_view || cached_view_ckey != user_ckey || cached_view_generation != view_generation || (world.time - cached_view_time) > SYNDIMATIC_VIEW_REFRESH

/// Wyznacza numer slotu postaci użytkownika (albo 0 dla ról bez zapisu slotu).
/datum/computer_file/program/syndimatic/proc/get_user_slot(mob/user)
	var/mob/living/carbon/human/H = user
	if(istype(H) && isnum(H.aquila_persistence_slot) && H.aquila_persistence_slot > 0)
		return H.aquila_persistence_slot
	var/slot_num = user?.client?.prefs?.active_character?.slot_number
	return (isnum(slot_num) && slot_num > 0) ? slot_num : 0

/// Ustawia komunikat statusu w UI programu.
/datum/computer_file/program/syndimatic/proc/set_status(msg, is_error = FALSE)
	status_message = msg
	status_is_error = !!is_error

/// Próbuje wczytać zdjęcie z dłoni użytkownika albo ze skanera obrazu w PDA/komputerze.
/datum/computer_file/program/syndimatic/proc/load_photo_from_user(mob/user)
	var/datum/picture/chosen = null
	if(user)
		var/obj/item/active_hand = user.get_active_held_item()
		var/obj/item/inactive_hand = user.get_inactive_held_item()
		if(istype(active_hand, /obj/item/photo))
			var/obj/item/photo/P_a = active_hand
			chosen = P_a.picture
		else if(istype(inactive_hand, /obj/item/photo))
			var/obj/item/photo/P_i = inactive_hand
			chosen = P_i.picture
	if(!chosen && istype(computer?.saved_image))
		chosen = computer.saved_image
	if(!istype(chosen) || !chosen.picture_image)
		return "Brak zdjęcia: weź fotografię do dłoni albo zeskanuj ją na komputer."
	if(chosen.has_blueprints)
		return "Zdjęcia zawierające tajne plany lub schematy nie mogą trafić do Syndimatic."
	staged_picture = chosen
	return null

/// Wzbogaca słownik profilu o miniaturę awatara i statystyki (posty, obserwujący, obserwowani).
/datum/computer_file/program/syndimatic/proc/decorate_profile(list/prof, list/my_following_ids, viewer_ckey, viewer_profile_id)
	if(!islist(prof))
		return null
	var/datum/syndimatic_service/svc = aquila_syndimatic_service()
	var/datum/syndimatic_media_cache/media_cache = aquila_syndimatic_media()
	var/pid = prof["profile_id"]
	var/list/stats = svc.get_profile_stats(pid)
	return list(
		"profile_id" = pid,
		"handle" = prof["handle"],
		"display_name" = prof["display_name"],
		"bio" = prof["bio"],
		"avatar_base64" = prof["avatar_media_id"] ? media_cache.get_thumbnail_base64(prof["avatar_media_id"]) : null,
		"posts_count" = stats["posts_count"],
		"followers_count" = stats["followers_count"],
		"following_count" = stats["following_count"],
		"is_own" = (prof["ckey"] == ckey(viewer_ckey)) || (pid == viewer_profile_id),
		"is_following" = islist(my_following_ids) && (pid in my_following_ids),
		"created_at" = prof["created_at"],
	)

/datum/computer_file/program/syndimatic/ui_data(mob/user)
	var/list/data = list()
	var/datum/syndimatic_service/svc = aquila_syndimatic_service()
	var/user_ckey = user?.ckey ? ckey(user.ckey) : ""
	var/user_slot = get_user_slot(user)
	var/is_admin = user?.client ? !!check_rights_for(user.client, R_ADMIN) : FALSE

	if(!view_rebuilding && view_outdated(user_ckey))
		view_rebuilding = TRUE
		INVOKE_ASYNC(src, PROC_REF(rebuild_view), user, is_admin)

	if(!staged_picture && istype(computer?.saved_image) && !computer.saved_image.has_blueprints && computer.saved_image != dismissed_picture)
		staged_picture = computer.saved_image

	if(staged_b64_source != staged_picture)
		staged_b64_source = staged_picture
		staged_b64 = null
		if(istype(staged_picture) && isicon(staged_picture.picture_image))
			var/raw_b64 = icon2base64(staged_picture.picture_image)
			if(istext(raw_b64) && length(raw_b64))
				staged_b64 = raw_b64

	var/list/view = (cached_view_ckey == user_ckey) ? cached_view : null
	var/fallback_name = user?.real_name || user?.name || "Załogant"
	var/fallback_handle = svc.sanitize_handle(fallback_name) || "zalogant_[user_slot || 1]"

	data["tab"] = current_tab
	data["page"] = view ? view["page"] : current_page
	data["pages"] = view ? view["pages"] : 1
	data["total_posts"] = view ? view["total_posts"] : 0
	data["posts"] = view ? view["posts"] : list()
	data["campaign_filter"] = campaign_filter
	data["current_campaign"] = view ? view["current_campaign"] : ""
	data["status_message"] = status_message
	data["sent_serial"] = sent_serial
	data["status_is_error"] = status_is_error
	data["is_admin"] = is_admin
	data["non_canon"] = !!CONFIG_GET(flag/aquila_persistence_non_canon)
	data["my_profile"] = view ? view["my_profile"] : null
	data["viewing_profile"] = view ? view["viewing_profile"] : null
	data["default_display_name"] = svc.sanitize_plain(fallback_name, SYNDIMATIC_MAX_DISPLAY_LEN)
	data["default_handle"] = fallback_handle
	data["has_staged_photo"] = !!staged_b64
	data["staged_photo_base64"] = staged_b64
	data["posts_left_this_round"] = length(user_ckey) ? svc.get_remaining_posts(user_ckey) : 0
	data["max_posts_per_round"] = SYNDIMATIC_MAX_POSTS_PER_ROUND
	data["legacy_lifetime"] = SYNDIMATIC_LEGACY_POST_LIFETIME
	data["blocked_profiles"] = view ? view["blocked_profiles"] : list()
	data["directory_profiles"] = view ? view["directory_profiles"] : list()
	return data

/datum/computer_file/program/syndimatic/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(!user || !length(user.ckey))
		return TRUE

	var/datum/syndimatic_service/svc = aquila_syndimatic_service()
	var/datum/syndimatic_media_cache/media_cache = aquila_syndimatic_media()
	var/user_ckey = ckey(user.ckey)
	var/user_slot = get_user_slot(user)
	var/list/my_profile = svc.get_profile_by_ckey(user_ckey, user_slot)
	var/my_pid = islist(my_profile) ? my_profile["profile_id"] : null
	var/is_admin = user.client ? !!check_rights_for(user.client, R_ADMIN) : FALSE
	invalidate_view()

	switch(action)
		if("clear_status")
			set_status(null, FALSE)
			return TRUE
		if("set_tab")
			var/next_tab = params["tab"]
			if(next_tab in list("all", "following", "publish", "profile", "blocks", "moderation"))
				if(next_tab == "moderation" && !is_admin)
					return TRUE
				current_tab = next_tab
				current_page = 1
				if(next_tab == "profile" && params["profile_id"])
					viewing_profile_id = "[params["profile_id"]]"
				else if(next_tab == "profile" && !params["profile_id"])
					viewing_profile_id = my_pid
			return TRUE
		if("view_profile")
			viewing_profile_id = params["profile_id"] ? "[params["profile_id"]]" : my_pid
			current_tab = "profile"
			current_page = 1
			return TRUE
		if("set_page")
			var/req_page = text2num("[params["page"]]")
			if(isnum(req_page))
				current_page = max(1, round(req_page))
			return TRUE
		if("set_campaign_filter")
			campaign_filter = svc.sanitize_plain(params["filter"] || "", 64)
			current_page = 1
			return TRUE
		if("load_hand_photo")
			var/err = load_photo_from_user(user)
			if(err)
				set_status(err, TRUE)
			else
				set_status("Załadowano zdjęcie gotowe do publikacji.", FALSE)
			return TRUE
		if("clear_staged_photo")
			if(staged_picture == computer?.saved_image)
				dismissed_picture = staged_picture
			staged_picture = null
			set_status("Usunięto przygotowane zdjęcie.", FALSE)
			return TRUE
		if("save_profile")
			var/avatar_id = null
			if(params["use_staged_avatar"])
				if(!istype(staged_picture) || staged_picture.has_blueprints)
					set_status("Najpierw załaduj prawidłowe zdjęcie (bez tajnych planów).", TRUE)
					return TRUE
				avatar_id = media_cache.store_picture(staged_picture)
				if(!avatar_id)
					set_status("Nie udało się zapisać zdjęcia jako awatara.", TRUE)
					return TRUE
			var/list/res = svc.upsert_profile(
				user_ckey,
				user_slot,
				params["handle"],
				params["display_name"],
				params["bio"] || "",
				avatar_id,
			)
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				viewing_profile_id = res["profile"]["profile_id"]
				set_status("Profil @[res["profile"]["handle"]] został zapisany.", FALSE)
			return TRUE
		if("publish_post")
			if(!istype(staged_picture))
				var/load_err = load_photo_from_user(user)
				if(load_err)
					set_status(load_err, TRUE)
					return TRUE
			// Limit przed zapisem pliku: odrzucona publikacja nie zostawia zdjęcia na dysku
			var/limit_err = svc.post_limit_error(user_ckey)
			if(limit_err)
				set_status(limit_err, TRUE)
				return TRUE
			var/media_id = media_cache.store_picture(staged_picture)
			if(!media_id)
				set_status("Nie udało się zapisać pliku zdjęcia do publikacji.", TRUE)
				return TRUE
			var/legacy_mode = !!params["legacy_anonymous"] || !my_pid
			var/list/res = svc.create_post(
				user_ckey = user_ckey,
				profile_id = my_pid,
				media_id = media_id,
				raw_caption = params["caption"] || "",
				campaign_tag = svc.get_campaign_tag(),
				legacy_anonymous = legacy_mode,
			)
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				if(staged_picture == computer?.saved_image)
					dismissed_picture = staged_picture
				staged_picture = null
				sent_serial++
				current_tab = "all"
				current_page = 1
				set_status("Opublikowano nowe zdjęcie w sieci Syndimatic!", FALSE)
			return TRUE
		if("toggle_like")
			var/list/res = svc.toggle_like(user_ckey, params["post_id"])
			if(!res["ok"])
				set_status(res["error"], TRUE)
			return TRUE
		if("add_comment")
			var/list/res = svc.add_comment(user_ckey, my_pid, params["post_id"], params["body"])
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				sent_serial++
				set_status("Dodano komentarz.", FALSE)
			return TRUE
		if("vote_comment")
			var/delta = text2num("[params["delta"]]")
			if(!isnum(delta))
				return TRUE
			var/list/res = svc.vote_comment(user_ckey, params["comment_id"], delta)
			if(!res["ok"])
				set_status(res["error"], TRUE)
			return TRUE
		if("toggle_follow")
			var/list/res = svc.toggle_follow(my_pid, params["target_profile_id"])
			if(!res["ok"])
				set_status(res["error"], TRUE)
			return TRUE
		if("toggle_block")
			var/list/res = svc.toggle_block(user_ckey, params["target_profile_id"], params["reason"] || "")
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				set_status(res["blocked"] ? "Zablokowano wskazany profil." : "Odblokowano wskazany profil.", FALSE)
			return TRUE
		if("delete_post")
			var/list/res = svc.delete_post(user_ckey, params["post_id"], is_admin)
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				set_status("Wpis został ukryty.", FALSE)
			return TRUE
		if("restore_post")
			var/list/res = svc.restore_post(user_ckey, params["post_id"], is_admin)
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				set_status("Przywrócono wpis.", FALSE)
			return TRUE
		if("delete_comment")
			var/list/res = svc.delete_comment(user_ckey, params["comment_id"], is_admin)
			if(!res["ok"])
				set_status(res["error"], TRUE)
			else
				set_status("Usunięto komentarz.", FALSE)
			return TRUE

#undef SYNDIMATIC_VIEW_REFRESH

/obj/item/computer_hardware/hard_drive/small/pda/install_default_programs()
	. = ..()
	store_file(new /datum/computer_file/program/syndimatic(src))

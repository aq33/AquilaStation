/*
 * #8: Trwałe tablice ogłoszeń (notatki i zdjęcia), plakaty ścienne oraz karteczki samoprzylepne.
 * Zawiera wspólny serializer nowoczesnego formatu /obj/item/paper (markdown TG),
 * wytwarzalną tablicę ogłoszeń oraz karteczki samoprzylepne z limitem wpisów i wygasaniem.
 */

#define AQUILA_NOTICE_EXPIRE_AT 5
#define AQUILA_POSTER_EXPIRE_AT 6
#define AQUILA_STICKY_EXPIRE_AT 4
#define AQUILA_NOTICEBOARD_MAX_NOTICES 5
#define AQUILA_MAX_PERSISTENT_NOTICEBOARDS 30
#define AQUILA_MAX_PERSISTENT_POSTERS 40
#define AQUILA_MAX_PERSISTENT_STICKY_NOTES 50
#define AQUILA_MAX_STICKY_PER_TURF 3
#define AQUILA_MAX_PAPER_TEXT_INPUTS 50
#define AQUILA_MAX_PAPER_STAMPS 25
#define AQUILA_MAX_PAPER_FIELDS 50

/obj/item/paper
	var/aquila_persistence_age = 0
	/// Kartka z mapy (np. procedury na tablicy): mapa odtwarza ją co rundę, więc jej nie zapisujemy
	var/aquila_from_map = FALSE

/obj/item/paper/Initialize(mapload)
	. = ..()
	if(mapload)
		aquila_from_map = TRUE

/obj/item/photo
	var/aquila_persistence_age = 0
	var/aquila_from_map = FALSE

/obj/item/photo/Initialize(mapload, datum/picture/P, datum_name = TRUE, datum_desc = TRUE)
	. = ..()
	if(mapload)
		aquila_from_map = TRUE

/obj/structure/noticeboard
	/// Tablica z mapy wraca co rundę sama. Zbudowaną przez gracza odtwarza moduł ogłoszeń
	var/aquila_from_map = FALSE

/obj/structure/noticeboard/Initialize(mapload)
	. = ..()
	if(mapload)
		aquila_from_map = TRUE

/obj/structure/sign/poster
	var/aquila_persistence_age = 0

/// Wspólny serializer kartki (/obj/item/paper) zachowujący tekst markdown, pola i pieczątki.
/proc/aquila_persistence_serialize_paper(obj/item/paper/P)
	if(!istype(P))
		return null

	var/list/text_entries = list()
	for(var/datum/paper_input/entry as anything in P.raw_text_inputs)
		if(length(text_entries) >= AQUILA_MAX_PAPER_TEXT_INPUTS)
			break
		if(!istype(entry))
			continue
		text_entries += list(list(
			"raw_text" = entry.raw_text,
			"font" = entry.font,
			"colour" = entry.colour,
			"bold" = !!entry.bold,
		))

	var/list/stamp_entries = list()
	for(var/datum/paper_stamp/st as anything in P.raw_stamp_data)
		if(length(stamp_entries) >= AQUILA_MAX_PAPER_STAMPS)
			break
		if(!istype(st))
			continue
		stamp_entries += list(list(
			"class" = st.class,
			"stamp_x" = st.stamp_x,
			"stamp_y" = st.stamp_y,
			"rotation" = st.rotation,
		))

	var/list/field_entries = list()
	for(var/datum/paper_field/fld as anything in P.raw_field_input_data)
		if(length(field_entries) >= AQUILA_MAX_PAPER_FIELDS)
			break
		if(!istype(fld) || !istype(fld.field_data))
			continue
		field_entries += list(list(
			"field_index" = fld.field_index,
			"raw_text" = fld.field_data.raw_text,
			"font" = fld.field_data.font,
			"colour" = fld.field_data.colour,
			"bold" = !!fld.field_data.bold,
			"is_signature" = !!fld.is_signature,
		))

	var/list/cached_stamps = list()
	if(LAZYLEN(P.stamp_cache))
		for(var/st_state in P.stamp_cache)
			if(length(cached_stamps) >= MAX_PAPER_STAMPS_OVERLAYS)
				break
			if(istext(st_state) && length(st_state))
				cached_stamps += st_state

	return list(
		"name" = P.name,
		"color" = P.color || COLOR_WHITE,
		"input_field_count" = P.input_field_count,
		"raw_text_inputs" = text_entries,
		"raw_stamp_data" = stamp_entries,
		"raw_field_input_data" = field_entries,
		"stamp_cache" = cached_stamps,
	)

/// Odtwarza /obj/item/paper (lub wskazany podtyp) z listy danych bez użycia przestarzałego HTML.
/proc/aquila_persistence_deserialize_paper(list/data, atom/target_loc, paper_type = /obj/item/paper)
	if(!islist(data) || !ispath(paper_type, /obj/item/paper))
		return null

	var/obj/item/paper/P = new paper_type(target_loc)
	if(QDELETED(P))
		return null
	P.clear_paper()

	if(istext(data["name"]) && length(data["name"]))
		P.name = copytext(data["name"], 1, MAX_NAME_LEN + 1)
	if(istext(data["color"]) && length(data["color"]))
		P.color = data["color"]
	P.input_field_count = isnum(data["input_field_count"]) ? max(0, round(data["input_field_count"])) : 0

	if(islist(data["raw_text_inputs"]))
		for(var/list/item as anything in data["raw_text_inputs"])
			if(LAZYLEN(P.raw_text_inputs) >= AQUILA_MAX_PAPER_TEXT_INPUTS)
				break
			if(!islist(item) || !istext(item["raw_text"]))
				continue
			var/col = istext(item["colour"]) ? item["colour"] : (istext(item["color"]) ? item["color"] : COLOR_BLACK)
			var/datum/paper_input/new_input = new(item["raw_text"], item["font"] || PEN_FONT, col, !!item["bold"])
			LAZYADD(P.raw_text_inputs, new_input)

	if(islist(data["raw_stamp_data"]))
		for(var/list/item as anything in data["raw_stamp_data"])
			if(LAZYLEN(P.raw_stamp_data) >= AQUILA_MAX_PAPER_STAMPS)
				break
			if(!islist(item) || !istext(item["class"]))
				continue
			var/sx = isnum(item["stamp_x"]) ? item["stamp_x"] : 0
			var/sy = isnum(item["stamp_y"]) ? item["stamp_y"] : 0
			var/srot = isnum(item["rotation"]) ? item["rotation"] : 0
			var/datum/paper_stamp/new_stamp = new(item["class"], sx, sy, srot)
			LAZYADD(P.raw_stamp_data, new_stamp)

	if(islist(data["raw_field_input_data"]))
		for(var/list/item as anything in data["raw_field_input_data"])
			if(LAZYLEN(P.raw_field_input_data) >= AQUILA_MAX_PAPER_FIELDS)
				break
			if(!islist(item) || !isnum(item["field_index"]))
				continue
			var/f_col = istext(item["colour"]) ? item["colour"] : (istext(item["color"]) ? item["color"] : COLOR_BLACK)
			var/datum/paper_field/new_field = new(item["field_index"], item["raw_text"] || "", item["font"] || PEN_FONT, f_col, !!item["bold"], !!item["is_signature"])
			LAZYADD(P.raw_field_input_data, new_field)

	if(islist(data["stamp_cache"]))
		for(var/st_state in data["stamp_cache"])
			if(LAZYLEN(P.stamp_cache) >= MAX_PAPER_STAMPS_OVERLAYS)
				break
			if(!istext(st_state) || !length(st_state))
				continue
			LAZYADD(P.stamp_cache, st_state)
			var/mutable_appearance/stamp_overlay = mutable_appearance('icons/obj/bureaucracy.dmi', "paper_[st_state]")
			stamp_overlay.pixel_x = rand(-2, 2)
			stamp_overlay.pixel_y = rand(-3, 2)
			P.add_overlay(stamp_overlay)

	P.update_appearance()
	return P

// --- Wytwarzalna tablica ogłoszeń na ścianę ---

/obj/structure/noticeboard/Initialize(mapload, ndir, building)
	. = ..(mapload)
	if(ndir)
		setDir(ndir)
	if(building)
		pixel_x = (ndir & 3) ? 0 : (ndir == 4 ? -30 : 30)
		pixel_y = (ndir & 3) ? (ndir == 1 ? -30 : 30) : 0

/obj/item/wallframe/noticeboard
	name = "tablica ogłoszeń (do montażu)"
	desc = "Drewniana tablica korkowa do zawieszenia na ścianie. Przypięte ogłoszenia przechodzą na kolejną zmianę."
	icon = 'icons/obj/stationobjs.dmi'
	icon_state = "nboard00"
	result_path = /obj/structure/noticeboard
	custom_materials = list(/datum/material/wood = MINERAL_MATERIAL_AMOUNT * 2)

/datum/crafting_recipe/noticeboard
	name = "tablica ogłoszeń"
	result = /obj/item/wallframe/noticeboard
	time = 30
	reqs = list(/obj/item/stack/sheet/mineral/wood = 4)
	category = CAT_MISC

// --- Karteczki samoprzylepne przyklejane bezpośrednio na ściany ---

/obj/item/paper/sticky
	name = "karteczka samoprzylepna"
	desc = "Mała samoprzylepna karteczka, którą można przykleić do ściany. Przetrwa na następną zmianę."
	color = "#FFF59D"

/obj/item/paper/sticky/Initialize(mapload)
	. = ..()
	transform = matrix(0.65, 0, 0, 0, 0.65, 0)

/obj/item/paper/sticky/ui_status(mob/user, datum/ui_state/state)
	. = ..()
	if(. == UI_UPDATE && istype(loc, /obj/structure/sign/sticky_note) && in_range(user, src) && !user.incapacitated(TRUE, TRUE) && user.can_read(src) && !(resistance_flags & ON_FIRE))
		return UI_INTERACTIVE

/obj/item/paper/sticky/can_interact(mob/user)
	if(istype(loc, /obj/structure/sign/sticky_note))
		return TRUE
	return ..()

/obj/item/paper/sticky/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(proximity_flag && iswallturf(target) && istype(user) && !QDELETED(src))
		attach_to_wall(target, user)
		return
	return ..()

/// Przykleja karteczkę samoprzylepną do wskazanej ściany z zachowaniem limitu na kafelek.
/obj/item/paper/sticky/proc/attach_to_wall(turf/wall_turf, mob/user)
	if(!iswallturf(wall_turf) || QDELETED(src))
		return null
	var/existing = 0
	for(var/obj/structure/sign/sticky_note/other in wall_turf.contents)
		if(!QDELETED(other))
			existing++
	for(var/obj/item/sticker/sticky_note/other_sticker in wall_turf.contents)
		if(!QDELETED(other_sticker) && other_sticker.type == /obj/item/sticker/sticky_note && other_sticker.sticker_state == STICKER_STATE_STUCK)
			existing++
	if(existing >= AQUILA_MAX_STICKY_PER_TURF)
		if(user)
			to_chat(user, "<span class='warning'>Na tej ścianie nie zmieści się już więcej karteczek.</span>")
		return null
	var/obj/structure/sign/sticky_note/note = new(wall_turf)
	if(user && loc == user)
		if(!user.transferItemToLoc(src, note))
			qdel(note)
			return null
	else if(!forceMove(note))
		qdel(note)
		return null
	note.pixel_x = rand(-6, 6)
	note.pixel_y = rand(-6, 6)
	note.attach_paper(src)
	if(user)
		to_chat(user, "<span class='notice'>Przyklejasz karteczkę do ściany.</span>")
	return note

/datum/crafting_recipe/sticky_note
	name = "karteczka samoprzylepna"
	result = /obj/item/paper/sticky
	time = 10
	reqs = list(/obj/item/paper = 1)
	category = CAT_MISC

/obj/structure/sign/sticky_note
	name = "karteczka samoprzylepna"
	desc = "Karteczka przyklejona do ściany."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper"
	layer = ABOVE_WINDOW_LAYER
	anchored = TRUE
	buildable_sign = FALSE
	var/obj/item/paper/sticky/stored_note
	var/aquila_persistence_age = 0

/obj/structure/sign/sticky_note/Initialize(mapload)
	. = ..()
	transform = matrix(0.65, 0, 0, 0, 0.65, 0)
	RegisterSignal(src, COMSIG_CLICK_ALT, PROC_REF(on_alt_click))

/obj/structure/sign/sticky_note/Destroy()
	UnregisterSignal(src, COMSIG_CLICK_ALT)
	QDEL_NULL(stored_note)
	return ..()

/// Podpina wewnętrzną kartkę samoprzylepną i aktualizuje wygląd ściennego znaczka.
/obj/structure/sign/sticky_note/proc/attach_paper(obj/item/paper/sticky/P)
	if(!istype(P))
		return FALSE
	if(stored_note && stored_note != P)
		QDEL_NULL(stored_note)
	if(P.loc != src)
		P.forceMove(src)
	stored_note = P
	// Ponownie przyklejona karteczka nie odmładza się
	aquila_persistence_age = max(aquila_persistence_age, P.aquila_persistence_age)
	sync_appearance()
	return TRUE

/// Odświeża nazwę, kolor i ikonę ściennej karteczki na podstawie podpiętego papieru.
/obj/structure/sign/sticky_note/proc/sync_appearance()
	if(!istype(stored_note))
		return
	name = stored_note.name
	color = stored_note.color || "#FFF59D"
	icon_state = LAZYLEN(stored_note.raw_text_inputs) ? "paper_words" : "paper"

/obj/structure/sign/sticky_note/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	. += "<span class='notice'>Kliknij z Alt albo użyj nożyc do drutu, żeby odkleić karteczkę ze ściany.</span>"

/obj/structure/sign/sticky_note/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!istype(user))
		return
	if(user.combat_mode)
		peel_off(user)
		return
	if(istype(stored_note))
		stored_note.ui_interact(user)
		sync_appearance()

/obj/structure/sign/sticky_note/attackby(obj/item/I, mob/living/user, params)
	if(istype(stored_note) && I.tool_behaviour != TOOL_WIRECUTTER)
		stored_note.attackby(I, user, params)
		sync_appearance()
		return
	return ..()

/obj/structure/sign/sticky_note/wirecutter_act(mob/living/user, obj/item/I)
	. = ..()
	return peel_off(user)

/obj/structure/sign/sticky_note/proc/on_alt_click(datum/source, mob/user)
	SIGNAL_HANDLER
	if(!istype(user) || !Adjacent(user) || user.incapacitated())
		return NONE
	INVOKE_ASYNC(src, PROC_REF(peel_off), user)
	return COMPONENT_INTERCEPT_ALT

/// Odkleja karteczkę ze ściany i oddaje ją graczowi w ręce (lub upuszcza pod nogi).
/obj/structure/sign/sticky_note/proc/peel_off(mob/user)
	if(QDELETED(src))
		return FALSE
	var/obj/item/paper/sticky/note = stored_note
	stored_note = null
	if(istype(note) && !QDELETED(note))
		note.aquila_persistence_age = aquila_persistence_age
		note.forceMove(drop_location())
		if(istype(user))
			user.put_in_hands(note)
			to_chat(user, "<span class='notice'>Odklejasz karteczkę ze ściany.</span>")
	qdel(src)
	return TRUE

/// Podpina wewnętrzny obiekt papieru do karteczki Cargo wraz z sygnałem aktualizacji nakładek.
/obj/item/sticker/sticky_note/proc/aquila_bind_paper(obj/item/paper/new_paper)
	if(my_paper)
		UnregisterSignal(my_paper, COMSIG_ATOM_UPDATE_OVERLAYS)
		QDEL_NULL(my_paper)
	my_paper = new_paper
	if(!istype(my_paper))
		return FALSE
	if(LAZYLEN(my_paper.raw_text_inputs))
		handle_paper()
	else
		RegisterSignal(my_paper, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(handle_paper))
	return TRUE

// --- Moduł statku SSaquila_ship_persistence (#8) ---

/datum/aquila_ship_persistence_module/notices
	id = "notices"
	priority = 30
	schema_version = 1

/datum/aquila_ship_persistence_module/notices/load_from_dir(ship_dir)
	var/list/payload = aquila_persistence_read_json(get_save_path(ship_dir), schema_version)
	if(!islist(payload))
		return TRUE

	// 0. Tablice zbudowane przez graczy (tych z mapy nie trzeba odtwarzać)
	var/list/built_boards = payload["built_boards"]
	if(islist(built_boards))
		for(var/key in built_boards)
			var/turf/T = aquila_ship_turf_from_key(key)
			if(!aquila_ship_is_valid_turf(T) || locate(/obj/structure/noticeboard) in T)
				continue
			var/list/board_info = built_boards[key]
			var/obj/structure/noticeboard/NB = new(T)
			if(islist(board_info))
				if(board_info["dir"] in GLOB.cardinals)
					NB.setDir(board_info["dir"])
				if(isnum(board_info["pixel_x"]))
					NB.pixel_x = clamp(board_info["pixel_x"], -32, 32)
				if(isnum(board_info["pixel_y"]))
					NB.pixel_y = clamp(board_info["pixel_y"], -32, 32)

	// 1. Tablice ogłoszeń
	var/list/boards = payload["boards"]
	if(islist(boards))
		for(var/key in boards)
			var/turf/T = aquila_ship_turf_from_key(key)
			if(!aquila_ship_is_valid_turf(T))
				continue
			var/obj/structure/noticeboard/NB = locate(/obj/structure/noticeboard) in T
			if(!istype(NB) || NB.notices >= AQUILA_NOTICEBOARD_MAX_NOTICES)
				continue
			var/list/entries = boards[key]
			if(!islist(entries))
				continue
			for(var/list/entry as anything in entries)
				if(NB.notices >= AQUILA_NOTICEBOARD_MAX_NOTICES)
					break
				if(!islist(entry))
					continue
				var/age = entry["age"]
				if(!isnum(age) || age < 1 || age >= AQUILA_NOTICE_EXPIRE_AT)
					continue
				switch(entry["kind"])
					if("paper")
						var/obj/item/paper/P = aquila_persistence_deserialize_paper(entry["paper"], NB)
						if(istype(P))
							P.aquila_persistence_age = age
							NB.notices = min(AQUILA_NOTICEBOARD_MAX_NOTICES, NB.notices + 1)
					if("photo")
						var/obj/item/photo/PH = aquila_photo_spawn_entry(entry, NB)
						if(istype(PH))
							PH.aquila_persistence_age = age
							NB.notices = min(AQUILA_NOTICEBOARD_MAX_NOTICES, NB.notices + 1)
			NB.icon_state = "nboard0[clamp(NB.notices, 0, AQUILA_NOTICEBOARD_MAX_NOTICES)]"

	// 2. Plakaty ścienne
	var/list/posters = payload["posters"]
	if(islist(posters))
		var/loaded_posters = 0
		for(var/list/entry as anything in posters)
			if(loaded_posters >= AQUILA_MAX_PERSISTENT_POSTERS)
				break
			if(!islist(entry))
				continue
			var/age = entry["age"]
			if(!isnum(age) || age < 1 || age >= AQUILA_POSTER_EXPIRE_AT)
				continue
			var/turf/T = aquila_ship_turf_from_key(entry["turf"])
			if(!aquila_ship_is_valid_turf(T) || !iswallturf(T))
				continue
			if(locate(/obj/structure/sign/poster) in T)
				continue
			var/poster_path = istext(entry["type"]) ? text2path(entry["type"]) : null
			if(!ispath(poster_path, /obj/structure/sign/poster) || ispath(poster_path, /obj/structure/sign/poster/ripped))
				poster_path = /obj/structure/sign/poster
			var/obj/structure/sign/poster/PS = new poster_path(T)
			if(QDELETED(PS))
				continue
			if(istext(entry["original_name"]) && length(entry["original_name"]))
				PS.original_name = entry["original_name"]
			if(istext(entry["name"]) && length(entry["name"]))
				PS.name = entry["name"]
			if(istext(entry["desc"]) && length(entry["desc"]))
				PS.desc = entry["desc"]
			if(istext(entry["icon_state"]) && length(entry["icon_state"]))
				PS.icon_state = entry["icon_state"]
			if(istext(entry["poster_item_name"]) && length(entry["poster_item_name"]))
				PS.poster_item_name = entry["poster_item_name"]
			if(istext(entry["poster_item_desc"]) && length(entry["poster_item_desc"]))
				PS.poster_item_desc = entry["poster_item_desc"]
			if(istext(entry["poster_item_icon_state"]) && length(entry["poster_item_icon_state"]))
				PS.poster_item_icon_state = entry["poster_item_icon_state"]
			if(isnum(entry["pixel_x"]))
				PS.pixel_x = clamp(entry["pixel_x"], -32, 32)
			if(isnum(entry["pixel_y"]))
				PS.pixel_y = clamp(entry["pixel_y"], -32, 32)
			PS.ruined = FALSE
			PS.aquila_persistence_age = age
			loaded_posters++

	// 3. Karteczki samoprzylepne
	var/list/sticky_notes = payload["sticky_notes"]
	if(islist(sticky_notes))
		var/loaded_notes = 0
		for(var/list/entry as anything in sticky_notes)
			if(loaded_notes >= AQUILA_MAX_PERSISTENT_STICKY_NOTES)
				break
			if(!islist(entry))
				continue
			var/age = entry["age"]
			if(!isnum(age) || age < 1 || age >= AQUILA_STICKY_EXPIRE_AT)
				continue
			var/turf/T = aquila_ship_turf_from_key(entry["turf"])
			if(!aquila_ship_is_valid_turf(T) || !iswallturf(T))
				continue
			var/existing_notes = 0
			for(var/obj/structure/sign/sticky_note/other in T.contents)
				if(!QDELETED(other))
					existing_notes++
			for(var/obj/item/sticker/sticky_note/other_sticker in T.contents)
				if(!QDELETED(other_sticker) && other_sticker.type == /obj/item/sticker/sticky_note && other_sticker.sticker_state == STICKER_STATE_STUCK)
					existing_notes++
			if(existing_notes >= AQUILA_MAX_STICKY_PER_TURF)
				continue
			if(entry["variant"] == "sticker")
				var/obj/item/sticker/sticky_note/ST = new(T)
				if(QDELETED(ST))
					continue
				var/obj/item/paper/st_restored = aquila_persistence_deserialize_paper(entry["paper"], ST)
				if(!ST.aquila_bind_paper(st_restored))
					qdel(ST)
					continue
				ST.stick_to(T)
				if(isnum(entry["pixel_x"]))
					ST.pixel_x = clamp(entry["pixel_x"], -16, 16)
				if(isnum(entry["pixel_y"]))
					ST.pixel_y = clamp(entry["pixel_y"], -16, 16)
				ST.my_paper.aquila_persistence_age = age
				loaded_notes++
				continue
			var/obj/item/paper/sticky/P = aquila_persistence_deserialize_paper(entry["paper"], null, /obj/item/paper/sticky)
			if(!istype(P))
				continue
			var/obj/structure/sign/sticky_note/SN = new(T)
			if(QDELETED(SN))
				qdel(P)
				continue
			SN.attach_paper(P)
			if(isnum(entry["pixel_x"]))
				SN.pixel_x = clamp(entry["pixel_x"], -12, 12)
			if(isnum(entry["pixel_y"]))
				SN.pixel_y = clamp(entry["pixel_y"], -12, 12)
			SN.aquila_persistence_age = age
			P.aquila_persistence_age = age
			loaded_notes++

	return TRUE

/datum/aquila_ship_persistence_module/notices/save_to_dir(ship_dir)
	var/list/boards = list()
	var/list/built_boards = list()
	var/list/posters = list()
	var/list/sticky_notes = list()

	for(var/turf/T as anything in aquila_ship_get_turfs())
		if(!aquila_ship_is_valid_turf(T))
			continue
		var/key = aquila_ship_turf_key(T)
		if(!key)
			continue

		if(length(boards) < AQUILA_MAX_PERSISTENT_NOTICEBOARDS)
			var/obj/structure/noticeboard/NB = locate(/obj/structure/noticeboard) in T
			if(istype(NB) && !QDELETED(NB) && NB.anchored)
				if(!NB.aquila_from_map)
					built_boards[key] = list("dir" = NB.dir, "pixel_x" = NB.pixel_x, "pixel_y" = NB.pixel_y)
				var/list/board_entries = list()
				for(var/obj/item/I in NB.contents)
					if(length(board_entries) >= AQUILA_NOTICEBOARD_MAX_NOTICES)
						break
					if(aquila_persistence_from_map(I))
						continue
					if(istype(I, /obj/item/paper))
						var/obj/item/paper/P = I
						var/next_age = P.aquila_persistence_age + 1
						if(next_age >= AQUILA_NOTICE_EXPIRE_AT)
							continue
						var/list/p_data = aquila_persistence_serialize_paper(P)
						if(islist(p_data))
							board_entries += list(list(
								"kind" = "paper",
								"age" = next_age,
								"paper" = p_data,
							))
					else if(istype(I, /obj/item/photo))
						var/obj/item/photo/PH = I
						var/next_age = PH.aquila_persistence_age + 1
						if(next_age >= AQUILA_NOTICE_EXPIRE_AT || !istype(PH.picture))
							continue
						var/pid = aquila_persistence_save_picture(PH.picture)
						if(pid)
							board_entries += list(list(
								"kind" = "photo",
								"age" = next_age,
								"photo_id" = pid,
								"scribble" = PH.scribble,
								"name" = PH.name,
							))
				if(length(board_entries))
					boards[key] = board_entries

		if(iswallturf(T))
			if(length(posters) < AQUILA_MAX_PERSISTENT_POSTERS)
				var/obj/structure/sign/poster/PS = locate(/obj/structure/sign/poster) in T
				if(istype(PS) && !QDELETED(PS) && !PS.ruined && !istype(PS, /obj/structure/sign/poster/ripped))
					var/next_age = PS.aquila_persistence_age + 1
					if(next_age < AQUILA_POSTER_EXPIRE_AT)
						posters += list(list(
							"turf" = key,
							"type" = "[PS.type]",
							"original_name" = PS.original_name,
							"name" = PS.name,
							"desc" = PS.desc,
							"icon_state" = PS.icon_state,
							"poster_item_name" = PS.poster_item_name,
							"poster_item_desc" = PS.poster_item_desc,
							"poster_item_icon_state" = PS.poster_item_icon_state,
							"pixel_x" = PS.pixel_x,
							"pixel_y" = PS.pixel_y,
							"age" = next_age,
						))

			if(length(sticky_notes) < AQUILA_MAX_PERSISTENT_STICKY_NOTES)
				var/saved_here = 0
				for(var/obj/structure/sign/sticky_note/SN in T.contents)
					if(saved_here >= AQUILA_MAX_STICKY_PER_TURF || length(sticky_notes) >= AQUILA_MAX_PERSISTENT_STICKY_NOTES)
						break
					if(QDELETED(SN) || !istype(SN.stored_note))
						continue
					var/next_age = SN.aquila_persistence_age + 1
					if(next_age >= AQUILA_STICKY_EXPIRE_AT)
						continue
					var/list/note_paper = aquila_persistence_serialize_paper(SN.stored_note)
					if(!islist(note_paper))
						continue
					sticky_notes += list(list(
						"turf" = key,
						"pixel_x" = SN.pixel_x,
						"pixel_y" = SN.pixel_y,
						"age" = next_age,
						"paper" = note_paper,
					))
					saved_here++
				for(var/obj/item/sticker/sticky_note/ST in T.contents)
					if(saved_here >= AQUILA_MAX_STICKY_PER_TURF || length(sticky_notes) >= AQUILA_MAX_PERSISTENT_STICKY_NOTES)
						break
					// Tylko zwykłe karteczki załogi przyklejone do ściany (bez wariantów tutorialowych).
					if(QDELETED(ST) || ST.type != /obj/item/sticker/sticky_note || ST.sticker_state != STICKER_STATE_STUCK || !istype(ST.my_paper))
						continue
					var/next_st_age = ST.my_paper.aquila_persistence_age + 1
					if(next_st_age >= AQUILA_STICKY_EXPIRE_AT)
						continue
					var/list/st_paper = aquila_persistence_serialize_paper(ST.my_paper)
					if(!islist(st_paper))
						continue
					sticky_notes += list(list(
						"turf" = key,
						"variant" = "sticker",
						"pixel_x" = ST.pixel_x,
						"pixel_y" = ST.pixel_y,
						"age" = next_st_age,
						"paper" = st_paper,
					))
					saved_here++

	return aquila_persistence_write_json(get_save_path(ship_dir), list(
		"boards" = boards,
		"built_boards" = built_boards,
		"posters" = posters,
		"sticky_notes" = sticky_notes,
	), schema_version)

#undef AQUILA_NOTICE_EXPIRE_AT
#undef AQUILA_POSTER_EXPIRE_AT
#undef AQUILA_STICKY_EXPIRE_AT
#undef AQUILA_NOTICEBOARD_MAX_NOTICES
#undef AQUILA_MAX_PERSISTENT_NOTICEBOARDS
#undef AQUILA_MAX_PERSISTENT_POSTERS
#undef AQUILA_MAX_PERSISTENT_STICKY_NOTES
#undef AQUILA_MAX_STICKY_PER_TURF
#undef AQUILA_MAX_PAPER_TEXT_INPUTS
#undef AQUILA_MAX_PAPER_STAMPS
#undef AQUILA_MAX_PAPER_FIELDS

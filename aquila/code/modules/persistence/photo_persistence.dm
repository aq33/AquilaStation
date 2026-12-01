/*
 * #11: Trwałe ramki ze zdjęciami i albumy fotograficzne + wspólny magazyn PNG po MD5.
 * Działa nawet przy wyłączonym LOG_PICTURES i magazynuje obrazy pod data/persistence/media/photos/,
 * a stan ramek/albumów statku zapisuje atomowo pod data/persistence/ships/<map_key>/photos.json.
 */

#define AQUILA_PERSISTENCE_PHOTOS_DIR (GLOB.aquila_photos_dir_override || "[AQUILA_PERSISTENCE_MEDIA_DIR]photos/")

/// Katalog magazynu zdjęć podmieniany w testach, żeby nie ruszały wspólnego magazynu serwera
GLOBAL_VAR(aquila_photos_dir_override)
#define AQUILA_MAX_PERSISTENT_ALBUM_PHOTOS 21

/// Stała biała lista nazwanych gniazd trwałych ramek ściennych (persistence_id -> etykieta w menu)
GLOBAL_LIST_INIT(aquila_persistent_frame_slots, list(
	"captain_quarters" = "Kajuta Kapitana",
	"bridge" = "Mostek",
	"bar" = "Bar",
	"medbay" = "Medbay",
	"security" = "Ochrona",
	"engineering" = "Inżynieria",
	"cargo" = "Cargo",
	"science" = "Nauka",
))

/// Ścieżka PNG zdjęcia o ID "AQ_<id>". Opis leży w <id>.json i wskazuje wspólny obraz ("png" = md5 pikseli). Starsze opisy nie mają tego pola i obraz ma ten sam hash co ID.
/proc/aquila_persistence_picture_png(photo_id)
	if(!istext(photo_id) || copytext(photo_id, 1, 4) != "AQ_")
		return null
	var/meta_id = copytext(photo_id, 4)
	if(!length(meta_id) || ckey(meta_id) != meta_id)
		return null
	var/png_hash = meta_id
	var/list/meta = aquila_persistence_read_json("[AQUILA_PERSISTENCE_PHOTOS_DIR][meta_id].json", 1, quarantine_on_error = FALSE)
	if(islist(meta) && istext(meta["png"]) && length(meta["png"]) && ckey(meta["png"]) == meta["png"])
		png_hash = meta["png"]
	return "[AQUILA_PERSISTENCE_PHOTOS_DIR][png_hash].png"

/// Zapisuje /datum/picture do współdzielonego magazynu media/photos/ (obraz <md5 pikseli>.png, opis <md5 obrazu i opisu>.json) i zwraca "AQ_<id opisu>".
/proc/aquila_persistence_save_picture(datum/picture/P)
	if(!istype(P) || !P.picture_image)
		return null
	if(istext(P.id) && copytext(P.id, 1, 4) == "AQ_")
		var/existing_hash = copytext(P.id, 4)
		if(length(existing_hash) && ckey(existing_hash) == existing_hash && fexists("[AQUILA_PERSISTENCE_PHOTOS_DIR][existing_hash].json") && fexists(aquila_persistence_picture_png(P.id)))
			return P.id

	var/tmp_png = "[AQUILA_PERSISTENCE_PHOTOS_DIR]_tmp_[rand(1000, 999999)].png"
	fdel(tmp_png)
	fcopy(icon(P.picture_image, dir = SOUTH, frame = 1), tmp_png)
	if(!fexists(tmp_png))
		return null

	var/hash = rustg_hash_file(RUSTG_HASH_MD5, tmp_png)
	if(!istext(hash) || !length(hash))
		fdel(tmp_png)
		return null

	var/png_path = "[AQUILA_PERSISTENCE_PHOTOS_DIR][hash].png"
	if(!fexists(png_path))
		fcopy(tmp_png, png_path)
	fdel(tmp_png)
	if(!fexists(png_path))
		return null

	// Te same piksele z innym podpisem lub opisem to osobne zdjęcie: wspólny PNG, osobny opis
	var/meta_id = md5("[hash]|[P.picture_name]|[P.picture_desc]|[P.caption]|[P.psize_x]|[P.psize_y]|[!!P.has_blueprints]")
	P.id = "AQ_[meta_id]"
	P.logpath = png_path
	var/list/meta = list(
		"id" = P.id,
		"png" = hash,
		"name" = P.picture_name,
		"desc" = P.picture_desc,
		"caption" = P.caption,
		"pixel_size_x" = P.psize_x,
		"pixel_size_y" = P.psize_y,
		"blueprints" = !!P.has_blueprints,
		"logpath" = png_path,
	)
	if(!aquila_persistence_write_json("[AQUILA_PERSISTENCE_PHOTOS_DIR][meta_id].json", meta, 1))
		return null
	return P.id

/// Odtwarza /datum/picture po ID ("AQ_<md5>" albo starszy identyfikator z data/picture_logs/).
/proc/aquila_persistence_load_picture(photo_id)
	if(!istext(photo_id) || !length(photo_id))
		return null
	if(copytext(photo_id, 1, 4) == "AQ_")
		var/hash = copytext(photo_id, 4)
		if(!length(hash) || ckey(hash) != hash)
			return null
		var/list/meta = aquila_persistence_read_json("[AQUILA_PERSISTENCE_PHOTOS_DIR][hash].json", 1)
		if(!islist(meta))
			return null
		var/png_path = aquila_persistence_picture_png(photo_id)
		if(!png_path || !fexists(png_path))
			return null
		var/datum/picture/P = new()
		P.picture_image = icon(file(png_path))
		P.id = meta["id"] || photo_id
		P.logpath = png_path
		if(istext(meta["name"]))
			P.picture_name = meta["name"]
		if(istext(meta["desc"]))
			P.picture_desc = meta["desc"]
		if(istext(meta["caption"]))
			P.caption = meta["caption"]
		if(isnum(meta["pixel_size_x"]) && meta["pixel_size_x"] > 0)
			P.psize_x = meta["pixel_size_x"]
		if(isnum(meta["pixel_size_y"]) && meta["pixel_size_y"] > 0)
			P.psize_y = meta["pixel_size_y"]
		P.has_blueprints = !!meta["blueprints"]
		P.regenerate_small_icon()
		return P

	try
		return load_picture_from_disk(photo_id)
	catch(var/exception/err)
		log_game("Aquila photos: failed to load legacy picture [photo_id] ([err])")
		return null

/// Tworzy instancję /obj/item/photo na podstawie ID ("AQ_<md5>" albo starszego picture_logs).
/proc/aquila_persistence_load_photo_item(photo_id, location)
	var/datum/picture/P = aquila_persistence_load_picture(photo_id)
	if(istype(P))
		return new /obj/item/photo(location, P)

/obj/structure/sign/picture_frame/load_from_id(id)
	var/obj/item/photo/P = aquila_photo_spawn_entry(id, src)
	if(istype(P))
		if(istype(framed))
			framed.forceMove(drop_location())
		else
			qdel(framed)
		framed = P
		update_icon()

/obj/item/storage/photo_album/populate_from_id_list(list/ids)
	var/list/current_ids = get_picture_id_list()
	for(var/i in ids)
		var/eid = islist(i) ? i["photo_id"] : i
		if(eid in current_ids)
			continue
		var/obj/item/photo/P = aquila_photo_spawn_entry(i)
		if(istype(P))
			if(!SEND_SIGNAL(src, COMSIG_TRY_STORAGE_INSERT, P, null, TRUE, TRUE))
				qdel(P)
			else if(eid)
				current_ids |= eid

/// Tworzy /obj/item/photo na podstawie zapisu (nowa mapa listowa albo starszy sam string ID).
/proc/aquila_photo_spawn_entry(entry, atom/target_loc)
	var/photo_id
	var/scribble
	var/custom_name
	if(istext(entry))
		photo_id = entry
	else if(islist(entry))
		photo_id = entry["photo_id"]
		scribble = entry["scribble"]
		custom_name = entry["name"]
	if(!istext(photo_id) || !length(photo_id))
		return null
	var/obj/item/photo/P = aquila_persistence_load_photo_item(photo_id, target_loc)
	if(!istype(P))
		return null
	if(istext(scribble) && length(scribble))
		P.scribble = scribble
	if(istext(custom_name) && length(custom_name))
		P.name = custom_name
	return P

/// Nakłada pojedynczy zapis zdjęcia na ramkę ścienną, jeśli ta ma persistence_id i jest pusta.
/obj/structure/sign/picture_frame/proc/apply_persistent_entry(entry)
	var/obj/item/photo/P = aquila_photo_spawn_entry(entry, src)
	if(!istype(P))
		return FALSE
	if(istype(framed))
		framed.forceMove(drop_location())
	else
		qdel(framed)
	framed = P
	update_icon()
	return TRUE

/// Ładuje zapisane zdjęcie dla tej ramki z aktywnego (lub wskazanego) katalogu statku.
/obj/structure/sign/picture_frame/proc/load_persistent_photo(ship_dir = SSaquila_ship_persistence?.active_ship_dir)
	if(!persistence_id || !ship_dir || framed)
		return FALSE
	var/datum/aquila_ship_persistence_module/photos/mod = SSaquila_ship_persistence?.get_module("photos")
	if(!istype(mod))
		return FALSE
	var/list/data = aquila_persistence_read_json(mod.get_save_path(ship_dir), mod.schema_version)
	var/list/frames = islist(data) ? data["frames"] : null
	if(!islist(frames) || !frames[persistence_id])
		return FALSE
	return apply_persistent_entry(frames[persistence_id])

/datum/aquila_ship_persistence_module/photos
	id = "photos"
	priority = 40
	schema_version = 1

/datum/aquila_ship_persistence_module/photos/load_from_dir(ship_dir)
	var/list/payload = aquila_persistence_read_json(get_save_path(ship_dir), schema_version)
	var/list/frames_data
	var/list/albums_data
	var/migrated_legacy = FALSE
	if(islist(payload))
		frames_data = payload["frames"]
		albums_data = payload["albums"]
	else
		// Jednorazowy bezpieczny fallback do starego formatu plikowego upstream
		if(fexists("data/photo_frames.json"))
			try
				frames_data = json_decode(rustg_file_read("data/photo_frames.json"))
			catch
				frames_data = null
		if(fexists("data/photo_albums.json"))
			try
				albums_data = json_decode(rustg_file_read("data/photo_albums.json"))
			catch
				albums_data = null
		migrated_legacy = islist(frames_data) || islist(albums_data)

	if(islist(frames_data) && length(frames_data))
		for(var/obj/structure/sign/picture_frame/PF as anything in SSpersistence.photo_frames)
			if(!istype(PF) || !PF.persistence_id || PF.framed)
				continue
			if(frames_data[PF.persistence_id])
				PF.apply_persistent_entry(frames_data[PF.persistence_id])

	if(islist(albums_data) && length(albums_data))
		for(var/obj/item/storage/photo_album/album as anything in SSpersistence.photo_albums)
			if(!istype(album) || !album.persistence_id)
				continue
			var/list/entries = albums_data[album.persistence_id]
			if(!islist(entries) || !length(entries))
				continue
			// Liczymy egzemplarze, nie same ID: dwa takie same zdjęcia w albumie to dwa wpisy
			var/list/already_inside = list()
			for(var/existing_id in album.get_picture_id_list())
				already_inside[existing_id] = (already_inside[existing_id] || 0) + 1
			for(var/entry in entries)
				var/eid = islist(entry) ? entry["photo_id"] : entry
				if(!istext(eid))
					continue
				if(already_inside[eid])
					already_inside[eid]--
					continue
				var/obj/item/photo/P = aquila_photo_spawn_entry(entry)
				if(!istype(P))
					continue
				if(!SEND_SIGNAL(album, COMSIG_TRY_STORAGE_INSERT, P, null, TRUE, TRUE))
					qdel(P)

	// Stare pliki upstreamu czytamy tylko raz: od razu zapisujemy je do katalogu okrętu i odkładamy na bok,
	// inaczej każdy nowy okręt (po wipe) wczytywałby znowu zdjęcia sprzed wdrożenia trwałości.
	if(migrated_legacy && !CONFIG_GET(flag/aquila_persistence_non_canon) && save_to_dir(ship_dir))
		for(var/legacy_file in list("data/photo_frames.json", "data/photo_albums.json"))
			if(fexists(legacy_file) && fcopy(legacy_file, "[legacy_file].migrated"))
				fdel(legacy_file)
	return TRUE

/datum/aquila_ship_persistence_module/photos/save_to_dir(ship_dir)
	var/list/existing = aquila_persistence_read_json(get_save_path(ship_dir), schema_version, quarantine_on_error = FALSE)
	var/list/frames_data = islist(existing) && islist(existing["frames"]) ? existing["frames"] : list()
	var/list/albums_data = islist(existing) && islist(existing["albums"]) ? existing["albums"] : list()

	// Pustą ramę liczymy dopiero na końcu: gniazdo kasujemy tylko wtedy, gdy żadna inna rama z nim nie ma zdjęcia
	var/list/empty_slots = list()
	var/list/filled_slots = list()
	for(var/obj/structure/sign/picture_frame/PF as anything in SSpersistence.photo_frames)
		if(!istype(PF) || QDELETED(PF) || !PF.persistence_id)
			continue
		if(!istype(PF.framed) || !istype(PF.framed.picture))
			empty_slots |= PF.persistence_id
			continue
		filled_slots |= PF.persistence_id
		var/pid = aquila_persistence_save_picture(PF.framed.picture)
		if(!pid)
			continue
		frames_data[PF.persistence_id] = list(
			"photo_id" = pid,
			"scribble" = PF.framed.scribble,
			"name" = PF.framed.name,
		)
	frames_data -= (empty_slots - filled_slots)

	for(var/obj/item/storage/photo_album/album as anything in SSpersistence.photo_albums)
		if(!istype(album) || !album.persistence_id)
			continue
		var/list/saved_album = list()
		var/export_failed = FALSE
		for(var/obj/item/photo/P in album.contents)
			if(length(saved_album) >= AQUILA_MAX_PERSISTENT_ALBUM_PHOTOS)
				break
			if(!istype(P.picture))
				continue
			var/pid = aquila_persistence_save_picture(P.picture)
			if(!pid)
				export_failed = TRUE
				break
			saved_album += list(list(
				"photo_id" = pid,
				"scribble" = P.scribble,
				"name" = P.name,
			))
		if(export_failed)
			// Błąd zapisu obrazu to nie pusty album: zostaje poprzedni wpis
			continue
		if(length(saved_album))
			albums_data[album.persistence_id] = saved_album
		else
			albums_data -= album.persistence_id

	return aquila_persistence_write_json(get_save_path(ship_dir), list(
		"frames" = frames_data,
		"albums" = albums_data,
	), schema_version)

// Przejęte w całości przez SSaquila_ship_persistence (per statek + respektuje non-canon i wipe)
/datum/controller/subsystem/persistence/LoadPhotoPersistence()
	return

/datum/controller/subsystem/persistence/SavePhotoPersistence()
	return

// --- Stałe podtypy trwałych ramek ściennych + wersja wytwarzalna w rękodziele ---

/obj/structure/sign/picture_frame/captain
	persistence_id = "captain_quarters"

/obj/structure/sign/picture_frame/bridge
	persistence_id = "bridge"

/obj/structure/sign/picture_frame/bar
	persistence_id = "bar"

/obj/structure/sign/picture_frame/medbay
	persistence_id = "medbay"

/obj/structure/sign/picture_frame/security
	persistence_id = "security"

/obj/structure/sign/picture_frame/engineering
	persistence_id = "engineering"

/obj/structure/sign/picture_frame/cargo
	persistence_id = "cargo"

/obj/structure/sign/picture_frame/science
	persistence_id = "science"

/// Zachowuje persistence_id przy demontażu trwałej ramki ze ściany
/obj/structure/sign/picture_frame/deconstruct(disassembled = TRUE)
	if(!persistence_id)
		return ..()
	if(!(flags_1 & NODECONSTRUCT_1))
		var/obj/item/wallframe/picture/persistent/F = new(loc)
		F.persistence_id = persistence_id
		if(framed)
			F.displayed = framed
			framed = null
		for(var/obj/item/I in contents)
			I.forceMove(F)
		F.update_icon()
	qdel(src)

/obj/item/wallframe/picture/persistent
	name = "trwała ramka na zdjęcie"
	desc = "Drewniana ramka z mosiężną tabliczką archiwalną. Przypisane do niej gniazdo pamięta zdjęcie między zmianami."
	/// Gniazdo archiwum. Bez wybranego gniazda rama jest zwykłą ramą.
	var/persistence_id

/obj/item/wallframe/picture/persistent/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_CLICK_ALT, PROC_REF(on_alt_click))

/obj/item/wallframe/picture/persistent/Destroy()
	UnregisterSignal(src, COMSIG_CLICK_ALT)
	return ..()

/obj/item/wallframe/picture/persistent/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	if(!persistence_id)
		. += "<span class='notice'>Ramka nie ma jeszcze gniazda archiwum. Użyj jej w ręce, aby je wybrać.</span>"
		return .
	var/slot_label = GLOB.aquila_persistent_frame_slots[persistence_id] || persistence_id
	. += "<span class='notice'>Przypisane gniazdo archiwum: <b>[slot_label]</b>.</span>"

/// Czy gniazdo archiwum ma już inna zawieszona rama (dwie ramy z jednym gniazdem nadpisywałyby sobie zdjęcie).
/proc/aquila_frame_slot_taken(slot_id, obj/structure/sign/picture_frame/exclude)
	if(!slot_id)
		return FALSE
	for(var/obj/structure/sign/picture_frame/PF as anything in SSpersistence.photo_frames)
		if(istype(PF) && !QDELETED(PF) && PF != exclude && PF.persistence_id == slot_id)
			return TRUE
	return FALSE

/obj/item/wallframe/picture/persistent/proc/choose_persistence_slot(mob/user)
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE))
		return FALSE
	var/list/choices = list()
	for(var/slot_id in GLOB.aquila_persistent_frame_slots)
		if(aquila_frame_slot_taken(slot_id))
			continue
		choices[GLOB.aquila_persistent_frame_slots[slot_id]] = slot_id
	if(!length(choices))
		to_chat(user, "<span class='warning'>Wszystkie gniazda archiwum mają już swoje ramki.</span>")
		return FALSE
	var/picked_label = tgui_input_list(user, "Wybierz przypisane gniazdo archiwalne dla tej ramki:", "Trwała ramka", choices)
	if(!picked_label || QDELETED(src) || !user.canUseTopic(src, BE_CLOSE))
		return FALSE
	persistence_id = choices[picked_label]
	to_chat(user, "<span class='notice'>Przypisujesz ramkę do gniazda: [picked_label].</span>")
	return TRUE

/obj/item/wallframe/picture/persistent/attack_self(mob/user)
	if(!displayed)
		choose_persistence_slot(user)
		return
	return ..()

/obj/item/wallframe/picture/persistent/proc/on_alt_click(datum/source, mob/user)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(choose_persistence_slot), user)
	return COMPONENT_INTERCEPT_ALT

/obj/item/wallframe/picture/persistent/verb/select_slot()
	set name = "Wybierz gniazdo ramki"
	set category = "Object"
	set src in usr
	choose_persistence_slot(usr)

/obj/item/wallframe/picture/persistent/after_attach(obj/O)
	..()
	var/obj/structure/sign/picture_frame/PF = O
	if(!istype(PF))
		return
	if(!persistence_id)
		return
	if(aquila_frame_slot_taken(persistence_id, PF))
		PF.visible_message("<span class='warning'>Gniazdo archiwum tej ramki ma już inna ramka, więc ta nie zapamięta zdjęcia.</span>")
		return
	PF.persistence_id = persistence_id
	if(!PF.framed)
		PF.load_persistent_photo()

/datum/crafting_recipe/persistent_picture_frame
	name = "trwała ramka na zdjęcie"
	result = /obj/item/wallframe/picture/persistent
	time = 20
	reqs = list(/obj/item/stack/sheet/mineral/wood = 2)
	category = CAT_MISC

#undef AQUILA_PERSISTENCE_PHOTOS_DIR
#undef AQUILA_MAX_PERSISTENT_ALBUM_PHOTOS

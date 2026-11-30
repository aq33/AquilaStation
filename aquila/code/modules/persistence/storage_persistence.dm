/*
 * #16: Trwałe lodówki smartfridge, wytwarzalne trwałe szafy magazynowe i katalogowane okazy badawcze.
 * Chroni balans przez czarną listę, losowy ubytek między zmianami (go_missing_chance) oraz limit pojemności (max_storage).
 */

#define AQUILA_MAX_PERSISTENT_CONTAINERS 30
#define AQUILA_STORAGE_MAX_ITEMS_HARD_CAP 30
#define AQUILA_SPECIMEN_MAX_NOTES_LEN 240

/obj/machinery/smartfridge
	var/aquila_persist_contents = TRUE
	var/aquila_max_storage = 30
	var/aquila_go_missing_chance = 15

/obj/machinery/smartfridge/food
	aquila_persist_contents = TRUE
	aquila_max_storage = 25
	aquila_go_missing_chance = 20

/obj/machinery/smartfridge/drinks
	aquila_persist_contents = TRUE
	aquila_max_storage = 25
	aquila_go_missing_chance = 15

// Wyłączone podtypy wysokiego ryzyka (leki, toksyny, szlamy, organy, dyski, implanty genetyczne, kapsuły)
/obj/machinery/smartfridge/chemistry
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/extract
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/organ
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/drying_rack
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/disks
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/genetics
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/survival_pod
	aquila_persist_contents = FALSE

/obj/machinery/smartfridge/black_box
	aquila_persist_contents = FALSE

/obj/structure/closet
	var/aquila_persist_contents = FALSE
	var/aquila_max_storage = 15
	var/aquila_go_missing_chance = 20

/obj/structure/closet/aquila_persistent
	name = "trwała szafa magazynowa"
	desc = "Wzmocniona szafa z rejestrem inwentarzowym. Jeśli załoga zachowa okręt, przechowywane tu dozwolone zapasy przechodzą na kolejną zmianę (z szansą na zaginięcie części przedmiotów)."
	aquila_persist_contents = TRUE
	aquila_max_storage = 15
	aquila_go_missing_chance = 20

/obj/structure/closet/aquila_persistent/specimens
	name = "szafka okazów badawczych"
	desc = "Hermetyczna szafka archiwalna działu nauki na skatalogowane okazy badawcze i dokumentację."
	aquila_persist_contents = TRUE
	aquila_max_storage = 20
	aquila_go_missing_chance = 5

/datum/crafting_recipe/aquila_persistent_locker
	name = "trwała szafa magazynowa"
	result = /obj/structure/closet/aquila_persistent
	time = 40
	reqs = list(/obj/item/stack/sheet/iron = 4)
	category = CAT_FURNITURE

/datum/crafting_recipe/aquila_specimen_locker
	name = "szafka okazów badawczych"
	result = /obj/structure/closet/aquila_persistent/specimens
	time = 40
	reqs = list(/obj/item/stack/sheet/iron = 3, /obj/item/stack/sheet/glass = 2)
	category = CAT_FURNITURE

// --- Skatalogowane okazy badawcze ---

/obj/item/aquila_specimen
	name = "pusty słoik na okaz badawczy"
	desc = "Sterylny pojemnik archiwalny działu nauki. Użyj na nim przedmiotu, aby pobrać i skatalogować opisową próbkę."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "vapour"
	w_class = WEIGHT_CLASS_SMALL
	var/specimen_title
	var/specimen_category = "Ogólny"
	var/specimen_notes
	var/cataloger_name
	var/cataloged_round_id
	var/specimen_color

/// Pobiera opisową mikro-próbkę z przedmiotu (bez niszczenia ani duplikacji oryginału).
/obj/item/aquila_specimen/proc/catalog_from_item(obj/item/source_item, mob/user)
	if(specimen_title)
		if(user)
			to_chat(user, "<span class='warning'>Ten słoik zawiera już skatalogowany okaz.</span>")
		return FALSE
	if(!istype(source_item) || (source_item.item_flags & ABSTRACT) || (source_item.flags_1 & ADMIN_SPAWNED_1))
		return FALSE

	specimen_title = source_item.name
	if(istype(source_item, /obj/item/slime_extract))
		specimen_category = "Ksenobiologia"
	else if(istype(source_item, /obj/item/stack/ore))
		specimen_category = "Geologia"
	else if(istype(source_item, /obj/item/food/grown) || istype(source_item, /obj/item/plant_seeds))
		specimen_category = "Botanika"
	else if(istype(source_item, /obj/item/fish))
		specimen_category = "Biologia morska"
	else
		specimen_category = "Badania"

	specimen_color = source_item.color || "#80d8ff"
	cataloger_name = user ? (user.real_name || user.name) : "Nieznany badacz"
	cataloged_round_id = GLOB.round_id
	apply_specimen_appearance()
	if(user)
		to_chat(user, "<span class='notice'>Pobierasz i katalogujesz okaz: <b>[specimen_title]</b> ([specimen_category]).</span>")
	return TRUE

/// Ustawia nazwę, opis i kolor słoika na podstawie skatalogowanych pól okazu.
/obj/item/aquila_specimen/proc/apply_specimen_appearance()
	if(!specimen_title)
		name = initial(name)
		desc = initial(desc)
		color = null
		return
	name = "okaz badawczy – [specimen_title]"
	desc = "Zakonserwowana próbka archiwalna z kategorii: [specimen_category]."
	color = specimen_color || "#80d8ff"

/obj/item/aquila_specimen/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/pen))
		var/note = stripped_input(user, "Wpisz notatkę badawczą dla okazu:", "Etykieta okazu", specimen_notes, AQUILA_SPECIMEN_MAX_NOTES_LEN)
		if(!QDELETED(src) && user.canUseTopic(src, BE_CLOSE) && istext(note))
			specimen_notes = copytext_char(note, 1, AQUILA_SPECIMEN_MAX_NOTES_LEN + 1)
			to_chat(user, "<span class='notice'>Zapisujesz notatkę badawczą na etykiecie okazu.</span>")
		return
	if(!specimen_title && istype(I) && !(I.item_flags & ABSTRACT))
		catalog_from_item(I, user)
		return
	return ..()

/obj/item/aquila_specimen/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	if(!specimen_title)
		. += "<span class='notice'>Kliknij przedmiotem, aby skatalogować próbkę, albo piórem, by dodać notatkę.</span>"
		return .
	. += "<span class='notice'>Okaz: <b>[specimen_title]</b> | Kategoria: <b>[specimen_category]</b>.</span>"
	if(cataloger_name)
		. += "<span class='notice'>Badacz: <b>[cataloger_name]</b>[cataloged_round_id ? " (zmiana #[cataloged_round_id])" : ""].</span>"
	if(specimen_notes)
		. += "<span class='info'>Notatka: „[specimen_notes]”</span>"

/datum/crafting_recipe/aquila_specimen_jar
	name = "słoik na okaz badawczy"
	result = /obj/item/aquila_specimen
	time = 15
	reqs = list(/obj/item/stack/sheet/glass = 1)
	category = CAT_CONTAINERS

// --- Serializacja magazynów i moduł statku ---

/// Sprawdza, czy przedmiot może przetrwać zmianę w trwałym magazynie lub lodówce.
/proc/aquila_is_storage_item_allowed(obj/item/I)
	if(!istype(I) || QDELETED(I))
		return FALSE
	if(I.flags_1 & ADMIN_SPAWNED_1)
		return FALSE
	if(istype(I, /obj/item/aquila_specimen))
		return TRUE
	return aquila_is_satchel_item_allowed(I)

/// Serializuje pojedynczy dozwolony przedmiot z trwałej szafy lub lodówki.
/proc/aquila_serialize_storage_item(obj/item/I)
	if(!aquila_is_storage_item_allowed(I))
		return null
	if(istype(I, /obj/item/aquila_specimen))
		var/obj/item/aquila_specimen/SP = I
		return list(
			"kind" = "specimen",
			"title" = SP.specimen_title,
			"category" = SP.specimen_category,
			"notes" = SP.specimen_notes,
			"cataloger" = SP.cataloger_name,
			"round_id" = SP.cataloged_round_id,
			"color" = SP.specimen_color,
		)
	return aquila_serialize_satchel_item(I)

/// Odtwarza pojedynczy przedmiot z trwałego magazynu bezpośrednio pod adresem target_loc.
/proc/aquila_deserialize_storage_item(list/entry, atom/target_loc)
	if(!islist(entry) || !target_loc)
		return null

	var/obj/item/spawned
	switch(entry["kind"])
		if("specimen")
			var/obj/item/aquila_specimen/SP = new(target_loc)
			SP.specimen_title = istext(entry["title"]) && length(entry["title"]) ? entry["title"] : null
			SP.specimen_category = istext(entry["category"]) && length(entry["category"]) ? entry["category"] : "Ogólny"
			SP.specimen_notes = istext(entry["notes"]) ? copytext_char(entry["notes"], 1, AQUILA_SPECIMEN_MAX_NOTES_LEN + 1) : null
			SP.cataloger_name = istext(entry["cataloger"]) ? entry["cataloger"] : null
			SP.cataloged_round_id = entry["round_id"]
			SP.specimen_color = istext(entry["color"]) ? entry["color"] : null
			SP.apply_specimen_appearance()
			return SP
		if("paper")
			var/paper_path = istext(entry["path"]) ? text2path(entry["path"]) : /obj/item/paper
			if(!ispath(paper_path, /obj/item/paper) || !aquila_is_satchel_path_allowed(paper_path))
				paper_path = /obj/item/paper
			spawned = aquila_persistence_deserialize_paper(entry["paper"], target_loc, paper_path)
		if("photo")
			spawned = aquila_photo_spawn_entry(entry, target_loc)
		if("holochip")
			var/creds = isnum(entry["credits"]) ? clamp(round(entry["credits"]), 1, 500) : 0
			if(creds > 0)
				spawned = new /obj/item/holochip(target_loc, creds)
		if("cash")
			var/cash_path = istext(entry["path"]) ? text2path(entry["path"]) : null
			if(ispath(cash_path, /obj/item/stack/spacecash) && cash_path != /obj/item/stack/spacecash && aquila_is_satchel_path_allowed(cash_path))
				var/amt = isnum(entry["amount"]) ? clamp(round(entry["amount"]), 1, 5) : 1
				spawned = new cash_path(target_loc, amt, FALSE)
		if("item")
			var/item_path = istext(entry["path"]) ? text2path(entry["path"]) : null
			if(aquila_is_satchel_path_allowed(item_path) && item_path != /obj/item)
				spawned = new item_path(target_loc)
				if(istype(spawned, /obj/item/ammo_casing))
					var/obj/item/ammo_casing/casing = spawned
					QDEL_NULL(casing.BB)
					casing.update_icon()

	if(!istype(spawned) || QDELETED(spawned))
		return null
	return spawned

/datum/aquila_ship_persistence_module/storage
	id = "storage"
	priority = 60
	schema_version = 1

/**
 * Szafki i lodówki przechodzą tylko na okręcie zachowanym między rundami: trwała struktura wczytała zapis
 * (rounds > 0). Nowy okręt (pierwsza runda, wygrane „nowy statek”, zniszczenie, reset kampanii, zapis struktury
 * wyłączony albo uszkodzony) zaczyna z pustymi szafkami i lodówkami.
 */
/proc/aquila_storage_ship_kept()
	var/datum/ship_structure/structure = SSship_structure?.structure
	return istype(structure) && structure.rounds > 0

/datum/aquila_ship_persistence_module/storage/load_from_dir(ship_dir)
	if(!aquila_storage_ship_kept())
		return TRUE
	var/list/payload = aquila_persistence_read_json(get_save_path(ship_dir), schema_version)
	var/list/containers = islist(payload) ? payload["containers"] : null
	if(!islist(containers) || !length(containers))
		return TRUE

	var/loaded_containers = 0
	for(var/list/entry as anything in containers)
		if(loaded_containers >= AQUILA_MAX_PERSISTENT_CONTAINERS)
			break
		if(!islist(entry))
			continue
		var/turf/T = aquila_ship_turf_from_key(entry["turf"])
		if(!aquila_ship_is_valid_turf(T))
			continue

		var/kind = entry["kind"]
		var/list/item_entries = islist(entry["items"]) ? entry["items"] : list()
		switch(kind)
			if("smartfridge")
				var/obj/machinery/smartfridge/fridge = locate(/obj/machinery/smartfridge) in T
				if(!istype(fridge) || QDELETED(fridge) || !fridge.aquila_persist_contents || (fridge.machine_stat & BROKEN))
					continue
				var/limit = min(fridge.aquila_max_storage, AQUILA_STORAGE_MAX_ITEMS_HARD_CAP)
				var/loaded_here = 0
				var/atom/spawn_anchor = fridge.drop_location() || T
				for(var/list/item_entry as anything in item_entries)
					if(loaded_here >= limit || length(fridge.contents) >= fridge.max_n_of_items)
						break
					var/obj/item/spawned = aquila_deserialize_storage_item(item_entry, spawn_anchor)
					if(!istype(spawned))
						continue
					if(!fridge.accept_check(spawned))
						qdel(spawned)
						continue
					if(!fridge.load(spawned))
						qdel(spawned)
						continue
					loaded_here++
				fridge.update_icon()
				loaded_containers++

			if("closet")
				var/obj/structure/closet/C = locate(/obj/structure/closet) in T
				if(!istype(C))
					if(!entry["spawn_if_missing"] || !isfloorturf(T))
						continue
					var/closet_path = istext(entry["type"]) ? text2path(entry["type"]) : null
					if(!ispath(closet_path, /obj/structure/closet/aquila_persistent))
						closet_path = /obj/structure/closet/aquila_persistent
					C = new closet_path(T)
					if(QDELETED(C))
						continue
					if(isnum(entry["dir"]) && entry["dir"] > 0)
						C.setDir(entry["dir"])
					if(istext(entry["name"]) && length(entry["name"]))
						C.name = entry["name"]
				if(!C.aquila_persist_contents || C.broken)
					continue
				var/limit = min(C.aquila_max_storage, C.storage_capacity, AQUILA_STORAGE_MAX_ITEMS_HARD_CAP)
				var/loaded_here = length(C.contents)
				for(var/list/item_entry as anything in item_entries)
					if(loaded_here >= limit)
						break
					var/obj/item/spawned = aquila_deserialize_storage_item(item_entry, C)
					if(istype(spawned))
						loaded_here++
				loaded_containers++

	return TRUE

/datum/aquila_ship_persistence_module/storage/save_to_dir(ship_dir)
	// Bez trwałej struktury okręt i tak zacznie następną rundę od nowa, więc nie ma czego zapisywać
	if(!SSship_structure?.structure)
		return TRUE
	var/list/containers = list()
	for(var/turf/T as anything in aquila_ship_get_turfs())
		if(length(containers) >= AQUILA_MAX_PERSISTENT_CONTAINERS)
			break
		if(!aquila_ship_is_valid_turf(T))
			continue
		var/key = aquila_ship_turf_key(T)
		if(!key)
			continue

		var/obj/machinery/smartfridge/fridge = locate(/obj/machinery/smartfridge) in T
		if(istype(fridge) && !QDELETED(fridge) && fridge.loc == T && fridge.aquila_persist_contents && fridge.anchored && !(fridge.machine_stat & BROKEN))
			var/list/saved_fridge_items = list()
			var/limit = min(fridge.aquila_max_storage, AQUILA_STORAGE_MAX_ITEMS_HARD_CAP)
			for(var/obj/item/I in fridge.contents)
				if(length(saved_fridge_items) >= limit)
					break
				if(length(fridge.component_parts) && (I in fridge.component_parts))
					continue
				if(!fridge.accept_check(I))
					continue
				var/list/serialized = aquila_serialize_storage_item(I)
				if(!islist(serialized))
					continue
				if(fridge.aquila_go_missing_chance > 0 && prob(fridge.aquila_go_missing_chance))
					continue
				saved_fridge_items += list(serialized)
			if(length(saved_fridge_items))
				containers += list(list(
					"kind" = "smartfridge",
					"turf" = key,
					"items" = saved_fridge_items,
				))
				if(length(containers) >= AQUILA_MAX_PERSISTENT_CONTAINERS)
					break

		var/obj/structure/closet/C = locate(/obj/structure/closet) in T
		if(istype(C) && !QDELETED(C) && C.loc == T && C.aquila_persist_contents && !C.broken)
			var/list/saved_closet_items = list()
			var/limit = min(C.aquila_max_storage, C.storage_capacity, AQUILA_STORAGE_MAX_ITEMS_HARD_CAP)
			for(var/obj/item/I in C.contents)
				if(length(saved_closet_items) >= limit)
					break
				var/list/serialized = aquila_serialize_storage_item(I)
				if(!islist(serialized))
					continue
				if(C.aquila_go_missing_chance > 0 && prob(C.aquila_go_missing_chance))
					continue
				saved_closet_items += list(serialized)
			var/is_dedicated = istype(C, /obj/structure/closet/aquila_persistent)
			if(length(saved_closet_items) || is_dedicated)
				containers += list(list(
					"kind" = "closet",
					"turf" = key,
					"type" = "[C.type]",
					"name" = C.name,
					"dir" = C.dir,
					"spawn_if_missing" = is_dedicated,
					"items" = saved_closet_items,
				))

	return aquila_persistence_write_json(get_save_path(ship_dir), list("containers" = containers), schema_version)

#undef AQUILA_MAX_PERSISTENT_CONTAINERS
#undef AQUILA_STORAGE_MAX_ITEMS_HARD_CAP
#undef AQUILA_SPECIMEN_MAX_NOTES_LEN

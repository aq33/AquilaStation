/*
 * #13: Zakopywane pod podłogą skrytki przemytników (/obj/item/storage/backpack/satchel/flat).
 * Losuje do 3 skrytek z puli graczy na danej mapie dopiero po uzbieraniu co najmniej 10 wpisów
 * i przestrzega twardej czarnej listy zakazanych przedmiotów.
 */

#define AQUILA_SECRET_SATCHEL_MIN_POOL 10
#define AQUILA_SECRET_SATCHEL_MAX_POOL 100
#define AQUILA_SECRET_SATCHEL_SPAWN_COUNT 10
#define AQUILA_SECRET_SATCHEL_MAX_PERSISTED_PER_ROUND 3
#define AQUILA_SECRET_SATCHEL_MAX_ITEMS 5
#define AQUILA_SECRET_SATCHEL_MAX_HOLOCHIP_CREDITS 500
#define AQUILA_SECRET_SATCHEL_MAX_CASH_STACK 5

GLOBAL_LIST_EMPTY(aquila_flat_satchels)

/// Twarda czarna lista przedmiotów niedopuszczalnych w trwałych skrytkach przemytników.
GLOBAL_LIST_INIT(aquila_secret_satchel_blacklist, typecacheof(list(
	/obj/item/storage,
	/obj/item/card/id,
	/obj/item/key,
	/obj/item/encryptionkey,
	/obj/item/stack/telecrystal,
	/obj/item/grenade,
	/obj/item/transfer_valve,
	/obj/item/assembly/igniter,
	/obj/item/organ,
	/obj/item/bodypart,
	/obj/item/reagent_containers/pill,
	/obj/item/reagent_containers/syringe,
	/obj/item/reagent_containers/hypospray,
)))

/obj/item/storage/backpack/satchel/flat
	var/aquila_player_hidden = FALSE
	/// Skrytka rozstawiona losowo na starcie zmiany: jej łup nigdy nie trafia do puli graczy, nawet po ponownym zakryciu.
	var/aquila_default_loot = FALSE

/obj/item/storage/backpack/satchel/flat/Initialize(mapload)
	. = ..()
	GLOB.aquila_flat_satchels |= src

/obj/item/storage/backpack/satchel/flat/Destroy()
	GLOB.aquila_flat_satchels -= src
	return ..()

/obj/item/storage/backpack/satchel/flat/hide(intact)
	. = ..()
	if(intact)
		if(SSticker && SSticker.current_state >= GAME_STATE_PLAYING)
			aquila_player_hidden = TRUE
	else
		aquila_player_hidden = FALSE

/// Oznacza torbę jako ukrytą przez gracza w tej zmianie.
/obj/item/storage/backpack/satchel/flat/proc/mark_player_hidden()
	aquila_player_hidden = TRUE

/// Sprawdza, czy konkretna instancja przedmiotu może trafić do trwałej skrytki pod podłogą.
/proc/aquila_is_satchel_item_allowed(obj/item/I)
	if(!istype(I) || QDELETED(I))
		return FALSE
	if(I.flags_1 & ADMIN_SPAWNED_1)
		return FALSE
	if(aquila_is_trophy_blacklisted(I))
		return FALSE
	if(is_type_in_typecache(I, GLOB.aquila_secret_satchel_blacklist))
		return FALSE
	if(istype(I, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/C = I
		if(C.BB)
			return FALSE
	return TRUE

/// Pełny magazynek: tyle żywych naboi, ile dostaje nowy egzemplarz tego typu.
/proc/aquila_persistence_ammo_box_full(obj/item/ammo_box/box)
	if(!istype(box))
		return TRUE
	var/live = 0
	for(var/obj/item/ammo_casing/casing in box.stored_ammo)
		if(casing.BB)
			live++
	return live >= (box.start_empty ? 0 : box.max_ammo)

/**
 * Wpis "item" zapisuje tylko typ, więc odtworzony przedmiot jest nowy. Przepuszczamy tylko przedmioty,
 * które wyglądają jak nowe: pojemnik z domyślnymi odczynnikami, pełny magazynek, naładowane ogniwo.
 * Inaczej pusta butelka czy rozładowane ogniwo wracałyby w kolejnej zmianie pełne.
 */
/proc/aquila_persistence_item_like_new(obj/item/I)
	if(istype(I, /obj/item/reagent_containers))
		var/obj/item/reagent_containers/RC = I
		var/list/defaults = RC.list_reagents || list()
		var/list/present = RC.reagents ? RC.reagents.reagent_list : list()
		if(length(present) != length(defaults))
			return FALSE
		for(var/datum/reagent/R as anything in present)
			if(!(R.type in defaults) || abs(R.volume - defaults[R.type]) > 0.1)
				return FALSE
	if(istype(I, /obj/item/ammo_box) && !aquila_persistence_ammo_box_full(I))
		return FALSE
	if(istype(I, /obj/item/stock_parts/cell))
		var/obj/item/stock_parts/cell/cell = I
		if(cell.charge < cell.maxcharge)
			return FALSE
	if(istype(I, /obj/item/gun/energy))
		var/obj/item/gun/energy/energy_gun = I
		if(!energy_gun.cell || energy_gun.cell.charge < energy_gun.cell.maxcharge)
			return FALSE
	if(istype(I, /obj/item/gun/ballistic))
		var/obj/item/gun/ballistic/ballistic_gun = I
		if(!ballistic_gun.magazine || !aquila_persistence_ammo_box_full(ballistic_gun.magazine))
			return FALSE
	return TRUE

/// Sprawdza, czy wskazana ścieżka typu przedmiotu jest dozwolona w trwałej skrytce.
/proc/aquila_is_satchel_path_allowed(path)
	if(!ispath(path, /obj/item))
		return FALSE
	if(aquila_is_trophy_path_blacklisted(path))
		return FALSE
	if(is_type_in_typecache(path, GLOB.aquila_secret_satchel_blacklist))
		return FALSE
	return TRUE

/// Serializuje pojedynczy przedmiot ze skrytki przemytnika albo zwraca null, gdy jest zablokowany.
/proc/aquila_serialize_satchel_item(obj/item/I)
	if(!aquila_is_satchel_item_allowed(I))
		return null
	if(istype(I, /obj/item/paper))
		var/list/p_data = aquila_persistence_serialize_paper(I)
		if(!islist(p_data))
			return null
		return list(
			"kind" = "paper",
			"path" = "[I.type]",
			"paper" = p_data,
		)
	if(istype(I, /obj/item/photo))
		var/obj/item/photo/PH = I
		if(!istype(PH.picture))
			return null
		var/pid = aquila_persistence_save_picture(PH.picture)
		if(!pid)
			return null
		return list(
			"kind" = "photo",
			"photo_id" = pid,
			"scribble" = PH.scribble,
			"name" = PH.name,
		)
	if(istype(I, /obj/item/holochip))
		var/obj/item/holochip/HC = I
		if(!isnum(HC.credits) || HC.credits <= 0)
			return null
		return list(
			"kind" = "holochip",
			"credits" = min(round(HC.credits), AQUILA_SECRET_SATCHEL_MAX_HOLOCHIP_CREDITS),
		)
	if(istype(I, /obj/item/stack/spacecash))
		var/obj/item/stack/spacecash/SC = I
		if(SC.type == /obj/item/stack/spacecash)
			return null
		return list(
			"kind" = "cash",
			"path" = "[SC.type]",
			"amount" = clamp(round(SC.amount), 1, AQUILA_SECRET_SATCHEL_MAX_CASH_STACK),
		)
	if(istype(I, /obj/item/stack))
		var/obj/item/stack/ST = I
		return list(
			"kind" = "item",
			"path" = "[I.type]",
			"amount" = max(1, round(ST.amount)),
		)
	if(!aquila_persistence_item_like_new(I))
		return null
	return list(
		"kind" = "item",
		"path" = "[I.type]",
	)

/// Tworzy przedmiot z wpisu "item": stos dostaje zapisaną ilość (nie domyślną), łuska jest pusta.
/proc/aquila_persistence_spawn_item_entry(list/entry, atom/target_loc)
	var/item_path = istext(entry["path"]) ? text2path(entry["path"]) : null
	if(!aquila_is_satchel_path_allowed(item_path) || item_path == /obj/item)
		return null
	var/obj/item/spawned
	if(ispath(item_path, /obj/item/stack))
		var/obj/item/stack/stack_path = item_path
		var/amount = isnum(entry["amount"]) ? round(entry["amount"]) : initial(stack_path.amount)
		amount = clamp(amount, 1, initial(stack_path.max_amount))
		spawned = new item_path(target_loc, amount, FALSE)
	else
		spawned = new item_path(target_loc)
	if(istype(spawned, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/C = spawned
		QDEL_NULL(C.BB)
		C.update_icon()
	return spawned

/// Odtwarza przedmiot z wpisu JSON i próbuje włożyć go do skrytki. Zwraca odtworzony przedmiot albo null.
/proc/aquila_deserialize_satchel_item(list/entry, obj/item/storage/backpack/satchel/flat/S)
	if(!islist(entry) || !istype(S))
		return null
	var/obj/item/spawned
	switch(entry["kind"])
		if("paper")
			var/paper_path = istext(entry["path"]) ? text2path(entry["path"]) : /obj/item/paper
			if(!ispath(paper_path, /obj/item/paper) || !aquila_is_satchel_path_allowed(paper_path))
				paper_path = /obj/item/paper
			spawned = aquila_persistence_deserialize_paper(entry["paper"], null, paper_path)
		if("photo")
			spawned = aquila_photo_spawn_entry(entry)
		if("holochip")
			var/creds = isnum(entry["credits"]) ? clamp(round(entry["credits"]), 1, AQUILA_SECRET_SATCHEL_MAX_HOLOCHIP_CREDITS) : 0
			if(creds > 0)
				spawned = new /obj/item/holochip(null, creds)
		if("cash")
			var/cash_path = istext(entry["path"]) ? text2path(entry["path"]) : null
			if(ispath(cash_path, /obj/item/stack/spacecash) && cash_path != /obj/item/stack/spacecash && aquila_is_satchel_path_allowed(cash_path))
				var/amt = isnum(entry["amount"]) ? clamp(round(entry["amount"]), 1, AQUILA_SECRET_SATCHEL_MAX_CASH_STACK) : 1
				spawned = new cash_path(null, amt, FALSE)
		if("item")
			spawned = aquila_persistence_spawn_item_entry(entry, null)

	if(!istype(spawned) || QDELETED(spawned))
		return null
	if(!SEND_SIGNAL(S, COMSIG_TRY_STORAGE_INSERT, spawned, null, TRUE, TRUE))
		qdel(spawned)
		return null
	return spawned

/// Rozmieszcza domyślne losowe skrytki pod podłogą statku (gdy brak pełnej puli >= 10).
/proc/aquila_place_default_satchels(amount = AQUILA_SECRET_SATCHEL_SPAWN_COUNT, list/suitable_turfs)
	if(amount <= 0)
		return 0
	var/list/turfs = islist(suitable_turfs) ? suitable_turfs : find_satchel_suitable_turfs()
	var/placed = 0
	while(length(turfs) && amount > 0)
		var/turf/T = pick_n_take(turfs)
		var/obj/item/storage/backpack/satchel/flat/S = new(T)
		S.aquila_default_loot = TRUE
		S.hide(intact = TRUE)
		S.aquila_player_hidden = FALSE
		amount--
		placed++
	return placed

// Wstrzymujemy domyślne place_satchels() z SSminor_mapping, by SSaquila_ship_persistence mogło działać po odbudowie pokładów statku.
/datum/controller/subsystem/minor_mapping/place_satchels(amount = 10)
	if(CONFIG_GET(flag/aquila_ship_persistence))
		return
	return ..()

/datum/aquila_ship_persistence_module/secret_satchels
	id = "secret_satchels"
	priority = 50
	schema_version = 1

/datum/aquila_ship_persistence_module/secret_satchels/load_from_dir(ship_dir)
	var/list/payload = aquila_persistence_read_json(get_save_path(ship_dir), schema_version)
	var/list/raw_satchels = islist(payload) ? payload["satchels"] : null
	var/list/pool = islist(raw_satchels) ? raw_satchels.Copy() : list()
	var/initial_pool_len = length(pool)
	var/list/suitable_turfs = find_satchel_suitable_turfs()
	var/spawned_persisted = 0
	var/list/spawned_satchels = list()

	if(length(pool) >= AQUILA_SECRET_SATCHEL_MIN_POOL)
		var/attempts = 0
		while(spawned_persisted < AQUILA_SECRET_SATCHEL_MAX_PERSISTED_PER_ROUND && length(pool) && attempts < AQUILA_SECRET_SATCHEL_MAX_POOL)
			attempts++
			var/list/entry = pick_n_take(pool)
			if(!islist(entry) || !islist(entry["items"]) || !length(entry["items"]))
				continue

			var/turf/T = aquila_ship_turf_from_key(entry["turf"])
			if(!istype(T) || !isfloorturf(T) || isplatingturf(T) || !aquila_ship_is_valid_turf(T))
				if(!length(suitable_turfs))
					continue
				T = pick_n_take(suitable_turfs)
			else
				suitable_turfs -= T

			var/obj/item/storage/backpack/satchel/flat/empty/S = new(T)
			if(QDELETED(S))
				continue

			var/restored_items = 0
			for(var/list/item_entry as anything in entry["items"])
				if(restored_items >= AQUILA_SECRET_SATCHEL_MAX_ITEMS)
					break
				if(aquila_deserialize_satchel_item(item_entry, S))
					restored_items++

			if(!restored_items)
				qdel(S)
				continue

			S.hide(intact = TRUE)
			S.aquila_player_hidden = FALSE
			spawned_persisted++
			spawned_satchels += S

		if(!CONFIG_GET(flag/aquila_persistence_non_canon) && (spawned_persisted > 0 || length(pool) != initial_pool_len))
			// Bez zapisanej mniejszej puli te same skrytki wróciłyby w następnej rundzie drugi raz
			if(!aquila_persistence_write_json(get_save_path(ship_dir), list("satchels" = pool), schema_version))
				log_world("Aquila persistence: failed to save the satchel pool after drawing, restored satchels rolled back.")
				for(var/obj/item/storage/backpack/satchel/flat/S as anything in spawned_satchels)
					qdel(S)
				spawned_persisted = 0

	aquila_place_default_satchels(max(0, AQUILA_SECRET_SATCHEL_SPAWN_COUNT - spawned_persisted), suitable_turfs)
	return TRUE

/datum/aquila_ship_persistence_module/secret_satchels/save_to_dir(ship_dir)
	var/list/existing = aquila_persistence_read_json(get_save_path(ship_dir), schema_version, quarantine_on_error = FALSE)
	var/list/raw_satchels = islist(existing) ? existing["satchels"] : null
	var/list/pool = islist(raw_satchels) ? raw_satchels.Copy() : list()

	for(var/obj/item/storage/backpack/satchel/flat/S as anything in GLOB.aquila_flat_satchels)
		if(QDELETED(S) || S.aquila_default_loot || !S.aquila_player_hidden || !S.anchored || S.invisibility != INVISIBILITY_OBSERVER)
			continue
		if(!isturf(S.loc) || !isfloorturf(S.loc) || isplatingturf(S.loc) || !aquila_ship_is_valid_turf(S.loc))
			continue
		var/key = aquila_ship_turf_key(S.loc)
		if(!key)
			continue

		var/list/saved_items = list()
		for(var/obj/item/I in S.contents)
			if(length(saved_items) >= AQUILA_SECRET_SATCHEL_MAX_ITEMS)
				break
			var/list/serialized = aquila_serialize_satchel_item(I)
			if(islist(serialized))
				saved_items += list(serialized)

		if(!length(saved_items))
			continue

		pool += list(list(
			"turf" = key,
			"items" = saved_items,
			"round_id" = GLOB.round_id,
		))

	if(length(pool) > AQUILA_SECRET_SATCHEL_MAX_POOL)
		pool.Cut(1, length(pool) - AQUILA_SECRET_SATCHEL_MAX_POOL + 1)

	return aquila_persistence_write_json(get_save_path(ship_dir), list("satchels" = pool), schema_version)

#undef AQUILA_SECRET_SATCHEL_MIN_POOL
#undef AQUILA_SECRET_SATCHEL_MAX_POOL
#undef AQUILA_SECRET_SATCHEL_SPAWN_COUNT
#undef AQUILA_SECRET_SATCHEL_MAX_PERSISTED_PER_ROUND
#undef AQUILA_SECRET_SATCHEL_MAX_ITEMS
#undef AQUILA_SECRET_SATCHEL_MAX_HOLOCHIP_CREDITS
#undef AQUILA_SECRET_SATCHEL_MAX_CASH_STACK

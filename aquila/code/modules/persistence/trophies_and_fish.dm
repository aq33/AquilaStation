/*
 * #14: Zabezpieczenie gablot trofeów przed duplikacją sprzętu bojowego, metryki złowionych ryb
 * (rozmiar, waga, wędkarz), deski trofeów wędkarskich oraz osobisty Fish-dex w SQL/JSON.
 */

#define AQUILA_TROPHY_ITEMS_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]trophy_items.json"
#define AQUILA_TROPHY_FISHES_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]trophy_fishes.json"
#define AQUILA_FISH_PROGRESS_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]fish_progress.json"
#define AQUILA_MAX_TROPHY_FISHES 50

GLOBAL_LIST_EMPTY(aquila_fish_mounts)
GLOBAL_LIST_EMPTY(aquila_saved_trophy_fishes)
GLOBAL_VAR_INIT(aquila_fish_progress_table_ready, FALSE)

// --- 1. Utwardzenie gabloty trofeów ---

GLOBAL_LIST_INIT(aquila_trophy_blacklist, typecacheof(list(
	/obj/item/gun,
	/obj/item/grenade,
	/obj/item/implant,
	/obj/item/storage/backpack/holding,
	/obj/item/uplink,
	/obj/item/card/emag,
	/obj/item/melee/transforming/energy,
	/obj/item/energy_katana,
	/obj/item/shield,
	/obj/item/clothing/suit/space/hardsuit,
	/obj/item/assembly/signaler/anomaly,
	/obj/item/slime_extract,
	/obj/item/disk/nuclear,
	/obj/item/pinpointer/nuke,
	/obj/item/showpiece_dummy,
)))

/// Sprawdza, czy przedmiot (lub jego zawartość) jest zablokowany przed zapisem jako trofeum.
/proc/aquila_is_trophy_blacklisted(obj/item/W)
	if(!istype(W))
		return TRUE
	if(is_type_in_typecache(W, GLOB.blacklisted_cargo_types) || is_type_in_typecache(W, GLOB.aquila_trophy_blacklist))
		return TRUE
	for(var/atom/contained as anything in W.GetAllContents())
		if(contained == W)
			continue
		if(is_type_in_typecache(contained, GLOB.blacklisted_cargo_types) || is_type_in_typecache(contained, GLOB.aquila_trophy_blacklist))
			return TRUE
	return FALSE

/proc/aquila_is_trophy_path_blacklisted(path)
	if(!ispath(path))
		return TRUE
	return is_type_in_typecache(path, GLOB.blacklisted_cargo_types) || is_type_in_typecache(path, GLOB.aquila_trophy_blacklist)

/obj/structure/displaycase/trophy/attackby(obj/item/W, mob/living/user, params)
	if(!user.combat_mode && user.Adjacent(src) && W.tool_behaviour != TOOL_WELDER && !user.is_holding_item_of_type(/obj/item/key/displaycase) && !is_locked && added_roundstart)
		if(aquila_is_trophy_blacklisted(W))
			to_chat(user, "<span class='warning'>Gablota odrzuca [W]!</span>")
			return
	return ..()

/datum/controller/subsystem/persistence/SaveTrophy(obj/structure/displaycase/trophy/T)
	if(!T?.showpiece || aquila_is_trophy_blacklisted(T.showpiece))
		return
	return ..()

/datum/controller/subsystem/persistence/LoadTrophies()
	var/list/loaded = aquila_persistence_read_json(AQUILA_TROPHY_ITEMS_FILE, 1)
	var/migrated_sav = FALSE
	if(!islist(loaded))
		if(fexists("data/npc_saves/TrophyItems.json"))
			try
				var/list/legacy_json = json_decode(rustg_file_read("data/npc_saves/TrophyItems.json"))
				if(islist(legacy_json) && islist(legacy_json["data"]))
					loaded = legacy_json["data"]
			catch
				loaded = null
		else if(fexists("data/npc_saves/TrophyItems.sav"))
			try
				var/savefile/S = new /savefile("data/npc_saves/TrophyItems.sav")
				var/saved_json
				S >> saved_json
				if(saved_json)
					loaded = json_decode(saved_json)
				migrated_sav = islist(loaded)
			catch
				loaded = null

	if(!islist(loaded))
		return
	saved_trophies = list()
	for(var/list/entry as anything in loaded)
		if(!islist(entry))
			continue
		var/trophy_path = text2path(entry["path"])
		if(!trophy_path || aquila_is_trophy_path_blacklisted(trophy_path))
			continue
		saved_trophies += list(entry)
	// Stary .sav kasujemy dopiero, gdy jego treść leży już w nowym pliku. Runda niekanoniczna albo padnięcie serwera
	// przed końcem rundy nie może zgubić trofeów
	if(migrated_sav && !CONFIG_GET(flag/aquila_persistence_non_canon) && aquila_persistence_write_json(AQUILA_TROPHY_ITEMS_FILE, saved_trophies, 1))
		fdel("data/npc_saves/TrophyItems.sav")
	SetUpTrophies(saved_trophies.Copy())

/datum/controller/subsystem/persistence/CollectTrophies()
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return
	saved_trophies = remove_duplicate_trophies(saved_trophies)
	aquila_persistence_write_json(AQUILA_TROPHY_ITEMS_FILE, saved_trophies, 1)

// --- 2. Metryki złowionych ryb (rozmiar w cm, waga w g, wędkarz) ---

/datum/aquarium_behaviour/fish
	/// Przeciętna długość gatunku w cm
	var/average_size = 30
	/// Przeciętna waga gatunku w gramach
	var/average_weight = 500

/datum/aquarium_behaviour/fish/goldfish
	average_size = 12
	average_weight = 90

/datum/aquarium_behaviour/fish/angelfish
	average_size = 15
	average_weight = 140

/datum/aquarium_behaviour/fish/guppy
	average_size = 6
	average_weight = 15

/datum/aquarium_behaviour/fish/plasmatetra
	average_size = 9
	average_weight = 35

/datum/aquarium_behaviour/fish/catfish
	average_size = 45
	average_weight = 1800

/datum/aquarium_behaviour/fish/spacecarp
	average_size = 85
	average_weight = 9500

/datum/aquarium_behaviour/fish/clownfish
	average_size = 11
	average_weight = 80

/datum/aquarium_behaviour/fish/cardinal
	average_size = 8
	average_weight = 40

/datum/aquarium_behaviour/fish/greenchromis
	average_size = 10
	average_weight = 65

/datum/aquarium_behaviour/fish/firefish
	average_size = 12
	average_weight = 75

/datum/aquarium_behaviour/fish/pufferfish
	average_size = 24
	average_weight = 950

/datum/aquarium_behaviour/fish/lanternfish
	average_size = 22
	average_weight = 420

/datum/aquarium_behaviour/fish/dwarf_moonfish
	average_size = 48
	average_weight = 3200

/datum/aquarium_behaviour/fish/gunner_jellyfish
	average_size = 35
	average_weight = 1400

/datum/aquarium_behaviour/fish/needlefish
	average_size = 18
	average_weight = 110

/datum/aquarium_behaviour/fish/armorfish
	average_size = 28
	average_weight = 1150

/datum/aquarium_behaviour/fish/planet/perch
	average_size = 32
	average_weight = 650

/datum/aquarium_behaviour/fish/planet/arctic_char
	average_size = 52
	average_weight = 2400

/datum/aquarium_behaviour/fish/planet/sockeye
	average_size = 64
	average_weight = 3400

/datum/aquarium_behaviour/fish/planet/plaice
	average_size = 38
	average_weight = 900

/datum/aquarium_behaviour/fish/planet/stingray
	average_size = 95
	average_weight = 12500

/datum/aquarium_behaviour/fish/planet/squid
	average_size = 58
	average_weight = 2800

/datum/aquarium_behaviour/fish/planet/monkfish
	average_size = 78
	average_weight = 8200

/datum/aquarium_behaviour/fish/planet/crab
	average_size = 22
	average_weight = 1100

/datum/aquarium_behaviour/fish/planet/lavaloop
	average_size = 44
	average_weight = 2600

/obj/item/fish
	var/fish_behaviour_type
	var/fish_size = 0
	var/fish_weight = 0
	var/caught_by
	var/caught_by_ckey
	var/caught_round_id

/// Formatuje wagę w gramach na czytelny opis g / kg.
/proc/aquila_fish_format_weight(weight_g)
	if(!isnum(weight_g) || weight_g <= 0)
		return "0 g"
	if(weight_g >= 1000)
		return "[round(weight_g / 1000, 0.01)] kg"
	return "[round(weight_g)] g"

/// Losuje skorelowany rozmiar i wagę złowionej ryby (5% szans na okaz trofealny) bez zmiany jej name.
/proc/aquila_fish_roll_metrics(obj/item/fish/F, behaviour_type, mob/fisherman)
	if(!istype(F))
		return FALSE
	var/datum/aquarium_behaviour/fish/fish_beh = ispath(behaviour_type, /datum/aquarium_behaviour/fish) ? behaviour_type : null
	var/base_size = fish_beh ? initial(fish_beh.average_size) : 30
	var/base_weight = fish_beh ? initial(fish_beh.average_weight) : 500

	var/scale = prob(5) ? (rand(175, 225) * 0.01) : (rand(60, 175) * 0.01)
	var/weight_jitter = rand(90, 112) * 0.01

	F.fish_behaviour_type = fish_beh
	F.fish_size = max(1, round(base_size * scale))
	F.fish_weight = max(1, round(base_weight * (scale ** 1.45) * weight_jitter))
	F.caught_round_id = GLOB.round_id
	if(ismob(fisherman))
		F.caught_by = fisherman.real_name || fisherman.name
		F.caught_by_ckey = fisherman.ckey
	return TRUE

/obj/item/fish/examine(mob/user)
	. = ..()
	if(fish_size > 0 || fish_weight > 0)
		. += "<span class='notice'>Wymiary: <b>[fish_size] cm</b>, waga: <b>[aquila_fish_format_weight(fish_weight)]</b>.</span>"
	if(caught_by)
		. += "<span class='notice'>Złowiona przez: <b>[caught_by]</b>.</span>"

// --- 3. Deska trofeów wędkarskich (/obj/item/wallframe/fish_mount & /obj/structure/fish_mount) ---

/obj/item/wallframe/fish_mount
	name = "deska na trofeum wędkarskie"
	desc = "Drewniana deska ścienna z tabliczką do zamontowania rekordowej ryby."
	icon = 'icons/obj/decals.dmi'
	icon_state = "frame-empty"
	custom_materials = list(/datum/material/wood = 2000)
	flags_1 = 0
	result_path = /obj/structure/fish_mount

/datum/crafting_recipe/fish_mount
	name = "deska na trofeum wędkarskie"
	result = /obj/item/wallframe/fish_mount
	time = 20
	reqs = list(/obj/item/stack/sheet/mineral/wood = 2)
	category = CAT_MISC

/obj/structure/fish_mount
	name = "deska trofeów wędkarskich"
	desc = "Pusta drewniana deska na ścianę. Użyj na niej ryby, aby zachować okaz jako pamiątkę."
	icon = 'icons/obj/decals.dmi'
	icon_state = "frame-empty"
	anchored = TRUE
	opacity = 0
	density = FALSE
	layer = ABOVE_WINDOW_LAYER
	custom_materials = list(/datum/material/wood = 2000)
	var/persistence_id
	var/mounted_fish_type
	var/mounted_fish_name
	var/mounted_fish_icon
	var/mounted_fish_icon_state
	var/mounted_fish_color
	var/mounted_size = 0
	var/mounted_weight = 0
	var/mounted_angler
	var/mounted_round_id
	var/added_roundstart = FALSE
	var/can_decon = TRUE

/obj/structure/fish_mount/Initialize(mapload, dir, building)
	. = ..()
	if(dir)
		setDir(dir)
	if(building)
		pixel_x = (dir & 3) ? 0 : (dir == 4 ? -30 : 30)
		pixel_y = (dir & 3) ? (dir == 1 ? -30 : 30) : 0

/obj/structure/fish_mount/persistent
	persistence_id = "default"

/obj/structure/fish_mount/persistent/Initialize(mapload, dir, building)
	. = ..()
	GLOB.aquila_fish_mounts += src

/obj/structure/fish_mount/persistent/Destroy()
	GLOB.aquila_fish_mounts -= src
	return ..()

/obj/structure/fish_mount/update_overlays()
	. = ..()
	if(!mounted_fish_name || !mounted_fish_icon || !mounted_fish_icon_state)
		return
	var/mutable_appearance/fish_overlay = mutable_appearance(mounted_fish_icon, mounted_fish_icon_state)
	if(mounted_fish_color)
		fish_overlay.color = mounted_fish_color
	fish_overlay.pixel_y = 2
	. += fish_overlay

/obj/structure/fish_mount/proc/mount_fish(obj/item/fish/F, mob/living/user)
	if(!istype(F))
		return FALSE
	if(!F.fish_size)
		aquila_fish_roll_metrics(F, F.fish_behaviour_type, user)

	var/datum/aquarium_behaviour/fish/beh_type = ispath(F.fish_behaviour_type, /datum/aquarium_behaviour/fish) ? F.fish_behaviour_type : null
	mounted_fish_type = beh_type ? "[beh_type]" : null
	mounted_fish_name = F.name
	mounted_fish_icon = beh_type ? initial(beh_type.icon) : F.icon
	mounted_fish_icon_state = beh_type ? initial(beh_type.icon_state) : F.icon_state
	mounted_fish_color = beh_type ? initial(beh_type.color) : null
	mounted_size = F.fish_size
	mounted_weight = F.fish_weight
	mounted_angler = F.caught_by || user?.real_name || user?.name || "Nieznany wędkarz"
	mounted_round_id = F.caught_round_id || GLOB.round_id
	added_roundstart = FALSE
	name = "trofeum wędkarskie: [mounted_fish_name]"
	desc = "Wypchany okaz wystawowy ([mounted_fish_name])."
	update_icon()

	GLOB.aquila_saved_trophy_fishes += list(list(
		"persistence_id" = persistence_id,
		"fish_type" = mounted_fish_type,
		"name" = mounted_fish_name,
		"size" = mounted_size,
		"weight" = mounted_weight,
		"angler" = mounted_angler,
		"round_id" = mounted_round_id,
	))
	qdel(F)
	return TRUE

/obj/structure/fish_mount/proc/apply_trophy_record(list/record)
	if(!islist(record))
		return FALSE
	var/beh_path = text2path(record["fish_type"])
	if(!ispath(beh_path, /datum/aquarium_behaviour/fish))
		return FALSE
	var/datum/aquarium_behaviour/fish/fish_beh = beh_path
	mounted_fish_type = "[beh_path]"
	mounted_fish_name = record["name"] || initial(fish_beh.name)
	mounted_fish_icon = initial(fish_beh.icon)
	mounted_fish_icon_state = initial(fish_beh.icon_state)
	mounted_fish_color = initial(fish_beh.color)
	mounted_size = isnum(record["size"]) ? record["size"] : initial(fish_beh.average_size)
	mounted_weight = isnum(record["weight"]) ? record["weight"] : initial(fish_beh.average_weight)
	mounted_angler = record["angler"] || "Dawny wędkarz"
	mounted_round_id = record["round_id"]
	added_roundstart = TRUE
	name = "trofeum wędkarskie: [mounted_fish_name]"
	desc = "Wypchany okaz pamiątkowy ([mounted_fish_name])."
	update_icon()
	return TRUE

/obj/structure/fish_mount/attackby(obj/item/W, mob/living/user, params)
	if(can_decon && (W.tool_behaviour == TOOL_SCREWDRIVER || W.tool_behaviour == TOOL_WRENCH))
		if(mounted_fish_name && added_roundstart)
			to_chat(user, "<span class='warning'>Tabliczka muzealna jest przytwierdzona na stałe.</span>")
			return
		to_chat(user, "<span class='notice'>Zaczynasz odkręcać [name]...</span>")
		if(W.use_tool(src, user, 30, volume = 50))
			playsound(loc, 'sound/items/deconstruct.ogg', 50, 1)
			to_chat(user, "<span class='notice'>Odkręcasz [name].</span>")
			new /obj/item/wallframe/fish_mount(drop_location())
			qdel(src)
		return

	if(istype(W, /obj/item/fish))
		if(mounted_fish_name)
			to_chat(user, "<span class='warning'>Na tej desce wisi już trofeum!</span>")
			return
		if(!user.transferItemToLoc(W, src))
			return
		var/fish_label = W.name
		mount_fish(W, user)
		to_chat(user, "<span class='notice'>Montujesz okaz ([fish_label]) na desce trofeów.</span>")
		return TRUE
	return ..()

/obj/structure/fish_mount/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(. || mounted_fish_name || !length(GLOB.aquila_saved_trophy_fishes))
		return
	INVOKE_ASYNC(src, PROC_REF(choose_archive_record), user)
	return TRUE

/// Pusta deska może pokazać rekord z archiwum wędkarzy z poprzednich zmian (tabliczka muzealna, na stałe).
/obj/structure/fish_mount/proc/choose_archive_record(mob/user)
	if(!istype(user) || mounted_fish_name)
		return FALSE
	var/list/choices = list()
	for(var/list/record as anything in GLOB.aquila_saved_trophy_fishes)
		if(!islist(record) || !istext(record["fish_type"]))
			continue
		var/label = "[record["name"] || "ryba"]: [record["size"] || "?"] cm, [aquila_fish_format_weight(record["weight"] || 0)] ([record["angler"] || "Dawny wędkarz"])"
		if(!(label in choices))
			choices[label] = record
	if(!length(choices))
		return FALSE
	var/picked = tgui_input_list(user, "Który rekordowy okaz z archiwum wywiesić? Tabliczka muzealna zostaje na stałe.", "Deska trofeów", choices)
	if(!picked || QDELETED(src) || mounted_fish_name || !user.canUseTopic(src, BE_CLOSE))
		return FALSE
	if(!apply_trophy_record(choices[picked]))
		return FALSE
	to_chat(user, "<span class='notice'>Wywieszasz na desce rekordowy okaz z archiwum: [mounted_fish_name].</span>")
	return TRUE

/obj/structure/fish_mount/examine(mob/user)
	. = ..()
	if(!mounted_fish_name && length(GLOB.aquila_saved_trophy_fishes))
		. += "<span class='notice'>Kliknij pustą deskę, aby wywiesić rekordowy okaz z archiwum poprzednich zmian.</span>"
	if(mounted_fish_name)
		. += "<span class='notice'>Gatunek: <b>[mounted_fish_name]</b> | Rozmiar: <b>[mounted_size] cm</b> | Waga: <b>[aquila_fish_format_weight(mounted_weight)]</b>.</span>"
		. += "<span class='notice'>Wędkarz: <b>[mounted_angler]</b>[mounted_round_id ? " (zmiana #[mounted_round_id])" : ""].</span>"

/// Ładuje zapisane rekordowe ryby z dysku i ozdabia puste trwałe deski trofeów.
/proc/aquila_load_trophy_fishes(file_path = AQUILA_TROPHY_FISHES_FILE)
	var/list/loaded = aquila_persistence_read_json(file_path, 1)
	if(!islist(loaded))
		return FALSE
	GLOB.aquila_saved_trophy_fishes = loaded.Copy()
	if(!length(GLOB.aquila_saved_trophy_fishes) || !length(GLOB.aquila_fish_mounts))
		return TRUE

	for(var/obj/structure/fish_mount/M as anything in GLOB.aquila_fish_mounts)
		if(!istype(M) || M.mounted_fish_name)
			continue
		var/list/chosen
		if(M.persistence_id)
			for(var/list/entry as anything in GLOB.aquila_saved_trophy_fishes)
				if(islist(entry) && entry["persistence_id"] == M.persistence_id)
					chosen = entry
		if(!chosen)
			chosen = pick(GLOB.aquila_saved_trophy_fishes)
		if(islist(chosen))
			M.apply_trophy_record(chosen)
	return TRUE

/// Zapisuje rekordowe okazy ryb (najlepszy na gatunek + najnowsze, limit AQUILA_MAX_TROPHY_FISHES).
/proc/aquila_save_trophy_fishes(file_path = AQUILA_TROPHY_FISHES_FILE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon) || !length(GLOB.aquila_saved_trophy_fishes))
		return FALSE
	var/list/best_by_species = list()
	var/list/recent = list()
	for(var/list/entry as anything in GLOB.aquila_saved_trophy_fishes)
		if(!islist(entry) || !istext(entry["fish_type"]))
			continue
		var/key = entry["fish_type"]
		var/list/current_best = best_by_species[key]
		if(!islist(current_best) || (entry["weight"] || 0) >= (current_best["weight"] || 0))
			best_by_species[key] = entry
		recent += list(entry)

	var/list/merged = list()
	var/list/seen_sigs = list()
	for(var/key in best_by_species)
		var/list/best_entry = best_by_species[key]
		var/sig = "[best_entry["fish_type"]]|[best_entry["size"]]|[best_entry["weight"]]|[best_entry["angler"]]"
		seen_sigs[sig] = TRUE
		merged += list(best_entry)

	for(var/i in length(recent) to 1 step -1)
		if(length(merged) >= AQUILA_MAX_TROPHY_FISHES)
			break
		var/list/rec = recent[i]
		var/sig = "[rec["fish_type"]]|[rec["size"]]|[rec["weight"]]|[rec["angler"]]"
		if(seen_sigs[sig])
			continue
		seen_sigs[sig] = TRUE
		merged += list(rec)

	return aquila_persistence_write_json(file_path, merged, 1)

// --- 4. Fish-dex (SS13_fish_progress + fallback JSON) ---

/proc/aquila_fish_progress_ensure_table()
	if(!SSdbcore.IsConnected())
		return FALSE
	if(GLOB.aquila_fish_progress_table_ready)
		return TRUE
	var/datum/DBQuery/query_create = SSdbcore.NewQuery({"
		CREATE TABLE IF NOT EXISTS [format_table_name("fish_progress")] (
			`ckey` VARCHAR(64) NOT NULL,
			`fish_id` VARCHAR(64) NOT NULL,
			`best_size` INT(10) UNSIGNED NOT NULL DEFAULT 0,
			`best_weight` INT(10) UNSIGNED NOT NULL DEFAULT 0,
			`catch_count` INT(10) UNSIGNED NOT NULL DEFAULT 1,
			`last_caught` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
			PRIMARY KEY (`ckey`, `fish_id`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	"})
	var/success = query_create.Execute()
	qdel(query_create)
	GLOB.aquila_fish_progress_table_ready = success
	return success

/// Normalizuje typ ryby do stabilnego klucza fish_id (maks. 64 znaki).
/proc/aquila_fish_progress_id(fish_behaviour_type)
	if(!fish_behaviour_type)
		return null
	var/raw = "[fish_behaviour_type]"
	var/list/parts = splittext(raw, "/")
	var/short_id = length(parts) ? parts[length(parts)] : raw
	return copytext_char(short_id, 1, 65)

/// Rejestruje złowioną rybę i osobisty rekord rozmiaru/wagi w SS13_fish_progress (lub JSON).
/proc/aquila_fish_progress_record(player_ckey, fish_behaviour_type, size_cm, weight_g, fallback_file = AQUILA_FISH_PROGRESS_FILE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon) || !istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey))
		return FALSE
	var/fish_id = aquila_fish_progress_id(fish_behaviour_type)
	if(!fish_id)
		return FALSE
	var/norm_ckey = ckey(player_ckey)
	var/size_val = max(0, round(size_cm))
	var/weight_val = max(0, round(weight_g))

	if(SSdbcore.IsConnected() && aquila_fish_progress_ensure_table())
		var/datum/DBQuery/query = SSdbcore.NewQuery({"
			INSERT INTO [format_table_name("fish_progress")] (ckey, fish_id, best_size, best_weight, catch_count)
			VALUES (:ckey, :fid, :size, :weight, 1)
			ON DUPLICATE KEY UPDATE
				best_size = GREATEST(best_size, VALUES(best_size)),
				best_weight = GREATEST(best_weight, VALUES(best_weight)),
				catch_count = catch_count + 1
		"}, list("ckey" = norm_ckey, "fid" = fish_id, "size" = size_val, "weight" = weight_val))
		var/ok = query.Execute()
		qdel(query)
		return ok

	var/list/all_data = aquila_persistence_read_json(fallback_file, 1) || list()
	var/list/player_map = islist(all_data[norm_ckey]) ? all_data[norm_ckey] : list()
	var/list/entry = islist(player_map[fish_id]) ? player_map[fish_id] : list("best_size" = 0, "best_weight" = 0, "catch_count" = 0)
	entry["best_size"] = max(entry["best_size"] || 0, size_val)
	entry["best_weight"] = max(entry["best_weight"] || 0, weight_val)
	entry["catch_count"] = (entry["catch_count"] || 0) + 1
	player_map[fish_id] = entry
	all_data[norm_ckey] = player_map
	return aquila_persistence_write_json(fallback_file, all_data, 1)

/// Odczytuje postęp wędkarski gracza: fish_id -> list(best_size, best_weight, catch_count).
/proc/aquila_fish_progress_load(player_ckey, fallback_file = AQUILA_FISH_PROGRESS_FILE)
	if(!istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey))
		return list()
	var/norm_ckey = ckey(player_ckey)

	if(SSdbcore.IsConnected() && aquila_fish_progress_ensure_table())
		var/list/res = list()
		var/datum/DBQuery/query = SSdbcore.NewQuery(
			"SELECT fish_id, best_size, best_weight, catch_count FROM [format_table_name("fish_progress")] WHERE ckey=:ckey",
			list("ckey" = norm_ckey)
		)
		if(query.Execute())
			while(query.NextRow())
				res[query.item[1]] = list(
					"best_size" = text2num(query.item[2]) || 0,
					"best_weight" = text2num(query.item[3]) || 0,
					"catch_count" = text2num(query.item[4]) || 0,
				)
		qdel(query)
		return res

	var/list/all_data = aquila_persistence_read_json(fallback_file, 1)
	var/list/player_map = islist(all_data) ? all_data[norm_ckey] : null
	return islist(player_map) ? player_map : list()

/datum/controller/subsystem/persistence/Initialize()
	. = ..()
	aquila_load_trophy_fishes()

/datum/controller/subsystem/persistence/CollectData()
	. = ..()
	aquila_save_trophy_fishes()

#undef AQUILA_TROPHY_ITEMS_FILE
#undef AQUILA_TROPHY_FISHES_FILE
#undef AQUILA_FISH_PROGRESS_FILE
#undef AQUILA_MAX_TROPHY_FISHES

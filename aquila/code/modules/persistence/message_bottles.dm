/*
 * #12: Trwałe wiadomości i drobiazgi w butelkach na morzu (GLOBAL, ciągłe między kampaniami).
 * Każde wyłowienie atomowo usuwa wpis z bazy (pick_and_take), a pod koniec zmiany 0,2% luźnych
 * napisanych papierów oraz zdjęć z pokładu może trafić do puli dryfujących butelek.
 */

#define AQUILA_MESSAGE_BOTTLES_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]message_bottles.json"
#define AQUILA_MAX_MESSAGE_BOTTLES 200
#define AQUILA_MESSAGE_BOTTLE_MAX_ITEMS 2
#define AQUILA_MESSAGE_BOTTLE_MAX_HOLOCHIP 250
#define AQUILA_MESSAGE_BOTTLE_MAX_CASH_STACK 5
#define AQUILA_MESSAGE_BOTTLE_STRAY_CHANCE 0.2
#define AQUILA_MESSAGE_BOTTLE_MAX_STRAY_PER_ROUND 2

/// Liczba butelek w pliku (ścieżka -> liczba). Losowanie połowu pyta o nią przy każdym rzucie, więc nie czytamy pliku za każdym razem.
GLOBAL_LIST_EMPTY(aquila_message_bottle_counts)

/// Zwraca liczbę dostępnych butelek w globalnej bazie dryfujących wiadomości.
/proc/aquila_message_bottles_count(file_path = AQUILA_MESSAGE_BOTTLES_FILE)
	var/cached = GLOB.aquila_message_bottle_counts[file_path]
	if(isnum(cached))
		return cached
	var/list/payload = aquila_persistence_read_json(file_path, 1, quarantine_on_error = FALSE)
	var/list/bottles = islist(payload) ? payload["bottles"] : null
	. = islist(bottles) ? length(bottles) : 0
	GLOB.aquila_message_bottle_counts[file_path] = .

/// Dopisuje nowy wpis butelki do globalnej bazy JSON z limitem FIFO.
/proc/aquila_message_bottles_add(list/bottle_entry, file_path = AQUILA_MESSAGE_BOTTLES_FILE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon) || !islist(bottle_entry))
		return FALSE
	var/list/items = bottle_entry["items"]
	if(!islist(items) || !length(items))
		return FALSE

	var/list/payload = aquila_persistence_read_json(file_path, 1, quarantine_on_error = FALSE)
	var/list/raw_bottles = islist(payload) ? payload["bottles"] : null
	var/list/bottles = islist(raw_bottles) ? raw_bottles.Copy() : list()
	bottles += list(bottle_entry)
	if(length(bottles) > AQUILA_MAX_MESSAGE_BOTTLES)
		bottles.Cut(1, length(bottles) - AQUILA_MAX_MESSAGE_BOTTLES + 1)
	. = aquila_persistence_write_json(file_path, list("bottles" = bottles), 1)
	if(.)
		GLOB.aquila_message_bottle_counts[file_path] = length(bottles)

/// Jednorazowo losuje i usuwa jedną butelkę z bazy JSON (zapobiega duplikacji znalezisk).
/proc/aquila_message_bottles_pick_and_take(file_path = AQUILA_MESSAGE_BOTTLES_FILE)
	var/list/payload = aquila_persistence_read_json(file_path, 1, quarantine_on_error = FALSE)
	var/list/raw_bottles = islist(payload) ? payload["bottles"] : null
	if(!islist(raw_bottles) || !length(raw_bottles))
		return null
	var/list/bottles = raw_bottles.Copy()
	var/list/chosen = pick_n_take(bottles)
	if(!CONFIG_GET(flag/aquila_persistence_non_canon))
		// Bez zapisanego usunięcia wpis zostałby w pliku i dało by się go wyłowić drugi raz
		if(!aquila_persistence_write_json(file_path, list("bottles" = bottles), 1))
			return null
		GLOB.aquila_message_bottle_counts[file_path] = length(bottles)
	return islist(chosen) ? chosen : null

/// Serializuje pojedynczy dozwolony przedmiot wkładany do butelki (notatka, zdjęcie lub drobne).
/proc/aquila_message_bottle_serialize_item(obj/item/I)
	if(!istype(I) || QDELETED(I) || (I.flags_1 & ADMIN_SPAWNED_1))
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
			"credits" = min(round(HC.credits), AQUILA_MESSAGE_BOTTLE_MAX_HOLOCHIP),
		)
	if(istype(I, /obj/item/stack/spacecash))
		var/obj/item/stack/spacecash/SC = I
		if(SC.type == /obj/item/stack/spacecash)
			return null
		return list(
			"kind" = "cash",
			"path" = "[SC.type]",
			"amount" = clamp(round(SC.amount), 1, AQUILA_MESSAGE_BOTTLE_MAX_CASH_STACK),
		)
	return null

/// Odtwarza przedmiot z wpisu butelki wewnątrz wskazanej lokalizacji.
/proc/aquila_message_bottle_deserialize_item(list/entry, atom/target_loc)
	if(!islist(entry) || !target_loc)
		return null
	switch(entry["kind"])
		if("paper")
			var/paper_path = istext(entry["path"]) ? text2path(entry["path"]) : /obj/item/paper
			if(!ispath(paper_path, /obj/item/paper))
				paper_path = /obj/item/paper
			return aquila_persistence_deserialize_paper(entry["paper"], target_loc, paper_path)
		if("photo")
			return aquila_photo_spawn_entry(entry, target_loc)
		if("holochip")
			var/creds = isnum(entry["credits"]) ? clamp(round(entry["credits"]), 1, AQUILA_MESSAGE_BOTTLE_MAX_HOLOCHIP) : 0
			if(creds > 0)
				return new /obj/item/holochip(target_loc, creds)
		if("cash")
			var/cash_path = istext(entry["path"]) ? text2path(entry["path"]) : null
			if(ispath(cash_path, /obj/item/stack/spacecash) && cash_path != /obj/item/stack/spacecash)
				var/amt = isnum(entry["amount"]) ? clamp(round(entry["amount"]), 1, AQUILA_MESSAGE_BOTTLE_MAX_CASH_STACK) : 1
				return new cash_path(target_loc, amt, FALSE)
	return null

/// Wyławia jedną butelkę z bazy i tworzy ją w świecie z odtworzoną zawartością.
/proc/aquila_message_bottles_spawn_fished(atom/target_loc, mob/fisherman, file_path = AQUILA_MESSAGE_BOTTLES_FILE)
	if(!target_loc)
		return null
	for(var/attempt in 1 to 5)
		var/list/entry = aquila_message_bottles_pick_and_take(file_path)
		if(!islist(entry))
			return null
		var/obj/item/message_bottle/bottle = new(target_loc)
		bottle.fished_up = TRUE
		bottle.sealed = TRUE
		bottle.sender_name = istext(entry["sender"]) ? entry["sender"] : null
		bottle.origin_round_id = entry["round_id"]
		bottle.name = "wyłowiona butelka z wiadomością"
		bottle.desc = "Korek wygląda na stary i przesiąknięty słoną wodą. Użyj w dłoni, aby otworzyć."

		var/list/item_entries = islist(entry["items"]) ? entry["items"] : list()
		for(var/list/item_entry as anything in item_entries)
			if(length(bottle.stored_items) >= AQUILA_MESSAGE_BOTTLE_MAX_ITEMS)
				break
			var/obj/item/spawned = aquila_message_bottle_deserialize_item(item_entry, bottle)
			if(istype(spawned))
				bottle.stored_items += spawned
		if(!length(bottle.stored_items))
			qdel(bottle)
			continue
		return bottle
	return null

/// Zbiera pod koniec zmiany niewielki ułamek (0,2%) luźnych notatek i zdjęć z pokładu do oceanu.
/proc/aquila_message_bottles_collect_stray(stray_chance = AQUILA_MESSAGE_BOTTLE_STRAY_CHANCE, file_path = AQUILA_MESSAGE_BOTTLES_FILE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return 0
	var/collected = 0
	for(var/turf/T as anything in aquila_ship_get_turfs())
		if(collected >= AQUILA_MESSAGE_BOTTLE_MAX_STRAY_PER_ROUND)
			break
		if(!aquila_ship_is_valid_turf(T) || !isfloorturf(T))
			continue
		for(var/obj/item/I in T)
			if(collected >= AQUILA_MESSAGE_BOTTLE_MAX_STRAY_PER_ROUND)
				break
			if(QDELETED(I) || I.loc != T)
				continue
			if(istype(I, /obj/item/paper))
				var/obj/item/paper/P = I
				if(istype(P, /obj/item/paper/sticky) || !LAZYLEN(P.raw_text_inputs))
					continue
			else if(istype(I, /obj/item/photo))
				var/obj/item/photo/PH = I
				if(!istype(PH.picture))
					continue
			else
				continue

			if(!prob(stray_chance))
				continue
			var/list/serialized = aquila_message_bottle_serialize_item(I)
			if(!islist(serialized))
				continue
			var/list/entry = list(
				"sender" = "Zagubiony list ze stacji",
				"round_id" = GLOB.round_id,
				"items" = list(serialized),
			)
			if(aquila_message_bottles_add(entry, file_path))
				collected++
	return collected

/obj/item/message_bottle
	name = "butelka na wiadomość"
	desc = "Gruba butelka z zielonego szkła z korkiem. Włóż do środka notatkę, zdjęcie lub drobne, zakorkuj i wrzuć do wody."
	icon = 'icons/obj/drinks.dmi'
	icon_state = "winebottle"
	color = "#b8e6c8"
	w_class = WEIGHT_CLASS_SMALL
	var/sealed = FALSE
	var/fished_up = FALSE
	var/sender_name
	var/origin_round_id
	var/list/obj/item/stored_items = list()

/obj/item/message_bottle/Destroy()
	QDEL_LIST(stored_items)
	return ..()

/// Sprawdza, czy wskazane pole to woda, do której można puścić butelkę z wiadomością.
/obj/item/message_bottle/proc/is_water_turf(turf/T)
	return istype(T, /turf/open/water) || istype(T, /turf/open/floor/plating/beach/water)

/obj/item/message_bottle/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	if(sealed)
		. += "<span class='notice'>Butelka jest szczelnie zakorkowana (zawartość: [length(stored_items)]).</span>"
		if(sender_name || origin_round_id)
			. += "<span class='info'>Nadawca: <b>[sender_name || "Nieznany"]</b>[origin_round_id ? " (zmiana #[origin_round_id])" : ""].</span>"
	else
		. += "<span class='notice'>W środku znajduje się przedmiotów: [length(stored_items)]/[AQUILA_MESSAGE_BOTTLE_MAX_ITEMS]. Kliknij w dłoni, żeby zakorkować.</span>"

/obj/item/message_bottle/attackby(obj/item/I, mob/user, params)
	if(sealed)
		to_chat(user, "<span class='warning'>Butelka jest zakorkowana. Użyj jej w dłoni, aby wyjąć korek.</span>")
		return
	if(length(stored_items) >= AQUILA_MESSAGE_BOTTLE_MAX_ITEMS)
		to_chat(user, "<span class='warning'>W butelce nie zmieści się już nic więcej.</span>")
		return
	if(!istype(I, /obj/item/paper) && !istype(I, /obj/item/photo) && !istype(I, /obj/item/holochip) && !istype(I, /obj/item/stack/spacecash))
		to_chat(user, "<span class='warning'>Do butelki zmieści się tylko kartka, zdjęcie albo drobna gotówka.</span>")
		return
	if(istype(I, /obj/item/photo))
		var/obj/item/photo/PH = I
		if(!istype(PH.picture))
			to_chat(user, "<span class='warning'>To zdjęcie nie ma obrazu do zapisania.</span>")
			return
	if(istype(I, /obj/item/stack/spacecash) && I.type == /obj/item/stack/spacecash)
		return
	if(!user.transferItemToLoc(I, src))
		return
	stored_items += I
	to_chat(user, "<span class='notice'>Wsuwasz [I] do wnętrza butelki.</span>")

/obj/item/message_bottle/attack_self(mob/user)
	if(!sealed)
		if(!length(stored_items))
			to_chat(user, "<span class='warning'>Butelka jest pusta — włóż do środka notatkę, zdjęcie albo gotówkę.</span>")
			return
		sealed = TRUE
		sender_name = user.real_name || user.name
		origin_round_id = GLOB.round_id
		name = "zakorkowana butelka z wiadomością"
		to_chat(user, "<span class='notice'>Szczelnie korkujesz butelkę. Teraz wrzuć ją do wody lub rzuć w fale.</span>")
		return

	sealed = FALSE
	name = initial(name)
	desc = initial(desc)
	var/atom/drop_at = user.drop_location() || get_turf(src)
	for(var/obj/item/I as anything in stored_items.Copy())
		I.forceMove(drop_at)
		user.put_in_hands(I)
	stored_items.Cut()
	to_chat(user, "<span class='notice'>Wyjmujesz korek i opróżniasz zawartość butelki.</span>")

/// Wysyła zakorkowaną butelkę w ocean (zapisuje do globalnej bazy i usuwa obiekt).
/obj/item/message_bottle/proc/launch_into_water(turf/water_turf, mob/user, file_path = AQUILA_MESSAGE_BOTTLES_FILE)
	if(QDELETED(src) || !sealed || !length(stored_items) || !is_water_turf(water_turf))
		return FALSE
	var/non_canon = CONFIG_GET(flag/aquila_persistence_non_canon)
	if(!non_canon)
		var/list/saved_items = list()
		for(var/obj/item/I as anything in stored_items)
			var/list/serialized = aquila_message_bottle_serialize_item(I)
			// Butelka odpływa tylko w całości: inaczej niezapisany przedmiot zniknąłby razem z nią
			if(!islist(serialized))
				if(user)
					to_chat(user, "<span class='warning'>Fale wyrzucają butelkę z powrotem: [I.name] nie nadaje się do wysłania.</span>")
				return FALSE
			saved_items += list(serialized)

		var/list/entry = list(
			"sender" = sender_name || user?.real_name || "Nieznany",
			"round_id" = origin_round_id || GLOB.round_id,
			"items" = saved_items,
		)
		if(!aquila_message_bottles_add(entry, file_path))
			if(user)
				to_chat(user, "<span class='warning'>Fale wyrzucają butelkę z powrotem. Spróbuj jeszcze raz.</span>")
			return FALSE
	playsound(water_turf, 'aquila/sound/effects/fishing/bigsplash.ogg', 65, TRUE)
	if(user)
		to_chat(user, "<span class='notice'>Butelka z wiadomością unosi się na falach i znika w oddali...</span>")
	qdel(src)
	return TRUE

/obj/item/message_bottle/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(proximity_flag && sealed && is_water_turf(target))
		launch_into_water(target, user)
		return
	return ..()

/obj/item/message_bottle/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	. = ..()
	if(!QDELETED(src) && sealed && is_water_turf(get_turf(src)))
		launch_into_water(get_turf(src), null)

/obj/item/message_bottle/fished
	name = "wyłowiona butelka z wiadomością"

/datum/crafting_recipe/message_bottle
	name = "butelka na wiadomość"
	result = /obj/item/message_bottle
	time = 15
	reqs = list(/obj/item/stack/sheet/glass = 1)
	category = CAT_CONTAINERS

// --- Podpięcie do łowisk (bez lawy) oraz zbierania zabłąkanych kartek ---

/datum/fish_source/get_modified_fish_table(obj/item/fishing_rod/rod, mob/fisherman)
	. = ..()
	if(!istype(src, /datum/fish_source/lava) && aquila_message_bottles_count() > 0)
		.[ /obj/item/message_bottle/fished ] = 8

/datum/fish_source/dispense_reward(reward_path, mob/fisherman, obj/item/fishing_rod/rod)
	if(reward_path == /obj/item/message_bottle/fished)
		var/obj/item/message_bottle/bottle = aquila_message_bottles_spawn_fished(get_turf(fisherman), fisherman)
		if(istype(bottle))
			fisherman.put_in_hands(bottle)
			fisherman.balloon_alert(fisherman, "złowione: [bottle.name]!")
			if(rod)
				SEND_SIGNAL(rod, COMSIG_FISHING_ROD_CAUGHT_FISH, bottle, fisherman)
			return bottle
		return ..(FISHING_DUD, fisherman, rod)
	return ..()

/datum/controller/subsystem/persistence/CollectData()
	. = ..()
	aquila_message_bottles_collect_stray()

#undef AQUILA_MESSAGE_BOTTLES_FILE
#undef AQUILA_MAX_MESSAGE_BOTTLES
#undef AQUILA_MESSAGE_BOTTLE_MAX_ITEMS
#undef AQUILA_MESSAGE_BOTTLE_MAX_HOLOCHIP
#undef AQUILA_MESSAGE_BOTTLE_MAX_CASH_STACK
#undef AQUILA_MESSAGE_BOTTLE_STRAY_CHANCE
#undef AQUILA_MESSAGE_BOTTLE_MAX_STRAY_PER_ROUND

// AQUILA - przenośny mikser chemiczny, port z tgstation (code/modules/reagents/chemistry/machinery/portable_chem_mixer.dm),
// sprite'y z icons/obj/medical/chemical.dmi i icons/mob/clothing/belt.dmi (CC-BY-SA 3.0).
// Pojemnik na pasek: wkłada się do niego zlewki i butelki z odczynnikami, potem Ctrl+klik blokuje schowek i mikser
// miesza z nich leki do włożonej zlewki, tak jak dozownik chemiczny, tylko z własnych zapasów.
// Różnice: okno to istniejące okno dozownika (ChemDispenser, bez przebudowy TGUI), w pasku „Energia” jest zapas odczynników
// w pojemnikach, a receptury z okna dozownika też działają. Schowek to nasz komponent storage zamiast atom_storage z tg.

/obj/item/storage/portable_chem_mixer
	name = "przenośny mikser chemiczny"
	desc = "Przenośne urządzenie, które wydaje i miesza odczynniki z włożonych do niego zlewek."
	icon = 'aquila/icons/obj/medical/techweb_medycyna.dmi'
	icon_state = "portablechemicalmixer_open"
	worn_icon = 'aquila/icons/mob/portable_chem_mixer_belt.dmi'
	worn_icon_state = "portable_chem_mixer"
	w_class = WEIGHT_CLASS_HUGE
	slot_flags = ITEM_SLOT_BELT
	custom_materials = list(/datum/material/plastic = 5000, /datum/material/iron = 10000, /datum/material/glass = 3000)
	/// Zlewka, do której mikser wydaje odczynniki (wkładana dopiero po zablokowaniu schowka)
	var/obj/item/reagent_containers/beaker
	/// Ile jednostek wydaje jedno kliknięcie
	var/amount = 30
	/// Typ odczynnika => lista holderów reagentów pojemników, w których jest go najwięcej
	var/list/dispensable_reagents = list()
	/// Receptury z okna dozownika: nazwa => (id odczynnika => ilość)
	var/list/saved_recipes = list()
	/// Nagrywana receptura albo null
	var/list/recording_recipe

/obj/item/storage/portable_chem_mixer/ComponentInitialize()
	. = ..()
	var/datum/component/storage/storage = GetComponent(/datum/component/storage)
	storage.max_w_class = WEIGHT_CLASS_NORMAL
	storage.max_combined_w_class = 200
	storage.max_items = 50
	storage.can_hold = typecacheof(list(
		/obj/item/reagent_containers/glass/beaker,
		/obj/item/reagent_containers/glass/bottle,
		/obj/item/reagent_containers/glass/waterbottle,
		/obj/item/reagent_containers/food/condiment,
	))

/obj/item/storage/portable_chem_mixer/Destroy()
	dispensable_reagents.Cut()
	QDEL_NULL(beaker)
	return ..()

/obj/item/storage/portable_chem_mixer/proc/is_locked()
	return SEND_SIGNAL(src, COMSIG_IS_STORAGE_LOCKED)

/obj/item/storage/portable_chem_mixer/examine(mob/user)
	. = ..()
	if(!is_locked())
		. += "<span class='notice'>Ctrl+klik w ręce blokuje schowek, żeby użyć okna miksera.</span>"
	else
		. += "<span class='notice'>Schowek jest zablokowany. Ctrl+klik w ręce go odblokowuje.</span>"
	if(QDELETED(beaker))
		. += "<span class='notice'>Po zablokowaniu schowka można włożyć zlewkę, do której mikser wyda odczynniki.</span>"
	else
		. += "<span class='notice'>Włożona jest zlewka o pojemności [beaker.reagents.maximum_volume] j. Alt+klik ją wyjmuje.</span>"

/obj/item/storage/portable_chem_mixer/update_icon_state()
	if(!is_locked())
		icon_state = "portablechemicalmixer_open"
	else if(!QDELETED(beaker))
		icon_state = "portablechemicalmixer_full"
	else
		icon_state = "portablechemicalmixer_empty"
	return ..()

/obj/item/storage/portable_chem_mixer/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(!is_locked())
		update_contents()

/obj/item/storage/portable_chem_mixer/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == beaker)
		beaker = null
		update_icon()
	else
		update_contents()

/// Odczytuje na nowo, co mikser może wydać z włożonych pojemników
/obj/item/storage/portable_chem_mixer/proc/update_contents()
	dispensable_reagents.Cut()
	for(var/obj/item/reagent_containers/container in contents)
		if(container == beaker)
			continue
		var/datum/reagent/master = container.reagents?.get_master_reagent()
		if(isnull(master))
			continue
		LAZYADD(dispensable_reagents[master.type], container.reagents)

/obj/item/storage/portable_chem_mixer/ex_act(severity, target)
	return severity < EXPLODE_LIGHT ? ..() : FALSE // przetrwa tylko lekki wybuch

/obj/item/storage/portable_chem_mixer/attackby(obj/item/I, mob/living/user, params)
	if(!is_locked() || (I.item_flags & ABSTRACT) || !istype(I, /obj/item/reagent_containers) || !I.is_open_container())
		return ..()
	replace_beaker(user, I)
	ui_interact(user)
	return TRUE

/obj/item/storage/portable_chem_mixer/attack_hand(mob/user, list/modifiers)
	if(is_locked() && loc == user)
		ui_interact(user)
		return TRUE
	return ..()

/// Wymienia zlewkę na nową (albo tylko wyjmuje starą, gdy new_beaker jest pusty)
/obj/item/storage/portable_chem_mixer/proc/replace_beaker(mob/living/user, obj/item/reagent_containers/new_beaker)
	if(!QDELETED(beaker))
		var/obj/item/reagent_containers/old_beaker = beaker
		beaker = null
		if(!user?.put_in_hands(old_beaker))
			old_beaker.forceMove(drop_location())
	if(!QDELETED(new_beaker))
		if(user && !user.transferItemToLoc(new_beaker, src))
			return
		if(!user)
			new_beaker.forceMove(src)
		beaker = new_beaker
	update_icon()

/// Przelewa do zlewki do `amount` jednostek odczynnika o id z okna (ckey nazwy). Zwraca, ile przelał.
/obj/item/storage/portable_chem_mixer/proc/dispense_reagent(reagent_id, amount_to_dispense, mob/user)
	if(QDELETED(beaker))
		return 0
	var/list/sources
	var/chosen_type
	for(var/reagent_type in dispensable_reagents)
		var/datum/reagent/reagent = GLOB.chemical_reagents_list[reagent_type]
		if(reagent && ckey(reagent.name) == reagent_id)
			sources = dispensable_reagents[reagent_type]
			chosen_type = reagent_type
			break
	if(!length(sources))
		return 0
	var/datum/reagents/container = beaker.reagents
	var/actual = min(amount_to_dispense, container.maximum_volume - container.total_volume)
	. = 0
	for(var/datum/reagents/source as anything in sources)
		if(actual <= 0)
			break
		var/moved = source.trans_id_to(beaker, chosen_type, min(source.get_reagent_amount(chosen_type), actual)) || 0 // tylko wybrany odczynnik, nie cała mieszanina
		actual -= moved
		. += moved

/obj/item/storage/portable_chem_mixer/ui_interact(mob/user, datum/tgui/ui)
	if(loc != user)
		balloon_alert(user, "weź go do ręki!")
		return
	if(!is_locked())
		balloon_alert(user, "najpierw zablokuj schowek!")
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ChemDispenser", name)
		ui.open()
	ui.set_autoupdate(!user.hallucinating()) // żeby zmyślone odczynniki nie migały

/obj/item/storage/portable_chem_mixer/ui_static_data(mob/user)
	. = list()
	.["recipeCatalog"] = get_recipe_catalog()

/obj/item/storage/portable_chem_mixer/ui_data(mob/user)
	var/list/data = list()
	data["amount"] = amount
	var/stored = 0
	var/capacity = 0
	var/list/counted = list()
	for(var/reagent_type in dispensable_reagents)
		for(var/datum/reagents/source as anything in dispensable_reagents[reagent_type])
			if(counted[source])
				continue
			counted[source] = TRUE
			stored += source.total_volume
			capacity += source.maximum_volume
	data["energy"] = round(stored, 0.01)
	data["maxEnergy"] = max(capacity, 1) // pusty mikser: pasek pusty zamiast dzielenia przez zero w oknie
	data["isBeakerLoaded"] = !QDELETED(beaker)

	var/list/beaker_contents = list()
	if(!QDELETED(beaker))
		for(var/datum/reagent/reagent as anything in beaker.reagents.reagent_list)
			beaker_contents += list(list("name" = reagent.name, "volume" = round(reagent.volume, 0.01)))
		data["beakerCurrentVolume"] = round(beaker.reagents.total_volume, 0.01)
		data["beakerMaxVolume"] = beaker.volume
		data["beakerTransferAmounts"] = beaker.possible_transfer_amounts
		data["beakerPh"] = round(beaker.reagents.ph, 0.01)
	data["beakerContents"] = beaker_contents

	var/is_hallucinating = user.hallucinating()
	var/list/chemicals = list()
	for(var/reagent_type in dispensable_reagents)
		var/datum/reagent/reagent = GLOB.chemical_reagents_list[reagent_type]
		if(!reagent)
			continue
		var/chemname = reagent.name
		if(is_hallucinating && prob(5))
			chemname = "[pick_list_replacements("hallucination.json", "chemicals")]"
		chemicals += list(list("title" = chemname, "id" = ckey(reagent.name), "color" = reagent.color))
	data["chemicals"] = chemicals
	data["recipes"] = saved_recipes
	data["recordingRecipe"] = recording_recipe
	var/obj/item/held_item = user.get_active_held_item()
	data["hasBeakerInHand"] = istype(held_item, /obj/item/reagent_containers) && !(held_item.item_flags & ABSTRACT) && held_item.is_open_container()
	return data

/obj/item/storage/portable_chem_mixer/ui_act(action, params)
	. = ..()
	if(.)
		return
	switch(action)
		if("amount")
			var/target = text2num(params["target"])
			if(isnull(target) || QDELETED(beaker) || !(target in beaker.possible_transfer_amounts))
				return
			amount = target
			return TRUE
		if("dispense")
			var/reagent_id = params["reagent"]
			if(recording_recipe)
				recording_recipe[reagent_id] += amount
				return TRUE
			dispense_reagent(reagent_id, amount, usr)
			return TRUE
		if("remove")
			var/target = text2num(params["amount"])
			if(recording_recipe || QDELETED(beaker) || !(target in beaker.possible_transfer_amounts))
				return
			beaker.reagents.remove_all(target)
			return TRUE
		if("eject")
			replace_beaker(usr)
			return TRUE
		if("insert")
			var/obj/item/reagent_containers/container = usr.get_active_held_item()
			if(!istype(container) || (container.item_flags & ABSTRACT) || !container.is_open_container())
				return
			replace_beaker(usr, container)
			return TRUE
		if("dispense_recipe")
			var/list/recipe = saved_recipes[params["recipe"]]
			if(!LAZYLEN(recipe))
				return
			for(var/reagent_id in recipe)
				if(recording_recipe)
					recording_recipe[reagent_id] += recipe[reagent_id]
				else
					dispense_reagent(reagent_id, recipe[reagent_id], usr)
			return TRUE
		if("clear_recipes")
			if(alert(usr, "Usunąć wszystkie receptury?", , "Tak", "Nie") == "Tak")
				saved_recipes = list()
			return TRUE
		if("record_recipe")
			recording_recipe = list()
			return TRUE
		if("save_recording")
			var/recipe_name = stripped_input(usr, "Nazwa", "Jak chcesz nazwać tę recepturę?", "Receptura", MAX_NAME_LEN)
			if(!recipe_name || !recording_recipe || !usr.canUseTopic(src, BE_CLOSE))
				return
			if(saved_recipes[recipe_name] && alert(usr, "\"[recipe_name]\" już istnieje, czy chcesz to nadpisać?", , "Tak", "Nie") != "Tak")
				return
			saved_recipes[recipe_name] = recording_recipe
			recording_recipe = null
			return TRUE
		if("cancel_recording")
			recording_recipe = null
			return TRUE

/obj/item/storage/portable_chem_mixer/AltClick(mob/living/user)
	if(!is_locked())
		return ..() // otwarty schowek: zwykłe otwieranie
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE, FALSE, NO_TK))
		return
	replace_beaker(user)

/obj/item/storage/portable_chem_mixer/CtrlClick(mob/user)
	if(loc != user || !isliving(user) || !user.canUseTopic(src, BE_CLOSE, FALSE, NO_TK))
		return ..()
	var/locked = is_locked()
	if(locked)
		replace_beaker(user)
		SStgui.close_uis(src)
	SEND_SIGNAL(src, COMSIG_TRY_STORAGE_SET_LOCKSTATE, !locked)
	if(!locked)
		update_contents() // zapas liczony przy blokowaniu, potem schowek się nie zmienia
	balloon_alert(user, locked ? "odblokowany" : "zablokowany")
	update_icon()

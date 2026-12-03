// Żandarmeria cz. 2 (C17): szybkie ogniwa do broni energetycznej.
// Wzór: Deep Space 13 (DS13/code/game/objects/weapons.dm, /obj/item/phaser_pack).
// Sprite: nasze ogniwa (icons/obj/power.dmi: hcell, hpcell) przemalowane na zielono → aquila/icons/obj/security/quick_cell.dmi.
// Działanie jak w DS13 (decyzja D53: do pełna): klik ogniwem w broń energetyczną ładuje ją do pełna w 3 s,
// w tym czasie broń nie strzela (ładunek odkładamy na bok), a przerwanie przywraca poprzedni ładunek.
// Różnice: działa na każdą broń energetyczną z wymiennym ogniwem, bez broni samoładujących i cyborgów;
// bez animacji pokrywy fazera.

/obj/item/aq_quick_cell
	name = "szybkie ogniwo"
	desc = "Jednorazowy pakiet energii do broni energetycznej. Kliknij nim broń: w 3 sekundy ładuje ją do pełna, bez ładowarki. Starcza na dwa ładowania."
	icon = 'aquila/icons/obj/security/quick_cell.dmi'
	icon_state = "quick_cell"
	lefthand_file = 'icons/mob/inhands/misc/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/misc/devices_righthand.dmi'
	item_state = "cell"
	w_class = WEIGHT_CLASS_SMALL
	custom_materials = list(/datum/material/iron = 1000, /datum/material/glass = 500)
	/// Pozostałe ładowania
	var/uses = 2
	/// Czas ładowania
	var/reload_time = 3 SECONDS
	/// Właśnie ładuje broń
	var/reloading = FALSE

/obj/item/aq_quick_cell/large
	name = "duże szybkie ogniwo"
	desc = "Jednorazowy pakiet energii do broni energetycznej. Kliknij nim broń: w 3 sekundy ładuje ją do pełna, bez ładowarki. Starcza na cztery ładowania."
	icon_state = "quick_cell_large"
	w_class = WEIGHT_CLASS_NORMAL
	uses = 4

/// Broń ładowana szybkim ogniwem (źródło: REF ogniwa)
#define TRAIT_AQ_QUICK_CELL_RELOADING "aq_quick_cell_reloading"

/obj/item/aq_quick_cell/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Zostało ładowań: <b>[uses]</b>.</span>"

/obj/item/aq_quick_cell/update_icon()
	. = ..()
	icon_state = "[initial(icon_state)][uses > 0 ? "" : "_empty"]"

/obj/item/aq_quick_cell/pre_attack(atom/A, mob/living/user, params)
	if(istype(A, /obj/item/gun/energy))
		INVOKE_ASYNC(src, PROC_REF(recharge_gun), A, user)
		return FALSE
	return ..()

/// Czy to ogniwo naładuje tę broń (komunikat dla gracza przy odmowie)
/obj/item/aq_quick_cell/proc/can_recharge(obj/item/gun/energy/gun, mob/user)
	if(uses <= 0)
		to_chat(user, "<span class='warning'>[src] jest już wyczerpane.</span>")
		return FALSE
	if(reloading || HAS_TRAIT(gun, TRAIT_AQ_QUICK_CELL_RELOADING)) // drugie ogniwo nie ładuje tej samej broni naraz
		return FALSE
	if(!gun.cell || gun.selfcharge || gun.use_cyborg_cell || !gun.can_charge || gun.dead_cell)
		to_chat(user, "<span class='warning'>[gun] nie przyjmie ładunku z [src].</span>")
		return FALSE
	if(gun.cell.charge >= gun.cell.maxcharge)
		to_chat(user, "<span class='notice'>[gun] jest już w pełni naładowana.</span>")
		return FALSE
	return TRUE

/// Ładowanie broni: ładunek odkładamy na czas ładowania, przerwanie go przywraca. TRUE, gdy broń naładowana
/obj/item/aq_quick_cell/proc/recharge_gun(obj/item/gun/energy/gun, mob/living/user)
	if(!can_recharge(gun, user))
		return FALSE
	reloading = TRUE
	ADD_TRAIT(gun, TRAIT_AQ_QUICK_CELL_RELOADING, REF(src))
	var/obj/item/stock_parts/cell/gun_cell = gun.cell
	var/old_charge = gun_cell.charge
	gun_cell.charge = 0 // w trakcie ładowania broń nie strzela
	gun.update_icon()
	playsound(gun, 'sound/weapons/autoguninsert.ogg', 50, TRUE)
	user.visible_message("<span class='notice'>[user] wpina [src] w [gun].</span>", \
		"<span class='notice'>Wpinasz [src] w [gun]...</span>")
	var/success = do_after(user, reload_time, TRUE, gun)
	reloading = FALSE
	if(!QDELETED(gun))
		REMOVE_TRAIT(gun, TRAIT_AQ_QUICK_CELL_RELOADING, REF(src))
	if(QDELETED(gun_cell))
		return FALSE
	if(!success || QDELETED(src) || QDELETED(gun) || gun.cell != gun_cell)
		gun_cell.charge = old_charge
		if(!QDELETED(gun))
			gun.update_icon()
		return FALSE
	gun_cell.charge = gun_cell.maxcharge
	uses--
	update_icon()
	gun.update_icon()
	playsound(gun, 'sound/machines/twobeep.ogg', 50, TRUE)
	to_chat(user, "<span class='notice'>[gun] jest w pełni naładowana. W [src] zostało ładowań: [uses].</span>")
	return TRUE

#undef TRAIT_AQ_QUICK_CELL_RELOADING

/datum/design/aq_quick_cell
	name = "Szybkie ogniwo"
	desc = "Jednorazowy pakiet energii, który w 3 sekundy ładuje broń energetyczną do pełna (dwa ładowania)."
	id = "aq_quick_cell"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 2000, /datum/material/glass = 1000, /datum/material/silver = 500)
	build_path = /obj/item/aq_quick_cell
	category = list("Ammo")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/design/aq_quick_cell_large
	name = "Duże szybkie ogniwo"
	desc = "Jednorazowy pakiet energii, który w 3 sekundy ładuje broń energetyczną do pełna (cztery ładowania)."
	id = "aq_quick_cell_large"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 3000, /datum/material/glass = 1500, /datum/material/silver = 1000, /datum/material/gold = 500)
	build_path = /obj/item/aq_quick_cell/large
	category = list("Ammo")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/sec_basic/New()
	. = ..()
	design_ids += "aq_quick_cell"

/datum/techweb_node/electronic_weapons/New()
	. = ..()
	design_ids += "aq_quick_cell_large"

/datum/supply_pack/security/aq_quick_cells
	name = "Skrzynia z szybkimi ogniwami"
	desc = "Trzy szybkie ogniwa do broni energetycznej: każde dwa razy ładuje broń do pełna w 3 sekundy, bez ładowarki. Wymaga dostępu ochrony."
	cost = 1500
	contains = list(
		/obj/item/aq_quick_cell,
		/obj/item/aq_quick_cell,
		/obj/item/aq_quick_cell,
	)
	crate_name = "skrzynia z szybkimi ogniwami"

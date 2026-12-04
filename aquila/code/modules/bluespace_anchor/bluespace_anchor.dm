// AQUILA - kotwica bluespace (port /obj/item/bluespace_anchor i /obj/machinery/bluespace_anchor z BeeStation).
// Rozłożona kotwica blokuje teleportację w promieniu 8 kratek od miejsca startu albo celu, na tym samym poziomie.
// Każdy zablokowany teleport zużywa energię z ogniwa i razi prądem stojących obok kotwicy.
// Sprawdza ją do_teleport() (code/datums/helper_datums/teleport.dm, AQ EDIT). Implant uziemienia bluespace
// (aquila/code/modules/cybernetics/robotyka/implants_crew.dm) blokuje teleport jednej osoby, kotwica działa na obszar.

GLOBAL_LIST_EMPTY(active_bluespace_anchors)

/// Czy rozłożona kotwica w pobliżu startu albo celu zatrzymuje teleport. Jeśli tak, kotwica zużywa energię i robi efekt.
/proc/bluespace_anchor_blocks_teleport(atom/movable/teleatom, turf/cur_turf, turf/dest_turf, channel)
	if(channel == TELEPORT_CHANNEL_WORMHOLE || channel == TELEPORT_CHANNEL_FREE)
		return FALSE
	if(isobserver(teleatom))
		return FALSE
	for(var/obj/machinery/bluespace_anchor/anchor as anything in GLOB.active_bluespace_anchors)
		// Not in range of our current turf or destination turf
		if((cur_turf.z != anchor.z || get_dist(cur_turf, anchor) > anchor.range) && (dest_turf.z != anchor.z || get_dist(dest_turf, anchor) > anchor.range))
			continue
		// Try to activate the anchor, this also does the effect
		if(!anchor.try_activate(teleatom))
			continue
		return TRUE
	return FALSE

/obj/machinery/bluespace_anchor
	name = "rozłożona kotwica bluespace"
	desc = "Rozłożona kotwica bluespace. Zużywa dużo energii, żeby stabilizować zaburzenia bluespace i nie dopuszczać do teleportacji."
	icon = 'aquila/icons/obj/science/bluespace_anchor.dmi'
	icon_state = "anchor_active"
	use_power = NO_POWER_USE
	light_range = 1.8
	light_color = "#aeebe6"
	light_system = MOVABLE_LIGHT

	var/obj/item/stock_parts/cell/power_cell
	var/range = 8
	var/power_usage_per_teleport = 1500

/obj/machinery/bluespace_anchor/Initialize(mapload, obj/item/stock_parts/cell/cell)
	. = ..()
	//Move the cell
	set_cell(cell)
	GLOB.active_bluespace_anchors += src
	update_icon()

/obj/machinery/bluespace_anchor/Destroy()
	GLOB.active_bluespace_anchors -= src
	//Delete the power cell
	if(power_cell)
		QDEL_NULL(power_cell)
	return ..()

/obj/machinery/bluespace_anchor/update_icon_state()
	if(!power_cell || power_cell.charge < power_usage_per_teleport)
		icon_state = "anchor_depleted"
	else
		icon_state = "anchor_active"
	return ..()

/obj/machinery/bluespace_anchor/attack_hand(mob/living/user, list/modifiers)
	if(!isliving(user))
		return ..()
	user.visible_message("<span class='notice'>[user] zaczyna wyłączać [src].</span>", "<span class='notice'>Zaczynasz wyłączać [src]...</span>")
	//Failing to deactivate it
	if(!do_after(user, 8 SECONDS, target = src))
		user.visible_message("<span class='warning'>[user] nie udaje się wyłączyć [src]!</span>", "<span class='warning'>Nie udaje ci się wyłączyć [src]!</span>")
		if(!power_cell?.use(power_usage_per_teleport))
			return TRUE
		user.electrocute_act(40, src)
		return TRUE
	if(QDELETED(src))
		return TRUE
	//Deactivate it
	var/removed_power_cell = power_cell
	set_cell(null)
	var/obj/item/created = new /obj/item/bluespace_anchor(get_turf(src), removed_power_cell)
	user.put_in_active_hand(created)
	qdel(src)
	return TRUE

/obj/machinery/bluespace_anchor/proc/try_activate(atom/teleatom)
	//Check power
	if(!power_cell?.use(power_usage_per_teleport))
		return FALSE
	//Update icon
	update_icon()
	flick("anchor_pulse", src)
	//Spark and shock people adjacent
	for(var/mob/living/L in view(1, src))
		Beam(L, icon_state = "lightning[rand(1,12)]", time = 5, maxdistance = INFINITY)
		var/shock_damage = min(round(power_usage_per_teleport / 600), 90) + rand(-5, 5)
		L.electrocute_act(shock_damage, src)
	// Give feedback
	if(teleatom)
		do_sparks(5, FALSE, teleatom)
	playsound(src, 'sound/magic/repulse.ogg', 80, TRUE)
	if(ismob(teleatom))
		to_chat(teleatom, "<span class='warning'>Czujesz, jakby coś trzymało cię w miejscu.</span>")
	return TRUE

/obj/machinery/bluespace_anchor/proc/set_cell(cell)
	if(power_cell)
		power_cell.forceMove(get_turf(src))
	power_cell = cell
	if(power_cell)
		power_cell.forceMove(src)
	update_icon()

/obj/item/bluespace_anchor
	name = "kotwica bluespace"
	desc = "Przenośne urządzenie, które po rozłożeniu stabilizuje niestabilny bluespace wokół siebie i nie dopuszcza do teleportacji. Zużywa dużo energii."
	icon = 'aquila/icons/obj/science/bluespace_anchor.dmi'
	icon_state = "anchor_undeployed"
	item_state = "electronic"
	lefthand_file = 'icons/mob/inhands/misc/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/misc/devices_righthand.dmi'
	w_class = WEIGHT_CLASS_NORMAL
	slot_flags = ITEM_SLOT_BELT

	var/obj/item/stock_parts/cell/power_cell

/obj/item/bluespace_anchor/Initialize(mapload, obj/item/stock_parts/cell/cell)
	. = ..()
	set_cell(cell)

/obj/item/bluespace_anchor/Destroy()
	//Delete the power cell
	if(power_cell)
		QDEL_NULL(power_cell)
	return ..()

/obj/item/bluespace_anchor/proc/set_cell(cell)
	if(power_cell)
		power_cell.forceMove(get_turf(src))
	power_cell = cell
	if(power_cell)
		power_cell.forceMove(src)

/obj/item/bluespace_anchor/screwdriver_act(mob/living/user, obj/item/I)
	if(!power_cell)
		to_chat(user, "<span class='notice'>W [src] nie ma ogniwa.</span>")
		return TRUE
	to_chat(user, "<span class='notice'>Wyjmujesz ogniwo z [src].</span>")
	set_cell(null)
	return TRUE

/obj/item/bluespace_anchor/attack_self(mob/user)
	user.visible_message("<span class='notice'>[user] zaczyna rozkładać [src].</span>", "<span class='notice'>Zaczynasz rozkładać [src]...</span>")
	if(!do_after(user, 4 SECONDS, target = src))
		return
	if(QDELETED(src))
		return
	var/stored_cell = power_cell
	set_cell(null)
	new /obj/machinery/bluespace_anchor(get_turf(user), stored_cell)
	qdel(src)

/obj/item/bluespace_anchor/attackby(obj/item/I, mob/living/user, params)
	var/obj/item/stock_parts/cell/cell = I
	if(!istype(cell))
		return ..()
	if(power_cell)
		to_chat(user, "<span class='notice'>Najpierw wyjmij ogniwo z [src]!</span>")
		return
	if(!user.transferItemToLoc(cell, src))
		return
	set_cell(cell)
	to_chat(user, "<span class='notice'>Wkładasz [cell] do [src].</span>")

/datum/design/bluespace_anchor
	name = "Kotwica bluespace"
	desc = "Potężna kotwica, która stabilizuje zaburzenia bluespace i nie dopuszcza do teleportacji w pobliżu."
	id = "bluespace_anchor"
	build_type = PROTOLATHE
	materials = list(/datum/material/silver = 12000, /datum/material/bluespace = 2000)
	build_path = /obj/item/bluespace_anchor
	category = list("Bluespace Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/micro_bluespace/New() // kotwica bluespace: w Bee osobny węzeł „Stabilizacja bluespace” za tym
	. = ..()
	design_ids += "bluespace_anchor"

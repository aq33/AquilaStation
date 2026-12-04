// AQUILA - wykopaliska (nauka, PR B, XA3): kopacz, badacz i odzyskiwacz.
// Na wzór Nova Sector (modular_nova/modules/xenoarch/code/modules/research/xenoarch/xenoarch_machine.dm, AGPLv3) i Skyrata
// (odzyskiwacz jako maszyna). Sprite'y Nova Sector xenoarch_machines.dmi (CC-BY-SA 3.0) w aquila/icons/obj/excavation/machines.dmi.
// Zmiany względem Novy:
// - badacz zamiast własnej waluty i nagród (skrzynia nekropolii, kryształ, dysk BEPIS) daje od razu punkty badań
//   i odkryć do techwebu (D14);
// - odzyskiwacz to maszyna, a nie pędzel (D13): zamienia uszkodzone znalezisko w działający przedmiot z jego rodzaju;
// - bez umiejętności archeologii; szybkość zależy od części.

/obj/machinery/excavation
	name = "maszyna wykopaliskowa"
	icon = 'aquila/icons/obj/excavation/machines.dmi'
	icon_state = "basic"
	density = TRUE
	anchored = TRUE
	layer = BELOW_OBJ_LAYER
	use_power = IDLE_POWER_USE
	idle_power_usage = 100
	active_power_usage = 500
	pass_flags = PASSTABLE
	/// Bazowy czas obróbki jednej rzeczy
	var/base_process_time = 10 SECONDS
	/// Czas obróbki po uwzględnieniu części
	var/process_time = 10 SECONDS
	/// Kiedy skończy się obróbka bieżącej rzeczy
	var/next_process = 0
	/// Typy, które maszyna przyjmuje
	var/list/accepted_types = list(/obj/item/excavation_rock)

/obj/machinery/excavation/RefreshParts()
	var/rating = 0
	for(var/obj/item/stock_parts/manipulator/M in component_parts)
		rating += M.rating
	process_time = max(2 SECONDS, base_process_time / max(1, rating))

/obj/machinery/excavation/examine(mob/user)
	. = ..()
	. += span_notice("W środku czeka na obróbkę: [length(queued_items())]. Jedna rzecz trwa ok. [DisplayTimeText(process_time)].")
	. += span_notice("Włóż rzeczy ręką albo wysyp całą torbę wykopaliskową. Pusta ręka wyjmuje wszystko.")

/obj/machinery/excavation/proc/queued_items()
	. = list()
	for(var/obj/item/I in contents)
		if(I in component_parts)
			continue
		if(is_type_in_list(I, accepted_types))
			. += I

/obj/machinery/excavation/attackby(obj/item/I, mob/living/user, params)
	if(default_deconstruction_screwdriver(user, icon_state, icon_state, I))
		return
	if(default_deconstruction_crowbar(I))
		return
	if(default_unfasten_wrench(user, I))
		return
	if(user.combat_mode || (I.item_flags & ABSTRACT))
		return ..()
	if(istype(I, /obj/item/storage/bag/excavation))
		var/moved = 0
		for(var/obj/item/content in I.contents)
			if(is_type_in_list(content, accepted_types) && SEND_SIGNAL(I, COMSIG_TRY_STORAGE_TAKE, content, src))
				moved++
		balloon_alert(user, moved ? "włożono: [moved]" : "nic do włożenia")
		return
	if(is_type_in_list(I, accepted_types))
		if(!user.transferItemToLoc(I, src))
			return
		balloon_alert(user, "włożono")
		return
	return ..()

/obj/machinery/excavation/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	var/list/items = queued_items()
	if(!length(items))
		balloon_alert(user, "pusto")
		return
	if(tgui_alert(user, "Wyjąć wszystko z [name]?", name, list("Tak", "Nie")) != "Tak")
		return
	var/turf/T = get_turf(src)
	for(var/obj/item/I as anything in queued_items())
		I.forceMove(T)
	balloon_alert(user, "wyjęto")

/obj/machinery/excavation/process(delta_time)
	if(machine_stat & (NOPOWER|BROKEN) || !anchored || panel_open)
		next_process = 0
		return
	var/list/items = queued_items()
	if(!length(items))
		next_process = 0
		use_power = IDLE_POWER_USE
		return
	use_power = ACTIVE_POWER_USE
	if(!next_process)
		next_process = world.time + process_time
		return
	if(world.time < next_process)
		return
	next_process = 0
	process_item(items[1])

/// Obróbka jednej rzeczy
/obj/machinery/excavation/proc/process_item(obj/item/I)
	return

// ---------------------------------------------------------------- kopacz

/obj/machinery/excavation/digger
	name = "kopacz automatyczny"
	desc = "Maszyna, która powoli i bezpiecznie skuwa dziwne skały aż do znaleziska. Wolniejsza od wprawnej ręki, ale nigdy nie skuje za głęboko."
	icon_state = "digger"
	circuit = /obj/item/circuitboard/machine/excavation_digger
	base_process_time = 60 SECONDS

/obj/machinery/excavation/digger/process_item(obj/item/excavation_rock/rock)
	var/datum/component/excavatable/dig = rock.GetComponent(/datum/component/excavatable)
	if(!dig)
		rock.forceMove(get_turf(src))
		return
	rock.forceMove(get_turf(src))
	dig.dug_depth = dig.item_depth
	dig.reveal(null)
	playsound(src, 'sound/machines/ding.ogg', 30, TRUE)

// ---------------------------------------------------------------- badacz

/obj/machinery/excavation/researcher
	name = "badacz znalezisk"
	desc = "Maszyna, która rozkłada dziwne skały, uszkodzone znaleziska i skamieliny na dane naukowe. Zamienia je w punkty badań i odkryć."
	icon_state = "researcher"
	circuit = /obj/item/circuitboard/machine/excavation_researcher
	base_process_time = 8 SECONDS
	accepted_types = list(/obj/item/excavation_rock, /obj/item/excavation_broken, /obj/item/excavation_fossil)
	/// Suma punktów oddanych do techwebu
	var/total_points = 0

/obj/machinery/excavation/researcher/examine(mob/user)
	. = ..()
	. += span_notice("Dotąd oddał [total_points] punktów badań.")

/obj/machinery/excavation/researcher/process_item(obj/item/I)
	var/list/points = excavation_research_points(I)
	qdel(I)
	if(!length(points))
		return
	SSresearch.science_tech.add_point_list(points)
	total_points += points[TECHWEB_POINT_TYPE_GENERIC]
	playsound(src, 'sound/machines/terminal_success.ogg', 30, TRUE)
	say("Przeanalizowano znalezisko: [points[TECHWEB_POINT_TYPE_GENERIC]] punktów badań i [points[TECHWEB_POINT_TYPE_DISCOVERY]] punktów odkryć.")

/// Punkty za znalezisko w badaczu (D14, skamieliny D15: 300–800)
/proc/excavation_research_points(obj/item/I)
	if(istype(I, /obj/item/excavation_fossil))
		var/obj/item/excavation_fossil/fossil = I
		return list(TECHWEB_POINT_TYPE_GENERIC = fossil.research_value, TECHWEB_POINT_TYPE_DISCOVERY = 100)
	if(istype(I, /obj/item/excavation_broken))
		return list(TECHWEB_POINT_TYPE_GENERIC = 400, TECHWEB_POINT_TYPE_DISCOVERY = 150)
	if(istype(I, /obj/item/excavation_rock))
		var/obj/item/excavation_rock/rock = I
		return list(TECHWEB_POINT_TYPE_GENERIC = 100 * rock.tier, TECHWEB_POINT_TYPE_DISCOVERY = 50)
	return list()

// ---------------------------------------------------------------- odzyskiwacz

/obj/machinery/excavation/recoverer
	name = "odzyskiwacz znalezisk"
	desc = "Maszyna, która oczyszcza i składa uszkodzone znaleziska. Z każdego wychodzi działający, choć zużyty przedmiot."
	icon_state = "recoverer"
	circuit = /obj/item/circuitboard/machine/excavation_recoverer
	base_process_time = 30 SECONDS
	accepted_types = list(/obj/item/excavation_broken)

/obj/machinery/excavation/recoverer/process_item(obj/item/excavation_broken/broken)
	var/turf/T = get_turf(src)
	var/atom/movable/recovered = broken.recover(T)
	qdel(broken)
	if(recovered)
		playsound(src, 'sound/machines/ding.ogg', 30, TRUE)
		visible_message(span_notice("[src] wydaje odzyskany przedmiot: [recovered.name]."))

/// Uszkodzone znalezisko: odzyskiwacz zamienia je w przedmiot z puli jego rodzaju (GLOB.excavation_recover_loot)
/obj/item/excavation_broken
	name = "uszkodzone znalezisko"
	desc = "Zniszczony, zapieczony w skale przedmiot. Odzyskiwacz znalezisk mógłby go oczyścić i złożyć z powrotem."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "basic_recover"
	w_class = WEIGHT_CLASS_NORMAL
	item_price = 300
	/// Klucz puli w GLOB.excavation_recover_loot
	var/category = "tech"

/obj/item/excavation_broken/proc/recover(turf/T)
	var/list/pool = GLOB.excavation_recover_loot[category]
	if(!length(pool))
		return null
	return excavation_spawn_find(pickweight(pool), T)

/obj/item/excavation_broken/weapon
	name = "uszkodzona obca broń"
	desc = "Pogięta, zapieczona w skale broń obcej roboty. Po oczyszczeniu w odzyskiwaczu może nawet działać, choć raczej nie najlepiej."
	icon_state = "recover_weapon"
	category = "weapon"

/obj/item/excavation_broken/tech
	name = "uszkodzone obce urządzenie"
	desc = "Zniszczone urządzenie obcej roboty. Odzyskiwacz znalezisk może je złożyć z powrotem."
	icon_state = "recover_tech"
	category = "tech"

// ---------------------------------------------------------------- płytki i projekty

/obj/item/circuitboard/machine/excavation_digger
	name = "kopacz automatyczny (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/excavation/digger
	req_components = list(
		/obj/item/stock_parts/manipulator = 2,
		/obj/item/stock_parts/matter_bin = 1,
		/obj/item/stack/sheet/glass = 1,
	)

/obj/item/circuitboard/machine/excavation_researcher
	name = "badacz znalezisk (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/excavation/researcher
	req_components = list(
		/obj/item/stock_parts/manipulator = 1,
		/obj/item/stock_parts/scanning_module = 2,
		/obj/item/stack/sheet/glass = 1,
	)

/obj/item/circuitboard/machine/excavation_recoverer
	name = "odzyskiwacz znalezisk (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/excavation/recoverer
	req_components = list(
		/obj/item/stock_parts/manipulator = 2,
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stack/sheet/glass = 1,
	)

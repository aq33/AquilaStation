// AQUILA - wykopaliska (nauka, PR B, XA5): pole zawieszenia chroniące kruche znaleziska (D20).

/obj/effect/suspension_field
	name = "pole zawieszenia"
	desc = "Migoczące pole, które utrzymuje w bezruchu wszystko, co się w nim znajdzie. Kruche znaleziska nie rozsypią się w nim przy odsłanianiu."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shield2"
	alpha = 110
	anchored = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER

/// Generator pola zawieszenia: na ogniwie rozstawia pole na swoim polu i polach wokół (Bay suspension_generator)
/obj/machinery/suspension_generator
	name = "generator pola zawieszenia"
	desc = "Przenośny generator na ogniwo. Przykręcony obok głazu rozstawia wokół siebie pole, które nie pozwala kruchym znaleziskom się rozsypać."
	icon = 'aquila/icons/obj/excavation/machines.dmi'
	icon_state = "suspension"
	density = TRUE
	anchored = FALSE
	use_power = NO_POWER_USE
	circuit = /obj/item/circuitboard/machine/suspension_generator
	/// Ogniwo zasilające
	var/obj/item/stock_parts/cell/cell
	/// Rozstawione pola
	var/list/fields = list()
	/// Zużycie energii na sekundę
	var/power_per_second = 25

/obj/machinery/suspension_generator/Initialize(mapload)
	. = ..()
	cell = new /obj/item/stock_parts/cell/high(src)

/// Zbudowany z płytki nie dostaje darmowego ogniwa (inaczej rozbieranie i składanie dawałoby ogniwa bez końca)
/obj/machinery/suspension_generator/on_construction()
	QDEL_NULL(cell)
	return ..()

/obj/machinery/suspension_generator/Destroy()
	deactivate()
	QDEL_NULL(cell)
	return ..()

/obj/machinery/suspension_generator/examine(mob/user)
	. = ..()
	. += span_notice("Pole jest [length(fields) ? "włączone" : "wyłączone"]. Ogniwo: [cell ? "[round(cell.percent())]%" : "brak"].")
	. += span_notice("Klucz przykręca, łom wyjmuje ogniwo, pusta ręka włącza pole.")
	. += span_notice("Przy otwartym panelu łom rozbiera maszynę.")

/obj/machinery/suspension_generator/update_icon_state()
	. = ..()
	if(length(fields))
		icon_state = "suspension_on"
	else
		icon_state = anchored ? "suspension_wrenched" : "suspension"

/obj/machinery/suspension_generator/wrench_act(mob/living/user, obj/item/I)
	. = TRUE
	if(length(fields))
		balloon_alert(user, "najpierw wyłącz pole")
		return
	if(!I.use_tool(src, user, 1 SECONDS, volume = 50))
		return
	anchored = !anchored
	balloon_alert(user, anchored ? "przykręcono" : "odkręcono")
	update_appearance()

/obj/machinery/suspension_generator/crowbar_act(mob/living/user, obj/item/I)
	. = TRUE
	// Otwarty panel: łom rozbiera maszynę (ogniwo wypada obok)
	if(panel_open)
		deactivate()
		cell?.forceMove(drop_location())
		cell = null
		default_deconstruction_crowbar(I)
		return
	if(!cell)
		balloon_alert(user, "brak ogniwa")
		return
	deactivate()
	user.put_in_hands(cell)
	cell = null
	balloon_alert(user, "wyjęto ogniwo")

/obj/machinery/suspension_generator/attackby(obj/item/I, mob/living/user, params)
	if(!length(fields) && default_deconstruction_screwdriver(user, icon_state, icon_state, I))
		return
	if(istype(I, /obj/item/stock_parts/cell) && !user.combat_mode)
		if(cell)
			balloon_alert(user, "już jest ogniwo")
			return
		if(!user.transferItemToLoc(I, src))
			return
		cell = I
		balloon_alert(user, "włożono ogniwo")
		return
	return ..()

/obj/machinery/suspension_generator/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(length(fields))
		deactivate()
		balloon_alert(user, "pole wyłączone")
		return
	if(!anchored)
		balloon_alert(user, "najpierw przykręć")
		return
	if(!cell?.charge)
		balloon_alert(user, "brak energii")
		return
	activate()
	balloon_alert(user, "pole włączone")

/obj/machinery/suspension_generator/proc/activate()
	for(var/turf/T in range(1, src))
		if(T.density)
			continue
		fields += new /obj/effect/suspension_field(T)
	playsound(src, 'sound/machines/terminal_on.ogg', 50, TRUE)
	update_appearance()

/obj/machinery/suspension_generator/proc/deactivate()
	if(!length(fields))
		return
	QDEL_LIST(fields)
	playsound(src, 'sound/machines/terminal_off.ogg', 50, TRUE)
	update_appearance()

/obj/machinery/suspension_generator/process(delta_time)
	if(!length(fields))
		return
	if(!cell?.use(power_per_second * delta_time))
		deactivate()

/obj/item/circuitboard/machine/suspension_generator
	name = "generator pola zawieszenia (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/suspension_generator
	req_components = list(
		/obj/item/stock_parts/capacitor = 2,
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stack/cable_coil = 5,
	)

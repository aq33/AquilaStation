// Przenośna jednostka grawitacji, port z tg (code/game/machinery/portagrav.dm).
// Zamiast pola grawitacji z tg używa naszej aury grawitacji (/datum/component/gravity_aura, jak szczelina karpi),
// więc grawitację dostają żywe istoty w zasięgu, a nie kafelki.

/obj/machinery/power/portagrav
	name = "przenośna jednostka grawitacji"
	desc = "Wytwarza grawitację wokół siebie. Zasilana z ogniwa albo z kabla. Przed użyciem trzeba ją przykręcić."
	icon = 'aquila/icons/obj/machines/portagrav.dmi'
	icon_state = "portagrav"
	base_icon_state = "portagrav"
	anchored = FALSE
	density = TRUE
	interaction_flags_machine = INTERACT_MACHINE_ALLOW_SILICON
	max_integrity = 250
	armor = list("melee" = 10, "bullet" = 0, "laser" = 0, "energy" = 0, "bomb" = 40, "bio" = 0, "rad" = 0, "fire" = 100, "acid" = 0, "stamina" = 0, "bleed" = 0)
	circuit = /obj/item/circuitboard/machine/portagrav
	/// Ogniwo, a przy starcie typ ogniwa do stworzenia
	var/obj/item/stock_parts/cell/cell = /obj/item/stock_parts/cell/high
	/// Czy jednostka jest włączona
	var/on = FALSE
	/// Czy bierze prąd z kabla zamiast z ogniwa
	var/wire_mode = FALSE
	/// Siła wytwarzanej grawitacji
	var/grav_strength = STANDARD_GRAVITY
	/// Zasięg w kratkach
	var/range = 4
	/// Największy zasięg, zależny od kondensatorów
	var/max_range = 6
	/// Pobór mocy (W) na każdą kratkę zasięgu, zależny od mikrolaserów
	var/draw_per_range = 1000

/obj/machinery/power/portagrav/Initialize(mapload)
	. = ..()
	if(ispath(cell))
		cell = new cell(src)
	if(anchored && wire_mode)
		connect_to_network()

/obj/machinery/power/portagrav/Destroy()
	turn_off()
	QDEL_NULL(cell)
	return ..()

/obj/machinery/power/portagrav/on_construction()
	QDEL_NULL(cell)
	return ..()

/obj/machinery/power/portagrav/on_deconstruction()
	if(cell)
		component_parts += cell
		cell = null
	return ..()

/obj/machinery/power/portagrav/get_cell()
	return cell

/obj/machinery/power/portagrav/update_icon_state()
	icon_state = panel_open ? "[base_icon_state]_o" : base_icon_state
	return ..()

/obj/machinery/power/portagrav/update_overlays()
	. = ..()
	if(anchored)
		. += "portagrav_anchors"
	if(on)
		. += "portagrav_lights"
		. += "activated"

/obj/machinery/power/portagrav/examine(mob/user)
	. = ..()
	. += "Jest [on ? "włączona" : "wyłączona"]."
	. += "Miernik ładunku pokazuje: [cell ? "[round(cell.percent(), 1)]%" : "BRAK OGNIWA"]."
	. += "Jest [anchored ? "przykręcona" : "odkręcona"]."
	if(in_range(user, src) || isobserver(user))
		. += "<span class='notice'>Kliknij [user.secondary_click_text()], aby ją [on ? "wyłączyć" : "włączyć"].</span>"

/obj/machinery/power/portagrav/RefreshParts()
	var/power_usage = initial(draw_per_range)
	for(var/obj/item/stock_parts/micro_laser/laser in component_parts)
		power_usage -= initial(draw_per_range) / 10 * (laser.rating - 1)
	draw_per_range = power_usage
	var/new_range = 4
	for(var/obj/item/stock_parts/capacitor/capacitor in component_parts)
		new_range += capacitor.rating
	max_range = new_range
	range = min(range, max_range)
	update_field()

/// Pobór mocy w watach przy obecnym zasięgu
/obj/machinery/power/portagrav/proc/get_draw()
	return draw_per_range * range

/obj/machinery/power/portagrav/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/stock_parts/cell))
		if(!panel_open)
			balloon_alert(user, "najpierw otwórz właz!")
			return
		if(cell)
			balloon_alert(user, "ogniwo już jest w środku!")
			return
		if(!user.transferItemToLoc(I, src))
			return
		cell = I
		SStgui.update_uis(src)
		return
	if(default_deconstruction_screwdriver(user, "[base_icon_state]_o", base_icon_state, I))
		update_appearance()
		return
	if(default_deconstruction_crowbar(I))
		return
	if(I.tool_behaviour == TOOL_WRENCH)
		if(on)
			balloon_alert(user, "najpierw ją wyłącz!")
			return
		if(default_unfasten_wrench(user, I) == SUCCESSFUL_UNFASTEN)
			if(anchored && wire_mode)
				connect_to_network()
			else
				disconnect_from_network()
			update_appearance()
		return
	return ..()

/obj/machinery/power/portagrav/attack_hand(mob/living/carbon/user, list/modifiers)
	if(panel_open && cell && istype(user) && !user.combat_mode && user.put_in_hands(cell))
		cell = null
		SStgui.update_uis(src)
		return TRUE
	return ..()

/obj/machinery/power/portagrav/attack_hand_secondary(mob/user, list/modifiers)
	if(!can_interact(user))
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	toggle_on(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/power/portagrav/emag_act(mob/user)
	if(obj_flags & EMAGGED)
		return FALSE
	obj_flags |= EMAGGED
	visible_message("<span class='warning'>[src] sypie iskrami!</span>")
	do_sparks(3, FALSE, src)
	if(user)
		balloon_alert(user, "odblokowano niebezpieczną grawitację")
		log_game("[key_name(user)] emagged [src] at [AREACOORD(src)]")
	return TRUE

/obj/machinery/power/portagrav/proc/toggle_on(mob/user)
	if(on)
		turn_off(user)
	else
		turn_on(user)

/obj/machinery/power/portagrav/proc/has_enough_power()
	if(wire_mode)
		return surplus() >= get_draw()
	return cell?.charge >= get_draw() * GLOB.CELLRATE

/obj/machinery/power/portagrav/proc/turn_on(mob/user)
	if(!anchored)
		if(user)
			balloon_alert(user, "nie jest przykręcona!")
		return FALSE
	if(!has_enough_power())
		if(user)
			balloon_alert(user, "za mało prądu!")
		return FALSE
	if(user)
		balloon_alert(user, "włączono")
	on = TRUE
	START_PROCESSING(SSmachines, src)
	update_field()
	update_appearance()
	return TRUE

/obj/machinery/power/portagrav/proc/turn_off(mob/user)
	if(!on)
		return
	on = FALSE
	if(user)
		balloon_alert(user, "wyłączono")
	STOP_PROCESSING(SSmachines, src)
	update_field()
	update_appearance()

/obj/machinery/power/portagrav/process(delta_time)
	if(!on || !anchored)
		turn_off()
		return PROCESS_KILL
	if(wire_mode)
		if(powernet && surplus() >= get_draw())
			add_load(get_draw())
		else
			turn_off()
	else if(!cell?.use(get_draw() * GLOB.CELLRATE))
		turn_off()

/// Zakłada aurę grawitacji albo poprawia zasięg i siłę już działającej, a zdejmuje ją, gdy jednostka jest wyłączona
/obj/machinery/power/portagrav/proc/update_field()
	var/datum/component/gravity_aura/aura = GetComponent(/datum/component/gravity_aura)
	if(!on)
		if(aura)
			qdel(aura)
		return
	if(!aura)
		AddComponent(/datum/component/gravity_aura, range = range, requires_visibility = FALSE, gravity_strength = grav_strength)
		return
	// Zmiana ustawień działającej jednostki bez zdejmowania aury: moby w zasięgu nie tracą grawitacji między tickami
	aura.range = range
	aura.aq_set_strength(grav_strength)

/obj/machinery/power/portagrav/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Portagrav", name)
		ui.set_autoupdate(TRUE)
		ui.open()

/obj/machinery/power/portagrav/ui_data(mob/user)
	. = list()
	if(cell)
		.["percentage"] = round(cell.percent(), 1)
	.["gravity"] = grav_strength
	.["range"] = range
	.["maxrange"] = max_range
	.["on"] = on
	.["wiremode"] = wire_mode
	.["draw"] = display_power(get_draw())

/obj/machinery/power/portagrav/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	playsound(src, 'sound/machines/terminal_button07.ogg', 45, TRUE)
	switch(action)
		if("adjust_grav")
			var/adjustment = text2num(params["adjustment"])
			if(isnull(adjustment))
				return
			var/bonus = (obj_flags & EMAGGED) ? 2 : 0
			var/result = clamp(grav_strength + adjustment, 0, GRAVITY_DAMAGE_TRESHOLD - 1 + bonus)
			if(result == grav_strength)
				return
			grav_strength = result
			update_field()
			return TRUE
		if("toggle_power")
			toggle_on(usr)
			return TRUE
		if("toggle_wire")
			wire_mode = !wire_mode
			if(wire_mode && anchored)
				connect_to_network()
			else
				disconnect_from_network()
			return TRUE
		if("adjust_range")
			var/adjustment = text2num(params["adjustment"])
			if(isnull(adjustment))
				return
			var/result = clamp(range + adjustment, 0, max_range)
			if(result == range)
				return
			range = result
			update_field()
			return TRUE

/obj/machinery/power/portagrav/anchored
	anchored = TRUE

/obj/item/circuitboard/machine/portagrav
	name = "przenośna jednostka grawitacji (płytka maszyny)"
	icon_state = "engineering"
	build_path = /obj/machinery/power/portagrav
	req_components = list(
		/obj/item/stock_parts/capacitor = 2,
		/obj/item/stock_parts/micro_laser = 2,
		/obj/item/stack/sheet/glass = 1)
	needs_anchored = FALSE

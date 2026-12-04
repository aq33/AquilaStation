// Generator tarczy atmosferycznej z tg (code/game/machinery/atmos_field_gen.dm, code/datums/wires/atmosshieldgen.dm).
// Dwa generatory zwrócone do siebie (najwyżej 3 kafelki odstępu przy zwykłym laserze) rozpinają między sobą
// holograficzną tarczę: ludzie i przedmioty przechodzą, gaz nie. Zasilany z APC (kanał środowiska), każdy kafelek pola
// pobiera prąd. Po utracie zasilania czeka i włącza się sam, gdy prąd wróci. Kartą z dostępem do śluz zewnętrznych albo
// sprzętu maszynowni blokuje się sterowanie (karta albo prawy klik ręką; w starych intencjach: intencja rozbrajania).
// Różnice względem tg: zwykłe process() zamiast wczesnego przetwarzania maszyn, pole bez systemu wygładzania
// (kafelki dobierają stan ikony same, bo leżą w jednej linii), zmianę kafelka na ścianę sprawdza process().

/// Wyłączony
#define ATMOS_SHIELDGEN_INACTIVE 0
/// Czeka na prąd albo na drugi generator
#define ATMOS_SHIELDGEN_WANTPOWER 1
/// Działa
#define ATMOS_SHIELDGEN_ACTIVE 2

/obj/machinery/atmos_shield_gen
	name = "generator tarczy atmosferycznej"
	desc = "Póki działa, rozpina tarczę atmosferyczną w linii między sobą a drugim generatorem, gdy oba są zwrócone do siebie. Zasilany z APC. Pola nie może przegradzać ściana ani inna tarcza. Gdy zabraknie prądu, włączy się sam po jego powrocie."
	icon = 'aquila/icons/obj/machines/atmos_shield_gen.dmi'
	icon_state = "atmosshield"
	density = FALSE
	anchored = TRUE
	layer = ABOVE_MOB_LAYER
	use_power = IDLE_POWER_USE
	idle_power_usage = 50
	active_power_usage = 1000
	power_channel = AREA_USAGE_ENVIRON
	circuit = /obj/item/circuitboard/machine/atmos_shield_gen
	req_one_access = list(ACCESS_EXTERNAL_AIRLOCKS, ACCESS_ENGINE_EQUIP)
	armor = list("melee" = 50, "bullet" = 0, "laser" = 0, "energy" = 0, "bomb" = 0, "bio" = 0, "rad" = 0, "fire" = 100, "acid" = 50, "stamina" = 0, "bleed" = 0)
	/// Czy sterowanie jest zablokowane
	var/locked = FALSE
	/// Stan generatora (ATMOS_SHIELDGEN_*)
	var/on = ATMOS_SHIELDGEN_INACTIVE
	/// Największa odległość do drugiego generatora w kafelkach
	var/max_range = 3
	/// Kafelki pola, które rozpiął ten generator
	var/list/fields = list()
	/// Generator, który rozpiął pole, gdy ten jest drugim końcem
	var/obj/machinery/atmos_shield_gen/master = null

/obj/machinery/atmos_shield_gen/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/simple_rotation)
	wires = new /datum/wires/atmosshieldgen(src)

/obj/machinery/atmos_shield_gen/Destroy()
	QDEL_LIST(fields)
	master?.turn_off()
	change_master(null)
	QDEL_NULL(wires)
	return ..()

/obj/machinery/atmos_shield_gen/examine(mob/user)
	. = ..()
	if(!in_range(user, src) && !isobserver(user))
		return
	. += "<span class='notice'>Wyświetlacz stanu: [on ? "działa" : "wyłączony"].</span>"
	if(locked)
		. += "<span class='warning'><b>ZABLOKOWANY</b></span>"
		return
	. += "<span class='notice'>Najdłuższe pole: [max_range] kafelki.</span>"
	. += "<span class='notice'>Klapę serwisową można [panel_open ? "zamknąć" : "otworzyć"] <b>śrubokrętem</b>.</span>"
	if(panel_open)
		. += "<span class='notice'>Da się go rozebrać <b>łomem</b>.</span>"

/obj/machinery/atmos_shield_gen/RefreshParts()
	. = ..()
	var/capacitor_rating = 1
	for(var/obj/item/stock_parts/capacitor/capacitor in component_parts)
		capacitor_rating = capacitor.rating
	active_power_usage = initial(active_power_usage) / capacitor_rating
	for(var/obj/item/stock_parts/micro_laser/laser in component_parts)
		max_range = laser.rating + 2

/obj/machinery/atmos_shield_gen/update_icon()
	cut_overlays()
	if((machine_stat & NOPOWER) || !on)
		return
	add_overlay(on == ATMOS_SHIELDGEN_ACTIVE ? "active" : "wantpower")

/obj/machinery/atmos_shield_gen/power_change()
	. = ..()
	update_icon()

/obj/machinery/atmos_shield_gen/screwdriver_act(mob/living/user, obj/item/I)
	if(!panel_open && locked)
		balloon_alert(user, "zablokowany!")
		return TRUE
	default_deconstruction_screwdriver(user, icon_state, icon_state, I)
	return TRUE

/obj/machinery/atmos_shield_gen/crowbar_act(mob/living/user, obj/item/I)
	if(on)
		balloon_alert(user, "najpierw wyłącz!")
		return TRUE
	return default_deconstruction_crowbar(I)

/obj/machinery/atmos_shield_gen/wrench_act(mob/living/user, obj/item/I)
	if(on)
		balloon_alert(user, "najpierw wyłącz!")
		return TRUE
	if(locked)
		balloon_alert(user, "najpierw odblokuj!")
		return TRUE
	if(default_unfasten_wrench(user, I) == SUCCESSFUL_UNFASTEN && !anchored)
		turn_off()
	return TRUE

/obj/machinery/atmos_shield_gen/attackby(obj/item/I, mob/user, params)
	add_fingerprint(user)
	if(is_wire_tool(I) && panel_open)
		wires.interact(user)
		return TRUE
	if(I.GetID())
		toggle_lock(user)
		return TRUE
	return ..()

/obj/machinery/atmos_shield_gen/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!anchored)
		balloon_alert(user, "nieprzykręcony!")
		return
	if(locked && !issilicon(user))
		balloon_alert(user, "zablokowany!")
		return
	toggle(user)

/obj/machinery/atmos_shield_gen/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	toggle_lock(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/atmos_shield_gen/attack_ai(mob/user)
	return attack_hand(user)

/obj/machinery/atmos_shield_gen/attack_ai_secondary(mob/user, list/modifiers)
	return attack_hand_secondary(user, modifiers)

/obj/machinery/atmos_shield_gen/attack_robot(mob/user)
	return attack_hand(user)

/obj/machinery/atmos_shield_gen/attack_robot_secondary(mob/user, list/modifiers)
	return attack_hand_secondary(user, modifiers)

/// Blokuje albo odblokowuje sterowanie (potrzebny dostęp)
/obj/machinery/atmos_shield_gen/proc/toggle_lock(mob/user)
	if(!allowed(user))
		balloon_alert(user, "brak dostępu!")
		return FALSE
	locked = !locked
	balloon_alert(user, locked ? "zablokowany" : "odblokowany")
	return TRUE

/obj/machinery/atmos_shield_gen/process(delta_time)
	if(on == ATMOS_SHIELDGEN_ACTIVE && !powered())
		turn_off(power_failure = TRUE)
	else if(on == ATMOS_SHIELDGEN_WANTPOWER && powered())
		on = ATMOS_SHIELDGEN_ACTIVE
		update_icon()

	if(on != ATMOS_SHIELDGEN_ACTIVE)
		if(length(fields))
			QDEL_LIST(fields)
		return

	if(!isnull(master))
		if(master.on != ATMOS_SHIELDGEN_ACTIVE)
			turn_off()
		return

	if(length(fields))
		for(var/obj/effect/atmos_shield/field as anything in fields)
			if(QDELETED(field) || isclosedturf(field.loc))
				turn_off()
				return
		use_power(active_power_usage * length(fields))
		return
	try_make_fields()

/// Szuka drugiego generatora w linii przed sobą i rozpina pole. Zwraca TRUE, gdy pole powstało.
/obj/machinery/atmos_shield_gen/proc/try_make_fields()
	var/turf/current_turf = get_turf(src)
	var/obj/machinery/atmos_shield_gen/found_slave = null
	for(var/i in 1 to max_range + 1)
		if(isclosedturf(current_turf) || (locate(/obj/effect/atmos_shield) in current_turf))
			break
		for(var/obj/machinery/atmos_shield_gen/generator in current_turf)
			if(generator == src || !generator.powered() || generator.dir != REVERSE_DIR(dir) || !isnull(generator.master) || !generator.anchored)
				continue
			found_slave = generator
			break
		if(found_slave)
			break
		current_turf = get_step(current_turf, dir)

	if(isnull(found_slave))
		on = ATMOS_SHIELDGEN_WANTPOWER
		update_icon()
		return FALSE

	found_slave.change_master(src)
	var/list/line = getline(src, found_slave)
	var/line_length = length(line)
	for(var/i in 1 to line_length)
		var/connections = NONE
		if(i > 1)
			connections |= REVERSE_DIR(dir)
		if(i < line_length)
			connections |= dir
		fields += new /obj/effect/atmos_shield(line[i], src, connections)
	return TRUE

/obj/machinery/atmos_shield_gen/proc/toggle(mob/user)
	if(on)
		turn_off()
	else
		on = ATMOS_SHIELDGEN_WANTPOWER
		update_icon()
	if(user)
		balloon_alert(user, on ? "włączony" : "wyłączony")

/obj/machinery/atmos_shield_gen/proc/turn_off(power_failure = FALSE)
	if(!on)
		return
	if(power_failure)
		balloon_alert_to_viewers("brak prądu!")
		playsound(src, 'sound/machines/cryo_warning.ogg', 65)
	on = power_failure ? ATMOS_SHIELDGEN_WANTPOWER : ATMOS_SHIELDGEN_INACTIVE
	var/obj/machinery/atmos_shield_gen/old_master = master
	change_master(null)
	if(power_failure)
		on = ATMOS_SHIELDGEN_WANTPOWER
	old_master?.turn_off(power_failure)
	QDEL_LIST(fields)
	update_icon()

/// Ustawia generator, który rozpiął pole (i nasłuchuje jego usunięcia). Z generatorem głównym ten też działa.
/obj/machinery/atmos_shield_gen/proc/change_master(obj/machinery/atmos_shield_gen/new_master)
	if(master == new_master)
		return
	if(!isnull(master))
		UnregisterSignal(master, COMSIG_PARENT_QDELETING)
	if(isnull(new_master))
		master = null
		on = ATMOS_SHIELDGEN_INACTIVE
		update_icon()
		return
	master = new_master
	RegisterSignal(master, COMSIG_PARENT_QDELETING, PROC_REF(master_deleted))
	on = ATMOS_SHIELDGEN_ACTIVE
	update_icon()

/obj/machinery/atmos_shield_gen/proc/master_deleted(datum/source)
	SIGNAL_HANDLER
	turn_off()

/obj/machinery/atmos_shield_gen/active
	on = ATMOS_SHIELDGEN_WANTPOWER
	locked = TRUE

/// Kafelek tarczy atmosferycznej: przepuszcza ludzi i przedmioty, zatrzymuje gaz
/obj/effect/atmos_shield
	name = "tarcza atmosferyczna"
	desc = "Holograficzne pole, które zatrzymuje gaz, ale przepuszcza ludzi i przedmioty."
	icon = 'aquila/icons/obj/machines/atmos_shield_gen.dmi'
	icon_state = "field-0"
	density = FALSE
	anchored = TRUE
	CanAtmosPass = ATMOS_PASS_NO
	alpha = 80
	rad_insulation = RAD_LIGHT_INSULATION
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	light_range = 1.8
	light_power = 2
	light_color = "#FFA62B"
	/// Generator, który rozpiął to pole
	var/obj/machinery/atmos_shield_gen/owner

/obj/effect/atmos_shield/Initialize(mapload, obj/machinery/atmos_shield_gen/new_owner, connections = NONE)
	. = ..()
	owner = new_owner
	icon_state = "field-[connections]"
	var/turf/local = get_turf(src)
	ADD_TRAIT(local, TRAIT_FIREDOOR_STOP, REF(src))
	air_update_turf()

/obj/effect/atmos_shield/Destroy()
	owner = null
	var/turf/local = get_turf(src)
	if(local)
		REMOVE_TRAIT(local, TRAIT_FIREDOOR_STOP, REF(src))
	. = ..()
	local?.air_update_turf()

/obj/effect/atmos_shield/singularity_pull(S, current_size)
	owner?.turn_off()

/obj/effect/atmos_shield/singularity_act()
	owner?.turn_off()

/datum/wires/atmosshieldgen
	proper_name = "Generator tarczy atmosferycznej"
	holder_type = /obj/machinery/atmos_shield_gen

/datum/wires/atmosshieldgen/New(atom/holder)
	wires = list(WIRE_ACTIVATE)
	return ..()

/datum/wires/atmosshieldgen/interactable(mob/user)
	if(!..())
		return FALSE
	var/obj/machinery/atmos_shield_gen/generator = holder
	return generator.panel_open

/datum/wires/atmosshieldgen/on_pulse(wire)
	var/obj/machinery/atmos_shield_gen/generator = holder
	if(!generator.anchored)
		return
	generator.toggle()

/obj/item/circuitboard/machine/atmos_shield_gen
	name = "generator tarczy atmosferycznej (płytka maszyny)"
	icon_state = "engineering"
	build_path = /obj/machinery/atmos_shield_gen
	req_components = list(
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stock_parts/capacitor = 1)

/datum/design/board/atmos_shield_gen
	name = "Projekt maszyny (generator tarczy atmosferycznej)"
	desc = "Płytka generatora, który za prąd rozpina pole zatrzymujące gaz."
	id = "atmos_shield_gen"
	build_path = /obj/item/circuitboard/machine/atmos_shield_gen
	category = list("Engineering Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING | DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/emp_basic/New()
	. = ..()
	design_ids += "atmos_shield_gen"

#undef ATMOS_SHIELDGEN_INACTIVE
#undef ATMOS_SHIELDGEN_WANTPOWER
#undef ATMOS_SHIELDGEN_ACTIVE

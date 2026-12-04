// Szybki układacz płytek (RTD), port z tg/Monke (code/game/objects/items/rcd/RTD.dm), najprostsza wersja.
// Jak w oryginale: lewy klik na poszyciu kładzie wybrany wzór podłogi za materię, lewy klik na obsługiwanej podłodze
// kopiuje jej wzór, prawy klik (w starych intencjach: intencja rozbrajania) zdejmuje obsługiwaną podłogę do poszycia.
// Działa z odległości jak RCD z zasięgiem. Uzupełnia się tak jak RCD (żelazo, szkło, płytki, wkłady materii).
// Różnice: wzór wybiera się z menu kołowego (bez okna TGUI i bez obracania płytek), lista wzorów to nasze płytki
// okrętowe i stacyjne (tg ma swoje płytki z kierunkami, których nie mamy), bez przenoszenia dekali.

/// Czas położenia płytki zależny od jej kosztu
#define RTD_CONSTRUCTION_TIME(cost) ((cost * 0.15) SECONDS)
/// Czas zdjęcia płytki zależny od jej kosztu
#define RTD_DECONSTRUCTION_TIME(cost) ((cost * 0.25) SECONDS)

/obj/item/construction/rtd
	name = "szybki układacz płytek (RTD)"
	desc = "Szybko kładzie i zdejmuje płytki podłogowe. Lewy klik na poszyciu kładzie wybrany wzór, lewy klik na podłodze kopiuje jej wzór, a prawy klik zdejmuje podłogę. Uzupełnisz go żelazem, szkłem albo wkładami ze skompresowaną materią."
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	icon_state = "rtd"
	lefthand_file = 'aquila/icons/mob/inhands/engineering_techweb_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/engineering_techweb_righthand.dmi'
	item_state = "rtd"
	max_matter = 350
	slot_flags = ITEM_SLOT_BELT
	has_ammobar = TRUE
	/// Wybrany wzór (indeks w get_rtd_designs())
	var/selected_design = 1

/obj/item/construction/rtd/loaded
	matter = 350

/// Wzory podłóg: lista list(nazwa, typ płytki, koszt w jednostkach materii)
/obj/item/construction/rtd/proc/get_rtd_designs()
	var/static/list/designs = list(
		list("standardowa", /obj/item/stack/tile/plasteel, 4),
		list("kratkowana", /obj/item/stack/tile/grid, 5),
		list("żebrowana", /obj/item/stack/tile/ridge, 5),
		list("techniczna szara", /obj/item/stack/tile/techgrey, 5),
		list("techniczna kratkowana", /obj/item/stack/tile/techgrid, 5),
		list("techniczna ciemna", /obj/item/stack/tile/techmaint, 5),
		list("durastalowa", /obj/item/stack/tile/durasteel, 5),
		list("durastalowa nitowana", /obj/item/stack/tile/durasteel/riveted, 5),
		list("durastalowa wyściełana", /obj/item/stack/tile/durasteel/padded, 5),
		list("durastalowa techniczna", /obj/item/stack/tile/durasteel/techfloor, 5),
		list("monolityczna stalowa", /obj/item/stack/tile/durasteel/mono_steel, 5),
		list("monolityczna ciemna", /obj/item/stack/tile/durasteel/mono_dark, 5),
		list("monolityczna jasna", /obj/item/stack/tile/durasteel/mono_light, 5),
		list("drewniana", /obj/item/stack/tile/wood, 5),
		list("wykładzina", /obj/item/stack/tile/carpet, 5),
		list("wykładzina z nanowłókna", /obj/item/stack/tile/carpet/ship, 5),
		list("niebieskie obwody", /obj/item/stack/tile/circuit, 5),
		list("zielone obwody", /obj/item/stack/tile/circuit/green, 5),
	)
	return designs

/// Indeks wzoru, który kładzie podłogę danego typu (0, gdy RTD jej nie obsługuje)
/obj/item/construction/rtd/proc/design_index_for_floor(turf/open/floor/floor)
	var/list/designs = get_rtd_designs()
	for(var/i in 1 to length(designs))
		var/obj/item/stack/tile/tile_type = designs[i][2]
		if(initial(tile_type.turf_type) == floor.type)
			return i
	return 0

/obj/item/construction/rtd/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Wybrany wzór: [get_rtd_designs()[selected_design][1]].</span>"

/obj/item/construction/rtd/attack_self(mob/user)
	..()
	var/list/designs = get_rtd_designs()
	var/list/choices = list()
	for(var/list/design as anything in designs)
		var/obj/item/stack/tile/tile_type = design[2]
		var/turf/floor_type = initial(tile_type.turf_type)
		choices[design[1]] = image(icon = initial(floor_type.icon), icon_state = initial(floor_type.icon_state))
	var/choice = show_radial_menu(user, src, choices, custom_check = CALLBACK(src, PROC_REF(check_menu), user), require_near = TRUE, tooltips = TRUE)
	if(!choice || !check_menu(user))
		return
	for(var/i in 1 to length(designs))
		if(designs[i][1] == choice)
			selected_design = i
			balloon_alert(user, "wzór: [choice]")
			playsound(src, 'sound/effects/pop.ogg', 50, FALSE)
			return

/obj/item/construction/rtd/update_icon()
	..()
	if(has_ammobar)
		cut_overlays()
		var/ratio = CEILING((matter / max_matter) * ammo_sections, 1)
		if(ratio > 0)
			add_overlay("[icon_state]_charge[ratio]")

/obj/item/construction/rtd/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/construction/rtd/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	var/turf/open/floor/floor = target
	if(!istype(floor))
		return
	if(!proximity_flag && !range_check(floor, user))
		return
	if(!istype(floor, /turf/open/floor/plating))
		pick_design(floor, user)
		return
	var/obj/item/stack/tile/tile_type = get_rtd_designs()[selected_design][2]
	var/cost = get_rtd_designs()[selected_design][3]
	var/delay = RTD_CONSTRUCTION_TIME(cost)
	if(!checkResource(cost, user))
		return
	var/obj/effect/constructing_effect/rcd_effect = new(floor, delay, RCD_FLOORWALL)
	var/datum/beam/beam = user.Beam(floor, icon_state = "rped_upgrade", time = delay)
	playsound(src, 'sound/effects/light_flicker.ogg', 50, FALSE)
	if(!do_after(user, delay, target = floor) || QDELETED(rcd_effect) || !checkResource(cost, user) || !lay_tile(floor, tile_type))
		qdel(beam)
		qdel(rcd_effect)
		return
	useResource(cost, user)
	activate()
	rcd_effect.end_animation()

/obj/item/construction/rtd/afterattack_secondary(atom/target, mob/user, proximity_flag, click_parameters)
	var/turf/open/floor/floor = target
	if(!istype(floor) || (!proximity_flag && !range_check(floor, user)))
		return SECONDARY_ATTACK_CALL_NORMAL
	. = SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(istype(floor, /turf/open/floor/plating))
		balloon_alert(user, "nie ma czego zdjąć!")
		return
	var/index = design_index_for_floor(floor)
	if(!index)
		balloon_alert(user, "nie zdejmę tej podłogi!")
		return
	var/cost = get_rtd_designs()[index][3] * 0.7
	var/delay = RTD_DECONSTRUCTION_TIME(get_rtd_designs()[index][3])
	if(!checkResource(cost, user))
		return
	var/obj/effect/constructing_effect/rcd_effect = new(floor, delay, RCD_DECONSTRUCT)
	var/datum/beam/beam = user.Beam(floor, icon_state = "rped_upgrade", time = delay)
	playsound(src, 'sound/effects/light_flicker.ogg', 50, FALSE)
	if(!do_after(user, delay, target = floor) || QDELETED(rcd_effect) || !checkResource(cost, user) || !strip_tile(floor))
		qdel(beam)
		qdel(rcd_effect)
		return
	useResource(cost, user)
	activate()
	rcd_effect.end_animation()

/// Kopiuje wzór z klikniętej podłogi
/obj/item/construction/rtd/proc/pick_design(turf/open/floor/floor, mob/user)
	var/index = design_index_for_floor(floor)
	if(!index)
		balloon_alert(user, "nieobsługiwany wzór!")
		return FALSE
	selected_design = index
	balloon_alert(user, "wzór: [get_rtd_designs()[index][1]]")
	return TRUE

/// Kładzie płytkę na poszyciu (bez opóźnienia i materii, to sprawdza afterattack)
/obj/item/construction/rtd/proc/lay_tile(turf/open/floor/plating/floor, obj/item/stack/tile/tile_type)
	if(!istype(floor) || floor.broken || floor.burnt)
		return FALSE
	floor.PlaceOnTop(initial(tile_type.turf_type), flags = CHANGETURF_INHERIT_AIR)
	return TRUE

/// Zdejmuje obsługiwaną podłogę do poszycia (bez opóźnienia i materii, to sprawdza afterattack_secondary)
/obj/item/construction/rtd/proc/strip_tile(turf/open/floor/floor)
	if(!istype(floor) || istype(floor, /turf/open/floor/plating) || !design_index_for_floor(floor))
		return FALSE
	return !!floor.remove_tile(null, TRUE, FALSE)

/datum/design/rtd_loaded
	name = "Szybki układacz płytek (RTD)"
	desc = "Narzędzie, które szybko kładzie i zdejmuje płytki podłogowe."
	id = "rtd_loaded"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 30000, /datum/material/glass = 2500)
	build_path = /obj/item/construction/rtd/loaded
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/techweb_node/exp_tools/New()
	. = ..()
	design_ids += "rtd_loaded"

#undef RTD_CONSTRUCTION_TIME
#undef RTD_DECONSTRUCTION_TIME

/*
 * NAUKA C (BIO10): karmnik szlamów. Pomysł z ulepszenia „Autofeeder” zagrody starego slimecore Monkestation
 * (monkestation/code/modules/slimecore/corral/upgrades/autofeeder_upgrade.dm, stan z 7.09.2025). Zagród nie mamy,
 * więc to osobna maszyna na naszych szlamach: karmi kostkami małpimi szlamy w zasięgu 3 kafli.
 * Tryby (D68): „Utrzymanie” trzyma szlamy najedzone poniżej progu wzrostu, „Hodowla” karmi do wzrostu, z limitem szlamów.
 * Płytka w techwebie (D69), węzeł „Przetwarzanie biologiczne” obok recyklera małp.
 */
#define SLIME_FEEDER_MAINTAIN "utrzymanie"
#define SLIME_FEEDER_BREED "hodowla"

/obj/machinery/slime_feeder
	name = "karmnik szlamów"
	desc = "Maszyna, która sama karmi szlamy w pobliżu kostkami małpimi. Wkłada się do niej kostki małpie albo worek z nimi."
	icon = 'nsv13/icons/obj/kitchen.dmi'
	icon_state = "processor"
	color = "#9fe0a0"
	density = TRUE
	layer = BELOW_OBJ_LAYER
	use_power = IDLE_POWER_USE
	idle_power_usage = 50
	active_power_usage = 500
	circuit = /obj/item/circuitboard/machine/slime_feeder
	/// Liczba kostek małpich w zbiorniku
	var/stored_cubes = 0
	var/max_cubes = 20
	var/mode = SLIME_FEEDER_MAINTAIN
	/// Zasięg karmienia w kaflach
	var/feed_range = 3
	/// W trybie hodowli karmnik nie karmi, gdy w zasięgu jest tyle szlamów lub więcej
	var/breed_limit = 8
	/// Odżywienie z jednej kostki (jak wyssanie jednej małpy)
	var/nutrition_per_cube = 200
	var/feed_cooldown = 10 SECONDS
	COOLDOWN_DECLARE(next_feed)

/obj/machinery/slime_feeder/RefreshParts()
	. = ..()
	var/bins = 0
	for(var/obj/item/stock_parts/matter_bin/bin in component_parts)
		bins += bin.rating
	max_cubes = 10 + bins * 10
	var/manips = 0
	for(var/obj/item/stock_parts/manipulator/manip in component_parts)
		manips += manip.rating
	breed_limit = 6 + manips * 2

/obj/machinery/slime_feeder/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSmachines, src)

/obj/machinery/slime_feeder/Destroy()
	STOP_PROCESSING(SSmachines, src)
	for(var/i in 1 to stored_cubes)
		new /obj/item/food/monkeycube(drop_location())
	stored_cubes = 0
	return ..()

/obj/machinery/slime_feeder/examine(mob/user)
	. = ..()
	. += span_notice("Kostki małpie w zbiorniku: [stored_cubes]/[max_cubes].")
	. += span_notice("Tryb: <b>[mode]</b>. [mode == SLIME_FEEDER_BREED ? "Karmi szlamy do wzrostu, dopóki w zasięgu jest mniej niż [breed_limit] szlamów." : "Trzyma szlamy najedzone, ale nie pozwala im rosnąć."]")
	. += span_notice("Tryb przełącza się [user.secondary_click_text()] pustą ręką.")

/obj/machinery/slime_feeder/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/food/monkeycube))
		if(stored_cubes >= max_cubes)
			to_chat(user, span_warning("Zbiornik [src] jest pełny!"))
			return TRUE
		if(!user.transferItemToLoc(I, src))
			return TRUE
		qdel(I)
		stored_cubes++
		to_chat(user, span_notice("Wkładasz kostkę małpią do [src]."))
		return TRUE
	if(istype(I, /obj/item/storage))
		var/loaded = 0
		for(var/obj/item/food/monkeycube/cube in I.contents)
			if(stored_cubes >= max_cubes)
				break
			if(!SEND_SIGNAL(I, COMSIG_TRY_STORAGE_TAKE, cube, src))
				continue
			qdel(cube)
			stored_cubes++
			loaded++
		if(loaded)
			to_chat(user, span_notice("Przesypujesz do [src] kostki małpie: [loaded]."))
			return TRUE
	if(default_deconstruction_screwdriver(user, "processor", "processor", I))
		return TRUE
	if(default_unfasten_wrench(user, I))
		return TRUE
	if(default_deconstruction_crowbar(I))
		return TRUE
	return ..()

/obj/machinery/slime_feeder/attack_hand_secondary(mob/user, list/modifiers)
	toggle_mode(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/slime_feeder/proc/toggle_mode(mob/user)
	mode = (mode == SLIME_FEEDER_MAINTAIN) ? SLIME_FEEDER_BREED : SLIME_FEEDER_MAINTAIN
	balloon_alert(user, "tryb: [mode]")
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)

/obj/machinery/slime_feeder/process()
	if(machine_stat & (NOPOWER|BROKEN) || !anchored)
		return
	if(!COOLDOWN_FINISHED(src, next_feed) || stored_cubes <= 0)
		return
	if(feed_once())
		COOLDOWN_START(src, next_feed, feed_cooldown)

/// Karmi najgłodniejszego szlama w zasięgu. TRUE, gdy zużyto kostkę.
/obj/machinery/slime_feeder/proc/feed_once()
	if(stored_cubes <= 0)
		return FALSE
	var/list/slimes = list()
	for(var/mob/living/simple_animal/slime/slime in view(feed_range, src))
		if(slime.stat == DEAD)
			continue
		slimes += slime
	if(mode == SLIME_FEEDER_BREED && length(slimes) >= breed_limit)
		return FALSE
	var/mob/living/simple_animal/slime/hungriest
	for(var/mob/living/simple_animal/slime/slime as anything in slimes)
		if(slime.client || slime.buckled)
			continue
		if(isliving(slime.Target) && !isslime(slime.Target)) // szlam właśnie na kogoś poluje, karmnik nie robi pułapki
			continue
		var/limit = (mode == SLIME_FEEDER_BREED) ? slime.get_max_nutrition() : slime.get_grow_nutrition() - 1
		if(slime.nutrition + 10 > limit)
			continue
		if(!hungriest || slime.nutrition < hungriest.nutrition)
			hungriest = slime
	if(!hungriest)
		return FALSE
	var/limit = (mode == SLIME_FEEDER_BREED) ? hungriest.get_max_nutrition() : hungriest.get_grow_nutrition() - 1
	hungriest.add_nutrition(min(nutrition_per_cube, limit - hungriest.nutrition))
	stored_cubes--
	use_power(active_power_usage)
	Beam(hungriest, icon_state = "sendbeam", time = 5)
	playsound(src, 'sound/machines/ping.ogg', 20, TRUE)
	return TRUE

/obj/item/circuitboard/machine/slime_feeder
	name = "karmnik szlamów (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/slime_feeder
	req_components = list(
		/obj/item/stock_parts/matter_bin = 1,
		/obj/item/stock_parts/manipulator = 1)
	needs_anchored = FALSE

/datum/design/board/slime_feeder
	name = "Projekt maszyny (karmnik szlamów)"
	desc = "Płytka drukowana: karmnik szlamów."
	id = "slime_feeder"
	build_path = /obj/item/circuitboard/machine/slime_feeder
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/bio_process/New()
	. = ..()
	design_ids += "slime_feeder"

#undef SLIME_FEEDER_MAINTAIN
#undef SLIME_FEEDER_BREED

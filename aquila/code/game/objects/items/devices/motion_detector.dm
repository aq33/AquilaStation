// Żandarmeria cz. 2 (H23): ręczny wykrywacz ruchu.
// Port cmss13-devs/cmss13 code/game/objects/items/devices/motion_detector.dm (pomysł także z Monolith, SS14).
// Sprite i dźwięki: cmss13-devs/cmss13 icons/obj/items/marine-items.dmi (detector, +detector_*, detector_blip*),
// icons/mob/humans/onmob/inhands/equipment/tools_lefthand.dmi i tools_righthand.dmi (motion_detector),
// sound/items/detector*.ogg, licencja CC BY-SA 3.0 → aquila/icons/obj/security/motion_detector.dmi,
// aquila/icons/mob/inhands/equipment/motion_detector_*.dmi, aquila/sound/items/motion_detector/.
// Różnice względem CM (decyzje D54–D55):
// - bez rozróżnienia swój/obcy: czysty radar, każdy żywy mob, który ruszył się w ostatnich 2 s (bez silikonów i botów),
// - blipy to obrazy widoczne tylko dla posiadacza (client.images przez flick_overlay), bez minimapy,
// - tylko ten sam poziom (bez strzałek pięter), tryb daleki 14 pól co 2 s i bliski 7 pól co 1 s (Alt+klik).
// Dla Żandarmerii (protolathe ochrony) i dowódców drużyn (zestaw w automacie drużyny).

#define AQ_MOTION_RANGE_LONG 14
#define AQ_MOTION_RANGE_SHORT 7

/obj/item/aq_motion_detector
	name = "wykrywacz ruchu"
	desc = "Ręczny radar: pika, gdy w pobliżu coś się rusza, i pokazuje na ekranie, gdzie. Nie odróżnia swoich od obcych. Użyj w ręce, żeby włączyć; Alt+klik przełącza tryb daleki (14 metrów) i bliski (7 metrów, częstszy skan)."
	icon = 'aquila/icons/obj/security/motion_detector.dmi'
	icon_state = "detector"
	item_state = "motion_detector"
	lefthand_file = 'aquila/icons/mob/inhands/equipment/motion_detector_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/equipment/motion_detector_righthand.dmi'
	slot_flags = ITEM_SLOT_BELT
	w_class = WEIGHT_CLASS_NORMAL
	custom_materials = list(/datum/material/iron = 2000, /datum/material/glass = 1000)
	alt_click_loot = FALSE
	/// Włączony
	var/active = FALSE
	/// Tryb daleki (14 pól) albo bliski (7 pól)
	var/long_range = TRUE
	/// Kiedy następny skan
	var/next_scan = 0
	/// Ile ruchów wykrył ostatni skan
	var/ping_count = 0
	/// Jak długo po kroku mob jest „w ruchu”
	var/movement_window = 2 SECONDS

/obj/item/aq_motion_detector/Initialize(mapload)
	. = ..()
	update_icon()

/obj/item/aq_motion_detector/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/obj/item/aq_motion_detector/update_icon()
	. = ..()
	cut_overlays()
	if(active)
		add_overlay("+detector_on_[min(ping_count, 9)]")
	add_overlay(long_range ? "+detector_long_switch" : "+detector_short_switch")

/obj/item/aq_motion_detector/attack_self(mob/user)
	toggle_active(user)

/obj/item/aq_motion_detector/AltClick(mob/user)
	if(!user.canUseTopic(src, BE_CLOSE, NO_DEXTERY))
		return
	long_range = !long_range
	to_chat(user, "<span class='notice'>Przełączasz [src] w tryb [long_range ? "daleki ([AQ_MOTION_RANGE_LONG] metrów)" : "bliski ([AQ_MOTION_RANGE_SHORT] metrów)"].</span>")
	playsound(src, 'sound/machines/click.ogg', 15, TRUE)
	update_icon()

/obj/item/aq_motion_detector/proc/toggle_active(mob/user)
	active = !active
	if(active)
		to_chat(user, "<span class='notice'>Włączasz [src].</span>")
		playsound(src, 'aquila/sound/items/motion_detector/detector_turn_on.ogg', 30, FALSE)
		next_scan = 0
		START_PROCESSING(SSfastprocess, src)
	else
		to_chat(user, "<span class='notice'>Wyłączasz [src].</span>")
		playsound(src, 'aquila/sound/items/motion_detector/detector_turn_off.ogg', 30, FALSE)
		ping_count = 0
		STOP_PROCESSING(SSfastprocess, src)
	update_icon()

/obj/item/aq_motion_detector/process(delta_time)
	if(!active)
		return PROCESS_KILL
	if(!ismob(loc)) // odłożony na ziemię albo do plecaka: wyłącza się jak w CM
		active = FALSE
		ping_count = 0
		update_icon()
		return PROCESS_KILL
	if(world.time < next_scan)
		return
	next_scan = world.time + (long_range ? 2 SECONDS : 1 SECONDS)
	scan(loc)

/// Skan: liczy żywe moby w ruchu i pokazuje je posiadaczowi. Zwraca liczbę wykrytych
/obj/item/aq_motion_detector/proc/scan(mob/holder)
	var/turf/center = get_turf(src)
	if(!center)
		return 0
	var/count = 0
	for(var/mob/living/L in range(long_range ? AQ_MOTION_RANGE_LONG : AQ_MOTION_RANGE_SHORT, center))
		if(L == holder || L.stat == DEAD || issilicon(L) || isbot(L))
			continue
		if(world.time > L.last_move_time + movement_window)
			continue
		count++
		if(holder?.client)
			show_blip(holder, L)
	ping_count = count
	if(count)
		playsound(src, pick('aquila/sound/items/motion_detector/detector_ping_1.ogg', 'aquila/sound/items/motion_detector/detector_ping_2.ogg', 'aquila/sound/items/motion_detector/detector_ping_3.ogg', 'aquila/sound/items/motion_detector/detector_ping_4.ogg'), 60, FALSE, 1)
	else
		playsound(src, 'aquila/sound/items/motion_detector/detector.ogg', 40, FALSE, 1)
	update_icon()
	return count

/// Blip widoczny tylko dla posiadacza; poza ekranem strzałka na krawędzi widoku
/obj/item/aq_motion_detector/proc/show_blip(mob/user, atom/target)
	var/list/view_size = getviewsize(user.client.view)
	var/half_x = round((view_size[1] - 1) / 2)
	var/half_y = round((view_size[2] - 1) / 2)
	var/turf/user_turf = get_turf(user)
	var/turf/target_turf = get_turf(target)
	var/dx = target_turf.x - user_turf.x
	var/dy = target_turf.y - user_turf.y
	var/state = "detector_blip"
	var/blip_dir = SOUTH
	if(abs(dx) > half_x || abs(dy) > half_y)
		state = "detector_blip_dir"
		blip_dir = get_dir(user_turf, target_turf)
		dx = clamp(dx, -half_x, half_x)
		dy = clamp(dy, -half_y, half_y)
	var/turf/blip_turf = locate(clamp(user_turf.x + dx, 1, world.maxx), clamp(user_turf.y + dy, 1, world.maxy), user_turf.z)
	if(!blip_turf)
		return
	var/image/blip = image(icon, blip_turf, state, ABOVE_LIGHTING_LAYER, blip_dir)
	blip.plane = ABOVE_LIGHTING_PLANE
	blip.appearance_flags = RESET_COLOR | RESET_TRANSFORM | RESET_ALPHA
	blip.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flick_overlay(blip, list(user.client), 2 SECONDS)

/datum/design/aq_motion_detector
	name = "Wykrywacz ruchu"
	desc = "Ręczny radar, który pika, gdy w pobliżu coś się rusza."
	id = "aq_motion_detector"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 3000, /datum/material/glass = 2000, /datum/material/silver = 1000)
	build_path = /obj/item/aq_motion_detector
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/sec_basic/New()
	. = ..()
	design_ids += "aq_motion_detector"

#undef AQ_MOTION_RANGE_LONG
#undef AQ_MOTION_RANGE_SHORT

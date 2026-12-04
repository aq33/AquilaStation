// Dyski diod emitera z tg (code/modules/power/singularity/emitter.dm, /obj/item/emitter_disk).
// Dysk wkłada się do emitera przy otwartym panelu (śrubokręt) i wyjmuje łomem. Zmienia wiązkę emitera:
// elektrozakłócająca (obrażenia od zmęczenia), regenerująca (leczy zamiast ranić), zapalająca (słabsza, ale podpala)
// i magnetyczna (bez obrażeń, ściąga przedmioty i ludzi wokół trafionego miejsca). Broń w emiterze ma pierwszeństwo,
// więc dysku i broni nie da się włożyć naraz.
// Różnice względem tg: bez wpływu na kryształ supermaterii (nasz nie ma integralności do leczenia ani mnożnika energii),
// ślady wiązek z istniejących efektów (puls, rentgen, ciężki laser, paralizator) zamiast przekolorowanego śladu emitera.

/obj/machinery/power/emitter
	/// Włożony dysk diody, który zmienia wiązkę
	var/obj/item/emitter_disk/diskie

/obj/machinery/power/emitter/Destroy()
	QDEL_NULL(diskie)
	return ..()

/obj/machinery/power/emitter/on_deconstruction()
	diskie?.forceMove(drop_location())
	return ..()

/obj/machinery/power/emitter/examine(mob/user)
	. = ..()
	if(diskie && (in_range(user, src) || isobserver(user)))
		. += "<span class='notice'>Ma włożony [diskie.name]. Wyjmiesz go <b>łomem</b> przy otwartym panelu.</span>"

/obj/machinery/power/emitter/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/emitter_disk))
		insert_disk(I, user)
		return TRUE
	if(diskie && panel_open && istype(I, /obj/item/gun/energy))
		balloon_alert(user, "najpierw wyjmij dysk!")
		return TRUE
	return ..()

/obj/machinery/power/emitter/crowbar_act(mob/living/user, obj/item/I)
	if(panel_open && diskie && !gun)
		var/obj/item/emitter_disk/old_disk = diskie
		if(!user.put_in_hands(old_disk))
			old_disk.forceMove(drop_location())
		playsound(src, 'sound/items/deconstruct.ogg', 50, TRUE)
		balloon_alert(user, "wyjmujesz dysk")
		return TRUE
	return ..()

/// Wkłada dysk diody (panel musi być otwarty, a w emiterze nie może być broni)
/obj/machinery/power/emitter/proc/insert_disk(obj/item/emitter_disk/disk, mob/user)
	if(!panel_open)
		balloon_alert(user, "najpierw otwórz panel!")
		return FALSE
	if(gun)
		balloon_alert(user, "najpierw wyjmij broń!")
		return FALSE
	if(diskie)
		balloon_alert(user, "dysk już włożony!")
		return FALSE
	if(user && !user.transferItemToLoc(disk, src))
		return FALSE
	if(!user)
		disk.forceMove(src)
	diskie = disk
	set_projectile()
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	if(user)
		balloon_alert(user, "wkładasz dysk")
	return TRUE

/obj/machinery/power/emitter/set_projectile()
	. = ..()
	if(diskie && !LAZYLEN(gun_properties))
		projectile_type = diskie.projectile_type

/obj/machinery/power/emitter/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == diskie)
		diskie = null
		set_projectile()

/obj/item/emitter_disk
	name = "dysk diody emitera"
	desc = "Dysk, który po włożeniu do emitera zmienia jego wiązkę."
	icon = 'icons/obj/module.dmi'
	icon_state = "datadisk0"
	w_class = WEIGHT_CLASS_SMALL
	/// Wiązka, którą strzela emiter z tym dyskiem
	var/projectile_type = /obj/item/projectile/beam/emitter

/obj/item/emitter_disk/stamina
	name = "dysk diody emitera: elektrozakłócanie"
	desc = "Po włożeniu do emitera zamienia wiązkę na elektrozakłócającą: męczy zamiast ranić."
	icon_state = "datadisk6"
	projectile_type = /obj/item/projectile/beam/emitter/bluelens

/obj/item/emitter_disk/healing
	name = "dysk diody emitera: regeneracja"
	desc = "Po włożeniu do emitera zamienia wiązkę na regenerującą: leczy trafionych z ran i oparzeń."
	icon_state = "datadisk4"
	projectile_type = /obj/item/projectile/beam/emitter/bioregen

/obj/item/emitter_disk/incendiary
	name = "dysk diody emitera: podpalanie"
	desc = "Po włożeniu do emitera zamienia wiązkę na zapalającą: rani słabiej, ale podpala trafionych."
	icon_state = "datadisk1"
	projectile_type = /obj/item/projectile/beam/emitter/incend

/obj/item/emitter_disk/magnetic
	name = "dysk diody emitera: magnetyzm"
	desc = "Po włożeniu do emitera zamienia wiązkę na magnetyczną: nie rani, ale ściąga wszystko wokół trafionego miejsca."
	icon_state = "datadisk3"
	projectile_type = /obj/item/projectile/beam/emitter/magnetic

/obj/item/projectile/beam/emitter/bluelens
	name = "wiązka elektrozakłócająca"
	damage_type = STAMINA
	flag = "energy"
	wound_bonus = CANT_WOUND
	bare_wound_bonus = 0
	impact_effect_type = /obj/effect/temp_visual/impact_effect/blue_laser
	light_color = LIGHT_COLOR_BLUE
	tracer_type = /obj/effect/projectile/tracer/pulse
	muzzle_type = /obj/effect/projectile/muzzle/pulse
	impact_type = /obj/effect/projectile/impact/pulse

/obj/item/projectile/beam/emitter/bioregen
	name = "wiązka regenerująca"
	damage = 0
	nodamage = TRUE
	wound_bonus = CANT_WOUND
	bare_wound_bonus = 0
	hitsound = null
	impact_effect_type = /obj/effect/temp_visual/impact_effect/green_laser
	light_color = LIGHT_COLOR_GREEN
	tracer_type = /obj/effect/projectile/tracer/xray
	muzzle_type = /obj/effect/projectile/muzzle/xray
	impact_type = /obj/effect/projectile/impact/xray

/obj/item/projectile/beam/emitter/bioregen/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	if(isliving(target))
		var/mob/living/living_target = target
		living_target.heal_bodypart_damage(5, 5)

/obj/item/projectile/beam/emitter/incend
	name = "wiązka zapalająca"
	damage = 20
	impact_effect_type = /obj/effect/temp_visual/impact_effect/red_laser
	light_color = LIGHT_COLOR_ORANGE
	tracer_type = /obj/effect/projectile/tracer/heavy_laser
	muzzle_type = /obj/effect/projectile/muzzle/heavy_laser
	impact_type = /obj/effect/projectile/impact/heavy_laser

/obj/item/projectile/beam/emitter/incend/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	if(isliving(target))
		var/mob/living/living_target = target
		living_target.adjust_fire_stacks(5)
		living_target.IgniteMob()

/obj/item/projectile/beam/emitter/magnetic
	name = "wiązka magnetyczna"
	damage = 0
	nodamage = TRUE
	wound_bonus = CANT_WOUND
	bare_wound_bonus = 0
	hitsound = null
	impact_effect_type = /obj/effect/temp_visual/impact_effect/purple_laser
	light_color = LIGHT_COLOR_YELLOW
	tracer_type = /obj/effect/projectile/tracer/stun
	muzzle_type = /obj/effect/projectile/muzzle/stun
	impact_type = /obj/effect/projectile/impact/stun

/obj/item/projectile/beam/emitter/magnetic/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	var/turf/target_turf = get_turf(target)
	if(target_turf)
		goonchem_vortex(target_turf, FALSE, 4)

/datum/design/emitter_disk
	build_type = PROTOLATHE
	category = list("Engineering Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_ENGINEERING

/datum/design/emitter_disk/stamina
	name = "Dysk diody emitera: elektrozakłócanie"
	desc = "Wiązka emitera męczy zamiast ranić."
	id = "emitter_disk_stamina"
	materials = list(/datum/material/iron = 100, /datum/material/glass = 200, /datum/material/gold = 200)
	build_path = /obj/item/emitter_disk/stamina

/datum/design/emitter_disk/healing
	name = "Dysk diody emitera: regeneracja"
	desc = "Wiązka emitera leczy zamiast ranić."
	id = "emitter_disk_healing"
	materials = list(/datum/material/iron = 100, /datum/material/glass = 200, /datum/material/silver = 200)
	build_path = /obj/item/emitter_disk/healing

/datum/design/emitter_disk/incendiary
	name = "Dysk diody emitera: podpalanie"
	desc = "Wiązka emitera podpala trafionych."
	id = "emitter_disk_incendiary"
	materials = list(/datum/material/iron = 100, /datum/material/glass = 200, /datum/material/diamond = 100, /datum/material/plasma = 400)
	build_path = /obj/item/emitter_disk/incendiary

/datum/design/emitter_disk/magnetic
	name = "Dysk diody emitera: magnetyzm"
	desc = "Wiązka emitera ściąga wszystko wokół trafionego miejsca."
	id = "emitter_disk_magnetic"
	materials = list(/datum/material/iron = 100, /datum/material/glass = 200, /datum/material/titanium = 100)
	build_path = /obj/item/emitter_disk/magnetic

/datum/techweb_node/exp_tools/New()
	. = ..()
	design_ids += "emitter_disk_stamina"

/datum/techweb_node/adv_biotech/New()
	. = ..()
	design_ids += "emitter_disk_healing"

/datum/techweb_node/adv_plasma/New()
	. = ..()
	design_ids += "emitter_disk_incendiary"

/datum/techweb_node/emp_basic/New()
	. = ..()
	design_ids += "emitter_disk_magnetic"

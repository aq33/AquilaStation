// AQUILA - Żandarmeria cz. 2 (D18): przenośna wieżyczka ST-580.
// Port z TerraGov Marine Corps (tgstation/TerraGov-Marine-Corps, code/modules/projectiles/guns/sentries.dm,
// /obj/item/weapon/gun/sentry/mini, amunicja /obj/item/ammo_magazine/minisentry, skrzynka /obj/item/storage/box/crate/minisentry).
// Sprite'y (aquila/icons/obj/machines/aq_st580.dmi): TGMC icons/obj/machines/deployable/sentry/mini.dmi,
// icons/obj/items/ammo/sentry.dmi (ua580) i icons/obj/items/storage/marine_box.dmi (sentry_mini_case), licencja CC BY-SA 3.0.
// Dostosowane do nas: zamiast systemu broni rozstawialnych TGMC to podtyp naszej porta_turret (cele z jej ustawień,
// panel, program „Sterowanie wieżyczkami”, EMP), bez prądu, tylko ogień ostry, IFF to dostęp Żandarmerii na karcie.
// Seria 3 pocisków co ~1 s, sektor przed sobą (zasięg 7) albo tryb dookólny (zasięg 5), przewrócona po mocnym trafieniu,
// alarmy na kanale Żandarmerii, kamera w sieci okrętu. Bez eksplozji przy zniszczeniu.

#define AQ_ST580_MAX_ROUNDS 300
#define AQ_ST580_RANGE 7
#define AQ_ST580_RADIAL_RANGE 5
/// Pociski w serii
#define AQ_ST580_BURST 3
/// Odstęp między pociskami w serii
#define AQ_ST580_BURST_DELAY 2
/// Odstęp między dwiema seriami w jednym cyklu maszyn
#define AQ_ST580_BURST_GAP 1 SECONDS
/// Rozrzut w stopniach
#define AQ_ST580_SCATTER 3
/// Jedno trafienie co najmniej tak silne przewraca wieżyczkę
#define AQ_ST580_KNOCKDOWN 40
#define AQ_ST580_DEPLOY_TIME 1 SECONDS
#define AQ_ST580_UPRIGHT_TIME 2 SECONDS

/obj/machinery/porta_turret/aq_st580
	name = "wieżyczka ST-580"
	desc = "Lekka, przenośna wieżyczka obrony punktowej z szybkostrzelnym karabinem maszynowym. Strzela seriami w sektorze przed sobą albo dookoła na krótszy dystans. Nie strzela do osób z dostępem Żandarmerii na karcie."
	icon = 'aquila/icons/obj/machines/aq_st580.dmi'
	icon_state = "mini_sentry_deployed"
	invisibility = 0
	layer = ABOVE_OBJ_LAYER
	use_power = NO_POWER_USE
	idle_power_usage = 0
	active_power_usage = 0
	installation = null
	uses_stored = FALSE
	has_cover = FALSE
	always_up = TRUE
	raised = TRUE
	mode = TURRET_LETHAL
	max_integrity = 200
	integrity_failure = 50
	scan_range = AQ_ST580_RANGE
	shot_delay = 1.5 SECONDS
	lethal_projectile = /obj/item/projectile/bullet/aq_st580
	lethal_projectile_sound = 'sound/weapons/gunshot_smg.ogg'
	stun_projectile = /obj/item/projectile/bullet/aq_st580
	stun_projectile_sound = 'sound/weapons/gunshot_smg.ogg'
	/// Naboje w bębnie
	var/aq_rounds = AQ_ST580_MAX_ROUNDS
	/// Tryb dookólny: obraca się do celu, ale ma mniejszy zasięg
	var/aq_radial = FALSE
	/// Przewrócona: nie strzela, dopóki ktoś jej nie postawi
	var/aq_knocked_down = FALSE
	var/obj/machinery/camera/aq_camera
	COOLDOWN_DECLARE(aq_alert_target_cd)
	COOLDOWN_DECLARE(aq_alert_damage_cd)
	COOLDOWN_DECLARE(aq_alert_empty_cd)

/obj/machinery/porta_turret/aq_st580/Initialize(mapload)
	. = ..()
	aq_camera = new(src)
	aq_camera.c_tag = "ST-580 #[rand(100, 999)]"
	aq_camera.network = list("ss13")
	aq_camera.internal_light = FALSE
	update_icon()

/obj/machinery/porta_turret/aq_st580/Destroy()
	QDEL_NULL(aq_camera)
	return ..()

/// Nie ma wymiennej broni: pocisk i dźwięk są w zmiennych typu
/obj/machinery/porta_turret/aq_st580/setup(obj/item/gun/turret_gun)
	return

/obj/machinery/porta_turret/aq_st580/update_icon()
	. = ..()
	icon_state = "mini_sentry_deployed[aq_rounds ? "" : "_e"][(aq_knocked_down || (machine_stat & BROKEN)) ? "_f" : ""]"

/obj/machinery/porta_turret/aq_st580/examine(mob/user)
	. = ..()
	. += "<span class='notice'>W bębnie: [aq_rounds]/[AQ_ST580_MAX_ROUNDS] nabojów. Tryb: [aq_radial ? "dookólny, zasięg [AQ_ST580_RADIAL_RANGE]" : "sektor przed sobą, zasięg [AQ_ST580_RANGE]"].</span>"
	. += "<span class='notice'>Przeładujesz ją skrzynką amunicji ST-580. Złożysz, przeciągając ją na siebie (z dostępem Żandarmerii).</span>"
	if(aq_knocked_down)
		. += "<span class='warning'>Jest przewrócona. Kliknij ją, żeby ją postawić.</span>"

/// Ma dostęp Żandarmerii na karcie (IFF)
/obj/machinery/porta_turret/aq_st580/proc/aq_is_friendly(mob/living/target)
	if(!istype(target) || (obj_flags & EMAGGED))
		return FALSE
	var/obj/item/card/id/card = target.get_idcard(TRUE)
	return card && (ACCESS_SECURITY in card.GetAccess())

/obj/machinery/porta_turret/aq_st580/assess_perp(mob/living/carbon/human/perp)
	if(aq_is_friendly(perp))
		return 0
	return ..()

/obj/machinery/porta_turret/aq_st580/proc/aq_in_sector(atom/target)
	if(aq_radial)
		return TRUE
	return get_dir(src, target) & dir

/obj/machinery/porta_turret/aq_st580/proc/aq_set_radial(radial)
	aq_radial = !!radial
	scan_range = aq_radial ? AQ_ST580_RADIAL_RANGE : AQ_ST580_RANGE

/obj/machinery/porta_turret/aq_st580/process(delta_time)
	if(aq_knocked_down)
		return
	return ..()

/// Cel poza sektorem albo zasięgiem jest pomijany (tryToShootAt szuka następnego). W sektorze wieżyczka się nie obraca.
/obj/machinery/porta_turret/aq_st580/target(atom/movable/target, turf/bullet_source)
	if(!target || get_dist(src, target) > scan_range || !aq_in_sector(target))
		return FALSE
	if(aq_radial)
		setDir(get_dir(src, target))
	shootAt(target, bullet_source)
	return TRUE

/// Dwie serie na cykl maszyn: pierwsza od razu, druga po sekundzie
/obj/machinery/porta_turret/aq_st580/shootAt(atom/movable/target, turf/bullet_source)
	if(aq_knocked_down || (machine_stat & BROKEN))
		return
	if(last_fired + shot_delay > world.time)
		return
	last_fired = world.time
	if(!aq_rounds)
		playsound(src, 'sound/weapons/gun_dry_fire.ogg', 30, TRUE)
		aq_alert_empty()
		return
	if(COOLDOWN_FINISHED(src, aq_alert_target_cd))
		COOLDOWN_START(src, aq_alert_target_cd, 30 SECONDS)
		aq_alert("otwiera ogień do: [target].")
	aq_turret_log("Ogień: [target]")
	var/datum/weakref/target_ref = WEAKREF(target)
	. = aq_fire_burst(target_ref)
	addtimer(CALLBACK(src, PROC_REF(aq_fire_burst), target_ref), AQ_ST580_BURST_GAP)

/obj/machinery/porta_turret/aq_st580/proc/aq_fire_burst(datum/weakref/target_ref)
	. = aq_fire_round(target_ref)
	if(!.)
		return
	for(var/i in 1 to AQ_ST580_BURST - 1)
		addtimer(CALLBACK(src, PROC_REF(aq_fire_round), target_ref), i * AQ_ST580_BURST_DELAY)

/// Jeden pocisk. Zwraca pocisk albo FALSE, gdy nie strzeliła.
/obj/machinery/porta_turret/aq_st580/proc/aq_fire_round(datum/weakref/target_ref)
	var/atom/movable/target = target_ref?.resolve()
	if(!target || !on || !anchored || aq_knocked_down || (machine_stat & BROKEN))
		return FALSE
	if(!aq_rounds)
		return FALSE
	var/turf/source_turf = get_turf(src)
	if(!source_turf || get_dist(source_turf, target) > scan_range || !aq_in_sector(target))
		return FALSE
	if(aq_is_friendly(target)) // cel mógł dostać kartę Żandarmerii w trakcie serii
		return FALSE
	if(aq_radial)
		setDir(get_dir(src, target))
	aq_rounds--
	var/obj/item/projectile/bullet = new lethal_projectile(source_turf)
	playsound(src, lethal_projectile_sound, 50, TRUE)
	bullet.preparePixelProjectile(target, source_turf, null, rand(-AQ_ST580_SCATTER, AQ_ST580_SCATTER))
	bullet.firer = src
	bullet.fired_from = src
	bullet.fire()
	if(!aq_rounds)
		update_icon()
		aq_alert_empty()
	return bullet

/// Komunikat na kanale Żandarmerii
/obj/machinery/porta_turret/aq_st580/proc/aq_alert(text)
	aq_security_announce("[name] ([get_area_name(src, TRUE)]): [text]")

/obj/machinery/porta_turret/aq_st580/proc/aq_alert_empty()
	if(!COOLDOWN_FINISHED(src, aq_alert_empty_cd))
		return
	COOLDOWN_START(src, aq_alert_empty_cd, 60 SECONDS)
	aq_alert("brak amunicji.")

/obj/machinery/porta_turret/aq_st580/take_damage(damage, damage_type = BRUTE, damage_flag = 0, sound_effect = 1)
	. = ..()
	if(!. || QDELETED(src) || obj_integrity <= 0 || (machine_stat & BROKEN))
		return
	if(damage >= AQ_ST580_KNOCKDOWN && damage_type == BRUTE && !aq_knocked_down)
		aq_knock_down()
	else if(COOLDOWN_FINISHED(src, aq_alert_damage_cd))
		COOLDOWN_START(src, aq_alert_damage_cd, 20 SECONDS)
		aq_alert("jest pod ostrzałem.")

/obj/machinery/porta_turret/aq_st580/proc/aq_knock_down()
	aq_knocked_down = TRUE
	density = FALSE
	update_icon()
	visible_message("<span class='warning'>[src] przewraca się!</span>")
	playsound(src, 'sound/effects/bang.ogg', 40, TRUE)
	aq_turret_log("Przewrócona")
	aq_alert("została przewrócona.")

/obj/machinery/porta_turret/aq_st580/proc/aq_stand_up()
	aq_knocked_down = FALSE
	density = TRUE
	update_icon()
	aq_turret_log("Postawiona")

/obj/machinery/porta_turret/aq_st580/obj_break(damage_flag)
	. = ..()
	if(.)
		aq_alert("jest zniszczona.")
		update_icon()

/obj/machinery/porta_turret/aq_st580/attack_hand(mob/user, list/modifiers)
	if(aq_knocked_down && isliving(user))
		user.visible_message("<span class='notice'>[user] stawia [src].</span>", "<span class='notice'>Stawiasz [src]...</span>")
		if(do_after(user, AQ_ST580_UPRIGHT_TIME, target = src) && aq_knocked_down)
			aq_stand_up()
		return TRUE
	return ..()

/obj/machinery/porta_turret/aq_st580/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/aq_st580_ammo))
		var/obj/item/aq_st580_ammo/box = I
		aq_rounds += box.aq_take_for(src, aq_rounds, user)
		update_icon()
		return TRUE
	return ..()

/// Tylko ogień ostry: panel na ścianie nie przełącza trybu
/obj/machinery/porta_turret/aq_st580/setState(on, mode, shoot_cyborgs)
	. = ..()
	src.mode = TURRET_LETHAL

/obj/machinery/porta_turret/aq_st580/ui_data(mob/user)
	. = ..()
	.["aq_st580"] = TRUE
	.["radial"] = aq_radial
	.["rounds"] = aq_rounds
	.["rounds_max"] = AQ_ST580_MAX_ROUNDS

/// Bazowy ui_act zwraca TRUE dla każdej akcji przy odblokowanym sterowaniu, więc tu tylko przełącznik trybu
/obj/machinery/porta_turret/aq_st580/ui_act(action, list/params)
	. = ..()
	if(. && action == "radial")
		aq_set_radial(!aq_radial)

/obj/machinery/porta_turret/aq_st580/MouseDrop(atom/over, src_location, over_location, src_control, over_control, params)
	. = ..()
	if(over != usr || !isliving(usr) || !Adjacent(usr) || !usr.canUseTopic(src, BE_CLOSE))
		return
	var/mob/living/user = usr
	if(!allowed(user))
		to_chat(user, "<span class='warning'>Odmowa dostępu: [src] składa tylko Żandarmeria.</span>")
		return
	if(machine_stat & BROKEN)
		to_chat(user, "<span class='warning'>[src] jest zniszczona i nie da się jej złożyć.</span>")
		return
	user.visible_message("<span class='notice'>[user] składa [src].</span>", "<span class='notice'>Składasz [src]...</span>")
	if(!do_after(user, AQ_ST580_DEPLOY_TIME, target = src) || QDELETED(src) || (machine_stat & BROKEN))
		return
	var/obj/item/aq_st580/folded = aq_fold()
	user.put_in_hands(folded)

/// Składa wieżyczkę do przedmiotu (z amunicją i uszkodzeniami). Zwraca przedmiot.
/obj/machinery/porta_turret/aq_st580/proc/aq_fold()
	var/obj/item/aq_st580/folded = new(drop_location())
	folded.aq_rounds = aq_rounds
	folded.aq_integrity = obj_integrity
	folded.update_icon()
	qdel(src)
	return folded

// ===== złożona wieżyczka =====

/obj/item/aq_st580
	name = "złożona wieżyczka ST-580"
	desc = "Przenośna wieżyczka obrony punktowej, złożona do noszenia. Użyj jej w ręce, żeby rozstawić ją na polu przed sobą, albo kliknij nią podłogę obok. Strzela w stronę, w którą patrzysz przy rozstawianiu."
	icon = 'aquila/icons/obj/machines/aq_st580.dmi'
	icon_state = "mini_sentry"
	w_class = WEIGHT_CLASS_BULKY
	custom_materials = list(/datum/material/iron = 10000, /datum/material/glass = 2000)
	/// Naboje w bębnie
	var/aq_rounds = AQ_ST580_MAX_ROUNDS
	/// Wytrzymałość wieżyczki przy złożeniu (null: nowa, pełna)
	var/aq_integrity

/obj/item/aq_st580/update_icon_state()
	. = ..()
	icon_state = aq_rounds ? "mini_sentry" : "mini_sentry_e"

/obj/item/aq_st580/examine(mob/user)
	. = ..()
	. += "<span class='notice'>W bębnie: [aq_rounds]/[AQ_ST580_MAX_ROUNDS] nabojów.</span>"

/obj/item/aq_st580/attack_self(mob/user)
	aq_try_deploy(user, get_step(user, user.dir))

/obj/item/aq_st580/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(proximity_flag && isopenturf(target))
		aq_try_deploy(user, target)

/obj/item/aq_st580/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/aq_st580_ammo))
		var/obj/item/aq_st580_ammo/box = I
		aq_rounds += box.aq_take_for(src, aq_rounds, user)
		update_icon()
		return TRUE
	return ..()

/obj/item/aq_st580/proc/aq_can_deploy_on(turf/target_turf, mob/user)
	if(!isopenturf(target_turf) || isspaceturf(target_turf) || is_blocked_turf(target_turf, TRUE))
		to_chat(user, "<span class='warning'>Nie ma tu miejsca na wieżyczkę.</span>")
		return FALSE
	if(locate(/obj/machinery/porta_turret) in target_turf)
		to_chat(user, "<span class='warning'>Tu już stoi wieżyczka.</span>")
		return FALSE
	return TRUE

/obj/item/aq_st580/proc/aq_try_deploy(mob/user, turf/target_turf)
	if(!aq_can_deploy_on(target_turf, user))
		return
	user.visible_message("<span class='notice'>[user] rozstawia [src].</span>", "<span class='notice'>Rozstawiasz [src]...</span>")
	if(!do_after(user, AQ_ST580_DEPLOY_TIME, target = target_turf))
		return
	if(QDELETED(src) || !aq_can_deploy_on(target_turf, user))
		return
	var/obj/machinery/porta_turret/aq_st580/turret = aq_deploy(target_turf, user.dir)
	to_chat(user, "<span class='notice'>[turret] pilnuje sektora w stronę, w którą patrzysz.</span>")
	log_combat(user, turret, "deployed")

/// Rozstawia wieżyczkę zwróconą w podanym kierunku. Zwraca wieżyczkę.
/obj/item/aq_st580/proc/aq_deploy(turf/target_turf, facing)
	var/obj/machinery/porta_turret/aq_st580/turret = new(target_turf)
	turret.setDir(facing)
	turret.aq_rounds = aq_rounds
	if(!isnull(aq_integrity))
		turret.obj_integrity = min(aq_integrity, turret.max_integrity)
	turret.update_icon()
	qdel(src)
	return turret

// ===== amunicja =====

/obj/item/aq_st580_ammo
	name = "skrzynka amunicji ST-580"
	desc = "Bęben 300 bezłuskowych nabojów 10x20mm do wieżyczki ST-580. Nie da się go uzupełnić: kliknij nim wieżyczkę, żeby ją przeładować."
	icon = 'aquila/icons/obj/machines/aq_st580.dmi'
	icon_state = "ua580"
	w_class = WEIGHT_CLASS_NORMAL
	custom_materials = list(/datum/material/iron = 6000)
	var/aq_rounds = AQ_ST580_MAX_ROUNDS

/obj/item/aq_st580_ammo/update_icon_state()
	. = ..()
	icon_state = aq_rounds ? "ua580" : "ua580_e"

/obj/item/aq_st580_ammo/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Zostało [aq_rounds]/[AQ_ST580_MAX_ROUNDS] nabojów.</span>"

/// Oddaje naboje do bębna wieżyczki (rozstawionej albo złożonej), w którym jest current_rounds. Zwraca, ile oddał.
/obj/item/aq_st580_ammo/proc/aq_take_for(atom/target, current_rounds, mob/user)
	var/moved = min(AQ_ST580_MAX_ROUNDS - current_rounds, aq_rounds)
	if(moved <= 0)
		to_chat(user, "<span class='warning'>[aq_rounds ? "[target] ma pełny bęben." : "[src] jest pusta."]</span>")
		return 0
	aq_rounds -= moved
	update_icon()
	playsound(target, 'sound/weapons/bulletinsert.ogg', 40, TRUE)
	to_chat(user, "<span class='notice'>Przeładowujesz [target] ([moved] nabojów). W bębnie: [current_rounds + moved]/[AQ_ST580_MAX_ROUNDS].</span>")
	return moved

/obj/item/projectile/bullet/aq_st580
	name = "pocisk 10x20mm bezłuskowy"
	damage = 15
	armour_penetration = 20
	bleed_force = BLEED_SURFACE

/// IFF: pocisk przelatuje przez Żandarmów, chyba że to w nich celowano
/obj/item/projectile/bullet/aq_st580/can_hit_target(atom/target, direct_target = FALSE, ignore_loc = FALSE, cross_failed = FALSE)
	if(target != original && isliving(target))
		var/obj/machinery/porta_turret/aq_st580/turret = firer
		if(istype(turret) && turret.aq_is_friendly(target))
			return FALSE
	return ..()

// ===== skrzynia z wieżyczką =====

/obj/item/storage/aq_st580_case
	name = "skrzynia wieżyczki ST-580"
	desc = "Duża skrzynia ze wszystkim, czego trzeba do rozstawienia wieżyczki ST-580: złożona wieżyczka i dwie skrzynki amunicji."
	icon = 'aquila/icons/obj/machines/aq_st580.dmi'
	icon_state = "sentry_mini_case"
	w_class = WEIGHT_CLASS_HUGE

/obj/item/storage/aq_st580_case/ComponentInitialize()
	. = ..()
	var/datum/component/storage/STR = GetComponent(/datum/component/storage)
	STR.max_items = 3
	STR.max_w_class = WEIGHT_CLASS_BULKY
	STR.max_combined_w_class = 20
	STR.can_hold = typecacheof(list(/obj/item/aq_st580, /obj/item/aq_st580_ammo))

/obj/item/storage/aq_st580_case/PopulateContents()
	new /obj/item/aq_st580(src)
	new /obj/item/aq_st580_ammo(src)
	new /obj/item/aq_st580_ammo(src)

/datum/supply_pack/security/armory/aq_st580
	name = "Wieżyczka ST-580"
	desc = "Skrzynia z przenośną wieżyczką ST-580 i dwiema skrzynkami amunicji. Do otwarcia wymaga dostępu do zbrojowni."
	cost = 4000
	contains = list(/obj/item/storage/aq_st580_case)
	crate_name = "skrzynia z wieżyczką ST-580"

/datum/design/aq_st580_ammo
	name = "Skrzynka amunicji ST-580"
	desc = "Bęben 300 nabojów 10x20mm do wieżyczki ST-580."
	id = "aq_st580_ammo"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 6000, /datum/material/glass = 500)
	build_path = /obj/item/aq_st580_ammo
	category = list("Ammo")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/sec_basic/New()
	. = ..()
	design_ids += "aq_st580_ammo"

#undef AQ_ST580_MAX_ROUNDS
#undef AQ_ST580_RANGE
#undef AQ_ST580_RADIAL_RANGE
#undef AQ_ST580_BURST
#undef AQ_ST580_BURST_DELAY
#undef AQ_ST580_BURST_GAP
#undef AQ_ST580_SCATTER
#undef AQ_ST580_KNOCKDOWN
#undef AQ_ST580_DEPLOY_TIME
#undef AQ_ST580_UPRIGHT_TIME

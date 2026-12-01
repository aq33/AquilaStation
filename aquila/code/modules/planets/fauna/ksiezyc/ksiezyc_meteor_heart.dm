// AQUILA - fauna planet, księżyc i asteroidy: serce meteoru.
// Port: tgstation code/modules/mob/living/basic/space_fauna/meteor_heart/ (meteor_heart.dm, meteor_heart_ai.dm, spine_traps.dm),
// kod AGPLv3; sprite'y tg icons/mob/simple/meteor_heart.dmi (CC BY-SA 3.0) w aquila/icons/planets/fauna/ksiezyc/meteor_heart.dmi.
// W tg to nieruchome serce mięsnego meteoru (600 HP, nie megafauna). Bez bossa: tu zwykła, nieruchoma fauna asteroid:
// - 300 HP zamiast 600 (skala naszej fauny), śpi, dopóki ktoś go nie zaatakuje (tg: force_ai_off do aggro());
// - z zdolności tylko pułapki z kolców (strefa 3×3 pod celem, po 1 s kolce ranią 15 i spowalniają na 2 s, co 15 s);
//   bez wędrujących kolców (chasing_spikes), oczu meteoru, „mięsoroidu” i rozbryzgu krwi po śmierci;
// - bicie serca to pętla dźwiękowa (tg looping_sound/heartbeat), szybsza w gniewie; nie gra, gdy w zasięgu nie ma żadnego
//   słuchacza (jak pętle maszyn z aq33/AquilaStation#586, tu własne sprawdzenie w podtypie pętli).

/// Serce meteoru
/mob/living/basic/ksiezyc_meteor_heart
	name = "serce meteoru"
	desc = "Pulsująca bryła mięsa i kości wyrastająca prosto z ziemi."
	icon = 'aquila/icons/planets/fauna/ksiezyc/meteor_heart.dmi'
	icon_state = "heart"
	icon_living = "heart"
	icon_dead = "heart_dying"
	gender = NEUTER
	health = 300
	maxHealth = 300
	melee_damage = 0
	mob_biotypes = list(MOB_ORGANIC)
	mob_size = MOB_SIZE_HUGE
	anchored = TRUE
	move_resist = INFINITY
	pressure_resistance = 200
	combat_mode = TRUE
	faction = list("meteor_heart")
	response_help_continuous = "dotyka"
	speak_emote = list("pulsuje")
	death_message = "drży i pęka z mokrym chlupnięciem!"
	death_sound = 'sound/effects/splat.ogg'
	basic_mob_flags = REMAIN_DENSE_WHILE_DEAD
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 1500
	gold_core_spawnable = NO_SPAWN
	discovery_points = 1000
	butcher_results = list(/obj/item/food/meat/slab = 4)
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_meteor_heart
	/// Bicie serca
	var/datum/looping_sound/ksiezyc_heartbeat/heartbeat
	/// Czy serce jest rozgniewane
	var/aggroed = FALSE
	/// Pułapki z kolców
	var/datum/action/cooldown/mob_cooldown/ksiezyc_spine_traps/spine_traps

/mob/living/basic/ksiezyc_meteor_heart/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_IMMOBILIZED, INNATE_TRAIT)
	AddElement(/datum/element/ai_retaliate)
	var/static/list/death_loot = list(/obj/effect/decal/cleanable/blood/gibs)
	AddElement(/datum/element/death_drops, death_loot)
	spine_traps = new(src)
	spine_traps.Grant(src)
	ai_controller?.set_blackboard_key(BB_TARGETED_ACTION, spine_traps)
	heartbeat = new(src, TRUE)

/mob/living/basic/ksiezyc_meteor_heart/Destroy()
	QDEL_NULL(heartbeat)
	QDEL_NULL(spine_traps)
	return ..()

/mob/living/basic/ksiezyc_meteor_heart/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat == DEAD)
		return
	set_aggro(ai_controller?.blackboard_key_exists(BB_BASIC_MOB_CURRENT_TARGET))

/// Gniew: inny sprite i szybsze bicie serca
/mob/living/basic/ksiezyc_meteor_heart/proc/set_aggro(new_aggro)
	new_aggro = !!new_aggro
	if(aggroed == new_aggro)
		return
	aggroed = new_aggro
	icon_living = aggroed ? "heart_aggro" : "heart"
	if(stat != DEAD)
		icon_state = icon_living
	heartbeat?.set_tempo(aggroed)

/mob/living/basic/ksiezyc_meteor_heart/death(gibbed)
	. = ..()
	heartbeat?.stop()

/mob/living/basic/ksiezyc_meteor_heart/revive(full_heal = FALSE, admin_revive = FALSE)
	. = ..()
	if(.)
		heartbeat?.start()

/// Bicie serca, które milknie bez słuchaczy
/datum/looping_sound/ksiezyc_heartbeat
	mid_sounds = list('sound/effects/heart_beat.ogg' = 1)
	mid_length = 2 SECONDS
	volume = 40

/// Spokojne albo szybkie bicie; zmiana tempa restartuje pętlę
/datum/looping_sound/ksiezyc_heartbeat/proc/set_tempo(fast)
	var/new_length = fast ? 1 SECONDS : 2 SECONDS
	if(mid_length == new_length)
		return
	mid_length = new_length
	if(timerid)
		stop()
		start()

/datum/looping_sound/ksiezyc_heartbeat/sound_loop(starttime)
	if(!ksiezyc_heard())
		return
	return ..()

/// Czy w zasięgu dźwięku jest ktoś z klientem (żywy albo duch)
/datum/looping_sound/ksiezyc_heartbeat/proc/ksiezyc_heard()
	var/turf/source_turf = get_turf(parent)
	if(!source_turf)
		return FALSE
	var/max_distance = SOUND_RANGE + extra_range
	for(var/mob/listener as anything in SSmobs.clients_by_zlevel[source_turf.z])
		if(get_dist(listener, source_turf) <= max_distance)
			return TRUE
	for(var/mob/listener as anything in SSmobs.dead_players_by_zlevel[source_turf.z])
		if(get_dist(listener, source_turf) <= max_distance)
			return TRUE
	return FALSE

/// Pułapki z kolców pod celem (tg spine_traps)
/datum/action/cooldown/mob_cooldown/ksiezyc_spine_traps
	name = "Kolce"
	desc = "Wysuwa z ziemi kolce wokół celu."
	icon_icon = 'aquila/icons/planets/fauna/ksiezyc/meteor_heart.dmi'
	button_icon_state = "spikes_stabbing"
	cooldown_time = 15 SECONDS
	melee_cooldown_time = 0
	shared_cooldown = NONE
	/// Zasięg
	var/max_range = 7

/datum/action/cooldown/mob_cooldown/ksiezyc_spine_traps/Activate(atom/target)
	var/turf/target_turf = get_turf(target)
	if(!target_turf || !owner || get_dist(owner, target_turf) > max_range || !can_see(owner, target_turf, max_range))
		return FALSE
	owner.Shake(1, 0, 0.5 SECONDS)
	for(var/turf/open/place in range(1, target_turf))
		new /obj/effect/temp_visual/ksiezyc_spine_trap(place)
	StartCooldown()
	return TRUE

/// Kolce: wysuwają się, po sekundzie dźgają wszystko na polu, potem chowają
/obj/effect/temp_visual/ksiezyc_spine_trap
	name = "kolce"
	desc = "Z ziemi wysuwają się kościste kolce!"
	icon = 'aquila/icons/planets/fauna/ksiezyc/meteor_heart.dmi'
	icon_state = "spikes_emerge"
	layer = BELOW_MOB_LAYER
	randomdir = FALSE
	duration = 2 SECONDS
	/// Obrażenia
	var/damage = 15

/obj/effect/temp_visual/ksiezyc_spine_trap/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(stab)), 1 SECONDS)

/// Dźgnięcie wszystkiego, co stoi na polu (poza sercami)
/obj/effect/temp_visual/ksiezyc_spine_trap/proc/stab()
	icon_state = "spikes_stabbing"
	playsound(src, 'sound/weapons/pierce.ogg', 40, TRUE)
	for(var/mob/living/victim in loc)
		if(istype(victim, /mob/living/basic/ksiezyc_meteor_heart) || victim.stat == DEAD)
			continue
		victim.apply_damage(damage, BRUTE)
		victim.apply_status_effect(/datum/status_effect/ksiezyc_spine_slow)
		to_chat(victim, span_userdanger("Kolce przebijają ci nogi!"))

/// Spowolnienie od kolców
/datum/status_effect/ksiezyc_spine_slow
	id = "ksiezyc_spine_slow"
	duration = 2 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/ksiezyc_spine_slow/on_apply()
	owner.add_movespeed_modifier("ksiezyc_spine_slow", TRUE, 0, NONE, TRUE, 1.5)
	return TRUE

/datum/status_effect/ksiezyc_spine_slow/on_remove()
	owner.remove_movespeed_modifier("ksiezyc_spine_slow")

/// Serce śpi, dopóki ktoś go nie zaatakuje, potem rani kolcami
/datum/ai_controller/basic_controller/ksiezyc_meteor_heart
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = null
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/targeted_mob_ability,
	)

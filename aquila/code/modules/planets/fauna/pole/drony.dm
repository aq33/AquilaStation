// AQUILA - fauna planet, grupa pole: drony Syndykatu (zwiadowczy, łowca-zabójca, artyleryjski, railgun, złomiarski).
// Port: Goonstation code/obj/critter/drone.dm (/obj/critter/gunbot/drone, heavydrone, cannondrone, raildrone, buzzdrone: zachowanie
// i statystyki) oraz code/mob/living/critter/drone.dm (nazwy broni), kod Goona pisany od nowa na naszym basic mobie.
// Sprite'y: Goonstation icons/mob/critter/robotic/drone/{phaser,disruptor,artillery,railgun,saw}.dmi, CC BY-NC-SA 3.0.
// Dźwięki: Goonstation sound/machines/whistlebeep.ogg, sound/weapons/railgun.ogg, sound/effects/mag_warp.ogg (CC BY-NC-SA 3.0).
// Jak w Goonie: latają, świecą, działają w próżni, frakcja Syndykatu; losowa nazwa „Dron XX-<1..999>”; szukają celu w zasięgu
// 15 i strzelają z zasięgu ~7; po wypatrzeniu celu gwiżdżą; po każdym strzale 20% szans na porzucenie celu, 15% na unik w bok;
// gubią cel po serii nieudanych pościgów (frustracja 20-40 tików Goona); czasem piszczą; opis uszkodzeń przy oględzinach;
// śmierć: animacja rozpadu, po 2 s czujnik zbliżeniowy (25%), łup typu, dwie części elektroniki, szczątki, iskry.
// Różnice (decyzja D7 planu portu): HP ×0,5; railgun przebija moby, ale nie ściany (w Goonie niszczył też turfy na linii);
// pocisk artyleryjski ma mały wybuch (lekki, promień 1); unik po trafieniu przez wspólny element hit_dodge; drony nie
// usypiają bez graczy (robi to sam kontroler AI) i nie polują na pojazdy (na planetach ich nie ma); dron złomiarski tnie wręcz
// zamiast pocisku-wiertła o zasięgu 1 i kopie skałę na swojej drodze; łup railguna (buttcoin) to holoczip na 500 kredytów,
// łowcy-zabójcy (phaser) to laser.

/mob/living/basic/syndicate_drone
	name = "dron Syndykatu"
	desc = "Uzbrojony, zautomatyzowany dron zwiadowczy Syndykatu."
	icon = 'aquila/icons/planets/fauna/pole/drony.dmi'
	icon_state = "drone_phaser"
	icon_living = "drone_phaser"
	icon_dead = "drone_phaser-dead"
	gender = MALE
	mob_biotypes = list(MOB_ROBOTIC)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 33
	health = 33
	speed = 1
	damage_coeff = list(BRUTE = 1, BURN = 0.5, TOX = 0, CLONE = 0, STAMINA = 0, OXY = 0)
	melee_damage = 0
	attack_verb_continuous = "uderza"
	environment_smash = ENVIRONMENT_SMASH_STRUCTURES
	obj_damage = 30
	faction = list(FACTION_SYNDICATE)
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	unsuitable_heat_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 1500
	healable = FALSE
	sentience_type = SENTIENCE_ARTIFICIAL
	light_range = 3
	light_power = 0.8
	light_color = "#FF4040"
	verb_say = "stwierdza"
	verb_ask = "pyta"
	verb_exclaim = "oznajmia"
	speech_span = SPAN_ROBOT
	bubble_icon = "machine"
	response_help_continuous = "klepie"
	response_disarm_continuous = "popycha"
	response_harm_continuous = "uderza"
	speak_emote = list("piszczy")
	ai_controller = /datum/ai_controller/basic_controller/syndicate_drone
	/// Prefiks losowej nazwy (Goon: „Drone SC-123”)
	var/name_prefix = "SC"
	/// Pocisk drona
	var/projectile_type = /obj/item/projectile/beam/laser/pole_phaser
	/// Dźwięk strzału
	var/projectile_sound = 'sound/weapons/laser.ogg'
	/// Odstęp strzałów
	var/ranged_cooldown = 3 SECONDS
	/// Dźwięk wypatrzenia celu
	var/alert_sound = 'aquila/sound/planets/fauna/pole/whistlebeep.ogg'
	/// Łup typu drona (zawsze)
	var/drop_loot
	/// Szansa na porzucenie celu po strzale
	var/drop_target_chance = 20
	/// Szansa na unik w bok po strzale
	var/juke_chance = 15
	/// Licznik nieudanych pościgów
	var/frustration = 0
	/// Próg frustracji, po którym dron gubi cel
	var/frustration_limit = 10
	/// Trwa animacja rozpadu
	var/dying = FALSE

/mob/living/basic/syndicate_drone/Initialize(mapload)
	. = ..()
	name = "Dron [name_prefix]-[rand(1, 999)]"
	real_name = name
	AddElement(/datum/element/simple_flying)
	AddElement(/datum/element/hit_dodge, 20)
	set_drone_weapon()
	RegisterSignal(src, COMSIG_BASICMOB_PRE_ATTACK_RANGED, PROC_REF(on_shot))
	RegisterSignal(src, COMSIG_AI_BLACKBOARD_KEY_SET(BB_BASIC_MOB_CURRENT_TARGET), PROC_REF(on_target_found))

/// Broń drona (ranged_attacks); dron tnący nadpisuje to walką wręcz
/mob/living/basic/syndicate_drone/proc/set_drone_weapon()
	AddComponent(\
		/datum/component/ranged_attacks,\
		projectile_type = projectile_type,\
		projectile_sound = projectile_sound,\
		cooldown_time = ranged_cooldown,\
	)

/mob/living/basic/syndicate_drone/proc/on_target_found(datum/source)
	SIGNAL_HANDLER
	var/atom/target = ai_controller?.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(stat != CONSCIOUS || isnull(target))
		return
	frustration = 0
	playsound(src, alert_sound, 55, TRUE)
	visible_message(span_danger("<b>[src]</b> zaczyna ścigać [target]!"))

/// Po strzale: czasem porzuca cel albo robi unik w bok (Goon: CritterAttack/ChaseAttack)
/mob/living/basic/syndicate_drone/proc/on_shot(datum/source, atom/target, params)
	SIGNAL_HANDLER
	if(client)
		return
	visible_message(span_danger("<b>[src]</b> strzela do [target]!"))
	frustration = 0
	after_attack_tactics()

/mob/living/basic/syndicate_drone/proc/after_attack_tactics()
	if(prob(drop_target_chance))
		ai_controller?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	if(prob(juke_chance))
		addtimer(CALLBACK(src, PROC_REF(juke)), 0.1 SECONDS)

/// Unik w losową stronę
/mob/living/basic/syndicate_drone/proc/juke()
	if(stat != CONSCIOUS || !isturf(loc) || buckled || pulledby)
		return
	var/list/free = list()
	for(var/turf/open/place in orange(1, src))
		if(!is_blocked_turf(place))
			free += place
	if(length(free))
		var/turf/destination = pick(free)
		Move(destination, get_dir(src, destination))

/mob/living/basic/syndicate_drone/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat != CONSCIOUS || client || !ai_controller)
		return
	if(prob(7))
		visible_message("<b>[src] piszczy.</b>")
		playsound(src, 'sound/machines/twobeep.ogg', 55, TRUE)
	var/atom/target = ai_controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(isnull(target))
		frustration = 0
		return
	if(get_dist(src, target) > 7 || !can_see(src, target, 7))
		frustration++
		if(frustration >= frustration_limit)
			frustration = 0
			ai_controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/mob/living/basic/syndicate_drone/examine(mob/user)
	. = ..()
	if(stat == DEAD)
		return
	var/percent = health / maxHealth * 100
	if(percent >= 75)
		return
	if(percent >= 50)
		. += span_warning("Jest lekko [pick("powgniatany", "nadpalony", "osmalony", "porysowany")].")
	else if(percent >= 25)
		. += span_warning("Jest [pick("dość", "mocno", "wyraźnie")] [pick("powgniatany", "rozbity", "pokiereszowany", "nadpalony", "osmalony")].")
	else
		. += span_danger("Jest [pick("kompletnie", "całkiem", "straszliwie")] [pick("zmasakrowany", "rozbity", "połamany", "nadpalony", "zniszczony")].")

/mob/living/basic/syndicate_drone/death(gibbed)
	. = ..()
	if(dying || QDELETED(src))
		return
	dying = TRUE
	ai_controller?.set_ai_status(AI_STATUS_OFF)
	visible_message(span_danger("[src] iskrzy i zaczyna się rozpadać!"))
	do_sparks(2, TRUE, src)
	addtimer(CALLBACK(src, PROC_REF(fall_apart)), 2 SECONDS)

/// Koniec animacji rozpadu: łup, szczątki i iskry
/mob/living/basic/syndicate_drone/proc/fall_apart()
	if(QDELETED(src))
		return
	var/turf/place = drop_location()
	if(place)
		if(prob(25))
			new /obj/item/assembly/prox_sensor(place)
		drop_drone_loot(place)
		var/static/list/electronics = list(
			/obj/item/stock_parts/cell,
			/obj/item/stock_parts/capacitor,
			/obj/item/stock_parts/micro_laser,
			/obj/item/stock_parts/manipulator,
			/obj/item/stock_parts/scanning_module,
			/obj/item/assembly/signaler,
			/obj/item/stack/cable_coil/cut,
			/obj/item/bodypart/r_arm/robot,
		)
		for(var/i in 1 to 2)
			var/part_type = pick(electronics)
			new part_type(place)
		for(var/i in 1 to 3)
			new /obj/effect/decal/cleanable/robot_debris(place)
		do_sparks(2, TRUE, place)
	qdel(src)

/mob/living/basic/syndicate_drone/proc/drop_drone_loot(turf/place)
	if(drop_loot)
		new drop_loot(place)

/// Łowca-zabójca: ciężki disruptor rozbijający okna
/mob/living/basic/syndicate_drone/hunter_killer
	name = "dron łowca-zabójca Syndykatu"
	desc = "Ciężko uzbrojony dron łowca-zabójca Syndykatu."
	icon_state = "drone_disruptor"
	icon_living = "drone_disruptor"
	icon_dead = "drone_disruptor-dead"
	maxHealth = 125
	health = 125
	name_prefix = "HK"
	projectile_type = /obj/item/projectile/beam/laser/heavylaser/pole_disruptor
	projectile_sound = 'sound/weapons/lasercannonfire.ogg'
	ranged_cooldown = 4 SECONDS
	drop_loot = /obj/item/gun/energy/laser

/// Artyleryjski: pociski z małym wybuchem
/mob/living/basic/syndicate_drone/artillery
	name = "dron artyleryjski Syndykatu"
	desc = "Bardzo groźny dron Syndykatu z miniaturowym systemem artyleryjskim."
	icon_state = "drone_artillery"
	icon_living = "drone_artillery"
	icon_dead = "drone_artillery-dead"
	maxHealth = 100
	health = 100
	name_prefix = "AR"
	projectile_type = /obj/item/projectile/bullet/pole_artillery
	projectile_sound = 'sound/weapons/shotgunshot.ogg'
	ranged_cooldown = 5 SECONDS
	alert_sound = 'sound/machines/engine_alert1.ogg'
	ai_controller = /datum/ai_controller/basic_controller/syndicate_drone/artillery

/// Railgun: ostrzegawczy szum, po chwili promień przebijający wszystkie moby na linii (nie ściany)
/mob/living/basic/syndicate_drone/railgun
	name = "dron z railgunem Syndykatu"
	desc = "Eksperymentalny i skrajnie niebezpieczny dron Syndykatu z railgunem."
	icon_state = "drone_railgun"
	icon_living = "drone_railgun"
	icon_dead = "drone_railgun-dead"
	maxHealth = 400
	health = 400
	name_prefix = "X"
	projectile_type = /obj/item/projectile/beam/pole_railgun
	projectile_sound = null
	ranged_cooldown = 5 SECONDS
	/// Odstęp strzałów railguna (strzela sam, po ostrzeżeniu)
	COOLDOWN_DECLARE(rail_cooldown)

/mob/living/basic/syndicate_drone/railgun/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_BASICMOB_PRE_ATTACK_RANGED, PROC_REF(charge_rail), override = TRUE)

/mob/living/basic/syndicate_drone/railgun/drop_drone_loot(turf/place)
	new /obj/item/holochip(place, 500)

/// Zamiast zwykłego strzału: ostrzeżenie i strzał po 0,1-0,3 s (Goon: mag_warp.ogg, SPAWN(rand(1,3)))
/mob/living/basic/syndicate_drone/railgun/proc/charge_rail(datum/source, atom/target, params)
	SIGNAL_HANDLER
	if(!COOLDOWN_FINISHED(src, rail_cooldown))
		return COMPONENT_CANCEL_RANGED_ATTACK
	COOLDOWN_START(src, rail_cooldown, ranged_cooldown)
	playsound(src, 'aquila/sound/planets/fauna/pole/mag_warp.ogg', 50, TRUE)
	visible_message(span_danger("<b>[src]</b> ładuje railgun, celując w [target]!"))
	addtimer(CALLBACK(src, PROC_REF(fire_rail), get_turf(target)), rand(1, 3))
	if(!client)
		after_attack_tactics()
	return COMPONENT_CANCEL_RANGED_ATTACK

/// Zwraca wystrzelony promień (test dokańcza nim hitscan, który przy przeciążonym ticku leci dalej w następnym)
/mob/living/basic/syndicate_drone/railgun/proc/fire_rail(turf/target_turf)
	if(stat != CONSCIOUS || QDELETED(target_turf) || !isturf(loc) || target_turf == loc)
		return
	setDir(get_dir(src, target_turf))
	playsound(src, 'aquila/sound/planets/fauna/pole/railgun.ogg', 50, TRUE)
	var/obj/item/projectile/beam/pole_railgun/rail = new(loc)
	rail.firer = src
	rail.fired_from = src
	rail.preparePixelProjectile(target_turf, src)
	rail.fire()
	return rail

/// Złomiarski: piła wręcz z krwawieniem, kopie skałę na drodze
/mob/living/basic/syndicate_drone/salvage
	name = "dron złomiarski Syndykatu"
	desc = "Dron Syndykatu z piłą do złomu, zbudowany do zautomatyzowanego rozbierania wraków."
	icon_state = "drone_saw"
	icon_living = "drone_saw"
	icon_dead = "drone_saw-dead"
	maxHealth = 100
	health = 100
	name_prefix = "CR"
	melee_damage = 25
	melee_attack_cooldown = 2 SECONDS
	attack_verb_continuous = "tnie piłą"
	attack_sound = 'sound/weapons/circsawhit.ogg'
	attack_vis_effect = ATTACK_EFFECT_SLASH
	sharpness = SHARP_EDGED
	bare_wound_bonus = 15
	drop_loot = /obj/item/circular_saw
	ai_controller = /datum/ai_controller/basic_controller/syndicate_drone/salvage

/mob/living/basic/syndicate_drone/salvage/set_drone_weapon()
	return

/mob/living/basic/syndicate_drone/salvage/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(after_cut))

/mob/living/basic/syndicate_drone/salvage/proc/after_cut(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(client)
		return
	if(istype(target, /turf/closed/mineral))
		var/turf/closed/mineral/rock = target
		rock.gets_drilled()
		return
	if(result && isliving(target))
		after_attack_tactics()

// Kontrolery

/datum/ai_controller/basic_controller/syndicate_drone
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target/increased_range,
		/datum/ai_planning_subtree/attack_obstacle_in_path,
		/datum/ai_planning_subtree/basic_ranged_attack_subtree/syndicate_drone,
	)

/datum/ai_planning_subtree/basic_ranged_attack_subtree/syndicate_drone
	ranged_attack_behavior = /datum/ai_behavior/basic_ranged_attack/syndicate_drone

/datum/ai_behavior/basic_ranged_attack/syndicate_drone
	required_distance = 6
	chase_range = 15
	avoid_friendly_fire = TRUE

/// Artyleria nie podlatuje blisko: wybuch trafiłby też drona
/datum/ai_controller/basic_controller/syndicate_drone/artillery
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target/increased_range,
		/datum/ai_planning_subtree/attack_obstacle_in_path,
		/datum/ai_planning_subtree/basic_ranged_attack_subtree/syndicate_drone_artillery,
	)

/datum/ai_planning_subtree/basic_ranged_attack_subtree/syndicate_drone_artillery
	ranged_attack_behavior = /datum/ai_behavior/basic_ranged_attack/syndicate_drone_artillery

/datum/ai_behavior/basic_ranged_attack/syndicate_drone_artillery
	required_distance = 6
	chase_range = 15
	avoid_friendly_fire = TRUE

/datum/ai_behavior/basic_ranged_attack/syndicate_drone_artillery/perform(delta_time, datum/ai_controller/controller, target_key, targeting_strategy_key, hiding_location_key)
	var/atom/target = controller.blackboard[target_key]
	if(!QDELETED(target) && get_dist(controller.pawn, target) < 3)
		return AI_BEHAVIOR_DELAY
	return ..()

/datum/ai_controller/basic_controller/syndicate_drone/salvage
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target/increased_range,
		/datum/ai_planning_subtree/attack_obstacle_in_path/syndicate_drone_salvage,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/datum/ai_planning_subtree/attack_obstacle_in_path/syndicate_drone_salvage
	attack_behaviour = /datum/ai_behavior/attack_obstructions/syndicate_drone_salvage

/// Tnie też skałę (kopie się przez nią do celu)
/datum/ai_behavior/attack_obstructions/syndicate_drone_salvage

/datum/ai_behavior/attack_obstructions/syndicate_drone_salvage/attack_in_direction(datum/ai_controller/controller, mob/living/basic/basic_mob, direction)
	var/turf/next_step = get_step(basic_mob, direction)
	if(istype(next_step, /turf/closed/mineral))
		basic_mob.melee_attack(next_step)
		return TRUE
	return ..()

// Pociski

/// Phaser drona zwiadowczego (Goon: S-1 Light Anti-Personnel Energy Sling, 20 obrażeń)
/obj/item/projectile/beam/laser/pole_phaser
	name = "pocisk fazowy"
	damage = 20
	range = 7

/// Disruptor łowcy-zabójcy (Goon: S-7 Heavy Waveform Disruptor): rozbija okna z szansą 80%
/obj/item/projectile/beam/laser/heavylaser/pole_disruptor
	name = "wiązka disruptora"
	damage = 35

/obj/item/projectile/beam/laser/heavylaser/pole_disruptor/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	if(istype(target, /obj/structure/window) && prob(80))
		var/obj/structure/window/window = target
		window.deconstruct(FALSE)

/// Pocisk artyleryjski (Goon: S-42 Cluster Munition Shells): 25 obrażeń i mały wybuch przy trafieniu i na końcu zasięgu
/obj/item/projectile/bullet/pole_artillery
	name = "pocisk wybuchowy"
	damage = 25
	range = 6

/obj/item/projectile/bullet/pole_artillery/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	pole_blast(get_turf(target))

/obj/item/projectile/bullet/pole_artillery/on_range()
	pole_blast(get_turf(src))
	return ..()

/obj/item/projectile/bullet/pole_artillery/proc/pole_blast(turf/place)
	if(place)
		explosion(place, -1, -1, 1, 0)

/// Railgun (Goon: S-51 Sustained Hardlight Barrager): promień przebija moby, zatrzymują go ściany
/obj/item/projectile/beam/pole_railgun
	name = "promień railguna"
	icon_state = "heavylaser"
	damage = 35
	damage_type = BRUTE
	armour_penetration = 20
	hitscan = TRUE
	projectile_piercing = PASSMOB
	range = 12
	tracer_type = /obj/effect/projectile/tracer/heavy_laser
	muzzle_type = /obj/effect/projectile/muzzle/heavy_laser
	impact_type = /obj/effect/projectile/impact/heavy_laser

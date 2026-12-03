// AQUILA - fauna planet, śmietnisko: zepsuty robot wojskowy.
// Port: Bubberstation modular_zubbers/code/modules/mob/living/basic/malf_borgs/ (malf_borg.dm, big_guy/big_guy.dm), kod AGPLv3,
// pierwotnie Skyrat /mob/living/simple_animal/hostile/evilborg/bigguy; sprite'y sentrybot i sentrybot_d z Bubbera
// modular_skyrat/master_files/icons/mob/newmobs.dmi (CC BY-SA 3.0) w aquila/icons/planets/fauna/smietnisko/military_robot.dmi.
// Różnice względem Bubbera: AI tg simple_skirmisher złożone z naszych poddrzew (strzał z dystansu przez ranged_skirmish,
// wręcz z bliska); bez reszty rodziny malf_borg (pies, inżynier, sanitariusz itd.), bez wound_bonus (nie mamy CANT_WOUND
// dla basic mobów); szczątki robota jako łup przy śmierci zamiast guaranteed_butcher_results.

/mob/living/basic/smietnisko_military_robot
	name = "zepsuty robot wojskowy"
	desc = "Wojskowa jednostka robotyczna, zhakowana albo uszkodzona. Ta wygląda na naprawdę twardą."
	icon = 'aquila/icons/planets/fauna/smietnisko/military_robot.dmi'
	icon_state = "sentrybot"
	icon_living = "sentrybot"
	icon_dead = "sentrybot_d"
	gender = NEUTER
	mob_biotypes = list(MOB_ROBOTIC)
	faction = list(FACTION_HOSTILE)
	combat_mode = TRUE
	health = 250
	maxHealth = 250
	speed = 0.9
	melee_damage = 8
	obj_damage = 15
	armour_penetration = 10
	melee_attack_cooldown = 2 SECONDS
	attack_verb_continuous = "uderza kolbą"
	attack_sound = 'sound/weapons/smash.ogg'
	attack_vis_effect = ATTACK_EFFECT_SMASH
	healable = FALSE
	hardattacks = TRUE
	speak_emote = list("stwierdza")
	verb_say = "stwierdza"
	verb_ask = "pyta"
	verb_exclaim = "oznajmia"
	verb_yell = "alarmuje"
	bubble_icon = "machine"
	speech_span = SPAN_ROBOT
	death_message = "sypie iskrami i zamiera!"
	damage_coeff = list(BRUTE = 1, BURN = 1, TOX = 0, CLONE = 0, STAMINA = 0, OXY = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = INFINITY
	gold_core_spawnable = HOSTILE_SPAWN
	discovery_points = 500
	ai_controller = /datum/ai_controller/basic_controller/smietnisko_military_robot

/mob/living/basic/smietnisko_military_robot/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/ranged_attacks, projectile_type = /obj/item/projectile/bullet/c45, projectile_sound = 'sound/weapons/gunshot_smg.ogg')
	var/static/list/death_loot = list(/obj/effect/decal/cleanable/robot_debris)
	AddElement(/datum/element/death_drops, death_loot)

/mob/living/basic/smietnisko_military_robot/death(gibbed)
	do_sparks(3, TRUE, src)
	return ..()

/// tg simple_skirmisher: strzela z dystansu, z bliska bije
/datum/ai_controller/basic_controller/smietnisko_military_robot
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk/less_walking
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/ranged_skirmish,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/attack_obstacle_in_path,
	)

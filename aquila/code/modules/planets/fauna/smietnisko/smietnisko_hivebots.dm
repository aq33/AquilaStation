// AQUILA - fauna planet, śmietnisko: warianty hivebotów z Polarisa.
// Port: PolarisSS13 code/modules/mob/living/simple_mob/subtypes/mechanical/hivebot/ (hivebot.dm, ranged_damage.dm, tank.dm,
// support.dm), kod AGPLv3; sprite'y yellow/white/red z Polarisa icons/mob/hivebot.dmi (CC BY-SA 3.0) w
// aquila/icons/planets/fauna/smietnisko/hivebot_polaris.dmi, reszta z naszego icons/mob/hivebot.dmi.
// Podtypy naszego basic hivebota (aquila/code/modules/mob/living/basic/space_fauna/hivebot.dm). Różnice względem Polarisa:
// - HP w skali Polarisa (strzelcy 60, strażnik 120, pancerne i dowódca 150), bez stref trafień („central chassis” itd.);
// - pancerz z mob_armor (framework fauny planet), bez płaskiego `armor_soak`;
// - osłabienie od pałki pancernych (Polaris: modifier hivebot_weaken) to status z +1 spowolnienia na 3 s; bez kar do celności,
//   uniku i szybkości ataku (nasze ludzkie moby ich nie mają); bez wymuszonego „taunt” na AI ofiary;
// - aura dowódcy (Polaris: modifier hivebot_commander_buff) to status na hivebotach w zasięgu 4: obrażenia wręcz ×1,3,
//   ataki i strzały ×1,3 częściej, szybszy ruch; bez celności i uniku; bez wariantu autofollow;
// - ember: pocisk podpala (fire_stacks + zapłon) zamiast Polarisowego modyfikatora ognia na 6 s; odporny na gorąco;
// - strażnik wraca na miejsce, w którym się pojawił (w Polarisie AI strażnika było „todo”);
// - szybkostrzelny strzela co 1 s (Polaris 0,5 s), bo obrażenia pocisku są u nas takie same jak w Polarisie, a nasza fauna
//   jest słabsza; bez mechanika hivebotów (decyzja D5).

/// Klucz tablicy AI: pole, którego pilnuje strażnik
#define BB_SMIETNISKO_GUARD_HOME "BB_smietnisko_guard_home"

/obj/item/projectile/smietnisko_ember
	name = "żar"
	icon = 'icons/effects/effects.dmi'
	icon_state = "explosion_particle"
	damage = 0
	nodamage = TRUE
	damage_type = BURN
	hitsound_wall = 'sound/weapons/effects/searwall.ogg'
	/// Ile warstw ognia dostaje trafiony
	var/fire_stacks = 2

/obj/item/projectile/smietnisko_ember/on_hit(atom/target, blocked = FALSE)
	. = ..()
	if(!isliving(target) || blocked >= 100)
		return
	var/mob/living/victim = target
	victim.adjust_fire_stacks(fire_stacks)
	victim.IgniteMob()

/// Wspólna baza wariantów z Polarisa: strzał z dowolnego pocisku zamiast stałego pocisku hivebota
/mob/living/basic/hivebot/polaris
	name = "hivebot"
	desc = "Robot. Wygląda na dość wytrzymałego, ale nie ma prawdziwej broni."
	icon_state = "basic"
	icon_living = "basic"
	icon_dead = "basic"
	health = 60
	maxHealth = 60
	melee_damage = 5
	gold_core_spawnable = NO_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/hivebot/polaris_ranged
	/// Pocisk; bez niego hivebot walczy wręcz
	var/polaris_projectile
	/// Dźwięk strzału
	var/polaris_projectile_sound = 'sound/weapons/gunshot.ogg'
	/// Odstęp między strzałami
	var/polaris_cooldown = 3 SECONDS

/mob/living/basic/hivebot/polaris/Initialize(mapload)
	. = ..()
	if(polaris_projectile)
		AddComponent(/datum/component/ranged_attacks, projectile_type = polaris_projectile, projectile_sound = polaris_projectile_sound, cooldown_time = polaris_cooldown)

/// Hivebot strzelec
/mob/living/basic/hivebot/polaris/ranged
	name = "hivebot strzelec"
	desc = "Robot z prowizoryczną wbudowaną bronią palną."
	icon_state = "ranged"
	icon_living = "ranged"
	icon_dead = "ranged"
	polaris_projectile = /obj/item/projectile/hivebotbullet

/// Szybkostrzelny hivebot
/mob/living/basic/hivebot/polaris/rapid
	name = "szybkostrzelny hivebot"
	desc = "Robot z prymitywnym, ale zabójczym wbudowanym karabinem."
	icon_state = "ranged"
	icon_living = "ranged"
	icon_dead = "ranged"
	polaris_projectile = /obj/item/projectile/hivebotbullet
	polaris_cooldown = 1 SECONDS

/// Laserowy hivebot
/mob/living/basic/hivebot/polaris/laser
	name = "laserowy hivebot"
	desc = "Robot z wbudowaną bronią fotonową."
	icon_state = "ranged"
	icon_living = "ranged"
	icon_dead = "ranged"
	polaris_projectile = /obj/item/projectile/beam/laser
	polaris_projectile_sound = 'sound/weapons/laser.ogg'

/// Jonowy hivebot: psuje roboty i elektronikę
/mob/living/basic/hivebot/polaris/ion
	name = "jonowy hivebot"
	desc = "Robot z projektorem impulsów elektromagnetycznych."
	icon = 'aquila/icons/planets/fauna/smietnisko/hivebot_polaris.dmi'
	icon_state = "yellow"
	icon_living = "yellow"
	icon_dead = "yellow"
	polaris_projectile = /obj/item/projectile/ion
	polaris_projectile_sound = 'sound/weapons/laser.ogg'

/// Żarowy hivebot: podpala cele
/mob/living/basic/hivebot/polaris/ember
	name = "żarowy hivebot"
	desc = "Robot, który najwyraźniej piecze wrogów ogniem."
	icon = 'aquila/icons/planets/fauna/smietnisko/hivebot_polaris.dmi'
	icon_state = "red"
	icon_living = "red"
	icon_dead = "red"
	maximum_survivable_temperature = INFINITY
	damage_coeff = list(BRUTE = 1, BURN = 0.5, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	polaris_projectile = /obj/item/projectile/smietnisko_ember
	polaris_projectile_sound = 'sound/weapons/laser.ogg'

/// Strażnik: silny strzelec, który nie odchodzi daleko od swojego miejsca
/mob/living/basic/hivebot/polaris/guard
	name = "hivebot strażnik"
	desc = "Robot, który chyba czegoś pilnuje."
	icon_state = "strong"
	icon_living = "strong"
	icon_dead = "strong"
	health = 120
	maxHealth = 120
	melee_damage = 15
	polaris_projectile = /obj/item/projectile/hivebotbullet
	polaris_projectile_sound = 'sound/weapons/gunshot_smg.ogg'
	ai_controller = /datum/ai_controller/basic_controller/hivebot/polaris_ranged/guard

/mob/living/basic/hivebot/polaris/guard/Initialize(mapload)
	. = ..()
	ai_controller?.set_blackboard_key(BB_SMIETNISKO_GUARD_HOME, get_turf(src))

/// Pancerny hivebot: wolny, bije pałką, która osłabia
/mob/living/basic/hivebot/polaris/armored
	name = "pancerny hivebot"
	desc = "Robot zakuty w ciężki pancerz."
	health = 150
	maxHealth = 150
	melee_damage = 3
	speed = 2
	attack_verb_continuous = "dźga"
	attack_sound = 'sound/weapons/egloves.ogg'
	attack_vis_effect = null
	mob_armor = list("melee" = 40, "bullet" = 40, "laser" = 40, "energy" = 30, "bomb" = 30)
	ai_controller = /datum/ai_controller/basic_controller/hivebot

/mob/living/basic/hivebot/polaris/armored/Initialize(mapload)
	. = ..()
	transform = transform.Scale(1.5)
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(weaken_target))

/// Trafiony pałką traci siły na 3 s
/mob/living/basic/hivebot/polaris/armored/proc/weaken_target(mob/living/basic/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !isliving(target))
		return
	var/mob/living/victim = target
	if(victim.stat != DEAD)
		victim.apply_status_effect(/datum/status_effect/smietnisko_hivebot_weaken)

/// Hivebot do walki wręcz: pancerz chroni przed ciosami, nie przed strzałami
/mob/living/basic/hivebot/polaris/armored/riot
	name = "hivebot do tłumienia zamieszek"
	desc = "Robot wyspecjalizowany w walce wręcz."
	mob_armor = list("melee" = 70)

/// Dowódca: sam słaby, ale wzmacnia hiveboty w pobliżu
/mob/living/basic/hivebot/polaris/commander
	name = "hivebot dowódca"
	desc = "Robot, który najwyraźniej kieruje pozostałymi."
	icon = 'aquila/icons/planets/fauna/smietnisko/hivebot_polaris.dmi'
	icon_state = "white"
	icon_living = "white"
	icon_dead = "white"
	health = 150
	maxHealth = 150
	melee_damage = 2
	speed = 1.5
	attack_verb_continuous = "dźga"
	ai_controller = /datum/ai_controller/basic_controller/hivebot
	/// Zasięg aury
	var/command_range = 4

/mob/living/basic/hivebot/polaris/commander/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat == DEAD)
		return
	command_hivebots()

/// Wzmacnia wszystkie hiveboty swojej frakcji w zasięgu (bez siebie)
/mob/living/basic/hivebot/polaris/commander/proc/command_hivebots()
	for(var/mob/living/basic/hivebot/member in faction_members(command_range))
		if(istype(member, /mob/living/basic/hivebot/polaris/commander))
			continue
		member.apply_status_effect(/datum/status_effect/smietnisko_hivebot_command)

/// Osłabienie od pałki pancernego hivebota
/datum/status_effect/smietnisko_hivebot_weaken
	id = "smietnisko_hivebot_weaken"
	duration = 3 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/smietnisko_hivebot_weaken/on_apply()
	owner.add_movespeed_modifier("smietnisko_hivebot_weaken", TRUE, 0, NONE, TRUE, 1)
	to_chat(owner, span_warning("Czujesz, jak opadasz z sił..."))
	return TRUE

/datum/status_effect/smietnisko_hivebot_weaken/on_remove()
	owner.remove_movespeed_modifier("smietnisko_hivebot_weaken")
	to_chat(owner, span_notice("Czujesz się lepiej."))

/// Sygnał od dowódcy: hivebot bije mocniej, częściej strzela i szybciej się rusza
/datum/status_effect/smietnisko_hivebot_command
	id = "smietnisko_hivebot_command"
	duration = 3 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null
	/// Mnożnik obrażeń i szybkości ataku
	var/boost = 1.3
	/// Wartości sprzed wzmocnienia
	var/old_melee_damage
	var/old_melee_cooldown
	var/old_ranged_cooldown

/datum/status_effect/smietnisko_hivebot_command/on_apply()
	if(!isbasicmob(owner))
		return FALSE
	var/mob/living/basic/robot = owner
	old_melee_damage = robot.melee_damage
	old_melee_cooldown = robot.melee_attack_cooldown
	robot.melee_damage = old_melee_damage * boost
	robot.melee_attack_cooldown = old_melee_cooldown / boost
	var/datum/component/ranged_attacks/gun = robot.GetComponent(/datum/component/ranged_attacks)
	if(gun)
		old_ranged_cooldown = gun.cooldown_time
		gun.cooldown_time = old_ranged_cooldown / boost
	robot.add_movespeed_modifier("smietnisko_hivebot_command", TRUE, 0, NONE, TRUE, -0.5)
	return TRUE

/datum/status_effect/smietnisko_hivebot_command/on_remove()
	var/mob/living/basic/robot = owner
	robot.melee_damage = old_melee_damage
	robot.melee_attack_cooldown = old_melee_cooldown
	var/datum/component/ranged_attacks/gun = robot.GetComponent(/datum/component/ranged_attacks)
	if(gun && old_ranged_cooldown)
		gun.cooldown_time = old_ranged_cooldown
	robot.remove_movespeed_modifier("smietnisko_hivebot_command")

/// Strzelcy z Polarisa: nie strzelają przez swoich (firing_lanes), częstość strzałów pilnuje komponent
/datum/ai_controller/basic_controller/hivebot/polaris_ranged
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_ranged_attack_subtree/smietnisko_hivebot,
		/datum/ai_planning_subtree/attack_obstacle_in_path,
		/datum/ai_planning_subtree/hive_communicate,
	)

/datum/ai_controller/basic_controller/hivebot/polaris_ranged/guard
	idle_behavior = /datum/idle_behavior/idle_random_walk/smietnisko_guard

/datum/ai_planning_subtree/basic_ranged_attack_subtree/smietnisko_hivebot
	ranged_attack_behavior = /datum/ai_behavior/basic_ranged_attack/smietnisko_hivebot

/datum/ai_behavior/basic_ranged_attack/smietnisko_hivebot
	action_cooldown = 0.5 SECONDS
	avoid_friendly_fire = TRUE

/// Strażnik krąży najwyżej 2 pola od swojego miejsca, a odciągnięty dalej wraca
/datum/idle_behavior/idle_random_walk/smietnisko_guard
	/// Jak daleko wolno odejść
	var/guard_range = 2

/datum/idle_behavior/idle_random_walk/smietnisko_guard/perform_idle_behavior(delta_time, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	var/turf/home = controller.blackboard[BB_SMIETNISKO_GUARD_HOME]
	if(!home || home.z != living_pawn.z || !isturf(living_pawn.loc) || living_pawn.pulledby || !(living_pawn.mobility_flags & MOBILITY_MOVE))
		return ..()
	if(get_dist(living_pawn, home) <= guard_range)
		if(!DT_PROB(walk_chance, delta_time))
			return
		var/move_dir = pick(GLOB.alldirs)
		var/turf/destination_turf = get_step(living_pawn, move_dir)
		if(!destination_turf?.can_cross_safely(living_pawn) || get_dist(destination_turf, home) > guard_range)
			return
		living_pawn.Move(destination_turf, move_dir)
		return
	var/turf/step_home = get_step_towards(living_pawn, home)
	if(step_home)
		living_pawn.Move(step_home, get_dir(living_pawn, step_home))

#undef BB_SMIETNISKO_GUARD_HOME

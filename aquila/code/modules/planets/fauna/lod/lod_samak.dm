// AQUILA: samak - port of Baystation12 code/modules/mob/living/simple_animal/hostile/retaliate/exoplanet.dm
// (/mob/living/simple_animal/hostile/retaliate/beast/samak and /alt; AGPLv3) on our basic mobs.
// Sprites: Baystation12 icons/mob/simple_animal/animal.dmi (samak, samak_dead, samak-alt, samak-alt_dead; CC BY-SA 3.0),
// copied to aquila/icons/planets/fauna/lod/samak.dmi.
// As in Bay: a fast, armoured (15% against melee) predator that only hits back while fed, gets hungry over time and then
// hunts anything, and eats the corpses of animals next to it (leaving bones), which sates it.
// Changes against Bay:
// - its hunger starts at a random value (Bay: 0, so every samak was harmless for the first 15 minutes of the round);
// - it charges at its prey (our planet_charge): the "ambush" of its description, which Bay's code never did;
// - the beast AI of Bay is our planning subtrees: hit back always, look for prey only while hungry.

#define LOD_BB_SAMAK_HUNGRY "BB_lod_samak_hungry"

/mob/living/basic/samak
	name = "samak"
	desc = "Szybki, opancerzony drapieżnik przywykły do ukrywania się i atakowania z zasadzki w zimnym terenie."
	icon = 'aquila/icons/planets/fauna/lod/samak.dmi'
	icon_state = "samak"
	icon_living = "samak"
	icon_dead = "samak_dead"
	faction = list("samak")
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	maxHealth = 125
	health = 125
	speed = 1
	melee_damage = 15
	sharpness = SHARP_EDGED
	attack_verb_continuous = "drapie"
	attack_sound = 'sound/weapons/slash.ogg'
	attack_vis_effect = ATTACK_EFFECT_CLAW
	combat_mode = TRUE
	mob_size = MOB_SIZE_LARGE
	mob_armor = list("melee" = 15)
	butcher_results = list(/obj/item/food/meat/slab = 4, /obj/item/stack/sheet/bone = 2)
	speak_emote = list("chrząka")
	weather_immunities = list("snow")
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	unsuitable_cold_damage = 0
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/samak
	/// Grows every Life() tick; over 500 the samak hunts, under 100 it is fed and only defends itself
	var/hunger = 0
	/// Our ambush charge
	var/datum/action/cooldown/mob_cooldown/planet_charge/samak/charge

/mob/living/basic/samak/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	hunger = rand(0, 600)
	charge = new(src)
	charge.Grant(src)
	ai_controller.set_blackboard_key(BB_TARGETED_ACTION, charge)
	update_hunger()

/mob/living/basic/samak/Destroy()
	QDEL_NULL(charge)
	return ..()

/mob/living/basic/samak/Life(seconds, times_fired)
	. = ..()
	if(stat == DEAD)
		return
	hunger++
	if(hunger >= 100)
		eat_corpses()
	update_hunger()

/// Eat the dead animals next to us
/mob/living/basic/samak/proc/eat_corpses()
	for(var/mob/living/prey in range(1, src))
		if(prey == src || prey.stat != DEAD || !(isbasicmob(prey) || isanimal(prey)))
			continue
		// Ciało gracza (także po wyjściu ducha) zostaje do wskrzeszenia
		if(prey.mind || prey.key)
			continue
		visible_message(span_warning("[src] pożera ciało [prey]!"))
		var/obj/effect/decal/remains/xeno/bones = new(get_turf(prey))
		bones.desc += " Wyglądają, jakby należały do: [prey.name]."
		hunger = max(0, hunger - 5 * prey.maxHealth)
		if(prob(5))
			prey.gib()
		else
			qdel(prey)

/// Fed samaks leave people alone, hungry ones hunt
/mob/living/basic/samak/proc/update_hunger()
	if(hunger < 100)
		ai_controller?.set_blackboard_key(LOD_BB_SAMAK_HUNGRY, FALSE)
	else if(hunger > 500)
		ai_controller?.set_blackboard_key(LOD_BB_SAMAK_HUNGRY, TRUE)

/// A player in the samak charges by clicking something out of reach
/mob/living/basic/samak/RangedAttack(atom/target, modifiers)
	. = ..()
	charge?.Trigger(target = target)

/mob/living/basic/samak/alt
	desc = "Szybki, opancerzony drapieżnik przywykły do ukrywania się i atakowania z zasadzki."
	icon_state = "samak-alt"
	icon_living = "samak-alt"
	icon_dead = "samak-alt_dead"

/datum/action/cooldown/mob_cooldown/planet_charge/samak
	name = "Skok z zasadzki"
	desc = "Rzuca się na ofiarę i ją przewraca."
	cooldown_time = 10 SECONDS
	charge_distance = 6
	knockdown_duration = 1.5 SECONDS

/datum/ai_controller/basic_controller/samak
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_TARGET_MINIMUM_STAT = HARD_CRIT,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate/check_faction,
		/datum/ai_planning_subtree/simple_find_target/lod_hungry,
		/datum/ai_planning_subtree/targeted_mob_ability/planet_charge,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/samak,
	)

/// Looks for prey only while the samak is hungry
/datum/ai_planning_subtree/simple_find_target/lod_hungry

/datum/ai_planning_subtree/simple_find_target/lod_hungry/SelectBehaviors(datum/ai_controller/controller, delta_time)
	if(!controller.blackboard[LOD_BB_SAMAK_HUNGRY])
		return
	return ..()

/datum/ai_planning_subtree/random_speech/samak
	speech_chance = 2
	speak = list("Hruuugh!", "Hrunnph")
	emote_see = list("grzebie łapą w ziemi.", "potrząsa grzywą.", "tupie.")
	emote_hear = list("węszy.")

#undef LOD_BB_SAMAK_HUNGRY

// AQUILA: motłoch i motłoch śnieżny (rabble, snow rabble) - port of tgstation
// code/modules/mob/living/basic/lavaland/legion/legion_monkey.dm (/mob/living/basic/mining/legion/lesser and /lesser/snow;
// AGPLv3) and code/datums/components/regenerator.dm (AGPLv3) on our basic legion (mob/living/basic/lavaland/legion/).
// Sprites: tgstation icons/mob/simple/lavaland/lavaland_monsters.dmi (legion_lesser) and icons/mob/simple/icemoon/
// icemoon_monsters.dmi (snow_lesser, snow_lesser_alive; CC BY-SA 3.0), copied to aquila/icons/planets/fauna/lod/rabble.dmi.
// What it does, as in tg: a legion-infested monkey without the biomass to make skulls; it bites, regenerates when left alone
// for a while (with a red glow) and leaves the monkey's body behind; the snow one hides as a heap of snow until it aggroes.
// Changes against tg:
// - no vent crawling AI (planets have no vents); our legions do not infest monkeys, so the rabble only spawns as fauna;
// - the regenerator is a small version of tg's component (lod_regenerator below): it watches the health every Life() tick
//   instead of the damage signal, which our basic mobs do not send.

/mob/living/basic/mining/legion/lesser
	name = "motłoch"
	desc = "Pod falującą masą zepsucia wciąż widać, czym kiedyś było: małpą. Ma za mało biomasy, żeby się rozmnażać."
	icon = 'aquila/icons/planets/fauna/lod/rabble.dmi'
	icon_state = "legion_lesser"
	icon_living = "legion_lesser"
	icon_dead = "legion_lesser"
	pass_flags = PASSTABLE
	speed = 5
	maxHealth = 40
	health = 40
	melee_damage = 10
	attack_verb_continuous = "szarpie"
	attack_vis_effect = ATTACK_EFFECT_BITE
	attack_sound = 'sound/weapons/bite.ogg'
	speak_emote = list("skrzeczy")
	corpse_type = null
	crusher_loot = null
	ai_controller = /datum/ai_controller/basic_controller/legion_lesser

/mob/living/basic/mining/legion/lesser/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/lod_regenerator, outline_colour = "#ff6464")

/mob/living/basic/mining/legion/lesser/assign_abilities()
	return

/mob/living/basic/mining/legion/lesser/get_loot_list()
	return

/// The monkey under the corruption stays behind
/mob/living/basic/mining/legion/lesser/death(gibbed)
	if(!gibbed && isturf(loc))
		var/mob/living/carbon/monkey/corpse = new(loc)
		corpse.death()
	return ..()

/// Ice planet variant, hiding as a heap of snow
/mob/living/basic/mining/legion/lesser/snow
	name = "motłoch śnieżny"
	desc = "Pod ubitym śniegiem widać, czym kiedyś było: małpą. Nie wygląda przyjaźnie."
	icon_state = "snow_lesser"
	icon_living = "snow_lesser"
	icon_dead = "snow_lesser"
	weather_immunities = list("snow")

/mob/living/basic/mining/legion/lesser/snow/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/appearance_on_aggro, aggro_state = "snow_lesser_alive") // Surprise! I was real!

/datum/ai_controller/basic_controller/legion_lesser
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_TARGET_MINIMUM_STAT = HARD_CRIT,
	)
	ai_traits = STOP_MOVING_WHEN_PULLED
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate/check_faction,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/**
 * Regenerates the mob while it has not been hurt for a while (tg regenerator component): after regeneration_delay without
 * losing health it heals brute_per_second (twice as fast in crit) and glows in outline_colour.
 */
/datum/component/lod_regenerator
	/// You will only regain health if you haven't been hurt for this long
	var/regeneration_delay
	/// Healed every second
	var/brute_per_second
	/// Colour of the glow while regenerating, or null
	var/outline_colour
	/// Health at the last check
	var/last_health
	/// When we were last hurt
	var/last_hurt_time = 0
	/// Are we glowing
	var/regenerating = FALSE

/datum/component/lod_regenerator/Initialize(regeneration_delay = 6 SECONDS, brute_per_second = 2, outline_colour = "#a6e6a6")
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	src.regeneration_delay = regeneration_delay
	src.brute_per_second = brute_per_second
	src.outline_colour = outline_colour
	var/mob/living/living_parent = parent
	last_health = living_parent.health

/datum/component/lod_regenerator/RegisterWithParent()
	RegisterSignal(parent, COMSIG_LIVING_LIFE, PROC_REF(on_life))

/datum/component/lod_regenerator/UnregisterFromParent()
	UnregisterSignal(parent, COMSIG_LIVING_LIFE)
	stop_regenerating()

/datum/component/lod_regenerator/proc/on_life(mob/living/source, delta_time, times_fired)
	SIGNAL_HANDLER
	tick(delta_time)

/// One Life() tick: note new damage, heal when left alone long enough
/datum/component/lod_regenerator/proc/tick(delta_time = 2)
	var/mob/living/living_parent = parent
	if(living_parent.stat == DEAD)
		stop_regenerating()
		return
	if(living_parent.health < last_health)
		last_hurt_time = world.time
		stop_regenerating()
	if(world.time - last_hurt_time < regeneration_delay || living_parent.health >= living_parent.maxHealth)
		last_health = living_parent.health
		if(living_parent.health >= living_parent.maxHealth)
			stop_regenerating()
		return
	if(!regenerating)
		start_regenerating()
	var/heal_mod = living_parent.stat >= SOFT_CRIT ? 2 : 1
	living_parent.adjustBruteLoss(-heal_mod * brute_per_second * delta_time)
	last_health = living_parent.health

/datum/component/lod_regenerator/proc/start_regenerating()
	regenerating = TRUE
	var/mob/living/living_parent = parent
	living_parent.visible_message(span_notice("Rany [living_parent] zaczynają się zasklepiać!"))
	if(!outline_colour)
		return
	living_parent.add_filter("lod_regenerator", 2, list("type" = "outline", "color" = outline_colour, "alpha" = 0, "size" = 1))
	var/filter = living_parent.get_filter("lod_regenerator")
	animate(filter, alpha = 200, time = 0.5 SECONDS, loop = -1)
	animate(alpha = 0, time = 0.5 SECONDS)

/datum/component/lod_regenerator/proc/stop_regenerating()
	if(!regenerating)
		return
	regenerating = FALSE
	var/mob/living/living_parent = parent
	var/filter = living_parent.get_filter("lod_regenerator")
	if(filter)
		animate(filter)
	living_parent.remove_filter("lod_regenerator")

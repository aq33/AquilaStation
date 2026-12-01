// AQUILA: gronostaj i młody gronostaj (stoat, stoat kit) - port of tgstation code/modules/mob/living/basic/stoats/stoat.dm
// and stoat_ai.dm (AGPLv3) on our basic mobs. Sprites: tgstation icons/mob/simple/pets.dmi (stoat, stoat_dead, kit_stoat,
// kit_stoat_dead; CC BY-SA 3.0), copied to aquila/icons/planets/fauna/lod/stoat.dmi. Sound: tgstation
// sound/mobs/non-humanoids/stoat/stoat_sounds.ogg (CC BY-SA 3.0), copied to aquila/sound/planets/fauna/lod/.
// What it does, as in tg: a small vermin hunter that goes for anything smaller than itself, steals shiny things (ID cards,
// guns, grenades first) and sometimes drops its loot out of a guilty conscience; tamed with a dead mouse or an egg, then
// obeys pet commands and fetches; adults breed, kits grow up in 20 minutes.
// Changes against tg:
// - tg's behaviour tree (stoat.bt.json, not in the repository) is rewritten on our planning subtrees; the theft is a small
//   subtree here: now and then pick a loose item in view (weighted as tg's BB_STEAL_TARGET_PRIORITIES), run to it and
//   carry it off; tg's chances per tree tick are per-second chances here (2.5%, kit 0.2%; dropping it 0.5%);
// - not holdable (tg has no held sprites for it), no cytology swab.

#define LOD_BB_STEAL_CHANCE "BB_lod_steal_chance"
#define LOD_BB_GUILTY_CONSCIOUS_CHANCE "BB_lod_guilty_conscious_chance"
#define LOD_BB_STEAL_TARGET "BB_lod_steal_target"
#define LOD_BB_STEAL_PRIORITIES "BB_lod_steal_priorities"

/mob/living/basic/stoat
	name = "gronostaj"
	desc = "Urodzony tępiciel szkodników... najlepszy przyjaciel woźnego."
	icon = 'aquila/icons/planets/fauna/lod/stoat.dmi'
	icon_state = "stoat"
	icon_living = "stoat"
	icon_dead = "stoat_dead"
	butcher_results = list(/obj/item/food/meat/slab = 1)
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_SMALL
	pass_flags = PASSTABLE | PASSMOB
	density = FALSE
	ventcrawler = VENTCRAWLER_ALWAYS
	maxHealth = 40
	health = 40
	melee_damage = 7
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	response_help_continuous = "głaszcze"
	speak_emote = list("ćwierka")
	speed = 0
	faction = list("neutral")
	weather_immunities = list("snow")
	minimum_survivable_temperature = 180
	gold_core_spawnable = FRIENDLY_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/stoat
	/// Can this one breed
	var/can_breed = TRUE
	/// Pet commands after taming
	var/static/list/pet_commands = list(
		/datum/pet_command/idle,
		/datum/pet_command/move,
		/datum/pet_command/free,
		/datum/pet_command/attack,
		/datum/pet_command/follow,
		/datum/pet_command/fetch,
	)

/mob/living/basic/stoat/Initialize(mapload)
	. = ..()
	gender = pick(MALE, FEMALE)
	AddElement(/datum/element/tiny_mob_hunter)
	AddElement(/datum/element/ai_retaliate)
	// ai_held_item comes with the fetch command of obeys_commands
	var/static/list/eatable_food = list(/obj/item/food/deadmouse, /obj/item/food/egg)
	AddComponent(/datum/component/tameable, food_types = eatable_food, tame_chance = 70, bonus_tame_chance = 0)
	AddElement(/datum/element/wears_collar)
	AddComponent(/datum/component/obeys_commands, pet_commands)
	if(can_breed)
		AddComponent(\
			/datum/component/breed,\
			can_breed_with = typecacheof(list(/mob/living/basic/stoat)),\
			baby_paths = list(/mob/living/basic/stoat/kit = 100),\
		)

/mob/living/basic/stoat/kit
	name = "młody gronostaj"
	real_name = "gronostaj"
	desc = "Drapieżnik szczytowy, tyle że w kształcie przyjaciela, i to malutkiego..."
	icon_state = "kit_stoat"
	icon_living = "kit_stoat"
	icon_dead = "kit_stoat_dead"
	pass_flags = PASSMOB
	ai_controller = /datum/ai_controller/basic_controller/stoat/kit
	can_breed = FALSE

/mob/living/basic/stoat/kit/Initialize(mapload)
	. = ..()
	AddComponent(\
		/datum/component/growth_and_differentiation,\
		growth_time = 20 MINUTES,\
		growth_path = /mob/living/basic/stoat,\
		growth_probability = 100,\
		lower_growth_value = 0.5,\
		upper_growth_value = 1,\
		signals_to_kill_on = list(COMSIG_MOB_CLIENT_LOGIN),\
	)

/datum/ai_controller/basic_controller/stoat
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic/of_size/smaller,
		BB_PET_TARGETING_STRATEGY = /datum/targeting_strategy/basic/not_friends,
		BB_ALWAYS_IGNORE_FACTION = TRUE,
		LOD_BB_GUILTY_CONSCIOUS_CHANCE = 5,
		LOD_BB_STEAL_CHANCE = 25,
		LOD_BB_STEAL_PRIORITIES = list(
			/obj/item/disk/nuclear = 70,
			/obj/item/card/id = 50,
			/obj/item/gun = 30,
			/obj/item/grenade = 30,
		),
		BB_BABIES_PARTNER_TYPES = list(/mob/living/basic/stoat),
		BB_BABIES_CHILD_TYPES = list(/mob/living/basic/stoat/kit),
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/pet_planning,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/lod_steal_item,
		/datum/ai_planning_subtree/make_babies,
		/datum/ai_planning_subtree/random_speech/stoat,
	)

/datum/ai_controller/basic_controller/stoat/kit
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic/of_size/smaller,
		BB_PET_TARGETING_STRATEGY = /datum/targeting_strategy/basic/not_friends,
		BB_ALWAYS_IGNORE_FACTION = TRUE,
		LOD_BB_GUILTY_CONSCIOUS_CHANCE = 5,
		LOD_BB_STEAL_CHANCE = 2,
		LOD_BB_STEAL_PRIORITIES = list(
			/obj/item/disk/nuclear = 500,
			/obj/item/card/id = 50,
			/obj/item/gun = 30,
			/obj/item/grenade = 30,
		),
	)

/datum/ai_planning_subtree/random_speech/stoat
	speech_chance = 2
	speak = list("Ćwir ćwir ćwir!")
	emote_see = list("macha ogonem!", "skacze dookoła!", "liże futerko!")
	sound = list('aquila/sound/planets/fauna/lod/stoat_sounds.ogg')

/**
 * Theft: now and then pick a loose item in view, run to it and carry it off; drop the loot now and then out of a guilty
 * conscience. The weights favour the items of BB_STEAL_PRIORITIES, anything else small enough weighs 5.
 */
/datum/ai_planning_subtree/lod_steal_item
	/// Weight of any item not on the priority list
	var/fallback_priority = 5
	/// How far we look for loot
	var/search_range = 5

/datum/ai_planning_subtree/lod_steal_item/SelectBehaviors(datum/ai_controller/controller, delta_time)
	var/mob/living/pawn = controller.pawn
	var/obj/item/carried = controller.blackboard[BB_SIMPLE_CARRY_ITEM]
	if(!QDELETED(carried) && carried.loc == pawn)
		if(DT_PROB(controller.blackboard[LOD_BB_GUILTY_CONSCIOUS_CHANCE] / 10, delta_time))
			controller.clear_blackboard_key(BB_SIMPLE_CARRY_ITEM)
			pawn.visible_message(span_notice("[pawn] z poczuciem winy porzuca [carried]."))
			carried.forceMove(get_turf(pawn))
		return
	var/obj/item/loot = controller.blackboard[LOD_BB_STEAL_TARGET]
	if(!QDELETED(loot))
		if(!isturf(loot.loc) || loot.anchored || get_dist(pawn, loot) > search_range + 2)
			controller.clear_blackboard_key(LOD_BB_STEAL_TARGET)
			return
		if(pawn.Adjacent(loot))
			controller.queue_behavior(/datum/ai_behavior/pick_up_item, LOD_BB_STEAL_TARGET, BB_SIMPLE_CARRY_ITEM)
		else
			controller.queue_behavior(/datum/ai_behavior/travel_towards/adjacent, LOD_BB_STEAL_TARGET)
		return SUBTREE_RETURN_FINISH_PLANNING
	if(!DT_PROB(controller.blackboard[LOD_BB_STEAL_CHANCE] / 10, delta_time))
		return
	loot = pick_loot(controller)
	if(loot)
		controller.set_blackboard_key(LOD_BB_STEAL_TARGET, loot)

/// A loose item in view, weighted by the priority list
/datum/ai_planning_subtree/lod_steal_item/proc/pick_loot(datum/ai_controller/controller)
	var/list/priorities = controller.blackboard[LOD_BB_STEAL_PRIORITIES]
	var/list/weighted = list()
	for(var/obj/item/candidate in oview(search_range, controller.pawn))
		if(candidate.anchored || !isturf(candidate.loc) || candidate.w_class > WEIGHT_CLASS_NORMAL)
			continue
		var/weight = fallback_priority
		for(var/priority_type in priorities)
			if(istype(candidate, priority_type))
				weight = priorities[priority_type]
				break
		weighted[candidate] = weight
	if(!length(weighted))
		return null
	return pick_weight(weighted)

#undef LOD_BB_STEAL_CHANCE
#undef LOD_BB_GUILTY_CONSCIOUS_CHANCE
#undef LOD_BB_STEAL_TARGET
#undef LOD_BB_STEAL_PRIORITIES

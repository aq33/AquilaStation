// AQUILA: młode arktyczne homarzysko (juvenile arctic lobstrosity) - port of tgstation
// code/modules/mob/living/basic/lavaland/lobstrosity/lobstrosity.dm (/lobstrosity/juvenile, AGPLv3) and lobstrosity_ai.dm as
// a subtype of our lobstrosity (shiptest_fauna/lobstrosity.dm). Sprites: tgstation icons/mob/simple/icemoon/
// icemoon_monsters.dmi (arctic_juveline_lobstrosity(_dead), "juveline" is tg's spelling; CC BY-SA 3.0), copied to
// aquila/icons/planets/fauna/lod/lobstrosity.dmi. The chasm one (/juvenile/lava) is in fauna/wulkan/wulkan_lobstrosity.dm.
// Changes against tg:
// - it grows up after 10 minutes on a timer (tg: 7-12 minutes scaled by the happiness component, which we do not have);
//   the grown lobstrosity keeps its friends, name and damage as in tg;
// - its charge is a shorter, weaker version of our planet_charge (tg: Shrimp Rush, 4 tiles, 1.8 s knockdown, 13 damage);
// - taming by feeding it arms or fish (tg: arms and lavaloop fish), then the basic pet commands; no fishing, no rush gland
//   (we have neither), no limb snipping and no crab speech (none on our adult either), no emissive overlay;
// - the weaker ranged armour of tg's juvenile is our mining mobs' one (shots under 30 damage do a third of it).

/mob/living/basic/mining/lobstrosity/juvenile
	name = "młode arktyczne homarzysko"
	desc = "Młode olbrzymiego arktycznego homarzyska. Zwykle nie opuszcza podziemnych jezior, w których żyje, póki nie dorośnie."
	icon = 'aquila/icons/planets/fauna/lod/lobstrosity.dmi'
	icon_state = "arctic_juveline_lobstrosity"
	icon_living = "arctic_juveline_lobstrosity"
	icon_dead = "arctic_juveline_lobstrosity_dead"
	status_flags = CANPUSH
	maxHealth = 65
	health = 65
	obj_damage = 6
	melee_damage = 8
	melee_attack_cooldown = 0.9 SECONDS
	speed = 2
	mob_size = MOB_SIZE_HUMAN
	butcher_results = list(/obj/item/food/meat/rawcrab = 1, /obj/item/stack/sheet/bone = 1)
	ai_controller = /datum/ai_controller/basic_controller/lobstrosity/juvenile
	/// What do we become when we grow up?
	var/grow_type = /mob/living/basic/mining/lobstrosity
	/// Pet commands after taming
	var/static/list/pet_commands = list(
		/datum/pet_command/idle,
		/datum/pet_command/free,
		/datum/pet_command/move,
		/datum/pet_command/attack,
		/datum/pet_command/follow,
	)

/mob/living/basic/mining/lobstrosity/juvenile/Initialize(mapload)
	. = ..()
	QDEL_NULL(charge)
	charge = new /datum/action/cooldown/mob_cooldown/planet_charge/lobster/shrimp(src)
	charge.Grant(src)
	ai_controller.set_blackboard_key(BB_TARGETED_ACTION, charge)
	AddComponent(\
		/datum/component/growth_and_differentiation,\
		growth_time = 10 MINUTES,\
		growth_path = grow_type,\
		optional_checks = CALLBACK(src, PROC_REF(ready_to_grow)),\
		optional_grow_behavior = CALLBACK(src, PROC_REF(grow_up)),\
	)
	var/static/list/food_types = list(/obj/item/bodypart/l_arm, /obj/item/bodypart/r_arm, /obj/item/food/fishmeat)
	AddComponent(/datum/component/tameable, food_types = food_types, tame_chance = 35, bonus_tame_chance = 20)
	AddComponent(/datum/component/obeys_commands, pet_commands)
	AddComponent(/datum/component/swarming, 16, 11)

#define MAX_JUVENILES_ALLOWED_ON_TURF 3

/// Juvenile lobstrosities can swarm and pass through each other, but at most 3 stand on the same tile
/mob/living/basic/mining/lobstrosity/juvenile/CanAllowThrough(atom/movable/mover, turf/target)
	if(!istype(mover, /mob/living/basic/mining/lobstrosity/juvenile))
		return ..()
	var/juveniles_count = 0
	for(var/mob/living/basic/mining/lobstrosity/juvenile/lob in loc)
		juveniles_count++
		if(juveniles_count > MAX_JUVENILES_ALLOWED_ON_TURF)
			return ..()
	return TRUE

#undef MAX_JUVENILES_ALLOWED_ON_TURF

/mob/living/basic/mining/lobstrosity/juvenile/tamed(mob/living/tamer, obj/item/food)
	. = ..()
	AddElement(/datum/element/pet_bonus, "radośnie terkocze!")

/mob/living/basic/mining/lobstrosity/juvenile/proc/ready_to_grow()
	return stat == CONSCIOUS && isturf(loc)

/// Grow into the adult, which keeps our friends, name and wounds
/mob/living/basic/mining/lobstrosity/juvenile/proc/grow_up()
	var/mob/living/basic/mining/lobstrosity/grown_type = grow_type
	var/name_to_use = name == initial(name) ? initial(grown_type.name) : name
	visible_message(span_warning("[src] dorasta!"))
	var/mob/living/basic/mining/lobstrosity/grown = change_mob_type(grow_type, get_turf(src), name_to_use)
	if(!istype(grown))
		return
	for(var/mob/living/friend in ai_controller?.blackboard[BB_FRIENDS_LIST])
		grown.befriend(friend)
	grown.adjustBruteLoss(getBruteLoss())
	grown.adjustFireLoss(getFireLoss())
	qdel(src) // change_mob_type() without delete_old_mob, so the friends and the damage could be passed on

/// Shorter, weaker version of the lobstrosity's charge (tg Shrimp Rush)
/datum/action/cooldown/mob_cooldown/planet_charge/lobster/shrimp
	name = "Szarża krewetki"
	charge_distance = 4
	charge_delay = 0.2 SECONDS
	knockdown_duration = 1.8 SECONDS
	wall_stun_duration = 1 SECONDS
	/// Damage of the hit instead of a bite
	var/charge_damage = 13

/datum/action/cooldown/mob_cooldown/planet_charge/lobster/shrimp/hit_target(mob/living/victim)
	var/mob/living/living_owner = owner
	living_owner.visible_message(span_danger("[living_owner] rzuca się na [victim]!"), span_danger("Rzucasz się na [victim]!"))
	playsound(get_turf(victim), 'sound/weapons/bite.ogg', 60, TRUE)
	victim.Knockdown(knockdown_duration)
	victim.apply_damage(charge_damage, BRUTE)

/// Charges only from 2-4 tiles, so the short rush reaches
/datum/ai_planning_subtree/targeted_mob_ability/planet_charge/shrimp
	min_range = 2
	max_range = 4

/datum/ai_controller/basic_controller/lobstrosity/juvenile
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/pet_planning,
		/datum/ai_planning_subtree/target_retaliate/check_faction,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/targeted_mob_ability/planet_charge/shrimp,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/lobstrosity,
	)

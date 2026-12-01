// AQUILA: kosmiczny yeti (space yeti) - port of Goonstation code/obj/critter/big_animals.dm (/obj/critter/yeti and /super;
// CC BY-NC-SA 3.0) on our basic mobs. Sprites: Goonstation icons/misc/critter.dmi (yeti, yeti-dead; CC BY-NC-SA 3.0),
// copied to aquila/icons/planets/fauna/lod/yeti.dmi. Sound: Goonstation sound/voice/animal/YetiGrowl.ogg
// (CC BY-NC-SA 3.0), copied to aquila/sound/planets/fauna/lod/.
// As in Goon: an aggressive wanderer that chases any living thing, growls when it spots it, knocks a new target out with the
// first punch, then bites off limbs and devours what is left; fire hurts it three times as much.
// Softened (decision D7 of moby_03_plan_portu):
// - the first punch stuns for 2 s (Goon: 10 s stun and 10 s knockdown);
// - a bite takes off a limb only one time in five (Goon: every bite), and the limb falls off (Goon: gone);
// - the yeti devours only someone lying helpless next to it, through our devour component: the body is kept inside and
//   falls out when the yeti dies (Goon: deleted outright);
// - it attacks every 2 s (Goon: every AI tick).
// The super yeti has 225 health and pries doors open, as Goon's opens all doors.

/mob/living/basic/yeti
	name = "kosmiczny yeti"
	desc = "Znany jako najagresywniejsza, najgroźniejsza i najbardziej wygłodniała istota we wszechświecie."
	icon = 'aquila/icons/planets/fauna/lod/yeti.dmi'
	icon_state = "yeti"
	icon_living = "yeti"
	icon_dead = "yeti-dead"
	faction = list("yeti")
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	maxHealth = 75
	health = 75
	damage_coeff = list(BRUTE = 1, BURN = 3, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	speed = 2
	melee_damage = 15
	melee_attack_cooldown = 2 SECONDS
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	combat_mode = TRUE
	mob_size = MOB_SIZE_LARGE
	butcher_results = list(/obj/item/food/meat/slab = 3, /obj/item/organ/brain = 1, /obj/item/stack/sheet/animalhide/generic = 2)
	speak_emote = list("ryczy")
	weather_immunities = list("snow")
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	unsuitable_cold_damage = 0
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/yeti
	/// Who we already punched out (the next hits on them are bites)
	var/datum/weakref/punched_target
	/// Chance that a bite takes a limb off
	var/limb_bite_chance = 20
	/// No growling more often than this
	COOLDOWN_DECLARE(growl_cooldown)

/mob/living/basic/yeti/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	AddComponent(/datum/component/devour, 4 SECONDS, 3)
	RegisterSignal(src, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, PROC_REF(pre_attack))
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(post_attack))
	RegisterSignal(src, COMSIG_AI_BLACKBOARD_KEY_SET(BB_BASIC_MOB_CURRENT_TARGET), PROC_REF(on_new_target))

/// Growl at whatever we start chasing
/mob/living/basic/yeti/proc/on_new_target(datum/source)
	SIGNAL_HANDLER
	var/mob/living/target = ai_controller?.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(target) || stat != CONSCIOUS || !COOLDOWN_FINISHED(src, growl_cooldown))
		return
	COOLDOWN_START(src, growl_cooldown, 10 SECONDS)
	visible_message(span_danger("[src] zaczyna gonić [target]!"))
	playsound(src, 'aquila/sound/planets/fauna/lod/yeti_growl.ogg', 75, TRUE)

/// First contact with a new target: a knockout punch instead of a bite
/mob/living/basic/yeti/proc/pre_attack(datum/source, atom/target)
	SIGNAL_HANDLER
	if(!isliving(target) || stat != CONSCIOUS)
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD || faction_check_mob(victim) || punched_target?.resolve() == victim)
		return
	punched_target = WEAKREF(victim)
	visible_message(span_danger("[src] nokautuje [victim] jednym ciosem!"))
	playsound(victim, 'sound/effects/meteorimpact.ogg', 60, TRUE)
	victim.Paralyze(2 SECONDS)
	victim.apply_damage(melee_damage, BRUTE)
	log_combat(src, victim, "punched out")
	return COMPONENT_HOSTILE_NO_ATTACK

/// Every bite may take a limb with it
/mob/living/basic/yeti/proc/post_attack(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !ishuman(target) || !prob(limb_bite_chance))
		return
	// Odcięcie kończyny może spać (emote, palenie części), a handler sygnału nie może
	INVOKE_ASYNC(src, PROC_REF(bite_off_limb), target)

/// Bite off a random organic arm or leg; it falls to the ground
/mob/living/basic/yeti/proc/bite_off_limb(mob/living/carbon/human/victim)
	var/list/limbs = list()
	for(var/zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		var/obj/item/bodypart/limb = victim.get_bodypart(zone)
		if(limb && IS_ORGANIC_LIMB(limb) && limb.dismemberable)
			limbs += limb
	if(!length(limbs))
		return FALSE
	var/obj/item/bodypart/bitten = pick(limbs)
	visible_message(span_danger("[src] odgryza [victim] kończynę ([bitten.name])!"))
	if(!bitten.dismember())
		return FALSE
	playsound(src, 'sound/items/eatfood.ogg', 50, TRUE)
	log_combat(src, victim, "bit off a limb of")
	return TRUE

/mob/living/basic/yeti/death(gibbed)
	punched_target = null
	return ..()

/// Super space yeti: tougher, and no door stops it
/mob/living/basic/yeti/super
	name = "superkosmiczny yeti"
	desc = "Znany jako najagresywniejsza, najgroźniejsza, najinteligentniejsza, najwytrzymalsza i najbardziej wygłodniała istota we wszechświecie."
	maxHealth = 225
	health = 225

/mob/living/basic/yeti/super/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/door_pryer)

/datum/ai_controller/basic_controller/yeti
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_TARGET_MINIMUM_STAT = UNCONSCIOUS,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate/check_faction,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

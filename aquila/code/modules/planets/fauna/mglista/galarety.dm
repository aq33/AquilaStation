// AQUILA: oozes of the shrouded planets (moby_03_plan_portu), wild basic mobs without tg cytology (decision D6).
// - szlam: Space Station 14 Resources/Prototypes/Entities/Mobs/NPCs/elemental.yml ReagentSlime (code MIT): a glowing slime made of
//   a liquid that injects 5 units of it with every bite and slows down once hurt; one random liquid of SS14's kinds a slime
//   (water, beer, pax, chloral hydrate for nocturine, space drugs for THC, bicaridine, toxin, omnizine, mute toxin, ephedrine).
//   It also has the base traits of tg's /simple_animal/hostile/ooze (slime faction, eats meat and plants to heal);
// - kostka galaretowata: tgstation code/modules/mob/living/simple_animal/hostile/ooze.dm /ooze/gelatinous (AGPLv3): tough,
//   armour piercing, swallows a helpless victim and digests it while healing (tg "consume", here the devour component of the fauna
//   framework, so the body falls out when the cube dies), "metabolic boost" sprints it at its prey;
// - kiście sholeańskie: tg /ooze/grapes: calm, only hits back, shoots mending globules at hurt members of its faction.
// Sprites: tg icons/mob/vatgrowing.dmi "gelatinous", "grapes" (+ dead, CC BY-SA 3.0) and SS14 Resources/Textures/Mobs/Aliens/
// elemental.rsi "alive", "dead" (TheShuEd, CC0 1.0), copied to aquila/icons/planets/fauna/mglista/mglista_fauna.dmi.
// Changes against tg: no nutrition (HUD, starving, metabolising reagents from a 300 unit tank: the boost has only its cooldown),
// no slime language, no gel cocoon of the grapes; the globule heals 10 brute and 10 burn on hit instead of embedding into a limb
// and healing 0.5 a second; the cube heals 6 health a second while digesting (tg: 3% a tick).

/// Living liquid that dissolves whoever it bites in itself
/mob/living/basic/ooze
	name = "szlam"
	desc = "Składa się z cieczy i chce cię w sobie rozpuścić."
	icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	icon_state = "ooze"
	icon_living = "ooze"
	icon_dead = "ooze_dead"
	mob_biotypes = list(MOB_ORGANIC)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 150
	health = 150
	speed = 1
	melee_damage = 8
	attack_verb_continuous = "chlusta na"
	attack_sound = 'sound/effects/splat.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("bulgocze")
	response_help_continuous = "dotyka"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	faction = list("slime")
	combat_mode = TRUE
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	ai_controller = /datum/ai_controller/basic_controller/ooze
	/// Liquids it can be made of (SS14 ReagentSlime kinds) with their colours; null = it injects nothing
	var/list/possible_reagents = list(
		/datum/reagent/water = "#75b1f0",
		/datum/reagent/consumable/ethanol/beer = "#cfa85f",
		/datum/reagent/pax = "#aaaaaa",
		/datum/reagent/toxin/chloralhydrate = "#128e80",
		/datum/reagent/drug/space_drugs = "#808080",
		/datum/reagent/medicine/bicaridine = "#ffaa00",
		/datum/reagent/toxin = "#cf3600",
		/datum/reagent/medicine/omnizine = "#fcf7f9",
		/datum/reagent/toxin/mutetoxin = "#0f0f0f",
		/datum/reagent/medicine/ephedrine = "#d2fffa",
	)
	/// What it is made of
	var/datum/reagent/body_reagent
	/// Damage taken before it slows down (SS14 SlowOnDamage 50), 0 for never
	var/slow_after_damage = 50
	/// Is it slowed down by its wounds
	var/slowed = FALSE

/mob/living/basic/ooze/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	var/static/list/food_types = list(/obj/item/food/meat, /obj/item/food/grown)
	AddElement(/datum/element/basic_eating, 10, 0, null, FALSE, FALSE, food_types)
	ai_controller.set_blackboard_key(BB_BASIC_FOODS, typecacheof(food_types))
	if(length(possible_reagents))
		body_reagent = pick(possible_reagents)
		var/body_color = possible_reagents[body_reagent]
		add_atom_colour(body_color, FIXED_COLOUR_PRIORITY)
		set_light(2, 1, body_color)
		AddElement(/datum/element/venomous, body_reagent, 5)
	if(slow_after_damage)
		RegisterSignal(src, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_health_changed))

/mob/living/basic/ooze/examine(mob/user)
	. = ..()
	if(body_reagent)
		. += span_notice("W środku przelewa się [initial(body_reagent.name)].")

/// SS14 SlowOnDamage: badly hurt it drags itself along
/mob/living/basic/ooze/proc/on_health_changed(datum/source)
	SIGNAL_HANDLER
	var/should_slow = stat != DEAD && (maxHealth - health) >= slow_after_damage
	if(should_slow == slowed)
		return
	slowed = should_slow
	if(slowed)
		add_movespeed_modifier("mglista_ooze_wounded", TRUE, 100, multiplicative_slowdown = 2, override = TRUE)
	else
		remove_movespeed_modifier("mglista_ooze_wounded", TRUE)

/datum/ai_controller/basic_controller/ooze
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/find_food,
	)

/// Aggressive predatory cube that swallows its prey
/mob/living/basic/ooze/gelatinous
	name = "kostka galaretowata"
	desc = "Sześcienny szlam z Sholusa VII. Trzeci najsłynniejszy gatunek inwazyjny, znany z wyjątkowo agresywnej, drapieżnej natury."
	icon_state = "gelatinous"
	icon_living = "gelatinous"
	icon_dead = "gelatinous_dead"
	mob_size = MOB_SIZE_LARGE
	maxHealth = 200
	health = 200
	melee_damage = 20
	armour_penetration = 15
	obj_damage = 20
	environment_smash = ENVIRONMENT_SMASH_STRUCTURES
	damage_coeff = list(BRUTE = 1, BURN = 0.6, TOX = 0.5, CLONE = 1, STAMINA = 0, OXY = 1)
	attack_verb_continuous = "uderza"
	attack_sound = 'sound/effects/blobattack.ogg'
	attack_vis_effect = ATTACK_EFFECT_SMASH
	possible_reagents = null
	slow_after_damage = 0
	ai_controller = /datum/ai_controller/basic_controller/ooze/gelatinous
	/// Metabolic boost
	var/datum/action/cooldown/mob_cooldown/ooze_metabolic_boost/boost
	/// Health regained a second while it digests someone
	var/digest_heal = 6

/mob/living/basic/ooze/gelatinous/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/devour, 1.5 SECONDS, 3)
	boost = new(src)
	boost.Grant(src)
	ai_controller.set_blackboard_key(BB_TARGETED_ACTION, boost)
	RegisterSignal(src, COMSIG_LIVING_LIFE, PROC_REF(digest_heal))

/mob/living/basic/ooze/gelatinous/Destroy()
	QDEL_NULL(boost)
	return ..()

/// tg consume: the cube feeds on whoever it holds inside
/mob/living/basic/ooze/gelatinous/proc/digest_heal(datum/source, delta_time, times_fired)
	SIGNAL_HANDLER
	if(stat == DEAD)
		return
	for(var/mob/living/victim in src)
		if(victim.stat != DEAD)
			heal_overall_damage(digest_heal * delta_time, digest_heal * delta_time)
			return

/datum/ai_controller/basic_controller/ooze/gelatinous
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/targeted_mob_ability/ooze_boost,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/find_food,
	)

/// Sprint only at prey that is a few tiles away
/datum/ai_planning_subtree/targeted_mob_ability/ooze_boost
	finish_planning = FALSE

/datum/ai_planning_subtree/targeted_mob_ability/ooze_boost/additional_ability_checks(datum/ai_controller/controller, datum/action/cooldown/using_action)
	var/atom/target = controller.blackboard[target_key]
	return isliving(target) && get_dist(controller.pawn, target) > 2

/// tg metabolic boost: a few seconds of a much faster ooze
/datum/action/cooldown/mob_cooldown/ooze_metabolic_boost
	name = "Przyspieszenie metabolizmu"
	desc = "Na kilka sekund znacznie przyspiesza ruchy."
	icon_icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	button_icon_state = "gelatinous"
	cooldown_time = 24 SECONDS
	shared_cooldown = NONE
	click_to_activate = FALSE
	/// How long the boost lasts
	var/boost_duration = 6 SECONDS
	/// Timer that ends the boost
	var/boost_timer

/datum/action/cooldown/mob_cooldown/ooze_metabolic_boost/Destroy()
	if(boost_timer)
		deltimer(boost_timer)
	if(owner)
		end_boost()
	return ..()

/datum/action/cooldown/mob_cooldown/ooze_metabolic_boost/Activate(atom/target)
	var/mob/living/living_owner = owner
	if(!istype(living_owner) || living_owner.stat != CONSCIOUS)
		return FALSE
	living_owner.add_movespeed_modifier("mglista_metabolic_boost", TRUE, 100, multiplicative_slowdown = -1.5, override = TRUE)
	living_owner.visible_message(span_warning("[living_owner] zaczyna drgać i pulsować coraz szybciej!"))
	boost_timer = addtimer(CALLBACK(src, PROC_REF(end_boost)), boost_duration, TIMER_STOPPABLE)
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/ooze_metabolic_boost/proc/end_boost()
	boost_timer = null
	var/mob/living/living_owner = owner
	if(QDELETED(living_owner))
		return
	living_owner.remove_movespeed_modifier("mglista_metabolic_boost", TRUE)

/// Calm botryoidal ooze that mends its friends
/mob/living/basic/ooze/grapes
	name = "kiście sholeańskie"
	desc = "Groniasty szlam z Sholusa VII. Jeden ze spokojniejszych i bardziej ugodowych gatunków tej planety."
	icon_state = "grapes"
	icon_living = "grapes"
	icon_dead = "grapes_dead"
	gender = PLURAL
	mob_size = MOB_SIZE_LARGE
	maxHealth = 200
	health = 200
	melee_damage = 12
	obj_damage = 15
	damage_coeff = list(BRUTE = 1, BURN = 0.8, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	attack_verb_continuous = "uderza"
	attack_sound = 'sound/effects/blobattack.ogg'
	attack_vis_effect = ATTACK_EFFECT_SMASH
	possible_reagents = null
	slow_after_damage = 0
	ai_controller = /datum/ai_controller/basic_controller/ooze/grapes
	/// Mending globules
	var/datum/action/cooldown/mob_cooldown/projectile_attack/mending_globule/globules

/mob/living/basic/ooze/grapes/Initialize(mapload)
	. = ..()
	gender = PLURAL
	globules = new(src)
	globules.Grant(src)
	ai_controller.set_blackboard_key(BB_TARGETED_ACTION, globules)

/mob/living/basic/ooze/grapes/Destroy()
	QDEL_NULL(globules)
	return ..()

/datum/ai_controller/basic_controller/ooze/grapes
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/ooze_mend_friends,
		/datum/ai_planning_subtree/find_food,
	)

/// Key of the hurt friend the grapes mend
#define BB_OOZE_MEND_TARGET "BB_ooze_mend_target"

/// Shoots a mending globule at the most hurt member of its faction in sight
/datum/ai_planning_subtree/ooze_mend_friends

/datum/ai_planning_subtree/ooze_mend_friends/SelectBehaviors(datum/ai_controller/controller, delta_time)
	if(controller.blackboard_key_exists(BB_BASIC_MOB_CURRENT_TARGET))
		return
	var/datum/action/cooldown/using_action = controller.blackboard[BB_TARGETED_ACTION]
	if(!using_action?.IsAvailable())
		return
	var/mob/living/basic/pawn = controller.pawn
	var/mob/living/worst
	for(var/mob/living/friend in oview(7, pawn))
		if(friend.stat == DEAD || friend.health >= friend.maxHealth - 10 || !pawn.faction_check_mob(friend))
			continue
		if(!worst || friend.health / friend.maxHealth < worst.health / worst.maxHealth)
			worst = friend
	if(!worst)
		return
	controller.set_blackboard_key(BB_OOZE_MEND_TARGET, worst)
	controller.queue_behavior(/datum/ai_behavior/targeted_mob_ability, BB_TARGETED_ACTION, BB_OOZE_MEND_TARGET)
	return SUBTREE_RETURN_FINISH_PLANNING

#undef BB_OOZE_MEND_TARGET

/// tg globules: a mending globule shot at a hurt creature
/datum/action/cooldown/mob_cooldown/projectile_attack/mending_globule
	name = "Lecznicza kuleczka"
	desc = "Wystrzeliwuje kuleczkę galarety, która leczy trafione stworzenie."
	icon_icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	button_icon_state = "grapes"
	cooldown_time = 5 SECONDS
	shared_cooldown = NONE
	projectile_type = /obj/item/projectile/mending_globule
	projectile_sound = 'sound/effects/attackblob.ogg'

/datum/action/cooldown/mob_cooldown/projectile_attack/mending_globule/attack_sequence(mob/living/firer, atom/target)
	playsound(firer, projectile_sound, 50, TRUE)
	return ..()

/// Heals whoever it hits instead of hurting them
/obj/item/projectile/mending_globule
	name = "lecznicza kuleczka"
	icon_state = "neurotoxin"
	damage = 0
	damage_type = BRUTE
	nodamage = TRUE
	color = "#a050d0"
	/// Brute and burn healed on hit
	var/heal_amount = 10

/obj/item/projectile/mending_globule/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	if(!isliving(target))
		return
	var/mob/living/patient = target
	if(patient.stat == DEAD)
		return
	patient.heal_overall_damage(heal_amount, heal_amount)
	new /obj/effect/temp_visual/heal(get_turf(patient), "#a050d0")
	to_chat(patient, span_notice("Kuleczka galarety wsiąka w ciebie i koi rany."))

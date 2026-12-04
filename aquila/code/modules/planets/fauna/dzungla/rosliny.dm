// AQUILA: carnivorous plants of the jungle planets (moby_03_plan_portu).
// - roślina ludożerna: Goonstation code/mob/living/critter/maneater.dm, critter/ai/maneater.dm, datums/abilities/critter/
//   maneater_devour.dm and the maneater mouth limb (datums/limb.dm) (CC BY-NC-SA 3.0, non-commercial project). A rooted plant: its
//   vines yank prey to its maw, the bite knocks the prey out, and a helpless victim is swallowed whole (the devour component of the
//   fauna framework: the body falls out when the plant dies, decision D7). Meat makes it grow (Goon: +3-4 endurance a slab).
//   Unlike our venus human trap (tg, moves, leashes prey with vines, heals on hits) it never moves and it eats its victims.
// - zmutowany od zarodników: Skyrat modular_skyrat/modules/mapping/code/mobs/grabbagmob.dm /simple_animal/hostile/plantmutant
//   (AGPLv3), a plain hostile mob of the plant and kudzu factions.
// Sprites: Goon icons/misc/critter.dmi "maneater" (CC BY-NC-SA 3.0) and Skyrat modular_skyrat/master_files/icons/mob/newmobs.dmi
// "plantmonster" (CC BY-SA 3.0), copied to aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi. Sounds: Goon
// sound/voice/maneatersnarl.ogg and sound/voice/burp_alien.ogg (CC BY-NC-SA 3.0) in aquila/sound/planets/fauna/dzungla/.
// Changes against Goon:
// - D7: the bite knocks out for 2 s (Goon: 5 s of unconsciousness), the swallowed body drops out when the plant dies;
// - swallowing a victim adds 30 health (Goon: +30-40 endurance), a slab of meat 10;
// - Goon's plant crawls very slowly (additive slowdown 5); here it is rooted for good (the port plan: an immobile plant) and its
//   grapple is a vine yank from up to four tiles (Goon: vine grab of an adjacent victim before Devour);
// - devour takes 8 s like Goon but goes through the framework component (any helpless mob up to human size, not only humans);
// - no growing from botany trays (no plant genes, chem injection or favourite seasoning), no talking to its gardener: the same
//   hungry lines at random; meat heals and adds 10 health up to 300 (Goon: 3 health a point of endurance, up to 2000);
// - no seeing through kudzu and no human preference of the Goon targeting.

/// Rooted carnivorous plant
/mob/living/basic/maneater
	name = "roślina ludożerna"
	desc = "Wygląda na głodną..."
	icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	icon_state = "maneater"
	icon_living = "maneater"
	icon_dead = "maneater_dead"
	mob_biotypes = list(MOB_ORGANIC)
	mob_size = MOB_SIZE_LARGE
	maxHealth = 120
	health = 120
	melee_damage = 10
	melee_attack_cooldown = 1.5 SECONDS
	damage_coeff = list(BRUTE = 1, BURN = 1.25, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("syczy")
	response_help_continuous = "dotyka"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	faction = list(FACTION_HOSTILE, "vines", "plants")
	combat_mode = TRUE
	move_resist = MOVE_FORCE_OVERPOWERING
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	butcher_results = list(/obj/item/food/meat/slab/synthmeat = 3)
	ai_controller = /datum/ai_controller/basic_controller/maneater
	/// Vine yank
	var/datum/action/cooldown/mob_cooldown/maneater_vines/vines
	/// When each victim can be knocked out again (Goon: 6 s per victim)
	var/list/knockout_cooldowns
	/// Health a slab of meat adds
	var/growth_per_meal = 10
	/// Health it can grow up to
	var/max_growth_health = 300
	/// Kiedy może znowu zawarczeć
	var/next_snarl = 0

/mob/living/basic/maneater/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_IMMOBILIZED, INNATE_TRAIT)
	AddComponent(/datum/component/devour, 8 SECONDS, 3)
	// Rooted, so it only eats meat put in its maw (fed by hand or swallowed whole by the devour component)
	var/static/list/food_types = list(/obj/item/food/meat/slab)
	AddElement(/datum/element/basic_eating, 10, 0, null, FALSE, FALSE, food_types)
	vines = new(src)
	vines.Grant(src)
	ai_controller.set_blackboard_key(BB_TARGETED_ACTION, vines)
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(on_bite))
	RegisterSignal(src, COMSIG_MOB_ATE, PROC_REF(on_ate))
	RegisterSignal(src, COMSIG_ATOM_ENTERED, PROC_REF(on_swallowed))

/mob/living/basic/maneater/Destroy()
	QDEL_NULL(vines)
	knockout_cooldowns = null
	return ..()

/// Goon maneater mouth: a bite on a living creature drains its stamina and knocks it out for a moment
/mob/living/basic/maneater/proc/on_bite(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !isliving(target) || issilicon(target))
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD)
		return
	var/victim_ref = REF(victim)
	if(LAZYACCESS(knockout_cooldowns, victim_ref) > world.time)
		return
	LAZYSET(knockout_cooldowns, victim_ref, world.time + 6 SECONDS)
	victim.adjustStaminaLoss(50)
	victim.Unconscious(2 SECONDS)
	victim.visible_message(span_danger("[src] zaciska paszczę na [victim]!"), span_userdanger("[src] zaciska na tobie paszczę, świat ciemnieje!"))

/// A slab of meat
/mob/living/basic/maneater/proc/on_ate(datum/source, atom/food, mob/feeder)
	SIGNAL_HANDLER
	grow(growth_per_meal)

/// Goon Devour: a swallowed creature feeds the plant a lot more than a slab of meat
/mob/living/basic/maneater/proc/on_swallowed(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(!isliving(arrived) || stat == DEAD)
		return
	playsound(src, 'aquila/sound/planets/fauna/dzungla/maneater_burp.ogg', 60, TRUE)
	visible_message(span_danger("[src] łapczywie pożera [arrived]!"))
	grow(growth_per_meal * 3)

/// Meat makes the plant grow
/mob/living/basic/maneater/proc/grow(amount)
	if(maxHealth >= max_growth_health)
		return
	maxHealth = min(maxHealth + amount, max_growth_health)
	adjustBruteLoss(-amount)
	visible_message(span_warning("[src] wyraźnie rośnie!"))

/datum/ai_controller/basic_controller/maneater
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = null
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/maneater_snarl,
		/datum/ai_planning_subtree/targeted_mob_ability/maneater_vines,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/maneater,
	)

/// Rooted: only yanks prey that is not next to it yet
/datum/ai_planning_subtree/targeted_mob_ability/maneater_vines

/datum/ai_planning_subtree/targeted_mob_ability/maneater_vines/additional_ability_checks(datum/ai_controller/controller, datum/action/cooldown/using_action)
	var/atom/target = controller.blackboard[target_key]
	return isliving(target) && get_dist(controller.pawn, target) > 1

/// Goon: on spotting prey the plant snarls now and then (10%, at most every 15 s)
/datum/ai_planning_subtree/maneater_snarl

/datum/ai_planning_subtree/maneater_snarl/SelectBehaviors(datum/ai_controller/controller, delta_time)
	var/mob/living/basic/maneater/pawn = controller.pawn
	if(!istype(pawn) || !isliving(controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]) || pawn.stat != CONSCIOUS)
		return
	if(pawn.next_snarl > world.time || !prob(10))
		return
	pawn.next_snarl = world.time + 15 SECONDS
	pawn.visible_message(span_danger("[pawn] warczy!"))
	playsound(pawn, 'aquila/sound/planets/fauna/dzungla/maneater_snarl.ogg', 60, TRUE)

/datum/ai_planning_subtree/random_speech/maneater
	speech_chance = 1
	speak = list("Nakarm mnie!", "Jestem głodnaaa...", "Dość gadania, dawaj mięso!", "Umieram z głodu!", "Musi być świeże!")

/// Vines shoot out, catch prey up to four tiles away and pull it to the plant's maw
/datum/action/cooldown/mob_cooldown/maneater_vines
	name = "Pnącza"
	desc = "Chwyta ofiarę pnączami i przyciąga ją do paszczy."
	icon_icon = 'icons/effects/spacevines.dmi'
	button_icon_state = "Light1"
	cooldown_time = 10 SECONDS
	shared_cooldown = NONE
	/// How far the vines reach
	var/vine_range = 4

/datum/action/cooldown/mob_cooldown/maneater_vines/Activate(atom/target)
	var/mob/living/living_owner = owner
	if(!istype(living_owner) || living_owner.stat != CONSCIOUS || !isliving(target))
		return FALSE
	var/mob/living/victim = target
	if(victim == owner || get_dist(owner, victim) > vine_range || get_dist(owner, victim) <= 1 || victim.anchored || victim.move_resist >= MOVE_FORCE_OVERPOWERING)
		return FALSE
	if(!(victim in view(vine_range, owner)))
		return FALSE
	owner.Beam(victim, "vine", time = 1 SECONDS, maxdistance = vine_range + 1, beam_type = /obj/effect/ebeam/vine)
	owner.visible_message(span_danger("Pnącza [owner] oplatają [victim] i ciągną ku paszczy!"))
	playsound(owner, 'sound/effects/splat.ogg', 40, TRUE)
	pull_step(victim)
	StartCooldown()
	return TRUE

/// One tile closer every 0.2 s until the victim is next to the plant
/datum/action/cooldown/mob_cooldown/maneater_vines/proc/pull_step(mob/living/victim)
	if(QDELETED(owner) || QDELETED(victim) || !isturf(victim.loc) || get_dist(owner, victim) > vine_range + 1)
		return
	var/mob/living/living_owner = owner
	if(living_owner.stat != CONSCIOUS)
		return
	if(get_dist(owner, victim) <= 1)
		victim.Knockdown(1 SECONDS)
		return
	var/turf/current = get_turf(victim)
	var/turf/next = get_step_towards(victim, owner)
	// Pnącza nie przeciągają przez okna, śluzy, stoły ani kraty
	if(!next || next.density || current.LinkBlockedWithAccess(next, victim) || is_blocked_turf(next, TRUE) || is_fauna_hazard_turf(next))
		return
	victim.forceMove(next)
	addtimer(CALLBACK(src, PROC_REF(pull_step), victim), 2)

/// Humanoid overgrown by plants or fungal spores into a monster
/mob/living/basic/plant_mutant
	name = "zmutowany od zarodników"
	desc = "Jakiś humanoid, którego rośliny albo zarodniki grzybów przemieniły w potworne monstrum."
	icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	icon_state = "plantmonster"
	icon_living = "plantmonster"
	icon_dead = "plantmonster_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_HUMANOID)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 90
	health = 90
	speed = 0
	melee_damage = 18
	obj_damage = 10
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("bulgocze")
	response_help_continuous = "szturcha"
	response_disarm_continuous = "popycha"
	response_harm_continuous = "uderza"
	faction = list(FACTION_HOSTILE, "vines", "plants")
	combat_mode = TRUE
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 1500
	butcher_results = list(/obj/item/food/meat/slab/human/mutant/plant = 4)
	gold_core_spawnable = HOSTILE_SPAWN
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/plant_mutant

/datum/ai_controller/basic_controller/plant_mutant
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/plant_mutant,
	)

/datum/ai_planning_subtree/random_speech/plant_mutant
	speech_chance = 1
	emote_see = list("zgrzyta zębami.", "chwieje się na pnączastych nogach.")
	emote_hear = list("bulgocze.")

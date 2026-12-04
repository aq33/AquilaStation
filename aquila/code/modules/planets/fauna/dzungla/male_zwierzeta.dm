// AQUILA: small harmless jungle animals, ported from Baystation12 (AGPLv3) on our basic mobs (moby_03_plan_portu).
// - yithian, tindalos: Bay code/modules/mob/living/simple_animal/hostile/retaliate/exoplanet.dm (passive AI: wander, run away);
// - mały amaros: Bay code/modules/mob/living/simple_animal/familiars/familiars.dm /familiar/minor_amaros. In Bay it is a wizard's
//   familiar with the spells "Cure Light Wounds" (spells/targeted/cleric_spells.dm: 15 brute and 5 burn on one creature in
//   range 2, 20 s) and "Cure Area" (25 brute and 25 burn on everyone in range 2, 1 min); here a wild animal that casts both on
//   its own on whoever is hurt nearby, animals and people alike (the familiar has no AI of its own).
// Sprites: Bay icons/mob/simple_animal/animal.dmi and icons/mob/mob.dmi ("baby roro"), CC BY-SA 3.0, copied to
// aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi.
// Changes against the originals: Bay's default simple animal health (20) for the yithian and the tindalos; the amaros does not
// speak (Bay: universal understanding and Euro speech of the familiar), no spell upgrades.

/// Base of the small, timid jungle critters
/mob/living/basic/dzungla_critter
	icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	mob_size = MOB_SIZE_TINY
	density = FALSE
	pass_flags = PASSTABLE | PASSMOB
	maxHealth = 20
	health = 20
	melee_damage = 0
	speak_emote = list("popiskuje")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odsuwa"
	response_harm_continuous = "rozgniata"
	faction = list(FACTION_NEUTRAL)
	gold_core_spawnable = FRIENDLY_SPAWN
	butcher_results = list(/obj/item/food/meat/slab = 1)
	ai_controller = /datum/ai_controller/basic_controller/dzungla_critter

/mob/living/basic/dzungla_critter/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)

/datum/ai_controller/basic_controller/dzungla_critter
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_BASIC_MOB_FLEE_DISTANCE = 7,
	)
	ai_traits = PASSIVE_AI_FLAGS
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/find_nearest_thing_which_attacked_me_to_flee,
		/datum/ai_planning_subtree/flee_target,
	)

/// Shell-less snail
/mob/living/basic/dzungla_critter/yithian
	name = "yithianin"
	desc = "Przyjazne stworzenie, nieco przypominające przerośniętego ślimaka bez skorupy."
	icon_state = "yithian"
	icon_living = "yithian"
	icon_dead = "yithian_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	speak_emote = list("bulgocze")

/// Flightless grasshopper
/mob/living/basic/dzungla_critter/tindalos
	name = "tindalos"
	desc = "Wygląda jak wielki pasikonik, który nie umie latać."
	icon_state = "tindalos"
	icon_living = "tindalos"
	icon_dead = "tindalos_dead"
	speak_emote = list("cyka")

/// Small fluffy healer: mends whoever is hurt around it
/mob/living/basic/dzungla_critter/amaros
	name = "mały amaros"
	desc = "Małe, puszyste obce stworzenie."
	icon_state = "amaros"
	icon_living = "amaros"
	icon_dead = "amaros_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_SMALL
	maxHealth = 25
	health = 25
	speak_emote = list("intonuje")
	ai_controller = /datum/ai_controller/basic_controller/dzungla_amaros
	/// Cure Light Wounds
	var/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/heal
	/// Cure Area
	var/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/area/area_heal

/mob/living/basic/dzungla_critter/amaros/Initialize(mapload)
	. = ..()
	heal = new(src)
	heal.Grant(src)
	area_heal = new(src)
	area_heal.Grant(src)
	ai_controller.set_blackboard_key(BB_TARGETED_ACTION, heal)
	ai_controller.set_blackboard_key(BB_GENERIC_ACTION, area_heal)

/mob/living/basic/dzungla_critter/amaros/Destroy()
	QDEL_NULL(heal)
	QDEL_NULL(area_heal)
	return ..()

/datum/ai_controller/basic_controller/dzungla_amaros
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_BASIC_MOB_FLEE_DISTANCE = 7,
	)
	ai_traits = PASSIVE_AI_FLAGS
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/find_nearest_thing_which_attacked_me_to_flee,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/dzungla_amaros_mend,
	)

/// Heals the hurt around: the area spell when two or more are hurt, otherwise the single one on the most hurt
/datum/ai_planning_subtree/dzungla_amaros_mend

/datum/ai_planning_subtree/dzungla_amaros_mend/SelectBehaviors(datum/ai_controller/controller, delta_time)
	var/mob/living/pawn = controller.pawn
	var/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/single = controller.blackboard[BB_TARGETED_ACTION]
	var/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/area = controller.blackboard[BB_GENERIC_ACTION]
	var/list/hurt = list()
	var/mob/living/worst
	for(var/mob/living/patient in range(2, pawn))
		if(patient.stat == DEAD || (patient.getBruteLoss() + patient.getFireLoss()) < 5)
			continue
		hurt += patient
		if(!worst || (patient.getBruteLoss() + patient.getFireLoss()) > (worst.getBruteLoss() + worst.getFireLoss()))
			worst = patient
	if(!worst)
		return
	if(length(hurt) >= 2 && area?.IsAvailable())
		controller.queue_behavior(/datum/ai_behavior/use_mob_ability, BB_GENERIC_ACTION)
		return SUBTREE_RETURN_FINISH_PLANNING
	if(single?.IsAvailable())
		controller.queue_behavior(/datum/ai_behavior/dzungla_amaros_heal_target, worst)
		return SUBTREE_RETURN_FINISH_PLANNING

/// Casts the single heal on a creature passed straight from the planning
/datum/ai_behavior/dzungla_amaros_heal_target

/datum/ai_behavior/dzungla_amaros_heal_target/perform(delta_time, datum/ai_controller/controller, mob/living/patient)
	var/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/single = controller.blackboard[BB_TARGETED_ACTION]
	if(QDELETED(single) || QDELETED(patient))
		return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_FAILED
	if(single.Trigger(target = patient))
		return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_FAILED

/// Bay "Cure Light Wounds": heals one creature (or the caster) within two tiles
/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal
	name = "Leczenie lekkich ran"
	desc = "Leczy lekkie rany wybranego stworzenia w pobliżu."
	icon_icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	button_icon_state = "amaros"
	cooldown_time = 20 SECONDS
	shared_cooldown = NONE
	click_to_activate = TRUE
	/// Brute healed
	var/heal_brute = 15
	/// Burn healed
	var/heal_burn = 5
	/// Heals everyone in range instead of one target
	var/area = FALSE

/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/Activate(atom/target)
	var/mob/living/living_owner = owner
	if(!istype(living_owner) || living_owner.stat != CONSCIOUS)
		return FALSE
	var/list/patients = list()
	if(area)
		for(var/mob/living/patient in range(2, owner))
			if(patient.stat != DEAD)
				patients += patient
	else
		if(!isliving(target) || get_dist(owner, target) > 2)
			owner.balloon_alert(owner, "za daleko!")
			return FALSE
		patients += target
	owner.visible_message(span_notice("[owner] nuci cichą, ciepłą melodię."))
	playsound(owner, 'sound/magic/staff_healing.ogg', 40, TRUE)
	for(var/mob/living/patient as anything in patients)
		patient.heal_overall_damage(heal_brute, heal_burn)
		new /obj/effect/temp_visual/heal(get_turf(patient), "#80F5FF")
		to_chat(patient, span_notice("Czujesz, jak przez twoje ciało przepływa przyjemne ciepło."))
	StartCooldown()
	return TRUE

/// Bay "Cure Area": heals everyone within two tiles, the caster included
/datum/action/cooldown/mob_cooldown/dzungla_amaros_heal/area
	name = "Leczenie obszarowe"
	desc = "Leczy wszystkich w pobliżu."
	cooldown_time = 1 MINUTES
	click_to_activate = FALSE
	heal_brute = 25
	heal_burn = 25
	area = TRUE

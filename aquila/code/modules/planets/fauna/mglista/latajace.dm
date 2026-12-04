// AQUILA: drifting creatures of the shrouded planets and of the gas giants (moby_03_plan_portu), on our basic mobs.
// - unoszący się stwór: Goonstation code/mob/living/critter/small_animal/small_animal.dm /critter/small_animal/floateye
//   (CC BY-NC-SA 3.0, non-commercial project): 20 health, flies, weak tentacles; it hits back once after two blows and calms down;
//   petting it is unsettling;
// - zarodnik plazmowy: Goonstation code/mob/living/critter/plasmaspore.dm: 2 health, wanders, bursts into flame and a small
//   explosion when it dies (death_explosion of the fauna framework plus the Goon hotspot of 700 K);
// - zeq and królowa zeq: Baystation12 code/modules/mob/living/simple_animal/hostile/retaliate/jelly.dm (AGPLv3): a floating
//   jellyfish with burning tentacles that only hits back, random colour; the queen splits into three of the next generation when
//   it dies. Decision D11: two generations instead of Bay's five (queen -> 3 duchesses -> 3 zeqlings each, zeqlings just die).
// Sprites: Goon icons/misc/critter.dmi "floateye" (idle and movement states), "floateye-dead", "spore" (CC BY-NC-SA 3.0) and Bay
// icons/mob/simple_animal/animal.dmi "jelly", "jelly-alt" (CC BY-SA 3.0), copied to aquila/icons/planets/fauna/mglista/mglista_fauna.dmi.
// Changes against the originals:
// - Bay's queen is 3 times bigger with 30 damage; here 2 times with 20 (one tile), the duchess 1.5 with 15, the zeqling 0.75 with 8;
// - all of them ignore the cold and the air of the planet (they float over the gas giants), Bay's zeq copies the queen's gas needs;
// - Goon's floating thing meat is ordinary meat here (no mystery meat).

/// Floating eye on tentacles; uncomfortable to look at
/mob/living/basic/floating_thing
	name = "unoszący się stwór"
	desc = "Nigdy wcześniej nie widziałeś czegoś takiego."
	icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	icon_state = "floateye"
	icon_living = "floateye"
	icon_dead = "floateye_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_SMALL
	maxHealth = 20
	health = 20
	melee_damage = 1
	attack_verb_continuous = "smaga mackami"
	speak_emote = list("bulgocze")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	faction = list(FACTION_NEUTRAL)
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	butcher_results = list(/obj/item/food/meat/slab = 2)
	ai_controller = /datum/ai_controller/basic_controller/floating_thing
	/// Blows taken from each attacker since it last hit back
	var/list/grudges

/mob/living/basic/floating_thing/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_flying)
	AddElement(/datum/element/ai_retaliate)
	// After the retaliate element, so the first blow can be taken off its list again
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_attacked))
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(on_hit_back))

/mob/living/basic/floating_thing/Destroy()
	grudges = null
	return ..()

/// Goon small animals hit back only after the second blow
/mob/living/basic/floating_thing/proc/on_attacked(datum/source, atom/attacker)
	SIGNAL_HANDLER
	if(attacker == src)
		return
	var/attacker_ref = REF(attacker)
	LAZYSET(grudges, attacker_ref, LAZYACCESS(grudges, attacker_ref) + 1)
	if(grudges[attacker_ref] < 2)
		ai_controller?.remove_from_blackboard_lazylist_key(BB_BASIC_MOB_RETALIATE_LIST, attacker)

/// One blow back is enough, then it forgets
/mob/living/basic/floating_thing/proc/on_hit_back(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(client)
		return
	LAZYREMOVE(grudges, REF(target))
	ai_controller?.remove_from_blackboard_lazylist_key(BB_BASIC_MOB_RETALIATE_LIST, target)
	ai_controller?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/mob/living/basic/floating_thing/attack_hand(mob/living/carbon/human/user, modifiers)
	. = ..()
	if(stat != DEAD && istype(user) && !user.combat_mode)
		to_chat(user, span_warning("Czujesz się teraz nieswojo."))

/datum/ai_controller/basic_controller/floating_thing
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/// Volatile colony of spores that bursts into flame when killed
/mob/living/basic/plasma_spore
	name = "zarodnik plazmowy"
	desc = "Ledwie myśląca kolonia organizmów. Bardzo niestabilna."
	icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	icon_state = "spore"
	icon_living = "spore"
	icon_dead = "spore"
	mob_biotypes = list(MOB_ORGANIC)
	mob_size = MOB_SIZE_SMALL
	maxHealth = 2
	health = 2
	melee_damage = 0
	speak_emote = list("pulsuje")
	response_help_continuous = "szturcha"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	death_message = "pęka i wybucha!"
	faction = list("plants")
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	ai_controller = /datum/ai_controller/basic_controller/plasma_spore

/mob/living/basic/plasma_spore/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_flying)
	AddElement(/datum/element/death_explosion, -1, -1, 2, 0, TRUE)

/// Goon: the burst sets the gas around alight
/mob/living/basic/plasma_spore/death(gibbed)
	var/turf/place = get_turf(src)
	place?.hotspot_expose(700, 125)
	return ..()

/datum/ai_controller/basic_controller/plasma_spore
	ai_traits = PASSIVE_AI_FLAGS
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list()

/// Floating jellyfish with burning tentacles; only hits back
/mob/living/basic/zeq
	name = "zeq"
	desc = "Wygląda jak unosząca się w powietrzu meduza. Jak ona to robi?"
	icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	icon_state = "jelly"
	icon_living = "jelly"
	icon_dead = "jelly_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 75
	health = 75
	speed = 1
	melee_damage = 10
	melee_damage_type = BURN
	attack_verb_continuous = "parzy"
	attack_sound = 'sound/weapons/sear.ogg'
	speak_emote = list("bulgocze")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	faction = list("zeq")
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	ai_controller = /datum/ai_controller/basic_controller/zeq
	/// Gets a random hue of its own (Bay: hue rotated in steps of 20 degrees)
	var/random_color = TRUE
	/// What it splits into when it dies, nothing to just die
	var/split_type
	/// How big it is
	var/jelly_scale = 1

/mob/living/basic/zeq/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_flying)
	AddElement(/datum/element/ai_retaliate)
	if(random_color)
		color = color_matrix_rotate_hue(round(rand(0, 360), 20))
	if(jelly_scale != 1)
		transform = transform.Scale(jelly_scale, jelly_scale)

/mob/living/basic/zeq/death(gibbed)
	if(split_type && !gibbed)
		split()
	return ..()

/// Bay jelly_split(): three of the next generation where it died
/mob/living/basic/zeq/proc/split()
	var/turf/place = get_turf(src)
	if(!place)
		return
	visible_message(span_warning("[src] dudni krótko, po czym rozpada się na kilka części!"))
	for(var/i in 1 to 3)
		var/mob/living/basic/zeq/child = new split_type(place)
		child.color = color

/datum/ai_controller/basic_controller/zeq
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/zeq,
	)

/datum/ai_planning_subtree/random_speech/zeq
	speech_chance = 1
	emote_see = list("lekko się chybocze.", "wydziela coś z końcówek macek.")

/// The other zeq breed
/mob/living/basic/zeq/alt
	icon_state = "jelly-alt"
	icon_living = "jelly-alt"
	icon_dead = "jelly-alt_dead"

/// Gigantic zeq that bursts into smaller ones
/mob/living/basic/zeq/queen
	name = "królowa zeq"
	desc = "Gigantyczne stworzenie podobne do meduzy. Jej dzwon chybocze się, jakby zaraz miał pęknąć."
	mob_size = MOB_SIZE_LARGE
	maxHealth = 300
	health = 300
	melee_damage = 20
	random_color = FALSE
	basic_mob_flags = DEL_ON_DEATH
	split_type = /mob/living/basic/zeq/queen/duchess
	jelly_scale = 2

/mob/living/basic/zeq/queen/Initialize(mapload)
	. = ..()
	// Bay: one colour for every queen of the round
	var/static/queen_color
	if(!queen_color)
		queen_color = color_matrix_rotate_hue(round(rand(0, 360), 20))
	color = queen_color

/// Second generation: splits once more
/mob/living/basic/zeq/queen/duchess
	name = "księżna zeq"
	desc = "Ogromne stworzenie podobne do meduzy."
	maxHealth = 150
	health = 150
	melee_damage = 15
	split_type = /mob/living/basic/zeq/queen/zeqling
	jelly_scale = 1.5

/// Last generation: just dies
/mob/living/basic/zeq/queen/zeqling
	name = "zeqlątko"
	desc = "Stworzenie podobne do meduzy."
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 75
	health = 75
	melee_damage = 8
	basic_mob_flags = NONE
	split_type = null
	jelly_scale = 0.75

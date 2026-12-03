// AQUILA - fauna planet, grupa woda: ryby i rekiny, które żyją tylko w wodzie (element water_bound z fauna/_framework.dm).
// - mała ryba (+ zrzęda, sędzia): Baystation12/Baystation12 code/modules/mob/living/simple_animal/aquatic/aquatic_fish.dm i
//   _aquatic.dm (AGPLv3), sprite'y Bay icons/mob/simple_animal/aquatic.dmi (CC BY-SA 3.0);
// - szczupak: PolarisSS13/Polaris code/modules/mob/living/simple_mob/subtypes/animal/passive/fish.dm (AGPLv3), sprite Polaris
//   icons/mob/fish.dmi "pike-swim"/"pike-dead" (CC BY-SA 3.0);
// - rekin: Bay code/modules/mob/living/simple_animal/aquatic/aquatic_sharks.dm, sprite Bay aquatic.dmi "shark";
// - węgorz: nowy mob (w żadnym z przejrzanych kodów nie ma moba-węgorza, Goon ma tylko rybę-przedmiot), zachowanie rekina
//   z porażeniem prądem przy ugryzieniu, sprite szczupaka Polarisa w ciemnym kolorze.
// Zmiany względem oryginałów: poza wodą ryba nie jest paraliżowana (Bay: Paralyse), tylko się dusi (water_bound) i pokazuje
// stan *_dying; ryb nie da się wziąć do ręki (brak sprite'ów w ręku i słoika na ryby); łup to nasze mięso ryby zamiast ości
// i skór (nie mamy materiałów Baya); rekin nie atakuje, gdy sam jest na lądzie (Bay: can_act() = submerged()) i wybiera tylko
// cele w wodzie albo tuż obok siebie (żeby nie wpatrywał się w ludzi na brzegu); bez gigacretoxyrhiny (/huge).

/**
 * Mała ryba: pływa w płyciźnie, a wyrzucona na brzeg rzuca się i dusi.
 */
/mob/living/basic/planet_fish
	name = "mała ryba"
	desc = "Bul bul."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "content"
	icon_living = "content"
	icon_dead = "content_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	maxHealth = 10
	health = 10
	speed = 3
	density = FALSE
	pass_flags = PASSTABLE | PASSMOB
	mob_size = MOB_SIZE_TINY
	faction = list("fishes")
	speak_emote = list("bulgocze")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	attack_verb_continuous = "skubie"
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	gold_core_spawnable = FRIENDLY_SPAWN
	butcher_results = list(/obj/item/food/fishmeat = 1)
	ai_controller = /datum/ai_controller/basic_controller/woda_fish
	/// Losowe przesunięcie w obrębie pola (ławica nie stoi na środku kafla)
	var/random_offset = 12

/mob/living/basic/planet_fish/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/water_bound)
	AddElement(/datum/element/ai_retaliate)
	if(random_offset)
		base_pixel_x = rand(-random_offset, random_offset)
		base_pixel_y = rand(-random_offset, random_offset)
		pixel_x = base_pixel_x
		pixel_y = base_pixel_y

/// Poza wodą ryba rzuca się w stanie "dying", w wodzie wraca do pływania
/mob/living/basic/planet_fish/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat == DEAD)
		return
	update_water_state()

/mob/living/basic/planet_fish/proc/update_water_state()
	var/out_of_water = isturf(loc) && !is_water_turf(loc)
	var/wanted_state = out_of_water ? "[icon_living]_dying" : icon_living
	if(out_of_water && !icon_exists(icon, wanted_state))
		wanted_state = icon_living
	if(icon_state != wanted_state)
		icon_state = wanted_state

/mob/living/basic/planet_fish/grump
	icon_state = "grump"
	icon_living = "grump"
	icon_dead = "grump_dead"

/mob/living/basic/planet_fish/judge
	icon_state = "judge"
	icon_living = "judge"
	icon_dead = "judge_dead"
	butcher_results = list(/obj/item/food/fishmeat = 2)

/// Szczupak: większa ryba słodkich i słonych wód
/mob/living/basic/planet_fish/pike
	name = "szczupak"
	desc = "To ryba. Nie dotykać ryby."
	icon_state = "pike"
	icon_living = "pike"
	icon_dead = "pike_dead"
	maxHealth = 20
	health = 20
	mob_size = MOB_SIZE_SMALL
	random_offset = 6
	butcher_results = list(/obj/item/food/fishmeat = 2)

/datum/ai_controller/basic_controller/woda_fish
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_BASIC_MOB_FLEE_DISTANCE = 5,
	)
	ai_traits = PASSIVE_AI_FLAGS
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/find_nearest_thing_which_attacked_me_to_flee,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/random_speech/woda_fish,
	)

/datum/ai_planning_subtree/random_speech/woda_fish
	speech_chance = 1
	emote_see = list("bulgocze.", "puszcza bąbelki.", "pluska.")

/**
 * Rekin: drapieżnik z mnóstwem zębów. Nie wychodzi z wody, ale rzuca się na wszystko, co do niej wejdzie.
 */
/mob/living/basic/planet_shark
	name = "rekin"
	desc = "Drapieżna ryba z mnóstwem, mnóstwem zębów."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "shark"
	icon_living = "shark"
	icon_dead = "shark_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 150
	health = 150
	speed = 2
	melee_damage = 20
	melee_attack_cooldown = 2 SECONDS
	obj_damage = 15
	sharpness = IS_SHARP
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("kłapie zębami")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	faction = list("sharks")
	combat_mode = TRUE
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	gold_core_spawnable = HOSTILE_SPAWN
	butcher_results = list(/obj/item/food/fishmeat = 5)
	ai_controller = /datum/ai_controller/basic_controller/woda_shark

/mob/living/basic/planet_shark/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/water_bound)
	AddElement(/datum/element/ai_retaliate)

/// Wyrzucony na brzeg rekin się tylko rzuca
/mob/living/basic/planet_shark/melee_attack(atom/target, list/modifiers, ignore_cooldown = FALSE)
	if(isturf(loc) && !is_water_turf(loc))
		return FALSE
	return ..()

/mob/living/basic/planet_shark/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat == DEAD)
		return
	var/wanted_state = (isturf(loc) && !is_water_turf(loc) && icon_exists(icon, "[icon_living]_dying")) ? "[icon_living]_dying" : icon_living
	if(icon_state != wanted_state)
		icon_state = wanted_state

/**
 * Węgorz: śliski drapieżnik mętnych wód. Ugryzienie razi prądem.
 */
/mob/living/basic/planet_shark/eel
	name = "węgorz"
	desc = "Długa, śliska ryba z drugą szczęką w gardle. Wzdłuż ciała przebiegają mu słabo świecące pręgi."
	icon_state = "pike"
	icon_living = "pike"
	icon_dead = "pike_dead"
	color = "#3f4f35"
	mob_size = MOB_SIZE_SMALL
	maxHealth = 60
	health = 60
	speed = 1
	melee_damage = 8
	melee_attack_cooldown = 1.5 SECONDS
	obj_damage = 0
	faction = list("eels")
	butcher_results = list(/obj/item/food/fishmeat = 2)
	/// Obrażenia porażenia
	var/shock_damage = 10
	/// Odstęp między porażeniami
	var/shock_cooldown_time = 6 SECONDS
	COOLDOWN_DECLARE(shock_cooldown)

/mob/living/basic/planet_shark/eel/Initialize(mapload)
	. = ..()
	base_pixel_x = rand(-6, 6)
	pixel_x = base_pixel_x

/mob/living/basic/planet_shark/eel/melee_attack(atom/target, list/modifiers, ignore_cooldown = FALSE)
	. = ..()
	if(!. || !isliving(target) || !COOLDOWN_FINISHED(src, shock_cooldown))
		return
	shock(target)

/// Razi ofiarę prądem: oparzenie i krótkie przewrócenie
/mob/living/basic/planet_shark/eel/proc/shock(mob/living/victim)
	COOLDOWN_START(src, shock_cooldown, shock_cooldown_time)
	do_sparks(2, FALSE, victim)
	if(victim.electrocute_act(shock_damage, src, 1, stun = FALSE))
		victim.Knockdown(1 SECONDS)
		victim.Jitter(5)

/datum/ai_controller/basic_controller/woda_shark
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic/woda_in_water,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/// Cel w wodzie albo tuż obok drapieżnika (ryba nie wyjdzie po niego na ląd)
/datum/targeting_strategy/basic/woda_in_water

/datum/targeting_strategy/basic/woda_in_water/can_attack(mob/living/living_mob, atom/the_target, vision_range)
	var/turf/target_turf = get_turf(the_target)
	if(!target_turf || (!is_water_turf(target_turf) && get_dist(living_mob, the_target) > 1))
		return FALSE
	return ..()

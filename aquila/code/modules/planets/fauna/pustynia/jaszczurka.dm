// AQUILA - fauna planet, grupa pustynia: zmutowana jaszczurka.
// Port: Skyrat modular_skyrat/master_files/code/modules/mob/living/simple_animal/hostile/grabbagmob.dm:634
// (/mob/living/simple_animal/hostile/mutantliz, Bubber identycznie), AGPLv3. Sprite: Skyrat
// modular_skyrat/master_files/icons/mob/newmobs64x64.dmi (mutantliz, mutantliz_d), CC BY-SA 3.0.
// Różnice: basic mob (simple_hostile z rozbijaniem przeszkód, bo ma obj_damage 50); 64×64 wyśrodkowane (pixel_x -16,
// w oryginale sprite wystawał w bok); ryk na widok celu (emote_taunt, 30%) przy wyborze celu.

/mob/living/basic/mutant_lizard
	name = "zmutowana jaszczurka"
	desc = "Wielki, zmutowany jaszczurzy stwór o poszarpanych zębach i ostrych pazurach."
	icon = 'aquila/icons/planets/fauna/pustynia/zmutowana_jaszczurka.dmi'
	icon_state = "mutantliz"
	icon_living = "mutantliz"
	icon_dead = "mutantliz_d"
	pixel_x = -16
	base_pixel_x = -16
	mob_biotypes = list(MOB_ORGANIC, MOB_REPTILE)
	mob_size = MOB_SIZE_LARGE
	maxHealth = 250
	health = 250
	speed = 1
	melee_damage = 20
	obj_damage = 50
	melee_attack_cooldown = 1.2 SECONDS
	attack_verb_continuous = "rozszarpuje"
	attack_sound = 'sound/weapons/bladeslice.ogg'
	attack_vis_effect = ATTACK_EFFECT_CLAW
	sharpness = SHARP_EDGED
	environment_smash = ENVIRONMENT_SMASH_STRUCTURES
	speak_emote = list("warczy")
	response_help_continuous = "szturcha"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	faction = list(FACTION_HOSTILE)
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 800
	move_resist = MOVE_FORCE_VERY_STRONG
	do_footstep = TRUE
	butcher_results = list(/obj/item/food/meat/slab/human/mutant/lizard = 6)
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile_obstacles
	/// Szansa na ryk przy wypatrzeniu celu
	var/taunt_chance = 30

/mob/living/basic/mutant_lizard/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	RegisterSignal(src, COMSIG_AI_BLACKBOARD_KEY_SET(BB_BASIC_MOB_CURRENT_TARGET), PROC_REF(on_target))

/mob/living/basic/mutant_lizard/proc/on_target(datum/source)
	SIGNAL_HANDLER
	if(stat == CONSCIOUS && prob(taunt_chance))
		INVOKE_ASYNC(src, PROC_REF(manual_emote), "ryczy!")

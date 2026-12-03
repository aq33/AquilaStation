// AQUILA - fauna planet, grupa pustynia: fretka i Bandito.
// Port: Space Station 14 Resources/Prototypes/Entities/Mobs/NPCs/animals.yml (MobFerret) i pets.yml:259 (MobBandito, unikalny
// zwierzak), kod SS14 na licencji MIT pisany od nowa na basic mobie (wzór: nasz lis). Sprite: SS14 Resources/Textures/Mobs/Pets/ferret.rsi
// (CC-BY-NC-SA-3.0, z Goonstation, commit goonstation/goonstation@c98666f47a90d106c7a154cedffc747b3769e933). Dźwięk głaskania:
// SS14 Resources/Audio/Animals/ferret_happy.ogg (CC-BY-3.0, przerobione z „Ferret” użytkownika J.Zazvurek z freesound.org).
// Jak w SS14: łagodne zwierzątko, głaskanie z serduszkami i dźwiękiem (80% szans na powodzenie), 3 mięsa.
// Różnice: HP obniżone z 200 (domyślne SS14, Critical 100) do poziomu naszego lisa; bez ekwipunku zwierzaka (czapki) i bez
// pilotowania pojazdu Vim (nie mamy); dzika fretka na planetach wędruje i ucieka przed napastnikiem; Bandito to jej
// unikalny wariant z imieniem (w SS14 zwierzak stacyjny, tu może trafić na mapę albo do ruin).

/mob/living/basic/pet/ferret
	name = "fretka"
	desc = "Po prostu głuptasek!"
	icon = 'aquila/icons/planets/fauna/pustynia/fretka.dmi'
	icon_state = "ferret"
	icon_living = "ferret"
	icon_dead = "ferret_dead"
	gender = FEMALE
	maxHealth = 30
	health = 30
	melee_damage = 3
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "delikatnie odsuwa"
	response_harm_continuous = "kopie"
	speak_emote = list("dooka", "piszczy")
	can_be_held = TRUE
	held_state = "ferret"
	held_lh = 'aquila/icons/planets/fauna/pustynia/fretka.dmi'
	held_rh = 'aquila/icons/planets/fauna/pustynia/fretka.dmi'
	head_icon = 'aquila/icons/planets/fauna/pustynia/fretka.dmi'
	butcher_results = list(/obj/item/food/meat/slab = 3)
	gold_core_spawnable = FRIENDLY_SPAWN
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/ferret

/mob/living/basic/pet/ferret/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	RegisterSignal(src, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_pet))

/// Głaskanie: 80% szans na serduszka i radosne dookanie (SS14 InteractionPopup)
/mob/living/basic/pet/ferret/proc/on_pet(datum/source, mob/living/user)
	SIGNAL_HANDLER
	if(stat != CONSCIOUS || !istype(user) || user.combat_mode || !COOLDOWN_FINISHED(src, pet_cooldown))
		return
	COOLDOWN_START(src, pet_cooldown, 1.5 SECONDS)
	if(!prob(80))
		visible_message(span_notice("[src] wymyka się spod ręki [user]."))
		return
	new /obj/effect/temp_visual/heart(loc)
	playsound(src, 'aquila/sound/planets/fauna/pustynia/ferret_happy.ogg', 50, TRUE)
	visible_message(span_notice("[src] radośnie dooka pod ręką [user]."))

/mob/living/basic/pet/ferret
	COOLDOWN_DECLARE(pet_cooldown)

/datum/ai_controller/basic_controller/ferret
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_FLEE_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_traits = PASSIVE_AI_FLAGS
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate/to_flee,
		/datum/ai_planning_subtree/flee_target/from_flee_key,
		/datum/ai_planning_subtree/random_speech/ferret,
	)

/datum/ai_planning_subtree/random_speech/ferret
	speech_chance = 1
	emote_hear = list("dooka.", "piszczy cichutko.")
	emote_see = list("kręci się w kółko.", "węszy.", "podskakuje wesoło.")

/// Unikalny zwierzak z SS14
/mob/living/basic/pet/ferret/bandito
	name = "Bandito"
	real_name = "Bandito"
	desc = "Po prostu mały głuptasek!"
	gender = MALE
	unique_pet = TRUE
	gold_core_spawnable = NO_SPAWN

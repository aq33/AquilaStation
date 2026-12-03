// AQUILA - fauna planet, grupa pustynia: wielki skorpion.
// Port: Bubberstation modular_zubbers/code/modules/mob/living/basic/moonstation/scorpion.dm (/mob/living/basic/mining/scorpion,
// basic mob przepisany z Skyrat modular_skyrat/.../simple_animal/hostile/grabbagmob.dm:670), reagent toxin/scorpion z Bubbera.
// Licencja kodu: AGPLv3 (Skyrat/Bubber). Sprite: Bubberstation modular_skyrat/master_files/icons/mob/newmobs.dmi
// (scorpion, 5 klatek ruchu ogona; scorpion_d), CC BY-SA 3.0.
// Różnice względem oryginału:
// - w Bubberze Initialize jest przypisane do cazadora (błąd), więc skorpion nie dostaje jadu ani cech; tu dostaje je zgodnie
//   z zamiarem (jad 3 j. przez grube ubranie, TRAIT_RESISTHEAT, TRAIT_RADIMMUNE);
// - mięso robaka (bugmeat) nie istnieje u nas: mięso pająka;
// - fiolka jadu jako butelka (u nas nie ma probówek cup/tube);
// - chwyt szczypcami (zlecenie portu fauny): 20% szans, że ofiara trafiona żądłem zostaje unieruchomiona na 1 s.

/mob/living/basic/mining/scorpion
	name = "wielki skorpion"
	desc = "Olbrzymi zmutowany skorpion o twardym pancerzu. Uważaj na żądło!"
	icon = 'aquila/icons/planets/fauna/pustynia/skorpion.dmi'
	icon_state = "scorpion"
	icon_living = "scorpion"
	icon_dead = "scorpion_d"
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	mob_size = MOB_SIZE_LARGE
	maxHealth = 75
	health = 75
	damage_coeff = list(BRUTE = 1, BURN = 0.75, TOX = 0.5, CLONE = 1, STAMINA = 0, OXY = 1)
	speed = 5
	melee_damage = 15
	melee_attack_cooldown = 2 SECONDS
	obj_damage = 25
	attack_verb_continuous = "kłuje"
	attack_sound = 'sound/weapons/pierce_slow.ogg'
	attack_vis_effect = ATTACK_EFFECT_MECHTOXIN
	sharpness = SHARP_POINTY
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	speak_emote = list("klika szczypcami")
	move_force = MOVE_FORCE_STRONG
	move_resist = MOVE_FORCE_STRONG
	pull_force = MOVE_FORCE_STRONG
	faction = list(FACTION_HOSTILE, "mining")
	maximum_survivable_temperature = T0C + 120
	unsuitable_heat_damage = 4
	throw_blocked_message = "nic nie robi twardemu pancerzowi"
	butcher_results = list(/obj/item/reagent_containers/glass/bottle/scorpion_venom = 1, /obj/item/food/meat/slab/spider = 4)
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile
	/// Szansa, że trafiona ofiara zostanie pochwycona szczypcami
	var/pinch_chance = 20

/mob/living/basic/mining/scorpion/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_RESISTHEAT, INNATE_TRAIT)
	ADD_TRAIT(src, TRAIT_RADIMMUNE, INNATE_TRAIT)
	AddElement(/datum/element/venomous, /datum/reagent/toxin/scorpion_venom, 3, TRUE)
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(pinch))

/// Szczypce przytrzymują ofiarę na chwilę
/mob/living/basic/mining/scorpion/proc/pinch(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !isliving(target) || !prob(pinch_chance))
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD || victim.mob_size > mob_size)
		return
	victim.Immobilize(1 SECONDS)
	visible_message(span_danger("[src] chwyta [victim] szczypcami!"), span_danger("Chwytasz [victim] szczypcami."))

/// Jad wielkiego skorpiona: osłabia, ale nie dobija (Bubber: health_required 20)
/datum/reagent/toxin/scorpion_venom
	name = "Jad skorpiona"
	description = "Jad wielkiego skorpiona. Truje, ale nie zabija tych, którzy już ledwo stoją."
	color = "#C8A03C"
	chem_flags = NONE
	taste_description = "gorycz"
	toxpwr = 2
	/// Poniżej tego zdrowia jad już nie szkodzi
	var/health_required = 20

/datum/reagent/toxin/scorpion_venom/on_mob_life(mob/living/carbon/M)
	if(M.health < health_required)
		toxpwr = 0
	else
		toxpwr = initial(toxpwr)
		if(prob(10))
			to_chat(M, span_warning("Trochę kręci ci się w głowie..."))
	return ..()

/obj/item/reagent_containers/glass/bottle/scorpion_venom
	name = "butelka jadu skorpiona"
	desc = "Mała butelka jadu wielkiego skorpiona."
	list_reagents = list(/datum/reagent/toxin/scorpion_venom = 15)

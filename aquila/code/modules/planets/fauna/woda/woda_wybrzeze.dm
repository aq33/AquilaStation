// AQUILA - fauna planet, grupa woda: wybrzeże (moby_03_plan_portu).
// - aksolotl: tgstation/tgstation code/modules/mob/living/basic/vermin/axolotl.dm (AGPLv3), sprite tg icons/mob/simple/animal.dmi
//   (CC BY-SA 3.0). Bez cytologii (swabable), noszenia w ręku i na głowie (nie mamy sprite'ów w ręku/na głowie) i wentylacji;
//   nie tonie (bez wymagań atmosfery, jak TRAIT_NODROWN w tg).
// - olbrzymi krab: Baystation12/Baystation12 code/modules/mob/living/simple_animal/hostile/retaliate/giant_crab.dm (AGPLv3), sprite
//   Bay icons/mob/simple_animal/animal.dmi "bluecrab" (CC BY-SA 3.0). Pancerz przez mob_armor, chwyt szczypcami jako zdolność
//   moba (woda_crab_grab) zamiast special attack z ai_holder; obezwładnienie skrócone do 2 s (Bay: Weaken/Stun 3 tików Life),
//   miażdżenie co tik Life jak w Bayu, zaciśnięcie przy kolejnym ataku 35%. 300 HP zamiast 350 (skala naszej fauny).
// - karcynus: Bay code/modules/mob/living/simple_animal/familiars/familiars.dm (carcinus, chowaniec czarodzieja) jako zwykła fauna
//   plaży: podtyp naszego kraba z progiem obrażeń (resistance 9 -> force_threshold) i odwetem; sprite naszego złego kraba
//   (ten sam co Bay "evilcrab") z gwiezdnym odcieniem.
// - żaby: tg vermin/frog.dm (trash frog, crazy frog, suicide frog) jako podtypy naszej basic żaby, sprite'y tg animal.dmi.
//   Żaba samobójca w tg pochodzi od leapera (którego nie mamy) i ginie 15 s po pojawieniu się; tu odlicza 15 s dopiero od
//   wypatrzenia ofiary, żeby jako fauna biomu nie umierała sama, zanim ktoś przyjdzie. Wybuch: element explode_on_attack.

/// Kolorowy płaz z płycizn: niegroźny, ucieka przed napastnikiem
/mob/living/basic/axolotl
	name = "aksolotl"
	desc = "Cóż za kolorowy płaz!"
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "axolotl"
	icon_living = "axolotl"
	icon_dead = "axolotl_dead"
	maxHealth = 10
	health = 10
	attack_verb_continuous = "skubie"
	butcher_results = list(/obj/item/food/nugget = 1)
	density = FALSE
	pass_flags = PASSTABLE | PASSGRILLE | PASSMOB
	mob_size = MOB_SIZE_TINY
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	gold_core_spawnable = FRIENDLY_SPAWN
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "delikatnie odsuwa na bok"
	response_harm_continuous = "rozpłaszcza"
	faction = list(FACTION_NEUTRAL)
	unsuitable_atmos_damage = 0
	ai_controller = /datum/ai_controller/basic_controller/woda_passive

/mob/living/basic/axolotl/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)

/// Spokojne zwierzę: łazi, a zaatakowane ucieka
/datum/ai_controller/basic_controller/woda_passive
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

/**
 * Olbrzymi krab: spokojny, dopóki nikt go nie zaczepi. Opancerzony, łapie napastnika w wielkie szczypce i miażdży.
 */
/mob/living/basic/giant_crab
	name = "olbrzymi krab"
	desc = "Gigantyczny skorupiak o niebieskim pancerzu. Jego lewe szczypce są prawie dwa razy większe od prawych."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "bluecrab"
	icon_living = "bluecrab"
	icon_dead = "bluecrab_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_LARGE
	maxHealth = 300
	health = 300
	melee_damage = 15
	melee_attack_cooldown = 2 SECONDS
	obj_damage = 30
	sharpness = IS_SHARP
	attack_verb_continuous = "szczypie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_SMASH
	speak_emote = list("klika")
	response_help_continuous = "klepie"
	response_disarm_continuous = "delikatnie trąca"
	response_harm_continuous = "uderza"
	faction = list("crabs")
	combat_mode = TRUE
	move_force = MOVE_FORCE_STRONG
	move_resist = MOVE_FORCE_STRONG
	pull_force = MOVE_FORCE_STRONG
	unsuitable_atmos_damage = 0
	butcher_results = list(/obj/item/food/meat/rawcrab = 12)
	mob_armor = list("melee" = 30, "bullet" = 50)
	ai_controller = /datum/ai_controller/basic_controller/woda_giant_crab
	/// Chwyt szczypcami
	var/datum/action/cooldown/mob_cooldown/woda_crab_grab/grab
	/// Kogo trzyma w szczypcach
	var/mob/living/carbon/victim
	/// Do kiedy trzyma ofiarę
	var/grab_end_time = 0
	/// Zdrowie przy poprzednim ticku, żeby wykryć obrażenia
	var/last_health
	/// Kiedy ostatnio oberwał
	var/last_hurt_time = 0
	/// Ile czasu bez obrażeń, zanim krab się uspokoi
	var/calm_down_delay = 20 SECONDS
	/// Obrażenia miażdżenia co sekundę trzymania
	var/grab_damage = 6
	/// Szansa, że kolejny atak zaciśnie szczypce mocniej
	var/continue_grab_prob = 35

/mob/living/basic/giant_crab/Initialize(mapload)
	. = ..()
	transform = transform.Scale(1.5, 1.5)
	AddElement(/datum/element/ai_retaliate)
	grab = new(src)
	grab.Grant(src)
	ai_controller?.set_blackboard_key(BB_TARGETED_ACTION, grab)

/mob/living/basic/giant_crab/Destroy()
	release_grab(silent = TRUE)
	QDEL_NULL(grab)
	return ..()

/mob/living/basic/giant_crab/death(gibbed)
	release_grab()
	return ..()

/// Pancerz rani gołą pięść
/mob/living/basic/giant_crab/attack_hand(mob/living/carbon/human/user, list/modifiers)
	. = ..()
	if(!. || !istype(user) || !user.combat_mode || stat == DEAD)
		return
	user.apply_damage(rand(2, 5), BRUTE, (user.active_hand_index % 2) ? BODY_ZONE_L_ARM : BODY_ZONE_R_ARM)
	to_chat(user, span_warning("Ranisz rękę o twardy pancerz [src]!"))

/// Kolejny atak na trzymaną ofiarę może zacisnąć szczypce
/mob/living/basic/giant_crab/melee_attack(atom/target, list/modifiers, ignore_cooldown = FALSE)
	. = ..()
	if(!. || !victim || target != victim || !prob(continue_grab_prob))
		return
	grab_damage++
	grab_end_time = max(grab_end_time, world.time) + 1 SECONDS
	victim.Immobilize(1 SECONDS)
	visible_message(span_danger("[src] zaciska szczypce na [victim]!"))

/mob/living/basic/giant_crab/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat == DEAD)
		return
	process_grab(delta_time)
	if(health < last_health)
		last_hurt_time = world.time
	last_health = health
	// Zdrowy krab traci zainteresowanie napastnikami, gdy przez chwilę nikt go nie rani (nie w środku walki)
	if(health > maxHealth / 1.5 && world.time > last_hurt_time + calm_down_delay && length(ai_controller?.blackboard[BB_BASIC_MOB_RETALIATE_LIST]) && DT_PROB(10, delta_time))
		calm_down()

/// Miażdży trzymaną ofiarę albo ją puszcza
/mob/living/basic/giant_crab/proc/process_grab(delta_time = SSMOBS_DT)
	if(!victim)
		return
	if(QDELETED(victim) || victim.stat >= UNCONSCIOUS || !Adjacent(victim) || world.time > grab_end_time || stat != CONSCIOUS)
		release_grab()
		return
	visible_message(span_danger("[src] [pick("szarpie", "ściska", "miażdży")] [victim] w szczypcach!"))
	victim.apply_damage(grab_damage * delta_time, BRUTE, BODY_ZONE_CHEST)

/// Łapie ofiarę w szczypce
/mob/living/basic/giant_crab/proc/grab_victim(mob/living/carbon/target)
	if(victim || !istype(target) || target.stat >= UNCONSCIOUS || !Adjacent(target))
		return FALSE
	victim = target
	RegisterSignal(victim, COMSIG_PARENT_QDELETING, PROC_REF(on_victim_deleted))
	grab_end_time = world.time + 2 SECONDS
	victim.Knockdown(2 SECONDS)
	victim.Immobilize(2 SECONDS)
	visible_message(span_danger("[src] łapie [victim] w potężne szczypce!"))
	log_combat(src, victim, "grabbed with pincers")
	return TRUE

/mob/living/basic/giant_crab/proc/on_victim_deleted(datum/source)
	SIGNAL_HANDLER
	release_grab(silent = TRUE)

/// Puszcza ofiarę
/mob/living/basic/giant_crab/proc/release_grab(silent = FALSE)
	if(!victim)
		return
	if(!silent)
		visible_message(span_notice("[src] wypuszcza [victim] ze szczypiec!"))
	UnregisterSignal(victim, COMSIG_PARENT_QDELETING)
	victim = null
	grab_damage = initial(grab_damage)

/// Opuszcza szczypce: puszcza ofiarę i zapomina o napastnikach
/mob/living/basic/giant_crab/proc/calm_down()
	release_grab()
	ai_controller?.clear_blackboard_key(BB_BASIC_MOB_RETALIATE_LIST)
	ai_controller?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	visible_message(span_notice("[src] opuszcza szczypce."))

/// Chwyt szczypcami: obezwładnia sąsiada i miażdży go przez chwilę
/datum/action/cooldown/mob_cooldown/woda_crab_grab
	name = "Chwyt szczypcami"
	desc = "Łapie sąsiada w szczypce i miażdży go, póki się nie wyrwie."
	icon_icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	button_icon_state = "bluecrab"
	cooldown_time = 2 MINUTES
	shared_cooldown = NONE

/datum/action/cooldown/mob_cooldown/woda_crab_grab/Activate(atom/target)
	var/mob/living/basic/giant_crab/crab = owner
	if(!istype(crab) || !iscarbon(target))
		return FALSE
	if(!crab.grab_victim(target))
		owner.balloon_alert(owner, "za daleko!")
		return FALSE
	StartCooldown()
	return TRUE

/datum/ai_controller/basic_controller/woda_giant_crab
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk/less_walking
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/targeted_mob_ability/woda_adjacent,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/crab,
	)

/// Zdolność tylko na cel tuż obok
/datum/ai_planning_subtree/targeted_mob_ability/woda_adjacent
	finish_planning = FALSE

/datum/ai_planning_subtree/targeted_mob_ability/woda_adjacent/additional_ability_checks(datum/ai_controller/controller, datum/action/cooldown/using_action)
	var/atom/target = controller.blackboard[target_key]
	return iscarbon(target) && controller.pawn.Adjacent(target)

/**
 * Karcynus: mały krab, podobno z kamienia i gwiezdnego światła. Słabe ciosy się od niego odbijają.
 */
/mob/living/basic/crab/carcinus
	name = "karcynus"
	real_name = "karcynus"
	desc = "Mały krab, podobno zrobiony z kamienia i gwiezdnego światła."
	icon_state = "evilcrab"
	icon_living = "evilcrab"
	icon_dead = "evilcrab_dead"
	color = "#b9c6ff"
	maxHealth = 200
	health = 200
	melee_damage = 15
	can_be_held = FALSE
	density = FALSE
	combat_mode = TRUE
	faction = list("crabs")
	gold_core_spawnable = NO_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/woda_retaliate

/mob/living/basic/crab/carcinus/Initialize(mapload)
	. = ..()
	// Próg działa na broń i na ataki zwierząt (sama zmienna force_threshold blokuje tylko te drugie)
	AddElement(/datum/element/damage_threshold, 9)

/// Zwierzę, które oddaje temu, kto je zaatakował
/datum/ai_controller/basic_controller/woda_retaliate
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/// Śmieciowa żaba: wściekła, rzuca się na każdego
/mob/living/basic/frog/crazy
	name = "śmieciowa żaba"
	real_name = "śmieciowa żaba"
	desc = "Wydaje się trochę wściekła."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "frog_trash"
	icon_living = "frog_trash"
	icon_dead = "frog_trash_dead"
	maxHealth = 25
	health = 25
	melee_damage = 10
	obj_damage = 20
	combat_mode = TRUE
	can_be_rare = FALSE
	ai_controller = /datum/ai_controller/basic_controller/frog/trash

/// Szalona żaba: rzadka odmiana śmieciowej, jad z grzybków halucynogennych
/mob/living/basic/frog/crazy/rare
	name = "szalona żaba"
	real_name = "szalona żaba"
	desc = "Aż skacze ze złości."
	icon_state = "rare_frog_trash"
	icon_living = "rare_frog_trash"
	icon_dead = "rare_frog_trash_dead"
	gold_core_spawnable = NO_SPAWN
	butcher_results = list(/obj/item/food/nugget = 5)
	poison_type = /datum/reagent/drug/mushroomhallucinogen

/// Żaba samobójca: rzuca się na cel i wybucha, a i tak żyje tylko chwilę
/mob/living/basic/frog/suicide
	name = "żaba samobójca"
	real_name = "żaba samobójca"
	desc = "Napędza ją czysta siła woli."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "frog_trash"
	icon_living = "frog_trash"
	icon_dead = "frog_trash_dead"
	maxHealth = 5
	health = 5
	combat_mode = TRUE
	can_be_rare = FALSE
	gold_core_spawnable = NO_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/frog/trash
	/// Ile żyje od wypatrzenia ofiary
	var/existence_period = 15 SECONDS
	/// Odliczanie do śmierci
	var/death_timer

/mob/living/basic/frog/suicide/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/explode_on_attack)

/mob/living/basic/frog/suicide/Destroy()
	if(death_timer)
		deltimer(death_timer)
		death_timer = null
	return ..()

/mob/living/basic/frog/suicide/Life(delta_time = SSMOBS_DT, times_fired)
	. = ..()
	if(stat != DEAD && !death_timer && ai_controller?.blackboard_key_exists(BB_BASIC_MOB_CURRENT_TARGET))
		start_countdown()

/// Od teraz żaba ma tylko kilkanaście sekund życia
/mob/living/basic/frog/suicide/proc/start_countdown()
	if(death_timer)
		return
	death_timer = addtimer(CALLBACK(src, PROC_REF(expire)), existence_period, TIMER_STOPPABLE)

/mob/living/basic/frog/suicide/proc/expire()
	death_timer = null
	if(!QDELETED(src) && stat != DEAD)
		death()

/// Wściekła żaba: atakuje każdego, kogo zobaczy
/datum/ai_controller/basic_controller/frog/trash
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/attack_obstacle_in_path,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/frog,
	)

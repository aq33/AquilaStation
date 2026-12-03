// AQUILA: jungle planet beasts, ported from Baystation12 and Polaris (AGPLv3) on our basic mobs (moby_03_plan_portu).
// - diyaab: Bay code/modules/mob/living/simple_animal/hostile/retaliate/exoplanet.dm (hit and step away after a bite) and Polaris
//   code/modules/mob/living/simple_mob/subtypes/animal/sif/diyaab.dm (retaliate/cooperative: the whole pack goes for whoever hurt
//   one of them; shearing with wirecutters);
// - shantak, shantak-alt: Bay exoplanet.dm and Polaris sif/shantak.dm (territorial, 6-14 damage with armour penetration 5, a mane
//   that soaks some of a blow);
// - przywódca shantaków: Polaris sif/shantak.dm /leader/autofollow ("Rally Pack" verb; here a mob ability the AI uses by itself),
//   bigger and tougher, with the herd_leader aura of the fauna framework (Bay/Polaris have no aura: our addition from the plan).
// Sprites: Bay icons/mob/simple_animal/animal.dmi (CC BY-SA 3.0), copied to aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi.
// Changes against the originals:
// - no hunger of Bay's beasts (corpse eating, hostility above 500 hunger): our fauna has no hunger;
// - shearing takes 10 s instead of Polaris' 30 s and gives cotton wool (we have no diyaab cloth);
// - the shantak's armour_soak 5 is 10% melee armour (our mob_armor is in percent);
// - "Name Alien Species" of Bay's exoplanets is not ported (our planets have no species list).

/// Key of the pack leader a shantak follows
#define BB_DZUNGLA_HERD_LEADER "BB_dzungla_herd_leader"

/// Small fluffy pack animal: the pack swarms whoever hurts one of them
/mob/living/basic/diyaab
	name = "diyaab"
	desc = "Małe zwierzę stadne. Choć wszystkożerne, czasem poluje na mięso."
	icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	icon_state = "diyaab"
	icon_living = "diyaab"
	icon_dead = "diyaab_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_SMALL
	maxHealth = 25
	health = 25
	speed = 0
	melee_damage = 4
	melee_attack_cooldown = 1 SECONDS
	sharpness = SHARP_POINTY
	attack_verb_continuous = "rozdrapuje"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("warczy")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "kopie"
	faction = list("diyaab")
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	butcher_results = list(/obj/item/food/meat/slab = 1)
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/diyaab
	/// Was the wool cut and has not grown back yet
	var/sheared = FALSE
	/// How long the wool grows back
	var/wool_regrow_time = 10 MINUTES

/mob/living/basic/diyaab/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	AddElement(/datum/element/ai_flee_while_injured, 0.8, 0.3)
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(after_bite))

/// Bay: after a bite the diyaab hops to a random side and faces its prey again
/mob/living/basic/diyaab/proc/after_bite(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || client || stat != CONSCIOUS || !Adjacent(target))
		return
	INVOKE_ASYNC(src, PROC_REF(hop_away), target)

/mob/living/basic/diyaab/proc/hop_away(atom/target)
	var/turf/destination = get_step(src, pick(GLOB.alldirs))
	if(destination)
		Move(destination, get_dir(src, destination))
	if(!QDELETED(target))
		face_atom(target)

/mob/living/basic/diyaab/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour != TOOL_WIRECUTTER || user.combat_mode)
		return ..()
	if(stat == DEAD)
		return ..()
	if(sheared)
		to_chat(user, span_warning("Diyaab nie ma jeszcze dość sierści."))
		return TRUE
	user.visible_message("[user] zaczyna strzyc [src] za pomocą [I].", span_notice("Zaczynasz strzyc [src] za pomocą [I]..."))
	if(!do_after(user, 10 SECONDS, target = src) || sheared || stat == DEAD)
		return TRUE
	shear(user, I)
	return TRUE

/// Cuts off the dense wool; it grows back later
/mob/living/basic/diyaab/proc/shear(mob/living/user, obj/item/tool)
	if(user)
		user.visible_message("[user] strzyże gęstą sierść z [src].", span_notice("Strzyżesz gęstą sierść z [src]."))
	playsound(src, 'sound/items/wirecutter.ogg', 30, TRUE)
	sheared = TRUE
	new /obj/item/stack/sheet/cotton/wool(drop_location(), 3)
	addtimer(VARSET_CALLBACK(src, sheared, FALSE), wool_regrow_time)

/datum/ai_controller/basic_controller/diyaab
	blackboard = list(
		BB_BASIC_MOB_STOP_FLEEING = TRUE,
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/call_reinforcements,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/diyaab,
	)

/datum/ai_planning_subtree/random_speech/diyaab
	speech_chance = 2
	speak = list("Ałrr?", "Aołrl!", "Łorrl.")
	emote_see = list("ostrożnie węszy w powietrzu.", "rozgląda się.")
	emote_hear = list("posapuje.")

/// Pig-like beast with a glittering mane, fiercely territorial
/mob/living/basic/shantak
	name = "shantak"
	desc = "Świniopodobne stworzenie z jaskrawą, opalizującą grzywą, która skrzy się, jakby świeciła od środka. Nie daj się jednak zwieść jego urodzie."
	icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	icon_state = "shantak"
	icon_living = "shantak"
	icon_dead = "shantak_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_LARGE
	maxHealth = 75
	health = 75
	speed = 2
	melee_damage = 10
	melee_attack_cooldown = 1 SECONDS
	armour_penetration = 5
	sharpness = SHARP_EDGED
	attack_verb_continuous = "rozdziera"
	attack_sound = 'sound/weapons/bladeslice.ogg'
	attack_vis_effect = ATTACK_EFFECT_CLAW
	mob_armor = list("melee" = 10)
	speak_emote = list("chrząka")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "kopie"
	faction = list("shantak")
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	butcher_results = list(/obj/item/food/meat/slab = 3)
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/shantak

/mob/living/basic/shantak/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)

/// The other shantak breed, with a long mane
/mob/living/basic/shantak/alt
	desc = "Świniopodobne stworzenie z długą, wdzięczną grzywą. Nie daj się zwieść jego urodzie."
	icon_state = "shantak-alt"
	icon_living = "shantak-alt"
	icon_dead = "shantak-alt_dead"

/// Pack leader: bigger, rallies the shantaks around it and keeps them on their feet
/mob/living/basic/shantak/leader
	name = "przywódca shantaków"
	desc = "Świniopodobne stworzenie z jaskrawą, opalizującą grzywą, która skrzy się, jakby świeciła od środka. Ten jest większy od pozostałych i ma w sobie coś władczego."
	maxHealth = 125
	health = 125
	melee_damage = 13
	butcher_results = list(/obj/item/food/meat/slab = 5)
	ai_controller = /datum/ai_controller/basic_controller/shantak/leader
	/// Rally Pack
	var/datum/action/cooldown/mob_cooldown/dzungla_rally_pack/rally

/mob/living/basic/shantak/leader/Initialize(mapload)
	. = ..()
	transform = transform.Scale(1.5, 1.5)
	transform = transform.Translate(0, 8)
	AddElement(/datum/element/herd_leader, 5, 1)
	rally = new(src)
	rally.Grant(src)
	ai_controller.set_blackboard_key(BB_GENERIC_ACTION, rally)
	// Polaris autofollow: the pack around the spawn follows the leader at once (after the pack itself spawned)
	addtimer(CALLBACK(rally, TYPE_PROC_REF(/datum/action/cooldown/mob_cooldown/dzungla_rally_pack, rally_pack)), 1 SECONDS)

/mob/living/basic/shantak/leader/Destroy()
	QDEL_NULL(rally)
	return ..()

/// Polaris "Rally Pack": shantaks of our faction in earshot follow the leader
/datum/action/cooldown/mob_cooldown/dzungla_rally_pack
	name = "Zbierz stado"
	desc = "Przywołuje shantaki z okolicy, żeby podążały za przywódcą."
	icon_icon = 'aquila/icons/planets/fauna/dzungla/dzungla_fauna.dmi'
	button_icon_state = "shantak"
	cooldown_time = 30 SECONDS
	shared_cooldown = NONE
	click_to_activate = FALSE

/datum/action/cooldown/mob_cooldown/dzungla_rally_pack/Activate(atom/target)
	var/mob/living/living_owner = owner
	if(!istype(living_owner) || living_owner.stat != CONSCIOUS)
		return FALSE
	if(!rally_pack())
		StartCooldown(10 SECONDS)
		return FALSE
	owner.visible_message(span_warning("[owner] wydaje donośny, dźwięczny ryk!"))
	StartCooldown()
	return TRUE

/// Makes every shantak in earshot follow the owner; returns how many joined
/datum/action/cooldown/mob_cooldown/dzungla_rally_pack/proc/rally_pack()
	. = 0
	var/mob/living/living_owner = owner
	if(QDELETED(living_owner) || living_owner.stat == DEAD)
		return
	for(var/mob/living/basic/shantak/member in hearers(7, living_owner))
		if(member == living_owner || istype(member, /mob/living/basic/shantak/leader) || member.stat == DEAD || !member.ai_controller)
			continue
		if(!living_owner.faction_check_mob(member))
			continue
		if(member.ai_controller.blackboard[BB_DZUNGLA_HERD_LEADER] == living_owner)
			continue
		member.ai_controller.set_blackboard_key(BB_DZUNGLA_HERD_LEADER, living_owner)
		.++

/datum/ai_controller/basic_controller/shantak
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/dzungla_follow_leader,
		/datum/ai_planning_subtree/random_speech/shantak,
	)

/datum/ai_controller/basic_controller/shantak/leader
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/use_mob_ability,
		/datum/ai_planning_subtree/random_speech/shantak,
	)

/datum/ai_planning_subtree/random_speech/shantak
	speech_chance = 1
	speak = list("Szuhn.", "Szrunnf?", "Szunpf.")
	emote_see = list("drapie ziemię.", "potrząsa grzywą.", "cicho pobrzękuje przy każdym ruchu.")

/// Without a fight of its own, a pack member keeps close to its leader (Polaris set_follow())
/datum/ai_planning_subtree/dzungla_follow_leader

/datum/ai_planning_subtree/dzungla_follow_leader/SelectBehaviors(datum/ai_controller/controller, delta_time)
	if(controller.blackboard_key_exists(BB_BASIC_MOB_CURRENT_TARGET))
		return
	var/mob/living/leader = controller.blackboard[BB_DZUNGLA_HERD_LEADER]
	if(QDELETED(leader) || leader.stat == DEAD)
		if(controller.blackboard_key_exists(BB_DZUNGLA_HERD_LEADER))
			controller.clear_blackboard_key(BB_DZUNGLA_HERD_LEADER)
		return
	var/atom/pawn = controller.pawn
	if(get_dist(pawn, leader) <= 2)
		return
	if(get_dist(pawn, leader) > 12 || leader.z != pawn.z)
		controller.clear_blackboard_key(BB_DZUNGLA_HERD_LEADER)
		return
	// The leader's fight is the pack's fight
	var/atom/leader_target = leader.ai_controller?.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(isliving(leader_target))
		controller.insert_blackboard_key_lazylist(BB_BASIC_MOB_RETALIATE_LIST, leader_target)
	controller.queue_behavior(/datum/ai_behavior/travel_towards/adjacent, BB_DZUNGLA_HERD_LEADER)
	return SUBTREE_RETURN_FINISH_PLANNING

#undef BB_DZUNGLA_HERD_LEADER

// AQUILA - fauna planet, śmietnisko: chory szczur (Goon) i rakowa mysz (SS14).
//
// Chory szczur: port Goonstation code/modules/antagonists/wraith/critters/plaguerat.dm (/mob/living/critter/wraith/plaguerat/young,
// zdolności z critters/abilities/plaguerat.dm), kod i sprite smallRat z icons/mob/wraith_critters.dmi na CC BY-NC-SA 3.0
// (projekt niekomercyjny), w aquila/icons/planets/fauna/smietnisko/diseased_rat.dmi. Różnice względem Goona:
// - w Goonie to przywołaniec upiora sterowany przez gracza, bez AI; tu dzika fauna z AI wściekłej myszy Goona (atakuje ludzi);
// - ugryzienie spowalnia na 2 s i zaraża grypą przez /datum/element/disease_bite (nie mamy szczurzej dżumy ani reagentu
//   rat_spit; grypa to łagodna choroba z code/datums/diseases);
// - zjadanie brudu (krew, wymiociny) leczy o 3, bez paska 9 s i bez dorastania do zadżumionego szczura i rozdętej masy;
// - bez nory i przywoływania wściekłych myszy (osobny system); po śmierci rozpada się w szczątki jak w Goonie.
//
// Rakowa mysz: port Space Station 14 Resources/Prototypes/Entities/Mobs/NPCs/Rodents/mouse.yml (MobMouseCancer), kod MIT;
// podtyp naszej myszy (aquila/code/modules/mob/living/basic/vermin/mouse.dm) z jej sprite'em barwionym na zielono jak w SS14.
// Różnice: promieniowanie z naszego /datum/element/radioactive (zasięg 1), słabsze światło niż w SS14 (zasięg 2 zamiast 5),
// po śmierci zostaje zielone ciało i arkusz uranu (SS14: uran i mutagen w ciele, arkusz z rzeźni; nasze martwe myszy to
// przedmiot-jedzenie, którego nie da się rozebrać); bez roli ducha (nasza mysz ma swój system).

/// Chory szczur: gryzie, spowalnia i zaraża, zjada brud z podłogi
/mob/living/basic/smietnisko_diseased_rat
	name = "chory szczur"
	desc = "Szczur, który wygląda na chorego."
	icon = 'aquila/icons/planets/fauna/smietnisko/diseased_rat.dmi'
	icon_state = "smallRat"
	icon_living = "smallRat"
	icon_dead = "smallRat"
	basic_mob_flags = DEL_ON_DEATH
	health = 50
	maxHealth = 50
	damage_coeff = list(BRUTE = 1, BURN = 1.2, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	melee_damage = 3
	melee_attack_cooldown = 2 SECONDS
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("piszczy")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "kopie"
	death_message = "rozpada się w obrzydliwą maź!"
	density = FALSE
	mob_size = MOB_SIZE_SMALL
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	pass_flags = PASSTABLE | PASSMOB
	ventcrawler = VENTCRAWLER_ALWAYS
	see_in_dark = 8
	faction = list(FACTION_RAT, FACTION_MAINT_CREATURES, FACTION_HOSTILE)
	gold_core_spawnable = HOSTILE_SPAWN
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 200
	ai_controller = /datum/ai_controller/basic_controller/smietnisko_diseased_rat
	/// Ile leczy zjedzony brud
	var/filth_heal = 3

/mob/living/basic/smietnisko_diseased_rat/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/squeak, list('sound/effects/mousesqueek.ogg' = 1), 50)
	AddElement(/datum/element/disease_bite, /datum/disease/flu, 25)
	var/static/list/death_loot = list(/obj/effect/decal/cleanable/blood/gibs)
	AddElement(/datum/element/death_drops, death_loot)
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(slow_victim))

/// Ugryzienie spowalnia na 2 s (Goon: slowdown po ugryzieniu)
/mob/living/basic/smietnisko_diseased_rat/proc/slow_victim(mob/living/basic/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !isliving(target))
		return
	var/mob/living/victim = target
	if(victim.stat != DEAD)
		victim.apply_status_effect(/datum/status_effect/smietnisko_rat_bite)

/// Zjada brud z podłogi i trochę się leczy
/mob/living/basic/smietnisko_diseased_rat/proc/eat_filth(obj/effect/decal/cleanable/filth)
	if(QDELETED(filth) || stat == DEAD)
		return FALSE
	visible_message(span_warning("[src] zlizuje [filth]."))
	playsound(src, 'sound/items/eatfood.ogg', 30, TRUE)
	qdel(filth)
	adjustBruteLoss(-filth_heal)
	adjustFireLoss(-filth_heal)
	return TRUE

/// Spowolnienie po ugryzieniu chorego szczura
/datum/status_effect/smietnisko_rat_bite
	id = "smietnisko_rat_bite"
	duration = 2 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/smietnisko_rat_bite/on_apply()
	owner.add_movespeed_modifier("smietnisko_rat_bite", TRUE, 0, NONE, TRUE, 1)
	return TRUE

/datum/status_effect/smietnisko_rat_bite/on_remove()
	owner.remove_movespeed_modifier("smietnisko_rat_bite")

/datum/ai_controller/basic_controller/smietnisko_diseased_rat
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_traits = STOP_MOVING_WHEN_PULLED
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/find_and_hunt_target/smietnisko_filth,
	)

/// Brud, który chory szczur zjada
/datum/ai_planning_subtree/find_and_hunt_target/smietnisko_filth
	target_key = BB_CURRENT_HUNTING_TARGET
	hunting_behavior = /datum/ai_behavior/hunt_target/smietnisko_filth
	hunt_targets = list(/obj/effect/decal/cleanable/blood, /obj/effect/decal/cleanable/vomit)
	hunt_range = 4
	hunt_chance = 25

/datum/ai_behavior/hunt_target/smietnisko_filth
	hunt_cooldown = 10 SECONDS

/datum/ai_behavior/hunt_target/smietnisko_filth/target_caught(mob/living/hunter, atom/hunted)
	var/mob/living/basic/smietnisko_diseased_rat/rat = hunter
	if(istype(rat))
		rat.eat_filth(hunted)

/// Rakowa mysz: napromieniowana, świeci na zielono, w zwłokach ma uran
/mob/living/basic/mouse/smietnisko_cancer
	name = "rakowa mysz"
	desc = "Toksyczna. Pisk!"
	color = "#90EE90"
	maxHealth = 10
	health = 10
	damage_coeff = list(BRUTE = 0.7, BURN = 1.25, TOX = 0, CLONE = 1, STAMINA = 0, OXY = 1)
	gold_core_spawnable = NO_SPAWN
	light_range = 2
	light_power = 1
	light_color = "#90EE90"

/mob/living/basic/mouse/smietnisko_cancer/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_RADIMMUNE, INNATE_TRAIT)
	AddElement(/datum/element/radioactive, 1)
	var/static/list/death_loot = list(/obj/item/stack/sheet/mineral/uranium)
	AddElement(/datum/element/death_drops, death_loot)

/mob/living/basic/mouse/smietnisko_cancer/death(gibbed, toast)
	var/turf/place = get_turf(src)
	var/list/old_corpses = list()
	if(place)
		for(var/obj/item/food/deadmouse/corpse in place)
			old_corpses += corpse
	. = ..()
	if(!place)
		return
	for(var/obj/item/food/deadmouse/corpse in place)
		if(corpse in old_corpses)
			continue
		corpse.add_atom_colour("#90EE90", FIXED_COLOUR_PRIORITY)
		corpse.name = "martwa rakowa mysz"

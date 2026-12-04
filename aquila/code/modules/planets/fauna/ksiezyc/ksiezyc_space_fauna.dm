// AQUILA - fauna planet, księżyc i asteroidy: kosmiczne nietoperze, kleszcz, szczupak, osa i pszczoła księżycowa.
//
// Rój kosmicznych nietoperzy: port Baystation12 code/modules/mob/living/simple_animal/hostile/bat.dm (scarybat) i Polarisa
// subtypes/animal/space/bats.dm, kod AGPLv3; podtyp naszego nietoperza z jego sprite'em (Bay ma ten sam stan „bat”).
// Odskok po ciosie (melee/evasive) przez /datum/element/hit_dodge, przestraszenie ofiary 15% (Bay Stun(1), tu 1 s).
//
// Kosmiczny kleszcz: port Space Station 14 Resources/Prototypes/Entities/Mobs/NPCs/spacetick.yml (MobTick), kod MIT;
// sprite Mobs/Aliens/Xenos/spacetick.rsi (CC BY-SA 3.0, EmoGarbage) w aquila/icons/planets/fauna/ksiezyc/space_tick.dmi.
// HP 15 jak w DeltaV (SS14: 5), ugryzienie wstrzykuje 5 j. toksyny przez każde ubranie jak MeleeChemicalInjector, w roju.
//
// Kosmiczny szczupak: port Baystation12 code/modules/mob/living/simple_animal/hostile/space_pike.dm, kod AGPLv3; sprite Bay
// icons/mob/simple_animal/space_pike.dmi (CC BY-SA 3.0) w aquila/icons/planets/fauna/ksiezyc/space_pike.dmi. Podtyp naszego
// karpia bez koloru, bez szczeliny (teleportu) i bez regeneracji; atakuje też karpie (attack_same). Łup zmniejszony
// z 10 mięs do 4 filetów (Bay daje też chrząstkę i skórę, których nie mamy).
//
// Kosmiczna osa: port Goonstation code/mob/living/critter/small_animal/small_animal.dm (/wasp) i żądła
// code/datums/abilities/critter/small_animal.dm, kod i sprite (icons/misc/critter.dmi „wasp”) na CC BY-NC-SA 3.0, w
// aquila/icons/planets/fauna/ksiezyc/space_wasp.dmi. Żądło co 5 s: 12 j. histaminy i 2 j. toksyny (dwa elementy venomous).
// Bez trucizny w zwłokach (nasze zwłoki basic moba nie trafiają do jedzenia) i bez frakcji botaników.
//
// Pszczoła księżycowa: port Goonstation code/mob/living/critter/bee.dm (/bee/moon) z zachowaniem z code/obj/critter/bee.dm
// (/obj/critter/domestic_bee/moon), kod i sprite (icons/misc/bee.dmi „petbee-wings”, „petbee-dead”) na CC BY-NC-SA 3.0, w
// aquila/icons/planets/fauna/ksiezyc/moon_bee.dmi. Łagodna, oddaje razem z rojem; licznik przytuleń (10 i 25: bekanie,
// 100: wypluwa plaster miodu zamiast klucza księżycowego, bo nie mamy strefy Luny). Bez zapylania tacek (na księżycu ich
// nie ma), strzyżenia wełny pszczelej, karmienia nektarem, „mamy” i emaga.

/// Rój kosmicznych nietoperzy
/mob/living/basic/bat/ksiezyc_swarm
	name = "rój kosmicznych nietoperzy"
	desc = "Rój uroczych małych nietoperzy-krwiopijców, które wyglądają na mocno zdenerwowane."
	maxHealth = 20
	health = 20
	melee_damage = 10
	melee_attack_cooldown = 2 SECONDS
	faction = list("scarybat")
	gold_core_spawnable = HOSTILE_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_hostile
	/// Szansa na przestraszenie ofiary
	var/scare_chance = 15

/mob/living/basic/bat/ksiezyc_swarm/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/hit_dodge, 30)
	AddComponent(/datum/component/aggro_emote, living_only = TRUE, emote_list = string_list(list("trzepocze skrzydłami")), emote_chance = 20)
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(scare_victim))

/// Czasem ofiara zamiera z przerażenia
/mob/living/basic/bat/ksiezyc_swarm/proc/scare_victim(mob/living/basic/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !isliving(target) || !prob(scare_chance))
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD)
		return
	victim.Stun(1 SECONDS)
	victim.visible_message(span_danger("[src] straszy [victim]!"), span_userdanger("[src] cię straszy!"))

/// Kosmiczny kleszcz
/mob/living/basic/ksiezyc_space_tick
	name = "kosmiczny kleszcz"
	desc = "To kosmiczny kleszcz, uważaj na jego paskudne ugryzienie. Według CentComu 90 procent amputacji nóg w zaopatrzeniu to skutek ugryzień kosmicznych kleszczy."
	icon = 'aquila/icons/planets/fauna/ksiezyc/space_tick.dmi'
	icon_state = "alive"
	icon_living = "alive"
	icon_dead = "dead"
	health = 15
	maxHealth = 15
	melee_damage = 2
	melee_attack_cooldown = 1 SECONDS
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speed = 0
	density = FALSE
	mob_size = MOB_SIZE_TINY
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	pass_flags = PASSTABLE | PASSMOB
	faction = list(FACTION_HOSTILE)
	butcher_results = list(/obj/item/food/meat/slab/xeno = 1)
	speak_emote = list("syczy")
	spacewalk = TRUE
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	gold_core_spawnable = HOSTILE_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_hostile

/mob/living/basic/ksiezyc_space_tick/Initialize(mapload)
	. = ..()
	transform = transform.Scale(0.8)
	AddElement(/datum/element/venomous, /datum/reagent/toxin, 5, TRUE)
	AddComponent(/datum/component/swarming)

/// Kosmiczny szczupak: większy i bardziej rozzłoszczony kuzyn kosmicznego karpia
/mob/living/basic/carp/ksiezyc_pike
	name = "kosmiczny szczupak"
	desc = "Większy i bardziej rozzłoszczony kuzyn kosmicznego karpia."
	icon = 'aquila/icons/planets/fauna/ksiezyc/space_pike.dmi'
	icon_state = "pike"
	icon_living = "pike"
	icon_dead = "pike_dead"
	icon_gib = null
	pixel_x = -16
	base_pixel_x = -16
	random_color = FALSE
	cowardly = TRUE
	regeneration_per_second = 0
	health = 150
	maxHealth = 150
	melee_damage = 25
	obj_damage = 55
	speed = 0.5
	mob_size = MOB_SIZE_LARGE
	faction = list()
	butcher_results = list(/obj/item/food/fishmeat/carp = 4)
	playable = FALSE
	discovery_points = 500
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_pike

/mob/living/basic/carp/ksiezyc_pike/Initialize(mapload)
	. = ..()
	// Szczupak nie otwiera szczelin jak karp
	QDEL_NULL(teleport)

/mob/living/basic/carp/ksiezyc_pike/ranged_secondary_attack(atom/atom_target, modifiers)
	return

/// Kosmiczna osa
/mob/living/basic/ksiezyc_space_wasp
	name = "kosmiczna osa"
	desc = "Osa. W kosmosie."
	icon = 'aquila/icons/planets/fauna/ksiezyc/space_wasp.dmi'
	icon_state = "wasp"
	icon_living = "wasp"
	icon_dead = "wasp-dead"
	health = 10
	maxHealth = 10
	melee_damage = 2
	melee_attack_cooldown = 5 SECONDS
	attack_verb_continuous = "żądli"
	attack_sound = 'sound/weapons/bladeslice.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	density = FALSE
	mob_size = MOB_SIZE_TINY
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	pass_flags = PASSTABLE
	faction = list(FACTION_HOSTILE)
	speak_emote = list("bzyczy")
	spacewalk = TRUE
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	gold_core_spawnable = HOSTILE_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_wasp

/mob/living/basic/ksiezyc_space_wasp/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_flying)
	AddElement(/datum/element/ai_retaliate)
	AddElement(/datum/element/venomous, /datum/reagent/toxin/histamine, 12)
	AddElement(/datum/element/venomous, /datum/reagent/toxin, 2)

/// Pszczoła księżycowa
/mob/living/basic/ksiezyc_moon_bee
	name = "pszczoła księżycowa"
	desc = "Pszczoła księżycowa. Jak zwykła kosmiczna pszczoła, ale ma w oczach dziwny błysk..."
	icon = 'aquila/icons/planets/fauna/ksiezyc/moon_bee.dmi'
	icon_state = "petbee-wings"
	icon_living = "petbee-wings"
	icon_dead = "petbee-dead"
	health = 50
	maxHealth = 50
	damage_coeff = list(BRUTE = 0.8, BURN = 0.5, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	melee_damage = 4
	melee_attack_cooldown = 3 SECONDS
	attack_verb_continuous = "żądli"
	attack_sound = 'sound/weapons/bladeslice.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	density = FALSE
	mob_size = MOB_SIZE_SMALL
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	pass_flags = PASSTABLE
	faction = list("moon_bee")
	response_help_continuous = "przytula"
	speak_emote = list("bzyczy")
	spacewalk = TRUE
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	gold_core_spawnable = FRIENDLY_SPAWN
	butcher_results = list(/obj/item/food/meat/slab/xeno = 2)
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_moon_bee
	/// Ile razy ktoś ją przytulił
	var/hugs = 0
	/// Czy już wypluła plaster miodu
	var/gave_honey = FALSE

/mob/living/basic/ksiezyc_moon_bee/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/simple_flying)
	AddElement(/datum/element/ai_retaliate)
	AddElement(/datum/element/venomous, /datum/reagent/toxin/histamine, 5)
	AddElement(/datum/element/venomous, /datum/reagent/toxin, 4)

/mob/living/basic/ksiezyc_moon_bee/attack_hand(mob/living/carbon/human/user, list/modifiers)
	. = ..()
	if(stat != CONSCIOUS || user.combat_mode || LAZYACCESS(modifiers, RIGHT_CLICK))
		return
	get_hugged(user)

/// Przytulenie: pszczoła bzyczy, z czasem beka, a po setnym wypluwa plaster miodu
/mob/living/basic/ksiezyc_moon_bee/proc/get_hugged(mob/living/user)
	hugs++
	if(prob(15))
		manual_emote("bzyczy radośnie.")
		playsound(src, 'sound/creatures/bee.ogg', 30, TRUE)
	switch(hugs)
		if(10)
			visible_message(span_notice("[src] beka! Pachnie woskiem pszczelim."))
		if(25)
			visible_message(span_notice("[src] beka! Pachnie... miedzią?"))
		if(100)
			if(!gave_honey)
				gave_honey = TRUE
				visible_message(span_notice("[src] wypluwa coś lepkiego!"))
				playsound(src, 'sound/effects/splat.ogg', 30, TRUE)
				new /obj/item/reagent_containers/honeycomb(drop_location())

/// Zwykła wroga fauna: szuka celu i gryzie
/datum/ai_controller/basic_controller/ksiezyc_hostile
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/datum/ai_controller/basic_controller/ksiezyc_pike
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/attack_obstacle_in_path,
	)

/// Osa atakuje każdego spoza frakcji i oddaje do śmierci
/datum/ai_controller/basic_controller/ksiezyc_wasp
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/ksiezyc_wasp,
	)

/datum/ai_planning_subtree/random_speech/ksiezyc_wasp
	speech_chance = 5
	emote_hear = list("bzyczy.", "bzyczy groźnie.")
	sound = list('sound/creatures/bee.ogg')

/// Pszczoła księżycowa: łagodna, ale cały rój oddaje napastnikowi
/datum/ai_controller/basic_controller/ksiezyc_moon_bee
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_traits = PASSIVE_AI_FLAGS
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk/less_walking
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/call_reinforcements,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/ksiezyc_moon_bee,
	)

/datum/ai_planning_subtree/random_speech/ksiezyc_moon_bee
	speech_chance = 2
	emote_hear = list("bzyczy.")
	emote_see = list("tańczy w kółko.", "brzęczy skrzydełkami.")
	sound = list('sound/creatures/bee.ogg')

// AQUILA - fauna planet, grupa woda: foki arktyczne i mors.
// Port z Goonstation: code/mob/living/critter/seals.dm i code/mob/living/critter/ai/seals.dm (Copyright (C) 2025 Bartimeus,
// (C) 2010-2025 Goonstation Contributors, 35 Below Project, CC BY-NC-SA 3.0 US) oraz mors z
// code/mob/living/critter/small_animal/small_animal.dm (Goonstation, CC BY-NC-SA 3.0). Kod napisany od nowa na basic mobach.
// Sprite'y Goon icons/misc/critter.dmi (seal, sealadult, walrus), dźwięki Goon sound/voice/animal/sealegg.ogg i sealgroan.ogg
// (CC BY-NC-SA 3.0, projekt niekomercyjny).
// Zmiany względem Goona:
// - zdrowie w jednej puli zamiast osobnych brute/burn: foczka 30, foka 60 przy połowie obrażeń (jak 120), matriarchini 100
//   przy 0,4 obrażeń (jak 250), mors 30 przy połowie obrażeń (jak 60);
// - wołanie pomocy (krzywdzona albo ciągnięta foka) wypełnia listę odwetu dorosłych fok i morsów w zasięgu 7 (Goon: priorytetowe
//   zadanie ataku; mors bronił fok w starym kodzie fok-maskotek), śmierć foki odpycha inne foki krok od trupa;
// - foczka po 20 minutach dorasta w fokę (growth_and_differentiation); w Goonie stadia są osobnymi typami bez dorastania;
// - bez świątecznej radości (christmas cheer) i odczynnika "hugs" przy przytuleniu.

/**
 * Foka: dorosła, trzyma się matriarchini stada i broni młodych.
 */
/mob/living/basic/seal
	name = "foka"
	desc = "Ten gatunek dobrze radzi sobie tam, gdzie brakuje dużych zbiorników płynnej wody."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda_goon.dmi'
	icon_state = "sealadult"
	icon_living = "sealadult"
	icon_dead = "sealadult_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 60
	health = 60
	damage_coeff = list(BRUTE = 0.5, BURN = 0.5, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	melee_damage = 3
	melee_attack_cooldown = 1.5 SECONDS
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("pochrząkuje", "ryczy")
	response_help_continuous = "głaszcze"
	response_disarm_continuous = "delikatnie trąca"
	response_harm_continuous = "uderza"
	death_message = "wydaje ostatni, słaby pomruk i pada."
	faction = list("seals")
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 150
	gold_core_spawnable = FRIENDLY_SPAWN
	butcher_results = list(/obj/item/food/meat/slab/seal = 3, /obj/item/stack/sheet/animalhide/generic = 4)
	ai_controller = /datum/ai_controller/basic_controller/woda_seal
	/// Odgłos foki
	var/seal_sound = 'aquila/sound/planets/fauna/woda/sealgroan.ogg'
	/// Czy foka broni innych fok (dorosłe i matriarchini)
	var/defends_herd = TRUE

/mob/living/basic/seal/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	AddElement(/datum/element/pet_bonus, "grucha.")
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_attacked))

/mob/living/basic/seal/Moved(atom/OldLoc, Dir, Forced = FALSE)
	. = ..()
	if(stat == CONSCIOUS && prob(5))
		playsound(src, seal_sound, 50, TRUE)

/mob/living/basic/seal/proc/on_attacked(datum/source, atom/attacker)
	SIGNAL_HANDLER
	if(stat == DEAD || !ismob(attacker) || attacker == src)
		return
	call_help(attacker)

/// Ciągnięta foka woła o pomoc
/mob/living/basic/seal/can_be_pulled(user, grab_state, force)
	. = ..()
	if(. && stat == CONSCIOUS && ismob(user) && !client)
		visible_message(span_warning("[src] [pick("jęczy", "skowyczy")]!"))
		call_help(user)

/// Krzyczy, a dorosłe foki i morsy w pobliżu rzucają się na sprawcę
/mob/living/basic/seal/proc/call_help(mob/attacker)
	if(!attacker || faction_check_mob(attacker))
		return
	playsound(src, seal_sound, 60, TRUE)
	for(var/mob/living/basic/defender in view(7, src))
		if(defender == src || defender.stat != CONSCIOUS || !defender.ai_controller)
			continue
		var/is_defender = istype(defender, /mob/living/basic/walrus)
		if(istype(defender, /mob/living/basic/seal))
			var/mob/living/basic/seal/other_seal = defender
			is_defender = other_seal.defends_herd
		if(is_defender)
			defender.ai_controller.insert_blackboard_key_lazylist(BB_BASIC_MOB_RETALIATE_LIST, attacker)

/// Przy śmierci reszta stada jęczy i odsuwa się od trupa
/mob/living/basic/seal/death(gibbed)
	. = ..()
	if(gibbed)
		return
	for(var/mob/living/basic/seal/other_seal in view(7, src))
		if(other_seal == src || other_seal.stat != CONSCIOUS || other_seal.client)
			continue
		other_seal.visible_message(span_notice("[other_seal] [pick("jęczy", "skowyczy")]!"))
		step_away(other_seal, src)

/// Mięso z foki: foki się go boją
/obj/item/food/meat/slab/seal
	name = "mięso foki"
	desc = "Ciemny, tłusty płat mięsa foki."

/// Foka zjada każdą przekąskę podaną poza trybem walki i się leczy; mięso foki ją przeraża
/mob/living/basic/seal/attackby(obj/item/attacking_item, mob/living/user, params)
	if(stat != CONSCIOUS || client || !istype(attacking_item, /obj/item/food) || user.combat_mode)
		return ..()
	if(istype(attacking_item, /obj/item/food/meat/slab/seal))
		visible_message(span_notice("[src] [pick("jęczy", "skowyczy")]!"), null)
		visible_message(span_notice("[src] przestrasza się [attacking_item]!"))
		step_away(src, user)
		return TRUE
	if(prob(5))
		visible_message(span_notice("[src] oddaje [attacking_item] [user], jakby chciała się podzielić!"))
		playsound(src, seal_sound, 50, TRUE)
		return TRUE
	visible_message(span_notice("[src] zjada [attacking_item] z ręki [user]."))
	qdel(attacking_item)
	adjustBruteLoss(-10)
	adjustFireLoss(-10)
	return TRUE

/// Przy głaskaniu czasem przytula w odpowiedzi
/mob/living/basic/seal/attack_hand(mob/living/carbon/human/user, list/modifiers)
	. = ..()
	if(stat != CONSCIOUS || !istype(user) || user.combat_mode || LAZYACCESS(modifiers, RIGHT_CLICK) || !prob(20))
		return
	visible_message(span_notice("[src] przytula [user] w odpowiedzi!"))
	playsound(src, seal_sound, 50, TRUE)

/**
 * Foczka: puszysta i bezbronna, trzyma się dorosłych i ucieka przed napastnikiem. Z czasem dorasta.
 */
/mob/living/basic/seal/pup
	name = "foczka"
	desc = "Puszyste, niewinne, urocze stworzenie, które zwykle trzyma się blisko rodziców. Pomyśleć, że poluje się na nie dla tłuszczu i futra..."
	icon_state = "seal"
	icon_living = "seal"
	icon_dead = "seal_dead"
	mob_size = MOB_SIZE_SMALL
	maxHealth = 30
	health = 30
	damage_coeff = list(BRUTE = 1, BURN = 1, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	melee_damage = 1
	speak_emote = list("świergocze", "szczeka")
	death_message = "wydaje ostatnie, słabe gruchnięcie i pada."
	butcher_results = list(/obj/item/food/meat/slab/seal = 1, /obj/item/stack/sheet/animalhide/generic = 2)
	seal_sound = 'aquila/sound/planets/fauna/woda/sealegg.ogg'
	defends_herd = FALSE
	ai_controller = /datum/ai_controller/basic_controller/woda_seal/pup
	/// Po jakim czasie foczka dorasta
	var/growth_time = 20 MINUTES

/mob/living/basic/seal/pup/Initialize(mapload)
	. = ..()
	ai_controller?.set_blackboard_key(BB_FIND_MOM_TYPES, list(/mob/living/basic/seal))
	ai_controller?.set_blackboard_key(BB_IGNORE_MOM_TYPES, list(/mob/living/basic/seal/pup))
	if(growth_time)
		AddComponent(/datum/component/growth_and_differentiation, growth_time, /mob/living/basic/seal, null, null, null, list(COMSIG_LIVING_DEATH))

/mob/living/basic/seal/pup/death(gibbed)
	. = ..()
	desc = "Martwe ciało [name]. Jak ktoś mógł to zrobić?"

/**
 * Matriarchini fok: największa i najstarsza w stadzie, reszta trzyma się jej.
 */
/mob/living/basic/seal/matriarch
	name = "matriarchini fok"
	desc = "Ta foka jest wyraźnie większa od pozostałych. Po obwisłej skórze i bliznach widać, że przeżyła więcej niż inne."
	mob_size = MOB_SIZE_LARGE
	maxHealth = 100
	health = 100
	damage_coeff = list(BRUTE = 0.4, BURN = 0.4, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	melee_damage = 4
	gold_core_spawnable = NO_SPAWN
	butcher_results = list(/obj/item/food/meat/slab/seal = 4, /obj/item/stack/sheet/animalhide/generic = 6)
	ai_controller = /datum/ai_controller/basic_controller/woda_seal/matriarch

/mob/living/basic/seal/matriarch/Initialize(mapload)
	. = ..()
	transform = transform.Scale(1.25, 1.25)

/// Dorosła foka: trzyma się matriarchini, oddaje napastnikom stada
/datum/ai_controller/basic_controller/woda_seal
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_FIND_MOM_TYPES = list(/mob/living/basic/seal/matriarch),
		BB_PARENT_EMOTE_COOLDOWN = INFINITY,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk/less_walking
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/look_for_adult/woda_seal,
		/datum/ai_planning_subtree/random_speech/woda_seal,
	)

/// Foczka: ucieka przed napastnikiem i trzyma się dorosłej foki
/datum/ai_controller/basic_controller/woda_seal/pup
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_BASIC_MOB_FLEE_DISTANCE = 10,
	)
	ai_traits = PASSIVE_AI_FLAGS
	planning_subtrees = list(
		/datum/ai_planning_subtree/find_nearest_thing_which_attacked_me_to_flee,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/look_for_adult/woda_seal,
		/datum/ai_planning_subtree/random_speech/woda_seal,
	)

/// Matriarchini: zwykła wędrówka i odwet
/datum/ai_controller/basic_controller/woda_seal/matriarch
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/woda_seal,
	)

/// Foki trzymają się stada w luźnej gromadzie (Goon: do 3 pól od rodzica)
/datum/ai_planning_subtree/look_for_adult/woda_seal
	minimum_distance = 3

/datum/ai_planning_subtree/random_speech/woda_seal
	speech_chance = 1
	emote_hear = list("grucha.", "pochrząkuje.")
	emote_see = list("przewraca się na bok.", "macha płetwą.", "wierci się.")

/**
 * Mors: spokojny olbrzym z kłami, staje w obronie fok.
 */
/mob/living/basic/walrus
	name = "mors"
	desc = "Zwykle żyje w ziemskiej Arktyce, ale ten okaz najwyraźniej świetnie radzi sobie z dala od Ziemi."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda_goon.dmi'
	icon_state = "walrus"
	icon_living = "walrus"
	icon_dead = "walrus_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_LARGE
	maxHealth = 30
	health = 30
	damage_coeff = list(BRUTE = 0.5, BURN = 0.5, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	melee_damage = 3
	melee_attack_cooldown = 1.5 SECONDS
	attack_verb_continuous = "dźga kłami"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("pochrząkuje", "ryczy")
	response_help_continuous = "delikatnie klepie"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	death_message = "wydaje ostatni, słaby pomruk i pada."
	faction = list("seals")
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 150
	gold_core_spawnable = FRIENDLY_SPAWN
	butcher_results = list(/obj/item/food/meat/slab = 3, /obj/item/stack/sheet/animalhide/generic = 3)
	ai_controller = /datum/ai_controller/basic_controller/woda_retaliate

/mob/living/basic/walrus/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	AddElement(/datum/element/pet_bonus, "pochrząkuje z zadowoleniem.")

/// Stado fok do list spawnu biomów: matriarchini, 1-3 dorosłe foki, 1-3 foczki i czasem mors
/obj/effect/spawner/woda_seal_herd
	name = "stado fok"
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda_goon.dmi'
	icon_state = "sealadult"

/obj/effect/spawner/woda_seal_herd/Initialize(mapload)
	. = ..()
	var/turf/center = get_turf(src)
	if(!center)
		return INITIALIZE_HINT_QDEL
	var/list/places = list()
	for(var/turf/open/place in range(2, center))
		if(!place.density && !is_water_turf(place) && !is_blocked_turf(place, TRUE))
			places += place
	if(!length(places))
		places += center
	new /mob/living/basic/seal/matriarch(center)
	for(var/i in 1 to rand(1, 3))
		new /mob/living/basic/seal(pick(places))
	for(var/i in 1 to rand(1, 3))
		new /mob/living/basic/seal/pup(pick(places))
	if(prob(30))
		new /mob/living/basic/walrus(pick(places))
	return INITIALIZE_HINT_QDEL

// AQUILA - fauna planet, grupa pustynia: kraby rudne (7 wariantów).
// Port: Space Station 14 Resources/Prototypes/Entities/Mobs/NPCs/elemental.yml (MobOreCrab, MobQuartzCrab, MobIronCrab, MobCoalCrab,
// MobUraniumCrab, MobBananiumCrab, MobSilverCrab, MobGoldCrab), kod SS14 na licencji MIT pisany od nowa na basic mobie.
// Sprite'y: SS14 Resources/Textures/Mobs/Elemental/orecrab.rsi (CC-BY-SA-3.0, „Made by brainfood1183 (github)”).
// Jak w SS14: zwykły wrogi wręcz, bez zwłok; przy śmierci dźwięk tłuczonego szkła i garść rudy swojego rodzaju (losowa ilość);
// kraby uranowy i bananowy są neutralne i atakują dopiero zaatakowane, uranowy promieniuje i świeci na zielono, bananowy jest śliski.
// Różnice: kwarc SS14 to u nas piasek (/obj/item/stack/ore/glass), węgiel to bryła węgla (/obj/item/stack/sheet/mineral/coal);
// prędkości z kafli/s przeliczone na opóźnienie ruchu; poślizg na bananowym krabie przy wejściu na jego pole (krab nie blokuje
// przejścia, jak w SS14, gdzie moby się mijają).

/mob/living/basic/ore_crab
	name = "krab rudny"
	desc = "Krab zbudowany z rudy."
	icon = 'aquila/icons/planets/fauna/pustynia/krab_rudny.dmi'
	icon_state = "iron_crab"
	icon_living = "iron_crab"
	mob_biotypes = list(MOB_INORGANIC)
	mob_size = MOB_SIZE_SMALL
	basic_mob_flags = DEL_ON_DEATH
	maxHealth = 80
	health = 80
	speed = 3
	melee_damage = 5
	melee_attack_cooldown = 1 SECONDS
	attack_verb_continuous = "szczypie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_CLAW
	response_help_continuous = "stuka w"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "kopie"
	speak_emote = list("klekocze")
	faction = list(FACTION_HOSTILE)
	damage_coeff = list(BRUTE = 1, BURN = 1, TOX = 0, CLONE = 0, STAMINA = 0, OXY = 0)
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 1500
	death_message = "rozpada się na kawałki rudy!"
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile
	/// Ruda wysypywana po śmierci
	var/ore_type = /obj/item/stack/ore/iron
	/// Najmniej rudy po śmierci
	var/ore_min = 2
	/// Najwięcej rudy po śmierci
	var/ore_max = 4

/mob/living/basic/ore_crab/death(gibbed)
	var/turf/place = drop_location()
	if(place && ore_type)
		new ore_type(place, rand(ore_min, ore_max))
		playsound(place, 'sound/effects/glassbr1.ogg', 50, TRUE)
	return ..()

/mob/living/basic/ore_crab/quartz
	name = "krab kwarcowy"
	desc = "Krab rudny zbudowany z kwarcu."
	icon_state = "quartz_crab"
	icon_living = "quartz_crab"
	maxHealth = 40
	health = 40
	speed = 2
	melee_damage = 6
	ore_type = /obj/item/stack/ore/glass

/mob/living/basic/ore_crab/iron
	name = "krab żelazny"
	desc = "Krab rudny zbudowany z żelaza."

/mob/living/basic/ore_crab/coal
	name = "krab węglowy"
	desc = "Krab rudny zbudowany z węgla."
	icon_state = "coal_crab"
	icon_living = "coal_crab"
	maxHealth = 100
	health = 100
	speed = 4.5
	melee_damage = 3
	ore_type = /obj/item/stack/sheet/mineral/coal

/mob/living/basic/ore_crab/silver
	name = "krab srebrny"
	desc = "Krab rudny zbudowany ze srebra."
	icon_state = "silver_crab"
	icon_living = "silver_crab"
	maxHealth = 70
	health = 70
	speed = 2
	ore_type = /obj/item/stack/ore/silver
	ore_min = 1
	ore_max = 3

/mob/living/basic/ore_crab/gold
	name = "krab złoty"
	desc = "Krab rudny zbudowany ze złota."
	icon_state = "gold_crab"
	icon_living = "gold_crab"
	maxHealth = 70
	health = 70
	speed = 2
	ore_type = /obj/item/stack/ore/gold
	ore_min = 1
	ore_max = 3

/// Neutralny: atakuje dopiero zaatakowany, promieniuje i świeci
/mob/living/basic/ore_crab/uranium
	name = "krab uranowy"
	desc = "Krab rudny zbudowany z uranu."
	icon_state = "uranium_crab"
	icon_living = "uranium_crab"
	maxHealth = 80
	health = 80
	speed = 2
	melee_damage = 6
	faction = list(FACTION_NEUTRAL)
	light_range = 2
	light_power = 1
	light_color = "#06DF24"
	ore_type = /obj/item/stack/ore/uranium
	ore_min = 1
	ore_max = 3
	ai_controller = /datum/ai_controller/basic_controller/ore_crab_retaliate

/mob/living/basic/ore_crab/uranium/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	AddElement(/datum/element/radioactive, 2, RAD_LIGHT_INSULATION, URANIUM_IRRADIATION_INTENSITY * 0.5)

/// Neutralny i śliski
/mob/living/basic/ore_crab/bananium
	name = "krab bananowy"
	desc = "Krab rudny zbudowany z bananium."
	icon_state = "bananium_crab"
	icon_living = "bananium_crab"
	maxHealth = 30
	health = 30
	speed = 2
	melee_damage = 3
	density = FALSE
	faction = list(FACTION_NEUTRAL)
	ore_type = /obj/item/stack/ore/bananium
	ore_min = 1
	ore_max = 3
	ai_controller = /datum/ai_controller/basic_controller/ore_crab_retaliate

/mob/living/basic/ore_crab/bananium/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/ai_retaliate)
	AddComponent(/datum/component/slippery, 2 SECONDS)

/datum/ai_controller/basic_controller/ore_crab_retaliate
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

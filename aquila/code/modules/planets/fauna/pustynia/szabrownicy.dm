// AQUILA - fauna planet, grupa pustynia: szabrownicy (bandyci z pogranicza).
// Port: Skyrat modular_skyrat/master_files/code/modules/mob/living/simple_animal/hostile/grabbagmob.dm:218-313
// (/mob/living/simple_animal/hostile/looter i podtypy, Bubber identycznie), AGPLv3, jako podtypy naszego basic troopera.
// Sprite'y: Skyrat modular_skyrat/master_files/icons/mob/newmobs.dmi (scavpipe, fatscav, scavcrush, scavshotgun, scavaxe),
// CC BY-SA 3.0 (pochodzenie scav* w Skyracie nieopisane, raport moby_02 przypuszcza Fallout 13).
// Jak w Skyracie: ciało znika po śmierci (bez zwłok), zostaje łup z technicznych; dwa ciosy na turę (rapid_melee 2 -> krótszy
// odstęp ciosów); uniki (dodging) wręczników przez odskok po trafieniu; strzelec trzyma dystans 5 kratek i nie robi uników;
// bez wymagań atmosfery.
// Różnice: szabrownik z toporem korzysta z nieużywanego w Skyracie sprite'a scavaxe (statystyki jak szabrownika z rurą, cięcie);
// szabrownicy rozbiórkowi (pistolet, laser) są w grupie pole (pole/szabrownik_rozbiorkowy.dm).

/mob/living/basic/trooper/looter
	name = "szabrownik"
	desc = "Jeden z wielu szabrowników i bandytów z pogranicza. Ten niesie rurę."
	icon = 'aquila/icons/planets/fauna/pustynia/szabrownicy.dmi'
	icon_state = "scavpipe"
	icon_living = "scavpipe"
	maxHealth = 80
	health = 80
	melee_damage = 18
	melee_attack_cooldown = 0.6 SECONDS
	attack_verb_continuous = "okłada rurą"
	attack_sound = 'sound/weapons/smash.ogg'
	response_help_continuous = "szturcha"
	speak_emote = list("warczy")
	faction = list(FACTION_HOSTILE)
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	loot = list(/obj/effect/spawner/lootdrop/maintenance/three)
	/// Szansa na odskok po trafieniu (Skyrat: dodging), 0 bez uników
	var/dodge_chance = 25

/mob/living/basic/trooper/looter/Initialize(mapload)
	. = ..()
	if(dodge_chance)
		AddElement(/datum/element/hit_dodge, dodge_chance)

/mob/living/basic/trooper/looter/big
	name = "wielki szabrownik"
	desc = "Jeden z wielu szabrowników i bandytów z pogranicza. Ten jest wielki, gruby i wściekły."
	icon_state = "fatscav"
	icon_living = "fatscav"
	maxHealth = 120
	health = 120
	melee_damage = 20
	attack_verb_continuous = "wali pięścią"
	attack_sound = 'sound/weapons/punch1.ogg'
	loot = list(/obj/effect/spawner/lootdrop/maintenance/six)

/mob/living/basic/trooper/looter/crusher
	name = "ciężki szabrownik"
	desc = "Jeden z wielu szabrowników i bandytów z pogranicza. Ten niesie kinetyczny miażdżyciel."
	icon_state = "scavcrush"
	icon_living = "scavcrush"
	attack_verb_continuous = "miażdży"
	attack_sound = 'sound/weapons/bladeslice.ogg'

/mob/living/basic/trooper/looter/axe
	name = "szabrownik z toporem"
	desc = "Jeden z wielu szabrowników i bandytów z pogranicza. Ten niesie topór."
	icon_state = "scavaxe"
	icon_living = "scavaxe"
	attack_verb_continuous = "rąbie"
	attack_sound = 'sound/weapons/bladeslice.ogg'
	attack_vis_effect = ATTACK_EFFECT_SLASH
	sharpness = SHARP_EDGED

/// Strzelec: trzyma dystans i strzela
/mob/living/basic/trooper/looter/ranged
	name = "szabrownik strzelec"
	desc = "Ma strzelbę, cholera jasna!"
	icon_state = "scavshotgun"
	icon_living = "scavshotgun"
	maxHealth = 90
	health = 90
	dodge_chance = 0
	loot = list(/obj/effect/spawner/lootdrop/maintenance/five)
	ai_controller = /datum/ai_controller/basic_controller/trooper/looter_ranged
	/// Łuska, którą strzela (albo pocisk w projectile_type)
	var/casing_type = /obj/item/ammo_casing/shotgun/buckshot
	/// Pocisk, którym strzela, gdy nie ma łuski
	var/projectile_type
	/// Dźwięk strzału
	var/projectile_sound = 'sound/weapons/shotgunshot.ogg'
	/// Odstęp strzałów
	var/ranged_cooldown = 3 SECONDS

/mob/living/basic/trooper/looter/ranged/Initialize(mapload)
	. = ..()
	AddComponent(\
		/datum/component/ranged_attacks,\
		casing_type = casing_type,\
		projectile_type = projectile_type,\
		projectile_sound = projectile_sound,\
		cooldown_time = ranged_cooldown,\
	)

/// Strzelec szabrowników: trzyma się 5-6 kratek od celu i strzela w biegu (Skyrat: retreat_distance i minimum_distance 5)
/datum/ai_controller/basic_controller/trooper/looter_ranged
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_TARGET_MINIMUM_STAT = HARD_CRIT,
		BB_RANGED_SKIRMISH_MIN_DISTANCE = 5,
		BB_RANGED_SKIRMISH_MAX_DISTANCE = 6,
	)
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/maintain_distance,
		/datum/ai_planning_subtree/ranged_skirmish/looter,
	)

/datum/ai_planning_subtree/ranged_skirmish/looter
	min_range = 1

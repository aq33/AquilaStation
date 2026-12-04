// AQUILA: crawling monsters of the shrouded planets, ported from Space Station 14 (code MIT, sprites and sounds CC BY-SA 3.0) on
// our basic mobs (moby_03_plan_portu).
// - pleśniak: SS14 Resources/Prototypes/Entities/Mobs/NPCs/argocyte.yml MobArgocyteMolder (BaseMobArgocyte: xeno faction,
//   slashing bite, insulated, climbs tables), 100 health, two slabs of xeno meat;
// - zdeformowane mięso (four kinds): SS14 Resources/Prototypes/Entities/Mobs/NPCs/flesh.yml MobFleshJared, MobFleshGolem,
//   MobFleshClamp, MobFleshLover (BaseMobFlesh: slow shambling masses that smash what stands in their way). Unrelated to the
//   Fleshmind event (decision D13): a separate type and name.
// Sprites: SS14 Resources/Textures/Mobs/Aliens/Argocyte/argocyte_common.rsi (aleksh, CC BY-SA 3.0) and Mobs/Aliens/flesh.rsi
// (EmoGarbage404, concepts by Aleksh, CC BY-SA 3.0), converted to aquila/icons/planets/fauna/mglista/mglista_fauna.dmi. Sound:
// SS14 Resources/Audio/Weapons/Xeno/alien_claw_flesh3.ogg (CC BY-SA 3.0, from CM-SS13) in aquila/sound/planets/fauna/mglista/.
// Changes against SS14:
// - the argocyte's ferrochromic acid blood, insulation and fire spreading are not ported (basic mobs have no blood);
// - the flesh is not tied to a flesh anomaly (no anomaly hosts on planets) and has no stamina damage threshold;
// - SS14 speeds in tiles per second as our speed: molder 1, jared and golem 3, clamp and lover 1.5.

/// Argocyte that gnaws on ruins at the dark side of planets
/mob/living/basic/molder
	name = "pleśniak"
	desc = "Niebezpieczny obcy z ciemnej strony planet, znany z zamiłowania do obgryzania ruin."
	icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	icon_state = "molder"
	icon_living = "molder"
	icon_dead = "molder_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 100
	health = 100
	speed = 1
	melee_damage = 8
	obj_damage = 15
	sharpness = SHARP_EDGED
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	speak_emote = list("syczy")
	response_help_continuous = "szturcha"
	response_disarm_continuous = "popycha"
	response_harm_continuous = "uderza"
	faction = list("argocyte")
	combat_mode = TRUE
	pass_flags = PASSTABLE
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	butcher_results = list(/obj/item/food/meat/slab/xeno = 2)
	do_footstep = TRUE
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile_obstacles

/// Shambling mass of flesh animated by anomalous energy (SS14 MobFleshJared)
/mob/living/basic/aberrant_flesh
	name = "zdeformowane mięso"
	desc = "Powłócząca się masa mięsa, ożywiona anomalną energią."
	icon = 'aquila/icons/planets/fauna/mglista/mglista_fauna.dmi'
	icon_state = "jared"
	icon_living = "jared"
	icon_dead = "flesh_dead"
	mob_biotypes = list(MOB_ORGANIC)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 75
	health = 75
	speed = 3
	melee_damage = 8
	obj_damage = 20
	sharpness = SHARP_EDGED
	attack_verb_continuous = "rozdziera"
	attack_sound = 'aquila/sound/planets/fauna/mglista/flesh_claw.ogg'
	attack_vis_effect = ATTACK_EFFECT_CLAW
	speak_emote = list("bulgocze")
	response_help_continuous = "szturcha"
	response_disarm_continuous = "popycha"
	response_harm_continuous = "uderza"
	faction = list(FACTION_HOSTILE)
	combat_mode = TRUE
	unsuitable_atmos_damage = 0
	unsuitable_cold_damage = 0
	minimum_survivable_temperature = 0
	butcher_results = list(/obj/item/food/meat/slab = 1)
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile_obstacles

/// SS14 MobFleshGolem: a lumbering humanoid heap
/mob/living/basic/aberrant_flesh/golem
	icon_state = "golem"
	icon_living = "golem"
	maxHealth = 50
	health = 50

/// SS14 MobFleshClamp: small and quick
/mob/living/basic/aberrant_flesh/clamp
	icon_state = "clamp"
	icon_living = "clamp"
	mob_size = MOB_SIZE_SMALL
	maxHealth = 30
	health = 30
	speed = 1.5
	melee_damage = 6

/// SS14 MobFleshLover: two bodies grown together, small and quick
/mob/living/basic/aberrant_flesh/lover
	icon_state = "lover"
	icon_living = "lover"
	maxHealth = 30
	health = 30
	speed = 1.5
	melee_damage = 6

// AQUILA: krab magmowy (magma crab) - port of Goonstation code/mob/living/critter/small_animal/small_animal.dm
// (/mob/living/critter/small_animal/crab/lava and /lava/deep; CC BY-NC-SA 3.0) as a subtype of our basic crab
// (mob/living/basic/vermin/crab.dm). Sprites: Goonstation icons/misc/critter.dmi (lavacrab, lavacrab-dead; CC BY-NC-SA 3.0),
// copied to aquila/icons/planets/fauna/wulkan/magma_crab.dmi. Sound: Goonstation sound/voice/animal/crab_chirp.ogg
// (CC BY-NC-SA 3.0), copied to aquila/sound/planets/fauna/wulkan/crab_chirp.ogg.
// As in Goon the crab does nothing at all: an empty AI, it sits like a boulder on the lava and cannot be pulled while it lives (move_resist; anchored mobs fail the anchored_mobs test).
// Changes against Goon:
// - Goon's separate brute and burn health pools (15/15, deep 30/30; brute taken ×0.5, burn ×0.1) are one health pool with
//   the same multipliers;
// - it blurbles (the chirp) when hurt instead of on the scream emote, which our basic mobs do not have;
// - not holdable and no hats (Goon: can_hat = FALSE), not butcherable (Goon: BUTCHER_NOT_ALLOWED).

/mob/living/basic/crab/magma
	name = "krab magmowy"
	desc = "Dziwne stworzenie przypominające głaz z odnóżami kraba. Nie mylić z homarem skalnym."
	icon = 'aquila/icons/planets/fauna/wulkan/magma_crab.dmi'
	icon_state = "lavacrab"
	icon_living = "lavacrab"
	icon_dead = "lavacrab-dead"
	can_be_held = FALSE
	held_state = null
	worn_slot_flags = NONE
	gold_core_spawnable = NO_SPAWN
	butcher_results = null
	mob_size = MOB_SIZE_LARGE
	ventcrawler = VENTCRAWLER_NONE
	density = TRUE
	move_resist = MOVE_FORCE_EXTREMELY_STRONG
	maxHealth = 30
	health = 30
	melee_damage = 1
	damage_coeff = list(BRUTE = 0.5, BURN = 0.1, TOX = 1, CLONE = 1, STAMINA = 0, OXY = 1)
	weather_immunities = list("lava", "ash")
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = INFINITY
	unsuitable_cold_damage = 0
	unsuitable_heat_damage = 0
	speak_emote = list("bulgocze")
	ai_controller = /datum/ai_controller/basic_controller/magma_crab

/mob/living/basic/crab/magma/Initialize(mapload)
	. = ..()
	// Unlike the shore crabs it does not hunt, run or hit back
	RemoveElement(/datum/element/tiny_mob_hunter, MOB_SIZE_TINY)
	RemoveElement(/datum/element/ai_retaliate)
	RemoveElement(/datum/element/ai_flee_while_injured)

/mob/living/basic/crab/magma/death(gibbed)
	move_resist = MOVE_RESIST_DEFAULT
	return ..()

/mob/living/basic/crab/magma/revive(full_heal, admin_revive)
	. = ..()
	if(stat != DEAD)
		move_resist = initial(move_resist)

/mob/living/basic/crab/magma/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = FALSE, forced = FALSE)
	. = ..()
	if(stat != DEAD && damage > 0 && prob(30))
		playsound(src, 'aquila/sound/planets/fauna/wulkan/crab_chirp.ogg', 50, TRUE)
		visible_message(span_notice("[src] bulgocze."))

/// Deep magma crab: twice as tough
/mob/living/basic/crab/magma/deep
	name = "głębinowy krab magmowy"
	maxHealth = 60
	health = 60

/// It does nothing, just like Goon's (aiHolder/empty)
/datum/ai_controller/basic_controller/magma_crab
	blackboard = list()
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = null
	planning_subtrees = list()

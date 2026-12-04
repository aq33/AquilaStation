// AQUILA: młody smok popielny (ash whelp) - port of tgstation code/modules/mob/living/basic/icemoon/ice_whelp/ice_whelp.dm
// (/mob/living/basic/mining/ice_whelp/ash) and ice_whelp_abilities.dm (fire_breath/ice/eruption/fire), AGPLv3, as a subtype
// of our ice whelp (shiptest_fauna/ice_whelp.dm). Sprites: tgstation icons/mob/simple/lavaland/lavaland_monsters.dmi
// (ash_whelp, ash_whelp_dead; CC BY-SA 3.0), copied to aquila/icons/planets/fauna/wulkan/ash_whelp.dmi.
// Changes against tg:
// - our ice whelp grants its breaths from a static list in Initialize(), so the ash whelp swaps them for its own fiery ones
//   right after (same blackboard keys, so the ice whelp's AI and its click-to-breathe work unchanged);
// - the breath and the eruption are the ice ones with a real fire (a hotspot, like our dragon's breath) instead of the
//   freezing blue flame; the warning overlay is the ice whelp's one tinted orange (tg has no fiery one either);
// - the tail spike crusher trophy of tg, as the ash drake; no sculpting or cannibalism (none on our ice whelp either).

/// Same blackboard keys as the ice whelp (shiptest_fauna/ice_whelp.dm #undefs its own)
#define WULKAN_BB_WHELP_STRAIGHTLINE_FIRE "BB_whelp_straightline_fire"
#define WULKAN_BB_WHELP_WIDESPREAD_FIRE "BB_whelp_widespread_fire"

/mob/living/basic/mining/ice_whelp/ash
	name = "młody smok popielny"
	desc = "Potomek popielnego smoka. Słaby w porównaniu z rodzicem, ale wciąż przerażający."
	icon = 'aquila/icons/planets/fauna/wulkan/ash_whelp.dmi'
	icon_state = "ash_whelp"
	icon_living = "ash_whelp"
	icon_dead = "ash_whelp_dead"
	weather_immunities = list("lava", "ash")
	crusher_loot = /obj/item/crusher_trophy/tail_spike

/mob/living/basic/mining/ice_whelp/ash/Initialize(mapload)
	. = ..()
	for(var/datum/action/cooldown/mob_cooldown/fire_breath/ice/cold_breath in actions.Copy())
		qdel(cold_breath)
	var/static/list/fiery_actions = list(
		/datum/action/cooldown/mob_cooldown/fire_breath/ice/ash = WULKAN_BB_WHELP_STRAIGHTLINE_FIRE,
		/datum/action/cooldown/mob_cooldown/fire_breath/ice/eruption/ash = WULKAN_BB_WHELP_WIDESPREAD_FIRE,
	)
	grant_actions_by_list(fiery_actions)

/// Breathe real fire in a line
/datum/action/cooldown/mob_cooldown/fire_breath/ice/ash
	name = "Ogniste tchnienie"
	desc = "Zionie linią ognia w stronę wroga."
	fire_damage = 20

/datum/action/cooldown/mob_cooldown/fire_breath/ice/ash/attack_sequence(atom/target)
	. = ..()
	wulkan_tint_forecast()

/datum/action/cooldown/mob_cooldown/fire_breath/ice/ash/burn_turf(turf/fire_turf, list/hit_list, mob/living/source)
	wulkan_hot_burn(fire_turf, hit_list, source)

/datum/action/cooldown/mob_cooldown/fire_breath/ice/ash/on_burn_mob(mob/living/barbecued, mob/living/source)
	to_chat(barbecued, span_userdanger("Trafia cię ogniste tchnienie [source]!"))
	barbecued.adjustFireLoss(fire_damage)

/// Fire in all directions, ring by ring
/datum/action/cooldown/mob_cooldown/fire_breath/ice/eruption/ash
	name = "Ognista erupcja"
	desc = "Wypuszcza ogień we wszystkich kierunkach."
	fire_damage = 20

/datum/action/cooldown/mob_cooldown/fire_breath/ice/eruption/ash/attack_sequence(atom/target)
	. = ..()
	wulkan_tint_forecast()

/datum/action/cooldown/mob_cooldown/fire_breath/ice/eruption/ash/burn_turf(turf/fire_turf, list/hit_list, mob/living/source)
	wulkan_hot_burn(fire_turf, hit_list, source)

/datum/action/cooldown/mob_cooldown/fire_breath/ice/eruption/ash/on_burn_mob(mob/living/barbecued, mob/living/source)
	to_chat(barbecued, span_userdanger("Trafia cię ogniste tchnienie [source]!"))
	barbecued.adjustFireLoss(fire_damage)

/// The warning overlay of the ice whelp, tinted like fire
/datum/action/cooldown/mob_cooldown/fire_breath/ice/proc/wulkan_tint_forecast()
	if(!forecast_overlay || QDELETED(owner))
		return
	owner.cut_overlay(forecast_overlay)
	forecast_overlay.color = "#ff7a2e"
	owner.add_overlay(forecast_overlay)

/// The real fire of the base breath (space_dragon.dm), which the cold breath overrides
/datum/action/cooldown/mob_cooldown/fire_breath/proc/wulkan_hot_burn(turf/fire_turf, list/hit_list, mob/living/source)
	new /obj/effect/hotspot(fire_turf)
	fire_turf.hotspot_expose(fire_temperature, fire_volume, TRUE)
	for(var/mob/living/barbecued in fire_turf.contents)
		if(barbecued in hit_list)
			continue
		hit_list |= barbecued
		on_burn_mob(barbecued, source)
	for(var/obj/mecha/robotron in fire_turf.contents)
		if(robotron in hit_list)
			continue
		hit_list |= robotron
		robotron.take_damage(mech_damage, BURN, "melee", 1)

#undef WULKAN_BB_WHELP_STRAIGHTLINE_FIRE
#undef WULKAN_BB_WHELP_WIDESPREAD_FIRE

// AQUILA: lis lodowy i lis polarny (icemoon fox, arctic fox) - port of tgstation code/modules/mob/living/basic/pets/fox.dm
// (/mob/living/basic/pet/fox/icemoon; AGPLv3) and Monkestation code/modules/mob/living/basic/pets/fox.dm
// (/mob/living/basic/pet/fox/arctic; AGPLv3) as subtypes of our fox (mob/living/basic/pets/fox.dm).
// Sprites: the icemoon fox is our fox; the arctic fox is Monkestation icons/mob/simple/pets.dmi (arctic_fox,
// arctic_fox_dead) and icons/mob/inhands/pets_held_lh.dmi / pets_held_rh.dmi (arctic_fox; CC BY-SA 3.0), copied to
// aquila/icons/planets/fauna/lod/arctic_fox*.dmi.
// Changes against tg/Monke:
// - tg's ICEBOX_MIN_TEMPERATURE is not defined here: the icemoon fox survives down to 180 K (tg's value);
// - the arctic fox has no worn-on-head sprite in Monke, so it is held in hands only.

/mob/living/basic/pet/fox/icemoon
	name = "lis lodowy"
	desc = "Lis, który ledwo wiąże koniec z końcem w nieprzyjaznej atmosferze lodowej planety."
	gold_core_spawnable = NO_SPAWN
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 180
	weather_immunities = list("snow")

/mob/living/basic/pet/fox/arctic
	name = "lis polarny"
	desc = "Lis o gęstym białym futrze, w śniegu czuje się jak u siebie."
	icon = 'aquila/icons/planets/fauna/lod/arctic_fox.dmi'
	icon_state = "arctic_fox"
	icon_living = "arctic_fox"
	icon_dead = "arctic_fox_dead"
	held_state = "arctic_fox"
	held_lh = 'aquila/icons/planets/fauna/lod/arctic_fox_held_lh.dmi'
	held_rh = 'aquila/icons/planets/fauna/lod/arctic_fox_held_rh.dmi'
	worn_slot_flags = NONE
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	weather_immunities = list("snow")

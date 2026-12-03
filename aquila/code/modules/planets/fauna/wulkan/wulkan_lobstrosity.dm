// AQUILA: homarzysko otchłani i jego młode (chasm lobstrosity, juvenile chasm lobstrosity) - port of tgstation
// code/modules/mob/living/basic/lavaland/lobstrosity/lobstrosity.dm (/lobstrosity/lava, /lobstrosity/juvenile/lava; AGPLv3)
// on our lobstrosity (shiptest_fauna/lobstrosity.dm) and the juvenile of fauna/lod/lod_lobstrosity.dm.
// Sprites: the adult is our "lobstrosity" sprite of planet_fauna.dmi (tg's chasm sprite, the same as our tropical one);
// the juvenile is tgstation icons/mob/simple/icemoon/icemoon_monsters.dmi juveline_lobstrosity(_dead) (CC BY-SA 3.0), copied
// to aquila/icons/planets/fauna/wulkan/lobstrosity.dmi.
// Changes against tg: as the arctic juvenile (lod_lobstrosity.dm); the adult chasm lobstrosity is only here as what the
// young grows into (same stats as our arctic one, at home in lava and ash storms).

/// Adult lobstrosity of the lava planets' chasms
/mob/living/basic/mining/lobstrosity/lava
	name = "homarzysko otchłani"
	desc = "Wynaturzony cud ewolucji, który pełza z rozpadlin i szczelin wulkanicznych planet. Uważaj na szarżę."
	icon_state = "lobstrosity"
	icon_living = "lobstrosity"
	icon_dead = "lobstrosity_dead"
	weather_immunities = list("lava", "ash")

/mob/living/basic/mining/lobstrosity/juvenile/lava
	name = "młode homarzysko otchłani"
	desc = "Młode olbrzymiego homarzyska. Zwykle nie wypełza ze szczelin, w których żyje, póki nie dorośnie."
	icon = 'aquila/icons/planets/fauna/wulkan/lobstrosity.dmi'
	icon_state = "juveline_lobstrosity"
	icon_living = "juveline_lobstrosity"
	icon_dead = "juveline_lobstrosity_dead"
	weather_immunities = list("lava", "ash")
	grow_type = /mob/living/basic/mining/lobstrosity/lava

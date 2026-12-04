// AQUILA - kaplica i święty implant (aquila/code/modules/religion/) odcinają starego kultystę od run i magii krwi.
// occult_muted() jest w religion/swieta_ziemia.dm i religion/kaplan_kult.dm.

/// Magia krwi, Komunia i inne akcje kultu nie działają, gdy kultysta jest odcięty od magii
/datum/action/innate/cult/IsAvailable()
	if(owner?.occult_muted())
		return FALSE
	return ..()

/// Odcięty kultysta nie przywoła runy ani nie pomoże jej przywołać
/obj/effect/rune/can_invoke(mob/living/user = null)
	if(user?.occult_muted())
		to_chat(user, "<span class='warning'>Coś odcina cię od mocy Nar'Sie. Runa nie odpowiada.</span>")
		return list()
	. = ..()
	for(var/mob/living/invoker in .)
		if(invoker.occult_muted())
			. -= invoker

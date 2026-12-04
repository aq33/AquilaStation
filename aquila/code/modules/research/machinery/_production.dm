/obj/machinery/rnd/production
	/// Podwójny magazyn na każdej mapie (dawniej globalne `base_storage *= 2` w job_changes.dm usuniętego Shrike)
	base_storage = 150000
	var/datum/looping_sound/lathe/soundloop

/obj/machinery/rnd/production/Initialize(mapload)
	. = ..()
	soundloop = new(src, FALSE)

/obj/machinery/rnd/production/Destroy()
	QDEL_NULL(soundloop)
	return ..()

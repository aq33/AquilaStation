// AQUILA - łóżko medyczne na kółkach, port z tgstation (code/game/objects/structures/beds_chairs/bed.dm),
// sprite'y z icons/obj/medical/medical_bed.dmi (CC-BY-SA 3.0). Osobne łóżko szpitalne obok łóżka na kółkach (roller):
// nie składa się, za to ma hamulce (Alt+klik), a pacjent leży na nim wyżej.
// Różnica: wersji ratunkowej (składanej) nie portujemy, tę rolę pełni nasze łóżko na kółkach.

/obj/structure/bed/medical
	name = "łóżko medyczne"
	desc = "Łóżko medyczne na kółkach do przewożenia pacjentów albo do wyścigów po oddziale."
	icon = 'aquila/icons/obj/medical/medical_bed.dmi'
	icon_state = "med_down"
	anchored = FALSE
	resistance_flags = NONE
	buildstacktype = /obj/item/stack/sheet/mineral/titanium
	buildstackamount = 1
	custom_materials = list(/datum/material/titanium = 5400, /datum/material/plastic = 3400)

/obj/structure/bed/medical/anchored
	anchored = TRUE

/obj/structure/bed/medical/Initialize(mapload)
	. = ..()
	update_icon()

/obj/structure/bed/medical/examine(mob/user)
	. = ..()
	if(anchored)
		. += "<span class='notice'>Hamulce są zaciągnięte. Alt+klik je zwalnia.</span>"
	else
		. += "<span class='notice'>Alt+klik zaciąga hamulce.</span>"

/obj/structure/bed/medical/AltClick(mob/user)
	if(!isliving(user) || !user.canUseTopic(src, BE_CLOSE))
		return
	if(has_buckled_mobs() && (user in buckled_mobs))
		return
	anchored = !anchored
	balloon_alert(user, anchored ? "hamulce zaciągnięte" : "hamulce zwolnione")
	update_icon()

/obj/structure/bed/medical/Moved()
	. = ..()
	if(has_gravity())
		playsound(src, 'sound/effects/roll.ogg', 100, TRUE)

/obj/structure/bed/medical/post_buckle_mob(mob/living/patient)
	. = ..()
	density = TRUE
	update_icon()

/obj/structure/bed/medical/post_unbuckle_mob(mob/living/patient)
	. = ..()
	density = FALSE
	patient.pixel_x = patient.base_pixel_x + patient.get_standard_pixel_x_offset(patient.lying)
	patient.pixel_y = patient.base_pixel_y + patient.get_standard_pixel_y_offset(patient.lying)
	update_icon()

/obj/structure/bed/medical/update_icon_state()
	if(has_buckled_mobs())
		icon_state = "med_up"
		// pacjent leży na podniesionym łóżku, nie na podłodze
		for(var/mob/living/patient as anything in buckled_mobs)
			patient.pixel_y = patient.base_pixel_y
	else
		icon_state = "med_down"
	return ..()

/obj/structure/bed/medical/update_overlays()
	. = ..()
	if(!anchored)
		return
	var/brakes_state = has_buckled_mobs() ? "brakes_up" : "brakes_down"
	. += mutable_appearance(icon, brakes_state)
	. += emissive_appearance(icon, brakes_state, alpha = alpha)

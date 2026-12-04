// AQUILA - odkurzacz do wózka woźnego, port z tgstation (code/modules/vehicles/pimpin_ride.dm, /obj/item/janicart_upgrade/vacuum
// i code/datums/components/vacuum.dm), sprite'y złożone z warstw greyscale icons/obj/service/janicart_upgrade.dmi (CC-BY-SA 3.0).
// Wózek z odkurzaczem podczas jazdy zbiera przedmioty z podłogi do zaczepionego worka na śmieci.
// Różnica: nasz wózek nie ma systemu ulepszeń z tg, tylko polerkę na stałe (/obj/item/janiupgrade). Odkurzacz to osobne
// ulepszenie obok niej: jak w tg wózek ma jedno miejsce (odkurzacz albo polerka), a odkurzacz zdejmuje się śrubokrętem.
// Zamiast komponentu z sygnałami worka wózek sam zagląda do swojego mybag przy każdym ruchu.

/obj/item/janicart_upgrade/vacuum
	name = "ulepszenie: odkurzacz"
	desc = "Ulepszenie do ruchomych wózków woźnego, które podczas jazdy wciąga śmieci do zaczepionego worka."
	icon = 'aquila/icons/obj/vehicles/janicart_upgrade.dmi'
	icon_state = "vacuum_upgrade"
	custom_materials = list(/datum/material/iron = 3000, /datum/material/glass = 200)

/obj/vehicle/ridden/janicart
	/// Zamontowany odkurzacz
	var/obj/item/janicart_upgrade/vacuum/vacuum

/obj/vehicle/ridden/janicart/Destroy()
	QDEL_NULL(vacuum)
	return ..()

/obj/vehicle/ridden/janicart/examine(mob/user)
	. = ..()
	if(vacuum)
		. += "Ma zamontowany odkurzacz, który można zdjąć śrubokrętem."

/obj/vehicle/ridden/janicart/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/janicart_upgrade/vacuum))
		if(vacuum || floorbuffer)
			to_chat(user, "<span class='warning'>[src] ma już ulepszenie!</span>")
			return
		if(!user.transferItemToLoc(I, src))
			return
		vacuum = I
		to_chat(user, "<span class='notice'>Montujesz odkurzacz na [src].</span>")
		update_icon()
		return
	if(istype(I, /obj/item/janiupgrade) && vacuum)
		to_chat(user, "<span class='warning'>[src] ma już odkurzacz! Zdejmij go śrubokrętem.</span>")
		return
	return ..()

/obj/vehicle/ridden/janicart/screwdriver_act(mob/living/user, obj/item/I)
	if(!vacuum)
		return ..()
	var/obj/item/janicart_upgrade/vacuum/removed = vacuum
	vacuum = null
	removed.forceMove(drop_location())
	user.put_in_hands(removed)
	to_chat(user, "<span class='notice'>Zdejmujesz odkurzacz z [src].</span>")
	update_icon()
	return TRUE

/obj/vehicle/ridden/janicart/update_icon()
	. = ..()
	if(vacuum)
		add_overlay(mutable_appearance('aquila/icons/obj/vehicles/janicart_upgrade.dmi', "cart_vacuum"))

/obj/vehicle/ridden/janicart/Moved(atom/OldLoc, Dir, Forced)
	. = ..()
	if(vacuum && mybag && isturf(loc))
		INVOKE_ASYNC(src, PROC_REF(vacuum_items), loc)

/// Wciąga przedmioty z kafla do worka na śmieci (tg /datum/component/vacuum/proc/suck_items)
/obj/vehicle/ridden/janicart/proc/vacuum_items(turf/tile)
	if(!mybag)
		return
	var/sucked = FALSE
	for(var/obj/item/item in tile)
		if(SEND_SIGNAL(mybag, COMSIG_TRY_STORAGE_INSERT, item, null, TRUE))
			sucked = TRUE
	if(sucked)
		playsound(src, "rustle", 50, TRUE, -5)

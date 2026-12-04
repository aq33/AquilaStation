// AQUILA - iglica „tylko poza okrętem” (port /obj/item/firing_pin/explorer z tgstation).
// W tg blokuje strzał na z-levelu stacji. U nas stacją jest okręt załogi: iglica nie strzela na głównym okręcie
// ani na okręcie górniczym (te same okręty, które uznaje za swoje iglica abordażowa), a strzela wszędzie indziej.

/obj/item/firing_pin/explorer
	name = "iglica „tylko poza okrętem”"
	desc = "Iglica australijskich sił obrony, przerobiona tak, żeby broń nie strzelała na pokładzie okrętu."
	icon = 'aquila/icons/obj/security/firing_pin_explorer.dmi'
	icon_state = "firing_pin_explorer"
	fail_message = "<span class='warning'>Na okręcie nie postrzelasz, kolego!</span>"
	custom_materials = list(/datum/material/silver = 1000, /datum/material/gold = 1000, /datum/material/iron = 1000)

/obj/item/firing_pin/explorer/pin_auth(mob/living/user)
	var/turf/user_turf = get_turf(user)
	if(!user_turf)
		return FALSE
	var/obj/structure/overmap/ship = user.get_overmap()
	if(ship && (ship.role == MAIN_OVERMAP || ship.role == MAIN_MINING_SHIP))
		return FALSE
	return TRUE

/datum/design/pin_explorer
	name = "Iglica „tylko poza okrętem”"
	desc = "Ta iglica pozwala strzelać tylko poza okrętem."
	id = "pin_explorer"
	build_type = PROTOLATHE
	materials = list(/datum/material/silver = 1000, /datum/material/gold = 1000, /datum/material/iron = 1000)
	build_path = /obj/item/firing_pin/explorer
	category = list("Firing Pins")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/weaponry/New() // iglica dla ekspedycji obok iglicy strzelnicy
	. = ..()
	design_ids += "pin_explorer"

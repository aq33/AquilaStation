// AQUILA - wykopaliska (nauka, PR B, XA3): torba na dziwne skały i pas ksenoarcheologa.
// Na wzór Nova Sector (xenoarch_tool.dm: /obj/item/storage/bag/xenoarch, /obj/item/storage/belt/utility/xenoarch, AGPLv3).
// Sprite'y Novy xenoarch_items.dmi (CC-BY-SA 3.0); na ciele torba i pas wyglądają jak torba na rudę i pas na narzędzia.

/obj/item/storage/bag/excavation
	name = "torba wykopaliskowa"
	desc = "Wytrzymała torba na dziwne skały i skamieliny. Noszona przy pasie sama zgarnia je spod nóg."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "satchel"
	worn_icon_state = "satchel"
	slot_flags = ITEM_SLOT_BELT | ITEM_SLOT_POCKETS
	w_class = WEIGHT_CLASS_NORMAL
	resistance_flags = FLAMMABLE
	var/mob/listening_to
	/// Ile rzeczy mieści
	var/capacity = 25

/obj/item/storage/bag/excavation/ComponentInitialize()
	. = ..()
	var/datum/component/storage/STR = GetComponent(/datum/component/storage)
	STR.allow_quick_empty = TRUE
	STR.max_w_class = WEIGHT_CLASS_NORMAL
	STR.max_items = capacity
	STR.max_combined_w_class = capacity * WEIGHT_CLASS_NORMAL
	STR.can_hold = typecacheof(list(/obj/item/excavation_rock, /obj/item/excavation_fossil, /obj/item/excavation_broken, /obj/item/excavation_sample))

/obj/item/storage/bag/excavation/equipped(mob/user)
	. = ..()
	if(listening_to == user)
		return
	if(listening_to)
		UnregisterSignal(listening_to, COMSIG_MOVABLE_MOVED)
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(pickup_rocks))
	listening_to = user

/obj/item/storage/bag/excavation/dropped(mob/user)
	. = ..()
	if(listening_to)
		UnregisterSignal(listening_to, COMSIG_MOVABLE_MOVED)
		listening_to = null

/obj/item/storage/bag/excavation/Destroy()
	listening_to = null
	return ..()

/// Zgarnia dziwne skały spod nóg noszącego
/obj/item/storage/bag/excavation/proc/pickup_rocks(mob/living/user)
	SIGNAL_HANDLER
	var/turf/tile = user.loc
	if(!isturf(tile))
		return
	var/picked = FALSE
	for(var/obj/item/excavation_rock/rock in tile)
		if(SEND_SIGNAL(src, COMSIG_TRY_STORAGE_INSERT, rock, user, TRUE))
			picked = TRUE
	if(picked)
		playsound(user, "rustle", 50, TRUE)
		to_chat(user, span_notice("Zgarniasz dziwne skały do torby."))

/obj/item/storage/bag/excavation/advanced
	name = "pojemna torba wykopaliskowa"
	desc = "Torba wykopaliskowa z rozszerzonym wnętrzem. Mieści dwa razy więcej skał i sama zgarnia je spod nóg."
	icon_state = "adv_satchel"
	capacity = 50

/obj/item/storage/belt/excavation
	name = "pas ksenoarcheologa"
	desc = "Pas z kieszeniami na narzędzia wykopaliskowe, GPS, notatki i mały kilof."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "xenoarch_belt"
	item_state = "utility"
	worn_icon_state = "utility"
	lefthand_file = 'icons/mob/inhands/equipment/belt_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/belt_righthand.dmi'

/obj/item/storage/belt/excavation/ComponentInitialize()
	. = ..()
	var/datum/component/storage/STR = GetComponent(/datum/component/storage)
	STR.max_items = 12
	STR.max_w_class = WEIGHT_CLASS_NORMAL
	STR.max_combined_w_class = 30
	STR.can_hold = typecacheof(list(
		/obj/item/excavation_tool,
		/obj/item/excavation_locator,
		/obj/item/excavation_sampler,
		/obj/item/excavation_sample,
		/obj/item/gps,
		/obj/item/t_scanner/adv_mining_scanner,
		/obj/item/mining_scanner,
		/obj/item/pickaxe/mini,
		/obj/item/paper,
		/obj/item/pen,
	))

/// Pełny pas: zestaw do skuwania
/obj/item/storage/belt/excavation/full/PopulateContents()
	new /obj/item/excavation_tool/hammer(src)
	new /obj/item/excavation_tool/brush(src)
	new /obj/item/excavation_tool/measuring_tape(src)
	new /obj/item/excavation_tool/depth_scanner(src)
	new /obj/item/gps/science(src)

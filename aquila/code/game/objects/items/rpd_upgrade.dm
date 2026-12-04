// Ulepszenie RPD: odkręcanie (tg/Monke, code/game/objects/items/rcd/RPD.dm, /obj/item/rpd_upgrade/unwrench).
// Z wgranym dyskiem RPD w trybie Niszczenie odkręca kliknięte urządzenie atmosferyczne (rury, zawory, pompy, wloty)
// tak jak klucz (wrench_act: ten sam czas i to samo ryzyko przy wysokim ciśnieniu), a odkręconą część od razu niszczy.
// Jak w oryginale tryb jest „przypięty” do przycisku Niszczenie, więc działa także przy włączonej budowie. Przy włączonym
// malowaniu klik w rurę, którą da się pomalować, dalej ją maluje (inaczej nowe RPD z wszystkimi trybami nie malowałoby rur).

/// Ulepszenie RPD: odkręcanie zamontowanych urządzeń
#define RPD_UPGRADE_UNWRENCH (1<<0)
/// Tryby RPD (code/game/objects/items/RPD.dm, tam #undef na końcu pliku)
#define AQ_RPD_UPGRADE_DESTROY_MODE 4
#define AQ_RPD_UPGRADE_PAINT_MODE 8

/obj/item/pipe_dispenser
	/// Wgrane ulepszenia (flagi RPD_UPGRADE_*)
	var/upgrade_flags = NONE

/obj/item/pipe_dispenser/examine(mob/user)
	. = ..()
	if(upgrade_flags & RPD_UPGRADE_UNWRENCH)
		. += "<span class='notice'>Ma wgrane ulepszenie: odkręcanie (działa w trybie Niszczenie).</span>"

/obj/item/pipe_dispenser/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/rpd_upgrade))
		install_upgrade(W, user)
		return TRUE
	return ..()

/obj/item/pipe_dispenser/pre_attack(atom/A, mob/user)
	if(istype(A, /obj/item/rpd_upgrade) && user.IsAdvancedToolUser())
		install_upgrade(A, user)
		return FALSE
	if(!(upgrade_flags & RPD_UPGRADE_UNWRENCH) || !(mode & AQ_RPD_UPGRADE_DESTROY_MODE) || !istype(A, /obj/machinery/atmospherics) || !user.IsAdvancedToolUser())
		return ..()
	var/obj/machinery/atmospherics/device = A
	if((mode & AQ_RPD_UPGRADE_PAINT_MODE) && istype(device, /obj/machinery/atmospherics/pipe))
		var/obj/machinery/atmospherics/pipe/paintable_pipe = device
		if(paintable_pipe.paintable)
			return ..()
	if(!device.can_unwrench(user) || (device.flags_1 & NODECONSTRUCT_1) || (device in user.do_afters))
		return ..()
	var/turf/device_turf = get_turf(device)
	var/list/old_parts = list()
	for(var/obj/item/pipe/part in device_turf)
		old_parts += part
	device.wrench_act(user, src)
	if(!QDELETED(device))
		return FALSE
	// Odkręcona część leży na kafelku: tryb Niszczenie od razu ją zabiera
	for(var/obj/item/pipe/part in device_turf)
		if(part in old_parts)
			continue
		activate()
		qdel(part)
	return FALSE

/// Wgrywa ulepszenie z dysku, a dysk znika
/obj/item/pipe_dispenser/proc/install_upgrade(obj/item/rpd_upgrade/rpd_disk, mob/user)
	if(rpd_disk.upgrade_flags & upgrade_flags)
		balloon_alert(user, "już wgrane!")
		return
	upgrade_flags |= rpd_disk.upgrade_flags
	playsound(loc, 'sound/machines/click.ogg', 50, TRUE)
	balloon_alert(user, "wgrano ulepszenie")
	qdel(rpd_disk)

/obj/item/rpd_upgrade
	name = "dysk zaawansowanych projektów RPD"
	desc = "Wygląda na pusty."
	icon = 'icons/obj/module.dmi'
	icon_state = "datadisk3"
	/// Flagi ulepszeń, które wgrywa dysk
	var/upgrade_flags = NONE

/obj/item/rpd_upgrade/unwrench
	desc = "Dodaje do RPD odwrotny tryb klucza. Uwaga: przez cięcia budżetu tryb jest na stałe przypięty do przycisku Niszczenie."
	upgrade_flags = RPD_UPGRADE_UNWRENCH

/datum/design/rpd_upgrade/unwrench
	name = "Ulepszenie RPD: odkręcanie"
	desc = "Dodaje do RPD odwrotny tryb klucza, przypięty do trybu Niszczenie."
	id = "rpd_upgrade_unwrench"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 5000, /datum/material/glass = 2500)
	build_path = /obj/item/rpd_upgrade/unwrench
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/techweb_node/rcd_upgrade/New()
	. = ..()
	design_ids += "rpd_upgrade_unwrench"

#undef AQ_RPD_UPGRADE_DESTROY_MODE
#undef AQ_RPD_UPGRADE_PAINT_MODE

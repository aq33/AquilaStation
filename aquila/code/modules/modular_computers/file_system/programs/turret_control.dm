// AQUILA - Żandarmeria cz. 2 (D18): program NTOS „Sterowanie wieżyczkami”.
// Zachowanie z Nebuli (NebulaSS13/Nebula, code/modules/modular_computers/file_system/programs/security/turret_control.dm, AGPLv3):
// lista wieżyczek okrętu pogrupowana po obszarach, włączanie i wyłączanie, a do tego (jak panel na ścianie) tryb
// ogłuszania lub zabijania, kogo atakować i dziennik strzałów. Przy ST-580: bęben i tryb ostrzału (sektor albo dookoła). Bez sieci Nebuli: wieżyczki okrętu to turrets_in_ship
// z overmapy, a poza okrętem wieżyczki z tego samego poziomu. Dostęp: Żandarmeria (ACCESS_SECURITY) i SI (can_run przepuszcza silikony).

/datum/computer_file/program/aq_turret_control
	filename = "turretctrl"
	filedesc = "Sterowanie wieżyczkami"
	category = PROGRAM_CATEGORY_CREW
	program_icon_state = "generic"
	program_icon = "crosshairs"
	extended_desc = "Zdalne sterowanie wieżyczkami okrętu: włączanie, tryb ogłuszania lub zabijania, cele i dziennik strzałów."
	size = 4
	required_access = list(ACCESS_SECURITY)
	transfer_access = list(ACCESS_SECURITY)
	tgui_id = "NtosTurretControl"

/// Ustawienia celów, które program może przełączać (klucz w oknie → zmienna wieżyczki)
/datum/computer_file/program/aq_turret_control/proc/target_flags()
	var/static/list/flags = list(
		"check_records" = "check_records",
		"criminals" = "criminals",
		"auth_weapons" = "auth_weapons",
		"stun_all" = "stun_all",
		"check_anomalies" = "check_anomalies",
		"shoot_unloyal" = "shoot_unloyal",
		"target_cyborgs" = "target_cyborgs",
	)
	return flags

/// Wieżyczki, którymi steruje ten komputer
/datum/computer_file/program/aq_turret_control/proc/get_turrets()
	. = list()
	if(!computer)
		return
	var/obj/structure/overmap/ship = computer.get_overmap()
	if(ship)
		for(var/obj/machinery/porta_turret/turret as anything in ship.turrets_in_ship)
			if(!QDELETED(turret))
				. += turret
		return
	var/turf/here = get_turf(computer)
	if(!here)
		return
	for(var/obj/machinery/porta_turret/turret in GLOB.machines)
		if(turret.z == here.z && !QDELETED(turret))
			. += turret

/// Czy karta w komputerze otwiera tę wieżyczkę: jej własny dostęp i dostęp panelu, do którego jest podpięta
/// (wieżyczki rdzenia SI wymagają panelu z dostępem do uploadu). Silikony, admin-duch i zemagowany komputer przechodzą.
/datum/computer_file/program/aq_turret_control/proc/can_control(obj/machinery/porta_turret/turret, mob/user)
	if(issilicon(user) || IsAdminGhost(user) || (computer?.obj_flags & EMAGGED))
		return TRUE
	var/obj/item/computer_hardware/card_slot/card_slot = computer?.all_components[MC_CARD]
	var/list/access = card_slot?.GetAccess()
	if(!length(access))
		return FALSE
	if(turret.cp && !turret.cp.check_access_list(access))
		return FALSE
	return turret.check_access_list(access)

/datum/computer_file/program/aq_turret_control/ui_data(mob/user)
	var/list/data = list()
	var/list/turrets = list()
	for(var/obj/machinery/porta_turret/turret as anything in get_turrets())
		var/list/targets = list()
		for(var/key in target_flags())
			targets[key] = !!turret.vars[target_flags()[key]]
		var/list/entry = list(
			"ref" = REF(turret),
			"name" = "[turret.name]",
			"area" = get_area_name(turret, TRUE),
			"on" = !!turret.on,
			"lethal" = turret.mode == TURRET_LETHAL,
			"broken" = !!(turret.machine_stat & BROKEN),
			"unpowered" = !!(turret.machine_stat & NOPOWER),
			"anchored" = !!turret.anchored,
			"locked_out" = !!turret.controllock || !can_control(turret, user),
			"targets" = targets,
			"log" = turret.aq_shot_log ? turret.aq_shot_log.Copy() : list(),
		)
		var/obj/machinery/porta_turret/aq_st580/st580 = turret
		if(istype(st580))
			entry["st580"] = TRUE
			entry["radial"] = st580.aq_radial
			entry["knocked_down"] = st580.aq_knocked_down
			entry["ammo"] = st580.aq_rounds
			entry["ammo_max"] = initial(st580.aq_rounds)
		turrets += list(entry)
	data["turrets"] = turrets
	return data

/datum/computer_file/program/aq_turret_control/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/user = ui?.user || usr
	var/obj/machinery/porta_turret/turret = locate(params["ref"]) in get_turrets()
	if(!turret)
		return
	if(turret.controllock)
		to_chat(user, "<span class='warning'>[turret] nie odpowiada na polecenia.</span>")
		return TRUE
	if(!can_control(turret, user))
		to_chat(user, "<span class='warning'>Odmowa dostępu: [turret] wymaga innych uprawnień.</span>")
		return TRUE
	var/who = user ? key_name(user) : "?"
	switch(action)
		if("power")
			if(!turret.anchored)
				to_chat(user, "<span class='warning'>[turret] nie jest przykręcona.</span>")
				return TRUE
			turret.toggle_on()
			turret.aq_turret_log("[turret.on ? "Włączona" : "Wyłączona"] zdalnie ([user ? user.name : "?"])")
			log_combat(user, turret, "[turret.on ? "enabled" : "disabled"] remotely with the turret control program")
			return TRUE
		if("mode")
			if(istype(turret, /obj/machinery/porta_turret/aq_st580))
				to_chat(user, "<span class='warning'>[turret] strzela tylko ostrą amunicją.</span>")
				return TRUE
			turret.mode = turret.mode == TURRET_LETHAL ? TURRET_STUN : TURRET_LETHAL
			turret.update_icon()
			turret.aq_turret_log("Tryb zdalnie: [turret.mode == TURRET_LETHAL ? "zabijanie" : "ogłuszanie"] ([user ? user.name : "?"])")
			log_combat(user, turret, "set [turret.mode == TURRET_LETHAL ? "lethal" : "stun"] mode remotely with the turret control program")
			return TRUE
		if("radial")
			var/obj/machinery/porta_turret/aq_st580/st580 = turret
			if(!istype(st580))
				return
			st580.aq_set_radial(!st580.aq_radial)
			st580.aq_turret_log("Tryb ostrzału zdalnie: [st580.aq_radial ? "dookoła" : "sektor"] ([user ? user.name : "?"])")
			log_game("[who] set [st580.aq_radial ? "radial" : "sector"] mode on [st580] ([AREACOORD(st580)]) with the turret control program")
			return TRUE
		if("target")
			var/flag = target_flags()[params["flag"]]
			if(!flag)
				return
			turret.vars[flag] = !turret.vars[flag]
			log_game("[who] toggled [flag] on [turret] ([AREACOORD(turret)]) with the turret control program")
			return TRUE
		if("clear_log")
			turret.aq_shot_log = null
			return TRUE

/// Dysk R.O.B.U.S.T. Żandarmerii ma program od razu
/obj/item/computer_hardware/hard_drive/role/Initialize(mapload)
	. = ..()
	if(disk_flags & DISK_SEC)
		store_file(new /datum/computer_file/program/aq_turret_control(src))

/// SI ma program od razu w interfejsie modułowym
/mob/living/silicon/ai/create_modularInterface()
	. = ..()
	var/obj/item/computer_hardware/hard_drive/drive = modularInterface?.all_components[MC_HDD]
	if(drive && !drive.find_file_by_name("turretctrl"))
		drive.store_file(new /datum/computer_file/program/aq_turret_control(drive))

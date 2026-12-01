// AQUILA - Żandarmeria cz. 2 (D18): wieżyczka wartownicza z bronią palną i podajnikiem amunicji.
// Zachowanie z Nebuli (NebulaSS13/Nebula, code/game/machinery/turrets/_turrets.dm i turret_ammo.dm, AGPLv3):
// do wieżyczki wkłada się zwykłą broń palną, strzela prawdziwymi nabojami z jej magazynu, a podajnik amunicji
// (stock_parts/ammo_box w Nebuli) co chwilę dopełnia magazyn. Łuk 180° i obrót lufy z turret_arc.dm.
// Budowa: zwykła rama wieżyczki (portable_turret_construct.dm), zamiast broni energetycznej broń palna, po niej opcjonalnie podajnik.
// Broń w wieżyczce nie strzela przez własny process_fire, więc zużycie i niewypały z gunplay/condition.dm jej nie dotyczą.

/obj/machinery/porta_turret/aq_sentry
	name = "wieżyczka wartownicza"
	desc = "Wieżyczka z bronią palną. Strzela tylko w swoim łuku i potrzebuje chwili, żeby obrócić lufę w stronę celu. Naboje bierze z magazynu broni, a podajnik amunicji sam go dopełnia."
	installation = null
	aq_traverse = 180
	aq_turn_rate = 45
	/// Podajnik amunicji, który dopełnia magazyn broni
	var/obj/item/aq_turret_ammo_feeder/aq_feeder
	/// Ile nabojów podajnik przekłada do magazynu na jeden process()
	var/aq_feed_per_tick = 2

/obj/machinery/porta_turret/aq_sentry/Destroy()
	if(aq_feeder)
		var/turf/drop = get_turf(src)
		if(drop && !QDELETED(drop))
			aq_feeder.forceMove(drop)
		else
			qdel(aq_feeder)
		aq_feeder = null
	return ..()

/// Bez broni (zbudowana wieżyczka dostaje ją z ramy przez setup(gun)) nie ma czego ustawiać
/obj/machinery/porta_turret/aq_sentry/setup(obj/item/gun/turret_gun)
	if(!turret_gun && !installation)
		return
	return ..()

/obj/machinery/porta_turret/aq_sentry/proc/aq_install_feeder(obj/item/aq_turret_ammo_feeder/feeder)
	feeder.forceMove(src)
	aq_feeder = feeder

/// Kaliber broni w wieżyczce
/obj/machinery/porta_turret/aq_sentry/proc/aq_gun_caliber()
	var/obj/item/gun/ballistic/gun = stored_gun
	if(!istype(gun))
		return null
	if(gun.magazine)
		return gun.magazine.caliber
	var/obj/item/ammo_box/magazine_type = gun.mag_type
	return initial(magazine_type.caliber)

/// Przekłada naboje z podajnika do magazynu broni. Zwraca, ile przełożył.
/obj/machinery/porta_turret/aq_sentry/proc/aq_feed_magazine(amount = aq_feed_per_tick)
	. = 0
	var/obj/item/gun/ballistic/gun = stored_gun
	if(!aq_feeder || !istype(gun) || !gun.magazine)
		return
	for(var/i in 1 to amount)
		var/obj/item/ammo_casing/round = aq_feeder.aq_take_round(gun.magazine.caliber)
		if(!round)
			break
		if(!gun.magazine.give_round(round, TRUE))
			aq_feeder.aq_store_round(round)
			break
		.++
	if(.)
		gun.magazine.update_icon()
		gun.update_icon()

/// Następny żywy nabój: z magazynu broni, a bez niego prosto z podajnika
/obj/machinery/porta_turret/aq_sentry/proc/aq_take_round()
	var/obj/item/gun/ballistic/gun = stored_gun
	if(!istype(gun))
		return null
	while(gun.magazine && length(gun.magazine.stored_ammo))
		var/obj/item/ammo_casing/round = gun.magazine.get_round()
		if(round.BB)
			return round
		round.forceMove(drop_location()) // zużyta łuska z magazynu wewnętrznego
	return aq_feeder?.aq_take_round(aq_gun_caliber())

/obj/machinery/porta_turret/aq_sentry/process(delta_time)
	if(on && !(machine_stat & (NOPOWER|BROKEN)))
		aq_feed_magazine()
	return ..()

/obj/machinery/porta_turret/aq_sentry/shootAt(atom/movable/target, turf/bullet_source)
	if(!istype(stored_gun, /obj/item/gun/ballistic))
		return ..()
	if(!raised)
		return
	if(!(obj_flags & EMAGGED) && last_fired + shot_delay > world.time)
		return
	var/obj/item/ammo_casing/round = aq_take_round()
	if(!round)
		last_fired = world.time
		playsound(src, 'sound/weapons/gun_dry_fire.ogg', 30, TRUE)
		return
	stun_projectile = round.projectile_type
	lethal_projectile = round.projectile_type
	if(round.fire_sound)
		stun_projectile_sound = round.fire_sound
		lethal_projectile_sound = round.fire_sound
	. = ..()
	if(!.)
		// Nie wystrzeliła: nabój wraca na miejsce
		var/obj/item/gun/ballistic/gun = stored_gun
		if(!gun.magazine?.give_round(round) && !aq_feeder?.aq_store_round(round))
			round.forceMove(drop_location())
		return
	QDEL_NULL(round.BB)
	round.update_icon()
	round.forceMove(drop_location())
	round.bounce_away(TRUE)
	stored_gun.update_icon()

/obj/machinery/porta_turret/aq_sentry/attackby(obj/item/I, mob/user, params)
	if(aq_feeder && (istype(I, /obj/item/ammo_casing) || istype(I, /obj/item/ammo_box)))
		return aq_feeder.attackby(I, user, params)
	return ..()

/obj/machinery/porta_turret/aq_sentry/examine(mob/user)
	. = ..()
	var/obj/item/gun/ballistic/gun = stored_gun
	if(istype(gun))
		. += "<span class='notice'>Broń: [gun]. W magazynie: [gun.magazine ? "[length(gun.magazine.stored_ammo)]/[gun.magazine.max_ammo]" : "brak magazynu"].</span>"
	if(aq_feeder)
		. += "<span class='notice'>Podajnik amunicji: [length(aq_feeder.stored_ammo)]/[aq_feeder.max_ammo] nabojów. Naboje, pudełko albo magazyn włożysz klikając nimi wieżyczkę.</span>"
	else
		. += "<span class='notice'>Nie ma podajnika amunicji: strzela tylko tym, co jest w magazynie broni.</span>"

/// Gotowa wieżyczka wartownicza z karabinem WT-550 i pełnym podajnikiem (do map, komory testowej i adminów)
/obj/machinery/porta_turret/aq_sentry/loaded
	installation = /obj/item/gun/ballistic/automatic/wt550

/obj/machinery/porta_turret/aq_sentry/loaded/Initialize(mapload)
	. = ..()
	var/obj/item/aq_turret_ammo_feeder/feeder = new(src)
	for(var/i in 1 to 40)
		feeder.aq_store_round(new /obj/item/ammo_casing/c46x30mm(feeder))
	aq_install_feeder(feeder)

/// Wieżyczka w zbrojowni: odkręcona i wyłączona, Żandarmeria wyciąga ją i przykręca kluczem tam, gdzie trzeba.
/// Łuk ostrzału ustawia się przy przykręcaniu w stronę, w którą patrzy osoba z kluczem.
/obj/machinery/porta_turret/aq_sentry/loaded/armory
	anchored = FALSE
	on = FALSE
	req_access = list(ACCESS_ARMORY)

/obj/machinery/porta_turret/aq_sentry/loaded/armory/Initialize(mapload)
	. = ..()
	// Odkręcona wieżyczka jest sama swoją osłoną, jak po odkręceniu kluczem
	QDEL_NULL(cover)
	invisibility = 0
	update_icon()

// ===== podajnik amunicji =====

/obj/item/aq_turret_ammo_feeder
	name = "podajnik amunicji wieżyczki"
	desc = "Pojemny zasobnik z mechanizmem, który sam dopełnia magazyn broni w wieżyczce wartowniczej. Mieści naboje jednego kalibru: włóż je pojedynczo albo przesyp z pudełka lub magazynu. Śrubokręt wysypuje zawartość."
	icon = 'icons/obj/ammo.dmi'
	icon_state = "10mmbox"
	color = "#9aa58a"
	w_class = WEIGHT_CLASS_NORMAL
	custom_materials = list(/datum/material/iron = 4000)
	/// Naboje w środku
	var/list/stored_ammo = list()
	/// Kaliber nabojów w środku (null, gdy pusty)
	var/stored_caliber
	var/max_ammo = 50

/obj/item/aq_turret_ammo_feeder/Destroy()
	QDEL_LIST(stored_ammo)
	return ..()

/obj/item/aq_turret_ammo_feeder/examine(mob/user)
	. = ..()
	. += "<span class='notice'>W środku: [length(stored_ammo)]/[max_ammo] nabojów[stored_caliber ? " (kaliber [stored_caliber])" : ""].</span>"

/// Wkłada nabój do podajnika. Zwraca TRUE, gdy się udało.
/obj/item/aq_turret_ammo_feeder/proc/aq_store_round(obj/item/ammo_casing/round)
	if(!round?.BB || length(stored_ammo) >= max_ammo)
		return FALSE
	if(stored_caliber && round.caliber != stored_caliber)
		return FALSE
	round.forceMove(src)
	stored_ammo += round
	stored_caliber = round.caliber
	return TRUE

/// Wyjmuje nabój (tylko podanego kalibru, jeśli podano)
/obj/item/aq_turret_ammo_feeder/proc/aq_take_round(caliber)
	if(!length(stored_ammo) || (caliber && stored_caliber != caliber))
		return null
	var/obj/item/ammo_casing/round = stored_ammo[length(stored_ammo)]
	stored_ammo -= round
	if(!length(stored_ammo))
		stored_caliber = null
	return round

/obj/item/aq_turret_ammo_feeder/attackby(obj/item/I, mob/user, params)
	if(I.tool_behaviour == TOOL_SCREWDRIVER)
		if(!length(stored_ammo))
			to_chat(user, "<span class='warning'>[src] jest pusty.</span>")
			return TRUE
		var/turf/drop = get_turf(src)
		for(var/obj/item/ammo_casing/round as anything in stored_ammo)
			round.forceMove(drop)
		stored_ammo.Cut()
		stored_caliber = null
		to_chat(user, "<span class='notice'>Wysypujesz naboje z [src].</span>")
		return TRUE
	if(istype(I, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/round = I
		if(!round.BB)
			to_chat(user, "<span class='warning'>To zużyta łuska.</span>")
			return TRUE
		if(stored_caliber && round.caliber != stored_caliber)
			to_chat(user, "<span class='warning'>Kaliber [round] nie pasuje do nabojów w [src].</span>")
			return TRUE
		if(length(stored_ammo) >= max_ammo)
			to_chat(user, "<span class='warning'>[src] jest pełny.</span>")
			return TRUE
		if(!user.temporarilyRemoveItemFromInventory(round))
			return TRUE
		aq_store_round(round)
		to_chat(user, "<span class='notice'>Wkładasz [round] do [src].</span>")
		playsound(src, 'sound/weapons/bulletinsert.ogg', 40, TRUE)
		return TRUE
	if(istype(I, /obj/item/ammo_box))
		var/obj/item/ammo_box/box = I
		var/moved = 0
		for(var/obj/item/ammo_casing/round as anything in box.stored_ammo.Copy())
			if(!round.BB)
				continue
			if(!aq_store_round(round))
				continue
			box.stored_ammo -= round
			moved++
		if(!moved)
			to_chat(user, "<span class='warning'>Nie da się przesypać nabojów z [box] do [src]: pusty, inny kaliber albo podajnik pełny.</span>")
			return TRUE
		box.update_icon()
		to_chat(user, "<span class='notice'>Przesypujesz naboje z [box] do [src] ([moved]). W podajniku: [length(stored_ammo)]/[max_ammo].</span>")
		playsound(src, 'sound/weapons/bulletinsert.ogg', 40, TRUE)
		return TRUE
	return ..()

// ===== budowa: rama wieżyczki przyjmuje broń palną i podajnik =====

/obj/machinery/porta_turret_construct
	/// Podajnik amunicji włożony razem z bronią palną
	var/obj/item/aq_turret_ammo_feeder/aq_feeder

/obj/machinery/porta_turret_construct/Destroy()
	QDEL_NULL(aq_feeder)
	return ..()

/obj/machinery/porta_turret_construct/attackby(obj/item/I, mob/user, params)
	switch(build_step)
		if(PTURRET_INTERNAL_ARMOUR_ON)
			if(istype(I, /obj/item/gun/ballistic))
				if(!user.transferItemToLoc(I, src))
					return
				installed_gun = I
				build_step = PTURRET_GUN_EQUIPPED
				to_chat(user, "<span class='notice'>Dodajesz [I] do wieżyczki. Teraz możesz włożyć podajnik amunicji, a potem czujnik zbliżeniowy.</span>")
				return
		if(PTURRET_GUN_EQUIPPED)
			if(istype(I, /obj/item/aq_turret_ammo_feeder))
				if(!istype(installed_gun, /obj/item/gun/ballistic))
					to_chat(user, "<span class='warning'>Podajnik amunicji pasuje tylko do broni palnej.</span>")
					return
				if(aq_feeder)
					to_chat(user, "<span class='warning'>W ramie już jest podajnik amunicji.</span>")
					return
				if(!user.transferItemToLoc(I, src))
					return
				aq_feeder = I
				to_chat(user, "<span class='notice'>Montujesz [I] przy broni w ramie wieżyczki.</span>")
				return
		if(PTURRET_START_EXTERNAL_ARMOUR)
			if(I.tool_behaviour == TOOL_WELDER && istype(installed_gun, /obj/item/gun/ballistic))
				aq_finish_sentry(I, user)
				return
	return ..()

/obj/machinery/porta_turret_construct/attack_hand(mob/user, list/modifiers)
	if(build_step == PTURRET_GUN_EQUIPPED && aq_feeder && Adjacent(user))
		aq_feeder.forceMove(loc)
		to_chat(user, "<span class='notice'>Wyjmujesz [aq_feeder] z ramy wieżyczki.</span>")
		aq_feeder = null
		return TRUE
	return ..()

/// Ostatni krok budowy z bronią palną: zamiast zwykłej wieżyczki powstaje wartownicza, zwrócona tam, gdzie patrzy budujący
/obj/machinery/porta_turret_construct/proc/aq_finish_sentry(obj/item/welder, mob/user)
	if(!welder.tool_start_check(user, amount = 5))
		return
	to_chat(user, "<span class='notice'>Zaczynasz przyspawywać pancerz wieżyczki...</span>")
	if(!welder.use_tool(src, user, 30, volume = 50, amount = 5))
		return
	if(build_step != PTURRET_START_EXTERNAL_ARMOUR || QDELETED(installed_gun))
		return
	build_step = PTURRET_EXTERNAL_ARMOUR_ON
	var/obj/machinery/porta_turret/aq_sentry/turret = new(loc)
	if(finish_name != initial(finish_name))
		turret.name = finish_name
	turret.setDir(user.dir)
	turret.aq_set_facing(user.dir)
	turret.setup(installed_gun)
	installed_gun = null
	if(aq_feeder)
		turret.aq_install_feeder(aq_feeder)
		aq_feeder = null
	to_chat(user, "<span class='notice'>Przyspawujesz pancerz. Wieżyczka wartownicza celuje w stronę, w którą patrzysz.</span>")
	qdel(src)

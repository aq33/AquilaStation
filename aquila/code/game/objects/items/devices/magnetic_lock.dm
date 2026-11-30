// Żandarmeria cz. 2 (E11): zamek magnetyczny na drzwi.
// Port Aurorastation/Aurora.3 code/game/objects/items/devices/magnetic_lock.dm.
// Sprite: Aurorastation/Aurora.3 icons/obj/magnetic_locks.dmi (stany działu Security, broken i nakładki),
// licencja CC BY-SA 3.0 → aquila/icons/obj/security/magnetic_lock.dmi.
// Różnice względem Aurory (decyzje D46–D48):
// - bez ogniwa i zasilania: zamek trzyma, dopóki ktoś go nie zdejmie, nie zhakuje albo nie zniszczy,
// - hakowanie spawarką od razu otwiera zamek (bez etapów z łomem, śrubokrętem i nożycami, bo nie ma ogniwa),
// - tylko pojedyncze drzwi (bez pytania o sąsiednie skrzydło), jedna wersja z dostępem Żandarmerii,
// - zniszczenie drzwi (rozbicie młotem, ładunek) zrywa zamek.
// Zamek to przedmiot, a zmienna na śluzie nie jest w zapisie trwałej struktury statku, więc nie przechodzi do następnej rundy.

/obj/machinery/door/airlock
	/// Zamek magnetyczny, który trzyma te drzwi zamknięte
	var/obj/item/aq_magnetic_lock/aq_maglock

/obj/machinery/door/airlock/open(forced = 0)
	if(aq_maglock)
		return FALSE
	return ..()

/obj/machinery/door/airlock/try_to_crowbar(obj/item/I, mob/living/user, forced = FALSE)
	if(aq_maglock)
		to_chat(user, "<span class='warning'>Zamek magnetyczny trzyma [src], ani drgnie!</span>")
		return
	return ..()

/obj/machinery/door/airlock/examine(mob/user)
	. = ..()
	if(aq_maglock)
		. += "<span class='warning'>Na drzwiach wisi zamek magnetyczny.</span>"

/obj/item/aq_magnetic_lock
	name = "zamek magnetyczny"
	desc = "Duży zamek na kartę, który przykręca się do zamkniętej śluzy i blokuje ją na amen. Zdejmie go karta Żandarmerii, spawarka (hakowanie) albo mocny cios."
	icon = 'aquila/icons/obj/security/magnetic_lock.dmi'
	icon_state = "inactive"
	w_class = WEIGHT_CLASS_NORMAL
	req_access = list(ACCESS_SECURITY)
	max_integrity = 150
	integrity_failure = 30
	armor = list("melee" = 0, "bullet" = 0, "laser" = 0, "energy" = 0, "bomb" = 50, "bio" = 0, "rad" = 0, "fire" = 50, "acid" = 50, "stamina" = 0, "bleed" = 0)
	alt_click_loot = FALSE
	/// Drzwi, które trzyma zamek
	var/obj/machinery/door/airlock/target
	/// Zablokowany zamek nie da się zdjąć ręką
	var/locked = TRUE
	/// Spawarka rozpruła obudowę: zamek nie trzyma blokady karty
	var/hacked = FALSE
	/// Zepsuty (emag, zniszczenie): do niczego się nie nada
	var/broken = FALSE
	/// Czas zakładania
	var/attach_time = 3.5 SECONDS
	/// Czas hakowania spawarką
	var/hack_time = 2.5 SECONDS
	/// Jak w Aurorze: ciosy słabsze niż 18 nie robią zamkowi krzywdy
	var/min_melee_damage = 18

/obj/item/aq_magnetic_lock/Destroy()
	detach(FALSE)
	return ..()

/obj/item/aq_magnetic_lock/examine(mob/user)
	. = ..()
	if(broken)
		. += "<span class='danger'>Jest zepsuty i do niczego się już nie nada.</span>"
		return
	if(hacked)
		. += "<span class='warning'>Obudowa jest rozpruta spawarką, blokada karty nie działa.</span>"
	else
		. += "<span class='notice'>Jest [locked ? "zablokowany" : "odblokowany"]. Przeciągnij kartę z dostępem Żandarmerii, żeby to zmienić.</span>"
	if(target)
		. += "<span class='notice'>Trzyma [target]. [locked ? "Najpierw trzeba go odblokować." : "Kliknij pustą ręką, żeby go zdjąć."]</span>"

/obj/item/aq_magnetic_lock/pre_attack(atom/A, mob/living/user, params)
	if(istype(A, /obj/machinery/door/airlock))
		INVOKE_ASYNC(src, PROC_REF(attach_to), A, user)
		return FALSE
	return ..()

/// Czy można przyczepić zamek do tych drzwi
/obj/item/aq_magnetic_lock/proc/check_target(obj/machinery/door/airlock/door, mob/user)
	if(broken)
		to_chat(user, "<span class='warning'>[src] jest zepsuty!</span>")
		return FALSE
	if(hacked)
		to_chat(user, "<span class='warning'>[src] brzęczy: najpierw trzeba zaspawać obudowę!</span>")
		return FALSE
	if(QDELETED(door) || door.aq_maglock)
		to_chat(user, "<span class='warning'>Na tych drzwiach już jest zamek magnetyczny!</span>")
		return FALSE
	if(!door.density || door.operating)
		to_chat(user, "<span class='warning'>[door] muszą być zamknięte, żeby przyczepić zamek!</span>")
		return FALSE
	if(door.panel_open)
		to_chat(user, "<span class='warning'>Najpierw zamknij panel serwisowy [door]!</span>")
		return FALSE
	if(!user.Adjacent(door))
		to_chat(user, "<span class='warning'>Musisz stać tuż przy [door]!</span>")
		return FALSE
	return TRUE

/// Zakładanie zamka na drzwi (zamek staje po stronie zakładającego)
/obj/item/aq_magnetic_lock/proc/attach_to(obj/machinery/door/airlock/door, mob/user)
	if(!check_target(door, user))
		return FALSE
	user.visible_message("<span class='notice'>[user] zaczyna przykręcać [src] do [door].</span>", \
		"<span class='notice'>Zaczynasz przykręcać [src] do [door]...</span>")
	if(!do_after(user, attach_time, TRUE, door) || !check_target(door, user))
		return FALSE
	var/direction = get_dir(user, door)
	if(!(direction in GLOB.cardinals))
		direction = turn(direction, -45)
	if(!user.temporarilyRemoveItemFromInventory(src))
		return FALSE
	forceMove(get_step(door, turn(direction, 180)))
	setDir(turn(direction, 180))
	lock_door(door)
	flick("deploy", src)
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	user.visible_message("<span class='notice'>[user] przykręca [src] do [door] i włącza go. Drzwi są zablokowane.</span>", \
		"<span class='notice'>Przykręcasz [src] do [door] i włączasz go. Drzwi są zablokowane.</span>")
	log_game("[key_name(user)] attached [src] to [door] at [AREACOORD(door)]")
	return TRUE

/// Blokuje drzwi (bez sprawdzeń, używa tego też test)
/obj/item/aq_magnetic_lock/proc/lock_door(obj/machinery/door/airlock/door)
	target = door
	door.aq_maglock = src
	anchored = TRUE
	layer = ABOVE_OBJ_LAYER
	locked = TRUE
	RegisterSignal(door, list(COMSIG_PARENT_QDELETING, COMSIG_MACHINERY_BROKEN), PROC_REF(on_door_lost))
	update_icon()

/// Zdejmuje zamek z drzwi
/obj/item/aq_magnetic_lock/proc/detach(animate = TRUE)
	if(!target)
		return
	UnregisterSignal(target, list(COMSIG_PARENT_QDELETING, COMSIG_MACHINERY_BROKEN))
	if(target.aq_maglock == src)
		target.aq_maglock = null
	target = null
	anchored = FALSE
	layer = initial(layer)
	setDir(SOUTH)
	if(animate && !QDELETED(src))
		flick("release", src)
	update_icon()

/obj/item/aq_magnetic_lock/proc/on_door_lost(datum/source)
	SIGNAL_HANDLER
	visible_message("<span class='warning'>[src] odpada od drzwi!</span>")
	detach(FALSE)

/obj/item/aq_magnetic_lock/update_icon()
	. = ..()
	cut_overlays()
	if(broken)
		icon_state = "broken"
		pixel_x = 0
		pixel_y = 0
		return
	if(target)
		icon_state = "active"
		var/turf/lock_turf = get_turf(src)
		var/turf/door_turf = get_turf(target)
		pixel_x = (door_turf.x - lock_turf.x) * world.icon_size
		pixel_y = (door_turf.y - lock_turf.y) * world.icon_size
	else
		icon_state = "inactive"
		pixel_x = 0
		pixel_y = 0
	if(hacked)
		add_overlay("overlay_hacked")
	else
		add_overlay(locked ? "overlay_locked" : "overlay_unlocked")

/obj/item/aq_magnetic_lock/attack_hand(mob/user, list/modifiers)
	if(target)
		add_fingerprint(user)
		if(locked && !hacked)
			to_chat(user, "<span class='warning'>[src] jest zablokowany i ani drgnie!</span>")
			return TRUE
		user.visible_message("<span class='notice'>[user] zdejmuje [src] z [target].</span>", \
			"<span class='notice'>Zdejmujesz [src] z [target].</span>")
		detach()
		return TRUE
	return ..()

/obj/item/aq_magnetic_lock/attackby(obj/item/I, mob/living/user, params)
	if(broken)
		return ..()
	if(I.GetID())
		if(hacked)
			to_chat(user, "<span class='warning'>Czytnik [src] jest rozpruty, karta nic nie da!</span>")
			return TRUE
		if(!check_access(I))
			playsound(src, 'sound/machines/buzz-sigh.ogg', 30, TRUE)
			to_chat(user, "<span class='warning'>[src] brzęczy: brak dostępu.</span>")
			return TRUE
		locked = !locked
		playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
		user.visible_message("<span class='notice'>[user] przeciąga kartę przez [src], który [locked ? "blokuje się" : "odblokowuje się"] z piknięciem.</span>", \
			"<span class='notice'>Przeciągasz kartę przez [src], który [locked ? "blokuje się" : "odblokowuje się"] z piknięciem.</span>")
		update_icon()
		return TRUE
	if(I.tool_behaviour == TOOL_WELDER && !user.combat_mode)
		INVOKE_ASYNC(src, PROC_REF(weld), I, user)
		return TRUE
	return ..()

/// Hakowanie spawarką: rozpruta obudowa zdejmuje blokadę karty, ponowne spawanie ją przywraca
/obj/item/aq_magnetic_lock/proc/weld(obj/item/I, mob/living/user)
	user.visible_message("<span class='notice'>[user] zaczyna spawać obudowę [src].</span>", \
		"<span class='notice'>Zaczynasz [hacked ? "naprawiać" : "rozpruwać"] obudowę [src]...</span>")
	add_overlay("overlay_welding")
	var/success = I.use_tool(src, user, hack_time, amount = 2, volume = 50)
	cut_overlay("overlay_welding")
	if(!success || broken)
		update_icon()
		return
	hacked = !hacked
	locked = !hacked
	to_chat(user, "<span class='notice'>[hacked ? "Rozpruwasz obudowę [src], blokada już nie trzyma." : "Naprawiasz obudowę [src]."]</span>")
	update_icon()

/obj/item/aq_magnetic_lock/run_obj_armor(damage_amount, damage_type, damage_flag = 0, attack_dir, armour_penetration = 0)
	if(damage_flag == "melee" && damage_amount < min_melee_damage)
		return 0
	return ..()

/obj/item/aq_magnetic_lock/emag_act(mob/user)
	if(broken)
		return
	visible_message("<span class='danger'>[src] sypie iskrami[target ? " i odpada od drzwi" : ""]!</span>")
	break_lock()

/obj/item/aq_magnetic_lock/obj_break(damage_flag)
	. = ..()
	if(!broken)
		visible_message("<span class='danger'>[src] sypie iskrami[target ? " i odpada od drzwi" : ""]! Do niczego się już nie nada.</span>")
		break_lock()

/// Zepsuty zamek odpada i nie da się go użyć
/obj/item/aq_magnetic_lock/proc/break_lock()
	broken = TRUE
	do_sparks(3, TRUE, src)
	detach(FALSE)
	update_icon()

/datum/design/aq_magnetic_lock
	name = "Zamek magnetyczny"
	desc = "Zamek na kartę Żandarmerii, który blokuje zamkniętą śluzę."
	id = "aq_magnetic_lock"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 6000, /datum/material/glass = 1000, /datum/material/silver = 1000)
	build_path = /obj/item/aq_magnetic_lock
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/sec_basic/New()
	. = ..()
	design_ids += "aq_magnetic_lock"

// Gotowa sztuka w każdej szafce żandarma
/obj/structure/closet/secure_closet/security/PopulateContents()
	..()
	new /obj/item/aq_magnetic_lock(src)

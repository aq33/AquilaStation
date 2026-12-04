// Żandarmeria cz. 2 (B10): młot taranujący do wyważania drzwi.
// Port NovaSector/NovaSector modular_nova/modules/sec_haul/code/security_clothing/breaching_hammer.dm.
// Sprite: NovaSector/NovaSector modular_nova/modules/sec_haul/icons/peacekeeper/peacekeeper_items.dmi
// i baton/peacekeeper_baton_lefthand.dmi, peacekeeper_baton_righthand.dmi (stan peacekeeper_hammer),
// licencja CC BY-SA 3.0 → aquila/icons/obj/security/breaching_hammer.dmi, aquila/icons/mob/inhands/equipment/breaching_hammer_*.dmi.
// Różnice względem Novy (decyzja D49):
// - obsługuje go jedna osoba, wolniej: 30 obrażeń co 2 s, zwykła śluza pęka po ok. 16 s,
// - drzwi nie znikają: zostają rozbite (stan BROKEN, do naprawy spawarką) i otwarte, więc trwała struktura statku ich nie gubi,
// - bez elementu „mauling” (wolniejsze, mocniejsze ciosy w ludzi).

/obj/item/melee/aq_breaching_hammer
	name = "młot taranujący"
	desc = "Młot z kompozytu metalu i tworzywa do wyważania drzwi. Kliknij nim śluzę i nie odchodź: po kilkunastu sekundach uderzeń drzwi pękają i zostają otwarte."
	icon = 'aquila/icons/obj/security/breaching_hammer.dmi'
	icon_state = "breaching_hammer"
	item_state = "breaching_hammer"
	lefthand_file = 'aquila/icons/mob/inhands/equipment/breaching_hammer_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/equipment/breaching_hammer_righthand.dmi'
	slot_flags = ITEM_SLOT_BELT
	force = 15
	throwforce = 10
	w_class = WEIGHT_CLASS_NORMAL
	attack_verb = list("wali", "taranuje", "grzmoci", "tłucze")
	hitsound = 'sound/weapons/genhit2.ogg'
	/// Przerwa między uderzeniami w drzwi
	var/breaching_delay = 2 SECONDS
	/// Obrażenia drzwi na uderzenie (bez pancerza drzwi, jak w Novie)
	var/breaching_damage = 30
	/// Właśnie wyważamy
	var/breaching = FALSE

/obj/item/melee/aq_breaching_hammer/pre_attack(atom/A, mob/living/user, params)
	if(istype(A, /obj/machinery/door/airlock))
		if(!breaching)
			INVOKE_ASYNC(src, PROC_REF(breach), A, user)
		return FALSE
	return ..()

/// Wyważanie: uderzenia co breaching_delay, aż drzwi pękną, potem otwarcie siłą. TRUE, gdy drzwi puściły
/obj/item/melee/aq_breaching_hammer/proc/breach(obj/machinery/door/airlock/door, mob/living/user)
	if(breaching || QDELETED(door))
		return FALSE
	if(door.density == FALSE)
		to_chat(user, "<span class='warning'>[door] są już otwarte.</span>")
		return FALSE
	breaching = TRUE
	user.visible_message("<span class='warning'>[user] bierze zamach [src] na [door]!</span>", \
		"<span class='notice'>Zaczynasz wyważać [door]. Nie odchodź.</span>")
	while(!QDELETED(door) && !(door.machine_stat & BROKEN))
		if(QDELETED(user) || user.stat || !user.Adjacent(door) || user.get_active_held_item() != src)
			break
		if(!do_after(user, breaching_delay, TRUE, door))
			break
		if(QDELETED(door))
			break
		user.do_attack_animation(door)
		playsound(door, 'sound/effects/bang.ogg', 70, TRUE)
		// Nie dobijamy do zera: drzwi mają pęknąć, nie zniknąć
		var/integrity_before = door.obj_integrity
		door.take_damage(min(breaching_damage, door.obj_integrity - 1), BRUTE, 0, FALSE)
		if(!QDELETED(door) && door.obj_integrity >= integrity_before)
			to_chat(user, "<span class='warning'>[door] nawet nie drgną!</span>")
			break
	breaching = FALSE
	if(QDELETED(door) || !(door.machine_stat & BROKEN))
		return FALSE
	user.visible_message("<span class='danger'>[user] rozbija [door]!</span>", \
		"<span class='danger'>Rozbijasz [door]!</span>")
	log_combat(user, door, "breached", src)
	door.aq_breach_open()
	return TRUE

/// Rozbite drzwi puszczają rygle i spoiny, a potem otwierają się siłą
/obj/machinery/door/airlock/proc/aq_breach_open()
	welded = FALSE
	if(locked)
		unlock()
	INVOKE_ASYNC(src, PROC_REF(open), 2)

// Szafka Naczelnika (dostęp zbrojowni)
/obj/structure/closet/secure_closet/warden/PopulateContents()
	..()
	new /obj/item/melee/aq_breaching_hammer(src)

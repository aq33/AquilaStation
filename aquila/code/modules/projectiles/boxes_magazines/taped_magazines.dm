// AQUILA - magazynki sklejone taśmą (pomysł: cmss13-devs/cmss13#12760, „jungle style”).
// Taśma klejąca na magazynek, trzymając w drugiej ręce drugi taki sam: para sklejona. Drugi magazynek siedzi w pierwszym
// (aq_taped_mag) i jeździ z nim do broni. Wyjęcie pustego magazynka z broni (użycie broni w ręce) od razu odwraca parę
// i wkłada drugi magazynek, zamiast wyrzucać pusty do ręki. Alt+klik na parze ją rozkleja.

/// Ile trwa sklejanie pary
#define AQ_MAGAZINE_TAPE_TIME (2 SECONDS)

/obj/item/ammo_box/magazine
	/// Drugi magazynek pary, przyklejony do tego (leży w jego contents)
	var/obj/item/ammo_box/magazine/aq_taped_mag
	/// Nakładki pary: drugi magazynek pod spodem i pasek taśmy
	var/mutable_appearance/aq_tape_underlay
	var/mutable_appearance/aq_tape_overlay

/obj/item/ammo_box/magazine/Destroy()
	aq_untape_visuals()
	QDEL_NULL(aq_taped_mag)
	return ..()

/// Czy ten magazynek da się skleić z drugim
/obj/item/ammo_box/magazine/proc/aq_can_tape_with(obj/item/ammo_box/magazine/other)
	if(!istype(other) || other == src || other.type != type)
		return FALSE
	if(istype(src, /obj/item/ammo_box/magazine/internal))
		return FALSE
	return !aq_taped_mag && !other.aq_taped_mag && !istype(loc, /obj/item/gun) && !istype(other.loc, /obj/item/gun)

/// Skleja ten magazynek z drugim (drugi trafia do środka)
/obj/item/ammo_box/magazine/proc/aq_tape_together(obj/item/ammo_box/magazine/other)
	if(!aq_can_tape_with(other))
		return FALSE
	other.forceMove(src)
	aq_taped_mag = other
	aq_update_tape_visuals()
	return TRUE

/// Rozkleja parę i zwraca drugi magazynek (leży już obok albo w ręce użytkownika)
/obj/item/ammo_box/magazine/proc/aq_untape(mob/user)
	var/obj/item/ammo_box/magazine/other = aq_taped_mag
	if(!other)
		return null
	aq_taped_mag = null
	other.forceMove(drop_location())
	if(user)
		user.put_in_hands(other)
	aq_update_tape_visuals()
	return other

/obj/item/ammo_box/magazine/proc/aq_untape_visuals()
	if(aq_tape_underlay)
		underlays -= aq_tape_underlay
		aq_tape_underlay = null
	if(aq_tape_overlay)
		cut_overlay(aq_tape_overlay)
		aq_tape_overlay = null

/obj/item/ammo_box/magazine/proc/aq_update_tape_visuals()
	aq_untape_visuals()
	if(!aq_taped_mag)
		return
	aq_tape_underlay = mutable_appearance(aq_taped_mag.icon, aq_taped_mag.icon_state)
	aq_tape_underlay.pixel_x = 3
	aq_tape_underlay.pixel_y = -2
	underlays += aq_tape_underlay
	aq_tape_overlay = mutable_appearance('aquila/icons/obj/ammo/magazine_tape.dmi', "band")
	add_overlay(aq_tape_overlay)

/obj/item/ammo_box/magazine/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == aq_taped_mag)
		aq_taped_mag = null
		aq_update_tape_visuals()

/obj/item/ammo_box/magazine/attackby(obj/item/A, mob/user, params, silent = FALSE, replace_spent = 0)
	if(istype(A, /obj/item/stack/sticky_tape) && !istype(src, /obj/item/ammo_box/magazine/internal))
		aq_tape_with_held(A, user)
		return TRUE
	return ..()

/// Taśma w jednej ręce, drugi taki sam magazynek w drugiej
/obj/item/ammo_box/magazine/proc/aq_tape_with_held(obj/item/stack/sticky_tape/tape, mob/user)
	if(aq_taped_mag)
		to_chat(user, "<span class='warning'>[src] jest już sklejony z drugim magazynkiem.</span>")
		return
	var/obj/item/ammo_box/magazine/other
	for(var/obj/item/ammo_box/magazine/held in user.held_items)
		if(held != src && aq_can_tape_with(held))
			other = held
			break
	if(!other)
		to_chat(user, "<span class='warning'>Żeby skleić parę, trzymaj w drugiej ręce drugi taki sam magazynek.</span>")
		return
	to_chat(user, "<span class='notice'>Zaczynasz sklejać [src] taśmą z drugim magazynkiem.</span>")
	if(!do_after(user, AQ_MAGAZINE_TAPE_TIME, target = src))
		return
	if(!user.is_holding(other) || !aq_can_tape_with(other) || tape.get_amount() < 1)
		return
	if(!user.temporarilyRemoveItemFromInventory(other))
		return
	if(!tape.use(1))
		user.put_in_hands(other)
		return
	aq_tape_together(other)
	playsound(src, 'sound/surgery/tape_flip.ogg', 50, TRUE)
	to_chat(user, "<span class='notice'>Sklejasz [src] taśmą z drugim magazynkiem. Wyjęcie pustego z broni od razu włoży drugi.</span>")

/obj/item/ammo_box/magazine/AltClick(mob/user)
	if(!aq_taped_mag || !user.canUseTopic(src, BE_CLOSE, NO_DEXTERY))
		return ..()
	aq_untape(user)
	playsound(src, 'sound/items/poster_ripped.ogg', 40, TRUE)
	to_chat(user, "<span class='notice'>Zrywasz taśmę i rozdzielasz magazynki.</span>")

/// Bez pary Alt+klik otwiera okno kafelka jak przy każdym przedmiocie
/obj/item/ammo_box/magazine/opens_loot_panel()
	return !aq_taped_mag

/obj/item/ammo_box/magazine/examine(mob/user)
	. = ..()
	if(aq_taped_mag)
		. += "<span class='notice'>Sklejony taśmą z drugim magazynkiem (naboje: [aq_taped_mag.ammo_count(FALSE)]). Alt+klik rozkleja parę.</span>"
	else if(!istype(src, /obj/item/ammo_box/magazine/internal))
		. += "<span class='notice'>Taśmą klejącą można go skleić z drugim takim samym magazynkiem trzymanym w drugiej ręce.</span>"

/// Odwraca parę w broni: pusty magazynek zostaje przyklejony, drugi wchodzi do broni. Zwraca TRUE, jeśli się udało.
/obj/item/gun/ballistic/proc/aq_flip_taped_magazine(mob/user)
	var/obj/item/ammo_box/magazine/spent = magazine
	var/obj/item/ammo_box/magazine/fresh = spent?.aq_taped_mag
	if(!fresh || !fresh.ammo_count(FALSE))
		return FALSE
	if(bolt_type == BOLT_TYPE_OPEN)
		chambered = null
	spent.aq_taped_mag = null
	fresh.forceMove(src)
	spent.update_icon() // strzelanie nie odświeża ikony magazynka, a podkład pary bierze jego wygląd
	spent.aq_update_tape_visuals()
	magazine = fresh
	spent.forceMove(fresh)
	fresh.aq_taped_mag = spent
	fresh.aq_update_tape_visuals()
	playsound(src, load_empty_sound, load_sound_volume, load_sound_vary)
	if(bolt_type == BOLT_TYPE_OPEN && !bolt_locked)
		chamber_round(TRUE)
	if(user)
		to_chat(user, "<span class='notice'>Odwracasz sklejoną parę i wkładasz drugi magazynek do [src].</span>")
	update_icon()
	return TRUE

/obj/item/gun/ballistic/eject_magazine(mob/user, display_message = TRUE, obj/item/ammo_box/magazine/tac_load = null)
	if(!tac_load && magazine && !magazine.ammo_count(FALSE) && aq_flip_taped_magazine(user))
		return
	return ..()

/obj/item/gun/ballistic/examine(mob/user)
	. = ..()
	if(magazine?.aq_taped_mag)
		. += "<span class='notice'>Do magazynka jest przyklejony drugi (naboje: [magazine.aq_taped_mag.ammo_count(FALSE)]).</span>"

#undef AQ_MAGAZINE_TAPE_TIME

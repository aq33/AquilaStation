// AQUILA - zapieczętowana koperta na tajne dokumenty (port /obj/item/folder/biscuit z tgstation, „biscuit card”).
// Z autolatu wychodzi otwarta (/unsealed). Wkłada się do niej papiery i raz pieczętuje w ręce. Żeby zajrzeć do środka,
// trzeba ją rozerwać i tego nie da się cofnąć, więc od razu widać, że ktoś ją otwierał.

/obj/item/folder/biscuit
	name = "zapieczętowana koperta"
	desc = "Plastikowa koperta na dokumenty. Na odwrocie dużymi literami: <b>NIE JEŚĆ</b>."
	icon = 'aquila/icons/obj/service/paper_biscuit.dmi'
	icon_state = "paperbiscuit"
	bg_color = "#ffffff"
	w_class = WEIGHT_CLASS_TINY
	max_integrity = 130
	drop_sound = 'sound/items/handling/disk_drop.ogg'
	pickup_sound = 'sound/items/handling/disk_pickup.ogg'
	/// Czy koperta jest rozerwana (otwarta)
	var/cracked = FALSE

/obj/item/folder/biscuit/update_overlays()
	. = ..()
	if(length(contents)) //This is to prevent the unsealed biscuit from having the folder_paper overlay when it gets sealed
		. -= "folder_paper"
		if(cracked) //Shows overlay only when it has contents and is cracked open
			. += "paperbiscuit_paper"

/// Sprawdza, czy koperta jest już rozerwana
/obj/item/folder/biscuit/proc/crack_check(mob/user)
	if(cracked)
		return TRUE
	balloon_alert(user, "najpierw ją rozerwij!")
	return FALSE

/obj/item/folder/biscuit/examine(mob/user)
	. = ..()
	if(cracked)
		. += "<span class='notice'>Jest rozerwana.</span>"
	else
		// Zamknięta koperta nie zdradza, co jest w środku
		if(length(contents))
			. -= "<span class='notice'>Alt-klik, by wyjąć [contents[1]].</span>"
		. += "<span class='notice'>Żeby dostać się do zawartości, trzeba ją rozerwać.</span>"

//The next few checks are done to prevent you from reaching the contents or putting anything inside when it's not cracked open
/obj/item/folder/biscuit/remove_item(obj/item/I, mob/user)
	if(!crack_check(user))
		return
	return ..()

/obj/item/folder/biscuit/attackby(obj/item/W, mob/user, params)
	if((istype(W, /obj/item/paper) || istype(W, /obj/item/photo) || istype(W, /obj/item/documents)) && !crack_check(user))
		return
	return ..()

/obj/item/folder/biscuit/ui_interact(mob/user, datum/tgui/ui)
	if(!cracked)
		return
	return ..()

/obj/item/folder/biscuit/attack_self(mob/user)
	add_fingerprint(user)
	if(!cracked)
		if(tgui_alert(user, "Czy chcesz ją rozerwać?", "Rozrywanie koperty", list("Tak", "Nie")) != "Tak")
			return
		if(cracked || !user.canUseTopic(src, BE_CLOSE))
			return
		crack(user)

	ui_interact(user)

/// Rozrywa kopertę: od teraz jest otwarta na zawsze
/obj/item/folder/biscuit/proc/crack(mob/user)
	cracked = TRUE
	if(user)
		playsound(get_turf(user), 'aquila/sound/items/paper_biscuit/biscuit_crack.ogg', 60)
	icon_state = "[icon_state]_cracked"
	update_icon()

/// Poufna koperta Nanotrasen: niebieska, z logo NT
/obj/item/folder/biscuit/confidential
	name = "poufna zapieczętowana koperta"
	desc = "Poufna koperta na dokumenty. Gustowny niebieski kolor i logo NT z przodu sprawiają, że wygląda trochę jak tabliczka czekolady. Na odwrocie dużymi literami: <b>NIE JEŚĆ</b>."
	icon_state = "paperbiscuit_secret"
	bg_color = "#355e9f"

//Biscuits which start open. Used for crafting, printing, and such
/obj/item/folder/biscuit/unsealed
	name = "koperta do zapieczętowania"
	icon_state = "paperbiscuit_cracked"
	cracked = TRUE
	///Was the biscuit already sealed by players? Prevents re-sealing after use
	var/has_been_sealed = FALSE
	///What is the sprite for when it's sealed? It starts unsealed, so needs a sprite for when it's sealed.
	var/sealed_icon = "paperbiscuit"

/obj/item/folder/biscuit/unsealed/examine(mob/user)
	. = ..()
	if(!has_been_sealed)
		. += "<span class='notice'>Można ją zapieczętować <b>w ręce</b>. Po zapieczętowaniu do zawartości dostanie się tylko ten, kto ją rozerwie, a tego nie da się cofnąć.</span>"

//Asks if you want to seal the biscuit, after you do that it behaves like a normal paper biscuit.
/obj/item/folder/biscuit/unsealed/attack_self(mob/user)
	add_fingerprint(user)
	if(!cracked)
		return ..()
	if(has_been_sealed)
		return ..()
	if(tgui_alert(user, "Czy chcesz ją zapieczętować? Da się to zrobić tylko raz.", "Pieczętowanie koperty", list("Tak", "Nie")) != "Tak")
		return
	if(has_been_sealed || !user.canUseTopic(src, BE_CLOSE))
		return
	seal(user)

/// Pieczętuje kopertę: od teraz zachowuje się jak zwykła zamknięta koperta
/obj/item/folder/biscuit/unsealed/proc/seal(mob/user)
	cracked = FALSE
	has_been_sealed = TRUE
	SStgui.close_uis(src)
	if(user)
		playsound(get_turf(user), 'aquila/sound/items/paper_biscuit/biscuit_seal.ogg', 60)
	icon_state = "[sealed_icon]"
	update_icon()

/obj/item/folder/biscuit/unsealed/confidential
	name = "poufna koperta do zapieczętowania"
	desc = "Poufna koperta na dokumenty. Gustowny niebieski kolor i logo NT z przodu sprawiają, że wygląda trochę jak tabliczka czekolady. Na odwrocie dużymi literami: <b>NIE JEŚĆ</b>."
	icon_state = "paperbiscuit_secret_cracked"
	bg_color = "#355e9f"
	sealed_icon = "paperbiscuit_secret"

/datum/design/paper_biscuit
	name = "Koperta do zapieczętowania"
	desc = "Koperta, w której można zapieczętować dokumenty. Po zapieczętowaniu otworzy ją tylko ten, kto ją rozerwie, i tego nie da się cofnąć."
	id = "biscuit"
	build_type = AUTOLATHE
	materials = list(/datum/material/plastic = 40)
	build_path = /obj/item/folder/biscuit/unsealed
	category = list("initial", "Misc")

/datum/design/paper_biscuit_confidential
	name = "Poufna koperta do zapieczętowania"
	desc = "Koperta na poufne dokumenty Nanotrasen. Po zapieczętowaniu otworzy ją tylko ten, kto ją rozerwie, i tego nie da się cofnąć."
	id = "confidential_biscuit"
	build_type = AUTOLATHE
	materials = list(/datum/material/plastic = 60)
	build_path = /obj/item/folder/biscuit/unsealed/confidential
	category = list("hacked", "Misc")

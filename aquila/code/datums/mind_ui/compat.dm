// AQUILA - mind_ui na umyśle i mobie oraz helpery, których potrzebuje (wyniesione z portu Cult 4 po powrocie starego kultu).

// ---- mind_ui: przechowywane w umyśle, nie w mobie ----

/datum/mind
	///Aktywne mind_ui tego umysłu (uniqueID => /datum/mind_ui)
	var/list/active_uis = list()

/datum/mind/Destroy()
	RemoveAllUIs()
	QDEL_LIST_ASSOC_VAL(active_uis)
	return ..()

/// Ponownie wysyła wszystkie mind_ui do client.screen (po Login)
/datum/mind/proc/ResendAllUIs()
	for (var/mind_ui in active_uis)
		var/datum/mind_ui/ui = active_uis[mind_ui]
		ui.SendToClient()

/// Zdejmuje wszystkie mind_ui z client.screen (przy Logout)
/datum/mind/proc/RemoveAllUIs()
	for (var/mind_ui in active_uis)
		var/datum/mind_ui/ui = active_uis[mind_ui]
		ui.RemoveFromClient()

/datum/mind/proc/DisplayUI(ui_ID)
	init_mind_ui()
	var/datum/mind_ui/ui
	if (ui_ID in active_uis)
		ui = active_uis[ui_ID]
	else
		if (!(ui_ID in GLOB.mind_ui_id_to_type))
			return
		var/ui_type = GLOB.mind_ui_id_to_type[ui_ID]
		ui = new ui_type(src)
	if (QDELETED(ui))
		return
	if(!ui.Valid())
		ui.Hide()
	else
		ui.Display()

/datum/mind/proc/HideUI(ui_ID)
	if (ui_ID in active_uis)
		var/datum/mind_ui/ui = active_uis[ui_ID]
		ui.Hide()

/datum/mind/proc/UpdateUIScreenLoc()
	for (var/mind_ui in active_uis)
		var/datum/mind_ui/ui = active_uis[mind_ui]
		ui.UpdateUIScreenLoc()

/mob/proc/ResendAllUIs()
	if (mind)
		mind.ResendAllUIs()

/mob/proc/RemoveAllUIs()
	if (mind)
		mind.RemoveAllUIs()

/mob/proc/DisplayUI(ui_ID)
	if (mind)
		mind.DisplayUI(ui_ID)

/mob/proc/HideUI(ui_ID)
	if (mind)
		mind.HideUI(ui_ID)

/mob/proc/UpdateUIScreenLoc()
	if (mind)
		mind.UpdateUIScreenLoc()

/mob/proc/UpdateUIElementIcon(element_type)
	if (client)
		var/obj/abstract/mind_ui_element/element = locate(element_type) in client.screen
		if (element)
			element.UpdateIcon()

/mob/proc/UpdateAllElementIcons()
	if (client)
		for (var/obj/abstract/mind_ui_element/element in client.screen)
			element.UpdateIcon()

/mob/living/Login()
	. = ..()
	ResendAllUIs()

/mob/living/Logout()
	RemoveAllUIs()
	return ..()

/client/MouseDown(object, location, control, params)
	if(istype(object, /obj/abstract/mind_ui_element/hoverable/movable))
		var/obj/abstract/mind_ui_element/hoverable/movable/ui_object = object
		ui_object.MouseDown(location, control, params)
	return ..()

// Bez ciała ta definicja przykrywała całe MouseUp (koniec ognia automatycznego i sterowania okrętem w drag_drop.dm,
// koniec przeciągania w siatce plecaka, puszczenie przycisku w minigrze wędkarskiej)
/client/MouseUp(object, location, control, params)
	if(istype(object, /obj/abstract/mind_ui_element/hoverable/movable))
		var/obj/abstract/mind_ui_element/hoverable/movable/ui_object = object
		ui_object.MouseUp(location, control, params)
	return ..()

// ---- /obj/abstract ----
// W vg to baza obiektów, które nie biorą udziału w grze (elementy mind_ui w client.screen, znaczniki).
// U nas nie ma takiego typu, więc definiujemy go tutaj, żeby nic go nie niszczyło ani nie przesuwało.
/obj/abstract
	anchored = TRUE
	density = FALSE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/abstract/ex_act(severity, target)
	return

/obj/abstract/singularity_act()
	return

/obj/abstract/singularity_pull(S, current_size)
	return

// ---- helpery screen_loc z nowszego tg (code/__HELPERS/screen_objs.dm) ----

/// Zamienia screen_loc ("CENTER:-12,BOTTOM:39", "3:10,15:29"...) na przesunięcie w pikselach od lewego dolnego rogu: list(x, y)
/proc/screen_loc_to_offset(screen_loc, view)
	if(!screen_loc)
		return list(64, 64)
	var/list/view_size = getviewsize(view) // AQUILA - u nas nie ma view_to_pixels(), liczymy piksele na miejscu
	view_size[1] *= world.icon_size
	view_size[2] *= world.icon_size
	var/x = 0
	var/y = 0
	if(findtext(screen_loc, "EAST"))
		x += view_size[1]
	if(findtext(screen_loc, "WEST"))
		x += world.icon_size
	if(findtext(screen_loc, "NORTH"))
		y += view_size[2]
	if(findtext(screen_loc, "SOUTH"))
		y += world.icon_size

	var/list/x_and_y = splittext(screen_loc, ",")

	var/list/x_pack = splittext(x_and_y[1], ":")
	var/list/y_pack = splittext(x_and_y[2], ":")

	var/x_coord = x_pack[1]
	var/y_coord = y_pack[1]

	if (findtext(x_coord, "CENTER"))
		x += view_size[1] / 2

	if (findtext(y_coord, "CENTER"))
		y += view_size[2] / 2

	x_coord = text2num(cut_relative_direction(x_coord))
	y_coord = text2num(cut_relative_direction(y_coord))

	x += x_coord * world.icon_size
	y += y_coord * world.icon_size

	if(length(x_pack) > 1)
		x += text2num(x_pack[2])
	if(length(y_pack) > 1)
		y += text2num(y_pack[2])
	return list(x, y)

/// Wycina z fragmentu screen_loc słowa kierunków (CENTER, NORTH, LEFT...)
/proc/cut_relative_direction(fragment)
	var/static/regex/regex = regex(@"([A-Z])\w+", "g")
	return regex.Replace(fragment, "")


/proc/locate_team(type)
	return locate(type) in GLOB.antagonist_teams

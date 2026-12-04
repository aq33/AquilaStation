/obj/item/radio/intercom
	name = "interkom pokładowy" //NSV13 - Intercoms renamed
	desc = "Mów przez to."
	icon_state = "intercom"
	anchored = TRUE
	w_class = WEIGHT_CLASS_BULKY
	canhear_range = 2
	dog_fashion = null
	unscrewed = FALSE
	layer = ABOVE_WINDOW_LAYER

/obj/item/radio/intercom/unscrewed
	unscrewed = TRUE

/obj/item/radio/intercom/Initialize(mapload, ndir, building)
	. = ..()
	if(building)
		setDir(ndir)
	var/area/current_area = get_area(src)
	if(!current_area)
		return
	RegisterSignal(current_area, COMSIG_AREA_POWER_CHANGE, PROC_REF(AreaPowerCheck))

/obj/item/radio/intercom/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Gdy jesteś w pobliżu, użyj [MODE_TOKEN_INTERCOM], by mówić do niego.</span>"
	if(!unscrewed)
		. += "<span class='notice'>Jest <b>przykręcony</b> do ściany.</span>"
	else
		. += "<span class='notice'>Jest <i>odkręcony</i> od ściany i można go <b>zdjąć</b>.</span>"

/obj/item/radio/intercom/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour == TOOL_SCREWDRIVER)
		if(unscrewed)
			user.visible_message("<span class='notice'>[user] zaczyna dokręcać śruby [src]...</span>", "<span class='notice'>Zaczynasz przykręcać [src]...</span>")
			if(I.use_tool(src, user, 30, volume=50))
				user.visible_message("<span class='notice'>[user] dokręca śruby [src]!</span>", "<span class='notice'>Dokręcasz śruby [src].</span>")
				unscrewed = FALSE
		else
			user.visible_message("<span class='notice'>[user] zaczyna luzować śruby [src]...</span>", "<span class='notice'>Zaczynasz odkręcać [src]...</span>")
			if(I.use_tool(src, user, 40, volume=50))
				user.visible_message("<span class='notice'>[user] luzuje śruby [src]!</span>", "<span class='notice'>Odkręcasz [src], luzując go od ściany.</span>")
				unscrewed = TRUE
		return
	else if(I.tool_behaviour == TOOL_WRENCH)
		if(!unscrewed)
			to_chat(user, "<span class='warning'>Najpierw musisz odkręcić [src] od ściany!</span>")
			return
		user.visible_message("<span class='notice'>[user] zaczyna odczepiać [src]...</span>", "<span class='notice'>Zaczynasz odczepiać [src]...</span>")
		I.play_tool_sound(src)
		if(I.use_tool(src, user, 80))
			user.visible_message("<span class='notice'>[user] unsecures [src]!</span>", "<span class='notice'>Zdejmujesz [src] ze ściany.</span>")
			playsound(src, 'sound/items/deconstruct.ogg', 50, 1)
			new aq_frame_type(get_turf(src)) // AQ EDIT - konfesjonał zostawia własną ramę (aquila/code/modules/religion/konfesjonal.dm)
			qdel(src)
		return
	return ..()

/obj/item/radio/intercom/attack_ai(mob/user)
	interact(user)

/obj/item/radio/intercom/attack_paw(mob/user)
	return attack_hand(user)

/obj/item/radio/intercom/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	interact(user)

/obj/item/radio/intercom/interact(mob/user)
	..()
	ui_interact(user)

/obj/item/radio/intercom/ui_state(mob/user)
	if(issilicon(user)) // Silicons can't use physical state remotely
		return GLOB.default_state

	return GLOB.physical_state // But monkeys can't use default state, and they can already use hotkeys

/obj/item/radio/intercom/can_receive(freq, level)
	if(!on)
		return FALSE
	if(wires.is_cut(WIRE_RX))
		return FALSE
	if(!(0 in level))
		var/turf/position = get_turf(src)
		if(isnull(position) || !(position.get_virtual_z_level() in level))
			return FALSE
	if(!listening)
		return FALSE
	if(freq == FREQ_SYNDICATE)
		if(!(syndie || hearall))
			return FALSE//Prevents broadcast of messages over devices lacking the encryption

	return TRUE


/obj/item/radio/intercom/Hear(message, atom/movable/speaker, message_langs, raw_message, radio_freq, list/spans, list/message_mods = list())
	if(message_mods[RADIO_EXTENSION] == MODE_INTERCOM)
		return  // Avoid hearing the same thing twice
	return ..()

/obj/item/radio/intercom/emp_act(severity)
	. = ..() // Parent call here will set `on` to FALSE.
	update_icon()

/obj/item/radio/intercom/end_emp_effect(curremp)
	. = ..()
	AreaPowerCheck() // Make sure the area/local APC is powered first before we actually turn back on.

/obj/item/radio/intercom/update_icon()
	. = ..()
	if(on)
		icon_state = initial(icon_state)
	else
		icon_state = "intercom-p"
	cut_overlays()
	if(listening)
		add_overlay("intercom-mic")
	if(broadcasting)
		add_overlay("intercom-bc")

/obj/item/radio/intercom/ui_act(action, params, datum/tgui/ui)
	. = ..()
	update_icon()

/obj/item/radio/intercom/AltClick(mob/user)
	. = ..()
	update_icon()

/obj/item/radio/intercom/CtrlShiftClick(mob/user)
	. = ..()
	update_icon()

/**
 * Proc called whenever the intercom's area loses or gains power. Responsible for setting the `on` variable and calling `update_icon()`.
 *
 * Normally called after the intercom's area receives the `COMSIG_AREA_POWER_CHANGE` signal, but it can also be called directly.
 * Arguments:
 * * source - the area that just had a power change.
 */
/obj/item/radio/intercom/proc/AreaPowerCheck(datum/source)
	SIGNAL_HANDLER

	var/area/current_area = get_area(src)
	if(!current_area)
		on = FALSE
	else
		on = current_area.powered(AREA_USAGE_EQUIP) // set "on" to the equipment power status of our area.
	update_icon()

/obj/item/radio/intercom/add_blood_DNA(list/blood_dna)
	return FALSE

//Created through the autolathe or through deconstructing intercoms. Can be applied to wall to make a new intercom on it!
/obj/item/wallframe/intercom
	name = "rama interkomu"
	desc = "Gotowy do użycia interkom. Wystarczy przyłożyć go do ściany i przykręcić!"
	icon_state = "intercom"
	result_path = /obj/item/radio/intercom/unscrewed
	pixel_shift = 29
	inverse = TRUE
	custom_materials = list(/datum/material/iron = 75, /datum/material/glass = 25)

/obj/item/radio/intercom/directional/north //NSV13 Start - Directional intercoms for mapping
	dir = NORTH
	pixel_y = 20

/obj/item/radio/intercom/directional/south
	dir = SOUTH
	pixel_y = -28

/obj/item/radio/intercom/directional/west
	dir = WEST
	pixel_x = -27

/obj/item/radio/intercom/directional/east
	dir = EAST
	pixel_x = 27 //NSV13 End

/obj/item/radio/intercom/chapel
	name = "interkom konfesjonału"
	anonymize = TRUE
	frequency = 1481
	broadcasting = TRUE

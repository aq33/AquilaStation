// AQUILA - wyrzutnia botów i jej pilot (port /obj/machinery/botpad i /obj/item/botpad_remote z tgstation).
// Bot stojący na platformie leci przezroczystą kapsułą zaopatrzeniową do miejsca, w którym stoi osoba z pilotem.
// Prawy klik pilotem (na intencji rozbrajania w starym sterowaniu) odsyła ostatnio wysłanego bota z powrotem na platformę.
// Platformę i pilot łączy multitool: zapisz platformę w buforze (otwarty panel), potem użyj multitoola na pilocie.

/obj/machinery/botpad
	name = "wyrzutnia botów"
	desc = "Lżejsza wersja orbitalnej platformy mechów, przerobiona do wysyłania botów. Działa dopiero po połączeniu z pilotem."
	icon = 'aquila/icons/obj/machines/botpad.dmi'
	icon_state = "botpad"
	circuit = /obj/item/circuitboard/machine/botpad
	idle_power_usage = 10
	active_power_usage = 1000
	/// Pilot połączony z platformą
	var/obj/item/botpad_remote/connected_remote
	/// Ostatnio wysłany bot, żeby dało się go wezwać z powrotem
	var/datum/weakref/launched_bot

/obj/machinery/botpad/Destroy()
	if(connected_remote)
		connected_remote.connected_botpad = null
		connected_remote = null
	launched_bot = null
	return ..()

/obj/machinery/botpad/screwdriver_act(mob/living/user, obj/item/tool)
	return default_deconstruction_screwdriver(user, "botpad-open", "botpad", tool)

/obj/machinery/botpad/crowbar_act(mob/living/user, obj/item/tool)
	return default_deconstruction_crowbar(tool)

/obj/machinery/botpad/multitool_act(mob/living/user, obj/item/tool)
	if(!panel_open)
		return FALSE
	if(!multitool_check_buffer(user, tool))
		return TRUE
	var/obj/item/multitool/multitool = tool
	multitool.buffer = src
	balloon_alert(user, "zapisano w buforze multitoola")
	return TRUE

/// Sprawdza, czy na platformie stoi dokładnie jeden bot i nic innego żywego, i wysyła go do osoby z pilotem
/obj/machinery/botpad/proc/launch(mob/living/user)
	var/turf/reverse_turf = get_turf(user)
	var/atom/possible_bot
	for(var/mob/living/robot in get_turf(src))
		if(!isbot(robot))
			user.balloon_alert(user, "nieznana forma życia na platformie!")
			return
		if(!isnull(possible_bot))
			user.balloon_alert(user, "za dużo botów na platformie!")
			return
		possible_bot = robot  // We don't change the launched_bot var here because we are not sure if there is another bot on the pad.

	if(!is_operational)
		balloon_alert(user, "brak zasilania!")
		return
	use_power(active_power_usage)
	launched_bot = WEAKREF(possible_bot)
	var/obj/structure/closet/supplypod/botpod/pod = new()
	pod.reverse_dropoff_coords = list(reverse_turf.x, reverse_turf.y, reverse_turf.z)
	new /obj/effect/pod_landingzone(get_turf(src), pod)

/// Wzywa ostatnio wysłanego bota z powrotem na platformę
/obj/machinery/botpad/proc/recall(mob/living/user)
	var/atom/our_bot = launched_bot?.resolve()
	if(isnull(our_bot))
		user.balloon_alert(user, "z platformy nie wysłano żadnego bota!")
		return
	user.balloon_alert(user, "bot wraca na platformę")
	if(isbasicbot(our_bot))
		var/mob/living/basic/bot/basic_bot = our_bot
		basic_bot.summon_bot(user, get_turf(src))
	else
		var/mob/living/simple_animal/bot/simple_bot = our_bot
		simple_bot.call_bot(user, get_turf(src))

/// Przezroczysta kapsuła: ląduje na platformie, zabiera bota i od razu leci z nim do osoby z pilotem
/obj/structure/closet/supplypod/botpod
	style = STYLE_SEETHROUGH
	explosionSize = list(0,0,0,0)
	reversing = TRUE
	reverseOptionList = list("Mobs"=TRUE,"Objects"=FALSE,"Anchored"=FALSE,"Underfloor"=FALSE,"Wallmounted"=FALSE,"Floors"=FALSE,"Walls"=FALSE)
	delays = list(POD_TRANSIT = 0, POD_FALLING = 0, POD_OPENING = 0, POD_LEAVING = 0)
	reverse_delays = list(POD_TRANSIT = 15, POD_FALLING = 10, POD_OPENING = 0, POD_LEAVING = 0)
	custom_rev_delay = TRUE
	effectQuiet = TRUE
	leavingSound = 'sound/vehicles/rocketlaunch.ogg'
	close_sound = null
	pod_flags = FIRST_SOUNDS

/obj/item/botpad_remote
	name = "pilot wyrzutni botów"
	desc = "Steruje połączoną wyrzutnią botów."
	icon = 'aquila/icons/obj/machines/botpad.dmi'
	icon_state = "botpad_controller"
	w_class = WEIGHT_CLASS_SMALL
	custom_materials = list(/datum/material/iron = 1000, /datum/material/glass = 1000)
	/// Platforma połączona z pilotem
	var/obj/machinery/botpad/connected_botpad

/obj/item/botpad_remote/Destroy()
	if(connected_botpad)
		connected_botpad.connected_remote = null
		connected_botpad = null
	return ..()

/obj/item/botpad_remote/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Kliknij nim w ręce, żeby wysłać bota, albo kliknij [user.secondary_click_text()], żeby wezwać go z powrotem na platformę.</span>"

/obj/item/botpad_remote/attack_self(mob/living/user)
	playsound(src, "terminal_type", 25, FALSE)
	try_launch(user)

/obj/item/botpad_remote/attack_self_secondary(mob/living/user, modifiers)
	. = ..()
	playsound(src, "terminal_type", 25, FALSE)
	if(connected_botpad)
		connected_botpad.recall(user)
		return
	user?.balloon_alert(user, "brak połączonej platformy!")

/obj/item/botpad_remote/multitool_act(mob/living/user, obj/item/tool)
	if(!multitool_check_buffer(user, tool, silent = TRUE))
		return FALSE
	var/obj/item/multitool/multitool = tool
	if(!istype(multitool.buffer, /obj/machinery/botpad))
		return FALSE

	var/obj/machinery/botpad/buffered_pad = multitool.buffer
	if(buffered_pad == connected_botpad)
		to_chat(user, "<span class='warning'>Pilot jest już połączony z tą platformą!</span>")
		return TRUE

	if(!connected_botpad)
		connected_botpad = buffered_pad
		connected_botpad.connected_remote = src
		multitool.buffer = null
		to_chat(user, "<span class='notice'>Łączysz pilot z platformą danymi z bufora [multitool].</span>")
		return TRUE
	return FALSE

/obj/item/botpad_remote/proc/try_launch(mob/living/user)
	if(!connected_botpad)
		user?.balloon_alert(user, "brak połączonej platformy!")
		return
	if(connected_botpad.panel_open)
		user?.balloon_alert(user, "zamknij panel!")
		return
	if(!(locate(/mob/living) in get_turf(connected_botpad)))
		user?.balloon_alert(user, "na platformie nie ma bota!")
		return
	connected_botpad.launch(user)

/obj/item/circuitboard/machine/botpad
	name = "wyrzutnia botów (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/botpad
	req_components = list()

/datum/design/board/botpad
	name = "Projekt maszyny (wyrzutnia botów)"
	desc = "Płytka drukowana wyrzutni botów."
	id = "botpad"
	build_path = /obj/item/circuitboard/machine/botpad
	category = list("Misc. Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/botpad_remote
	name = "Pilot wyrzutni botów"
	desc = "Steruje połączoną wyrzutnią botów."
	id = "botpad_remote"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 1000)
	build_path = /obj/item/botpad_remote
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/robotics/New() // wyrzutnia botów obok nawigacji botów (w tg i Monke w węźle robotyki)
	. = ..()
	design_ids += list("botpad", "botpad_remote")

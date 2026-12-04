// AQUILA - komora przesłuchań (port /obj/machinery/hypnochair z tgstation, w wersji z Monkestation, bliższej naszemu kodowi).
// Po 45 s seansu wpaja osobie w środku frazę-wyzwalacz (trauma /datum/brain_trauma/severe/hypnotic_trigger),
// a przerwany seans tylko ją oszołamia. Okno: tgui/packages/tgui/interfaces/HypnoChair.tsx.

#define HYPNOCHAIR_TRAIT "hypnochair"

/obj/machinery/hypnochair
	name = "komora wzmocnionych przesłuchań"
	desc = "Urządzenie do „wzmocnionych przesłuchań” przez inwazyjne warunkowanie umysłu."
	icon = 'aquila/icons/obj/machines/hypnochair.dmi'
	icon_state = "hypnochair"
	circuit = /obj/item/circuitboard/machine/hypnochair
	density = TRUE
	opacity = FALSE

	///Keeps track of the victim to apply effects if it teleports away
	var/mob/living/carbon/victim = null
	///Is the device currently interrogating someone?
	var/interrogating = FALSE
	///Time when the interrogation was started, to calculate effect in case of interruption
	var/start_time = 0
	///Trigger phrase to implant
	var/trigger_phrase = ""
	///Timer ID for interrogations
	var/timerid = 0
	///Cooldown for breakout message
	var/message_cooldown = 0

/obj/machinery/hypnochair/Initialize(mapload)
	. = ..()
	open_machine()
	update_icon()

/obj/machinery/hypnochair/Destroy()
	if(interrogating)
		interrupt_interrogation()
	victim = null
	return ..()

/obj/machinery/hypnochair/attackby(obj/item/I, mob/user, params)
	if(!occupant && default_deconstruction_screwdriver(user, icon_state, icon_state, I))
		update_icon()
		return
	if(default_pry_open(I))
		return
	if(default_deconstruction_crowbar(I))
		return
	return ..()

/obj/machinery/hypnochair/ui_state(mob/user)
	return GLOB.notcontained_state

/obj/machinery/hypnochair/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HypnoChair", name)
		ui.open()
		ui.set_autoupdate(TRUE)

/obj/machinery/hypnochair/ui_data()
	var/list/data = list()
	var/mob/living/mob_occupant = occupant

	data["occupied"] = mob_occupant ? 1 : 0
	data["open"] = state_open
	data["interrogating"] = interrogating

	data["occupant"] = list()
	if(mob_occupant)
		data["occupant"]["name"] = mob_occupant.name
		data["occupant"]["stat"] = mob_occupant.stat

	data["trigger"] = trigger_phrase

	return data

/obj/machinery/hypnochair/ui_act(action, params)
	. = ..()
	if(.)
		return

	switch(action)
		if("door")
			if(state_open)
				close_machine()
			else
				if(!interrogating)
					open_machine()
			. = TRUE
		if("set_phrase")
			set_phrase(params["phrase"])
			. = TRUE
		if("interrogate")
			if(!interrogating)
				interrogate()
			else
				interrupt_interrogation()
			. = TRUE

/obj/machinery/hypnochair/proc/set_phrase(phrase)
	trigger_phrase = trim(copytext_char("[phrase]", 1, MAX_MESSAGE_LEN))

/obj/machinery/hypnochair/proc/interrogate()
	if(!trigger_phrase)
		playsound(get_turf(src), 'sound/machines/buzz-sigh.ogg', 25, TRUE)
		return
	var/mob/living/carbon/C = occupant
	if(!istype(C))
		playsound(get_turf(src), 'sound/machines/buzz-sigh.ogg', 25, TRUE)
		return
	victim = C
	if(C.get_eye_protection() <= 0)
		to_chat(C, "<span class='warning'>Bezlitośnie atakują cię migające kolorowe światła! Tracisz zdolność jasnego myślenia!</span>")
		C.become_blind(HYPNOCHAIR_TRAIT)
		ADD_TRAIT(C, TRAIT_DEAF, HYPNOCHAIR_TRAIT)
	interrogating = TRUE
	START_PROCESSING(SSobj, src)
	start_time = world.time
	update_icon()
	timerid = addtimer(CALLBACK(src, PROC_REF(finish_interrogation)), 450, TIMER_STOPPABLE)

/obj/machinery/hypnochair/process(delta_time)
	var/mob/living/carbon/C = occupant
	if(!istype(C) || C != victim)
		interrupt_interrogation()
		return
	if(DT_PROB(5, delta_time) && !(C.get_eye_protection() > 0))
		to_chat(C, "<span class='hypnophrase'>[pick(\
			"...niebieski... czerwony... zielony... niebieski, czerwony, zielony, niebieskiczerwonyzielony<span class='small'>niebieskiczerwonyzielony</span>",\
			"...ładne kolory...",\
			"...wciąż słyszysz słowa, ale nie potrafisz ich zrozumieć...",\
			"...tak spokojnie...",\
			"...irytujące brzęczenie w uszach..."\
		)]</span>")

	use_power(active_power_usage)

/obj/machinery/hypnochair/proc/finish_interrogation()
	interrogating = FALSE
	STOP_PROCESSING(SSobj, src)
	update_icon()
	var/temp_trigger = trigger_phrase
	trigger_phrase = "" //Erase evidence, in case the subject is able to look at the panel afterwards
	audible_message("<span class='notice'>[src] wydaje dźwięk!</span>")
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)

	if(QDELETED(victim))
		victim = null
		return
	victim.cure_blind(HYPNOCHAIR_TRAIT)
	REMOVE_TRAIT(victim, TRAIT_DEAF, HYPNOCHAIR_TRAIT)
	if(victim != occupant) // wyszedł z fotela przed końcem sesji: bez wyzwalacza, ale też bez trwałej ślepoty
		victim = null
		return
	if(!(victim.get_eye_protection() > 0))
		victim.cure_trauma_type(/datum/brain_trauma/severe/hypnotic_trigger, TRAUMA_RESILIENCE_SURGERY)
		if(prob(90))
			victim.gain_trauma(new /datum/brain_trauma/severe/hypnotic_trigger(temp_trigger), TRAUMA_RESILIENCE_SURGERY)
		else
			victim.gain_trauma(new /datum/brain_trauma/severe/hypnotic_stupor(), TRAUMA_RESILIENCE_SURGERY)
	victim = null

/obj/machinery/hypnochair/proc/interrupt_interrogation()
	deltimer(timerid)
	interrogating = FALSE
	STOP_PROCESSING(SSobj, src)
	update_icon()

	if(QDELETED(victim))
		victim = null
		return
	victim.cure_blind(HYPNOCHAIR_TRAIT)
	REMOVE_TRAIT(victim, TRAIT_DEAF, HYPNOCHAIR_TRAIT)
	if(!(victim.get_eye_protection() > 0))
		var/time_diff = world.time - start_time
		switch(time_diff)
			if(0 to 100)
				victim.adjust_confusion(10 SECONDS)
				victim.set_dizzy_if_lower(200 SECONDS)
				victim.set_eye_blur_if_lower(10 SECONDS)
			if(101 to 200)
				victim.adjust_confusion(15 SECONDS)
				victim.set_dizzy_if_lower(400 SECONDS)
				victim.set_eye_blur_if_lower(20 SECONDS)
				if(prob(25))
					victim.apply_status_effect(/datum/status_effect/trance, rand(50,150), FALSE)
			if(201 to INFINITY)
				victim.adjust_confusion(20 SECONDS)
				victim.set_dizzy_if_lower(600 SECONDS)
				victim.set_eye_blur_if_lower(30 SECONDS)
				if(prob(65))
					victim.apply_status_effect(/datum/status_effect/trance, rand(50,150), FALSE)
	victim = null

/obj/machinery/hypnochair/update_icon_state()
	icon_state = "hypnochair[state_open ? "_open" : null][occupant ? "_[interrogating ? "active" : "occupied"]" : null]"
	return ..()

/obj/machinery/hypnochair/container_resist(mob/living/user)
	user.changeNext_move(CLICK_CD_BREAKOUT)
	user.last_special = world.time + CLICK_CD_BREAKOUT
	user.visible_message("<span class='notice'>Widzisz, jak [user] kopie w drzwi [src]!</span>", \
		"<span class='notice'>Opierasz się o tył [src] i zaczynasz pchać drzwi. (zajmie to około [DisplayTimeText(600)].)</span>", \
		"<span class='italics'>Słyszysz metaliczne skrzypienie z [src].</span>")
	if(do_after(user, 600, target = src))
		if(!user || user.stat != CONSCIOUS || user.loc != src || state_open)
			return
		user.visible_message("<span class='warning'>[user] wydostaje się z [src]!</span>", \
			"<span class='notice'>Wydostajesz się z [src]!</span>")
		open_machine()

/obj/machinery/hypnochair/relaymove(mob/user)
	if(message_cooldown <= world.time)
		message_cooldown = world.time + 50
		to_chat(user, "<span class='warning'>Drzwi [src] ani drgną!</span>")

/obj/machinery/hypnochair/MouseDrop_T(mob/target, mob/user)
	if(user.stat || !Adjacent(user) || !user.Adjacent(target) || !isliving(target) || !ISADVANCEDTOOLUSER(user))
		return
	if(!state_open || occupant || interrogating) // nie zamykamy drugiej osoby w zajętym fotelu
		return
	close_machine(target)

/obj/item/circuitboard/machine/hypnochair
	name = "komora wzmocnionych przesłuchań (płytka maszyny)"
	icon_state = "security"
	build_path = /obj/machinery/hypnochair
	req_components = list(
		/obj/item/stock_parts/micro_laser = 2,
		/obj/item/stock_parts/scanning_module = 2)

/datum/design/board/hypnochair
	name = "Projekt maszyny (komora wzmocnionych przesłuchań)"
	desc = "Pozwala zbudować komorę wzmocnionych przesłuchań, eksperymentalne urządzenie wprowadzające osobę w środku w rodzaj hipnozy."
	id = "hypnochair"
	build_path = /obj/item/circuitboard/machine/hypnochair
	category = list("Misc. Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/neural_programming/New() // komora przesłuchań: warunkowanie umysłu
	. = ..()
	design_ids += "hypnochair"

#undef HYPNOCHAIR_TRAIT

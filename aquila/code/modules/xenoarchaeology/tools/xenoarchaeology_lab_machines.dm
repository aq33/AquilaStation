/*
	Pracownia ksenoarcheologii: maszyny podające bodźce (nauka, PR A, PRC1)

	Pomysł i działanie: mata grzewcza, rentgen i zapper z Monkestation (code/modules/art_sci/artifact_testers/),
	wyrzutnia i płyta udarowa z Goonstation (code/modules/networks/computer3/mainframe2/misc_terms.dm).
	Grafika maszyn w aquila/icons/obj/xenoarchaeology/xenoartifact_lab_goon.dmi pochodzi z Goonstation
	(icons/obj/networked.dmi, licencja CC-BY-NC-SA 3.0, https://github.com/goonstation/goonstation).
	Zapper używa naszej cewki Tesli (tg).

	Każda maszyna podaje jeden bodziec przez /datum/component/xenoartifact/proc/apply_stimulus() (component/stimuli.dm),
	więc odkrywa się, który aktywator ma artefakt. Gaz podaje E.X.P.E.R.I-MENTOR, mikrofale mikrofalówka, nacisk waga.
*/

/obj/machinery/xenoarchaeology_machine/lab
	icon = 'aquila/icons/obj/xenoarchaeology/xenoartifact_lab_goon.dmi'
	density = TRUE
	///Bodziec podawany przez maszynę
	var/stimulus
	///Czas między użyciami
	var/use_cooldown_time = 3 SECONDS
	COOLDOWN_DECLARE(use_cooldown)

/obj/machinery/xenoarchaeology_machine/lab/activate_machine()
	if(machine_stat & (NOPOWER|BROKEN))
		return
	if(!COOLDOWN_FINISHED(src, use_cooldown))
		balloon_alert_to_viewers("maszyna się ładuje")
		return
	COOLDOWN_START(src, use_cooldown, use_cooldown_time)
	run_stimulus()

/// Podaje bodziec artefaktom w maszynie albo na niej i ogłasza wynik
/obj/machinery/xenoarchaeology_machine/lab/proc/run_stimulus()
	var/list/results = xenoa_stimulate_contents(get_target(), stimulus, src)
	if(!length(results))
		say("Nie wykryto artefaktu!")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return results
	for(var/atom/artifact as anything in results)
		say("[artifact]: [xenoa_stimulus_result_text(results[artifact])]")
	playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
	return results

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Mata grzewcza (Monkestation): grzeje albo chłodzi to, co na niej leży. Bez rury: tryb przełącza się drugim przyciskiem.
*/
/obj/machinery/xenoarchaeology_machine/lab/heating_pad
	name = "mata grzewcza"
	desc = "Płyta, która nie ruszając powietrza, rozgrzewa albo wychładza leżący na niej przedmiot."
	icon_state = "heater0"
	density = FALSE
	layer = LOW_OBJ_LAYER
	stimulus = XENOA_STIMULUS_HEAT
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/heating_pad

/obj/machinery/xenoarchaeology_machine/lab/heating_pad/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Tryb: [stimulus == XENOA_STIMULUS_HEAT ? "grzanie" : "chłodzenie"]. Użyj, aby podać bodziec artefaktowi na macie. Kliknij [user.secondary_click_text()], aby zmienić tryb.</span>"

/obj/machinery/xenoarchaeology_machine/lab/heating_pad/alt_activate_machine(mob/user)
	stimulus = (stimulus == XENOA_STIMULUS_HEAT) ? XENOA_STIMULUS_COLD : XENOA_STIMULUS_HEAT
	balloon_alert(user, stimulus == XENOA_STIMULUS_HEAT ? "grzanie" : "chłodzenie")
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)

/obj/machinery/xenoarchaeology_machine/lab/heating_pad/run_stimulus()
	icon_state = "heater1"
	var/mutable_appearance/glow = mutable_appearance(icon, stimulus == XENOA_STIMULUS_HEAT ? "heat+3" : "heat-3")
	add_overlay(glow)
	addtimer(CALLBACK(src, PROC_REF(stop_glow), glow), 2 SECONDS)
	return ..()

/obj/machinery/xenoarchaeology_machine/lab/heating_pad/proc/stop_glow(mutable_appearance/glow)
	cut_overlay(glow)
	icon_state = "heater0"

/obj/item/circuitboard/machine/xenoarchaeology_machine/heating_pad
	name = "mata grzewcza (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/lab/heating_pad
	req_components = list(/obj/item/stock_parts/micro_laser = 1, /obj/item/stock_parts/matter_bin = 1)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Płyta udarowa (Goonstation): uderza w artefakt i mierzy jego drgania (im silniejsze, tym bliżej usterki)
*/
/obj/machinery/xenoarchaeology_machine/lab/impact_pad
	name = "płyta udarowa"
	desc = "Płyta podłogowa z młotem udarowym i czujnikiem drgań badanego przedmiotu."
	icon_state = "impactpad0"
	density = FALSE
	layer = LOW_OBJ_LAYER
	stimulus = XENOA_STIMULUS_IMPACT
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/impact_pad

/obj/machinery/xenoarchaeology_machine/lab/impact_pad/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Użyj, aby uderzyć artefakt leżący na płycie i zmierzyć jego drgania.</span>"

/obj/machinery/xenoarchaeology_machine/lab/impact_pad/run_stimulus()
	flick("impactpad1", src)
	playsound(src, 'sound/effects/bang.ogg', 40, TRUE)
	. = ..()
	for(var/atom/artifact as anything in .)
		var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
		if(artifact_component)
			say("[artifact]: amplituda drgań [round(artifact_component.instability)] µm.")

/obj/item/circuitboard/machine/xenoarchaeology_machine/impact_pad
	name = "płyta udarowa (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/lab/impact_pad
	req_components = list(/obj/item/stock_parts/manipulator = 1, /obj/item/stock_parts/scanning_module = 1)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Wyrzutnia (Goonstation): podrzuca położony na niej artefakt
*/
/obj/machinery/xenoarchaeology_machine/lab/pitcher
	name = "wyrzutnia"
	desc = "Sterowana komputerowo maszyna do miotania, która podrzuca badany przedmiot."
	icon_state = "pitching0"
	stimulus = XENOA_STIMULUS_THROW
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/pitcher

/obj/machinery/xenoarchaeology_machine/lab/pitcher/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Połóż artefakt na wyrzutni i użyj jej, aby go podrzucić.</span>"

/obj/machinery/xenoarchaeology_machine/lab/pitcher/run_stimulus()
	flick("pitching1", src)
	playsound(src, 'sound/weapons/punchmiss.ogg', 50, TRUE)
	for(var/atom/movable/thing in get_target())
		if(!thing.GetComponent(/datum/component/xenoartifact) || thing.anchored)
			continue
		var/old_y = thing.pixel_y
		animate(thing, pixel_y = old_y + 24, time = 3, easing = SINE_EASING | EASE_OUT)
		animate(pixel_y = old_y, time = 3, easing = SINE_EASING | EASE_IN)
	return ..()

/obj/item/circuitboard/machine/xenoarchaeology_machine/pitcher
	name = "wyrzutnia (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/lab/pitcher
	req_components = list(/obj/item/stock_parts/manipulator = 2)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Zapper (Monkestation): cewka Tesli razi artefakt na sobie albo na kaflu przed sobą
*/
/obj/machinery/xenoarchaeology_machine/lab/zapper
	name = "zapper"
	desc = "Kierunkowa cewka Tesli, która razi badany przedmiot prądem. Zużywa sporo energii."
	icon = 'icons/obj/tesla_engine/tesla_coil.dmi'
	icon_state = "coil0"
	stimulus = XENOA_STIMULUS_SHOCK
	use_cooldown_time = 4 SECONDS
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/zapper

/obj/machinery/xenoarchaeology_machine/lab/zapper/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Razi prądem artefakt położony na zapperze albo stojący na kaflu przed nim.</span>"

/obj/machinery/xenoarchaeology_machine/lab/zapper/run_stimulus()
	var/list/results = list()
	results += xenoa_stimulate_contents(get_target(), stimulus, src)
	var/turf/front = get_step(src, dir)
	if(front)
		var/list/front_results = xenoa_stimulate_contents(front, stimulus, src)
		for(var/atom/artifact as anything in front_results)
			Beam(artifact, icon_state = "lightning[rand(1, 12)]", time = 1 SECONDS)
		results += front_results
	if(!length(results))
		say("Nie wykryto artefaktu!")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return results
	playsound(src, 'sound/magic/lightningshock.ogg', 50, TRUE)
	do_sparks(3, FALSE, src)
	use_power(5000)
	for(var/atom/artifact as anything in results)
		say("[artifact]: [xenoa_stimulus_result_text(results[artifact])]")
	return results

/obj/item/circuitboard/machine/xenoarchaeology_machine/zapper
	name = "zapper (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/lab/zapper
	req_components = list(/obj/item/stock_parts/capacitor = 2, /obj/item/stack/cable_coil = 5)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Rentgen artefaktów (Monkestation, Goonstation): napromieniowuje artefakt w komorze i wykrywa jego usterki
*/
/obj/machinery/xenoarchaeology_machine/lab/xray
	name = "rentgen artefaktów"
	desc = "Komora rentgenowska do prześwietlania artefaktów. Pokazuje usterki ukryte w ich strukturze."
	icon_state = "xray0"
	move_inside = TRUE
	stimulus = XENOA_STIMULUS_RADIATION
	use_cooldown_time = 4 SECONDS
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/xray

/obj/machinery/xenoarchaeology_machine/lab/xray/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Użyj, aby włożyć albo wyjąć artefakt leżący obok. Kliknij [user.secondary_click_text()], aby go prześwietlić.</span>"

//Jak kalibrator: zwykłe użycie wkłada albo wyjmuje, drugi przycisk prześwietla
/obj/machinery/xenoarchaeology_machine/lab/xray/activate_machine()
	if(length(held_contents))
		empty_contents()
		return
	var/turf/turf = get_turf(src)
	for(var/obj/item/item in turf.contents)
		if(length(held_contents) >= max_contents)
			return
		item.forceMove(src)
		register_contents(item)

/obj/machinery/xenoarchaeology_machine/lab/xray/alt_activate_machine(mob/user)
	if(!length(held_contents))
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return
	activate_xray()

/obj/machinery/xenoarchaeology_machine/lab/xray/proc/activate_xray()
	if(machine_stat & (NOPOWER|BROKEN))
		return
	if(!COOLDOWN_FINISHED(src, use_cooldown))
		balloon_alert_to_viewers("maszyna się ładuje")
		return
	COOLDOWN_START(src, use_cooldown, use_cooldown_time)
	flick("xray1", src)
	playsound(src, 'sound/machines/capacitor_charge.ogg', 40, TRUE)
	run_stimulus()

/obj/machinery/xenoarchaeology_machine/lab/xray/run_stimulus()
	. = ..()
	for(var/atom/artifact as anything in .)
		var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
		if(!artifact_component)
			continue
		var/list/faults = list()
		for(var/datum/xenoartifact_trait/malfunction/fault in artifact_component.traits_catagories[TRAIT_PRIORITY_MALFUNCTION])
			faults += fault.alt_label_name ? "[fault.label_name] ([fault.alt_label_name])" : fault.label_name
		if(length(faults))
			say("[artifact]: wykryte usterki: [english_list(faults, and_text = " i ")].")
		else
			say("[artifact]: struktura bez usterek.")

/obj/item/circuitboard/machine/xenoarchaeology_machine/xray
	name = "rentgen artefaktów (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/lab/xray
	req_components = list(/obj/item/stock_parts/scanning_module = 1, /obj/item/stock_parts/micro_laser = 2)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Waga przemysłowa naciska artefakt przy ważeniu (bodziec nacisku)
*/
/obj/machinery/xenoarchaeology_machine/scale/activate_machine(mob/living/user)
	for(var/atom/movable/thing in get_target())
		var/datum/component/xenoartifact/artifact_component = thing.GetComponent(/datum/component/xenoartifact)
		if(artifact_component?.apply_stimulus(XENOA_STIMULUS_PRESSURE, src) == XENOA_STIMULUS_RESULT_REACTED)
			say("[thing]: [xenoa_stimulus_result_text(XENOA_STIMULUS_RESULT_REACTED)]")
	return ..()

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	E.X.P.E.R.I-MENTOR (tg): dla artefaktu przycisk „Gaz” podaje bodziec gazowy, a „Zniszcz” rozbija artefakt na punkty odkryć
	(D55: mniej niż kalibracja). Pozostałe przyciski nie działają na artefakty i nie wywołują losowych awarii.
*/
#define XENOA_EXPERIMENTOR_GAS 3
#define XENOA_EXPERIMENTOR_OBLITERATE 6
///Ułamek nagrody kalibracji (najsłabszy kalibrator daje 1/4 ceny × dp_rate) za zniszczenie artefaktu
#define XENOA_EXPERIMENTOR_DESTROY_RATE (1 / 8)

/obj/machinery/rnd/experimentor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(action != "experiment" || !loaded_item || !(loaded_item in src))
		return ..()
	var/datum/component/xenoartifact/artifact_component = loaded_item.GetComponent(/datum/component/xenoartifact)
	if(!artifact_component)
		return ..()
	//Bez ..() trzeba samemu sprawdzić, czy okno jest interaktywne (podgląd z daleka nie może eksperymentować)
	if(!ui || ui.status != UI_INTERACTIVE)
		return TRUE
	if(machine_stat & (NOPOWER|BROKEN))
		return TRUE
	if(recentlyExperimented)
		to_chat(usr, "<span class='warning'>[src] był używany zbyt niedawno!</span>")
		return TRUE
	xenoa_experiment(text2num(params["id"]), artifact_component)
	return TRUE

/obj/machinery/rnd/experimentor/proc/xenoa_experiment(experiment_id, datum/component/xenoartifact/artifact_component)
	var/obj/item/artifact = loaded_item
	recentlyExperimented = TRUE
	icon_state = "h_lathe_wloop"
	use_power(750)
	switch(experiment_id)
		if(XENOA_EXPERIMENTOR_GAS)
			visible_message("[src] owiewa mieszanką gazów: [artifact].")
			say(xenoa_stimulus_result_text(artifact_component.apply_stimulus(XENOA_STIMULUS_GAS, src)))
		if(XENOA_EXPERIMENTOR_OBLITERATE)
			var/datum/techweb/target_techweb = linked_console?.stored_research || SSresearch.science_tech
			var/reward = round(max(0, artifact.item_price * artifact_component.artifact_material.dp_rate * XENOA_EXPERIMENTOR_DESTROY_RATE), 1)
			visible_message("<span class='warning'>[src] rozbija na drobny pył: [artifact]!</span>")
			playsound(src, 'sound/effects/supermatter.ogg', 50, TRUE)
			target_techweb?.add_point_type(TECHWEB_POINT_TYPE_DISCOVERY, reward)
			say("Zniszczono artefakt [artifact], co dało [reward] punktów odkryć.")
			investigate_log("Experimentor destroyed artifact [artifact] for [reward] discovery points.", INVESTIGATE_EXPERIMENTOR)
			//Bez ejectItem(): w trybie klonowania zrobiłby kopię i nie usunął artefaktu
			loaded_item = null
			qdel(artifact)
		else
			say("Ten bodziec jest zbyt nieprecyzyjny dla anomalii. Użyj maszyn pracowni ksenoarcheologii.")
	addtimer(CALLBACK(src, PROC_REF(reset_exp)), resetTime)

#undef XENOA_EXPERIMENTOR_GAS
#undef XENOA_EXPERIMENTOR_OBLITERATE
#undef XENOA_EXPERIMENTOR_DESTROY_RATE

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
//Projekty płytek w węźle badań anomalii

/datum/design/board/xenoa_heating_pad
	name = "Projekt maszyny (mata grzewcza)"
	desc = "Płytka drukowana: mata grzewcza do badania artefaktów."
	id = "xenoa_heating_pad"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/heating_pad
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/xenoa_impact_pad
	name = "Projekt maszyny (płyta udarowa)"
	desc = "Płytka drukowana: płyta udarowa do badania artefaktów."
	id = "xenoa_impact_pad"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/impact_pad
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/xenoa_pitcher
	name = "Projekt maszyny (wyrzutnia)"
	desc = "Płytka drukowana: wyrzutnia do badania artefaktów."
	id = "xenoa_pitcher"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/pitcher
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/xenoa_zapper
	name = "Projekt maszyny (zapper)"
	desc = "Płytka drukowana: zapper do badania artefaktów."
	id = "xenoa_zapper"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/zapper
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/xenoa_xray
	name = "Projekt maszyny (rentgen artefaktów)"
	desc = "Płytka drukowana: rentgen artefaktów."
	id = "xenoa_xray"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/xray
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

// dopisane, żeby zmiany upstreamu w tym węźle nadal działały
/datum/techweb_node/anomaly/New()
	. = ..()
	design_ids += list("xenoa_heating_pad", "xenoa_impact_pad", "xenoa_pitcher", "xenoa_zapper", "xenoa_xray", "xenoa_analyzer")

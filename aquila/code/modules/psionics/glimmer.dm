// NAUKA C (PSI3, PSI4): eventy noosfery zależne od migotania, skryba noosfery na kanale nauki, anomalie podnoszą migotanie,
// sonda (punkty badań kosztem migotania) i drenaż (obniża migotanie kosztem prądu). Wzór: Delta-V (glimmer, Sophic Scribe,
// glimmer prober/drain). Sprite'y maszyn tymczasowe (istniejące ikony z naszego repo w innym kolorze).

/// Najkrótsza przerwa między eventami noosfery
#define NOOSPHERE_EVENT_COOLDOWN (6 MINUTES)
/// Szansa na event przy każdym przebiegu podsystemu (co 6 s), w promilach na każde 100 migotania ponad 100
#define NOOSPHERE_EVENT_CHANCE_PER_100 4

/datum/controller/subsystem/psionics
	COOLDOWN_DECLARE(next_noosphere_event)
	/// Ostatni poziom ogłoszony przez skrybę
	var/last_announced_tier
	COOLDOWN_DECLARE(next_scribe_report)

/// Co odpalenie podsystemu: raport skryby i ewentualny event noosfery
/datum/controller/subsystem/psionics/proc/process_noosphere()
	scribe_check()
	if(glimmer < 100 || !COOLDOWN_FINISHED(src, next_noosphere_event))
		return
	if(rand(1, 1000) > (glimmer - 100) / 100 * NOOSPHERE_EVENT_CHANCE_PER_100 + 1)
		return
	COOLDOWN_START(src, next_noosphere_event, NOOSPHERE_EVENT_COOLDOWN)
	run_noosphere_event()

/// Losuje i odpala event noosfery dla obecnego migotania. Zwraca nazwę eventu (do testów i logu).
/datum/controller/subsystem/psionics/proc/run_noosphere_event(forced_event)
	var/list/possible = list("krwotoki z nosa" = 30)
	if(glimmer >= 300)
		possible["cisza mocy"] = 20
		possible["masowe halucynacje"] = 10
	if(glimmer >= 450)
		possible["wyładowanie noosferyczne"] = 25
		possible["przypalanie folii"] = 15
	if(glimmer >= 600)
		possible["przebudzenie zwierząt"] = 10
		possible["zjawa"] = 5
	if(glimmer >= 900)
		possible["zamiana umysłów"] = 10
	var/event_name = forced_event || pickweight(possible)
	log_game("Noosphere event: [event_name] (glimmer [glimmer])")
	message_admins("Event noosfery: [event_name] (migotanie [glimmer])")
	switch(event_name)
		if("krwotoki z nosa")
			noosphere_nosebleeds()
			adjust_glimmer(-rand(10, 20), event_name)
		if("cisza mocy")
			noosphere_silence()
			adjust_glimmer(-rand(30, 50), event_name)
		if("masowe halucynacje")
			run_existing_event(/datum/round_event_control/mass_hallucination)
			adjust_glimmer(-rand(30, 50), event_name)
		if("wyładowanie noosferyczne")
			noosphere_discharge()
			adjust_glimmer(-rand(50, 100), event_name)
		if("przypalanie folii")
			noosphere_fry()
			adjust_glimmer(-rand(40, 80), event_name)
		if("przebudzenie zwierząt")
			run_existing_event(/datum/round_event_control/sentience)
			adjust_glimmer(-rand(100, 150), event_name)
		if("zjawa")
			run_existing_event(/datum/round_event_control/revenant)
			adjust_glimmer(-rand(100, 200), event_name)
		if("zamiana umysłów")
			run_existing_event(/datum/round_event_control/wizard/shuffleminds)
			adjust_glimmer(-rand(300, 400), event_name)
	return event_name

/// Odpala istniejący event z tymi samymi warunkami co losowy (limit wystąpień, liczba graczy, zakaz ról duchów).
/// Wyjątek: eventy czarodzieja (tasowanie umysłów) noosfera odpala poza trybem czarodzieja. TRUE, gdy event ruszył.
/datum/controller/subsystem/psionics/proc/run_existing_event(event_type)
	var/datum/round_event_control/event_control = locate(event_type) in SSevents.control
	if(!event_control)
		return FALSE
	if(!event_control.wizardevent && !event_control.canSpawnEvent(get_active_player_count(alive_check = 1, afk_check = 1, human_check = 1), SSticker.mode?.config_tag))
		return FALSE
	event_control.runEvent()
	return TRUE

/// Krwotoki z nosa: przebudzeni psionicy i nosiciele genu krwawią z nosa
/datum/controller/subsystem/psionics/proc/noosphere_nosebleeds()
	for(var/mob/living/carbon/human/person in GLOB.alive_mob_list)
		if(!person.has_psionic_potential() || person.psionic_shielded() || !is_station_level(person.z))
			continue
		person.bleed(5)
		to_chat(person, span_warning("Z twojego nosa cieknie krew. W głowie dudni ci cudzy szum."))

/// Cisza mocy: moce wszystkich psioników milkną na minutę
/datum/controller/subsystem/psionics/proc/noosphere_silence()
	for(var/mob/living/carbon/psion in GLOB.alive_mob_list)
		if(psion.psi_rank < 2)
			continue
		ADD_TRAIT(psion, TRAIT_PSIONIC_SUPPRESSED, "noosphere_silence")
		addtimer(TRAIT_CALLBACK_REMOVE(psion, TRAIT_PSIONIC_SUPPRESSED, "noosphere_silence"), 1 MINUTES)
		to_chat(psion, span_warning("Noosfera nagle milknie. Twoje moce nie odpowiadają."))

/// Wyładowanie noosferyczne: ogłusza nosicieli genu, a uśpionych budzi z szansą 25% (B.6)
/datum/controller/subsystem/psionics/proc/noosphere_discharge()
	for(var/mob/living/carbon/human/person in GLOB.alive_mob_list)
		if(!person.has_psionic_potential() || person.psionic_shielded() || !is_station_level(person.z))
			continue
		person.Paralyze(3 SECONDS)
		person.adjust_jitter(10 SECONDS)
		to_chat(person, span_userdanger("Przez twój umysł przetacza się wyładowanie noosfery!"))
		if(person.psi_rank < 2 && prob(25))
			person.psionic_awaken("wyładowanie noosferyczne")

/// Przypalanie folii: czapki z folii nagrzewają się i parzą
/datum/controller/subsystem/psionics/proc/noosphere_fry()
	for(var/mob/living/carbon/human/person in GLOB.alive_mob_list)
		var/obj/item/hat = person.get_item_by_slot(ITEM_SLOT_HEAD)
		if(!istype(hat, /obj/item/clothing/head/foilhat))
			continue
		person.apply_damage(10, BURN, BODY_ZONE_HEAD)
		to_chat(person, span_userdanger("Twoja czapka z folii rozgrzewa się do czerwoności!"))

//-- Anomalie podnoszą migotanie --//

/obj/effect/anomaly/Initialize(mapload, new_lifespan)
	. = ..()
	if(!mapload)
		SSpsionics.adjust_glimmer(rand(10, 25), "anomalia [name]")

//-- Skryba noosfery: ogłasza migotanie na kanale nauki --//

/datum/controller/subsystem/psionics/proc/scribe_check()
	if(!length(GLOB.noosphere_scribes)) // bez skryby raport nie przepada (nie zużywa cooldownu)
		return
	var/tier = glimmer_tier_name()
	if(tier == last_announced_tier && !COOLDOWN_FINISHED(src, next_scribe_report))
		return
	var/rising = isnull(last_announced_tier) || glimmer_history.len < 2 || glimmer >= glimmer_history[glimmer_history.len - 1]
	last_announced_tier = tier
	COOLDOWN_START(src, next_scribe_report, 15 MINUTES)
	for(var/obj/machinery/noosphere_scribe/scribe as anything in GLOB.noosphere_scribes)
		scribe.announce("Migotanie noosfery: [glimmer] ([tier])[rising ? "" : ", spada"].")

GLOBAL_LIST_EMPTY(noosphere_scribes)

/obj/machinery/noosphere_scribe
	name = "skryba noosfery"
	desc = "Kamienne popiersie z czujnikiem w środku. Mruczy pod nosem liczby i ogłasza na kanale nauki, jak bardzo migocze noosfera."
	icon = 'icons/obj/statue.dmi'
	icon_state = "bust"
	color = "#c8b0ff"
	density = TRUE
	anchored = TRUE
	use_power = NO_POWER_USE
	circuit = /obj/item/circuitboard/machine/noosphere_scribe
	/// Radio na kanale nauki
	var/obj/item/radio/headset/radio

/obj/machinery/noosphere_scribe/Initialize(mapload)
	. = ..()
	radio = new /obj/item/radio/headset/headset_sci(src)
	GLOB.noosphere_scribes += src

/obj/machinery/noosphere_scribe/Destroy()
	GLOB.noosphere_scribes -= src
	QDEL_NULL(radio)
	return ..()

/obj/machinery/noosphere_scribe/attackby(obj/item/I, mob/living/user, params)
	if(psionic_machine_tool_act(I, user))
		return TRUE
	return ..()

/// Rozbiórka i odkręcanie maszyn noosfery (skryba, sonda, drenaż). TRUE, gdy narzędzie zostało użyte.
/obj/machinery/proc/psionic_machine_tool_act(obj/item/I, mob/living/user)
	if(default_deconstruction_screwdriver(user, icon_state, icon_state, I))
		return TRUE
	if(default_unfasten_wrench(user, I))
		return TRUE
	if(default_deconstruction_crowbar(I))
		return TRUE
	return FALSE

/obj/machinery/noosphere_scribe/examine(mob/user)
	. = ..()
	. += span_notice("Migotanie noosfery: <b>[SSpsionics.glimmer]</b> ([SSpsionics.glimmer_tier_name()]).")

/obj/machinery/noosphere_scribe/proc/announce(message)
	radio?.talk_into(src, message, RADIO_CHANNEL_SCIENCE)
	say(message)

/obj/item/circuitboard/machine/noosphere_scribe
	name = "skryba noosfery (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/noosphere_scribe
	req_components = list(
		/obj/item/stock_parts/scanning_module = 1,
		/obj/item/stack/sheet/mineral/silver = 2,
	)

//-- Sonda i drenaż migotania (PSI4) --//

/// Sonda migotania (Delta-V, glimmer prober): punkty badań rosną z migotaniem, ale sonda sama je podnosi.
/// D37: około 1/3 serwera badań przy średnim migotaniu (serwer ok. 37 pkt/s, sonda 6 + migotanie/40 pkt/s, przy 250: ok. 12).
/obj/machinery/psionic_prober
	name = "sonda migotania"
	desc = "Wbija się czujnikami w noosferę i zamienia jej szum na dane badawcze. Im bardziej migocze, tym więcej danych, ale sonda sama ją pobudza."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "tdoppler"
	base_icon_state = "tdoppler"
	color = "#c8a0ff"
	density = TRUE
	anchored = TRUE
	idle_power_usage = 100
	active_power_usage = 1000
	use_power = ACTIVE_POWER_USE
	circuit = /obj/item/circuitboard/machine/psionic_prober
	/// Ułamki migotania do dodania (1 na 10 s)
	var/glimmer_buildup = 0
	/// Punkty z ostatniego przebiegu na sekundę (do opisu)
	var/last_points = 0

GLOBAL_LIST_EMPTY(psionic_probers)

/obj/machinery/psionic_prober/Initialize(mapload)
	. = ..()
	GLOB.psionic_probers += src

/obj/machinery/psionic_prober/Destroy()
	GLOB.psionic_probers -= src
	return ..()

/obj/machinery/psionic_prober/attackby(obj/item/I, mob/living/user, params)
	if(psionic_machine_tool_act(I, user))
		return TRUE
	return ..()

/// Czy sonda teraz pracuje (zasilona, cała, przykręcona)
/obj/machinery/psionic_prober/proc/is_probing()
	return !(machine_stat & (NOPOWER | BROKEN)) && anchored

/obj/machinery/psionic_prober/process(delta_time)
	if(!is_probing())
		last_points = 0
		return
	// sondy czytają tę samą noosferę: kilka sond dzieli się punktami jednej, a migotanie podnosi każda
	var/active = 0
	for(var/obj/machinery/psionic_prober/prober as anything in GLOB.psionic_probers)
		if(prober.is_probing())
			active++
	last_points = (6 + SSpsionics.glimmer / 40) / max(active, 1)
	SSresearch.science_tech.add_point_type(TECHWEB_POINT_TYPE_GENERIC, last_points * delta_time)
	glimmer_buildup += delta_time / 10
	if(glimmer_buildup >= 1)
		var/whole = round(glimmer_buildup)
		glimmer_buildup -= whole
		SSpsionics.adjust_glimmer(whole, null)

/obj/machinery/psionic_prober/update_icon_state()
	icon_state = (machine_stat & (NOPOWER | BROKEN)) ? "[base_icon_state]-off" : base_icon_state
	return ..()

/obj/machinery/psionic_prober/examine(mob/user)
	. = ..()
	. += span_notice("Daje teraz [round(last_points, 0.1)] pkt badań na sekundę. Migotanie: [SSpsionics.glimmer].")

/obj/item/circuitboard/machine/psionic_prober
	name = "sonda migotania (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/psionic_prober
	req_components = list(
		/obj/item/stock_parts/scanning_module = 2,
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/stack/ore/bluespace_crystal = 1,
	)

/// Drenaż migotania (Delta-V, glimmer drain): obniża migotanie kosztem dużego poboru prądu
/obj/machinery/psionic_drain
	name = "drenaż migotania"
	desc = "Ściąga z noosfery nadmiar migotania i rozprasza je w uziemieniu. Zjada bardzo dużo prądu."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "ecto_sniffer"
	color = "#a0c8ff"
	density = TRUE
	anchored = TRUE
	idle_power_usage = 100
	active_power_usage = 5000
	use_power = ACTIVE_POWER_USE
	circuit = /obj/item/circuitboard/machine/psionic_drain
	var/glimmer_drained = 0

/obj/machinery/psionic_drain/attackby(obj/item/I, mob/living/user, params)
	if(psionic_machine_tool_act(I, user))
		return TRUE
	return ..()

/obj/machinery/psionic_drain/process(delta_time)
	if(machine_stat & (NOPOWER | BROKEN) || !anchored)
		return
	glimmer_drained += delta_time / 10
	if(glimmer_drained >= 1)
		var/whole = round(glimmer_drained)
		glimmer_drained -= whole
		SSpsionics.adjust_glimmer(-whole, null)

/obj/machinery/psionic_drain/examine(mob/user)
	. = ..()
	. += span_notice("Migotanie noosfery: [SSpsionics.glimmer] ([SSpsionics.glimmer_tier_name()]).")

/obj/item/circuitboard/machine/psionic_drain
	name = "drenaż migotania (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/psionic_drain
	req_components = list(
		/obj/item/stock_parts/capacitor = 2,
		/obj/item/stock_parts/matter_bin = 1,
		/obj/item/stack/cable_coil = 5,
	)

/datum/design/board/noosphere_scribe
	name = "Projekt maszyny (skryba noosfery)"
	desc = "Płytka skryby, który ogłasza migotanie noosfery na kanale nauki."
	id = "noosphere_scribe"
	build_path = /obj/item/circuitboard/machine/noosphere_scribe
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/psionic_prober
	name = "Projekt maszyny (sonda migotania)"
	desc = "Płytka sondy, która daje punkty badań za migotanie noosfery i je podnosi."
	id = "psionic_prober"
	build_path = /obj/item/circuitboard/machine/psionic_prober
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/psionic_drain
	name = "Projekt maszyny (drenaż migotania)"
	desc = "Płytka drenażu, który obniża migotanie noosfery kosztem prądu."
	id = "psionic_drain"
	build_path = /obj/item/circuitboard/machine/psionic_drain
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/noosphere
	id = "noosphere"
	tech_tier = 2
	display_name = "Badania noosfery"
	description = "Pomiar i wykorzystanie migotania noosfery: skryba, sonda i drenaż."
	prereq_ids = list("biotech", "anomaly_research")
	design_ids = list("noosphere_scribe", "psionic_prober", "psionic_drain")
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = 2500)
	export_price = 4000

#undef NOOSPHERE_EVENT_COOLDOWN
#undef NOOSPHERE_EVENT_CHANCE_PER_100

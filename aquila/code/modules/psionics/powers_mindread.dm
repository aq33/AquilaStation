// NAUKA C (PSI1, PSI2): moce z dziedziny „Odczyt umysłu i jasnowidzenie”. Czytanie myśli i zdalny podgląd dają mutacje.

/// Ocena potencjału (Bay, Aurora: Assay)
/datum/action/cooldown/spell/psionic/assay
	name = "Ocena potencjału"
	desc = "Sprawdza, czy cel ma potencjał psioniczny, jaką rangę i jakie moce."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_MINDREAD
	psi_range = 7
	cooldown_time = 10 SECONDS

/datum/action/cooldown/spell/psionic/assay/cast(mob/living/cast_on)
	. = ..()
	to_chat(owner, psionic_assay_report(cast_on))

/// Raport o potencjale psionicznym (moc Ocena potencjału i psi-metr)
/proc/psionic_assay_report(mob/living/target)
	var/mob/living/carbon/carbon_target = target
	if(!istype(carbon_target) || !carbon_target.has_psionic_potential())
		return span_notice("Umysł [target] jest cichy. Nie ma w nim potencjału psionicznego.")
	if(carbon_target.psi_rank < 2)
		return span_notice("Umysł [target] drzemie. Jest w nim uśpiony potencjał psioniczny.")
	var/list/power_names = list()
	for(var/power_type in carbon_target.psi_powers)
		if(ispath(power_type, /datum/mutation))
			var/datum/mutation/mutation_path = power_type
			power_names += initial(mutation_path.name)
		else
			var/datum/action/power_path = power_type
			power_names += initial(power_path.name)
	return span_notice("Umysł [target] jest przebudzony. Ranga psioniczna: [carbon_target.psi_rank]. Moce: [length(power_names) ? english_list(power_names) : "brak"].")

/// Wgląd w ciało (Bay, Aurora: Skinsight)
/datum/action/cooldown/spell/psionic/skinsight
	name = "Wgląd w ciało"
	desc = "Pokazuje stan zdrowia celu jak analizator."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_MINDREAD
	psi_range = 3
	cooldown_time = 3 SECONDS

/datum/action/cooldown/spell/psionic/skinsight/cast(mob/living/cast_on)
	. = ..()
	healthscan(owner, cast_on, 1, psi_rank() >= 4)

/// Namierzenie umysłu (Aurora: Nlom Eyes, Sojourn: Locate Mind-Essence)
/datum/action/cooldown/spell/psionic/locate_mind
	name = "Namierzenie umysłu"
	desc = "Pokazuje przybliżone położenie wybranej osoby na tym samym poziomie."
	button_icon_state = "blind"
	psi_domain = PSI_DOMAIN_MINDREAD
	cooldown_time = 20 SECONDS

/datum/action/cooldown/spell/psionic/locate_mind/cast(atom/cast_on)
	. = ..()
	var/turf/my_turf = get_turf(owner)
	var/list/minds = list()
	for(var/mob/living/carbon/human/person in GLOB.alive_mob_list)
		if(person == owner || !person.mind || person.z != my_turf.z || person.psionic_shielded()) // osłonięty nie zdradza obecności
			continue
		minds[person.real_name] = person
	if(!length(minds))
		to_chat(owner, span_warning("Nie wyczuwasz żadnego umysłu w pobliżu."))
		return
	var/choice = tgui_input_list(owner, "Czyj umysł namierzyć?", name, sort_list(minds))
	var/mob/living/carbon/human/target = minds[choice]
	if(QDELETED(target) || QDELETED(owner))
		return
	if(target.psionic_shielded())
		to_chat(owner, span_warning("Umysł [target.real_name] jest osłonięty. Nie widzisz go."))
		return
	var/area/target_area = get_area(target)
	var/distance = get_dist(owner, target)
	to_chat(owner, span_notice("Umysł [target.real_name] jest [distance <= 10 ? "blisko" : "daleko"], na [dir2text_pl(get_dir(owner, target))], w miejscu: [psi_rank() >= 4 ? target_area.name : "którego nie rozpoznajesz"]."))
	to_chat(target, span_notice("Masz wrażenie, że ktoś cię obserwuje."))

/// Kierunek po polsku (moce i raporty psioniczne)
/proc/dir2text_pl(direction)
	switch(direction)
		if(NORTH)
			return "północ"
		if(SOUTH)
			return "południe"
		if(EAST)
			return "wschód"
		if(WEST)
			return "zachód"
		if(NORTHEAST)
			return "północny wschód"
		if(NORTHWEST)
			return "północny zachód"
		if(SOUTHEAST)
			return "południowy wschód"
		if(SOUTHWEST)
			return "południowy zachód"
	return "miejscu"

/// Telegnoza (Delta-V): wzrok wybiega daleko w wybraną stronę, ciało zostaje bezbronne
/datum/action/cooldown/spell/psionic/telegnosis
	name = "Telegnoza"
	desc = "Twój wzrok wybiega 15 kafli w klikniętą stronę na 15 sekund. Ciało w tym czasie jest bezwładne."
	button_icon_state = "blink"
	psi_domain = PSI_DOMAIN_MINDREAD
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 150 SECONDS
	glimmer_min = 5
	glimmer_max = 25

/datum/action/cooldown/spell/psionic/telegnosis/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	var/turf/eye_turf = get_ranged_target_turf(psion, get_dir(psion, cast_on) || psion.dir, 15)
	if(!eye_turf || !psion.client)
		return
	psion.Paralyze(15 SECONDS)
	psion.reset_perspective(eye_turf)
	to_chat(psion, span_notice("Twój umysł wybiega daleko poza ciało."))
	// timer na psioniku, nie na akcji: odebranie mocy w trakcie (toksyna, olej, Zerwanie) nie może zostawić wzroku poza ciałem
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(psionic_telegnosis_return), psion), 15 SECONDS)

/proc/psionic_telegnosis_return(mob/living/psion)
	if(QDELETED(psion))
		return
	psion.reset_perspective(null)
	to_chat(psion, span_notice("Twój umysł wraca do ciała."))

/// Prekognicja (Delta-V, D41): wizja następnego losowego eventu, który na pewno nastąpi (hook w SSevents)
/datum/action/cooldown/spell/psionic/precognition
	name = "Prekognicja"
	desc = "Po 8 sekundach skupienia widzisz, co stanie się na statku. Wizja czasem kłamie."
	button_icon_state = "time"
	psi_domain = PSI_DOMAIN_MINDREAD
	cooldown_time = 240 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/precognition/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	to_chat(owner, span_notice("Zamykasz oczy i sięgasz w przyszłość..."))
	if(!do_after(owner, 8 SECONDS, target = owner))
		to_chat(owner, span_warning("Wizja się rozpływa."))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/psionic/precognition/cast(atom/cast_on)
	. = ..()
	to_chat(owner, psionic_precognition_vision())

/// Treść wizji: przewidziany event (20% fałszywych, jak w Delta-V)
/proc/psionic_precognition_vision()
	var/datum/round_event_control/foreseen = SSevents.foresee_next_event()
	if(!foreseen)
		return span_notice("Widzisz tylko spokojną ciemność. Nic złego nie nadchodzi.")
	var/datum/round_event_control/shown = foreseen
	if(prob(20))
		var/list/others = SSevents.control - foreseen
		if(length(others))
			shown = pick(others)
	var/minutes = max(1, round((SSevents.scheduled - world.time) / (1 MINUTES)))
	return span_notice("Wizja: <b>[shown.name]</b>. Stanie się za około [minutes] min.")

/// Wejrzenie w zaświaty (Neekothing): słyszysz zmarłych i wiesz, ilu duchów jest w pobliżu
/datum/action/cooldown/spell/psionic/beyond_sight
	name = "Wejrzenie w zaświaty"
	desc = "Przez 30 sekund słyszysz zmarłych i czujesz duchy wokół siebie."
	button_icon_state = "soultap"
	psi_domain = PSI_DOMAIN_MINDREAD
	cooldown_time = 60 SECONDS

/datum/action/cooldown/spell/psionic/beyond_sight/cast(atom/cast_on)
	. = ..()
	var/ghosts = 0
	for(var/mob/dead/observer/ghost in range(7, owner))
		ghosts++
	ADD_TRAIT(owner, TRAIT_SIXTHSENSE, REF(src))
	addtimer(TRAIT_CALLBACK_REMOVE(owner, TRAIT_SIXTHSENSE, REF(src)), 30 SECONDS)
	to_chat(owner, span_notice("Zasłona się uchyla. [ghosts ? "Czujesz wokół siebie duchy: [ghosts]." : "W pobliżu nie ma żadnych duchów."]"))

/// Radar psioniczny (Delta-V: Metapsionic Pulse, Aurora: Psionic Search)
/datum/action/cooldown/spell/psionic/psionic_radar
	name = "Radar psioniczny"
	desc = "Wykrywa przebudzonych psioników w pobliżu, a przy wyższej randze na całym poziomie."
	button_icon_state = "void_magnet"
	psi_domain = PSI_DOMAIN_MINDREAD
	cooldown_time = 45 SECONDS
	glimmer_min = 1
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/psionic_radar/cast(atom/cast_on)
	. = ..()
	var/range = psi_rank() >= 4 ? 255 : 15
	var/list/found = list()
	for(var/mob/living/carbon/psion in GLOB.alive_mob_list)
		if(psion == owner || psion.psi_rank < 2 || psion.z != owner.z || get_dist(owner, psion) > range || psion.psionic_shielded())
			continue
		found += "[dir2text_pl(get_dir(owner, psion))], [get_dist(owner, psion)] kafli"
	if(!length(found))
		to_chat(owner, span_notice("Noosfera wokół ciebie jest pusta."))
		return
	to_chat(owner, span_notice("Wyczuwasz psioników: [english_list(found, and_text = "; ", comma_text = "; ")]."))

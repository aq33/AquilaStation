// Tajemniczy Pozaziemscy: antagonista, drużyna z jedną wspólną rolą i nauka ich języka przez kontakt.

/datum/role_preference/midround_ghost/aq_enigmatic
	name = "Tajemniczy Pozaziemski"
	antag_datum = /datum/antagonist/aq_enigmatic

/datum/antagonist/aq_enigmatic
	name = "Tajemniczy Pozaziemski"
	roundend_category = "tajemniczy pozaziemscy"
	antagpanel_category = "Enigmatic"
	banning_key = ROLE_AQ_ENIGMATIC
	show_to_ghosts = TRUE
	/// Grupa kosmitów: jedna rola i jedne cele dla wszystkich
	var/datum/team/aq_enigmatic/team

/datum/antagonist/aq_enigmatic/create_team(datum/team/aq_enigmatic/new_team)
	if(istype(new_team))
		team = new_team
		return
	team = new /datum/team/aq_enigmatic

/datum/antagonist/aq_enigmatic/get_team()
	return team

/datum/antagonist/aq_enigmatic/on_gain()
	// Cele drużyny losują się raz, przy pierwszym członku; kolejni dostają te same
	if(team && !length(team.objectives))
		team.forge_objectives()
	if(team)
		objectives |= team.objectives
	return ..()

/datum/antagonist/aq_enigmatic/greet()
	to_chat(owner.current, span_boldannounce("Jesteś Tajemniczym Pozaziemskim!"))
	if(team?.hostile)
		to_chat(owner.current, "<b>Wasza grupa przyleciała z <span class='red'>wrogimi</span> zamiarami. Załoga nie wie, po co jesteście: możecie udawać przyjaciół, dopóki to wam służy. Działacie jak antagoniści.</b>")
	else
		to_chat(owner.current, "<b>Wasza grupa przyleciała w <span class='green'>pokojowych</span> zamiarach. Nie jesteście zwykłymi antagonistami: nie atakujcie załogi bez powodu, brońcie się tylko wtedy, gdy musicie. Załoga nie wie, że jesteście pokojowi, i może wziąć was za wrogów.</b>")
	to_chat(owner.current, span_notice("Mówicie tylko po Enigmatycznemu. Rozumiecie Wspólny, ale go nie wymówicie. Kto z załogi dość długo was słucha, zaczyna was rozumieć."))
	owner.announce_objectives()
	owner.current.client?.tgui_panel?.give_antagonist_popup("Tajemniczy Pozaziemski",
		team?.hostile ? "Rola grupy: wroga. Wykonajcie cele, zanim załoga się zorientuje." : "Rola grupy: pokojowa. Nawiążcie kontakt i nie krzywdźcie załogi bez powodu.")

/datum/antagonist/aq_enigmatic/apply_innate_effects(mob/living/mob_override)
	var/mob/living/M = mob_override || owner.current
	RegisterSignal(M, COMSIG_LIVING_AQ_PRE_SAY, PROC_REF(on_say))

/datum/antagonist/aq_enigmatic/remove_innate_effects(mob/living/mob_override)
	var/mob/living/M = mob_override || owner.current
	UnregisterSignal(M, COMSIG_LIVING_AQ_PRE_SAY)

/// Każda wypowiedź po Enigmatycznemu to lekcja dla tych, którzy ją słyszą. Sygnał sprzed mowy (AQ EDIT w /mob/living/say)
/// podaje język i message_mods, więc szept (i mowa w stanie krytycznym) uczy tylko osoby tuż obok.
/datum/antagonist/aq_enigmatic/proc/on_say(mob/living/speaker, original_message, message, list/message_mods, language, bubble_type, spans, forced)
	SIGNAL_HANDLER
	if((language || speaker.get_selected_language()) != /datum/language/aq_enigmatic || !team)
		return
	var/whispered = message_mods?[WHISPER_MODE] || speaker.InCritical()
	team.teach_listeners(speaker, get_hearers_in_view(whispered ? 1 : 7, speaker))

/datum/antagonist/aq_enigmatic/admin_add(datum/mind/new_owner, mob/admin)
	. = ..()
	if(ishuman(new_owner.current) && tgui_alert(admin, "Zmienić ciało w kosmitę (rasa, imię, strój, język)?", "Tajemniczy Pozaziemski", list("Tak", "Nie")) == "Tak")
		aq_enigmatic_transform(new_owner.current)

/datum/team/aq_enigmatic
	name = "Tajemniczy Pozaziemscy"
	member_name = "pozaziemski"
	/// Rola całej grupy: TRUE wroga, FALSE pokojowa. Losowana raz w New(), wspólna dla wszystkich członków.
	var/hostile = FALSE
	/// Miejsce, do którego wraca grupa (kapsuła). Ustawia je przylot (aq_enigmatic_arrival).
	var/turf/home_turf
	/// Obszar statku kosmitów, gdy przylot podał cały statek, a nie jedno miejsce
	var/area/home_area
	/// umysł słuchacza => ile wypowiedzi kosmitów już usłyszał
	var/list/heard_counts = list()
	/// Umysły załogi, które nauczyły się rozumieć Enigmatyczny
	var/list/learned_minds = list()
	/// Umysły dawców, od których grupa ma próbkę krwi
	var/list/sample_donors = list()
	/// Ile wypowiedzi kosmitów po Enigmatycznemu musi usłyszeć członek załogi, żeby zaczął go rozumieć
	var/learn_threshold = 15

/datum/team/aq_enigmatic/New(starting_members)
	. = ..()
	roll_role()

/// Losuje rolę całej grupy. Jedno losowanie na drużynę: wszyscy członkowie czytają ten sam `hostile`.
/datum/team/aq_enigmatic/proc/roll_role()
	hostile = prob(50)
	return hostile

/// Czy coś jest w kapsule/na statku kosmitów
/datum/team/aq_enigmatic/proc/is_at_home(atom/thing)
	var/turf/T = get_turf(thing)
	if(!T)
		return FALSE
	if(home_area)
		return get_area(T) == home_area
	if(!home_turf || T.z != home_turf.z)
		return FALSE
	return get_dist(T, home_turf) <= 2

/// Losuje dwa cele z puli roli grupy. Cele, którym zabrakło celu na statku (brak maszyn, przedmiotu, załogi), odpadają.
/datum/team/aq_enigmatic/proc/forge_objectives()
	var/list/pool = hostile ? list(
		/datum/objective/break_machinery/aq_enigmatic,
		/datum/objective/aq_enigmatic/abduct,
		/datum/objective/steal/aq_enigmatic,
	) : list(
		/datum/objective/aq_enigmatic/culture,
		/datum/objective/aq_enigmatic/samples,
		/datum/objective/aq_enigmatic/gift,
	)
	for(var/objective_type in shuffle(pool))
		if(length(objectives) >= 2)
			break
		var/datum/objective/aq_enigmatic_setup = new objective_type
		aq_enigmatic_setup.team = src
		if(!aq_enigmatic_prepare_objective(aq_enigmatic_setup))
			qdel(aq_enigmatic_setup)
			continue
		objectives += aq_enigmatic_setup
	// Wroga grupa bez żadnego celu na statku (pusty statek, testy) przynajmniej musi przetrwać
	if(!length(objectives))
		var/datum/objective/aq_enigmatic/survive/survive = new
		survive.team = src
		survive.update_explanation_text()
		objectives += survive
	for(var/datum/mind/M as anything in members)
		var/datum/antagonist/aq_enigmatic/alien = M.has_antag_datum(/datum/antagonist/aq_enigmatic)
		alien?.objectives |= objectives

/// Ustawia cel; FALSE gdy na statku nie ma dla niego celu
/datum/team/aq_enigmatic/proc/aq_enigmatic_prepare_objective(datum/objective/objective)
	if(istype(objective, /datum/objective/break_machinery))
		var/datum/objective/break_machinery/sabotage = objective
		return sabotage.finalize()
	if(istype(objective, /datum/objective/steal))
		return !!objective.find_target()
	if(istype(objective, /datum/objective/aq_enigmatic/abduct))
		return !!objective.find_target()
	objective.update_explanation_text()
	return TRUE

/// Liczy wypowiedź kosmity dla każdego słuchacza z załogi; po learn_threshold słuchacz rozumie język (mówić nie umie)
/datum/team/aq_enigmatic/proc/teach_listeners(mob/living/speaker, list/hearers)
	for(var/mob/living/carbon/human/listener in hearers)
		if(listener == speaker || !listener.mind || (listener.mind in members))
			continue
		// can_hear() łapie też chwilową głuchotę uszu (granat hukowy), której nie widać jako TRAIT_DEAF
		if(listener.stat != CONSCIOUS || HAS_TRAIT(listener, TRAIT_DEAF) || !listener.can_hear())
			continue
		if(listener.has_language(/datum/language/aq_enigmatic))
			continue
		var/count = (heard_counts[listener.mind] || 0) + 1
		if(count >= learn_threshold)
			heard_counts -= listener.mind
			listener.grant_language(/datum/language/aq_enigmatic, TRUE, FALSE, LANGUAGE_MIND)
			learned_minds |= listener.mind
			to_chat(listener, span_notice("Kliki i gwizdy przybyszów nagle układają się w słowa. Rozumiesz Enigmatyczny, choć sam go nie wymówisz."))
			continue
		heard_counts[listener.mind] = count
		if(count == round(learn_threshold / 2))
			to_chat(listener, span_notice("Zaczynasz wyłapywać w mowie przybyszów powtarzające się dźwięki."))

/datum/team/aq_enigmatic/proc/has_sample_from(datum/mind/donor)
	return (donor in sample_donors)

/// TRUE tylko przy nowej próbce (druga od tego samego dawcy nic nie dodaje)
/datum/team/aq_enigmatic/proc/add_sample(datum/mind/donor)
	if(!donor || (donor in members) || (donor in sample_donors))
		return FALSE
	sample_donors += donor
	return TRUE

/datum/team/aq_enigmatic/roundend_report()
	var/list/parts = list()
	parts += "<span class='header'>Tajemniczy Pozaziemscy:</span>"
	parts += "Rola grupy: [hostile ? "<span class='redtext'>wroga</span>" : "<span class='greentext'>pokojowa</span>"]"
	parts += printplayerlist(members)
	var/win = TRUE
	var/count = 1
	for(var/datum/objective/objective as anything in objectives)
		if(objective.check_completion())
			parts += "<B>Cel nr [count]</B>: [objective.explanation_text] <span class='greentext'>Sukces!</span>"
		else
			parts += "<B>Cel nr [count]</B>: [objective.explanation_text] <span class='redtext'>Porażka.</span>"
			win = FALSE
		count++
	parts += "Załoga, która nauczyła się ich mowy: [length(learned_minds)]"
	if(win)
		parts += "<span class='greentext big'>Pozaziemscy osiągnęli swój cel!</span>"
	else
		parts += "<span class='redtext big'>Pozaziemscy nie osiągnęli swojego celu.</span>"
	return "<div class='panel redborder'>[parts.Join("<br>")]</div>"


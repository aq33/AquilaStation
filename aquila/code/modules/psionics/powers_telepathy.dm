// NAUKA C (PSI1): moce z dziedziny „Telepatia i porozumienie” (Aurora, Neekothing, Sojourn, Delta-V). Samą telepatię daje mutacja.

/datum/mood_event/psionic_suggestion
	description = "<span class='nicegreen'>Czuję się dziwnie dobrze.</span>\n"
	mood_change = 2
	timeout = 2 MINUTES

/datum/mood_event/psionic_suggestion/add_effects(emotion)
	description = "<span class='nicegreen'>Czuję [emotion]. Nie wiem skąd.</span>\n"

/datum/mood_event/psionic_suggestion_bad
	description = "<span class='warning'>Czuję się dziwnie źle.</span>\n"
	mood_change = -2
	timeout = 2 MINUTES

/datum/mood_event/psionic_suggestion_bad/add_effects(emotion)
	description = "<span class='warning'>Czuję [emotion]. Nie wiem skąd.</span>\n"

/datum/mood_event/psionic_euphoria
	description = "<span class='nicegreen'>Fala czystej rozkoszy zalewa mój umysł!</span>\n"
	mood_change = 8
	timeout = 2 MINUTES

/datum/mood_event/psionic_tranquility
	description = "<span class='nicegreen'>Spokój. Głęboki, cichy spokój.</span>\n"
	mood_change = 3
	timeout = 3 MINUTES

/// Przekaz obrazu (Aurora, Commune): opis i ikona trzymanego przedmiotu w umyśle celu
/datum/action/cooldown/spell/psionic/image_projection
	name = "Przekaz obrazu"
	desc = "Wysyła wybranej osobie obraz przedmiotu, który trzymasz w dłoni."
	button_icon_state = "telepathy"
	psi_domain = PSI_DOMAIN_TELEPATHY
	psi_range = 7
	cooldown_time = 15 SECONDS

/datum/action/cooldown/spell/psionic/image_projection/cast(mob/living/cast_on)
	. = ..()
	var/obj/item/shown = owner.get_active_held_item()
	if(!shown)
		to_chat(owner, span_warning("Najpierw weź coś do ręki, żeby to przekazać."))
		return
	to_chat(cast_on, span_notice("W twoim umyśle pojawia się wyraźny obraz: [icon2html(shown, cast_on)] [shown.name]. [shown.desc]"))
	to_chat(owner, span_notice("Przekazujesz [cast_on] obraz: [shown.name]."))

/// Sugestia emocji (Aurora)
/datum/action/cooldown/spell/psionic/emotion_suggestion
	name = "Sugestia emocji"
	desc = "Cel czuje emocję, którą mu podsuniesz."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_TELEPATHY
	psi_range = 7
	cooldown_time = 15 SECONDS

/datum/action/cooldown/spell/psionic/emotion_suggestion/cast(mob/living/cast_on)
	. = ..()
	var/static/list/good_emotions = list("radość", "spokój", "nadzieję", "odwagę", "sympatię")
	var/static/list/bad_emotions = list("smutek", "strach", "złość", "wstyd", "niepokój")
	var/emotion = tgui_input_list(owner, "Jaką emocję podsunąć?", name, good_emotions + bad_emotions)
	if(!emotion || QDELETED(cast_on) || QDELETED(owner) || cast_on.stat == DEAD)
		return
	if(get_dist(get_turf(owner), get_turf(cast_on)) > psi_range) // cel odszedł w trakcie wyboru
		cast_on.balloon_alert(owner, "za daleko!")
		return
	if(!psi_can_affect(cast_on)) // folia założona w trakcie wyboru
		return
	if(emotion in good_emotions)
		cast_on.add_mood_event("psionic_suggestion", /datum/mood_event/psionic_suggestion, emotion)
	else
		cast_on.add_mood_event("psionic_suggestion", /datum/mood_event/psionic_suggestion_bad, emotion)
	to_chat(cast_on, span_notice("Nagle czujesz [emotion]."))
	to_chat(owner, span_notice("Podsuwasz [cast_on] [emotion]."))

/// Rozkosz (Neekothing, Dofamine agony)
/datum/action/cooldown/spell/psionic/euphoria
	name = "Rozkosz"
	desc = "Zalewa umysł celu falą euforii."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_TELEPATHY
	psi_range = 7
	cooldown_time = 50 SECONDS

/datum/action/cooldown/spell/psionic/euphoria/cast(mob/living/cast_on)
	. = ..()
	cast_on.add_mood_event("psionic_euphoria", /datum/mood_event/psionic_euphoria)
	cast_on.adjust_jitter(4 SECONDS)
	to_chat(cast_on, span_nicegreen("Fala czystej rozkoszy przetacza się przez twój umysł!"))

/// Ukojenie (Sojourn, Psionic Tranquility): na trzymaną osobę albo na siebie
/datum/action/cooldown/spell/psionic/tranquility
	name = "Ukojenie"
	desc = "Przywraca spokój osobie, którą trzymasz, a bez niej tobie."
	button_icon_state = "spacetime"
	psi_domain = PSI_DOMAIN_TELEPATHY
	cooldown_time = 30 SECONDS

/datum/action/cooldown/spell/psionic/tranquility/cast(atom/cast_on)
	. = ..()
	var/mob/living/target = held_or_self()
	target.add_mood_event("psionic_tranquility", /datum/mood_event/psionic_tranquility)
	target.adjust_sanity(15)
	target.jitteriness = 0
	target.confused = 0
	to_chat(target, span_nicegreen("Ogarnia cię głęboki spokój."))

/// Wspólny kanał psioników (Delta-V): anonimowa wiadomość do wszystkich przebudzonych
/datum/action/cooldown/spell/psionic/psionic_chat
	name = "Wspólny kanał"
	desc = "Wysyła anonimową myśl do wszystkich przebudzonych psioników."
	button_icon_state = "telepathy"
	psi_domain = PSI_DOMAIN_TELEPATHY
	cooldown_time = 1 SECONDS
	glimmer_min = 0
	glimmer_max = 1

/datum/action/cooldown/spell/psionic/psionic_chat/cast(atom/cast_on)
	. = ..()
	var/message = tgui_input_text(owner, "Co przekazać noosferze?", name, max_length = MAX_MESSAGE_LEN, encode = FALSE) // koduje send_psionic_chat
	message = trim(message)
	if(!message || QDELETED(owner))
		return
	send_psionic_chat(owner, message)

/// Wiadomość kanału psioników: do przebudzonych bez osłony i do duchów
/proc/send_psionic_chat(mob/sender, message)
	var/rendered = "<span class='purple'><b>\[Noosfera\]</b> <i>[html_encode(message)]</i></span>"
	for(var/mob/living/carbon/psion in GLOB.alive_mob_list)
		if(psion.psi_rank >= 2 && !psion.psionic_shielded())
			to_chat(psion, rendered)
	for(var/mob/dead/observer/ghost in GLOB.dead_mob_list)
		to_chat(ghost, "[FOLLOW_LINK(ghost, sender)] [rendered]")
	sender.log_talk(message, LOG_SAY, tag = "noosfera")

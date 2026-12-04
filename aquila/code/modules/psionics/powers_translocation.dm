// NAUKA C (PSI1): moce z dziedziny „Przemieszczenie” (Aurora, Argos, Neekothing, Delta-V). Bańkę próżniową daje mutacja adaptacji kosmicznej.

/// Wspólne sprawdzenie miejsca skoku: widoczne, wolne, na tym samym poziomie
/datum/action/cooldown/spell/psionic/proc/psi_jump_turf(atom/target)
	var/turf/destination = get_turf(target)
	if(!destination || destination.z != owner.z || destination.density || !(destination in view(7, owner)))
		to_chat(owner, span_warning("Nie widzisz tam wolnego miejsca."))
		return null
	for(var/atom/movable/blocker in destination)
		if(blocker.density && !ismob(blocker))
			to_chat(owner, span_warning("Coś zajmuje to miejsce."))
			return null
	return destination

/// Skok przestrzenny (Aurora, Jump)
/datum/action/cooldown/spell/psionic/space_jump
	name = "Skok przestrzenny"
	desc = "Przenosi cię w kliknięte widoczne miejsce."
	button_icon_state = "blink"
	psi_domain = PSI_DOMAIN_TRANSLOCATION
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 15 SECONDS
	glimmer_min = 2
	glimmer_max = 6

/datum/action/cooldown/spell/psionic/space_jump/cast(atom/cast_on)
	. = ..()
	var/turf/destination = psi_jump_turf(cast_on)
	if(destination)
		do_teleport(owner, destination, channel = TELEPORT_CHANNEL_BLUESPACE)

/// Przeniesienie (Argos, Translocate): skok razem z osobą trzymaną w chwycie
/datum/action/cooldown/spell/psionic/translocate
	name = "Przeniesienie"
	desc = "Przenosi cię w kliknięte widoczne miejsce razem z osobą, którą trzymasz."
	button_icon_state = "teleport"
	psi_domain = PSI_DOMAIN_TRANSLOCATION
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 30 SECONDS
	glimmer_min = 4
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/translocate/cast(atom/cast_on)
	. = ..()
	var/turf/destination = psi_jump_turf(cast_on)
	if(!destination)
		return
	var/atom/movable/passenger = owner.pulling
	var/mob/living/living_passenger = passenger
	if(istype(living_passenger) && living_passenger.psionic_shielded())
		passenger = null
	if(!do_teleport(owner, destination, channel = TELEPORT_CHANNEL_BLUESPACE))
		return
	if(passenger && !passenger.anchored && do_teleport(passenger, destination, channel = TELEPORT_CHANNEL_BLUESPACE))
		owner.start_pulling(passenger)
		if(isliving(passenger))
			log_combat(owner, passenger, "psionically translocated")

/// Mignięcie (Neekothing, Shift): krótki skok o 3 kafle w stronę, w którą patrzysz. Nadużycie parzy i rzuca losowo.
/datum/action/cooldown/spell/psionic/shift
	name = "Mignięcie"
	desc = "Skok o 3 kafle w stronę, w którą patrzysz. Zbyt częste mignięcia parzą i rzucają cię losowo."
	button_icon_state = "blink"
	psi_domain = PSI_DOMAIN_TRANSLOCATION
	cooldown_time = 2 SECONDS
	glimmer_min = 1
	glimmer_max = 2
	/// Mignięcia w ostatnich 30 s
	var/recent_shifts = 0

/datum/action/cooldown/spell/psionic/shift/cast(atom/cast_on)
	. = ..()
	recent_shifts++
	addtimer(CALLBACK(src, PROC_REF(forget_shift)), 30 SECONDS)
	var/mob/living/psion = owner
	if(recent_shifts > 4)
		psion.adjustFireLoss(5)
		to_chat(psion, span_warning("Przestrzeń parzy cię i wyrzuca w przypadkowe miejsce!"))
		do_teleport(psion, get_turf(psion), 3, channel = TELEPORT_CHANNEL_BLUESPACE)
		return
	var/turf/destination = get_turf(psion)
	for(var/i in 1 to 3)
		var/turf/next = get_step(destination, psion.dir)
		// zamknięte śluzy, okna i kraty też zatrzymują, także cienkie okno albo wiatrołap na krawędzi kafla (przez ściany tylko moc antagów)
		if(!next || is_blocked_turf(next, TRUE) || destination.LinkBlockedWithAccess(next, psion))
			break
		destination = next
	do_teleport(psion, destination, channel = TELEPORT_CHANNEL_BLUESPACE)

/datum/action/cooldown/spell/psionic/shift/proc/forget_shift()
	recent_shifts = max(recent_shifts - 1, 0)

/// Przejście przez ściany (Aurora, Warp): na pierwszy wolny kafel za ścianą. Tylko dla antagonistów (D74).
/datum/action/cooldown/spell/psionic/warp
	name = "Przejście przez ściany"
	desc = "Kliknij ścianę obok siebie: przechodzisz na pierwsze wolne miejsce za nią (do 3 kafli)."
	button_icon_state = "jaunt"
	psi_domain = PSI_DOMAIN_TRANSLOCATION
	psi_antag_only = TRUE
	psi_range = 1
	psi_target_living = FALSE
	cooldown_time = 20 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/warp/cast(atom/cast_on)
	. = ..()
	var/direction = get_dir(owner, cast_on)
	var/turf/check = get_turf(owner)
	for(var/i in 1 to 4)
		check = get_step(check, direction)
		if(!check)
			break
		if(!check.density && !is_blocked_turf(check, TRUE))
			if(i == 1)
				break // przed tobą nie ma ściany, zwykłe przejście
			do_teleport(owner, check, channel = TELEPORT_CHANNEL_BLUESPACE)
			return
	to_chat(owner, span_warning("Za tą przeszkodą nie ma wolnego miejsca."))

/// Niewidzialność psioniczna (Delta-V): ludzie cię nie widzą przez 30 s, każde trafienie ją zrywa
/datum/action/cooldown/spell/psionic/psionic_invisibility
	name = "Niewidzialność psioniczna"
	desc = "Przez 30 sekund ludzie prawie cię nie widzą. Każde trafienie zrywa niewidzialność."
	button_icon_state = "ninja_cloak"
	icon_icon = 'icons/mob/actions/actions_minor_antag.dmi'
	psi_domain = PSI_DOMAIN_TRANSLOCATION
	cooldown_time = 120 SECONDS
	glimmer_min = 5
	glimmer_max = 15

/datum/action/cooldown/spell/psionic/psionic_invisibility/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	psion.apply_status_effect(/datum/status_effect/psionic_invisibility)

/datum/status_effect/psionic_invisibility
	id = "psionic_invisibility"
	duration = 30 SECONDS
	alert_type = null

/datum/status_effect/psionic_invisibility/on_apply()
	animate(owner, alpha = 15, time = 1 SECONDS)
	to_chat(owner, span_notice("Wycofujesz się z cudzych myśli. Nikt cię nie zauważa."))
	RegisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_hit))
	return TRUE

/datum/status_effect/psionic_invisibility/on_remove()
	UnregisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE)
	animate(owner, alpha = 255, time = 1 SECONDS)
	to_chat(owner, span_warning("Znowu cię widać."))

/datum/status_effect/psionic_invisibility/proc/on_hit(datum/source, damage)
	SIGNAL_HANDLER
	if(damage > 0)
		qdel(src)

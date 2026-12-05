// NAUKA C (PSI1): moce z dziedziny „Ciało i walka” (kognitologia Neekothing).

/// Przewrót (Tumble): unik przewrotem o 2 kafle w stronę, w którą patrzysz
/datum/action/cooldown/spell/psionic/tumble
	name = "Przewrót"
	desc = "Unik przewrotem o 2 kafle w stronę, w którą patrzysz."
	button_icon_state = "blink"
	psi_domain = PSI_DOMAIN_BODY
	cooldown_time = 6 SECONDS
	glimmer_min = 0
	glimmer_max = 1

/datum/action/cooldown/spell/psionic/tumble/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	if(psion.buckled || !(psion.mobility_flags & MOBILITY_STAND))
		return
	psion.SpinAnimation(4, 1)
	var/direction = psion.dir
	for(var/i in 1 to 2)
		if(!step(psion, direction))
			break
	psion.setDir(direction)
	psion.adjustStaminaLoss(10)

/// Kopnięcie z obrotu (Roundhouse kick): obrażenia i odrzut o 3 kafle
/datum/action/cooldown/spell/psionic/roundhouse
	name = "Kopnięcie z obrotu"
	desc = "Kopnięcie z obrotu w osobę obok, które odrzuca ją o 3 kafle."
	button_icon_state = "cultfist"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_BODY
	psi_range = 1
	cooldown_time = 12 SECONDS
	glimmer_min = 0
	glimmer_max = 2

/datum/action/cooldown/spell/psionic/roundhouse/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/psion = owner
	psion.SpinAnimation(3, 1)
	psion.do_attack_animation(cast_on, ATTACK_EFFECT_KICK)
	cast_on.apply_damage(8 + psi_rank() * 2, BRUTE)
	cast_on.Knockdown(1 SECONDS)
	cast_on.throw_at(get_ranged_target_turf(cast_on, get_dir(psion, cast_on), 3), 3, 2, psion)
	playsound(cast_on, 'sound/weapons/punch1.ogg', 50, TRUE)
	cast_on.visible_message(span_danger("[psion] wymierza [cast_on] kopnięcie z obrotu!"), span_userdanger("[psion] kopie cię z obrotu!"))
	log_combat(psion, cast_on, "roundhouse kicked")

/// Seria kopnięć (Flurry): trzy szybkie kopnięcia w osobę obok
/datum/action/cooldown/spell/psionic/flurry
	name = "Seria kopnięć"
	desc = "Trzy szybkie kopnięcia w osobę obok, każde męczy i rani."
	button_icon_state = "cultfist"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_BODY
	psi_range = 1
	cooldown_time = 15 SECONDS
	glimmer_min = 0
	glimmer_max = 2

/datum/action/cooldown/spell/psionic/flurry/cast(mob/living/cast_on)
	. = ..()
	for(var/i in 0 to 2)
		addtimer(CALLBACK(src, PROC_REF(kick), cast_on), i * 0.3 SECONDS)
	log_combat(owner, cast_on, "flurry kicked")

/datum/action/cooldown/spell/psionic/flurry/proc/kick(mob/living/target)
	if(QDELETED(target) || QDELETED(owner) || !owner.Adjacent(target) || target.psionic_shielded()) // osłona założona w trakcie serii
		return
	owner.do_attack_animation(target, ATTACK_EFFECT_KICK)
	target.apply_damage(4 + psi_rank(), BRUTE)
	target.adjustStaminaLoss(12)
	playsound(target, 'sound/weapons/punch1.ogg', 40, TRUE)

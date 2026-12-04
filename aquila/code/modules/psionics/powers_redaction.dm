// NAUKA C (PSI1): moce z dziedziny „Redakcja” (leczenie). Bay, Aurora, Sojourn, Delta-V, Neekothing.
// Moce „na trzymanego albo na siebie” biorą osobę trzymaną w chwycie, a bez niej działają na psionika.

/// Naprawa ciała (Bay, Aurora: Mend): tamuje krwawienie, leczy rany, a od rangi 4 także złamania
/datum/action/cooldown/spell/psionic/mend
	name = "Naprawa ciała"
	desc = "Dotyk tamuje krwawienie i leczy rany. Przy wyższej randze zrasta też złamania i inne ciężkie urazy."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	psi_range = 1
	cooldown_time = 10 SECONDS
	glimmer_min = 2
	glimmer_max = 5

/datum/action/cooldown/spell/psionic/mend/cast(mob/living/cast_on)
	. = ..()
	var/rank = psi_rank()
	cast_on.heal_overall_damage(4 * rank, 4 * rank)
	if(iscarbon(cast_on))
		var/mob/living/carbon/patient = cast_on
		patient.cauterise_wounds(rank)
		for(var/datum/wound/wound as anything in patient.get_all_wounds())
			if(rank >= 4 || wound.severity <= WOUND_SEVERITY_MODERATE)
				wound.remove_wound()
				break
	to_chat(cast_on, span_nicegreen("Ciepło rozlewa się po twoich ranach."))
	to_chat(owner, span_notice("Splatasz na nowo tkanki [cast_on]."))

/// Regeneracja psioniczna (Delta-V): 8 s skupienia, potem lek we krwi. Głodzi.
/datum/action/cooldown/spell/psionic/psionic_regeneration
	name = "Regeneracja psioniczna"
	desc = "Po 8 sekundach skupienia twoje ciało zaczyna się leczyć. Kosztuje to sporo jedzenia."
	button_icon_state = "spacetime"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 120 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/psionic_regeneration/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	to_chat(owner, span_notice("Skupiasz się na własnym ciele..."))
	if(!do_after(owner, 8 SECONDS, target = owner))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/psionic/psionic_regeneration/cast(atom/cast_on)
	. = ..()
	owner.reagents?.add_reagent(/datum/reagent/medicine/omnizine, 10)
	owner.adjust_nutrition(-60)
	to_chat(owner, span_nicegreen("Twoje komórki zaczynają się dzielić jak szalone."))

/// Oczyszczenie z promieniowania (Bay, Cleanse)
/datum/action/cooldown/spell/psionic/cleanse
	name = "Oczyszczenie z promieniowania"
	desc = "Usuwa promieniowanie z trzymanej osoby albo z ciebie, a bez niego leczy uszkodzenia genetyczne."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 20 SECONDS

/datum/action/cooldown/spell/psionic/cleanse/cast(atom/cast_on)
	. = ..()
	var/mob/living/patient = held_or_self()
	var/datum/component/irradiated/radiation = patient.GetComponent(/datum/component/irradiated)
	if(radiation)
		qdel(radiation)
		to_chat(patient, span_nicegreen("Promieniowanie wyparowuje z twojego ciała."))
		return
	patient.adjustCloneLoss(-5 * psi_rank())
	to_chat(patient, span_nicegreen("Twoje komórki układają się w porządku."))

/// Oczyszczenie krwi (Sojourn, Psionic Purify): usuwa wszystkie chemikalia
/datum/action/cooldown/spell/psionic/purify
	name = "Oczyszczenie krwi"
	desc = "Usuwa z krwi trzymanej osoby albo z twojej wszystkie chemikalia, dobre i złe."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 30 SECONDS

/datum/action/cooldown/spell/psionic/purify/cast(atom/cast_on)
	. = ..()
	var/mob/living/patient = held_or_self()
	patient.reagents?.remove_all(1000)
	to_chat(patient, span_notice("Czujesz, jak krew przelewa się przez ciebie czysta jak woda."))

/// Skupienie (Bay, Aurora: Focus): usuwa senność i halucynacje, skraca paraliż, trochę synaptyzyny
/datum/action/cooldown/spell/psionic/focus
	name = "Skupienie"
	desc = "Rozprasza senność, halucynacje i otępienie u trzymanej osoby albo u ciebie."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 20 SECONDS

/datum/action/cooldown/spell/psionic/focus/cast(atom/cast_on)
	. = ..()
	var/mob/living/patient = held_or_self()
	patient.SetSleeping(0)
	patient.drowsyness = 0
	patient.adjust_hallucinations(-60 SECONDS)
	patient.confused = 0
	patient.AdjustParalyzed(-2 SECONDS)
	patient.reagents?.add_reagent(/datum/reagent/medicine/synaptizine, 5)
	to_chat(patient, span_notice("Twoje myśli nagle stają się jasne i ostre."))

/// Siła woli (Sojourn, Chosen Control): zrzuca ogłuszenie, paraliż, zmęczenie, kajdanki i chemię
/datum/action/cooldown/spell/psionic/willpower
	name = "Siła woli"
	desc = "Zrzucasz z siebie ogłuszenie, paraliż, zmęczenie, chemię i kajdanki."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	check_flags = NONE
	cooldown_time = 300 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/willpower/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	if(psion.stat >= UNCONSCIOUS)
		return
	psion.SetStun(0)
	psion.SetKnockdown(0)
	psion.SetParalyzed(0)
	psion.SetImmobilized(0)
	psion.adjustStaminaLoss(-100)
	psion.reagents?.remove_all(1000)
	if(iscarbon(psion))
		var/mob/living/carbon/carbon_psion = psion
		if(carbon_psion.handcuffed || carbon_psion.legcuffed)
			carbon_psion.uncuff()
	psion.visible_message(span_danger("[psion] prostuje się gwałtownie, a więzy z niego opadają!"), span_notice("Twoja wola łamie wszystko, co cię trzymało!"))

/// Uzupełnienie krwi (Aurora, Rejuvenate)
/datum/action/cooldown/spell/psionic/rejuvenate
	name = "Uzupełnienie krwi"
	desc = "Przywraca pełną objętość krwi trzymanej osobie albo tobie."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 60 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/rejuvenate/cast(atom/cast_on)
	. = ..()
	var/mob/living/patient = held_or_self()
	if(patient.blood_volume < BLOOD_VOLUME_NORMAL)
		patient.blood_volume = BLOOD_VOLUME_NORMAL
	to_chat(patient, span_nicegreen("Krew znowu krąży w tobie pełnym strumieniem."))

/// Leczenie mózgu (Sojourn, Cerebral Regeneration)
/datum/action/cooldown/spell/psionic/brain_mend
	name = "Leczenie mózgu"
	desc = "Leczy uszkodzenia mózgu i lekkie traumy trzymanej osoby albo twoje."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 60 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/brain_mend/cast(atom/cast_on)
	. = ..()
	var/mob/living/patient = held_or_self()
	patient.adjustOrganLoss(ORGAN_SLOT_BRAIN, -10 * psi_rank())
	if(iscarbon(patient))
		var/mob/living/carbon/carbon_patient = patient
		carbon_patient.cure_trauma_type(/datum/brain_trauma/mild, TRAUMA_RESILIENCE_BASIC)
	to_chat(patient, span_nicegreen("Mgła w twojej głowie się rozwiewa."))

/// Sytość (Sojourn, Psychosomatic Fullness): koniec głodu kosztem lekkich oparzeń
/datum/action/cooldown/spell/psionic/fullness
	name = "Sytość"
	desc = "Zaspokaja głód kosztem lekkich oparzeń."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 120 SECONDS

/datum/action/cooldown/spell/psionic/fullness/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	psion.set_nutrition(max(psion.nutrition, NUTRITION_LEVEL_FED))
	psion.adjustFireLoss(5)
	to_chat(psion, span_notice("Głód znika, a skóra lekko piecze."))

/// Przesterowanie (Neekothing, Overdrive): 20 s bez bólu i z mocniejszymi ciosami
/datum/action/cooldown/spell/psionic/overdrive
	name = "Przesterowanie"
	desc = "Przez 20 sekund nie czujesz bólu, rany cię nie spowalniają, a ciosy są mocniejsze."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_REDACTION
	cooldown_time = 166 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/overdrive/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	psion.apply_status_effect(/datum/status_effect/psionic_overdrive)

/datum/status_effect/psionic_overdrive
	id = "psionic_overdrive"
	duration = 20 SECONDS
	alert_type = null
	/// Gatunek, któremu dodano premię do ciosów (zmiana gatunku tworzy nowy, więc odejmujemy od tego samego)
	var/datum/weakref/boosted_species

/datum/status_effect/psionic_overdrive/on_apply()
	owner.add_traits(list(TRAIT_ANALGESIA, TRAIT_IGNOREDAMAGESLOWDOWN), id)
	if(ishuman(owner))
		var/mob/living/carbon/human/human_owner = owner
		human_owner.dna.species.punchdamage += 5
		boosted_species = WEAKREF(human_owner.dna.species)
	to_chat(owner, span_notice("Twoje ciało przechodzi na pełne obroty!"))
	return TRUE

/datum/status_effect/psionic_overdrive/on_remove()
	owner.remove_traits(list(TRAIT_ANALGESIA, TRAIT_IGNOREDAMAGESLOWDOWN), id)
	var/datum/species/boosted = boosted_species?.resolve()
	if(boosted)
		boosted.punchdamage -= 5
	boosted_species = null
	to_chat(owner, span_warning("Przesterowanie mija, a ból wraca."))

/// Wskrzeszenie (Bay, Revive): po 10 s ożywia ciało zmarłe niedawno. Tylko dla antagonistów (D74).
/datum/action/cooldown/spell/psionic/revive
	name = "Wskrzeszenie"
	desc = "Po 10 sekundach dotyku ożywia ciało zmarłe mniej niż 10 minut temu."
	button_icon_state = "revive"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_REDACTION
	psi_antag_only = TRUE
	psi_range = 1
	cooldown_time = 600 SECONDS
	glimmer_min = 30
	glimmer_max = 60

/datum/action/cooldown/spell/psionic/revive/is_valid_target(atom/cast_on)
	var/mob/living/carbon/human/corpse = cast_on
	if(!istype(corpse) || corpse.stat != DEAD)
		to_chat(owner, span_warning("Ta moc działa tylko na martwe ciało."))
		return FALSE
	if(world.time - corpse.timeofdeath > 10 MINUTES || HAS_TRAIT(corpse, TRAIT_HUSK) || !corpse.getorganslot(ORGAN_SLOT_BRAIN))
		to_chat(owner, span_warning("Na to ciało jest już za późno."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/psionic/revive/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	owner.visible_message(span_warning("[owner] kładzie dłonie na [cast_on] i zamyka oczy..."))
	if(!do_after(owner, 10 SECONDS, target = cast_on))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/psionic/revive/cast(mob/living/carbon/human/cast_on)
	. = ..()
	cast_on.adjustBruteLoss(-cast_on.getBruteLoss() * 0.7)
	cast_on.adjustFireLoss(-cast_on.getFireLoss() * 0.7)
	cast_on.adjustOxyLoss(-cast_on.getOxyLoss())
	cast_on.adjustToxLoss(-cast_on.getToxLoss())
	cast_on.blood_volume = max(cast_on.blood_volume, BLOOD_VOLUME_SAFE)
	cast_on.grab_ghost()
	if(!cast_on.revive())
		to_chat(owner, span_warning("Ciało nie chce przyjąć życia."))
		return
	cast_on.visible_message(span_danger("[cast_on] gwałtownie łapie powietrze!"))
	log_combat(owner, cast_on, "psionically revived")

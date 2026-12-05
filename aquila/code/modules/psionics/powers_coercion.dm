// NAUKA C (PSI1): moce z dziedziny „Przymus” (ból, strach, sen). Bay, Aurora, Neekothing, Sojourn, Delta-V.
// Moce bojowe są od początku (D36), ale rzadsze: dłuższe odnowienie i większy przyrost migotania.

/datum/mood_event/psionic_terror
	description = "<span class='boldwarning'>Coś obcego wbiło mi w umysł czysty strach.</span>\n"
	mood_change = -6
	timeout = 2 MINUTES

/// Agonia (Bay, Sojourn): ból jak uderzenie pałki
/datum/action/cooldown/spell/psionic/agony
	name = "Agonia"
	desc = "Zalewa ciało celu bólem, który wyczerpuje go jak pałka ogłuszająca."
	button_icon_state = "bonechill"
	psi_domain = PSI_DOMAIN_COERCION
	psi_range = 3
	cooldown_time = 20 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/agony/cast(mob/living/cast_on)
	. = ..()
	cast_on.adjustStaminaLoss(25 + 5 * psi_rank())
	to_chat(cast_on, span_userdanger("Każdy nerw w twoim ciele płonie bólem!"))
	cast_on.emote("scream")
	log_combat(owner, cast_on, "used psionic agony on")

/// Spazm (Bay, Aurora): cel upuszcza trzymane przedmioty
/datum/action/cooldown/spell/psionic/spasm
	name = "Spazm"
	desc = "Skurcz mięśni: cel prawdopodobnie upuści to, co trzyma."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_COERCION
	psi_range = 5
	cooldown_time = 25 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/spasm/cast(mob/living/cast_on)
	. = ..()
	cast_on.adjust_jitter(6 SECONDS)
	if(prob(75))
		cast_on.drop_all_held_items()
		cast_on.visible_message(span_warning("Ręce [cast_on] wykręca nagły skurcz!"), span_userdanger("Twoje ręce wykręca skurcz!"))
	else
		to_chat(cast_on, span_warning("Twoje mięśnie drgają, ale utrzymujesz chwyt."))
	log_combat(owner, cast_on, "used psionic spasm on")

/// Zamęt (Aurora, Mind Muddle)
/datum/action/cooldown/spell/psionic/muddle
	name = "Zamęt"
	desc = "Mąci myśli celu: dezorientacja i lekki ból."
	button_icon_state = "blind"
	psi_domain = PSI_DOMAIN_COERCION
	psi_range = 7
	cooldown_time = 15 SECONDS

/datum/action/cooldown/spell/psionic/muddle/cast(mob/living/cast_on)
	. = ..()
	cast_on.adjust_confusion(8 SECONDS)
	cast_on.adjustStaminaLoss(10)
	to_chat(cast_on, span_warning("Myśli plączą ci się w głowie."))
	log_combat(owner, cast_on, "used psionic muddle on")

/// Wspólne dla grozy i delirium: 20% szans, że moc odbije się na rzucającym (Neekothing)
/datum/action/cooldown/spell/psionic/proc/psi_backfire()
	if(!prob(20))
		return FALSE
	to_chat(owner, span_userdanger("Moc odbija się od cudzego umysłu i uderza w twój!"))
	return TRUE

/// Groza (Neekothing, Cause Terror)
/datum/action/cooldown/spell/psionic/terror
	name = "Groza"
	desc = "Wbija w umysł celu czysty strach. Może się odbić na tobie."
	button_icon_state = "horror"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_COERCION
	psi_range = 7
	cooldown_time = 50 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/terror/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/victim = psi_backfire() ? owner : cast_on
	victim.add_mood_event("psionic_terror", /datum/mood_event/psionic_terror)
	victim.adjust_jitter(10 SECONDS)
	to_chat(victim, span_userdanger("Ogarnia cię paraliżujący strach!"))
	if(prob(50))
		victim.Paralyze(2 SECONDS)
	log_combat(owner, victim, "used psionic terror on")

/// Fala grozy (Neekothing, Oppression i Psiterror): groza dla wszystkich w zasięgu wzroku
/datum/action/cooldown/spell/psionic/terror_wave
	name = "Fala grozy"
	desc = "Strach dla wszystkich w zasięgu wzroku. Przewraca i paraliżuje na kilka sekund."
	button_icon_state = "horror"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_COERCION
	cooldown_time = 100 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/terror_wave/cast(atom/cast_on)
	. = ..()
	owner.visible_message(span_danger("Od [owner] bije fala czystej grozy!"), span_notice("Wypuszczasz falę grozy."))
	for(var/mob/living/carbon/victim in view(7, owner))
		if(victim == owner || victim.stat == DEAD || victim.psionic_shielded())
			continue
		victim.add_mood_event("psionic_terror", /datum/mood_event/psionic_terror)
		victim.Knockdown(rand(2, 7) SECONDS)
		victim.adjust_jitter(10 SECONDS)
		to_chat(victim, span_userdanger("Fala grozy zwala cię z nóg!"))
		log_combat(owner, victim, "used psionic terror wave on")

/// Delirium (Neekothing, Cause delirium)
/datum/action/cooldown/spell/psionic/delirium
	name = "Delirium"
	desc = "Wywołuje u celu halucynacje i może go przewrócić. Może się odbić na tobie."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_COERCION
	psi_range = 7
	cooldown_time = 125 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/delirium/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/victim = psi_backfire() ? owner : cast_on
	victim.adjust_hallucinations(30 SECONDS)
	if(prob(66))
		victim.Knockdown(2 SECONDS)
	to_chat(victim, span_warning("Świat wokół ciebie zaczyna się rozjeżdżać."))
	log_combat(owner, victim, "used psionic delirium on")

/// Złamanie umysłu (Neekothing, Mind break): delirium dla wszystkich w zasięgu wzroku
/datum/action/cooldown/spell/psionic/mind_break
	name = "Złamanie umysłu"
	desc = "Halucynacje dla wszystkich w zasięgu wzroku."
	button_icon_state = "mindread"
	psi_domain = PSI_DOMAIN_COERCION
	cooldown_time = 100 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/mind_break/cast(atom/cast_on)
	. = ..()
	for(var/mob/living/carbon/victim in view(7, owner))
		if(victim == owner || victim.stat == DEAD || victim.psionic_shielded())
			continue
		victim.adjust_hallucinations(40 SECONDS)
		to_chat(victim, span_warning("Coś pęka w twojej głowie i rzeczywistość się rozsypuje."))
		log_combat(owner, victim, "used psionic mind break on")

/// Oślepiający krzyk (Bay, Blindstrike): błysk, ogłuszenie słuchu i dezorientacja wokół, promień rośnie z rangą
/datum/action/cooldown/spell/psionic/blindstrike
	name = "Oślepiający krzyk"
	desc = "Psioniczny krzyk oślepia, ogłusza i dezorientuje wszystkich wokół ciebie."
	button_icon_state = "blind"
	psi_domain = PSI_DOMAIN_COERCION
	cooldown_time = 40 SECONDS
	glimmer_min = 5
	glimmer_max = 15

/datum/action/cooldown/spell/psionic/blindstrike/cast(atom/cast_on)
	. = ..()
	owner.visible_message(span_danger("[owner] wydaje bezgłośny krzyk, od którego bolą oczy!"))
	for(var/mob/living/carbon/victim in view(psi_rank(), owner))
		if(victim == owner || victim.psionic_shielded())
			continue
		victim.flash_act(1, TRUE)
		victim.soundbang_act(1, 5, 5, 3)
		victim.adjust_confusion(6 SECONDS)
		log_combat(owner, victim, "used psionic blindstrike on")

/// Masowe uśpienie (Delta-V, Mass Sleep): po 4 s ostrzeżenia usypia wszystkich w promieniu 2
/datum/action/cooldown/spell/psionic/mass_sleep
	name = "Masowe uśpienie"
	desc = "Po 4 sekundach skupienia usypia wszystkich w promieniu 2 kafli na 5 sekund."
	button_icon_state = "spacetime"
	psi_domain = PSI_DOMAIN_COERCION
	cooldown_time = 60 SECONDS
	glimmer_min = 15
	glimmer_max = 30

/datum/action/cooldown/spell/psionic/mass_sleep/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	owner.visible_message(span_warning("Powietrze wokół [owner] gęstnieje od senności..."), span_notice("Zbierasz senność wokół siebie..."))
	if(!do_after(owner, 4 SECONDS, target = owner))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/psionic/mass_sleep/cast(atom/cast_on)
	. = ..()
	for(var/mob/living/victim in range(2, owner))
		if(victim == owner || victim.stat == DEAD || victim.psionic_shielded())
			continue
		victim.Sleeping(5 SECONDS)
		log_combat(owner, victim, "used psionic mass sleep on")

/// Uśpienie dotykiem (Sojourn, Peace of Mind): osoba trzymana w chwycie zasypia
/datum/action/cooldown/spell/psionic/peace_of_mind
	name = "Uśpienie dotykiem"
	desc = "Usypia osobę, którą trzymasz w chwycie."
	button_icon_state = "spacetime"
	psi_domain = PSI_DOMAIN_COERCION
	cooldown_time = 60 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/peace_of_mind/cast(atom/cast_on)
	. = ..()
	var/mob/living/victim = owner.pulling
	if(!isliving(victim) || !owner.Adjacent(victim))
		to_chat(owner, span_warning("Najpierw kogoś chwyć."))
		return
	if(!psi_can_affect(victim))
		return
	victim.Sleeping(8 SECONDS + psi_rank() * 1 SECONDS)
	to_chat(victim, span_warning("Ogarnia cię nieodparta senność..."))
	log_combat(owner, victim, "used psionic peace of mind on")

/// Krwotok mózgu (Sojourn, Cerebral Hemorrhage): tylko dla antagonistów (D74)
/datum/action/cooldown/spell/psionic/cerebral_hemorrhage
	name = "Krwotok mózgu"
	desc = "Rozrywa naczynia w mózgu osoby, którą trzymasz. Słabsze stworzenia ginią na miejscu."
	button_icon_state = "gib"
	psi_domain = PSI_DOMAIN_COERCION
	psi_antag_only = TRUE
	cooldown_time = 120 SECONDS
	glimmer_min = 20
	glimmer_max = 40

/datum/action/cooldown/spell/psionic/cerebral_hemorrhage/cast(atom/cast_on)
	. = ..()
	var/mob/living/victim = owner.pulling
	if(!isliving(victim) || !owner.Adjacent(victim))
		to_chat(owner, span_warning("Najpierw kogoś chwyć."))
		return
	if(!psi_can_affect(victim))
		return
	if(iscarbon(victim))
		victim.adjustOrganLoss(ORGAN_SLOT_BRAIN, 60)
		victim.emote("scream")
	else
		victim.adjustBruteLoss(60)
	victim.visible_message(span_danger("Z nosa i uszu [victim] tryska krew!"), span_userdanger("Coś pęka ci w głowie!"))
	log_combat(owner, victim, "used psionic cerebral hemorrhage on")

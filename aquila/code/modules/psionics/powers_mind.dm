// NAUKA C (PSI1): moce z dziedziny „Umysł innych” (zamiana, oswojenie, zniewolenie, przebudzenie, przejęcie bólu).

/// Zamiana umysłów (Delta-V, Mind Swap). Moce idą z ciałem (gen jest w DNA), więc nowy właściciel ciała je dostaje.
/datum/action/cooldown/spell/psionic/mind_swap
	name = "Zamiana umysłów"
	desc = "Zamienia cię ciałami z celem w zasięgu 8 kafli. Obaj tracicie na chwilę przytomność."
	button_icon_state = "mindswap"
	psi_domain = PSI_DOMAIN_MIND
	psi_range = 8
	cooldown_time = 240 SECONDS
	glimmer_min = 5
	glimmer_max = 15

/datum/action/cooldown/spell/psionic/mind_swap/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return
	var/mob/living/victim = cast_on
	if(!victim.mind || !victim.key || victim.stat == DEAD || !ishuman(victim))
		to_chat(owner, span_warning("Ten umysł jest pusty albo martwy. Nie ma z czym się zamienić."))
		return FALSE
	if(HAS_TRAIT(victim, TRAIT_NO_MINDSWAP) || HAS_TRAIT(owner, TRAIT_NO_MINDSWAP))
		to_chat(owner, span_warning("Ten umysł jest nieosiągalny, coś trzyma go w miejscu!"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/psionic/mind_swap/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/caster = owner
	if(!caster.mind)
		return
	log_combat(caster, cast_on, "psionically swapped minds with")
	var/mob/dead/observer/ghost = cast_on.ghostize(FALSE)
	caster.mind.transfer_to(cast_on)
	ghost.mind.transfer_to(caster)
	if(ghost.key)
		caster.key = ghost.key
	qdel(ghost)
	caster.Unconscious(10 SECONDS)
	cast_on.Unconscious(10 SECONDS)
	SEND_SOUND(caster, sound('sound/magic/mandswap.ogg'))
	SEND_SOUND(cast_on, sound('sound/magic/mandswap.ogg'))

/// Oswojenie umysłu (Sojourn, Mindjack): zwierzę albo słabszy stwór przechodzi na twoją stronę
/datum/action/cooldown/spell/psionic/mindjack
	name = "Oswojenie umysłu"
	desc = "Zwierzę albo słabszy stwór bez gracza staje się twoim przyjacielem. Siła stwora zależy od twojej rangi."
	button_icon_state = "barn"
	psi_domain = PSI_DOMAIN_MIND
	psi_range = 7
	cooldown_time = 60 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/mindjack/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return
	var/mob/living/creature = cast_on
	if(iscarbon(creature) || issilicon(creature) || creature.key || ismegafauna(creature))
		to_chat(owner, span_warning("Ten umysł jest zbyt złożony, żeby go oswoić."))
		return FALSE
	if(creature.maxHealth > 40 * psi_rank())
		to_chat(owner, span_warning("Ten stwór jest dla ciebie za silny."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/psionic/mindjack/cast(mob/living/cast_on)
	. = ..()
	cast_on.faction = owner.faction.Copy()
	cast_on.befriend(owner)
	cast_on.ai_controller?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	if(istype(cast_on, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/hostile_creature = cast_on
		hostile_creature.LoseTarget()
	cast_on.visible_message(span_notice("[cast_on] uspokaja się i patrzy na [owner] z oddaniem."))

/// Zniewolenie (Bay, Mindslave): po 8 s chwytu cel zostaje sługą psionika. Tylko dla antagonistów (D74).
/datum/action/cooldown/spell/psionic/enthrall
	name = "Zniewolenie"
	desc = "Po 8 sekundach trzymania w chwycie umysł ofiary należy do ciebie."
	button_icon_state = "dominate"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_MIND
	psi_antag_only = TRUE
	cooldown_time = 300 SECONDS
	glimmer_min = 20
	glimmer_max = 40
	/// Ofiara, która przeszła 8 s oczekiwania; cast zniewala tylko ją
	var/datum/weakref/enthrall_target

/datum/action/cooldown/spell/psionic/enthrall/before_cast(atom/cast_on)
	. = ..()
	enthrall_target = null
	if(. & SPELL_CANCEL_CAST)
		return
	var/mob/living/carbon/human/victim = owner.pulling
	if(!istype(victim) || !owner.Adjacent(victim) || !victim.mind)
		to_chat(owner, span_warning("Najpierw chwyć kogoś, kto ma umysł."))
		return . | SPELL_CANCEL_CAST
	if(!psi_can_affect(victim) || victim.mind.has_antag_datum(/datum/antagonist/psionic_thrall))
		return . | SPELL_CANCEL_CAST
	to_chat(victim, span_userdanger("Coś obcego wdziera się w twoje myśli!"))
	if(!do_after(owner, 8 SECONDS, target = victim, extra_checks = CALLBACK(src, PROC_REF(still_holding), victim)))
		return . | SPELL_CANCEL_CAST
	enthrall_target = WEAKREF(victim)

/// Chwyt nie przeszedł na kogoś innego w trakcie oczekiwania, a moc nie została w tym czasie stłumiona (cisza noosfery, Wyssanie, folia)
/datum/action/cooldown/spell/psionic/enthrall/proc/still_holding(mob/living/victim)
	return owner?.pulling == victim && can_cast_spell(FALSE)

/datum/action/cooldown/spell/psionic/enthrall/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/victim = owner.pulling
	var/mob/living/carbon/human/waited = enthrall_target?.resolve()
	enthrall_target = null
	if(!istype(victim) || victim != waited || !victim.mind || !owner.mind)
		return
	if(!psi_can_affect(victim)) // osłona założona w trakcie oczekiwania
		return
	var/datum/antagonist/psionic_thrall/thrall = new
	thrall.master = owner.mind
	victim.mind.add_antag_datum(thrall)
	log_combat(owner, victim, "psionically enthralled")

/// Sługa psionika (moc Zniewolenie). Uwalnia go toksyna łamiąca umysł.
/datum/antagonist/psionic_thrall
	name = "Sługa psionika"
	banning_key = ROLE_BRAINWASHED
	roundend_category = "słudzy psioników"
	antagpanel_category = "Psionika"
	show_in_antagpanel = TRUE
	show_name_in_check_antagonists = TRUE
	/// Umysł psionika, któremu służy
	var/datum/mind/master

/datum/antagonist/psionic_thrall/on_gain()
	var/datum/objective/obey = new
	obey.owner = owner
	obey.explanation_text = "Służ [master?.name || "swojemu panu"] i wykonuj jego polecenia."
	obey.completed = TRUE
	objectives += obey
	return ..()

/datum/antagonist/psionic_thrall/greet()
	to_chat(owner.current, span_userdanger("Twój umysł należy teraz do [master?.name || "psionika"]. Wykonuj jego polecenia."))

/datum/antagonist/psionic_thrall/farewell()
	to_chat(owner.current, span_notice("Obca wola znika z twoich myśli. Znowu jesteś sobą."))

/// Przebudzenie (Aurora, Awaken): budzi gen potencjału u dotkniętej osoby. Rzucający płaci obrażeniami mózgu.
/datum/action/cooldown/spell/psionic/awaken_other
	name = "Przebudzenie"
	desc = "Dotykiem budzi uśpiony potencjał psioniczny u innej osoby. Kosztuje cię to 10 obrażeń mózgu."
	button_icon_state = "mutate"
	psi_domain = PSI_DOMAIN_MIND
	psi_range = 1
	cooldown_time = 120 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/awaken_other/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/caster = owner
	caster.adjustOrganLoss(ORGAN_SLOT_BRAIN, 10)
	var/mob/living/carbon/target = cast_on
	if(!istype(target) || !target.has_psionic_potential())
		to_chat(owner, span_warning("Sięgasz w umysł [cast_on], ale nie ma w nim nic do obudzenia."))
		return
	if(target.psi_rank >= 2)
		to_chat(owner, span_warning("Umysł [cast_on] już jest przebudzony."))
		return
	target.psionic_awaken("moc Przebudzenie")
	log_combat(owner, target, "psionically awakened")

/// Przejęcie bólu (Sojourn, Pain Transference): bierzesz na siebie część ran trzymanej osoby
/datum/action/cooldown/spell/psionic/pain_transference
	name = "Przejęcie bólu"
	desc = "Leczysz część ran osoby, którą trzymasz w chwycie, ale połowę jej bólu bierzesz na siebie."
	button_icon_state = "soultap"
	psi_domain = PSI_DOMAIN_MIND
	cooldown_time = 30 SECONDS

/datum/action/cooldown/spell/psionic/pain_transference/cast(atom/cast_on)
	. = ..()
	var/mob/living/victim = owner.pulling
	var/mob/living/caster = owner
	if(!isliving(victim) || !owner.Adjacent(victim))
		to_chat(owner, span_warning("Najpierw chwyć osobę, której ból chcesz przejąć."))
		return
	var/amount = 10 * psi_rank()
	var/brute = min(victim.getBruteLoss(), amount)
	var/burn = min(victim.getFireLoss(), amount)
	victim.adjustBruteLoss(-brute)
	victim.adjustFireLoss(-burn)
	caster.adjustBruteLoss(brute / 2)
	caster.adjustFireLoss(burn / 2)
	to_chat(victim, span_nicegreen("Ból nagle słabnie, jakby ktoś go z ciebie zdjął."))
	to_chat(caster, span_warning("Cudzy ból wlewa się w twoje ciało."))

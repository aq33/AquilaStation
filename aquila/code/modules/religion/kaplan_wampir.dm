// AQUILA - kapłan i woda święcona przeciw wampirowi (przegląd kapłana, raport/kaplan_01).
// Wzory: Goon (Prawdziwa Wiara, kara za zniewolenie i krew kapłana), Paradise i /vg/ (woda święcona, uwalnianie sług).

/// Ile vitae na cykl odbiera wampirowi woda święcona w organizmie
#define AQ_HOLY_WATER_VITAE_DRAIN 15
/// Po tylu cyklach wody święconej (0,4 j. na cykl, ok. 24 j.) sługa wampira może odzyskać wolną wolę (33% na cykl)
#define AQ_HOLY_WATER_VASSAL_CYCLES 60
/// Po tylu cyklach (ok. 28 j.) sługa odzyskuje wolną wolę na pewno, więc 30 j. zawsze wystarczy
#define AQ_HOLY_WATER_VASSAL_CYCLES_SURE 70
/// Ile vitae na cykl traci wampir pijący krew kapłana (zamiast ją zyskać)
#define AQ_HOLY_BLOOD_VITAE_LOSS 30

/// Kapłan (każda rola kapłańska) opiera się mocom umysłu wampira, dopóki ten nie osiągnie pełnej siły.
/// Z kijem kapłańskim w ręku opiera się zawsze.
/mob/living/proc/aq_resists_vampire(datum/antagonist/vampire/vampire)
	if(!mind?.holy_role)
		return FALSE
	if(locate(/obj/item/nullrod) in held_items)
		return TRUE
	return !vampire || vampire.vampire_level < AQ_VAMPIRE_FULL_POWER_LEVEL

/// Wspólny komunikat mocy celowanych: TRUE, gdy cel się opiera
/datum/action/vampire/proc/aq_target_resists(atom/target_atom)
	var/mob/living/target = target_atom
	if(!istype(target) || !target.aq_resists_vampire(vampiredatum_power))
		return FALSE
	owner.balloon_alert(owner, "[target] patrzy ci prosto w oczy.")
	to_chat(target, span_notice("Coś próbuje wedrzeć się do twojego umysłu, ale wiara cię chroni."))
	return TRUE

/datum/action/vampire/targeted/mesmerize/check_valid_target(atom/target_atom)
	. = ..()
	if(. && aq_target_resists(target_atom))
		return FALSE

/datum/action/vampire/targeted/command/check_valid_target(atom/target_atom)
	. = ..()
	if(. && aq_target_resists(target_atom))
		return FALSE

/datum/action/vampire/targeted/entrance/check_valid_target(atom/target_atom)
	. = ..()
	if(. && aq_target_resists(target_atom))
		return FALSE

/datum/action/vampire/targeted/summon/check_valid_target(atom/target_atom)
	. = ..()
	if(. && aq_target_resists(target_atom))
		return FALSE

/datum/action/vampire/awe/can_affect(mob/living/victim)
	. = ..()
	if(. && victim.aq_resists_vampire(vampiredatum_power))
		return FALSE

/datum/action/vampire/force_of_personality/can_affect(mob/living/victim)
	. = ..()
	if(. && victim.aq_resists_vampire(vampiredatum_power))
		return FALSE

/// Próba zniewolenia kapłana parzy wampira i go przewraca (Goon)
/datum/antagonist/vampire/can_make_vassal(mob/living/conversion_target, ignore_concious_check = FALSE)
	if(conversion_target?.mind?.holy_role && isliving(owner.current))
		var/mob/living/living_vampire = owner.current
		living_vampire.visible_message(
			span_danger("[living_vampire] odskakuje z sykiem, a skóra dymi mu jak przypalona!"),
			span_userdanger("Wiara [conversion_target] pali cię żywym ogniem!"))
		living_vampire.adjustFireLoss(30)
		living_vampire.Knockdown(4 SECONDS)
		INVOKE_ASYNC(living_vampire, TYPE_PROC_REF(/mob, emote), "scream")
		return FALSE
	return ..()

/// Krew kapłana pali wampira: zamiast vitae traci je co cykl żerowania i dostaje oparzenia
/datum/action/vampire/targeted/feed/handle_feeding(mob/living/carbon/target, mult = 1)
	if(!target?.mind?.holy_role || !vampiredatum_power)
		return ..()
	var/vitae_before = vampiredatum_power.current_vitae
	var/goal_before = vampiredatum_power.vitae_goal_progress
	. = ..()
	vampiredatum_power.vitae_goal_progress = goal_before
	vampiredatum_power.adjust_vitae(vitae_before - vampiredatum_power.current_vitae - AQ_HOLY_BLOOD_VITAE_LOSS)
	vampiredatum_power.update_hud()
	var/mob/living/living_owner = owner
	living_owner.adjustFireLoss(5)
	to_chat(living_owner, span_userdanger("Święta krew pali ci gardło!"))

// --- Woda święcona ---

/datum/reagent/water/holywater/on_mob_life(mob/living/carbon/M)
	// Rdzeń zakłada licznik cykli dopiero w swoim wywołaniu, więc w pierwszym cyklu robimy to za niego (on doliczy 1)
	if(!islist(data))
		data = list("misc" = 0)
	var/datum/antagonist/vampire/vampire = IS_VAMPIRE(M)
	if(vampire)
		aq_burn_vampire(M, vampire)
	else if(IS_VASSAL(M))
		aq_free_vassal(M)
	return ..()

/// Wampir z zapasem krwi traci vitae i siły, bez zapasu płonie coraz mocniej (Paradise)
/datum/reagent/water/holywater/proc/aq_burn_vampire(mob/living/carbon/M, datum/antagonist/vampire/vampire)
	if(vampire.current_vitae > 0)
		vampire.adjust_vitae(-AQ_HOLY_WATER_VITAE_DRAIN)
		vampire.update_hud()
		M.adjustStaminaLoss(5)
		M.jitteriness = min(M.jitteriness + 4, 10)
		if(prob(10))
			to_chat(M, span_danger("Święta woda wypala ci krew w żyłach!"))
			INVOKE_ASYNC(M, TYPE_PROC_REF(/mob, emote), "scream")
		return
	data["aq_vampire_burn"]++
	switch(data["aq_vampire_burn"])
		if(1 to 4)
			to_chat(M, span_warning("Coś syczy ci w pustych żyłach."))
		if(5 to 12)
			to_chat(M, span_danger("Woda święcona pali cię od środka!"))
			M.adjustFireLoss(1)
		if(13 to INFINITY)
			M.visible_message(span_danger("[M] nagle staje w płomieniach w olśniewającym białym blasku!"), span_userdanger("Stajesz w świętym ogniu!"))
			M.adjust_fire_stacks(3)
			M.IgniteMob()
			M.adjustFireLoss(3)

/// Sługa wampira po długim działaniu wody święconej może odzyskać wolną wolę (Paradise)
/datum/reagent/water/holywater/proc/aq_free_vassal(mob/living/carbon/M)
	if(data["misc"] < AQ_HOLY_WATER_VASSAL_CYCLES)
		if(prob(5))
			to_chat(M, span_notice("Mgła na chwilę ustępuje ci sprzed oczu..."))
			INVOKE_ASYNC(M, TYPE_PROC_REF(/mob, emote), "cough")
		return
	if(prob(33) || data["misc"] >= AQ_HOLY_WATER_VASSAL_CYCLES_SURE)
		M.mind.remove_antag_datum(/datum/antagonist/vassal)

/// Ochlapanie wodą święconą parzy wampira (kombinezon chroni jak przed innymi płynami)
/datum/reagent/water/holywater/reaction_mob(mob/living/M, method = TOUCH, reac_volume, show_message = 1, touch_protection = 0)
	. = ..()
	if(!(method in list(TOUCH, VAPOR)) || !IS_VAMPIRE(M))
		return
	var/burn = min(reac_volume, 30) * 0.5 * (1 - touch_protection)
	if(burn <= 0)
		return
	M.adjustFireLoss(burn)
	to_chat(M, span_userdanger("Woda święcona parzy ci skórę!"))

// --- Biblia: kapłan uwalnia sługę wampira (/vg/) ---

/// Biblia w rękach kapłana, poza trybem walki, na słudze wampira z wodą święconą we krwi zrywa więź po 5 sekundach
/obj/item/storage/book/bible/attack(mob/living/M, mob/living/carbon/human/user, heal_mode = TRUE)
	if(!istype(M) || !istype(user) || !IS_VASSAL(M) || !user.mind?.holy_role || user.combat_mode)
		return ..()
	if(!M.reagents?.has_reagent(/datum/reagent/water/holywater) || M.stat == DEAD)
		return ..()
	user.visible_message(span_notice("[user] kładzie [src] na głowie [M] i zaczyna się modlić."), span_notice("Kładziesz [src] na głowie [M] i zaczynasz się modlić."))
	if(!do_after(user, 5 SECONDS, target = M) || !IS_VASSAL(M))
		return TRUE
	to_chat(user, span_notice("W imię [deity_name], uwolnij tę duszę!"))
	M.mind.remove_antag_datum(/datum/antagonist/vassal)
	return TRUE

#undef AQ_HOLY_WATER_VITAE_DRAIN
#undef AQ_HOLY_WATER_VASSAL_CYCLES
#undef AQ_HOLY_WATER_VASSAL_CYCLES_SURE
#undef AQ_HOLY_BLOOD_VITAE_LOSS

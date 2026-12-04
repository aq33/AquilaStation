/*
 * NAUKA C (BIO3): wiek szlamów. Pomysł i liczby z ss220-space/Paradise#1358 („Slime evolution”), kod napisany od nowa
 * na naszych szlamach (is_adult zostaje, wiek to osobna zmienna).
 * - Dorosły szlam gotowy do podziału z szansą `SLIME_AGING_CHANCE` starzeje się zamiast dzielić: stary (300 PŻ, 4 rdzenie),
 *   potem prastary (400 PŻ, 8 rdzeni). Wzrost tylko powiększeniem sprite'a (1,25 i 1,75), jak w SS220.
 * - Stary dzieli się na 6 młodych, prastary na 8 (SS220: 9 i 18; limit, żeby cela się nie zapchała), zawsze w granicy max_slimes.
 * - Prastary przy kolejnym wzroście może stać się szlamoczłowiekiem, ale tylko z graczem (D31): szlam z graczem
 *   przemienia się od razu, dziki szlam pyta duchy. Bez chętnego dzieli się normalnie.
 */
#define SLIME_AGE_NORMAL 0
#define SLIME_AGE_OLD 1
#define SLIME_AGE_ELDER 2
#define SLIME_AGING_CHANCE 25

/mob/living/simple_animal/slime
	/// Wiek ponad dorosłość: SLIME_AGE_NORMAL, SLIME_AGE_OLD, SLIME_AGE_ELDER
	var/slime_age = SLIME_AGE_NORMAL
	/// Trwa ankieta duchów na szlamoczłowieka
	var/slimeman_polling = FALSE
	/// Nikt nie chciał zostać szlamoczłowiekiem, więc szlam dzieli się normalnie
	var/slimeman_declined = FALSE
	/// Numer bieżącej ankiety; odmłodzenie go podbija, więc wynik ankiety rozpoczętej przez prastarego szlama przepada
	var/slimeman_poll_serial = 0

/mob/living/simple_animal/slime/update_name()
	// wracamy do nazwy dorosłego, żeby bazowe update_name ją rozpoznało (kolor), i dokładamy dokładnie jeden przedrostek wieku
	name = replacetext(replacetext(name, "prastary szlam", "dorosły szlam"), "stary szlam", "dorosły szlam")
	. = ..()
	switch(slime_age)
		if(SLIME_AGE_OLD)
			name = replacetext(name, "dorosły szlam", "stary szlam")
		if(SLIME_AGE_ELDER)
			name = replacetext(name, "dorosły szlam", "prastary szlam")
	real_name = name

/mob/living/simple_animal/slime/examine(mob/user)
	. = ..()
	switch(slime_age)
		if(SLIME_AGE_OLD)
			. += span_notice("To stary szlam: jest większy, silniejszy i ma więcej rdzeni.")
		if(SLIME_AGE_ELDER)
			. += span_notice("To prastary szlam: ogromny, bardzo silny i pełen rdzeni.")

/// Śmierć dorosłego szlama odmładza go (death() robi z niego młodego), więc cofa też wiek i jego premie
/mob/living/simple_animal/slime/death(gibbed)
	if(!gibbed && is_adult && stat != DEAD && slime_age)
		resize = (slime_age == SLIME_AGE_OLD) ? 1 / 1.25 : 1 / 1.75
		slime_age = SLIME_AGE_NORMAL
		slimeman_poll_serial++
		cores = initial(cores)
		update_transform()
	return ..()

/mob/living/simple_animal/slime/Reproduce()
	if(stat || !is_adult || amount_grown < SLIME_EVOLUTION_THRESHOLD || GLOB.total_slimes >= CONFIG_GET(number/max_slimes))
		return ..()
	if(slimeman_polling)
		return
	if(slime_age < SLIME_AGE_ELDER && !(transformeffects & SLIME_EFFECT_CERULEAN) && prob(SLIME_AGING_CHANCE))
		age_up()
		return
	if(slime_age == SLIME_AGE_ELDER && !slimeman_declined)
		if(key) // gracz w ciele; sam pozostawiony umysł bez gracza nie wystarczy
			become_slimeperson(null)
			return
		INVOKE_ASYNC(src, PROC_REF(poll_slimeperson))
		return
	var/extra = 0
	switch(slime_age)
		if(SLIME_AGE_OLD)
			extra = 2
		if(SLIME_AGE_ELDER)
			extra = 4
	extra = min(extra, CONFIG_GET(number/max_slimes) - GLOB.total_slimes - 4)
	if(extra > 0)
		var/datum/component/nanites/original_nanites = GetComponent(/datum/component/nanites)
		for(var/i in 1 to extra)
			make_baby(drop_location(), FALSE, SLIME_DEFAULT_NUTRITION, round(powerlevel / 4), FALSE, TRUE, original_nanites)
	return ..()

/// Szlam starzeje się o jeden stopień zamiast się dzielić
/mob/living/simple_animal/slime/proc/age_up()
	if(slime_age >= SLIME_AGE_ELDER)
		return FALSE
	slime_age++
	amount_grown = 0
	var/old_max = maxHealth
	if(slime_age == SLIME_AGE_OLD)
		maxHealth = 300
		cores = 4
		resize = 1.25
	else
		maxHealth = 400
		cores = 8
		resize = 1.4 // 1,25 × 1,4 = 1,75 jak w SS220
	if(transformeffects & SLIME_EFFECT_METAL)
		maxHealth = round(maxHealth * 1.3)
	health += maxHealth - old_max
	update_transform()
	update_name()
	visible_message(span_notice("[src] pęcznieje i gęstnieje: starzeje się!"), span_notice("<i>Rosnę... Staję się starszy.</i>"))
	return TRUE

/// Dziki prastary szlam szuka ducha, który zostanie szlamoczłowiekiem
/mob/living/simple_animal/slime/proc/poll_slimeperson()
	slimeman_polling = TRUE
	var/serial = ++slimeman_poll_serial
	var/mob/chosen = SSpolling.poll_ghost_candidates(new /datum/poll_config(
		question = "Prastary szlam ([colour]) zmienia się w szlamoczłowieka. Chcesz nim zagrać?",
		check_jobban = ROLE_SENTIENCE,
		poll_time = 20 SECONDS,
		alert_pic = src,
		jump_target = src,
		role_name_text = "szlamoczłowiek",
		amount_to_pick = 1,
	))
	slimeman_polling = FALSE
	finish_slimeperson_poll(chosen, serial)

/// Wynik ankiety `serial`. Przepada, gdy szlam w trakcie zginął, odmłodził się (śmierć dorosłego) albo nie jest już prastary.
/mob/living/simple_animal/slime/proc/finish_slimeperson_poll(mob/chosen, serial)
	if(QDELETED(src) || stat == DEAD || serial != slimeman_poll_serial || !is_adult || slime_age != SLIME_AGE_ELDER)
		return null
	if(!chosen)
		slimeman_declined = TRUE
		return null
	return become_slimeperson(chosen)

/// Przemiana prastarego szlama w szlamoczłowieka. `ghost` to wybrany duch albo null, gdy szlam ma już gracza.
/mob/living/simple_animal/slime/proc/become_slimeperson(mob/ghost)
	var/turf/where = get_turf(src)
	var/mob/living/carbon/human/slimeperson = new(where)
	slimeperson.set_species(/datum/species/jelly/slime)
	var/static/list/slime_hex = list("grey" = "BBBBBB", "purple" = "B36BE3", "metal" = "8C8C8C", "orange" = "FF9933", "blue" = "66B2FF",
		"dark blue" = "3355CC", "dark purple" = "6A3D9A", "yellow" = "FFFF66", "silver" = "D9D9D9", "pink" = "FF99CC", "red" = "FF4D4D",
		"gold" = "FFD24D", "green" = "66FF66", "adamantine" = "4DD2B3", "oil" = "4D4D4D", "light pink" = "FFCCE5", "bluespace" = "66E0FF",
		"cerulean" = "4DA6FF", "sepia" = "A67C52", "black" = "333333", "pyrite" = "E6C200", "rainbow" = "FF7FFF")
	slimeperson.dna.features["mcolor"] = slime_hex[colour] || "7FFF7F"
	slimeperson.update_body()
	slimeperson.update_hair()
	if(ghost) // duch z ankiety ma pierwszeństwo przed pozostawionym, nieaktywnym umysłem
		slimeperson.key = ghost.key
	else if(mind)
		mind.transfer_to(slimeperson)
	else if(key)
		slimeperson.key = key
	visible_message(span_warning("[src] wydłuża się, wypuszcza kończyny i przybiera kształt człekokształtnej istoty!"))
	to_chat(slimeperson, span_notice("Jesteś szlamoczłowiekiem, który wyrósł z prastarego szlama. Pamiętasz niewiele poza głodem i ciepłem pracowni ksenobiologii."))
	slimeperson.log_message("became a slimeperson from an elder slime ([colour])", LOG_GAME)
	qdel(src)
	return slimeperson

#undef SLIME_AGE_NORMAL
#undef SLIME_AGE_OLD
#undef SLIME_AGE_ELDER
#undef SLIME_AGING_CHANCE

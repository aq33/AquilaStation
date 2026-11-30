// AQUILA - zlecenie „prom z więźniami od dowództwa” (Żandarmeria cz. 2, F10). Wzór: SS220 Paradise
// (ss220club/Paradise-SS220, code/modules/addition_goals/goals/prisoners.dm, AGPL-3.0): rozkaz osadzenia z artykułami
// i czasem, ocena wyroku (100%, -50% za krótko, -10% za długo, -10% za inne zarzuty), kary za zaginięcie, śmierć
// i rany, 7500 kredytów na więźnia razy średnia ocena (decyzja planu D37).
// U nas zamiast promu kapsuła do permu (jak event transferu więźnia, który zostaje osobno, D38), więźniów grają
// najpierw chętne duchy, resztę NPC bez AI (D36). Zamiast sygnału timera celi słuchamy zmian statusu karnego:
// terminal GenPop i zegar celi ustawiają „w areszcie” (wtedy czytamy wyrok z karty albo zegara), a koniec wyroku
// „po odbyciu kary”. Bez powrotu promem: rozliczenie, gdy wszyscy odsiedzą wyrok, albo po terminie.

#define PRISONERS_CREDITS_PER_HEAD 7500
#define PRISONERS_PENALTY_MISSING 5000
#define PRISONERS_PENALTY_DEAD 2000
#define PRISONERS_PENALTY_WOUNDED 1000
/// Wyrok różny od rozkazu o mniej niż tyle (albo 10% rozkazu) liczy się jako zgodny
#define PRISONERS_SENTENCE_TOLERANCE (1 MINUTES)
/// Wyrok od tylu w górę to dożywocie (zbrodnie z kodeksu); rozkazy ich nie losują
#define PRISONERS_LIFE_SENTENCE (60 MINUTES)

/// Rozkaz osadzenia jednego więźnia i jego ocena
/datum/aq_prisoner_order
	var/name
	/// Nazwy zarzutów z config/space_law.json
	var/list/crimes
	/// Wyrok z rozkazu (decysekundy, suma jak w terminalu GenPop)
	var/sentence = 0
	var/datum/weakref/prisoner
	/// Dostał już wyrok (karta GenPop albo zegar celi)
	var/graded = FALSE
	var/percent = 0
	var/reason = "brak wyroku"
	/// Koniec wyroku (status „po odbyciu kary” albo zwolnienie warunkowe)
	var/served = FALSE

/datum/aq_prisoner_order/proc/crimes_text()
	return jointext(crimes, ", ")

/datum/aq_contract/prisoners
	name = "Prom z więźniami"
	account = ACCOUNT_SEC
	department_name = "Ochrona"
	duration = 45 MINUTES
	/// Rozkazy osadzenia (/datum/aq_prisoner_order), po jednym na więźnia
	var/list/orders = list()
	var/order_number
	/// Więźniowie już na pokładzie (ankieta duchów trwa chwilę)
	var/spawned = FALSE

/datum/aq_contract/prisoners/setup()
	amount = rand(3, 5)
	order_number = rand(100, 999)
	reward = PRISONERS_CREDITS_PER_HEAD * amount
	name = "Rozkaz osadzenia nr [order_number]"
	orders = list()
	for(var/i in 1 to amount)
		orders += roll_order()
	desc = "Dowództwo przysyła kapsułą do celi [amount] skutych więźniów z rozkazem osadzenia. Osadźcie każdego za zarzuty z rozkazu i na podany czas (terminal GenPop albo zegar celi) i dopilnujcie, żeby odsiedzieli wyrok cali i zdrowi. Nagroda zależy od zgodności wyroków z rozkazem."

/datum/aq_contract/prisoners/Destroy(force, ...)
	UnregisterSignal(SSdcs, COMSIG_GLOB_AQ_CRIMINAL_STATUS_CHANGED)
	QDEL_LIST(orders)
	return ..()

/// Losuje zarzuty jak SS220: 30% jedno przestępstwo, potem 50% występek i wykroczenie, reszta trzy wykroczenia
/datum/aq_contract/prisoners/proc/roll_order()
	var/list/light = list()
	var/list/middle = list()
	var/list/hard = list()
	for(var/list/category as anything in get_space_law_catalog())
		for(var/list/crime as anything in category["crimes"])
			var/sentence = crime["sentence"]
			if(sentence <= 0 || sentence >= PRISONERS_LIFE_SENTENCE)
				continue
			if(sentence <= 5 MINUTES)
				light += crime["name"]
			else if(sentence <= 10 MINUTES)
				middle += crime["name"]
			else
				hard += crime["name"]
	var/datum/aq_prisoner_order/order = new
	if(length(hard) && prob(30))
		order.crimes = list(pick(hard))
	else if(length(middle) && length(light) && prob(50))
		order.crimes = list(pick(middle), pick(light))
	else if(length(light) >= 3)
		order.crimes = list(pick_n_take(light), pick_n_take(light), pick_n_take(light))
	else
		order.crimes = list(pick(light + middle + hard))
	order.sentence = aq_sentence_for_crimes(order.crimes)
	return order

/datum/aq_contract/prisoners/accept_error()
	return length(aquila_prisoner_transfer_turfs()) ? null : "Okręt nie ma celi więziennej."

/datum/aq_contract/prisoners/where_to_deliver()
	return "cele więzienne (terminal GenPop albo zegar celi)"

/datum/aq_contract/prisoners/on_accept(mob/user)
	RegisterSignal(SSdcs, COMSIG_GLOB_AQ_CRIMINAL_STATUS_CHANGED, PROC_REF(on_status_changed))
	announce("Dowództwo wysyła kapsułę z więźniami. Ochrona: przygotujcie cele.")
	INVOKE_ASYNC(src, PROC_REF(launch_prisoners))

/// Ankieta duchów, potem kapsuła z więźniami do celi
/datum/aq_contract/prisoners/proc/launch_prisoners()
	var/list/candidates = pollGhostCandidates("Czy chcesz zagrać więźniem przysłanym przez Dowództwo do odbycia kary?", BAN_ROLE_ALL_GHOST, null, 20 SECONDS)
	if(!is_active())
		return
	var/list/turfs = aquila_prisoner_transfer_turfs()
	if(!length(turfs))
		fail("brak celi")
		return
	var/turf/landing = pick(turfs)
	var/obj/structure/closet/supplypod/centcompod/pod = new
	for(var/datum/aq_prisoner_order/order as anything in orders)
		var/key
		while(!key && length(candidates))
			var/mob/dead/observer/candidate = pick_n_take(candidates)
			key = candidate?.key
		var/mob/living/carbon/human/prisoner = aquila_spawn_transfer_prisoner(pod, key)
		assign_prisoner(order, prisoner)
		if(prob(90))
			var/obj/item/restraints/handcuffs/cable/zipties/cuffs = new(prisoner)
			prisoner.handcuffed = cuffs
			prisoner.update_handcuffed()
		if(prisoner.mind)
			to_chat(prisoner, "<span class='big bold'>Jesteś więźniem, którego Dowództwo przysyła na okręt do odbycia kary.</span>")
			to_chat(prisoner, "<span class='notice'>Rozkaz osadzenia: <b>[order.crimes_text()]</b>, [DisplayTimeText(order.sentence, 1)] odsiadki. Kapsuła zaraz wyląduje w celi. Nie jesteś antagonistą: możesz próbować ucieczki, ale nie zabijaj ani nie sabotuj bez powodu.</span>")
			prisoner.mind.add_memory(/datum/memory/key/permabrig_crimes, crimes = "[order.crimes_text()] ([DisplayTimeText(order.sentence, 1)] odsiadki)")
			log_game("[key_name(prisoner)] został więźniem ze zlecenia [name].")
	print_order(pod)
	spawned = TRUE
	new /obj/effect/pod_landingzone(landing, pod)
	announce("Kapsuła z [amount] więźniami ląduje w obszarze [get_area_name(landing, TRUE)]. Rozkaz osadzenia jest w kapsule.")

/// Przypisuje więźnia do rozkazu i zakłada mu rekord w kartotece (bez rekordu GenPop i zegar celi nie zmienią statusu)
/datum/aq_contract/prisoners/proc/assign_prisoner(datum/aq_prisoner_order/order, mob/living/carbon/human/prisoner)
	order.name = prisoner.real_name
	order.prisoner = WEAKREF(prisoner)
	if(GLOB.data_core && !find_record("name", prisoner.real_name, GLOB.data_core.general))
		var/id = "wiezien_[order_number]_[rand(1000, 9999)]"
		var/datum/data/record/general = new
		general.fields["id"] = id
		general.fields["name"] = prisoner.real_name
		general.fields["rank"] = "Więzień"
		general.fields["age"] = prisoner.age
		general.fields["species"] = prisoner.dna.species.name
		general.fields["fingerprint"] = rustg_hash_string(RUSTG_HASH_MD5, prisoner.dna.uni_identity)
		general.fields["p_stat"] = "Active"
		general.fields["m_stat"] = "Stable"
		general.fields["past_records"] = ""
		GLOB.data_core.general += general
		var/datum/data/record/security = new
		security.fields["id"] = id
		security.fields["name"] = prisoner.real_name
		security.fields["criminal"] = "None"
		security.fields["citation"] = list()
		security.fields["crim"] = list()
		security.fields["notes"] = "Rozkaz osadzenia nr [order_number]: [order.crimes_text()], [DisplayTimeText(order.sentence, 1)]."
		security.fields["past_records"] = ""
		GLOB.data_core.security += security

/datum/aq_contract/prisoners/proc/print_order(atom/destination)
	var/list/lines = list()
	for(var/datum/aq_prisoner_order/order as anything in orders)
		lines += "<li>[order.name]: [order.crimes_text()], [DisplayTimeText(order.sentence, 1)]</li>"
	var/obj/item/paper/paper = new(destination)
	paper.name = "rozkaz osadzenia nr [order_number]"
	paper.add_raw_text("<h1>Rozkaz osadzenia nr [order_number]</h1><hr><p>Dowództwo przekazuje na pokład więźniów do odbycia kary. Osadźcie ich zgodnie z listą:</p><ol>[jointext(lines, "")]</ol><p>Dowództwo Floty WhiteRapids</p>")
	paper.update_appearance()
	return paper

/datum/aq_contract/prisoners/proc/order_by_name(name)
	for(var/datum/aq_prisoner_order/order as anything in orders)
		if(order.name && order.name == name)
			return order
	return null

/datum/aq_contract/prisoners/proc/on_status_changed(datum/source, datum/data/record/sec_record, old_status, new_status, author, reason)
	SIGNAL_HANDLER
	var/datum/aq_prisoner_order/order = order_by_name(sec_record?.fields["name"])
	if(!order)
		return
	switch(new_status)
		if("Incarcerated")
			order.served = FALSE
			// Terminal GenPop zmienia status przed wydrukiem karty: wyrok czytamy chwilę później
			addtimer(CALLBACK(src, PROC_REF(evaluate_sentence), order.name), 1)
		if("Discharged")
			order.served = TRUE
		if("Paroled")
			order.served = TRUE
			if(order.graded)
				order.percent = max(0, order.percent - 50)
				order.reason += ", zwolnienie przed końcem wyroku"

/// Ocena wyroku osadzonego: zegar celi, który go teraz odlicza, albo najnowsza karta GenPop na jego nazwisko
/datum/aq_contract/prisoners/proc/evaluate_sentence(name)
	var/datum/aq_prisoner_order/order = order_by_name(name)
	if(!order)
		return FALSE
	for(var/obj/machinery/door_timer/timer in GLOB.machines)
		if(timer.timing && timer.prisoner_name == name)
			grade(order, parse_genpop_crimes(timer.prisoner_crimes), timer.timer_duration)
			return TRUE
	var/obj/item/card/id/prisoner/newest
	for(var/obj/item/card/id/prisoner/card as anything in GLOB.prisoner_ids)
		if(card.registered_name == name)
			newest = card
	if(!newest)
		return FALSE
	grade(order, parse_genpop_crimes(newest.crime), newest.sentence * 10)
	return TRUE

/// Nazwy zarzutów z tekstu karty GenPop („Usiłowanie: A, B (recydywa) (opór przy zatrzymaniu)”)
/datum/aq_contract/prisoners/proc/parse_genpop_crimes(text)
	if(!text)
		return list()
	if(findtext(text, "Usiłowanie: ") == 1)
		text = copytext(text, length("Usiłowanie: ") + 1)
	text = replacetext(text, " (recydywa)", "")
	text = replacetext(text, " (opór przy zatrzymaniu)", "")
	. = list()
	for(var/crime in splittext(text, ", "))
		crime = trim(crime)
		if(crime)
			. += crime

/datum/aq_contract/prisoners/proc/grade(datum/aq_prisoner_order/order, list/crimes, duration)
	order.graded = TRUE
	order.percent = 100
	var/list/reasons = list()
	var/tolerance = max(PRISONERS_SENTENCE_TOLERANCE, order.sentence * 0.1)
	if(duration < order.sentence - tolerance)
		order.percent -= 50
		reasons += "za krótki wyrok"
	else if(duration > order.sentence + tolerance)
		order.percent -= 10
		reasons += "za długi wyrok"
	var/list/given = uniqueList(crimes)
	var/list/expected = uniqueList(order.crimes)
	if(length(given - expected) || length(expected - given))
		order.percent -= 10
		reasons += "inne zarzuty niż w rozkazie"
	order.reason = length(reasons) ? jointext(reasons, ", ") : "wyrok zgodny z rozkazem"
	return order.percent

/datum/aq_contract/prisoners/progress_text()
	if(!spawned)
		return "kapsuła w drodze"
	var/sentenced = 0
	var/served = 0
	for(var/datum/aq_prisoner_order/order as anything in orders)
		if(order.graded)
			sentenced++
		if(order.served)
			served++
	return "osadzeni: [sentenced]/[amount], po odbyciu kary: [served]/[amount]"

/datum/aq_contract/prisoners/process(delta_time)
	if(spawned && is_active() && world.time > deadline)
		settle()
		return PROCESS_KILL
	return ..()

/// Rozliczenie, gdy każdy żywy więzień odsiedział wyrok
/datum/aq_contract/prisoners/check_progress()
	if(!spawned)
		return
	for(var/datum/aq_prisoner_order/order as anything in orders)
		var/mob/living/carbon/human/prisoner = order.prisoner?.resolve()
		if(prisoner && prisoner.stat != DEAD && !order.served)
			return
	settle()

/// Nagroda i raport: list("reward" = kredyty po karach, "report" = wiersze o każdym więźniu)
/datum/aq_contract/prisoners/proc/calculate_reward()
	var/total_percent = 0
	var/penalty = 0
	var/list/report = list()
	for(var/datum/aq_prisoner_order/order as anything in orders)
		var/mob/living/carbon/human/prisoner = order.prisoner?.resolve()
		if(!prisoner || QDELETED(prisoner))
			penalty += PRISONERS_PENALTY_MISSING
			report += "[order.name || "więzień"]: zaginął (kara [PRISONERS_PENALTY_MISSING] kr)"
			continue
		var/percent = order.graded ? order.percent : 0
		var/list/notes = list(order.reason)
		if(prisoner.stat == DEAD)
			percent = max(0, percent - 25)
			penalty += PRISONERS_PENALTY_DEAD
			notes += "nie żyje (kara [PRISONERS_PENALTY_DEAD] kr)"
		else if(prisoner.health < prisoner.maxHealth * 0.95)
			percent = max(0, percent - 25)
			penalty += PRISONERS_PENALTY_WOUNDED
			notes += "ranny (kara [PRISONERS_PENALTY_WOUNDED] kr)"
		total_percent += percent
		report += "[order.name]: [percent]% ([jointext(notes, ", ")])"
	var/average = length(orders) ? total_percent / length(orders) : 0
	return list(
		"reward" = round(PRISONERS_CREDITS_PER_HEAD * length(orders) * average / 100 - penalty),
		"report" = report,
	)

/datum/aq_contract/prisoners/proc/settle()
	if(!is_active())
		return
	var/list/result = calculate_reward()
	announce("Rozliczenie rozkazu osadzenia nr [order_number]:<br>[jointext(result["report"], "<br>")]")
	if(result["reward"] <= 0)
		fail("wyroki niezgodne z rozkazem albo więźniowie nie przeżyli")
		return
	reward = result["reward"]
	complete()

/datum/aq_contract/prisoners/on_end()
	UnregisterSignal(SSdcs, COMSIG_GLOB_AQ_CRIMINAL_STATUS_CHANGED)

#undef PRISONERS_CREDITS_PER_HEAD
#undef PRISONERS_PENALTY_MISSING
#undef PRISONERS_PENALTY_DEAD
#undef PRISONERS_PENALTY_WOUNDED
#undef PRISONERS_SENTENCE_TOLERANCE
#undef PRISONERS_LIFE_SENTENCE

// AQUILA - modyfikatory wypłat: ewidencja zgonów, więźniowie w brygu, Związek Zawodowy (+20%) oraz opcjonalny mnożnik gatunkowy

#define AQUILA_UNION_JOIN_COST 50
#define AQUILA_MAX_BRIG_PRISONERS 5

/// Czy właściciel konta nie żyje. Żywe ciało właściciela wygrywa z aktami (klon albo ożywiony bez poprawionych akt
/// dostaje pensję); akta decydują tylko wtedy, gdy żywego ciała nie ma.
/proc/aquila_is_dead_in_medical_records(datum/bank_account/account)
	if(!istype(account) || !GLOB.data_core)
		return FALSE
	if(aquila_find_mob_for_account(account))
		return FALSE
	for(var/datum/data/record/R as anything in GLOB.data_core.general)
		if(R.fields["name"] != account.account_holder)
			continue
		var/p_stat = R.fields["p_stat"]
		if(p_stat == "*Deceased*" || p_stat == "*Zmarły*")
			return TRUE
	return FALSE

GLOBAL_VAR_INIT(aquila_brig_prisoners_cache, 0)
GLOBAL_VAR_INIT(aquila_brig_prisoners_cache_time, -1)

/// Czy w celi tego timera siedzi ktoś spoza ochrony: żywy człowiek do 3 kratek od drzwi celi
/proc/aquila_brig_timer_occupied(obj/machinery/door_timer/timer)
	for(var/datum/weakref/door_ref as anything in timer.doors)
		var/obj/machinery/door/window/brigdoor/door = door_ref.resolve()
		if(!door)
			continue
		for(var/mob/living/carbon/human/prisoner in range(3, door))
			if(prisoner.stat == DEAD)
				continue
			var/datum/job/prisoner_job = prisoner.mind?.assigned_role ? SSjob.GetJob(prisoner.mind.assigned_role) : null
			if(prisoner_job?.paycheck_department == ACCOUNT_SEC)
				continue
			return TRUE
	return FALSE

/// Liczy cele z więźniem na działających timerach brygu (ochrona dostaje dodatek za pilnowanie więźniów).
/// Pusty timer się nie liczy. Wynik trzymany kilka sekund, bo wypłata pyta o niego dla każdego konta ochrony.
/proc/aquila_count_active_brig_prisoners(force = FALSE)
	if(!force && GLOB.aquila_brig_prisoners_cache_time >= 0 && world.time < GLOB.aquila_brig_prisoners_cache_time + 5 SECONDS)
		return GLOB.aquila_brig_prisoners_cache
	var/count = 0
	for(var/obj/machinery/door_timer/timer in GLOB.machines)
		if(!timer.timing || !aquila_brig_timer_occupied(timer))
			continue
		count++
		if(count >= AQUILA_MAX_BRIG_PRISONERS)
			break
	GLOB.aquila_brig_prisoners_cache = count
	GLOB.aquila_brig_prisoners_cache_time = world.time
	return count

/// Zapisuje konto do Związku Zawodowego NT za jednorazową opłatą (+20% do kolejnych wypłat)
/proc/aquila_join_union(datum/bank_account/account)
	if(!istype(account))
		return list("ok" = FALSE, "error" = "Nieprawidłowe konto.")
	if(account.union_member)
		return list("ok" = FALSE, "error" = "To konto należy już do Związku Zawodowego NT.")
	if(!account.adjust_money(-AQUILA_UNION_JOIN_COST))
		return list("ok" = FALSE, "error" = "Brak środków na wpisowe ([AQUILA_UNION_JOIN_COST] kr.).")
	account.union_member = TRUE
	return list("ok" = TRUE, "msg" = "Zapisano do Związku Zawodowego NT (+[round(UNION_PAYDAY_BONUS_RATE * 100)]% premii przy wypłacie).")

/// Znajduje żywego właściciela konta (dla modyfikatora gatunkowego i alertów)
/proc/aquila_find_mob_for_account(datum/bank_account/account)
	if(!istype(account))
		return null
	for(var/mob/living/carbon/human/H in GLOB.alive_mob_list)
		if(H.account_id == account.account_id)
			return H
	return null

/// Zwraca opcjonalny mnożnik gatunkowy wypłaty (domyślnie wyłączony flagą species_payday_modifiers)
/proc/aquila_species_payday_modifier(datum/bank_account/account)
	if(!CONFIG_GET(flag/species_payday_modifiers))
		return 1.0
	var/mob/living/carbon/human/H = aquila_find_mob_for_account(account)
	var/species_id = H?.dna?.species?.id
	if(!species_id)
		return 1.0
	var/static/list/modifiers = list(
		SPECIES_IPC = 0.85,
		SPECIES_PLASMAMAN = 1.05,
		SPECIES_LIZARD = 1.0,
		SPECIES_MOTH = 1.0,
		SPECIES_HUMAN = 1.0,
	)
	return modifiers[species_id] || 1.0

/// Pensja podstawowa po mnożniku gatunku (zgon sprawdza aquila_is_dead_in_medical_records przed wypłatą)
/datum/bank_account/proc/aquila_compute_payday(base_amount)
	var/species_mult = aquila_species_payday_modifier(src)
	if(species_mult != 1.0)
		return max(0, round(base_amount * species_mult))
	return max(0, round(base_amount))

/// Dodatki do pensji (Związek, bryg) płacone osobnym przelewem, żeby ich brak w budżecie nie blokował pensji
/datum/bank_account/proc/aquila_compute_payday_extras(base_amount, amt_of_paychecks = 1)
	var/result = 0
	if(union_member)
		result += round(base_amount * UNION_PAYDAY_BONUS_RATE)

	if(account_department == ACCOUNT_SEC)
		var/prisoners = aquila_count_active_brig_prisoners()
		if(prisoners > 0)
			result += prisoners * BRIG_PRISONER_SECURITY_BONUS * max(1, amt_of_paychecks)

	var/species_mult = aquila_species_payday_modifier(src)
	if(species_mult != 1.0)
		result = round(result * species_mult)
	return max(0, round(result))

/// Wypłaca dodatki z budżetu działu po udanej pensji; przy braku środków pensja zostaje, dodatki przepadają
/datum/bank_account/proc/aquila_pay_payday_extras(datum/bank_account/department, extras)
	if(extras <= 0 || !department)
		return FALSE
	if(transfer_money(department, extras))
		bank_card_talk("Dodatki do wypłaty (Związek, bryg): +[extras] kr.")
		return TRUE
	bank_card_talk("Budżet działu nie pokrył dodatków do wypłaty ([extras] kr.).")
	return FALSE

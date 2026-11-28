// AQUILA - modyfikatory wypłat: ewidencja zgonów, więźniowie w brygu, Związek Zawodowy (+20%) oraz opcjonalny mnożnik gatunkowy

#define AQUILA_UNION_JOIN_COST 50
#define AQUILA_MAX_BRIG_PRISONERS 5

/// Sprawdza, czy właściciel konta widnieje w aktach medycznych jako zmarły
/proc/aquila_is_dead_in_medical_records(datum/bank_account/account)
	if(!istype(account) || !GLOB.data_core)
		return FALSE
	for(var/datum/data/record/R as anything in GLOB.data_core.general)
		if(R.fields["name"] != account.account_holder)
			continue
		var/p_stat = R.fields["p_stat"]
		if(p_stat == "*Deceased*" || p_stat == "*Zmarły*")
			return TRUE
	return FALSE

/// Liczy aktywnie odsiadywane wyroki na timerach brygu (ochrona dostaje dodatek za pilnowanie więźniów)
/proc/aquila_count_active_brig_prisoners()
	var/count = 0
	for(var/obj/machinery/door_timer/timer in GLOB.machines)
		if(timer.timing)
			count++
			if(count >= AQUILA_MAX_BRIG_PRISONERS)
				break
	return count

/// Zapisuje konto do Związku Zawodowego NT za jednorazową opłatą na rzecz CentCom (+20% do kolejnych wypłat)
/proc/aquila_join_union(datum/bank_account/account)
	if(!istype(account))
		return list("ok" = FALSE, "error" = "Nieprawidłowe konto.")
	if(account.union_member)
		return list("ok" = FALSE, "error" = "To konto należy już do Związku Zawodowego NT.")
	if(!aquila_centcom_collect(account, AQUILA_UNION_JOIN_COST, "Składka wpisowa do Związku Zawodowego NT"))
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

/// Wylicza końcową kwotę wypłaty uwzględniającą zgon, bryg, Związek oraz gatunek
/datum/bank_account/proc/aquila_compute_payday(base_amount, amt_of_paychecks = 1)
	if(aquila_is_dead_in_medical_records(src))
		return PAYDAY_DEAD_SKIP

	var/result = base_amount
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

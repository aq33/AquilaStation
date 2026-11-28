// Cele Tajemniczych Pozaziemskich. Wspólne dla całej grupy (objective.team), dwa z puli roli grupy.
// Wroga: sabotaż, porwanie, kradzież technologii. Pokojowa: wymiana kulturowa, dobrowolne próbki, dar dla dowództwa.

/datum/objective/aq_enigmatic
	name = "cel pozaziemskich"

/// Drużyna kosmitów tego celu
/datum/objective/aq_enigmatic/proc/get_alien_team()
	return istype(team, /datum/team/aq_enigmatic) ? team : null

// --- Wroga ---

/// Sabotaż: jak cel zdrajcy „zniszcz maszyny”, ale w mniejszej liczbie miejsc
/datum/objective/break_machinery/aq_enigmatic
	max_target_areas = 2

/// Kradzież technologii: tylko przedmioty, które da się nazwać technologią statku
/datum/objective/steal/aq_enigmatic
	name = "kradzież technologii"

/datum/objective/steal/aq_enigmatic/find_target(list/dupe_search_range, list/blacklist)
	var/static/list/tech_items = typecacheof(list(
		/datum/objective_item/steal/handtele,
		/datum/objective_item/steal/reactive,
		/datum/objective_item/steal/blueprints,
		/datum/objective_item/steal/hypo,
		/datum/objective_item/steal/blackbox,
		/datum/objective_item/steal/functionalai,
	))
	var/list/approved = list()
	for(var/datum/objective_item/possible_item as anything in GLOB.possible_items)
		if(!is_type_in_typecache(possible_item, tech_items))
			continue
		if(!possible_item.owner_present())
			continue
		approved += possible_item
	var/datum/objective_item/item = safepick(approved)
	if(!item)
		return null
	// Jak set_steal_target(), ale sprzęt specjalny tylko wtedy, gdy jest komu go dać (drużyna może być jeszcze pusta)
	targetinfo = item
	steal_target = item.targetitem
	if(length(get_owners()))
		give_special_equipment(item.special_equipment)
	explanation_text = "Zdobądźcie technologię statku: [item.name]. Wystarczy, że ma ją przy sobie jeden z was."
	return steal_target

/// Porwanie: cel z załogi ma na koniec rundy żyć i być w waszej kapsule
/datum/objective/aq_enigmatic/abduct
	name = "porwanie"

/datum/objective/aq_enigmatic/abduct/update_explanation_text()
	if(target?.current)
		explanation_text = "Porwijcie [target.name] ([target.assigned_role]): na koniec rundy ta osoba ma żyć i być w waszej kapsule."
	else
		explanation_text = "Cel dowolny"

/datum/objective/aq_enigmatic/abduct/check_completion()
	var/datum/team/aq_enigmatic/aliens = get_alien_team()
	if(!aliens || !target)
		return TRUE
	var/mob/living/victim = target.current
	if(!istype(victim) || victim.stat == DEAD)
		return FALSE
	return aliens.is_at_home(victim)

/// Ostatnia deska: wroga grupa bez innych celów na statku
/datum/objective/aq_enigmatic/survive
	name = "przetrwanie"

/datum/objective/aq_enigmatic/survive/update_explanation_text()
	explanation_text = "Przetrwajcie: na koniec rundy przynajmniej jeden z was ma żyć."

/datum/objective/aq_enigmatic/survive/check_completion()
	for(var/datum/mind/M as anything in get_owners())
		if(considered_alive(M))
			return TRUE
	return FALSE

// --- Pokojowa ---

/// Wymiana kulturowa: tylu członków załogi ma nauczyć się rozumieć Enigmatyczny
/datum/objective/aq_enigmatic/culture
	name = "wymiana kulturowa"
	target_amount = 3

/datum/objective/aq_enigmatic/culture/update_explanation_text()
	explanation_text = "Wymiana kulturowa: rozmawiajcie z załogą tak długo, aż przynajmniej [target_amount] jej członków nauczy się rozumieć waszą mowę."

/datum/objective/aq_enigmatic/culture/check_completion()
	var/datum/team/aq_enigmatic/aliens = get_alien_team()
	return aliens && length(aliens.learned_minds) >= target_amount

/// Dobrowolne próbki: krew od tylu różnych osób, każda za zgodą (obcy próbnik)
/datum/objective/aq_enigmatic/samples
	name = "dobrowolne próbki"
	target_amount = 4

/datum/objective/aq_enigmatic/samples/update_explanation_text()
	explanation_text = "Zbierzcie obcym próbnikiem próbki krwi od [target_amount] różnych członków załogi. Próbnik działa tylko za zgodą dawcy."

/datum/objective/aq_enigmatic/samples/check_completion()
	var/datum/team/aq_enigmatic/aliens = get_alien_team()
	return aliens && length(aliens.sample_donors) >= target_amount

/// Kontakt z dowództwem: na koniec rundy obcy dar ma być u żywego członka dowództwa
/datum/objective/aq_enigmatic/gift
	name = "kontakt z dowództwem"

/datum/objective/aq_enigmatic/gift/update_explanation_text()
	explanation_text = "Nawiążcie kontakt z przywódcami statku: na koniec rundy obcy dar ma mieć przy sobie żywy kapitan albo inny członek dowództwa."

/datum/objective/aq_enigmatic/gift/check_completion()
	for(var/obj/item/aq_enigmatic_gift/gift as anything in GLOB.aq_enigmatic_gifts)
		var/mob/living/holder = gift.get_holder()
		if(!istype(holder) || holder.stat == DEAD || !holder.mind)
			continue
		if(holder.mind.assigned_role in GLOB.command_positions)
			return TRUE
	return FALSE

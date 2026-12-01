/datum/symptom/alcohol
	name = "Zespół autobrowaru"
	desc = "Wirus wywołuje fermentację w żołądku, prowadząc do chronicznego upojenia."
	stealth = -1
	resistance = -2
	stage_speed = 3
	transmission = -1
	level = 6
	severity = 1
	symptom_delay_min = 5
	symptom_delay_max = 10
	prefixes = list("Drunken ", "Alcoholic ")
	var/target = 30 //how drunk should the target get? by default, its *just* below enough to cause vomiting
	var/drunk_heal = FALSE // AQ EDIT - TRAIT_DRUNK_HEALING przy Resistance >= 8
	threshold_desc = "<b>Ukrycie 3:</b> nosiciel osiąga tylko lekki szum w głowie.<br><b>Szybkość stadiów 6:</b> wytwarzany poziom alkoholu może być śmiertelny. Nadpisywane przez próg ukrycia.<br><b>Odporność 8:</b> fermentuje zwykłe substancje w organizmie w etanol i leczy przy upojeniu (TRAIT_DRUNK_HEALING)."

/datum/symptom/alcohol/severityset(datum/disease/advance/A)
	. = ..()
	if(A.stealth >= 3)
		severity -= 1
	else if(A.stage_rate >= 6)
		severity += 3

/datum/symptom/alcohol/Start(datum/disease/advance/A)
	if(!..())
		return
	if(A.stealth >= 3)
		target = 13.35 //this is the ballmer point and has no real downsides- perfect if you want this to act as a minor beneficial symptom for a mood boost
	else if(A.stage_rate >= 6)
		target = 80//lethal, but only barely (for alcohol - 1 tox/tick is quite lethal). this nets decent healing if you have drunken resilience- provided you can deal with the toxins
	// AQ EDIT START - cecha leczenia upojeniem przy Resistance >= 8
	if(A.resistance >= 8 && A.affected_mob)
		drunk_heal = TRUE
		ADD_TRAIT(A.affected_mob, TRAIT_DRUNK_HEALING, REF(src)) // źródło osobne dla każdego szczepu
	// AQ EDIT END

/datum/symptom/alcohol/End(datum/disease/advance/A)
	if(drunk_heal && A.affected_mob)
		REMOVE_TRAIT(A.affected_mob, TRAIT_DRUNK_HEALING, REF(src))
	return ..()

/datum/symptom/alcohol/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	// AQ EDIT START - endogenna fermentacja zwykłych odczynników w etanol (tylko z progiem Odporność 8)
	if(drunk_heal && A.stage >= 3 && M.reagents?.total_volume)
		var/fermented = 0
		for(var/datum/reagent/R as anything in M.reagents.reagent_list.Copy())
			if(fermented >= 2)
				break
			if(istype(R, /datum/reagent/consumable/ethanol) || (R.type in A.cures))
				continue
			if(istype(R, /datum/reagent/consumable) || R.type == /datum/reagent/water)
				var/take = min(R.volume, 2 - fermented)
				if(take > 0)
					M.reagents.remove_reagent(R.type, take)
					M.reagents.add_reagent(/datum/reagent/consumable/ethanol, take)
					fermented += take
	// AQ EDIT END
	var/list/warningstrings = list()
	switch(A.stage + severity)
		if(4 to 5)
			warningstrings = list("Masz lekki szum w głowie", "Jesteś trochę wstawiony")
		if(6 to 7)
			warningstrings = list("Jesteś pijany", "Kręci ci się trochę w głowie")
		if(8 to INFINITY)
			warningstrings = list("ahyguabngaghabyugbauwf", "Czujesz się chory", "Masz wrażenie, że wypiłeś za dużo", "Masz ochotę zrobić coś nierozsądnego")
	M.drunkenness = CLAMP(M.drunkenness + target * ((A.stage - 1) * 0.1), M.drunkenness, target)
	if(length(warningstrings) && prob(5 * A.stage)) //NSV13 - stop runtiming from empty warnings
		to_chat(M, "<span class='warning'>[pick(warningstrings)]</span>")

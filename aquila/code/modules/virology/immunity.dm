// AQUILA - uproszczony system odporności organizmu na choroby oraz awaryjne przeładowanie (gorączka / rad).
// Przeładowanie wypala tylko słabe choroby (niska odporność wirusa albo choroba niegroźna), kosztuje dużo zdrowia
// i ma długie odnowienie: leczenia właściwym lekiem nie zastępuje.

#define AQUILA_IMMUNE_OVERLOAD_COOLDOWN (3 MINUTES)
/// Najwyższa odporność wirusa zaawansowanego, którą przeładowanie jeszcze wypala
#define AQUILA_OVERLOAD_MAX_RESISTANCE 3
#define AQUILA_FEVER_OVERLOAD_TEMP (BODYTEMP_NORMAL + 35)

/mob/living/carbon
	/// Czas kolejnego możliwego awaryjnego przeładowania układu odpornościowego (Overload)
	var/aquila_next_overload_time = 0

/// Zwraca mnożnik szybkości postępu chorób (< 1.0 = wysoka odporność chroni i przyspiesza leczenie; > 1.0 = osłabienie)
/mob/living/proc/aquila_disease_immunity_multiplier()
	return 1.0

/mob/living/carbon/aquila_disease_immunity_multiplier()
	var/mult = 1.0

	// Czynniki ochronne (spowalniają chorobę i przyspieszają działanie leków)
	if(istype(buckled, /obj/structure/bed) || istype(loc, /obj/machinery/sleeper))
		mult -= 0.18
	if(stat == UNCONSCIOUS)
		mult -= 0.15
	if(nutrition >= NUTRITION_LEVEL_WELL_FED)
		mult -= 0.12
	if((bodytemperature >= BODYTEMP_NORMAL - 1 && bodytemperature <= BODYTEMP_NORMAL + 4) || istype(wear_neck, /obj/item/bedsheet))
		mult -= 0.08
	if(istype(loc, /obj/machinery/atmospherics/components/unary/cryo_cell))
		mult -= 0.30
	if(reagents)
		if(reagents.has_reagent(/datum/reagent/medicine/spaceacillin))
			mult -= 0.25
		for(var/datum/reagent/R as anything in reagents.reagent_list)
			if(istype(R, /datum/reagent/consumable/nutriment/soup) || istype(R, /datum/reagent/consumable/beefbroth))
				mult -= 0.20
				break

	// Czynniki osłabiające (przyspieszają chorobę i spowalniają leczenie)
	if(nutrition < NUTRITION_LEVEL_STARVING)
		mult += 0.25
	else if(nutrition < NUTRITION_LEVEL_HUNGRY)
		mult += 0.12

	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		var/hypo = H.aq_hypothermia_stage()
		if(hypo > 0)
			mult += hypo * 0.15

	var/worst_germs = 0
	for(var/obj/item/bodypart/limb as anything in bodyparts)
		if(limb.aq_germs > worst_germs)
			worst_germs = limb.aq_germs
	if(worst_germs >= 90)
		mult += 0.35
	else if(worst_germs >= 30)
		mult += 0.15

	var/turf/T = get_turf(src)
	if(T && (locate(/obj/effect/decal/cleanable) in T))
		mult += 0.12

	return clamp(mult, 0.35, 2.2)

/// Czy przeładowanie odporności działa na tę chorobę: tylko uleczalne i słabe, pożytecznych nie rusza
/proc/aquila_overload_can_burn(datum/disease/D)
	if(!(D.disease_flags & CURABLE))
		return FALSE
	if(istype(D, /datum/disease/advance))
		var/datum/disease/advance/adv = D
		return !adv.dormant && adv.severity >= 0 && adv.resistance <= AQUILA_OVERLOAD_MAX_RESISTANCE
	return D.danger == DISEASE_NONTHREAT || D.danger == DISEASE_MINOR

/// Awaryjne przeładowanie odporności (podanie radu lub bardzo wysoka gorączka): wypala słabe choroby kosztem obrażeń
/mob/living/carbon/proc/aquila_immune_overload(trigger_source = "fever", force_now = FALSE)
	if(QDELETED(src) || stat == DEAD)
		return 0
	if(!force_now && world.time < aquila_next_overload_time)
		return 0
	var/list/burnable = list()
	for(var/datum/disease/D as anything in diseases)
		if(aquila_overload_can_burn(D))
			burnable += D
	if(!length(burnable))
		return 0
	aquila_next_overload_time = world.time + AQUILA_IMMUNE_OVERLOAD_COOLDOWN

	var/burned = 0
	to_chat(src, "<span class='danger'>[trigger_source == "radium" ? "Promieniowanie radu wywołuje gwałtowny wstrząs odpornościowy!" : "Ekstremalna gorączka przeładowuje twój układ odpornościowy!"]</span>")
	adjustFireLoss(15)
	adjustToxLoss(10)

	for(var/datum/disease/D as anything in burnable)
		var/res = 0
		if(istype(D, /datum/disease/advance))
			var/datum/disease/advance/adv = D
			res = adv.resistance
		var/burn_chance = clamp(60 - res * 10, 30, 85)
		if(prob(burn_chance))
			burned++
			if(D.stage > 1)
				D.update_stage(D.stage - 1)
			else
				D.cure(TRUE)
	return burned

/mob/living/carbon/human/Life()
	. = ..()
	if(QDELETED(src) || stat == DEAD || IsInStasis())
		return
	if(bodytemperature >= AQUILA_FEVER_OVERLOAD_TEMP && length(diseases))
		aquila_immune_overload("fever")

/datum/reagent/uranium/radium/on_mob_life(mob/living/carbon/M)
	. = ..()
	if(iscarbon(M) && length(M.diseases))
		M.aquila_immune_overload("radium")

/// Zwraca czytelny opis aktualnej kondycji odporności dla skanera medycznego
/proc/aquila_immunity_status_text(mob/living/M)
	if(!istype(M))
		return "Norma (100%)"
	var/mult = M.aquila_disease_immunity_multiplier()
	var/strength_pct = round(100 / mult)
	var/state_label = "Zrównoważona"
	if(strength_pct >= 135)
		state_label = "Silna (wspomagana)"
	else if(strength_pct <= 75)
		state_label = "Osłabiona"
	return "[state_label] ([strength_pct]%)"

#undef AQUILA_IMMUNE_OVERLOAD_COOLDOWN
#undef AQUILA_OVERLOAD_MAX_RESISTANCE
#undef AQUILA_FEVER_OVERLOAD_TEMP

// NAUKA C (PSI5, PSI7): quirki psioniczne (Bubberstation), toksyna łamiąca umysł odbiera moce (Delta-V)
// i olej lotofagów (Delta-V, D40: receptura chemiczna) do ponownego losowania mocy.

//-- Quirki (PSI7) --//

/// Telepata (Bubberstation): mutacja telepatii od początku, bez genu potencjału
/datum/quirk/psionic_telepath
	name = "Telepata"
	desc = "Od dziecka umiesz przesłać komuś myśl. Masz telepatię, choć nie jesteś psionikiem."
	icon = "brain"
	value = 1
	gain_text = "<span class='notice'>Słyszysz cichy szum cudzych myśli.</span>"
	lose_text = "<span class='warning'>Szum cudzych myśli cichnie.</span>"
	medical_record_text = "Pacjent zgłasza zdolność przesyłania myśli. Badanie genetyczne potwierdza aktywną telepatię."
	/// Quirk sam nadał telepatię (przy usunięciu nie zabiera telepatii z genetyki ani neuromodu)
	var/telepathy_granted = FALSE

/datum/quirk/psionic_telepath/add()
	var/mob/living/carbon/holder = quirk_holder
	if(istype(holder) && holder.has_dna() && !holder.dna.check_mutation(/datum/mutation/telepathy))
		holder.dna.add_mutation(/datum/mutation/telepathy, MUT_OTHER)
		telepathy_granted = !!holder.dna.check_mutation(/datum/mutation/telepathy)

/datum/quirk/psionic_telepath/remove()
	var/mob/living/carbon/holder = quirk_holder
	if(telepathy_granted && istype(holder) && holder.has_dna())
		holder.dna.remove_mutation(/datum/mutation/telepathy)
	telepathy_granted = FALSE

/// Tłumik psioniczny (Bubberstation): odporność na moce, ale bez szansy na własne
/datum/quirk/psionic_dampener
	name = "Tłumik psioniczny"
	desc = "Twój umysł jest głuchy na noosferę. Moce psioniczne cię nie dosięgną, ale sam nigdy żadnej nie dostaniesz."
	icon = "volume-mute"
	value = 1
	mob_trait = TRAIT_PSY_RESIST
	gain_text = "<span class='notice'>W twojej głowie panuje głęboka cisza.</span>"
	lose_text = "<span class='warning'>Cisza w twojej głowie pęka.</span>"
	medical_record_text = "Umysł pacjenta nie reaguje na bodźce psioniczne."

/// Quirki są nadawane po losowaniu genu przy wejściu do gry, więc tłumik sam zabiera wylosowany gen razem z mocami
/datum/quirk/psionic_dampener/add()
	var/mob/living/carbon/holder = quirk_holder
	if(istype(holder) && holder.has_psionic_potential())
		holder.remove_psionic_potential()

/datum/controller/subsystem/processing/quirks/Initialize(timeofday)
	. = ..()
	quirk_blacklist += list(list("Telepata", "Tłumik psioniczny"))

//-- Toksyna łamiąca umysł --//

/// Delta-V: 5 j. toksyny łamiącej umysł odbiera psionikowi moce (gen zostaje) i uwalnia sługę psionika
/datum/reagent/toxin/mindbreaker/on_mob_life(mob/living/carbon/M)
	if(volume >= 5 && istype(M))
		if(M.psi_rank >= 2 || length(M.psi_powers))
			var/removed = M.remove_psionic_powers()
			M.psi_rank = 0
			M.psi_domain = null
			SSpsionics.adjust_glimmer(-rand(5, 10), "toksyna łamiąca umysł")
			to_chat(M, span_userdanger("Noosfera gaśnie w twojej głowie. Twoje moce znikają[removed ? "" : ", choć i tak było ich niewiele"]."))
			log_game("[key_name(M)] lost their psionic powers to mindbreaker toxin")
		if(M.mind?.has_antag_datum(/datum/antagonist/psionic_thrall))
			M.mind.remove_antag_datum(/datum/antagonist/psionic_thrall)
	return ..()

//-- Olej lotofagów (PSI5) --//

/datum/reagent/lotophagoi_oil
	name = "Olej lotofagów"
	description = "Gęsty, słodki olej, który otwiera umysł na noosferę. U psionika losuje moce od nowa, uśpiony potencjał budzi, a czasem zasiewa go u zwykłych ludzi."
	color = "#9b6fd6"
	taste_description = "słodkiego zapomnienia"
	metabolization_rate = 0.5 * REAGENTS_METABOLISM
	chem_flags = CHEMICAL_NOT_SYNTH
	overdose_threshold = 30
	/// Komu olej już zadziałał w tej dawce
	var/list/affected

/datum/reagent/lotophagoi_oil/on_mob_life(mob/living/carbon/M)
	M.drowsyness = max(M.drowsyness, 3)
	if(volume >= 5 && !(REF(M) in affected))
		LAZYADD(affected, REF(M))
		lotophagoi_effect(M)
	return ..()

/datum/reagent/lotophagoi_oil/overdose_process(mob/living/M)
	M.adjust_hallucinations(10 SECONDS)
	M.adjustOrganLoss(ORGAN_SLOT_BRAIN, 1)
	return ..()

/// Losuje moce od nowa (tyle samo), budzi uśpiony gen albo (20%) zasiewa gen u osoby bez niego
/proc/lotophagoi_effect(mob/living/carbon/target)
	if(!istype(target) || target.psionic_shielded())
		return FALSE
	if(!target.has_psionic_potential())
		if(prob(20) && target.give_psionic_potential())
			to_chat(target, span_notice("Coś głęboko w twoim umyśle przewraca się przez sen."))
			return TRUE
		return FALSE
	if(target.psi_rank < 2)
		return target.psionic_awaken("olej lotofagów")
	var/count = max(length(target.psi_powers), 1)
	target.remove_psionic_powers()
	target.psi_domain = null
	for(var/attempt in 1 to count * 3)
		if(length(target.psi_powers) >= count)
			break
		target.add_psionic_power(target.pick_psionic_power())
	SSpsionics.adjust_glimmer(rand(10, 20), "olej lotofagów")
	to_chat(target, span_boldnotice("Twój umysł rozpływa się i składa na nowo. Twoje moce są inne niż przedtem."))
	log_game("[key_name(target)] rerolled their psionic powers with lotophagoi oil")
	return TRUE

/datum/chemical_reaction/lotophagoi_oil
	name = "Olej lotofagów"
	id = /datum/reagent/lotophagoi_oil
	results = list(/datum/reagent/lotophagoi_oil = 3)
	required_reagents = list(/datum/reagent/toxin/mindbreaker = 1, /datum/reagent/drug/space_drugs = 1, /datum/reagent/consumable/nutriment/fat/oil = 1, /datum/reagent/bluespace = 1)
	required_temp = 400

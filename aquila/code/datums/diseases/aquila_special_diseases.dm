#define AQUILA_LYCANCOUGHY_MAX_CORGIS 4
/// Tiki w łóżku na cofnięcie COVID-19 o jedno stadium (ok. minuty)
#define AQUILA_COVID_BED_TICKS 30
/// Szansa (%), że ugryzienie nietoperza-nosiciela zarazi
#define AQUILA_COVID_BAT_BITE_CHANCE 35

// AQUILA - specjalne choroby z przeglądu kodów SS13: Black Goo, Vastantes Carnes, Lycancoughy, Crab Cancer, Floor Diseases i COVID-19

// ---------------------------------------------------------------------------
// 1. Black Goo (ukryta przed MedHUD, 7x szybsza na zwłokach)
// ---------------------------------------------------------------------------

/datum/disease/black_goo
	name = "Czarna maź"
	agent = "ksenomorficzny mutagen A0-3959X.91-15"
	desc = "Mroczny patogen niewidoczny dla standardowych skanerów MedHUD. Na zwłokach rozwija się 7 razy szybciej i emituje zakaźne aerozole."
	form = "Mutagen"
	max_stages = 5
	stage_prob = 2
	cure_chance = 10
	visibility_flags = HIDDEN_SCANNER
	spread_flags = DISEASE_SPREAD_BLOOD | DISEASE_SPREAD_CONTACT_FLUIDS | DISEASE_SPREAD_AIRBORNE
	viable_mobtypes = list(/mob/living/carbon/human, /mob/living/carbon/monkey)
	danger = DISEASE_BIOHAZARD
	cures = list(/datum/reagent/medicine/spaceacillin, /datum/reagent/medicine/mutadone)
	needs_all_cures = FALSE
	cure_text = "Spacyklina lub Mutadon (wymaga badania laboratoryjnego)"
	spread_text = "Krew, płyny ustrojowe, powietrze wokół ciał"
	process_dead = TRUE

/datum/disease/black_goo/stage_act()
	if(!affected_mob)
		return
	var/old_prob = stage_prob
	if(affected_mob.stat == DEAD)
		stage_prob = min(90, initial(stage_prob) * 7)
	else
		stage_prob = initial(stage_prob)
	. = ..()
	stage_prob = old_prob
	if(QDELETED(src) || !affected_mob)
		return

	if(affected_mob.stat == DEAD)
		if(stage >= 2 && prob(35) && isturf(affected_mob.loc)) // ciało w kostnicy, worku albo szafce niczego nie rozsiewa
			aquila_spawn_pathogen_cloud(affected_mob.loc, list(src), 90, "#333344")
		return

	switch(stage)
		if(2)
			if(prob(6))
				to_chat(affected_mob, "<span class='warning'>W żyłach pojawia ci się dziwne, czarne kłucie.</span>")
		if(3)
			affected_mob.adjustToxLoss(0.4)
			if(prob(8))
				to_chat(affected_mob, "<span class='danger'>Czarna maź zaczyna przeżerać twoje mięśnie!</span>")
		if(4)
			affected_mob.adjustToxLoss(0.9)
			affected_mob.adjustBruteLoss(0.5)
			if(prob(5))
				affected_mob.vomit(5, blood = TRUE)
		if(5)
			affected_mob.adjustToxLoss(1.6)
			affected_mob.adjustBruteLoss(1.1)
			if(prob(10) && isturf(affected_mob.loc))
				aquila_spawn_pathogen_cloud(affected_mob.loc, list(src), 85, "#333344")

// ---------------------------------------------------------------------------
// 2. Vastantes Carnes (ukryta przed MedHUD, wyniszczająca choroba fabularna)
// ---------------------------------------------------------------------------

/datum/disease/vastantes_carnes
	name = "Vastantes Carnes"
	agent = "nekrotyczne priody"
	desc = "Tajemnicza choroba trawiąca ciało od środka, ukryta przed zwykłym HUD medycznym."
	form = "Choroba prionowa"
	max_stages = 5
	stage_prob = 2
	cure_chance = 10
	visibility_flags = HIDDEN_SCANNER
	spread_flags = DISEASE_SPREAD_BLOOD | DISEASE_SPREAD_CONTACT_FLUIDS
	viable_mobtypes = list(/mob/living/carbon/human, /mob/living/carbon/monkey)
	danger = DISEASE_BIOHAZARD
	cures = list(/datum/reagent/water/holywater, /datum/reagent/medicine/mutadone)
	needs_all_cures = FALSE
	cure_text = "Woda święcona lub Mutadon (niewidoczne w MedHUD)"
	spread_text = "Kontakt z krwią i tkanką"

/datum/disease/vastantes_carnes/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat == DEAD)
		return
	switch(stage)
		if(2)
			if(prob(6))
				to_chat(affected_mob, "<span class='warning'>Czujesz, jakby skóra była zbyt ciasna na twoich kościach.</span>")
		if(3)
			affected_mob.adjustBruteLoss(0.5)
			if(prob(6))
				to_chat(affected_mob, "<span class='danger'>Mięśnie skręcają się i krwawią od wewnątrz.</span>")
		if(4)
			affected_mob.adjustBruteLoss(1.0)
			if(prob(8))
				affected_mob.emote("scream")
		if(5)
			affected_mob.adjustBruteLoss(1.8)
			affected_mob.adjustToxLoss(0.7)

// ---------------------------------------------------------------------------
// 3. Lycancoughy (wykasływanie szczeniaków corgi i pluszaków, lek: etanol)
// ---------------------------------------------------------------------------

/datum/disease/lycancoughy
	name = "Likankaszel"
	agent = "kynotropowy wirus RNA"
	desc = "Rzadki wirus powodujący wykasływanie pluszaków, a w późniejszych stadiach żywych szczeniaków corgi."
	form = "Wirus"
	max_stages = 5
	stage_prob = 3
	cure_chance = 12
	spread_flags = DISEASE_SPREAD_AIRBORNE | DISEASE_SPREAD_CONTACT_FLUIDS
	viable_mobtypes = list(/mob/living/carbon/human, /mob/living/carbon/monkey)
	danger = DISEASE_MINOR
	cures = list(/datum/reagent/consumable/ethanol)
	cure_text = "Dowolny alkohol"
	spread_text = "Drogą kropelkową"
	var/spawned_corgis = 0

// has_reagent() porównuje dokładny typ, a lekiem ma być każdy napój alkoholowy, nie tylko czysty etanol
/datum/disease/lycancoughy/has_cure()
	return !!(locate(/datum/reagent/consumable/ethanol) in affected_mob.reagents?.reagent_list)

/datum/disease/lycancoughy/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat != CONSCIOUS)
		return
	var/turf/T = get_turf(affected_mob)
	if(!T)
		return
	switch(stage)
		if(2, 3)
			if(prob(4))
				affected_mob.emote("cough")
				new /obj/item/toy/plush/lisa(T)
				affected_mob.visible_message("<span class='notice'>[affected_mob] wykasłuje pluszowego corgi!</span>", \
					"<span class='warning'>Wykasłujesz... pluszaka?!</span>")
		if(4, 5)
			if(prob(4))
				affected_mob.emote("cough")
				if(spawned_corgis < AQUILA_LYCANCOUGHY_MAX_CORGIS)
					spawned_corgis++
					new /mob/living/basic/pet/dog/corgi/puppy(T)
					affected_mob.visible_message("<span class='warning'>[affected_mob] głośno kaszle i na podłogę wyskakuje żywy szczeniak corgi!</span>", \
						"<span class='userdanger'>Wykasłujesz żywego szczeniaka corgi!</span>")
				else
					new /obj/item/toy/plush/lisa(T)

// ---------------------------------------------------------------------------
// 4. Crab Cancer (rozrywa ciało w 3. stadium po oknie ostrzegawczym)
// ---------------------------------------------------------------------------

/datum/disease/crab_cancer
	name = "Rak krabi"
	agent = "karcynogeneza skorupiakowa"
	desc = "Chitynowe zwyrodnienie tkanek. Nieleczone w 3. stadium kończy się rozerwaniem nosiciela na surowe mięso krabie."
	form = "Nowotwór karcynogenny"
	max_stages = 3
	stage_prob = 2
	cure_chance = 12
	spread_flags = DISEASE_SPREAD_BLOOD | DISEASE_SPREAD_CONTACT_FLUIDS
	viable_mobtypes = list(/mob/living/carbon/human, /mob/living/carbon/monkey)
	danger = DISEASE_DANGEROUS
	cures = list(/datum/reagent/medicine/spaceacillin, /datum/reagent/medicine/mutadone)
	needs_all_cures = FALSE
	cure_text = "Spacyklina lub Mutadon"
	spread_text = "Krew i płyny"
	var/rupture_progress = 0

/datum/disease/crab_cancer/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat == DEAD)
		return
	if(has_cure())
		rupture_progress = max(0, rupture_progress - 2)
		return
	switch(stage)
		if(1)
			if(prob(5))
				to_chat(affected_mob, "<span class='warning'>Swędzi cię skóra, jakby twardniała w pancerz.</span>")
		if(2)
			affected_mob.adjustBruteLoss(0.3)
			if(prob(8))
				to_chat(affected_mob, "<span class='danger'>Słyszysz chitynowe klikanie dobiegające z wnętrza klatki piersiowej!</span>")
		if(3)
			rupture_progress++
			affected_mob.adjustBruteLoss(0.8)
			if(rupture_progress == 5 || rupture_progress == 15 || rupture_progress == 25)
				to_chat(affected_mob, "<span class='userdanger'>Twoje ciało pęka pod naporem skorupiaków! Szukaj spacykliny lub mutadonu!</span>")
			if(rupture_progress >= 30)
				var/turf/T = get_turf(affected_mob)
				var/mob/living/carbon/victim = affected_mob
				if(T && istype(victim))
					victim.visible_message("<span class='userdanger'>Ciało [victim] rozrywa się na kawałki krabiego mięsa!</span>", \
						"<span class='userdanger'>Chityna rozsadza cię od środka!</span>")
					for(var/i in 1 to 4)
						new /obj/item/food/meat/slab/rawcrab(T)
					new /mob/living/basic/crab(T)
					victim.gib()

// Rak krabi nie wypada z losowych eventów: kulturę dostaje wirusolog w skrzyni wirusów z Cargo
/obj/item/reagent_containers/glass/bottle/crab_cancer
	name = "butelka z kulturą: rak krabi"
	label_name = "Crab cancer culture"
	desc = "Mała butelka. Zawiera kulturę karcynogenezy skorupiakowej w pożywce z syntetycznej krwi."
	icon_state = "bottle3"
	spawned_disease = /datum/disease/crab_cancer

/datum/supply_pack/medical/virus/New()
	..()
	contains += /obj/item/reagent_containers/glass/bottle/crab_cancer

// ---------------------------------------------------------------------------
// 5. Floor Diseases (choroby podłogowe z jedzenia)
// ---------------------------------------------------------------------------

/proc/aquila_generate_floor_disease_name()
	var/static/list/prefixes = list("Carpo", "Gastri", "Dust", "Miasm", "Nebul", "Grime", "Floor", "Soot")
	var/static/list/suffixes = list("ellosis", "itium", "itis", "nausea", "sporosis", "pathy", "coccus")
	return "[pick(prefixes)][pick(suffixes)]"

/datum/disease/floor
	name = "Choroba podłogowa"
	agent = "bakterie posadzkowe"
	desc = "Łagodna infekcja pokarmowa wywołana zjedzeniem czegoś, co upadło na brudną podłogę."
	form = "Zatrucie bakteryjne"
	max_stages = 3
	stage_prob = 4
	cure_chance = 16
	spread_flags = DISEASE_SPREAD_NON_CONTAGIOUS
	viable_mobtypes = list(/mob/living/carbon/human, /mob/living/carbon/monkey)
	danger = DISEASE_MINOR
	cures = list(/datum/reagent/medicine/spaceacillin)
	cure_text = "Spacyklina"
	spread_text = "Spożycie jedzenia z brudnej podłogi"

/datum/disease/floor/carpellosis
	name = "Karpelloza"
	desc = "Zakażenie z podłogi powodujące nudności i zawroty głowy."

/datum/disease/floor/carpellosis/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat != CONSCIOUS)
		return
	if(stage >= 2 && prob(6))
		affected_mob.adjust_disgust(10)
		if(prob(35))
			affected_mob.vomit(5)

/datum/disease/floor/gastritium
	name = "Gastrytium"
	desc = "Podrażnienie żołądka po zjedzeniu posiłku z brudnej posadzki."
	cures = list(/datum/reagent/medicine/charcoal, /datum/reagent/medicine/spaceacillin)
	needs_all_cures = FALSE
	cure_text = "Węgiel aktywny lub Spacyklina"

/datum/disease/floor/gastritium/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat != CONSCIOUS)
		return
	if(stage >= 2 && prob(8))
		affected_mob.adjustToxLoss(1.2)
		to_chat(affected_mob, "<span class='warning'>Skręca cię w żołądku po jedzeniu z podłogi!</span>")

/datum/disease/floor/nebula_nausea
	name = "Mgławicowe mdłości"
	desc = "Przypadkowe bakteryjne mdłości o losowo generowanym szczepie."

/datum/disease/floor/nebula_nausea/New()
	..()
	if(name == initial(name))
		name = "[aquila_generate_floor_disease_name()] (Mgławicowe mdłości)"

/datum/disease/floor/nebula_nausea/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat != CONSCIOUS)
		return
	if(stage >= 2 && prob(7))
		affected_mob.Dizzy(4)
		affected_mob.emote("groan")

// Komponent jedzenia (hooki w code/datums/components/food/edible.dm): liczy się tylko jedzenie upuszczone z rąk albo
// rzucone, które wylądowało na kaflu z plamą (krew, wymiociny, brud). Wyjęcie z lodówki czy skrzyni nic nie robi.
/datum/component/edible/proc/aq_on_dropped(atom/movable/source, atom/oldloc, dir, forced)
	SIGNAL_HANDLER
	if(ismob(oldloc))
		aq_check_dirty_floor(source)

/datum/component/edible/proc/aq_on_throw_landed(atom/movable/source, datum/thrownthing/throwingdatum)
	SIGNAL_HANDLER
	aq_check_dirty_floor(source)

/datum/component/edible/proc/aq_on_clean(datum/source, clean_strength)
	SIGNAL_HANDLER
	floor_contaminated = FALSE

/datum/component/edible/proc/aq_check_dirty_floor(atom/movable/food)
	var/turf/open/floor/floor_loc = food.loc
	if(!istype(floor_loc))
		return
	if((locate(/obj/structure/table) in floor_loc) || (locate(/obj/item/storage/bag/tray) in floor_loc) || (locate(/obj/item/plate) in floor_loc))
		return
	if(locate(/obj/effect/decal/cleanable) in floor_loc)
		floor_contaminated = TRUE

/// Sprawdza zakażenie przy zjedzeniu skażonego jedzenia z podłogi (szanuje TRAIT_STRONG_STOMACH)
/proc/aquila_check_floor_food_disease(atom/food, mob/living/eater, force_chance = null)
	if(!istype(eater) || HAS_TRAIT(eater, TRAIT_STRONG_STOMACH))
		return FALSE
	var/chance = isnull(force_chance) ? 25 : force_chance
	if(!prob(chance))
		return FALSE
	var/chosen_type = pick(
		/datum/disease/floor/carpellosis,
		/datum/disease/floor/gastritium,
		/datum/disease/floor/nebula_nausea,
	)
	var/datum/disease/floor/F = new chosen_type()
	return eater.ForceContractDisease(F, FALSE, TRUE)

// ---------------------------------------------------------------------------
// 6. COVID-19 (nosicielstwo u nietoperzy, ageuzja, leczenie łóżkowe)
// ---------------------------------------------------------------------------

/datum/disease/covid19
	name = "COVID-19"
	agent = "koronawirus SARS-CoV-2"
	desc = "Wirus oddechowy wywołujący kaszel, gorączkę i utratę smaku; roznoszą go też bezobjawowo kosmiczne nietoperze, zarażając ugryzieniem. Kilka minut odpoczynku w łóżku leczy go bez leków."
	form = "Koronawirus"
	max_stages = 4
	stage_prob = 3
	cure_chance = 10
	spread_flags = DISEASE_SPREAD_AIRBORNE | DISEASE_SPREAD_CONTACT_FLUIDS
	viable_mobtypes = list(/mob/living/carbon/human, /mob/living/carbon/monkey, /mob/living/basic/bat)
	danger = DISEASE_MEDIUM
	cures = list(/datum/reagent/medicine/spaceacillin, /datum/reagent/medicine/salbutamol)
	needs_all_cures = FALSE
	cure_text = "Odpoczynek w łóżku, Spacyklina lub Salbutamol"
	spread_text = "Drogą kropelkową oraz przez ugryzienie nietoperza"
	var/granted_ageusia = FALSE
	var/bed_recovery_ticks = 0

/datum/disease/covid19/after_add()
	..()
	if(istype(affected_mob, /mob/living/basic/bat))
		carrier = TRUE
		return
	if(affected_mob && !HAS_TRAIT(affected_mob, TRAIT_AGEUSIA))
		ADD_TRAIT(affected_mob, TRAIT_AGEUSIA, DISEASE_TRAIT)
		granted_ageusia = TRUE

/datum/disease/covid19/Destroy()
	if(granted_ageusia && affected_mob)
		REMOVE_TRAIT(affected_mob, TRAIT_AGEUSIA, DISEASE_TRAIT)
	granted_ageusia = FALSE
	return ..()

/datum/disease/covid19/stage_act()
	. = ..()
	if(QDELETED(src) || !affected_mob || affected_mob.stat == DEAD)
		return
	if(istype(affected_mob, /mob/living/basic/bat))
		return

	if(istype(affected_mob.buckled, /obj/structure/bed) || istype(affected_mob.loc, /obj/machinery/sleeper))
		bed_recovery_ticks++
		if(bed_recovery_ticks >= AQUILA_COVID_BED_TICKS)
			bed_recovery_ticks = 0
			if(stage > 1)
				update_stage(stage - 1)
			else if(prob(55))
				cure(TRUE)
				return
	else
		bed_recovery_ticks = 0

	if(affected_mob.stat != CONSCIOUS)
		return
	switch(stage)
		if(2)
			if(prob(7))
				affected_mob.emote("cough")
				to_chat(affected_mob, "<span class='warning'>Tracisz węch i smak, a w gardle czujesz drapanie.</span>")
		if(3, 4)
			if(prob(10))
				affected_mob.emote("cough")
				spread(3)
			if(prob(8))
				affected_mob.adjustOxyLoss(2)
				to_chat(affected_mob, "<span class='danger'>Brakuje ci tchu — odpoczynek w łóżku by pomógł!</span>")

/mob/living/basic/bat/Initialize(mapload)
	. = ..()
	if(prob(35) && !(locate(/datum/disease/covid19) in diseases))
		var/datum/disease/covid19/cov = new()
		cov.carrier = TRUE
		ForceContractDisease(cov, FALSE, TRUE)

// Choroby mobów innych niż carbon nie są przetwarzane (puste handle_diseases()), więc nietoperz zaraża ugryzieniem
/mob/living/basic/bat/melee_attack(atom/target, list/modifiers, ignore_cooldown = FALSE)
	. = ..()
	if(!. || !isliving(target))
		return
	var/datum/disease/covid19/carried = locate() in diseases
	if(carried && prob(AQUILA_COVID_BAT_BITE_CHANCE))
		var/mob/living/bitten = target
		bitten.ForceContractDisease(carried) // kopia: ugryziony choruje normalnie, nie jest nosicielem

#undef AQUILA_LYCANCOUGHY_MAX_CORGIS
#undef AQUILA_COVID_BED_TICKS
#undef AQUILA_COVID_BAT_BITE_CHANCE

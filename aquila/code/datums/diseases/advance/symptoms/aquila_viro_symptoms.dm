// AQUILA - 8 nowych objawów zaawansowanej wirusologii z przeglądu kodów SS13

/mob/living/carbon/human
	/// Martwicze wskrzeszenie działa na danego nosiciela tylko raz
	var/aq_necrotic_revived = FALSE

#define WILD_SNAPS_MAX_STACKS 8
#define BEE_EGG_HOST_CAP 6

// ---------------------------------------------------------------------------
// 1. Genetic Template (Szablon genetyczny)
// ---------------------------------------------------------------------------

/datum/symptom/genetic_template
	name = "Szablon genetyczny"
	desc = "Wirus przepisuje fragmenty DNA nosiciela, nadając losową korzystną mutację i wzmacniając witalność."
	stealth = -1
	resistance = 1
	stage_speed = 0
	transmission = -2
	level = 6
	severity = -1
	symptom_delay_min = 12
	symptom_delay_max = 30
	prefixes = list("Templated ", "Eugenic ")
	bodies = list("Genome")
	threshold_desc = "<b>Odporność 8:</b> przyspiesza regenerację kondycji z każdym stadium.<br><b>Ukrycie 5:</b> nadana mutacja utrzymuje się po wyleczeniu."
	var/given_mutation_type = null
	/// Nadana instancja mutacji: przy wyleczeniu nie usuwamy tej samej mutacji zdobytej później inną drogą
	var/datum/weakref/given_mutation
	var/keep_mutation = FALSE

/datum/symptom/genetic_template/Start(datum/disease/advance/A)
	if(!..())
		return FALSE
	if(A.stealth >= 5)
		keep_mutation = TRUE
	if(A.resistance >= 8)
		power = 2
	return TRUE

/datum/symptom/genetic_template/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!istype(M) || !M.has_dna() || A.stage < 3)
		return
	if(!given_mutation_type && length(GLOB.good_mutations))
		var/list/pool = GLOB.good_mutations.Copy()
		shuffle_inplace(pool)
		for(var/datum/mutation/candidate as anything in pool)
			if(!M.dna.get_mutation(candidate.type))
				M.dna.add_mutation(candidate, MUT_OTHER)
				var/datum/mutation/granted = M.dna.get_mutation(candidate.type)
				if(granted)
					given_mutation_type = candidate.type
					given_mutation = WEAKREF(granted)
					to_chat(M, "<span class='notice'>Czujesz nagłą przebudowę swojego kodu genetycznego!</span>")
					break
	var/stam_heal = 3 * A.stage * power
	if(M.getStaminaLoss() > 0)
		M.adjustStaminaLoss(-stam_heal)

/datum/symptom/genetic_template/End(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!keep_mutation && given_mutation_type && M?.has_dna())
		var/datum/mutation/current = M.dna.get_mutation(given_mutation_type)
		if(current && current == given_mutation?.resolve())
			M.dna.remove_mutation(given_mutation_type)
	given_mutation_type = null
	given_mutation = null

// ---------------------------------------------------------------------------
// 2. Necrotic Resurrection (Martwicze wskrzeszenie)
// ---------------------------------------------------------------------------

/datum/symptom/necrotic_resurrection
	name = "Martwicze wskrzeszenie"
	desc = "Od 3. stadium wirus utrzymuje aktywność po śmierci nosiciela i potrafi jeden raz przywrócić go do życia."
	stealth = 1
	resistance = -2
	stage_speed = -1
	transmission = -3
	level = 9
	severity = -2
	symptom_delay_min = 6
	symptom_delay_max = 12
	prefixes = list("Lazarus ", "Necrotic ")
	bodies = list("Revival")
	threshold_desc = "<b>Odporność 10:</b> dodatkowo leczy lekkie obrażenia po wskrzeszeniu."
	var/bonus_heal = FALSE

/datum/symptom/necrotic_resurrection/Start(datum/disease/advance/A)
	if(!..())
		return FALSE
	A.process_dead = TRUE
	if(A.resistance >= 10)
		bonus_heal = TRUE
	return TRUE

/datum/symptom/necrotic_resurrection/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/human/H = A.affected_mob
	if(!istype(H) || A.stage < 3 || H.stat != DEAD)
		return
	if(!H.getorgan(/obj/item/organ/brain) || H.suiciding || H.ishellbound() || HAS_TRAIT(H, TRAIT_HUSK))
		return
	if(H.aq_necrotic_revived)
		return
	H.grab_ghost() // revive() samo ducha nie ściąga
	if(H.mind && !H.client) // gracz nie może albo nie chce wrócić: nie budzimy pustego ciała
		return
	H.set_heartattack(FALSE)
	H.setOxyLoss(0, FALSE)
	H.updatehealth()
	if(H.health <= HEALTH_THRESHOLD_DEAD)
		var/total_brute = H.getBruteLoss()
		var/total_burn = H.getFireLoss()
		var/overall_damage = max(1, total_brute + total_burn + H.getToxLoss())
		var/mobhealth = H.health
		var/target_health = bonus_heal ? -10 : (HEALTH_THRESHOLD_DEAD + 30)
		var/delta = mobhealth - target_health
		H.adjustToxLoss(delta * (H.getToxLoss() / overall_damage), FALSE)
		H.adjustFireLoss(delta * (total_burn / overall_damage), FALSE)
		H.adjustBruteLoss(delta * (total_brute / overall_damage), FALSE)
		H.updatehealth()
	H.revive(FALSE)
	if(H.stat == DEAD)
		return
	H.aq_necrotic_revived = TRUE
	if(bonus_heal)
		H.heal_overall_damage(20, 20, required_status = BODYTYPE_ORGANIC)
		H.updatehealth()
	H.visible_message("<span class='danger'>Ciało [H] gwałtownie drga i wraca do życia!</span>", \
		"<span class='userdanger'>Fala biologicznej energii wyrywa cię ze śmierci!</span>")

// ---------------------------------------------------------------------------
// 3. Inotropical Hyperfunction (Hiperfunkcja inotropowa)
// ---------------------------------------------------------------------------

/datum/symptom/inotropical_hyperfunction
	name = "Hiperfunkcja inotropowa"
	desc = "W stanie krytycznym nadnercza wstrzykują epinefrynę ratującą życie (najwyżej do 20 j.); dodatkowa epinefryna ponad ten poziom uszkadza serce."
	stealth = 1
	resistance = 0
	stage_speed = 1
	transmission = -1
	level = 5
	severity = -1
	symptom_delay_min = 4
	symptom_delay_max = 8
	prefixes = list("Adrenal ", "Inotropic ")
	bodies = list("Surge")

/datum/symptom/inotropical_hyperfunction/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!istype(M) || !M.reagents || M.stat == DEAD)
		return
	if(A.stage < 2)
		return
	var/epi_vol = M.reagents.get_reagent_amount(/datum/reagent/medicine/epinephrine)
	if(M.health <= HEALTH_THRESHOLD_CRIT && epi_vol < 20) // sam objaw nigdy nie przekracza progu szkodliwego dla serca
		M.reagents.add_reagent(/datum/reagent/medicine/epinephrine, min(5, 20 - epi_vol))
		var/new_vol = M.reagents.get_reagent_amount(/datum/reagent/medicine/epinephrine) // pełny organizm mógł nie przyjąć dawki
		if(new_vol > epi_vol)
			to_chat(M, "<span class='notice'>Czujesz gwałtowne uderzenie adrenaliny podtrzymujące pracę serca!</span>")
		epi_vol = new_vol
	if(epi_vol > 20)
		M.adjustOrganLoss(ORGAN_SLOT_HEART, 6)
		to_chat(M, "<span class='userdanger'>Przeciążone epinefryną serce kłuje rozdzierającym bólem!</span>")

// ---------------------------------------------------------------------------
// 4. Neural Blockade (Blokada neuronalna)
// ---------------------------------------------------------------------------

/datum/symptom/neural_blockade
	name = "Blokada neuronalna"
	desc = "Na wczesnych stadiach spowalnia przewodnictwo ruchowe, a od 5. stadium znosi spowolnienie i uwalnia silny oksykodon."
	stealth = 0
	resistance = 1
	stage_speed = -1
	transmission = -1
	level = 5
	severity = 0
	symptom_delay_min = 5
	symptom_delay_max = 10
	prefixes = list("Analgesic ", "Nerve-")
	bodies = list("Block")

/datum/symptom/neural_blockade/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!istype(M) || M.stat == DEAD)
		return
	if(A.stage < 5)
		M.add_movespeed_modifier("aq_neural_blockade", override = TRUE, multiplicative_slowdown = 0.25 + (A.stage * 0.08))
		if(prob(20))
			to_chat(M, "<span class='warning'>Czujesz ciężkość w nogach — impulsy nerwowe docierają z opóźnieniem.</span>")
	else
		M.remove_movespeed_modifier("aq_neural_blockade")
		if(M.reagents)
			var/cur = M.reagents.get_reagent_amount(/datum/reagent/medicine/oxycodone)
			if(cur < 6)
				M.reagents.add_reagent(/datum/reagent/medicine/oxycodone, min(2, 6 - cur))
				if(prob(20))
					to_chat(M, "<span class='notice'>Ból ustępuje miejsca kojącemu odrętwieniu.</span>")

/datum/symptom/neural_blockade/End(datum/disease/advance/A)
	A.affected_mob?.remove_movespeed_modifier("aq_neural_blockade")
	return ..()

// ---------------------------------------------------------------------------
// 5. Paranoia (Paranoja)
// ---------------------------------------------------------------------------

/datum/symptom/paranoia
	name = "Paranoja"
	desc = "Nosiciel nabiera obsesyjnej podejrzliwości, słyszy urojone strzały i dostrzega u innych ukrytą broń Syndykatu."
	stealth = 2
	resistance = -1
	stage_speed = 1
	transmission = 0
	level = 4
	severity = 1
	symptom_delay_min = 10
	symptom_delay_max = 24
	prefixes = list("Paranoid ", "Delusional ")
	bodies = list("Psychosis")

/datum/symptom/paranoia/Start(datum/disease/advance/A)
	if(!..())
		return FALSE
	if(A.affected_mob)
		ADD_TRAIT(A.affected_mob, TRAIT_VIRO_PARANOIA, REF(src)) // źródło osobne dla każdego szczepu
	return TRUE

/datum/symptom/paranoia/End(datum/disease/advance/A)
	if(A.affected_mob)
		REMOVE_TRAIT(A.affected_mob, TRAIT_VIRO_PARANOIA, REF(src))
	return ..()

/datum/symptom/paranoia/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/M = A.affected_mob
	if(!M || M.stat != CONSCIOUS || A.stage < 2)
		return
	if(prob(45))
		M.playsound_local(get_turf(M), 'sound/weapons/gunshot.ogg', 40, TRUE)
		to_chat(M, "<span class='userdanger'>Ktoś tuż za tobą strzela! Sprawdź kieszenie przechodniów!</span>")
	else
		to_chat(M, "<span class='warning'>[pick("Ktoś z załogi na pewno współpracuje z Syndykatem.", "Czujesz, że kamery śledzą każdy twój krok.", "Ten lekarz spojrzał na ciebie zbyt podejrzanie...")]</span>")

/mob/living/carbon/human/examine(mob/user)
	. = ..()
	if(user && user != src && HAS_TRAIT(user, TRAIT_VIRO_PARANOIA))
		var/static/list/fake_gear = list(
			"zarys e-sworda ukrytego pod kombinezonem",
			"ciężki rewolwer Syndykatu zatknięty za paskiem",
			"migającą bombę C4 schowaną w kieszeni",
			"strzykawkę z trucizną ściskaną za plecami",
		)
		. += "<span class='danger'>Na ułamek sekundy dostrzegasz [pick(fake_gear)]!</span>"

// ---------------------------------------------------------------------------
// 6. Alien Hand Syndrome (Zespół obcej ręki)
// ---------------------------------------------------------------------------

/datum/symptom/alien_hand
	name = "Zespół obcej ręki"
	desc = "Od 3. stadium dłoń działa poza kontrolą nosiciela — przełącza przyciski w pobliżu albo naciska spust trzymanego przedmiotu."
	stealth = -1
	resistance = 0
	stage_speed = 1
	transmission = 0
	level = 5
	severity = 2
	symptom_delay_min = 8
	symptom_delay_max = 18
	prefixes = list("Spastic ", "Rebel ")
	bodies = list("Reflex")

/datum/symptom/alien_hand/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!istype(M) || M.stat != CONSCIOUS || A.stage < 3)
		return

	var/obj/item/held = M.get_active_held_item()
	if(held && prob(55))
		to_chat(M, "<span class='danger'>Twoja ręka sama zaciska się na [held]!</span>")
		if(istype(held, /obj/item/gun))
			var/turf/target_turf = get_ranged_target_turf(M, M.dir, 5)
			if(target_turf)
				held.afterattack(target_turf, M, FALSE)
		else
			held.attack_self(M)
		return

	for(var/obj/machinery/target_obj in shuffle(orange(1, M)))
		if(istype(target_obj, /obj/machinery/light_switch) || istype(target_obj, /obj/machinery/button) || istype(target_obj, /obj/machinery/door/airlock))
			M.visible_message("<span class='warning'>Dłoń [M] gwałtownie sama wciska [target_obj]!</span>", \
				"<span class='danger'>Twoja ręka bezwiednie uderza w [target_obj]!</span>")
			target_obj.attack_hand(M)
			return

// ---------------------------------------------------------------------------
// 7. Wild Snaps (Dzikie pstryknięcia)
// ---------------------------------------------------------------------------

/datum/symptom/wild_snaps
	name = "Dzikie pstryknięcia"
	desc = "Nosiciel kompulsywnie pstryka palcami; kolejne pstryknięcia rosną w siłę, aż wywołują wybuch odrywający kończynę."
	stealth = -2
	resistance = 2
	stage_speed = 1
	transmission = 0
	level = 7
	severity = 3
	symptom_delay_min = 7
	symptom_delay_max = 14
	prefixes = list("Snapping ", "Kinetic ")
	bodies = list("Snap")
	var/snap_count = 0

// Dzikie pstryknięcia powstają tylko w pracowni wirusologa (pożywki), nie w losowych chorobach z eventów i poczty
/datum/disease/advance/random/New(max_symptoms, max_level = 9, min_level = 1, datum/symptom/specialsymptom = setsymptom, atom/infected)
	..()
	var/datum/symptom/wild_snaps/snaps = locate() in symptoms
	if(snaps && specialsymptom != /datum/symptom/wild_snaps)
		RemoveSymptom(snaps)
		Refresh()

/datum/symptom/wild_snaps/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!istype(M) || M.stat != CONSCIOUS || A.stage < 3)
		return
	snap_count++
	var/turf/T = get_turf(M)
	if(!T)
		return

	if(snap_count < 5)
		playsound(T, 'sound/effects/snap.ogg', min(100, 30 + snap_count * 15), TRUE)
		M.visible_message("<span class='warning'>[M] głośno pstryka palcami (#[snap_count])!</span>", \
			"<span class='danger'>Twoje palce same pstrykają! Czujesz narastające napięcie w dłoni!</span>")
	else if(snap_count < WILD_SNAPS_MAX_STACKS)
		playsound(T, 'sound/effects/bang.ogg', 80, TRUE)
		M.visible_message("<span class='danger'>[M] pstryka z hukiem fali uderzeniowej!</span>", \
			"<span class='userdanger'>Pstryknięcie wywołuje małą falę uderzeniową!</span>")
		M.adjustBruteLoss(4)
	else
		snap_count = 0
		playsound(T, 'sound/effects/explosion1.ogg', 100, TRUE)
		explosion(T, devastation_range = -1, heavy_impact_range = 0, light_impact_range = 2, flash_range = 2)
		var/obj/item/bodypart/hand = M.get_bodypart(pick(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM))
		if(hand)
			hand.dismember()
			M.visible_message("<span class='userdanger'>Dzikie pstryknięcie [M] eksploduje, odrywając rękę!</span>", \
				"<span class='userdanger'>Ostatnie pstryknięcie eksploduje ci w dłoni!</span>")

// ---------------------------------------------------------------------------
// 8. Projectile Bee Egg Sneezing (Kichanie pszczelimi jajami)
// ---------------------------------------------------------------------------

/obj/item/projectile/aquila_bee_egg
	name = "pszczele jajo"
	icon = 'icons/obj/projectiles.dmi'
	icon_state = "bee"
	damage = 5
	damage_type = TOX
	flag = "bio"
	hitsound = 'sound/effects/splat.ogg'
	var/static/list/active_swarm = list()

/obj/item/projectile/aquila_bee_egg/on_hit(atom/target, blocked = FALSE)
	. = ..()
	var/turf/T = get_turf(target) || get_turf(src)
	if(!T)
		return
	var/living_bees = 0
	for(var/datum/weakref/ref in active_swarm.Copy())
		var/mob/living/B = ref.resolve()
		if(!B || QDELETED(B) || B.stat == DEAD)
			active_swarm -= ref
		else
			living_bees++
	if(living_bees < BEE_EGG_HOST_CAP * 2)
		var/mob/living/simple_animal/hostile/poison/bees/spawned = new(T)
		spawned.assign_reagent(GLOB.chemical_reagents_list[/datum/reagent/consumable/honey])
		active_swarm += WEAKREF(spawned)

/datum/symptom/bee_egg_sneeze
	name = "Kichanie pszczelimi jajami"
	desc = "Wirus zmusza nosiciela do kichania wystrzeliwanymi w locie jajami pszczół."
	stealth = -3
	resistance = 1
	stage_speed = 1
	transmission = 2
	level = 6
	severity = 2
	symptom_delay_min = 8
	symptom_delay_max = 18
	prefixes = list("Apiary ", "Buzzing ")
	bodies = list("Egg")

/datum/symptom/bee_egg_sneeze/Activate(datum/disease/advance/A)
	if(!..())
		return
	var/mob/living/carbon/M = A.affected_mob
	if(!istype(M) || M.stat != CONSCIOUS || A.stage < 4)
		return
	var/turf/T = get_turf(M)
	var/turf/target_turf = get_ranged_target_turf(M, M.dir, 6)
	if(!T || !target_turf)
		return
	M.emote("sneeze")
	M.visible_message("<span class='danger'>[M] wykichał lecące pszczele jajo!</span>", \
		"<span class='userdanger'>Wystrzeliwujesz pszczele jajo prosto z nosa!</span>")
	var/obj/item/projectile/aquila_bee_egg/proj = new(T)
	proj.firer = M
	proj.preparePixelProjectile(target_turf, M)
	proj.fire()

#undef WILD_SNAPS_MAX_STACKS
#undef BEE_EGG_HOST_CAP

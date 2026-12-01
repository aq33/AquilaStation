// AQUILA - testy jednostkowe mechanik wirusologii (chmury, odporność, objawy, choroby, mata, skup szczepionek).
// Makra asercji z upstreamu są #undef'owane na końcu code/modules/unit_tests/_unit_tests.dm, więc test modularny nosi własne kopie.
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Helper sprzątający obiekty dodane podczas testu na kaflu testowym
/proc/aquila_viro_test_cleanup_turf(turf/spot, list/baseline_contents)
	if(!istype(spot))
		return
	for(var/atom/movable/AM as anything in spot.contents.Copy())
		if(AM in baseline_contents)
			continue
		if(ismob(AM) && !istype(AM, /mob/living/basic))
			continue
		qdel(AM)

/// Chmury patogenów, okulary patologiczne, łączenie chmur, kaszel bez losowania w zasięgu i rozbijanie butelek
/datum/unit_test/aquila_viro_clouds_and_glasses

/datum/unit_test/aquila_viro_clouds_and_glasses/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/list/baseline = spot.contents.Copy()

	// Chmura ma właściwą niewidzialność i znika po wyczyszczeniu
	var/datum/disease/cold/c1 = new()
	var/obj/effect/pathogen_cloud/cloud = new(spot, list(c1), 80)
	TEST_ASSERT(!QDELETED(cloud), "Chmura patogenów nie utworzyła się na kaflu")
	TEST_ASSERT_EQUAL(cloud.invisibility, INVISIBILITY_PATHOGEN_CLOUD, "Zła warstwa invisibility chmury")
	TEST_ASSERT(INVISIBILITY_PATHOGEN_CLOUD < SEE_INVISIBLE_OBSERVER, "Chmura patogenów weszłaby w widoczność duchów")

	// Okulary patologiczne dają widzenie chmur, ale nie duchów
	var/mob/living/carbon/human/observer = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/plain_viewer = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/glasses/hud/health/pathology/glasses = allocate(/obj/item/clothing/glasses/hud/health/pathology)
	TEST_ASSERT(observer.equip_to_slot_if_possible(glasses, ITEM_SLOT_EYES, TRUE, TRUE), "Nie udało się założyć okularów patologicznych")
	TEST_ASSERT_EQUAL(observer.glasses, glasses, "Okulary patologiczne nie trafiły na slot oczu")
	TEST_ASSERT(HAS_TRAIT(observer, TRAIT_PATHOGEN_VISION), "Okulary patologiczne nie nadały cechy TRAIT_PATHOGEN_VISION")
	TEST_ASSERT(HAS_TRAIT(observer, TRAIT_MEDICAL_HUD), "Okulary patologiczne nie nadały TRAIT_MEDICAL_HUD")
	TEST_ASSERT(glasses.invis_view >= cloud.invisibility && glasses.invis_view < SEE_INVISIBLE_OBSERVER && !glasses.invis_override, "Okulary mają zły poziom widzenia niewidzialności")
	TEST_ASSERT_EQUAL(cloud.mouse_opacity, MOUSE_OPACITY_TRANSPARENT, "Chmura przechwytuje kliknięcia")
	TEST_ASSERT(findtext(jointext(spot.examine(observer), "\n"), "Wykryte szczepy"), "Okulary nie pokazały wykrytych szczepów przy examine kafla z chmurą")
	TEST_ASSERT(!findtext(jointext(spot.examine(plain_viewer), "\n"), "Wykryte szczepy"), "Osoba bez okularów zobaczyła szczepy chmury")
	// Szczep ukryty przed skanerem nie zdradza nazwy
	var/datum/disease/black_goo/hidden_strain = new()
	cloud.add_diseases(list(hidden_strain))
	var/described = cloud.describe()
	TEST_ASSERT(findtext(described, "nieznany szczep") && !findtext(described, hidden_strain.name), "Opis chmury zdradził nazwę ukrytego szczepu")
	qdel(hidden_strain)

	// Dwie chmury z różnymi szczepami łączą się w jedną i niosą oba szczepy
	var/datum/disease/advance/adv_a = new()
	adv_a.AddSymptom(new /datum/symptom/cough)
	adv_a.Refresh()
	var/datum/disease/advance/adv_b = new()
	adv_b.AddSymptom(new /datum/symptom/sneeze)
	adv_b.Refresh()
	var/obj/effect/pathogen_cloud/mix_a = new(spot, list(adv_a), 60)
	var/obj/effect/pathogen_cloud/mix_b = new(spot, list(adv_b), 50)
	TEST_ASSERT(mix_a.absorb_cloud(mix_b), "Chmura nie wchłonęła drugiej chmury")
	TEST_ASSERT(QDELETED(mix_b), "Wchłonięta chmura nie została usunięta")
	TEST_ASSERT(length(mix_a.diseases) >= 2, "Połączenie chmur zgubiło szczepy")

	// Środek czyszczący usuwa chmury
	SEND_SIGNAL(cloud, COMSIG_COMPONENT_CLEAN_ACT, CLEAN_STRENGTH_BLOOD)
	TEST_ASSERT(QDELETED(cloud), "Czyszczenie nie usunęło chmury patogenów")
	if(!QDELETED(mix_a))
		qdel(mix_a)

	// Kaszel: nosiciel wypuszcza chmurę, a stojący obok nie zaraża się już od samego losowania w zasięgu
	var/turf/far_spot = get_step(get_step(spot, EAST), EAST)
	var/mob/living/carbon/human/cougher = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/neighbour = allocate(/mob/living/carbon/human)
	cougher.forceMove(far_spot)
	neighbour.forceMove(get_step(far_spot, NORTH))
	var/datum/disease/flu/flu_bug = new()
	cougher.ForceContractDisease(flu_bug, FALSE, TRUE)
	for(var/i in 1 to 20)
		flu_bug.spread(2)
	var/obj/effect/pathogen_cloud/coughed = locate(/obj/effect/pathogen_cloud) in far_spot
	TEST_ASSERT(istype(coughed), "Kaszel nie wypuścił chmury patogenów")
	TEST_ASSERT(!length(neighbour.diseases), "Sąsiad zaraził się bez kontaktu z chmurą")
	for(var/i in 1 to 60)
		if(length(neighbour.diseases))
			break
		coughed.strength = 120
		coughed.expose_mob(neighbour)
	TEST_ASSERT(length(neighbour.diseases), "Chmura nie zaraziła osoby, która w niej stała")
	// Maska chroni zdrowego przed chmurą
	var/mob/living/carbon/human/masked = allocate(/mob/living/carbon/human)
	masked.equip_to_slot_or_del(new /obj/item/clothing/mask/surgical(masked), ITEM_SLOT_MASK)
	for(var/i in 1 to 60)
		coughed.strength = 120
		coughed.expose_mob(masked)
	TEST_ASSERT(!length(masked.diseases), "Osoba w masce zaraziła się od chmury")
	qdel(coughed)
	// Maska na chorym blokuje chmurę także przy kichaniu (spread z zasięgiem)
	cougher.equip_to_slot_or_del(new /obj/item/clothing/mask/surgical(cougher), ITEM_SLOT_MASK)
	for(var/i in 1 to 20)
		flu_bug.spread(4)
	TEST_ASSERT(!(locate(/obj/effect/pathogen_cloud) in far_spot), "Chory w masce wypuścił chmurę")

	// Krew z chorobą, która nie przenosi się powietrzem, nie robi chmury
	var/datum/disease/crab_cancer/blood_only = new()
	var/datum/reagent/blood/spilled = new()
	spilled.data = list("viruses" = list(blood_only))
	spilled.aq_spill_cloud(spot, 20)
	TEST_ASSERT(!(locate(/obj/effect/pathogen_cloud) in spot), "Krew z chorobą krwiopochodną uwolniła chmurę")
	qdel(spilled)
	qdel(blood_only)

	// Rzucona szklana fiolka z zakaźną krwią pęka i uwalnia chmurę patogenów
	var/obj/item/reagent_containers/glass/bottle/vial = allocate(/obj/item/reagent_containers/glass/bottle)
	var/datum/disease/cold/c_bottle = new()
	vial.reagents.add_reagent(/datum/reagent/blood, 20, list("viruses" = list(c_bottle)))
	vial.forceMove(spot)
	vial.throw_impact(spot)
	TEST_ASSERT(QDELETED(vial), "Rozbita fiolka nie została usunięta po rzucie")
	var/obj/effect/pathogen_cloud/from_bottle = locate(/obj/effect/pathogen_cloud) in spot
	TEST_ASSERT(istype(from_bottle), "Rozbita fiolka z zakaźną krwią nie uwolniła chmury patogenów")

	qdel(c1)
	qdel(adv_a)
	qdel(adv_b)
	qdel(c_bottle)
	aquila_viro_test_cleanup_turf(spot, baseline)

/// Choroba z zerową szansą postępu stoi w miejscu (atak astmy w remisji), niezależnie od odporności
/datum/unit_test/aquila_viro_zero_stage_prob

/datum/unit_test/aquila_viro_zero_stage_prob/Run()
	var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human)
	host.nutrition = NUTRITION_LEVEL_STARVING - 50 // osłabiona odporność nie może ruszyć choroby z miejsca
	var/datum/disease/flu/frozen = new()
	host.ForceContractDisease(frozen, FALSE, TRUE)
	frozen.stage_prob = 0
	for(var/i in 1 to 300)
		frozen.stage_act()
		if(QDELETED(frozen))
			break
	TEST_ASSERT(!QDELETED(frozen), "Choroba bez leku sama się wyleczyła")
	TEST_ASSERT_EQUAL(frozen.stage, 1, "Choroba ze stage_prob = 0 urosła")

/// 2: Uproszczony mnożnik odporności organizmu oraz awaryjne przeładowanie (gorączka / rad)
/datum/unit_test/aquila_viro_immunity_and_overload

/datum/unit_test/aquila_viro_immunity_and_overload/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/list/baseline = spot.contents.Copy()

	var/mob/living/carbon/human/protected = allocate(/mob/living/carbon/human)
	var/obj/structure/bed/bed = allocate(/obj/structure/bed)
	bed.forceMove(spot)
	protected.forceMove(spot)
	bed.buckle_mob(protected, TRUE)
	protected.nutrition = NUTRITION_LEVEL_WELL_FED + 20
	protected.reagents.add_reagent(/datum/reagent/medicine/spaceacillin, 10)
	protected.reagents.add_reagent(/datum/reagent/consumable/beefbroth, 10)
	var/strong_mult = protected.aquila_disease_immunity_multiplier()
	TEST_ASSERT(strong_mult < 0.6, "Silne czynniki ochronne nie obniżyły mnożnika odporności ([strong_mult])")
	TEST_ASSERT(findtext(aquila_immunity_status_text(protected), "Silna"), "Tekst skanera nie pokazuje silnej odporności")
	bed.unbuckle_mob(protected, TRUE)

	var/mob/living/carbon/human/weak = allocate(/mob/living/carbon/human)
	weak.forceMove(spot)
	weak.nutrition = NUTRITION_LEVEL_STARVING - 50
	var/obj/item/bodypart/chest = weak.get_bodypart(BODY_ZONE_CHEST)
	TEST_ASSERT(chest, "Brak części ciała do testu sepsy")
	chest.aq_germs = 95
	var/obj/effect/decal/cleanable/blood/filth = allocate(/obj/effect/decal/cleanable/blood)
	filth.forceMove(spot)
	var/weak_mult = weak.aquila_disease_immunity_multiplier()
	TEST_ASSERT(weak_mult > 1.4, "Osłabienie (głód + sepsa + brud) nie podniosło mnożnika ([weak_mult])")

	// Przeładowanie wypala tylko słabe choroby, kosztuje 15 oparzeń i 10 toksyn i ma odnowienie
	var/mob/living/carbon/human/overloaded = allocate(/mob/living/carbon/human)
	var/datum/disease/advance/tough = new()
	tough.AddSymptom(new /datum/symptom/cough)
	tough.Refresh()
	tough.resistance = 8
	TEST_ASSERT(!aquila_overload_can_burn(tough), "Przeładowanie działa na chorobę o wysokiej odporności")
	overloaded.ForceContractDisease(tough, FALSE, TRUE)
	TEST_ASSERT_EQUAL(overloaded.aquila_immune_overload("radium", TRUE), 0, "Przeładowanie ruszyło silną chorobę")
	TEST_ASSERT_EQUAL(overloaded.getFireLoss(), 0, "Przeładowanie bez słabej choroby zadało obrażenia")
	var/datum/disease/advance/helpful = new()
	helpful.AddSymptom(new /datum/symptom/heal/symbiotic)
	helpful.Refresh()
	TEST_ASSERT(!aquila_overload_can_burn(helpful), "Przeładowanie wypala pożyteczny wirus")
	qdel(helpful)
	var/cleared_or_regressed = FALSE
	for(var/attempt in 1 to 12)
		var/datum/disease/cold/bug = new()
		overloaded.ForceContractDisease(bug, FALSE, TRUE)
		bug.update_stage(2)
		var/tox_before = overloaded.getToxLoss()
		var/fire_before = overloaded.getFireLoss()
		var/burned = overloaded.aquila_immune_overload(attempt % 2 ? "radium" : "fever", TRUE)
		TEST_ASSERT_EQUAL(overloaded.getFireLoss(), fire_before + 15, "Przeładowanie nie zadało 15 oparzeń")
		TEST_ASSERT_EQUAL(overloaded.getToxLoss(), tox_before + 10, "Przeładowanie nie zadało 10 toksyn")
		TEST_ASSERT_EQUAL(overloaded.aquila_immune_overload("fever"), 0, "Przeładowanie zadziałało mimo odnowienia")
		overloaded.heal_overall_damage(0, 15)
		overloaded.setToxLoss(0)
		if(!QDELETED(bug))
			bug.cure(FALSE)
		if(burned > 0)
			cleared_or_regressed = TRUE
			break
	TEST_ASSERT(cleared_or_regressed, "Awaryjne przeładowanie odporności ani razu nie osłabiło słabej choroby")
	TEST_ASSERT(!QDELETED(tough), "Przeładowanie wyleczyło silną chorobę")
	tough.cure(FALSE)

	aquila_viro_test_cleanup_turf(spot, baseline)

/// 4–12: Wszystkie 8 nowych objawów, fermentacja etanolu i 6 specjalnych chorób
/datum/unit_test/aquila_viro_symptoms_and_diseases

/datum/unit_test/aquila_viro_symptoms_and_diseases/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/list/baseline = spot.contents.Copy()

	// 1) Szablon genetyczny
	var/mob/living/carbon/human/gen_host = allocate(/mob/living/carbon/human)
	var/datum/disease/advance/gen_adv = new()
	gen_adv.AddSymptom(new /datum/symptom/genetic_template)
	gen_adv.Refresh()
	gen_adv.stealth = 0
	gen_adv.resistance = 8
	gen_host.ForceContractDisease(gen_adv, FALSE, TRUE)
	var/datum/symptom/genetic_template/gen_sym = locate() in gen_adv.symptoms
	TEST_ASSERT(gen_sym, "Brak objawu Szablon genetyczny")
	gen_adv.stage = 3
	gen_adv.stage_act()
	gen_sym.next_activation = 0
	gen_sym.Activate(gen_adv)
	TEST_ASSERT(gen_sym.given_mutation_type, "Szablon genetyczny nie nadał mutacji")
	var/given_mut = gen_sym.given_mutation_type
	TEST_ASSERT(gen_host.dna.get_mutation(given_mut), "Nosiciel nie otrzymał mutacji z Szablonu genetycznego")
	gen_adv.cure(FALSE)
	TEST_ASSERT(!gen_host.dna.get_mutation(given_mut), "Mutacja nie znikła po wyleczeniu przy stealth < 5")

	// 2) Martwicze wskrzeszenie
	var/mob/living/carbon/human/nec_host = allocate(/mob/living/carbon/human)
	var/datum/disease/advance/nec_adv = new()
	nec_adv.AddSymptom(new /datum/symptom/necrotic_resurrection)
	nec_adv.Refresh()
	nec_adv.resistance = 10
	nec_host.ForceContractDisease(nec_adv, FALSE, TRUE)
	var/datum/symptom/necrotic_resurrection/nec_sym = locate() in nec_adv.symptoms
	nec_adv.stage = 3
	nec_adv.stage_act()
	TEST_ASSERT(nec_adv.process_dead, "Martwicze wskrzeszenie nie ustawiło process_dead = TRUE")
	nec_host.death(FALSE)
	TEST_ASSERT_EQUAL(nec_host.stat, DEAD, "Host testowy nie umarł przed wskrzeszeniem")
	nec_sym.next_activation = 0
	nec_sym.Activate(nec_adv)
	TEST_ASSERT(nec_host.stat != DEAD, "Martwicze wskrzeszenie nie przywróciło żywego stanu")
	TEST_ASSERT(nec_host.aq_necrotic_revived, "Nie zapisano, że wskrzeszenie zostało zużyte")
	nec_host.death(FALSE)
	nec_sym.next_activation = 0
	nec_sym.Activate(nec_adv)
	TEST_ASSERT_EQUAL(nec_host.stat, DEAD, "Martwicze wskrzeszenie zadziałało drugi raz na tym samym nosicielu")

	// 3) Hiperfunkcja inotropowa
	var/mob/living/carbon/human/ino_host = allocate(/mob/living/carbon/human)
	var/datum/disease/advance/ino_adv = new()
	ino_adv.AddSymptom(new /datum/symptom/inotropical_hyperfunction)
	ino_adv.Refresh()
	ino_host.ForceContractDisease(ino_adv, FALSE, TRUE)
	var/datum/symptom/inotropical_hyperfunction/ino_sym = locate() in ino_adv.symptoms
	ino_adv.stage = 3
	ino_adv.stage_act()
	// Sen (albo narkoza) to nie stan krytyczny: bez epinefryny
	ino_host.SetSleeping(10 SECONDS)
	ino_sym.next_activation = 0
	ino_sym.Activate(ino_adv)
	TEST_ASSERT_EQUAL(ino_host.reagents.get_reagent_amount(/datum/reagent/medicine/epinephrine), 0, "Objaw podał epinefrynę śpiącemu, zdrowemu nosicielowi")
	ino_host.SetSleeping(0)
	ino_host.adjustBruteLoss(160)
	for(var/i in 1 to 8) // objaw sam nie przekracza 20 j. i nie uszkadza serca
		ino_sym.next_activation = 0
		ino_sym.Activate(ino_adv)
	TEST_ASSERT(ino_host.reagents.get_reagent_amount(/datum/reagent/medicine/epinephrine) <= 20, "Objaw sam przekroczył 20 j. epinefryny")
	TEST_ASSERT_EQUAL(ino_host.getOrganLoss(ORGAN_SLOT_HEART), 0, "Objaw uszkodził serce własną epinefryną")
	ino_sym.next_activation = 0
	ino_sym.Activate(ino_adv)
	TEST_ASSERT(ino_host.reagents.get_reagent_amount(/datum/reagent/medicine/epinephrine) >= 5, "W stanie krytycznym nie podano epinefryny")
	ino_host.reagents.add_reagent(/datum/reagent/medicine/epinephrine, 22)
	var/heart_before = ino_host.getOrganLoss(ORGAN_SLOT_HEART)
	ino_sym.next_activation = 0
	ino_sym.Activate(ino_adv)
	TEST_ASSERT(ino_host.getOrganLoss(ORGAN_SLOT_HEART) > heart_before, "Przekroczenie 20u epinefryny nie uszkodziło serca")

	// 4) Blokada neuronalna
	var/mob/living/carbon/human/neu_host = allocate(/mob/living/carbon/human)
	var/datum/disease/advance/neu_adv = new()
	neu_adv.AddSymptom(new /datum/symptom/neural_blockade)
	neu_adv.Refresh()
	neu_host.ForceContractDisease(neu_adv, FALSE, TRUE)
	var/datum/symptom/neural_blockade/neu_sym = locate() in neu_adv.symptoms
	neu_adv.stage = 2
	neu_adv.stage_act()
	neu_sym.next_activation = 0
	neu_sym.Activate(neu_adv)
	TEST_ASSERT(neu_host.has_movespeed_modifier("aq_neural_blockade"), "Blokada w 2. stadium nie nałożyła spowolnienia")
	neu_adv.stage = 5
	neu_sym.next_activation = 0
	neu_sym.Activate(neu_adv)
	TEST_ASSERT(!neu_host.has_movespeed_modifier("aq_neural_blockade"), "Blokada w 5. stadium nie zdjęła spowolnienia")
	TEST_ASSERT(neu_host.reagents.get_reagent_amount(/datum/reagent/medicine/oxycodone) > 0, "Blokada w 5. stadium nie podała oksykodonu")
	neu_adv.stage = 2
	neu_sym.next_activation = 0
	neu_sym.Activate(neu_adv)
	neu_adv.cure(FALSE)
	TEST_ASSERT(!neu_host.has_movespeed_modifier("aq_neural_blockade"), "Wyleczenie nie zdjęło modyfikatora spowolnienia")

	// 5) Paranoja + Zespół obcej ręki + Dzikie pstryknięcia + Pszczele jaja + Zespół autobrowaru
	var/mob/living/carbon/human/psy_host = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human)
	var/datum/disease/advance/psy_adv = new()
	psy_adv.AddSymptom(new /datum/symptom/paranoia)
	psy_adv.AddSymptom(new /datum/symptom/alien_hand)
	psy_adv.AddSymptom(new /datum/symptom/wild_snaps)
	psy_adv.AddSymptom(new /datum/symptom/bee_egg_sneeze)
	psy_adv.AddSymptom(new /datum/symptom/alcohol)
	psy_adv.Refresh()
	psy_adv.resistance = 8
	psy_adv.cures = list(/datum/reagent/medicine/spaceacillin)
	psy_host.forceMove(spot)
	psy_host.reagents.add_reagent(/datum/reagent/water, 10)
	psy_host.ForceContractDisease(psy_adv, FALSE, TRUE)
	psy_adv.stage = 4
	psy_adv.stage_act()
	TEST_ASSERT(HAS_TRAIT(psy_host, TRAIT_VIRO_PARANOIA), "Paranoja nie nadała cechy TRAIT_VIRO_PARANOIA")
	TEST_ASSERT(HAS_TRAIT(psy_host, TRAIT_DRUNK_HEALING), "Zespół autobrowaru przy Odporności 8 nie nadał TRAIT_DRUNK_HEALING")
	var/list/exam_lines = bystander.examine(psy_host)
	TEST_ASSERT(findtext(jointext(exam_lines, "\n"), "ułamek sekundy"), "Paranoja nie dodała halucynacji do examine")
	for(var/datum/symptom/S as anything in psy_adv.symptoms)
		S.next_activation = 0
		S.Activate(psy_adv)
	TEST_ASSERT(psy_host.reagents.get_reagent_amount(/datum/reagent/consumable/ethanol) > 0, "Zespół autobrowaru nie sfermentował wody w etanol")
	var/datum/symptom/wild_snaps/snap_sym = locate() in psy_adv.symptoms
	TEST_ASSERT(snap_sym.snap_count >= 1, "Dzikie pstryknięcie nie zwiększyło licznika")
	for(var/mob/living/simple_animal/hostile/poison/bees/B in range(7, spot))
		qdel(B)
	var/obj/item/projectile/aquila_bee_egg/egg_check = allocate(/obj/item/projectile/aquila_bee_egg)
	TEST_ASSERT_EQUAL(egg_check.flag, "bio", "Pocisk pszczelego jaja nie ma flag = \"bio\"")
	psy_adv.cure(FALSE)
	TEST_ASSERT(!HAS_TRAIT(psy_host, TRAIT_VIRO_PARANOIA), "Wyleczenie nie usunęło TRAIT_VIRO_PARANOIA")
	TEST_ASSERT(!HAS_TRAIT(psy_host, TRAIT_DRUNK_HEALING), "Wyleczenie nie usunęło TRAIT_DRUNK_HEALING")

	// Specjalne choroby: Black Goo & Vastantes Carnes (ukryte przed MedHUD)
	var/mob/living/carbon/human/goo_host = allocate(/mob/living/carbon/human)
	var/datum/disease/black_goo/goo = new()
	goo_host.ForceContractDisease(goo, FALSE, TRUE)
	TEST_ASSERT(!goo_host.check_virus(), "Black Goo nie jest ukryta przed check_virus() / MedHUD")
	TEST_ASSERT(goo.process_dead, "Black Goo nie przetwarza zwłok")
	var/datum/disease/vastantes_carnes/vast = new()
	TEST_ASSERT(vast.visibility_flags & HIDDEN_SCANNER, "Vastantes Carnes powinna być ukryta przed skanerem HUD")
	qdel(vast)

	// Lycancoughy & Crab Cancer
	var/mob/living/carbon/human/lycan_host = allocate(/mob/living/carbon/human)
	var/datum/disease/lycancoughy/lycan = new()
	lycan_host.ForceContractDisease(lycan, FALSE, TRUE)
	TEST_ASSERT(!lycan.has_cure(), "Likankaszel ma lek bez alkoholu we krwi")
	lycan_host.reagents.add_reagent(/datum/reagent/consumable/ethanol/beer, 5)
	TEST_ASSERT(lycan.has_cure(), "Piwo nie liczy się jako lek na Likankaszel")
	lycan.cure(FALSE)
	// Rak krabi nie jest w losowych eventach, wirusolog dostaje kulturę w skrzyni wirusów
	var/datum/supply_pack/medical/virus/virus_crate = new()
	TEST_ASSERT(/obj/item/reagent_containers/glass/bottle/crab_cancer in virus_crate.contains, "Skrzynia wirusów nie zawiera kultury raka krabiego")
	qdel(virus_crate)
	// Dzikie pstryknięcia nie trafiają do losowych chorób (poziomy 7-9 to mała pula, więc bez wyłączenia wypadałyby często)
	for(var/i in 1 to 25)
		var/datum/disease/advance/random/rolled = new(4, 9, 7)
		TEST_ASSERT(!(locate(/datum/symptom/wild_snaps) in rolled.symptoms), "Losowa choroba dostała Dzikie pstryknięcia")
		qdel(rolled)
	var/mob/living/carbon/human/crab_host = allocate(/mob/living/carbon/human)
	var/datum/disease/crab_cancer/crab = new()
	crab_host.ForceContractDisease(crab, FALSE, TRUE)
	crab.update_stage(3)
	crab.rupture_progress = 10
	crab_host.reagents.add_reagent(/datum/reagent/medicine/spaceacillin, 10)
	crab.stage_act()
	TEST_ASSERT(QDELETED(crab) || crab.rupture_progress < 10, "Lek nie cofa progresu pęknięcia w Raku krabim")
	if(!QDELETED(crab))
		crab.cure(FALSE)

	// Choroby podłogowe: jedzenie z podłogi + czyszczenie + TRAIT_STRONG_STOMACH + generator nazw
	TEST_ASSERT(length(aquila_generate_floor_disease_name()) >= 6, "Generator nazw chorób podłogowych zwrócił zbyt krótką nazwę")
	var/obj/item/food/burger/crazy/floor_food = allocate(/obj/item/food/burger/crazy)
	var/datum/component/edible/ed = floor_food.GetComponent(/datum/component/edible)
	TEST_ASSERT(ed, "Testowe jedzenie nie ma komponentu edible")
	var/mob/living/carbon/human/dropper = allocate(/mob/living/carbon/human)
	floor_food.forceMove(spot)
	for(var/obj/effect/decal/cleanable/old_stain in spot) // plamy po wcześniejszych testach
		qdel(old_stain)
	// Wyjęte z lodówki albo skrzyni (poprzednie miejsce to nie postać): czyste
	SEND_SIGNAL(floor_food, COMSIG_MOVABLE_MOVED, null, NONE, FALSE)
	TEST_ASSERT(!ed.floor_contaminated, "Jedzenie, którego nikt nie upuścił, zostało oznaczone jako skażone")
	// Upuszczone na czystą podłogę: czyste
	SEND_SIGNAL(floor_food, COMSIG_MOVABLE_MOVED, dropper, NONE, FALSE)
	TEST_ASSERT(!ed.floor_contaminated, "Upadek na czystą podłogę oznaczył jedzenie jako skażone")
	// Upuszczone albo rzucone na kafel z plamą: skażone
	var/obj/effect/decal/cleanable/blood/dirt = allocate(/obj/effect/decal/cleanable/blood)
	dirt.forceMove(spot)
	SEND_SIGNAL(floor_food, COMSIG_MOVABLE_MOVED, dropper, NONE, FALSE)
	TEST_ASSERT(ed.floor_contaminated, "Upadek na brudną podłogę nie oznaczył jedzenia jako skażonego")
	SEND_SIGNAL(floor_food, COMSIG_COMPONENT_CLEAN_ACT, CLEAN_STRENGTH_BLOOD)
	TEST_ASSERT(!ed.floor_contaminated, "Mycie nie usunęło skażenia podłogowego")
	SEND_SIGNAL(floor_food, COMSIG_MOVABLE_THROW_LANDED, null)
	TEST_ASSERT(ed.floor_contaminated, "Rzut na brudną podłogę nie oznaczył jedzenia jako skażonego")
	ed.floor_contaminated = FALSE
	qdel(dirt)

	var/mob/living/carbon/human/iron_gut = allocate(/mob/living/carbon/human)
	ADD_TRAIT(iron_gut, TRAIT_STRONG_STOMACH, TRAIT_GENERIC)
	TEST_ASSERT(!aquila_check_floor_food_disease(floor_food, iron_gut, 100), "TRAIT_STRONG_STOMACH nie uchronił przed chorobą podłogową")
	var/mob/living/carbon/human/normal_eater = allocate(/mob/living/carbon/human)
	TEST_ASSERT(aquila_check_floor_food_disease(floor_food, normal_eater, 100), "Jedzenie z podłogi ze 100% szansą nie wywołało infekcji")

	// COVID-19: nietoperz jako nosiciel bez runtime, ageuzja dodawana i zdejmowana, leczenie łóżkowe
	var/mob/living/basic/bat/bat = allocate(/mob/living/basic/bat)
	TEST_ASSERT(!QDELETED(bat), "Inicjalizacja nietoperza nie powiodła się")
	var/mob/living/carbon/human/cov_host = allocate(/mob/living/carbon/human)
	var/obj/structure/bed/cov_bed = allocate(/obj/structure/bed)
	cov_bed.forceMove(spot)
	cov_host.forceMove(spot)
	cov_bed.buckle_mob(cov_host, TRUE)
	var/datum/disease/covid19/cov = new()
	cov_host.ForceContractDisease(cov, FALSE, TRUE)
	TEST_ASSERT(HAS_TRAIT(cov_host, TRAIT_AGEUSIA), "COVID-19 nie wywołał utraty smaku (TRAIT_AGEUSIA)")
	cov.update_stage(3)
	cov.stage_prob = 0 // sam odpoczynek, bez losowego postępu
	for(var/i in 1 to 4)
		cov.stage_act()
	TEST_ASSERT(!QDELETED(cov) && cov.stage == 3, "Kilka sekund w łóżku cofnęło COVID-19")
	for(var/i in 1 to 26)
		cov.stage_act()
	TEST_ASSERT(QDELETED(cov) || cov.stage <= 2, "Minuta odpoczynku w łóżku nie cofnęła stadium COVID-19")
	if(!QDELETED(cov))
		cov.cure(FALSE)
	TEST_ASSERT(!HAS_TRAIT(cov_host, TRAIT_AGEUSIA), "Wyleczenie COVID-19 nie zdjęło TRAIT_AGEUSIA")
	cov_bed.unbuckle_mob(cov_host, TRUE)
	// Nietoperz-nosiciel zaraża ugryzieniem (35% na trafienie)
	var/mob/living/carbon/human/bitten = allocate(/mob/living/carbon/human)
	if(!(locate(/datum/disease/covid19) in bat.diseases))
		var/datum/disease/covid19/bat_cov = new()
		bat.ForceContractDisease(bat_cov, FALSE, TRUE)
	var/datum/disease/covid19/carried = locate() in bat.diseases
	TEST_ASSERT(carried?.carrier, "Nietoperz nie jest bezobjawowym nosicielem COVID-19")
	bat.forceMove(spot)
	bitten.forceMove(spot)
	for(var/i in 1 to 60)
		if(locate(/datum/disease/covid19) in bitten.diseases)
			break
		bat.melee_attack(bitten, null, TRUE)
	var/datum/disease/covid19/caught = locate() in bitten.diseases
	TEST_ASSERT(caught, "Ugryzienia nietoperza-nosiciela nie zaraziły COVID-19")
	TEST_ASSERT(!caught.carrier, "Ugryziony został bezobjawowym nosicielem")
	caught.cure(FALSE)

	aquila_viro_test_cleanup_turf(spot, baseline)

/// Mata skanująca oraz skup szczepionek i cele Cargo
/datum/unit_test/aquila_viro_devices_and_cargo
	/// Liczniki skupu sprzed testu, przywracane w Destroy() także po nieudanej asercji
	var/list/old_exported

/datum/unit_test/aquila_viro_devices_and_cargo/Destroy()
	if(old_exported)
		GLOB.aquila_exported_vaccine_counts = old_exported
	return ..()

/datum/unit_test/aquila_viro_devices_and_cargo/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/list/baseline = spot.contents.Copy()
	old_exported = GLOB.aquila_exported_vaccine_counts.Copy()

	// Zarejestruj testowego wirusa w archiwum SSdisease
	var/datum/disease/advance/strain = new()
	strain.AddSymptom(new /datum/symptom/heal/symbiotic)
	strain.Refresh()
	var/strain_id = strain.GetDiseaseID()
	SSdisease.archive_diseases[strain_id] = strain

	// 1) Vitals Scanning Pad pomija ukryte choroby (Black Goo), ale wykrywa zwykłe
	var/obj/machinery/vitals_scanning_pad/pad = allocate(/obj/machinery/vitals_scanning_pad)
	pad.forceMove(spot)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human)
	var/datum/disease/black_goo/hidden_goo = new()
	patient.ForceContractDisease(hidden_goo, FALSE, TRUE)
	var/scan1 = pad.scan_mob(patient)
	TEST_ASSERT(scan1 && !findtext(scan1, "WIRUS"), "Mata nie powinna wykrywać choroby z flagą HIDDEN_SCANNER")
	var/datum/disease/cold/visible_cold = new()
	patient.ForceContractDisease(visible_cold, FALSE, TRUE)
	TEST_ASSERT(!pad.scan_mob(patient), "Cooldown maty nie zablokował drugiego skanu w tej samej chwili")
	pad.scan_cooldown = 0
	var/scan2 = pad.scan_mob(patient)
	TEST_ASSERT(findtext(scan2, "WIRUS"), "Mata nie wykryła widocznej infekcji po wejściu pacjenta")

	// 2) Skup szczepionek (najwyżej 4 butelki na szczep) i cele Cargo
	var/obj/item/reagent_containers/glass/bottle/vac_bottle = allocate(/obj/item/reagent_containers/glass/bottle)
	vac_bottle.reagents.add_reagent(/datum/reagent/vaccine, 15, list(strain_id))
	var/datum/export/vaccine/vac_export = new()
	TEST_ASSERT(vac_export.applies_to(vac_bottle), "/datum/export/vaccine nie rozpoznał butelki ze szczepionką")
	var/first_price = vac_export.get_cost(vac_bottle)
	TEST_ASSERT(first_price >= 1800, "Cena eksportu szczepionki jest zbyt niska ([first_price])")
	GLOB.aquila_exported_vaccine_counts[strain_id] = 4
	TEST_ASSERT(!vac_export.applies_to(vac_bottle), "Skup przyjął piątą butelkę szczepionki na ten sam szczep")
	// Mieszanka z innym szczepem na pierwszym miejscu nie obchodzi limitu
	var/obj/item/reagent_containers/glass/bottle/mix_bottle = allocate(/obj/item/reagent_containers/glass/bottle)
	mix_bottle.reagents.add_reagent(/datum/reagent/vaccine, 15, list("aq_test_other_strain", strain_id))
	TEST_ASSERT(!vac_export.applies_to(mix_bottle), "Skup przyjął mieszankę ze szczepem ponad limit")
	GLOB.aquila_exported_vaccine_counts[strain_id] = 0
	qdel(vac_export)

	var/datum/bounty/virus/vaccine_goal/b_vac = new()
	TEST_ASSERT(b_vac.applies_to(vac_bottle), "Cel Cargo vaccine_goal odrzucił ważną szczepionkę")
	qdel(b_vac)

	var/datum/bounty/virus/beneficial_goal/b_ben = new()
	var/obj/item/reagent_containers/glass/bottle/blood_bottle = allocate(/obj/item/reagent_containers/glass/bottle)
	blood_bottle.reagents.add_reagent(/datum/reagent/blood, 15, list("viruses" = list(strain)))
	TEST_ASSERT(b_ben.applies_to(blood_bottle), "Cel Cargo beneficial_goal odrzucił korzystny szczep (severity <= -1)")
	qdel(b_ben)

	// Sprzątanie globalnych liczników testowych
	qdel(strain)
	aquila_viro_test_cleanup_turf(spot, baseline)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_NOTNULL(a, message) if (isnull(a)) { return Fail("Expected non-null value: [message || "No message"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - mutacje z Goonstation, CEV-Eris i vgstation robią to, co obiecują (jedna scena dla wszystkich)
/datum/unit_test/aquila_goon_mutations

/datum/unit_test/aquila_goon_mutations/Run()
	var/turf/start = run_loc_floor_bottom_left
	TEST_ASSERT(run_loc_floor_top_right.x - start.x >= 4, "Pokój testowy jest za wąski na test")
	var/turf/east1 = locate(start.x + 1, start.y, start.z)
	var/turf/east2 = locate(start.x + 2, start.y, start.z)
	var/turf/east3 = locate(start.x + 3, start.y, start.z)
	var/turf/east4 = locate(start.x + 4, start.y, start.z)

	// Przepisy wskazują istniejące mutacje
	for(var/recipe_type in list(/datum/generecipe/aq_photokinesis, /datum/generecipe/aq_erebokinesis, /datum/generecipe/aq_mass_emesis_acid, /datum/generecipe/aq_phazing, /datum/generecipe/aq_plasma_metabolism))
		var/datum/generecipe/recipe = new recipe_type
		for(var/part in splittext(recipe.required, "; "))
			TEST_ASSERT(ispath(text2path(part), /datum/mutation), "[recipe_type]: nie ma mutacji [part]")

	// Masowe wymioty: strumień na 3 kratki, krew pustoszeje
	var/mob/living/carbon/human/puker = allocate(/mob/living/carbon/human, start)
	puker.dna.add_mutation(/datum/mutation/aq_mass_emesis)
	var/datum/mutation/emesis = puker.dna.get_mutation(/datum/mutation/aq_mass_emesis)
	TEST_ASSERT_NOTNULL(emesis?.action_power, "Masowe wymioty nie dały zdolności")
	puker.reagents.add_reagent(/datum/reagent/water, 20)
	emesis.action_power.cast(east4)
	TEST_ASSERT_EQUAL(puker.reagents.total_volume, 0, "Masowe wymioty nie opróżniły krwi")
	for(var/turf/hit in list(east1, east2, east3))
		TEST_ASSERT(locate(/obj/effect/decal/cleanable/vomit) in hit, "Strumień nie doleciał na [hit.x],[hit.y]")
	TEST_ASSERT(!(locate(/obj/effect/decal/cleanable/vomit) in east4), "Strumień poleciał dalej niż 3 kratki")
	for(var/obj/effect/decal/cleanable/vomit/mess in block(east1, east4))
		qdel(mess)
	puker.dna.remove_mutation(/datum/mutation/aq_mass_emesis)

	// Odwrócony słuch: mnożniki się składają i wracają do 1
	var/mob/living/carbon/human/listener = allocate(/mob/living/carbon/human, start)
	listener.dna.add_mutation(/datum/mutation/aq_inner_ear)
	TEST_ASSERT_EQUAL(listener.aq_heard_pitch, -1, "Odwrócony słuch nie odwrócił dźwięku")
	listener.dna.add_mutation(/datum/mutation/aq_inner_ear/slow)
	TEST_ASSERT_EQUAL(listener.aq_heard_pitch, -0.5, "Leniwe ucho nie zwolniło odwróconego dźwięku")
	listener.dna.remove_mutation(/datum/mutation/aq_inner_ear)
	listener.dna.remove_mutation(/datum/mutation/aq_inner_ear/slow)
	TEST_ASSERT_EQUAL(listener.aq_heard_pitch, 1, "Po zdjęciu mutacji słuch nie wrócił do normy")

	// Pseudonekroza i Mgła umysłu
	var/mob/living/carbon/human/faker = allocate(/mob/living/carbon/human, start)
	var/mob/living/carbon/human/watcher = allocate(/mob/living/carbon/human, east1)
	faker.dna.add_mutation(/datum/mutation/aq_pseudonecrosis)
	TEST_ASSERT(HAS_TRAIT(faker, TRAIT_FAKEDEATH), "Pseudonekroza nie udaje śmierci")
	faker.dna.remove_mutation(/datum/mutation/aq_pseudonecrosis)
	TEST_ASSERT(!HAS_TRAIT(faker, TRAIT_FAKEDEATH), "Pseudonekroza została po zdjęciu mutacji")
	faker.dna.add_mutation(/datum/mutation/aq_mind_haze)
	var/list/seen = faker.examine(watcher)
	TEST_ASSERT_EQUAL(length(seen), 1, "Mgła umysłu nie ukryła opisu postaci")
	TEST_ASSERT_EQUAL(faker.get_visible_name(), "Unknown", "Mgła umysłu nie ukryła imienia")
	faker.dna.remove_mutation(/datum/mutation/aq_mind_haze)
	TEST_ASSERT(length(faker.examine(watcher)) > 1, "Opis postaci nie wrócił po zdjęciu Mgły umysłu")

	// Noir
	faker.dna.add_mutation(/datum/mutation/aq_noir)
	TEST_ASSERT_NOTNULL(faker.get_filter("aq_noir"), "Noir nie odbarwił postaci")
	faker.dna.remove_mutation(/datum/mutation/aq_noir)
	TEST_ASSERT(isnull(faker.get_filter("aq_noir")), "Noir został po zdjęciu mutacji")

	// Nadwrażliwość elektromagnetyczna: EMP rani
	watcher.dna.add_mutation(/datum/mutation/aq_emp_hypersensitivity)
	watcher.emp_act(EMP_HEAVY)
	TEST_ASSERT(watcher.getFireLoss() > 0, "EMP nie zranił nadwrażliwego")
	watcher.dna.remove_mutation(/datum/mutation/aq_emp_hypersensitivity)

	// Pole elektromagnetyczne: impuls ląduje obok nosiciela
	watcher.dna.add_mutation(/datum/mutation/aq_emp_field)
	var/datum/mutation/aq_emp_field/field = watcher.dna.get_mutation(/datum/mutation/aq_emp_field)
	var/turf/pulse_turf = field.aq_emp_field_pulse()
	TEST_ASSERT(pulse_turf && get_dist(pulse_turf, watcher) <= field.pulse_radius, "Impuls pola EM poleciał za daleko")
	watcher.dna.remove_mutation(/datum/mutation/aq_emp_field)

	// Silne pole mutagenne mutuje nosiciela i ludzi obok
	var/mob/living/carbon/human/mutant = allocate(/mob/living/carbon/human, start)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human, east1)
	mutant.dna.add_mutation(/datum/mutation/aq_mutagenic_field/strong)
	var/datum/mutation/aq_mutagenic_field/mutagenic = mutant.dna.get_mutation(/datum/mutation/aq_mutagenic_field/strong)
	mutagenic.rolled_quality = POSITIVE | NEGATIVE | MINOR_NEGATIVE
	var/own_before = length(mutant.dna.mutations)
	var/other_before = length(bystander.dna.mutations)
	// pojedyncza losowa mutacja może się nie przyjąć (konflikt), więc kilka prób
	for(var/i in 1 to 5)
		mutagenic.aq_mutagenic_pulse()
		if(length(mutant.dna.mutations) > own_before && length(bystander.dna.mutations) > other_before)
			break
	TEST_ASSERT(length(mutant.dna.mutations) > own_before, "Pole mutagenne nie zmutowało nosiciela")
	TEST_ASSERT(length(bystander.dna.mutations) > other_before, "Silne pole mutagenne nie zmutowało sąsiada")

	// Fotokineza i erebokineza zostawiają światło i ciemność w celu
	var/mob/living/carbon/human/caster = allocate(/mob/living/carbon/human, start)
	caster.dna.add_mutation(/datum/mutation/aq_photokinesis)
	caster.dna.add_mutation(/datum/mutation/aq_erebokinesis)
	var/datum/mutation/photo = caster.dna.get_mutation(/datum/mutation/aq_photokinesis)
	var/datum/mutation/erebo = caster.dna.get_mutation(/datum/mutation/aq_erebokinesis)
	photo.action_power.cast(east2)
	erebo.action_power.cast(east3)
	var/obj/effect/dummy/lighting_obj/light = locate() in east2
	var/obj/effect/dummy/lighting_obj/darkness = locate() in east3
	TEST_ASSERT(light?.light_power > 0, "Fotokineza nie zapaliła światła")
	TEST_ASSERT(darkness?.light_power < 0, "Erebokineza nie zrobiła ciemności")
	qdel(light)
	qdel(darkness)

	// Rozpłynięcie bez synchronizatora zrzuca ekwipunek
	var/obj/item/toy/crayon/red/crayon = allocate(/obj/item/toy/crayon/red)
	caster.put_in_hands(crayon)
	caster.dna.add_mutation(/datum/mutation/aq_melt)
	var/datum/mutation/melt = caster.dna.get_mutation(/datum/mutation/aq_melt)
	var/datum/action/cooldown/spell/jaunt/ethereal_jaunt/aq_melt/melt_spell = melt.action_power
	TEST_ASSERT(istype(melt_spell), "Rozpłynięcie nie dało zdolności")
	melt_spell.lose_belongings(caster, FALSE)
	TEST_ASSERT_EQUAL(crayon.loc, start, "Rozpłynięcie bez synchronizatora nie zrzuciło przedmiotu z ręki")
	// nieudane rozpłynięcie bez synchronizatora zrzuca ekwipunek i dodatkowo zabiera narząd
	caster.put_in_hands(crayon)
	var/organs_before = length(caster.internal_organs)
	melt_spell.lose_belongings(caster, TRUE)
	TEST_ASSERT_EQUAL(crayon.loc, start, "Nieudane rozpłynięcie bez synchronizatora nie zrzuciło przedmiotu z ręki")
	TEST_ASSERT_EQUAL(length(caster.internal_organs), organs_before - 1, "Nieudane rozpłynięcie nie zabrało narządu")

	// Dotyk Midasa: przedmiot złocieje, mebel tylko przy mocnej mutacji
	caster.dna.add_mutation(/datum/mutation/aq_midas)
	var/datum/mutation/midas = caster.dna.get_mutation(/datum/mutation/aq_midas)
	var/datum/action/cooldown/spell/pointed/aq_midas/midas_spell = midas.action_power
	var/obj/structure/chair/chair = allocate(/obj/structure/chair, east1)
	TEST_ASSERT(midas_spell.is_valid_target(crayon), "Dotyk Midasa nie chce pozłocić kredki")
	TEST_ASSERT(!midas_spell.is_valid_target(chair), "Słaby Dotyk Midasa pozłocił mebel")
	aq_midas_transmute(crayon, caster)
	TEST_ASSERT(HAS_TRAIT(crayon, TRAIT_AQ_MIDAS_TOUCHED), "Kredka nie została pozłocona")
	TEST_ASSERT(!midas_spell.is_valid_target(crayon), "Dotyk Midasa złoci drugi raz to samo")
	midas_spell.strong = TRUE
	TEST_ASSERT(midas_spell.is_valid_target(chair), "Mocny Dotyk Midasa nie złoci mebli")

	// Przenikanie przez przeszkodę na pole za nią
	var/mob/living/carbon/human/phaser = allocate(/mob/living/carbon/human, start)
	phaser.setDir(EAST)
	TEST_ASSERT_NOTNULL(aq_phaze_blocked_reason(phaser, EAST), "Przenikanie ruszyło bez przeszkody")
	qdel(chair)
	var/obj/structure/grille/grille = allocate(/obj/structure/grille, east1)
	var/reason = aq_phaze_blocked_reason(phaser, EAST)
	TEST_ASSERT(isnull(reason), "Przenikanie przez kratę zablokowane: [reason]")
	phaser.dna.add_mutation(/datum/mutation/aq_phazing)
	var/datum/mutation/phazing = phaser.dna.get_mutation(/datum/mutation/aq_phazing)
	var/datum/action/cooldown/spell/aq_phaze/phaze_spell = phazing.action_power
	phaze_spell.phase_time = 1
	phaze_spell.phase_through(phaser, EAST)
	TEST_ASSERT_EQUAL(phaser.loc, east2, "Przenikanie nie przeniosło za kratę")
	qdel(grille)

	// Metabolizm plazmy: jedzenie arkusza, ciekła plazma, ładowanie ogniwa
	var/mob/living/carbon/human/eater = allocate(/mob/living/carbon/human, start)
	eater.dna.add_mutation(/datum/mutation/aq_plasma_metabolism)
	var/datum/mutation/aq_plasma_metabolism/plasma = eater.dna.get_mutation(/datum/mutation/aq_plasma_metabolism)
	var/obj/item/stack/sheet/mineral/plasma/sheet = allocate(/obj/item/stack/sheet/mineral/plasma, start, 2)
	eater.put_in_hands(sheet)
	eater.attackby(sheet, eater)
	TEST_ASSERT_EQUAL(sheet.amount, 1, "Kliknięcie siebie arkuszem plazmy go nie zjadło")
	TEST_ASSERT_EQUAL(plasma.stored, 10, "Zjedzona plazma nie trafiła do zapasu")
	eater.reagents.add_reagent(/datum/reagent/toxin/plasma, 8)
	plasma.on_life()
	TEST_ASSERT(!eater.reagents.has_reagent(/datum/reagent/toxin/plasma), "Ciekła plazma nie została przyswojona w jednym cyklu")
	var/obj/item/stock_parts/cell/cell = allocate(/obj/item/stock_parts/cell, start)
	cell.charge = 0
	eater.put_in_hands(cell)
	plasma.wild_arc_chance = 0
	plasma.aq_discharge()
	TEST_ASSERT(cell.charge > 0, "Wyładowanie nie naładowało ogniwa przy sobie")

#undef TEST_ASSERT
#undef TEST_ASSERT_NOTNULL
#undef TEST_ASSERT_EQUAL

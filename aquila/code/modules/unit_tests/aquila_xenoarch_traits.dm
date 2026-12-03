// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Expected [isnull(a) ? "null" : a] to be equal to [isnull(b) ? "null" : b].[message ? " [message]" : ""]") }

/// AQUILA - nauka PR A: każdą cechę artefaktu da się dodać do artefaktu i usunąć razem z nim bez runtime'u
/datum/unit_test/aquila_xenoarch_traits_lifecycle

/datum/unit_test/aquila_xenoarch_traits_lifecycle/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/list/abstract = list(/datum/xenoartifact_trait, /datum/xenoartifact_trait/activator, /datum/xenoartifact_trait/minor, /datum/xenoartifact_trait/major, /datum/xenoartifact_trait/malfunction)
	for(var/trait_type in typesof(/datum/xenoartifact_trait) - abstract)
		var/obj/item/artifact = aquila_xenoa_test_artifact(src, origin, list(trait_type))
		var/datum/component/xenoartifact/component = artifact.GetComponent(/datum/component/xenoartifact)
		TEST_ASSERT(component, "Artefakt z cechą [trait_type] nie ma komponentu")
		var/found = FALSE
		for(var/category in component.traits_catagories)
			for(var/datum/xenoartifact_trait/trait as anything in component.traits_catagories[category])
				if(trait.type == trait_type)
					found = TRUE
		TEST_ASSERT(found, "Cecha [trait_type] nie trafiła do artefaktu")
		qdel(artifact)

/// AQUILA - nauka PR A: etykiety cech są unikalne (etykieciarka i słownik trzymają cechy po etykiecie)
/datum/unit_test/aquila_xenoarch_traits_labels

/datum/unit_test/aquila_xenoarch_traits_labels/Run()
	var/list/seen = list()
	var/list/abstract = list(/datum/xenoartifact_trait, /datum/xenoartifact_trait/activator, /datum/xenoartifact_trait/minor, /datum/xenoartifact_trait/major, /datum/xenoartifact_trait/malfunction)
	for(var/datum/xenoartifact_trait/trait_type as anything in typesof(/datum/xenoartifact_trait) - abstract)
		if(initial(trait_type.flags) & XENOA_HIDE_TRAIT)
			continue
		var/label = initial(trait_type.label_name)
		TEST_ASSERT(label, "Cecha [trait_type] nie ma etykiety")
		TEST_ASSERT(!seen[label], "Etykieta [label] powtarza się: [seen[label]] i [trait_type]")
		seen[label] = trait_type
		if(ispath(trait_type, /datum/xenoartifact_trait/major))
			TEST_ASSERT(initial(trait_type.xenoa_family), "Efekt [trait_type] nie ma rodziny dla analizatora")

/// AQUILA - nauka PR A: leczenie daje 25 na rodzaj obrażeń (D10), a ładowanie działa tylko w zasięgu artefaktu
/datum/unit_test/aquila_xenoarch_traits_strength

/datum/unit_test/aquila_xenoarch_traits_strength/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human, origin)
	patient.adjustBruteLoss(40)
	patient.adjustToxLoss(40)
	var/obj/item/healer = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/major/healing))
	var/datum/component/xenoartifact/healer_component = healer.GetComponent(/datum/component/xenoartifact)
	healer_component.register_target(patient, TRUE)
	healer_component.trigger(TRUE)
	TEST_ASSERT_EQUAL(round(patient.getBruteLoss()), 15, "Leczenie nie zdjęło dokładnie 25 obrażeń fizycznych")
	TEST_ASSERT_EQUAL(round(patient.getToxLoss()), 15, "Leczenie nie zdjęło dokładnie 25 zatrucia")

	var/obj/item/charger = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/major/charging))
	var/obj/item/stock_parts/cell/near = allocate(/obj/item/stock_parts/cell, origin)
	var/obj/item/stock_parts/cell/far = allocate(/obj/item/stock_parts/cell, locate(origin.x + 4, origin.y, origin.z))
	near.charge = 0
	far.charge = 0
	var/datum/component/xenoartifact/charger_component = charger.GetComponent(/datum/component/xenoartifact)
	charger_component.trigger(TRUE)
	TEST_ASSERT(near.charge > 0, "Ładowanie nie naładowało ogniwa obok artefaktu")
	TEST_ASSERT_EQUAL(far.charge, 0, "Ładowanie sięgnęło poza zasięg artefaktu")

/// AQUILA - nauka PR A: nowa usterka najpierw ostrzega, a działa dopiero po chwili (PRC6)
/datum/unit_test/aquila_xenoarch_traits_malfunction_warning

/datum/unit_test/aquila_xenoarch_traits_malfunction_warning/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, origin)
	var/obj/item/artifact = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/malfunction/toxic))
	var/datum/component/xenoartifact/component = artifact.GetComponent(/datum/component/xenoartifact)
	var/datum/xenoartifact_trait/malfunction/toxic/fault = locate() in component.traits_catagories[TRAIT_PRIORITY_MALFUNCTION]
	component.register_target(victim, TRUE)
	component.trigger(TRUE)
	TEST_ASSERT(!victim.reagents.total_volume, "Usterka zadziałała od razu, bez ostrzeżenia")
	fault.xenoa_malfunction_fire(list(victim))
	TEST_ASSERT(victim.reagents.total_volume > 0, "Usterka po ostrzeżeniu nic nie wstrzyknęła")

	//W zamkniętym kontenerze zaplanowana usterka nie odpala
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, origin)
	var/obj/structure/closet/crate/xenoartifact_container/container = allocate(/obj/structure/closet/crate/xenoartifact_container, origin)
	artifact.forceMove(container)
	fault.xenoa_malfunction_fire(list(second))
	TEST_ASSERT(!second.reagents.total_volume, "Usterka zadziałała z zamkniętego kontenera")

/// AQUILA - nauka PR A: właściwość Delayed odkłada działanie cech, a efekt noszony działa tylko na pasie
/datum/unit_test/aquila_xenoarch_traits_minors

/datum/unit_test/aquila_xenoarch_traits_minors/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human, origin)
	patient.adjustBruteLoss(40)
	var/obj/item/artifact = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/minor/delayed, /datum/xenoartifact_trait/major/healing))
	var/datum/component/xenoartifact/component = artifact.GetComponent(/datum/component/xenoartifact)
	component.register_target(patient, TRUE)
	component.trigger()
	TEST_ASSERT_EQUAL(round(patient.getBruteLoss()), 40, "Delayed nie opóźnił leczenia")
	TEST_ASSERT(component.delayed_trigger_timer, "Delayed nie zaplanował działania")
	component.trigger(TRUE, TRUE)
	TEST_ASSERT_EQUAL(round(patient.getBruteLoss()), 15, "Opóźnione leczenie nie zadziałało")

	var/obj/item/talisman = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/major/talismanic))
	talisman.slot_flags = ITEM_SLOT_NECK
	patient.equip_to_slot_if_possible(talisman, ITEM_SLOT_NECK, TRUE, TRUE)
	TEST_ASSERT(patient.has_status_effect(/datum/status_effect/xenoa_worn), "Talizman na szyi nie dał premii")
	patient.dropItemToGround(talisman, TRUE)
	TEST_ASSERT(!patient.has_status_effect(/datum/status_effect/xenoa_worn), "Premia talizmanu została po zdjęciu")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

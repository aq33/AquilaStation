// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_NOTNULL(a, message) if (isnull(a)) { return Fail("Expected non-null value: [message || "No message"]") }

/// AQUILA - tworzy artefakt z jedną cechą (bez losowania reszty) na podanym kafelku
/proc/aquila_xenoa_test_artifact(datum/unit_test/test, turf/where, list/traits)
	var/obj/item/xenoartifact/no_traits/artifact = test.allocate(/obj/item/xenoartifact/no_traits, where)
	artifact.AddComponent(/datum/component/xenoartifact, XENOA_BLUESPACE, traits, TRUE, FALSE, FALSE)
	return artifact

/// AQUILA - nauka PR A: każda maszyna pracowni budzi swój aktywator i tylko jego
/datum/unit_test/aquila_xenoarch_lab_stimuli

/datum/unit_test/aquila_xenoarch_lab_stimuli/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/side = get_step(origin, EAST)
	//maszyna = aktywator, który ma obudzić
	var/list/cases = list(
		/obj/machinery/xenoarchaeology_machine/lab/heating_pad = /datum/xenoartifact_trait/activator/flammable,
		/obj/machinery/xenoarchaeology_machine/lab/impact_pad = /datum/xenoartifact_trait/activator/sturdy,
		/obj/machinery/xenoarchaeology_machine/lab/pitcher = /datum/xenoartifact_trait/activator/pitched,
		/obj/machinery/xenoarchaeology_machine/lab/zapper = /datum/xenoartifact_trait/activator/item_key/cell,
		/obj/machinery/xenoarchaeology_machine/lab/xray = /datum/xenoartifact_trait/activator/radioactive,
	)
	for(var/machine_type in cases)
		var/obj/machinery/xenoarchaeology_machine/lab/machine = allocate(machine_type, side)
		var/activator_type = cases[machine_type]
		var/obj/item/right = aquila_xenoa_test_artifact(src, side, list(activator_type))
		var/obj/item/wrong = aquila_xenoa_test_artifact(src, side, list(/datum/xenoartifact_trait/activator/microwave))
		if(machine.move_inside)
			for(var/obj/item/artifact as anything in list(right, wrong))
				artifact.forceMove(machine)
				machine.register_contents(artifact)
		machine.run_stimulus()
		var/datum/component/xenoartifact/right_component = right.GetComponent(/datum/component/xenoartifact)
		var/datum/component/xenoartifact/wrong_component = wrong.GetComponent(/datum/component/xenoartifact)
		TEST_ASSERT(right_component.use_cooldown_timer, "[machine_type] nie obudził aktywatora [activator_type]")
		TEST_ASSERT(!wrong_component.use_cooldown_timer, "[machine_type] obudził artefakt z niepasującym aktywatorem")
		qdel(machine)
		qdel(right)
		qdel(wrong)

	//Mata w trybie chłodzenia
	var/obj/machinery/xenoarchaeology_machine/lab/heating_pad/pad = allocate(/obj/machinery/xenoarchaeology_machine/lab/heating_pad, side)
	pad.alt_activate_machine(null)
	var/obj/item/cold = aquila_xenoa_test_artifact(src, side, list(/datum/xenoartifact_trait/activator/cold))
	var/obj/item/hot = aquila_xenoa_test_artifact(src, side, list(/datum/xenoartifact_trait/activator/flammable))
	pad.run_stimulus()
	var/datum/component/xenoartifact/cold_component = cold.GetComponent(/datum/component/xenoartifact)
	var/datum/component/xenoartifact/hot_component = hot.GetComponent(/datum/component/xenoartifact)
	TEST_ASSERT(cold_component.use_cooldown_timer, "Mata w trybie chłodzenia nie obudziła aktywatora Cold")
	TEST_ASSERT(!hot_component.use_cooldown_timer, "Mata w trybie chłodzenia obudziła aktywator Flammable")
	qdel(pad)
	qdel(cold)
	qdel(hot)

	//Waga naciska
	var/obj/machinery/xenoarchaeology_machine/scale/scale = allocate(/obj/machinery/xenoarchaeology_machine/scale, side)
	var/obj/item/weighted = aquila_xenoa_test_artifact(src, side, list(/datum/xenoartifact_trait/activator/weighted))
	scale.activate_machine()
	var/datum/component/xenoartifact/weighted_component = weighted.GetComponent(/datum/component/xenoartifact)
	TEST_ASSERT(weighted_component.use_cooldown_timer, "Waga nie obudziła aktywatora Weighted")
	qdel(scale)
	qdel(weighted)

	//Mikrofalówka
	var/obj/item/microwaved = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/activator/microwave))
	microwaved.microwave_act(null)
	var/datum/component/xenoartifact/microwaved_component = microwaved.GetComponent(/datum/component/xenoartifact)
	TEST_ASSERT(microwaved_component.use_cooldown_timer, "Mikrofale nie obudziły aktywatora Microwave")

	//E.X.P.E.R.I-MENTOR: gaz budzi Gaseous, zniszczenie daje punkty
	var/obj/machinery/rnd/experimentor/experimentor = allocate(/obj/machinery/rnd/experimentor, side)
	var/obj/item/gassed = aquila_xenoa_test_artifact(src, side, list(/datum/xenoartifact_trait/activator/gaseous))
	gassed.forceMove(experimentor)
	experimentor.loaded_item = gassed
	var/datum/component/xenoartifact/gassed_component = gassed.GetComponent(/datum/component/xenoartifact)
	experimentor.xenoa_experiment(3, gassed_component)
	TEST_ASSERT(gassed_component.use_cooldown_timer, "Gaz z eksperymentatora nie obudził aktywatora Gaseous")
	var/points_before = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_DISCOVERY]
	//Regresja: tryb klonowania z wcześniejszego eksperymentu nie może zostawić artefaktu ani zrobić jego kopii
	experimentor.cloneMode = TRUE
	var/artifacts_before = 0
	for(var/obj/item/xenoartifact/nearby in range(2, experimentor))
		if(nearby != gassed)
			artifacts_before++
	experimentor.xenoa_experiment(6, gassed_component)
	TEST_ASSERT(QDELETED(gassed), "„Zniszcz” nie zniszczył artefaktu")
	TEST_ASSERT(!experimentor.loaded_item, "Eksperymentator dalej trzyma zniszczony artefakt")
	var/artifacts_after = 0
	for(var/obj/item/xenoartifact/nearby in range(2, experimentor))
		if(nearby != gassed && !QDELETED(nearby))
			artifacts_after++
	TEST_ASSERT(artifacts_after == artifacts_before, "„Zniszcz” w trybie klonowania zrobił kopię artefaktu ([artifacts_after] zamiast [artifacts_before])")
	experimentor.cloneMode = FALSE
	TEST_ASSERT(SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_DISCOVERY] > points_before, "Zniszczenie artefaktu nie dało punktów odkryć")

	//Zegar: uderzenie tylko go przełącza
	var/obj/item/timed = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/activator/sturdy/timed))
	var/datum/component/xenoartifact/timed_component = timed.GetComponent(/datum/component/xenoartifact)
	timed_component.apply_stimulus(XENOA_STIMULUS_IMPACT)
	var/datum/xenoartifact_trait/activator/sturdy/timed/timer = locate() in timed_component.traits_catagories[TRAIT_PRIORITY_ACTIVATOR]
	TEST_ASSERT(timer?.searching, "Uderzenie nie włączyło zegara")

/// AQUILA - nauka PR A: usunięte aktywatory (chciwy, sygnał radiowy, głodny) nie losują się, zostaje 12 (+ wariant zegara)
/datum/unit_test/aquila_xenoarch_activator_pool

/datum/unit_test/aquila_xenoarch_activator_pool/Run()
	var/list/expected = list("Sturdy", "Timed", "Pitched", "Weighted", "Flammable", "Cold", "Cell", "Radioactive", "Gaseous", "Microwave", "Edible", "Edible Δ", "Observational")
	var/list/found = list()
	for(var/datum/xenoartifact_trait/trait as anything in SSxenoarchaeology.xenoa_all_traits)
		if(ispath(trait, /datum/xenoartifact_trait/activator))
			found += initial(trait.label_name)
	for(var/label in list("Greedy", "Greedy Δ", "Signal", "Hungry", "Hungry Δ"))
		TEST_ASSERT(!(label in found), "Usunięty aktywator [label] dalej się losuje")
	for(var/label in expected)
		TEST_ASSERT(label in found, "Brak aktywatora [label] w puli")
	TEST_ASSERT(length(found) == length(expected), "Pula aktywatorów ma [length(found)] pozycji zamiast [length(expected)]: [jointext(found, ", ")]")

/// AQUILA - nauka PR A: w zamkniętym kontenerze anomalii artefakt nie działa, po otwarciu działa
/datum/unit_test/aquila_xenoarch_container

/datum/unit_test/aquila_xenoarch_container/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/obj/structure/closet/crate/xenoartifact_container/crate = allocate(/obj/structure/closet/crate/xenoartifact_container, origin)
	var/obj/item/artifact = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/activator/sturdy, /datum/xenoartifact_trait/major/freezing))
	var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
	artifact.forceMove(crate)
	TEST_ASSERT(!crate.opened, "Kontener anomalii nie jest zamknięty")
	artifact_component.trigger()
	TEST_ASSERT(!artifact_component.use_cooldown_timer, "Artefakt w zamkniętym kontenerze się aktywował")
	TEST_ASSERT(artifact_component.apply_stimulus(XENOA_STIMULUS_IMPACT) == XENOA_STIMULUS_RESULT_BLOCKED, "Bodziec doszedł do artefaktu w kontenerze")
	crate.open()
	TEST_ASSERT(artifact.loc == origin, "Otwarty kontener nie wypuścił artefaktu")
	artifact_component.trigger()
	TEST_ASSERT(artifact_component.use_cooldown_timer, "Artefakt po wyjęciu z kontenera się nie aktywował")

/// AQUILA - nauka PR A: analizator podaje rodzinę efektu i usterki, ale nie zdradza aktywatora
/datum/unit_test/aquila_xenoarch_analyzer

/datum/unit_test/aquila_xenoarch_analyzer/Run()
	var/obj/item/artifact = aquila_xenoa_test_artifact(src, run_loc_floor_bottom_left, list(/datum/xenoartifact_trait/activator/sturdy, /datum/xenoartifact_trait/major/emp, /datum/xenoartifact_trait/malfunction/vomit))
	var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
	var/report = xenoa_analysis_report(artifact, artifact_component)
	TEST_ASSERT(findtext(report, XENOA_FAMILY_ELECTROMAGNETIC), "Raport nie podaje rodziny efektu: [report]")
	TEST_ASSERT(findtext(report, "obszar"), "Raport nie podaje, że EMP działa obszarowo: [report]")
	TEST_ASSERT(findtext(report, "<b>Usterki:</b> 1"), "Raport nie podaje liczby usterek: [report]")
	TEST_ASSERT(!findtext(report, "Sturdy"), "Raport zdradza aktywator: [report]")

/// AQUILA - nauka PR A: HEV z włączoną ochroną blokuje dotyk artefaktu, po wyłączeniu przełącznikiem już nie
/datum/unit_test/aquila_xenoarch_hev

/datum/unit_test/aquila_xenoarch_hev/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/carbon/human/scientist = allocate(/mob/living/carbon/human, origin)
	var/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/science/suit = allocate(/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/science, origin)
	scientist.equip_to_slot(suit, ITEM_SLOT_OCLOTHING)
	TEST_ASSERT(scientist.wear_suit == suit, "Nie udało się założyć HEV naukowca")
	var/obj/item/artifact = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/activator/sturdy, /datum/xenoartifact_trait/major/freezing))
	var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
	var/datum/xenoartifact_trait/activator/sturdy/sturdy = locate() in artifact_component.traits_catagories[TRAIT_PRIORITY_ACTIVATOR]
	TEST_ASSERT(!sturdy.trigger_artifact(scientist, XENOA_ACTIVATION_TOUCH), "HEV z włączoną ochroną nie zablokował dotyku")
	TEST_ASSERT(!artifact_component.use_cooldown_timer, "Artefakt aktywował się mimo ochrony HEV")
	suit.toggle_artifact_protection(scientist)
	TEST_ASSERT(sturdy.trigger_artifact(scientist, XENOA_ACTIVATION_TOUCH), "HEV z wyłączoną ochroną dalej blokuje dotyk")
	TEST_ASSERT(artifact_component.use_cooldown_timer, "Artefakt nie aktywował się po wyłączeniu ochrony")

#undef TEST_ASSERT
#undef TEST_ASSERT_NOTNULL

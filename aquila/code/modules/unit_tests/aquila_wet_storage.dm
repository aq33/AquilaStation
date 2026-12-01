/// AQUILA - mokry magazyn (aquila/code/modules/munitions/wet_storage.dm): rzut worka prochu go nie odpala, polany wodą worek
/// nie zapala się od ognia i gasi przegrzewanie, mokry proch daje w dziale połowę mocy, stojak z wodą moczy zawartość,
/// przyjmuje wodę z pojemnika i zużywa ją przy wybuchu obok.
/datum/unit_test/aquila_wet_storage

/datum/unit_test/aquila_wet_storage/proc/dummy_bag()
	var/obj/item/powder_bag/bag = allocate(/obj/item/powder_bag)
	qdel(bag.GetComponent(/datum/component/volatile))
	// niestabilność 10 daje 100% szans w każdym losowaniu
	return bag.AddComponent(/datum/component/volatile/aquila_test_dummy, 10, TRUE)

/// Polewa przedmiot wodą prawdziwą reakcją odczynnika, jak gaśnica albo zlewka
/datum/unit_test/aquila_wet_storage/proc/splash_water(atom/target)
	var/obj/item/reagent_containers/glass/beaker/beaker = allocate(/obj/item/reagent_containers/glass/beaker)
	beaker.reagents.add_reagent(/datum/reagent/water, 10)
	beaker.reagents.reaction(target, TOUCH)

/datum/unit_test/aquila_wet_storage/Run()
	var/old_window = GLOB.aquila_cookoff_chain_window_start
	var/old_count = GLOB.aquila_cookoff_chain_count
	var/fail = check_throw() || check_soak() || check_powder() || check_packer() || check_rack()
	GLOB.aquila_cookoff_chain_window_start = old_window
	GLOB.aquila_cookoff_chain_count = old_count
	if(fail)
		return Fail(fail)

/datum/unit_test/aquila_wet_storage/proc/stop_timer(datum/component/volatile/volatile)
	if(volatile.cookoff_timer)
		deltimer(volatile.cookoff_timer)
		volatile.cookoff_timer = null

/datum/unit_test/aquila_wet_storage/proc/check_throw()
	var/obj/item/powder_bag/bag = allocate(/obj/item/powder_bag)
	var/datum/component/volatile/volatile = bag.GetComponent(/datum/component/volatile)
	if(volatile.throw_sensitive)
		return "Worek prochu dalej reaguje na rzut"
	// bez danych rzutu, jak upadek z piętra: to samo losowanie co rzut przez gracza
	for(var/i in 1 to 50)
		volatile.last_throw_tick = -1
		volatile.on_throw_impact(bag, run_loc_floor_top_right, null)
	if(volatile.cooking_off)
		stop_timer(volatile)
		return "Rzucony worek prochu zaczął się przegrzewać"

/datum/unit_test/aquila_wet_storage/proc/check_soak()
	// polany wodą: ogień nie zapala
	var/datum/component/volatile/aquila_test_dummy/wet = dummy_bag()
	var/obj/item/powder_bag/bag = wet.parent
	// samo gaszenie (ręką w rękawicach, mroźny dym) nie moczy
	bag.extinguish()
	if(wet.aquila_is_wet())
		return "Worek prochu zmókł od extinguish() bez wody"
	splash_water(bag)
	if(!wet.aquila_is_wet())
		return "Worek prochu po polaniu wodą nie jest mokry"
	var/wet_before = wet.wet_until
	bag.fire_act(T0C + 300, 100)
	if(wet.cooking_off)
		stop_timer(wet)
		return "Mokry worek prochu zaczął się przegrzewać w ogniu"
	if(wet.wet_until >= wet_before)
		return "Ogień nie suszy mokrego worka"
	// przegrzewanie od ognia gaśnie po polaniu wodą
	var/datum/component/volatile/aquila_test_dummy/hot = dummy_bag()
	var/obj/item/powder_bag/hot_bag = hot.parent
	hot_bag.fire_act(T0C + 300, 100)
	if(!hot.cooking_off)
		return "Suchy worek prochu w ogniu nie zaczął odliczania"
	splash_water(hot_bag)
	if(hot.cooking_off || hot.cookoff_timer)
		stop_timer(hot)
		return "Polanie wodą nie przerwało przegrzewania od ognia"
	if(hot.detonated)
		return "Polany wodą worek wybuchł"

/datum/unit_test/aquila_wet_storage/proc/check_powder()
	var/obj/machinery/deck_turret/payload_gate/gate = allocate(/obj/machinery/deck_turret/payload_gate)
	var/obj/machinery/deck_turret/powder_gate/powder = allocate(/obj/machinery/deck_turret/powder_gate)
	gate.shell = allocate(/obj/item/ship_weapon/ammunition/naval_artillery)
	var/obj/item/powder_bag/dry = allocate(/obj/item/powder_bag)
	dry.forceMove(powder)
	powder.bag = dry
	gate.chamber(powder)
	if(gate.calculated_power != dry.power)
		return "Suchy worek dał moc [gate.calculated_power] zamiast [dry.power]"
	var/obj/item/powder_bag/wet = allocate(/obj/item/powder_bag)
	splash_water(wet)
	wet.forceMove(powder)
	powder.bag = wet
	gate.calculated_power = 0
	gate.chamber(powder)
	if(gate.calculated_power != wet.power * 0.5)
		return "Mokry worek dał moc [gate.calculated_power] zamiast [wet.power * 0.5]"

/datum/unit_test/aquila_wet_storage/proc/check_packer()
	var/obj/machinery/broadside_shell_packer/packer = allocate(/obj/machinery/broadside_shell_packer)
	var/obj/item/powder_bag/wet = allocate(/obj/item/powder_bag)
	splash_water(wet)
	if(packer.load(wet))
		return "Pakowarka burtówek przyjęła mokry worek prochu"
	var/obj/item/powder_bag/dry = allocate(/obj/item/powder_bag)
	if(!packer.load(dry))
		return "Pakowarka burtówek nie przyjęła suchego worka prochu"

/datum/unit_test/aquila_wet_storage/proc/check_rack()
	var/obj/machinery/ammo_sorter/rack = allocate(/obj/machinery/ammo_sorter)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/datum/component/volatile/aquila_test_dummy/stored = dummy_bag()
	var/obj/item/powder_bag/stored_bag = stored.parent
	rack.load(stored_bag, force = TRUE)
	if(stored.aquila_is_wet())
		return "Worek w suchym stojaku jest mokry"
	var/obj/item/reagent_containers/glass/beaker/large/beaker = allocate(/obj/item/reagent_containers/glass/beaker/large)
	beaker.reagents.add_reagent(/datum/reagent/water, 60)
	rack.aquila_fill_water(beaker, user)
	if(rack.aq_water != 60 || beaker.reagents.has_reagent(/datum/reagent/water))
		return "Stojak przyjął [rack.aq_water] j. wody z 60, w zlewce zostało [beaker.reagents.get_reagent_amount(/datum/reagent/water)]"
	if(!stored.aquila_is_wet())
		return "Worek w stojaku z wodą nie jest mokry"
	// z zamkniętego pojemnika (pigułka) wody się nie przeleje
	var/obj/item/reagent_containers/pill/pill = allocate(/obj/item/reagent_containers/pill)
	pill.reagents.add_reagent(/datum/reagent/water, 10)
	rack.attackby(pill, user)
	if(rack.aq_water != 60 || !pill.reagents.has_reagent(/datum/reagent/water))
		return "Stojak przyjął wodę z zamkniętej pigułki (woda w stojaku [rack.aq_water])"
	// wybuch obok zużywa wodę, a osłonięta zawartość wraca na listę stojaka
	GLOB.aquila_cookoff_chain_window_start = world.time
	GLOB.aquila_cookoff_chain_count = 1000 // bez prawdziwych wybuchów łańcuchowych
	rack.ex_act(EXPLODE_LIGHT)
	if(rack.aq_water >= 60)
		return "Wybuch obok nie zużył wody ze stojaka"
	if(!QDELETED(stored_bag) && stored_bag.loc == rack && !(stored_bag in rack.loaded))
		return "Osłonięty worek wypadł z listy zawartości stojaka"
	stop_timer(stored)

	// przy ostatnich 15 j. wody nieosłonięta zawartość jest jeszcze mokra w chwili wybuchu
	var/obj/machinery/ammo_sorter/last_water = allocate(/obj/machinery/ammo_sorter)
	var/obj/item/powder_bag/probe_bag = allocate(/obj/item/powder_bag)
	qdel(probe_bag.GetComponent(/datum/component/volatile))
	var/datum/component/volatile/aquila_test_dummy/wet_probe/probe = probe_bag.AddComponent(/datum/component/volatile/aquila_test_dummy/wet_probe, 10, TRUE)
	last_water.load(probe_bag, force = TRUE)
	for(var/i in 1 to 30)
		last_water.aq_water = 15
		last_water.obj_integrity = last_water.max_integrity // kilka lekkich wybuchów rozbiłoby stojak razem z workiem
		last_water.ex_act(EXPLODE_LIGHT)
		if(probe.blast_checked || QDELETED(last_water))
			break
	if(!probe.blast_checked)
		return "Wybuch obok stojaka w 30 próbach nie dotarł do nieosłoniętego worka"
	if(!probe.wet_during_blast)
		return "Przy ostatnich 15 j. wody worek był suchy w chwili wybuchu (woda zużyta przed wybuchem)"
	stop_timer(probe)

	// worek grzany ogniem, włożony do stojaka z wodą, stygnie po odliczaniu zamiast wybuchnąć
	var/datum/component/volatile/aquila_test_dummy/heated = dummy_bag()
	var/obj/item/powder_bag/heated_bag = heated.parent
	heated_bag.fire_act(T0C + 300, 100)
	if(!heated.cooking_off)
		return "Suchy worek w ogniu nie zaczął odliczania"
	stop_timer(heated)
	var/obj/machinery/ammo_sorter/wet_rack = allocate(/obj/machinery/ammo_sorter)
	wet_rack.aq_water = 50
	wet_rack.load(heated_bag, force = TRUE)
	heated.last_heat_time = world.time // wciąż „grzany”: bez wody by wybuchł
	heated.finish_cookoff()
	if(heated.detonated || heated.cooking_off)
		return "Grzany worek w stojaku z wodą wybuchł albo dalej odlicza"

/// Zapisuje, czy worek był mokry, gdy dotarła do niego fala wybuchu
/datum/component/volatile/aquila_test_dummy/wet_probe
	var/blast_checked = FALSE
	var/wet_during_blast = FALSE

/datum/component/volatile/aquila_test_dummy/wet_probe/on_ex_act(datum/source, severity, target)
	blast_checked = TRUE
	wet_during_blast = aquila_is_wet()
	return ..()

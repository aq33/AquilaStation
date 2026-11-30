// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }


/// AQUILA - przylot z mapy: każdy szablon statku się wczytuje, statek pojawia się na overmapie przy okręcie graczy,
/// a podana załoga stoi w jego wnętrzu, które ma ster, paliwo i wyjście przez śluzę
/datum/unit_test/antag_arrival

/datum/unit_test/antag_arrival/Run()
	var/obj/structure/overmap/host = SSstar_system.find_main_overmap()
	TEST_ASSERT(host?.current_system, "No main ship in a star system to arrive at")
	for(var/template_type in subtypesof(/datum/map_template/shuttle/antag_arrival))
		var/mob/living/carbon/human/crewman = allocate(/mob/living/carbon/human)
		var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/craft = antag_arrival_launch(template_type, list(crewman.mind || crewman), host)
		TEST_ASSERT(istype(craft), "[template_type] didn't arrive")
		var/failure = check_craft(craft, host, crewman, template_type)
		crewman.forceMove(run_loc_floor_bottom_left)
		qdel(craft)
		if(failure)
			return Fail(failure)

/// Opis porażki albo null
/datum/unit_test/antag_arrival/proc/check_craft(obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/craft, obj/structure/overmap/host, mob/living/carbon/human/crewman, template_type)
	var/datum/map_template/shuttle/antag_arrival/template = template_type
	if(craft.name != initial(template.craft_name))
		return "[template_type]: the craft is called [craft.name]"
	if(craft.shuttle_docked_at || craft.invisibility)
		return "[template_type]: the craft is still hidden in its parking spot"
	if(craft.z != host.z || craft.current_system != host.current_system)
		return "[template_type]: the craft isn't in the host ship's system"
	if(get_dist(craft, host) < 10)
		return "[template_type]: the craft appeared right on top of the host ship ([get_dist(craft, host)] tiles)"
	if(!(craft in host.current_system.system_contents))
		return "[template_type]: the craft isn't listed in the system (DRADIS wouldn't see it)"
	var/area/crew_area = get_area(crewman)
	if(!istype(crew_area, /area/shuttle/sabre/arrival) || !craft.shuttle_port.shuttle_areas[crew_area])
		return "[template_type]: the crew isn't inside the craft ([crew_area])"
	if(crewman.get_overmap() != craft)
		return "[template_type]: the crew belongs to [crewman.get_overmap()] instead of the craft"
	if(!length(craft.shuttle_exit_turfs()))
		return "[template_type]: the craft has no airlock to leave through"
	if(craft.get_fuel() <= 0)
		return "[template_type]: the craft has no fuel"
	var/obj/machinery/computer/ship/helm/console/dropship/sabre/arrival/helm
	for(var/turf/T as anything in craft.shuttle_port.return_turfs())
		helm = locate() in T
		if(helm)
			break
	if(!helm)
		return "[template_type]: the craft has no helm"
	if(helm.has_overmap() != craft)
		return "[template_type]: the helm controls [helm.has_overmap()] instead of the craft"

#undef TEST_ASSERT

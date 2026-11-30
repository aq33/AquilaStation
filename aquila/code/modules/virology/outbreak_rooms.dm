// AQUILA - skażone pomieszczenia z plamami i dryfującymi chmurami patogenów (wspólny mechanizm eventów epidemii)

/// Znajduje niezajęte pomieszczenie na statku i skaża je plamami krwi/wymiocin oraz chmurami patogenów
/proc/aquila_contaminate_random_room(datum/disease/chosen_disease, stain_count = 7, spawn_clouds = TRUE)
	if(!istype(chosen_disease))
		return list("area" = null, "stains" = list(), "clouds" = list())

	var/static/list/excluded_areas = typecacheof(list(
		/area/shuttle,
		/area/crew_quarters,
		/area/holodeck,
		/area/construction,
		/area/engine,
		/area/maintenance,
		/area/medical,
		/area/science/test_area,
		/area/solar,
	))

	var/list/area_types = GLOB.the_station_areas.Copy()
	var/area/target_area
	var/list/target_turfs

	for(var/i in 1 to 14)
		if(!length(area_types))
			break
		var/area_type = pick_n_take(area_types)
		if(excluded_areas[area_type])
			continue
		var/area/candidate = GLOB.areas_by_type[area_type]
		if(!candidate || aquila_hex_area_occupied(candidate))
			continue
		var/list/turfs = list()
		for(var/turf/open/floor/floor in get_area_turfs(area_type))
			if(is_station_level(floor.z) && !is_blocked_turf(floor))
				turfs += floor
		if(!length(turfs))
			continue
		target_area = candidate
		target_turfs = turfs
		break

	if(!target_area)
		return list("area" = null, "stains" = list(), "clouds" = list())

	var/list/created_stains = list()
	var/list/created_clouds = list()
	var/list/turf_pool = target_turfs.Copy()
	for(var/i in 1 to stain_count)
		if(!length(turf_pool))
			break
		var/turf/stain_turf = pick_n_take(turf_pool)
		var/stain_type = prob(45) ? /obj/effect/decal/cleanable/blood : /obj/effect/decal/cleanable/vomit
		var/obj/effect/decal/cleanable/stain = new stain_type(stain_turf)
		if(QDELETED(stain))
			stain = locate(stain_type) in stain_turf
			if(!stain)
				continue
		stain.AddComponent(/datum/component/infective, list(chosen_disease))
		created_stains += stain
		if(spawn_clouds && i <= 3)
			var/obj/effect/pathogen_cloud/cloud = aquila_spawn_pathogen_cloud(stain_turf, list(chosen_disease), 75)
			if(cloud)
				created_clouds += cloud

	return list("area" = target_area, "stains" = created_stains, "clouds" = created_clouds)

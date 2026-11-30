// AQUILA - Skażone pomieszczenie: w pustym pomieszczeniu okrętu pojawiają się plamy krwi i wymiocin zarażające przeziębieniem albo grypą (port z CHOMPStation2 modular_chomp/code/modules/event/infectedroom.dm)
// As in CHOMP: up to 10 tries to find an unoccupied ship area (crew quarters, medbay, maintenance, holodeck, engine
// rooms, construction and shuttles excluded), 5-10 contaminated decals on its free floors and a level 7 biohazard
// warning naming the area 1-5 minutes later (CHOMP waits up to 50 minutes). CHOMP uses the virus of its outbreak event
// and also spawns macrophage mobs; we have neither, so the decals carry a mild, curable disease (common cold or flu,
// both cured with spaceacillin) through the infective component and there are only blood and vomit stains. Cleaning
// a stain removes the infection.

/datum/round_event_control/aquila_hex_disease_outbreak_floor
	name = "Skażone pomieszczenie"
	typepath = /datum/round_event/aquila_hex_disease_outbreak_floor
	weight = 10
	min_players = 5
	max_occurrences = 2
	earliest_start = 20 MINUTES

/datum/round_event/aquila_hex_disease_outbreak_floor
	fakeable = FALSE
	startWhen = 1
	/// Contaminated area
	var/area/target_area
	/// The disease the stains carry
	var/datum/disease/chosen_disease
	/// How many stains were left
	var/stains = 0

/datum/round_event/aquila_hex_disease_outbreak_floor/setup()
	announceWhen = rand(30, 150)
	endWhen = announceWhen
	var/disease_type = pick(/datum/disease/cold, /datum/disease/flu)
	chosen_disease = new disease_type()

/datum/round_event/aquila_hex_disease_outbreak_floor/Destroy()
	chosen_disease = null // the stains keep their own reference
	return ..()

/datum/round_event/aquila_hex_disease_outbreak_floor/start()
	var/list/res = aquila_contaminate_random_room(chosen_disease, rand(5, 10), TRUE)
	target_area = res["area"]
	stains = length(res["stains"])
	if(!target_area)
		log_game("Infected Room: no unoccupied ship area with free floors, cancelling the event.")
		return kill()
	log_game("Infected Room: [stains] stain(s) with [chosen_disease.name] in [target_area].")
	message_admins("Skażone pomieszczenie: [stains] plam z chorobą [chosen_disease.name] w [target_area.name].")

/// Leaves up to count infective stains on the turfs. Returns the stains
/datum/round_event/aquila_hex_disease_outbreak_floor/proc/contaminate(list/turfs, count)
	. = list()
	turfs = turfs.Copy()
	for(var/i in 1 to count)
		if(!length(turfs))
			break
		var/turf/stain_turf = pick_n_take(turfs)
		var/stain_type = prob(40) ? /obj/effect/decal/cleanable/blood : /obj/effect/decal/cleanable/vomit
		var/obj/effect/decal/cleanable/stain = new stain_type(stain_turf)
		if(QDELETED(stain)) // merged into a stain already there
			stain = locate(stain_type) in stain_turf
			if(!stain)
				continue
		stain.AddComponent(/datum/component/infective, list(chosen_disease))
		. += stain
		stains++

/datum/round_event/aquila_hex_disease_outbreak_floor/announce(fake)
	if(!target_area && !fake)
		return
	var/area_name = target_area ? target_area.name : get_area_name(GLOB.areas_by_type[pick(GLOB.the_station_areas)])
	priority_announce("Potwierdzono zagrożenie biologiczne 7. stopnia na pokładzie okrętu. Źródło skażenia: [area_name]. Cała załoga ma opanować ognisko choroby.", "Skażenie biologiczne: [area_name]", ANNOUNCER_OUTBREAK7)

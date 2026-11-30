// AQUILA - dryfujące chmury patogenów z goglami widzenia patogenów (port inspirowany /vg/ i MonkeStation 2.0)

GLOBAL_LIST_EMPTY(aquila_pathogen_clouds)

#define AQUILA_MAX_PATHOGEN_CLOUDS 90
#define AQUILA_CLOUD_DRIFT_INTERVAL (4 SECONDS)

/// Fizyczna, niewidoczna gołym okiem chmura aerozolu niosąca choroby po korytarzach i łącząca szczepy w powietrzu
/obj/effect/pathogen_cloud
	name = "chmura patogenów"
	desc = "Zagęszczona chmura mikroorganizmów unosząca się w powietrzu."
	icon = 'icons/effects/effects.dmi'
	icon_state = "smoke"
	color = "#77ff88"
	alpha = 140
	anchored = TRUE
	layer = ABOVE_MOB_LAYER
	invisibility = INVISIBILITY_PATHOGEN_CLOUD
	mouse_opacity = MOUSE_OPACITY_ICON
	/// Lista nieszkodliwie skopiowanych obiektów /datum/disease
	var/list/datum/disease/diseases = list()
	/// Aktualna gęstość chmury (0..120), po spadku do 0 zanika
	var/strength = 80
	/// Znacznik czasu kolejnego dryfu na sąsiedni kafel
	var/next_drift_time = 0

/obj/effect/pathogen_cloud/Initialize(mapload, list/initial_diseases, init_strength = 80)
	. = ..()
	strength = clamp(init_strength, 10, 120)
	next_drift_time = world.time + AQUILA_CLOUD_DRIFT_INTERVAL
	if(length(initial_diseases))
		add_diseases(initial_diseases)
	if(!length(diseases))
		return INITIALIZE_HINT_QDEL
	GLOB.aquila_pathogen_clouds += src
	RegisterSignal(src, COMSIG_COMPONENT_CLEAN_ACT, PROC_REF(on_cleaned))
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
		COMSIG_COMPONENT_CLEAN_ACT = PROC_REF(on_cleaned),
	)
	AddElement(/datum/element/connect_loc, loc_connections)
	update_appearance_from_strains()
	START_PROCESSING(SSobj, src)

/obj/effect/pathogen_cloud/Destroy()
	STOP_PROCESSING(SSobj, src)
	GLOB.aquila_pathogen_clouds -= src
	QDEL_LIST(diseases)
	return ..()

/obj/effect/pathogen_cloud/examine(mob/user)
	. = ..()
	if(!HAS_TRAIT(user, TRAIT_PATHOGEN_VISION) && !isobserver(user))
		return
	var/list/strain_names = list()
	for(var/datum/disease/D as anything in diseases)
		strain_names += D.name
	. += "<span class='notice'>Gęstość aerozolu: <b>[round(strength)]%</b>. Wykryte szczepy ([length(diseases)]): [english_list(strain_names)].</span>"

/obj/effect/pathogen_cloud/proc/on_cleaned(datum/source, clean_strength)
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/pathogen_cloud/proc/on_entered(datum/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(isliving(arrived))
		expose_mob(arrived)

/obj/effect/pathogen_cloud/proc/update_appearance_from_strains()
	alpha = clamp(round(strength * 1.4), 35, 190)
	if(length(diseases) > 1)
		color = "#c8ff55"
	else if(length(diseases))
		var/datum/disease/first = diseases[1]
		if(first.danger == DISEASE_BIOHAZARD || first.danger == DISEASE_PANDEMIC || first.danger == DISEASE_DANGEROUS)
			color = "#ff6677"
		else if(first.danger == DISEASE_BENEFICIAL || first.danger == DISEASE_POSITIVE)
			color = "#66e0ff"
		else
			color = "#77ff88"

/// Dodaje nowe szczepy do chmury i próbuje zrekombinować zmienne wirusy zaawansowane
/obj/effect/pathogen_cloud/proc/add_diseases(list/incoming)
	var/added_any = FALSE
	var/list/datum/disease/advance/to_mix = list()
	for(var/datum/disease/advance/existing_adv in diseases)
		if(existing_adv.mutable)
			to_mix += existing_adv

	for(var/datum/disease/D in incoming)
		if(!istype(D) || (D.spread_flags & (DISEASE_SPREAD_NON_CONTAGIOUS | DISEASE_SPREAD_FALTERED)))
			continue
		var/duplicate = FALSE
		for(var/datum/disease/own in diseases)
			if(own.IsSame(D))
				duplicate = TRUE
				break
		if(!duplicate && length(diseases) < 4)
			var/datum/disease/copy_d = D.Copy()
			diseases += copy_d
			added_any = TRUE
			if(istype(copy_d, /datum/disease/advance))
				var/datum/disease/advance/adv = copy_d
				if(adv.mutable)
					to_mix += adv

	if(length(to_mix) >= 2)
		var/datum/disease/advance/mixed = Advance_Mix(to_mix)
		if(istype(mixed))
			var/already_present = FALSE
			for(var/datum/disease/own in diseases)
				if(own.IsSame(mixed))
					already_present = TRUE
					break
			if(!already_present)
				if(length(diseases) >= 4)
					var/datum/disease/removed = diseases[1]
					diseases -= removed
					qdel(removed)
				diseases += mixed
				added_any = TRUE
			else
				qdel(mixed)

	if(added_any)
		update_appearance_from_strains()
	return added_any

/// Łączy dwie spotykające się chmury w powietrzu i próbuje zrekombinować ich szczepy
/obj/effect/pathogen_cloud/proc/absorb_cloud(obj/effect/pathogen_cloud/other)
	if(!istype(other) || other == src || QDELETED(other))
		return FALSE
	add_diseases(other.diseases)
	strength = clamp(strength + round(other.strength * 0.5), 15, 120)
	update_appearance_from_strains()
	qdel(other)
	return TRUE

/// Próbuje zakazić żywy cel przebywający wewnątrz chmury patogenów
/obj/effect/pathogen_cloud/proc/expose_mob(mob/living/target)
	if(QDELETED(target) || target.stat == DEAD)
		return
	for(var/datum/disease/D as anything in diseases)
		if(prob(clamp(round(strength * 0.5), 10, 60)))
			target.AirborneContractDisease(D, TRUE)

/obj/effect/pathogen_cloud/process(delta_time)
	var/turf/T = get_turf(src)
	if(!T)
		qdel(src)
		return
	var/decay = isspaceturf(T) ? 25 : 4
	strength -= max(1, round(decay * delta_time * 0.5))
	if(strength <= 0 || !length(diseases))
		qdel(src)
		return

	for(var/mob/living/carbon/C in T)
		expose_mob(C)

	if(world.time >= next_drift_time)
		next_drift_time = world.time + AQUILA_CLOUD_DRIFT_INTERVAL
		drift_step(T)

	update_appearance_from_strains()

/obj/effect/pathogen_cloud/proc/drift_step(turf/origin_turf)
	var/list/candidates = list()
	for(var/dir in GLOB.cardinals)
		var/turf/next_turf = get_step(origin_turf, dir)
		if(isopenturf(next_turf) && TURFS_CAN_SHARE(origin_turf, next_turf))
			candidates += next_turf
	if(!length(candidates))
		return
	var/turf/chosen = pick(candidates)
	forceMove(chosen)
	for(var/obj/effect/pathogen_cloud/other in chosen)
		if(other != src && !QDELETED(other))
			absorb_cloud(other)
			break

/// Tworzy lub wzmacnia istniejącą chmurę patogenów na wskazanym kafelku
/proc/aquila_spawn_pathogen_cloud(turf/T, list/diseases, strength = 70)
	if(!istype(T) || !length(diseases))
		return null
	var/list/payload = islist(diseases) ? diseases : list(diseases)
	var/obj/effect/pathogen_cloud/existing = locate(/obj/effect/pathogen_cloud) in T
	if(existing && !QDELETED(existing))
		existing.add_diseases(payload)
		existing.strength = clamp(existing.strength + round(strength * 0.4), 15, 120)
		existing.update_appearance_from_strains()
		return existing
	if(length(GLOB.aquila_pathogen_clouds) >= AQUILA_MAX_PATHOGEN_CLOUDS)
		var/obj/effect/pathogen_cloud/oldest = GLOB.aquila_pathogen_clouds[1]
		if(oldest)
			qdel(oldest)
	return new /obj/effect/pathogen_cloud(T, payload, strength)

#undef AQUILA_MAX_PATHOGEN_CLOUDS
#undef AQUILA_CLOUD_DRIFT_INTERVAL

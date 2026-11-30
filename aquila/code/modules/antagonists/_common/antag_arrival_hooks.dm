// AQUILA - kto przylatuje z mapy (aquila/code/modules/overmap/antag_arrival.dm). Decyzja użytkownika: najemnicy (operatorzy
// nuklearni), ninja i czarodziej, statki tylko tam, gdzie oryginał (Baystation12) ma gotowy statek. Czarodziej ma w
// oryginale tylko stację, więc zostaje przy swoim wejściu. Gdy przylot się nie uda, wszyscy zostają tam, gdzie wchodzili
// do gry do tej pory (baza Syndykatu, punkt karpi).

/// Ile drużyna siedzi w bazie przed wylotem: czas na uzbrojenie i na deklarację wojny (ta działa tylko w bazie,
/// a jej okno to 5 minut od startu rundy, CHALLENGE_TIME_LIMIT w nuclear_challenge.dm)
#define NUKEOP_ARRIVAL_DELAY (5 MINUTES)

/datum/team/nuclear
	/// Czy drużyna ma już zaplanowany przylot z mapy
	var/arrival_scheduled = FALSE
	/// Prom najemników, którym drużyna przyleciała
	var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/arrival_craft

/// Najemnicy trafiają najpierw do bazy (zapasowe wejście), a po NUKEOP_ARRIVAL_DELAY cała drużyna z bazy przechodzi na prom
/datum/team/nuclear/proc/schedule_arrival()
	if(arrival_scheduled)
		return
	arrival_scheduled = TRUE
	addtimer(CALLBACK(src, PROC_REF(launch_arrival)), NUKEOP_ARRIVAL_DELAY)

/datum/team/nuclear/proc/launch_arrival()
	set waitfor = FALSE
	var/list/crew = list()
	for(var/datum/mind/member as anything in members)
		var/mob/living/M = member.current
		if(istype(M) && M.stat != DEAD && M.onSyndieBase())
			crew += M
	if(!length(crew))
		return
	arrival_craft = antag_arrival_launch(/datum/map_template/shuttle/antag_arrival/mercenary, crew)
	if(!arrival_craft)
		return
	// Bomba drużyny leci z nimi, o ile jeszcze stoi w bazie
	if(istype(tracked_nuke, /obj/machinery/nuclearbomb/syndicate) && tracked_nuke.onSyndieBase())
		for(var/turf/T as anything in shuttle_hull_turfs(arrival_craft.shuttle_port))
			if(locate(/obj/effect/landmark/antag_arrival_cargo) in T)
				tracked_nuke.forceMove(T)
				break

/datum/antagonist/nukeop/move_to_spawnpoint()
	. = ..()
	nuke_team?.schedule_arrival()

/datum/antagonist/nukeop/leader/move_to_spawnpoint()
	. = ..()
	nuke_team?.schedule_arrival()

/// Ninja z eventu przylatuje własnym promem; spawn_loc ustawiony przez admina zostaje bez zmian
/datum/round_event/ghost_role/ninja/spawn_role()
	var/admin_spawn_loc = spawn_loc
	. = ..()
	if(. != SUCCESSFUL_SPAWN || admin_spawn_loc)
		return
	for(var/mob/living/carbon/human/ninja in spawned_mobs)
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(antag_arrival_launch), /datum/map_template/shuttle/antag_arrival/ninja, list(ninja))

#undef NUKEOP_ARRIVAL_DELAY

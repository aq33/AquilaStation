// Event „Saperzy Syndykatu”: duchy zgłaszają się, gra wybiera od 2 do 4 saperów, a drużyna przylatuje Skipjackiem.
// Wypada tylko z puli antagonistów kafla „Pole minowe” na mapie hex (hex_terrain.dm), nie z losowych eventów.

/// Najmniej i najwięcej saperów w drużynie
#define SAPPER_TEAM_MIN 2
#define SAPPER_TEAM_MAX 4

/datum/round_event_control/sappers
	name = "Syndicate Sappers"
	typepath = /datum/round_event/sappers
	weight = 6
	max_occurrences = 1
	min_players = 15
	earliest_start = 20 MINUTES
	dynamic_should_hijack = TRUE
	gamemode_blacklist = list("nuclear")
	cannot_spawn_after_shuttlecall = TRUE

// Event nie dziedziczy po /datum/round_event/ghost_role, więc flagę ról dla duchów sprawdzamy sami
/datum/round_event_control/sappers/canSpawnEvent(players_amt, gamemode)
	if(!(GLOB.ghost_role_flags & GHOSTROLE_MIDROUND_EVENT))
		return FALSE
	return ..()

/datum/round_event/sappers/start()
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(spawn_sappers))

/proc/spawn_sappers()
	var/list/candidates = pollGhostCandidates("Czy chcesz dołączyć do drużyny saperów Syndykatu?", ROLE_OPERATIVE, /datum/role_preference/midround_ghost/sapper, 15 SECONDS)
	for(var/mob/dead/observer/ghost as anything in candidates)
		if(!ghost.client)
			candidates -= ghost
	if(length(candidates) < SAPPER_TEAM_MIN)
		message_admins("Saperzy: za mało chętnych ([length(candidates)] z [SAPPER_TEAM_MIN]). Ankieta trafia tylko do duchów z włączoną preferencją roli „Saper Syndykatu”.")
		return
	shuffle_inplace(candidates)
	var/datum/team/sappers/team = new
	var/list/mob/living/carbon/human/sappers = list()
	for(var/i in 1 to min(length(candidates), SAPPER_TEAM_MAX))
		// Dowódcą (ze znacznikiem strefy) jest pierwszy saper, którego udało się stworzyć
		var/mob/living/carbon/human/sapper = create_sapper(candidates[i], team, leader = !length(sappers))
		if(sapper)
			sappers += sapper
	if(!length(sappers))
		qdel(team)
		return
	team.arrive(sappers)
	message_admins("Saperzy: na okręt leci [length(sappers)] saperów Syndykatu.")
	log_game("SAPPERS: [length(sappers)] sappers sent to the ship")

/// Tworzy sapera z ducha: ciało, strój, imię i rola w drużynie
/proc/create_sapper(mob/dead/observer/ghost, datum/team/sappers/team, leader = FALSE)
	if(!ghost?.client)
		return
	var/mob/living/carbon/human/sapper = makeBody(ghost)
	if(!sapper)
		return
	if(!sapper.mind) // Duch rozłączył się po ankiecie: bez gracza nie zostawiamy pustego ciała
		qdel(sapper)
		return
	// makeBody stawia ciało w punkcie przylotu załogi; do startu Skipjacka saper czeka poza okrętem
	var/turf/staging = antag_arrival_staging_turf()
	if(staging)
		sapper.forceMove(staging)
	sapper.equipOutfit(leader ? /datum/outfit/syndicate/odst/sapper/leader : /datum/outfit/syndicate/odst/sapper)
	sapper.fully_replace_character_name(sapper.real_name, "[leader ? "Dowódca" : "Saper"] [pick(GLOB.last_names_male)]")
	sapper.mind.add_antag_datum(leader ? /datum/antagonist/sapper/leader : /datum/antagonist/sapper, team)
	log_game("[key_name(sapper)] became a syndicate sapper[leader ? " leader" : ""].")
	return sapper

#undef SAPPER_TEAM_MIN
#undef SAPPER_TEAM_MAX

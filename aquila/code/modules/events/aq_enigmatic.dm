// Event „Tajemniczy Pozaziemscy” (pomysł z vgstation-coders/vgstation13#22239): 2–3 duchy dostają ciała kosmitów,
// grupa losuje wspólną rolę (wroga albo pokojowa), a potem przylatuje obcą kapsułą (aq_enigmatic_arrival).
// Wypada tylko z puli antagonistów kafla „Mgławica” na mapie hex (hex_terrain.dm), nie z losowych eventów.

/// Najmniej i najwięcej kosmitów w grupie
#define AQ_ENIGMATIC_MIN 2
#define AQ_ENIGMATIC_MAX 3

/datum/round_event_control/aq_enigmatic
	name = "Enigmatic Extraterrestrials"
	typepath = /datum/round_event/aq_enigmatic
	weight = 3
	max_occurrences = 1
	min_players = 20
	earliest_start = 20 MINUTES
	dynamic_should_hijack = TRUE
	cannot_spawn_after_shuttlecall = TRUE

// Event nie dziedziczy po /datum/round_event/ghost_role, więc flagę ról dla duchów sprawdzamy sami (jak saperzy)
/datum/round_event_control/aq_enigmatic/canSpawnEvent(players_amt, gamemode)
	if(!(GLOB.ghost_role_flags & GHOSTROLE_MIDROUND_EVENT))
		return FALSE
	return ..()

/datum/round_event/aq_enigmatic/start()
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(spawn_aq_enigmatic))

/proc/spawn_aq_enigmatic()
	var/list/candidates = pollGhostCandidates("Czy chcesz zostać Tajemniczym Pozaziemskim?", ROLE_AQ_ENIGMATIC, /datum/role_preference/midround_ghost/aq_enigmatic, 15 SECONDS)
	for(var/mob/dead/observer/ghost as anything in candidates)
		if(!ghost.client)
			candidates -= ghost
	if(length(candidates) < AQ_ENIGMATIC_MIN)
		message_admins("Tajemniczy Pozaziemscy: za mało chętnych ([length(candidates)] z [AQ_ENIGMATIC_MIN]). Ankieta trafia tylko do duchów z włączoną preferencją roli „Tajemniczy Pozaziemski”.")
		return
	shuffle_inplace(candidates)
	var/datum/team/aq_enigmatic/team = new
	for(var/i in 1 to min(length(candidates), AQ_ENIGMATIC_MAX))
		create_aq_enigmatic(candidates[i], team)
	if(!length(team.members))
		qdel(team)
		return
	aq_enigmatic_arrival(team)

/// Tworzy kosmitę z ducha w poczekalni; na statek trafia dopiero z przylotem
/proc/create_aq_enigmatic(mob/dead/observer/ghost, datum/team/aq_enigmatic/team)
	var/turf/staging = aq_enigmatic_staging_turf()
	if(!staging || !ghost?.key || !ghost.client)
		return
	var/mob/living/carbon/human/alien = new(staging)
	alien.key = ghost.key
	if(!alien.mind) // Duch rozłączył się po ankiecie: bez gracza nie zostawiamy pustego ciała
		qdel(alien)
		return
	aq_enigmatic_transform(alien)
	alien.mind.special_role = ROLE_AQ_ENIGMATIC
	alien.mind.assigned_role = ROLE_AQ_ENIGMATIC
	alien.mind.add_antag_datum(/datum/antagonist/aq_enigmatic, team)
	message_admins("[ADMIN_LOOKUPFLW(alien)] zostaje Tajemniczym Pozaziemskim ([team.hostile ? "wrogim" : "pokojowym"]).")
	log_game("[key_name(alien)] was spawned as an Enigmatic Extraterrestrial ([team.hostile ? "hostile" : "peaceful"]).")
	return alien

#undef AQ_ENIGMATIC_MIN
#undef AQ_ENIGMATIC_MAX

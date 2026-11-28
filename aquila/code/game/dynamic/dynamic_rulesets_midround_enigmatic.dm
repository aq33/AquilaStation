// AQUILA - Tajemniczy Pozaziemscy w midroundzie dynamica (pomysł z vgstation-coders/vgstation13#22239)
// 2–3 duchy dostają ciała kosmitów, grupa losuje wspólną rolę (wroga albo pokojowa), a potem przylatuje (aq_enigmatic_arrival).

/datum/dynamic_ruleset/midround/from_ghosts/aq_enigmatic
	name = "Enigmatic Extraterrestrials"
	midround_ruleset_style = MIDROUND_RULESET_STYLE_LIGHT
	antag_datum = /datum/antagonist/aq_enigmatic
	role_preference = /datum/role_preference/midround_ghost/aq_enigmatic
	enemy_roles = list(
		JOB_NAME_CAPTAIN,
		JOB_NAME_DETECTIVE,
		JOB_NAME_HEADOFSECURITY,
		JOB_NAME_SECURITYOFFICER,
		JOB_NAME_WARDEN,
	)
	required_enemies = list(2,2,1,1,1,1,1,0,0,0)
	/// Do trzech kosmitów, ale wystarczy dwóch ochotników
	required_candidates = 3
	required_applicants = 2
	weight = 3
	cost = 6
	minimum_players = 20
	repeatable = FALSE
	/// Drużyna tworzona przy pierwszym kosmicie
	var/datum/team/aq_enigmatic/new_team

/datum/dynamic_ruleset/midround/from_ghosts/aq_enigmatic/ready(forced = FALSE)
	if(required_applicants > (length(dead_players) + length(list_observers)))
		return FALSE
	return ..()

/datum/dynamic_ruleset/midround/from_ghosts/aq_enigmatic/execute()
	new_team = null
	. = ..()
	if(. && new_team)
		aq_enigmatic_arrival(new_team)

/// Ciało powstaje w poczekalni, a na statek trafia dopiero z przylotem
/datum/dynamic_ruleset/midround/from_ghosts/aq_enigmatic/generate_ruleset_body(mob/applicant)
	var/mob/living/carbon/human/alien = new(aq_enigmatic_staging_turf())
	alien.key = applicant.key
	aq_enigmatic_transform(alien)
	return alien

/datum/dynamic_ruleset/midround/from_ghosts/aq_enigmatic/finish_setup(mob/new_character, index)
	if(!new_team)
		new_team = new
	new_character.mind.special_role = ROLE_AQ_ENIGMATIC
	new_character.mind.assigned_role = ROLE_AQ_ENIGMATIC
	new_character.mind.add_antag_datum(/datum/antagonist/aq_enigmatic, new_team)
	message_admins("[ADMIN_LOOKUPFLW(new_character)] zostaje Tajemniczym Pozaziemskim ([new_team.hostile ? "wrogim" : "pokojowym"]).")
	log_game("DYNAMIC: [key_name(new_character)] was spawned as an Enigmatic Extraterrestrial ([new_team.hostile ? "hostile" : "peaceful"]).")

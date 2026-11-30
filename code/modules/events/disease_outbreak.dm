/datum/round_event_control/disease_outbreak
	name = "Disease Outbreak"
	typepath = /datum/round_event/disease_outbreak
	max_occurrences = 1
	min_players = 10
	weight = 10
	earliest_start = 10 MINUTES

/datum/round_event/disease_outbreak
	announceWhen	= 15

	var/virus_type

	var/max_severity = 2
	/// Obszar skażony ogniskiem choroby (AQ EDIT)
	var/area/target_area

/datum/round_event/disease_outbreak/announce(fake)
	var/area_label = target_area ? " Ognisko zlokalizowano w: [target_area.name]." : "" // AQ EDIT
	priority_announce("Potwierdzony wybuch poziomu 7 zagrożenia biologicznego wirusem na pokładzie [station_name()].[area_label] Cały personel ma za zadanie opanować skażenie i zabezpieczyć pomieszczenie.", "Alarm pandemiczny", ANNOUNCER_OUTBREAK7)

/datum/round_event/disease_outbreak/setup()
	announceWhen = rand(15, 30)


// AQ EDIT START - epidemia skaża konkretne puste pomieszczenie plamami i chmurami patogenów zamiast infekować losowego gracza bezpośrednio
/datum/round_event/disease_outbreak/start()
	var/advanced_virus = TRUE
	var/dangerous_virus = FALSE
	max_severity = 3 + max(FLOOR((world.time - control.earliest_start)/3000, 1), 0)
	if(prob(0 + (2 * max_severity)))
		dangerous_virus = TRUE
	if(prob(15 + (5 * max_severity)))
		advanced_virus = FALSE

	if(!virus_type && !advanced_virus && dangerous_virus)
		virus_type = pick(
			/datum/disease/black_goo,
			/datum/disease/vastantes_carnes,
			/datum/disease/crab_cancer,
			/datum/disease/brainrot,
			/datum/disease/rhumba_beat,
			/datum/disease/gastrolosis,
			/datum/disease/wizarditis,
		)

	if(!virus_type && !advanced_virus)
		virus_type = pick(
			/datum/disease/covid19,
			/datum/disease/lycancoughy,
			/datum/disease/fake_gbs,
			/datum/disease/cold9,
			/datum/disease/magnitis,
			/datum/disease/pierrot_throat,
			/datum/disease/beesease,
		)

	var/datum/disease/D
	if(!advanced_virus && virus_type)
		D = new virus_type()
	else
		D = new /datum/disease/advance/random(max_severity, max_severity)

	var/list/res = aquila_contaminate_random_room(D, rand(6, 10), TRUE)
	target_area = res["area"]
	if(!target_area)
		qdel(D)
		return kill()

	if(istype(D, /datum/disease/advance))
		var/datum/disease/advance/A = D
		var/list/name_symptoms = list()
		for(var/datum/symptom/S in A.symptoms)
			name_symptoms += S.name
		message_admins("Event wywołuje skażenie pomieszczenia [target_area.name] zaawansowanym wirusem! Objawy: [english_list(name_symptoms)]")
		log_game("Disease outbreak contaminated [target_area.name] with advanced virus: [english_list(name_symptoms)]")
	else
		message_admins("Event wywołuje skażenie pomieszczenia [target_area.name] chorobą [D.name] ([D.type]).")
		log_game("Disease outbreak contaminated [target_area.name] with [D.name] ([D.type]).")
// AQ EDIT END

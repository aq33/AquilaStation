// Przylot z mapy (plan wybranych, etap C 10): prom najemników obok okrętu graczy

/datum/test_chamber_kit/pr_wybrane_przylot
	name = "Przylot z mapy: prom najemników"
	pr = "aq33/AquilaStation#WYBRANE"
	description = "Przenosi cię (trzeba być człowiekiem w komorze) do promu najemników, który pojawia się na overmapie niedaleko okrętu. \
	Sprawdź: prom widać na DRADIS-ie okrętu, przy stanowisku pilota da się nim sterować, paliwo jest w podgrzewaczach w ładowniach, \
	wlot w kadłub okrętu w trybie dokowania otwiera kamerę lądowania, a po lądowaniu śluza po prawej burcie wyprowadza na pokład. \
	Po starcie z kadłuba prom znów lata. Leżący człowiek to drugi członek załogi do sprawdzenia, czy obaj stoją w środku."
	items = list(
		/mob/living/carbon/human = 1,
	)

/datum/test_chamber_kit/pr_wybrane_przylot/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/list/crew = list()
	if(ishuman(user))
		crew += user
	for(var/mob/living/carbon/human/H in spawned)
		crew += H
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(antag_arrival_launch), /datum/map_template/shuttle/antag_arrival/mercenary, crew)

// PRZYLOT ZASTĘPCZY Tajemniczych Pozaziemskich.
// Cały przylot jest w aq_enigmatic_arrival(): po scaleniu API „przylotu z mapy” (statek antagonistów na overmapie)
// wystarczy podmienić ciało tej procki. Kontrakt:
// - wejście: drużyna z gotowymi ciałami członków (stoją w poczekalni z aq_enigmatic_staging_turf()),
// - procka przenosi ciała na miejsce, ogłasza wykrycie nieznanego obiektu i ustawia team.home_turf albo team.home_area
//   (stąd cel „porwanie” wie, gdzie jest kapsuła/statek kosmitów),
// - zwraca miejsce przylotu albo null, gdy się nie udało.

/// Poczekalnia dla świeżych ciał przed przylotem: ta sama strefa CentCom, w której czekają kapsuły zaopatrzeniowe
/proc/aq_enigmatic_staging_turf()
	var/area/holding = GLOB.areas_by_type[/area/centcom/supplypod/supplypod_temp_holding]
	if(holding)
		for(var/turf/open/T in holding)
			return T
	return null

/// Przylot zastępczy: obca kapsuła (kapsuła zaopatrzeniowa bez wybuchu) spada w tunelach technicznych statku
/proc/aq_enigmatic_arrival(datum/team/aq_enigmatic/team)
	var/turf/landing = aquila_hex_maint_turf()
	if(!landing)
		message_admins("Tajemniczy Pozaziemscy: nie ma wolnego miejsca w tunelach technicznych, kosmici pojawiają się w punkcie przylotu załogi.")
		for(var/datum/mind/M as anything in team.members)
			if(M.current)
				SSjob.SendToLateJoin(M.current)
		return null
	var/obj/structure/closet/supplypod/pod = new(null, STYLE_BLUESPACE)
	pod.name = "obca kapsuła"
	pod.desc = "Gładka, opalizująca kapsuła bez szwów i oznaczeń. Nie przypomina niczego, co zbudowano w tej części galaktyki."
	pod.adminNamed = TRUE
	pod.explosionSize = list(0, 0, 0, 0)
	pod.bluespace = FALSE
	// Ogłoszenie wyprzedza lądowanie, jak w oryginale (tam raport dowództwa po kilku minutach)
	pod.delays = list(POD_TRANSIT = 20 SECONDS, POD_FALLING = 4, POD_OPENING = 30, POD_LEAVING = 30)
	for(var/datum/mind/M as anything in team.members)
		if(M.current)
			M.current.forceMove(pod)
	new /obj/effect/pod_landingzone(landing, pod)
	team.home_turf = landing
	priority_announce("Czujniki dalekiego zasięgu wykryły nieznany obiekt na kursie przechwytującym. Sygnatura nie pasuje do żadnej znanej konstrukcji. Obiekt wejdzie na pokład w okolicy: [get_area_name(landing, TRUE)]. Zachowajcie ostrożność.", "Nieznany obiekt", ANNOUNCER_SPANOMALIES)
	message_admins("Tajemniczy Pozaziemscy ([team.hostile ? "wrodzy" : "pokojowi"]): kapsuła z [length(team.members)] kosmitami ląduje w [ADMIN_VERBOSEJMP(landing)].")
	log_game("Enigmatic Extraterrestrials ([team.hostile ? "hostile" : "peaceful"]): a pod with [length(team.members)] aliens is landing at [AREACOORD(landing)].")
	return landing

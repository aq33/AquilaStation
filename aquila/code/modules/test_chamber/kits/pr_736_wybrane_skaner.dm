// aq33/AquilaStation#736 - skaner pomiarowy planet (pomysł z shiptest-ss13/Shiptest#2103)

/datum/test_chamber_kit/pr_736_wybrane_skaner
	name = "Wybrane: skaner pomiarowy planet"
	pr = "aq33/AquilaStation#736"
	description = "Dwa punkty pomiarowe stoją kilka kratek od skanera (gołym okiem ich nie widać, duch widzi je jako znaczniki). 1) Weź skaner pomiarowy i użyj go w ręce z dala od punktów → oczekiwane: włącza się i strzałka wskazuje najbliższy punkt. 2) Podejdź do punktu (na kratkę albo obok) i użyj skanera w ręce → pasek postępu ok. 8 s, potem „Dane zapisane w skanerze”; punkt znika, oględziny skanera pokazują zapisane dane i ich wartość. 3) Ruszenie się w trakcie paska przerywa skan (komunikat o niepełnych danych), punkt zostaje. 4) Zbadaj drugi punkt, potem kliknij skanerem konsolę badań → okno z wyborem „Punkty badań” albo „Kredyty”; po wyborze punkty badań rosną o pokazaną wartość, a skaner jest pusty. 5) Zbierz dane jeszcze raz (zrzuć zestaw ponownie) i kliknij skanerem konsolę zaopatrzenia, wybierz „Kredyty” → budżet zaopatrzenia rośnie o dwukrotność wartości. 6) Skaner jest w protolacie nauki od startu (węzeł podstawowy), a na planecie (lądowanie promem) punkty stoją przy żyłach rud, anomaliach i ruinach."
	items = list(
		/obj/item/pinpointer/survey = 1,
		/obj/machinery/computer/rdconsole = 1,
		/obj/machinery/computer/cargo = 1,
	)

/datum/test_chamber_kit/pr_736_wybrane_skaner/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/placed = 0
	for(var/i in length(turfs) to 1 step -1)
		var/turf/T = turfs[i]
		if(T.density || locate(/obj/effect/survey_point) in T)
			continue
		new /obj/effect/survey_point(T)
		if(++placed >= 2)
			break

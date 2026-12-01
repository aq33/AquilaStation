// aq33/AquilaStation#736 - saperzy Syndykatu (event kafla pola minowego, utrzymanie strefy)

/datum/test_chamber_kit/pr_736_wybrane_saperzy
	name = "Wybrane: saperzy Syndykatu"
	pr = "aq33/AquilaStation#736"
	description = "Robi z ciebie dowódcę saperów (trzeba być człowiekiem w komorze), bez przylotu. Strefę utrzymuje się tu 2 minuty zamiast 15, a wyznaczyć ją można też w komorze. \
	1) W HUD-zie (prawy górny róg) jest alert Strefa saperów z napisem --. \
	2) Użyj znacznika strefy w ręku i potwierdź: znacznik znika, alert pokazuje procent, po najechaniu opisuje strefę i pozostały czas. \
	3) Wyjdź ze strefy albo zgiń: licznik stoi. Wróć: licznik rośnie. Po 2 minutach przychodzi wiadomość o utrzymaniu strefy i ogłoszenie dla załogi. \
	4) Worki z piaskiem: barykada w menu stosu. Granat barierowy, miny (wybuchowa i ogłuszająca), nadajnik wieżyczki: wieżyczka nie strzela do ciebie, strzela do innych. \
	5) Event: admin uruchamia Syndicate Sappers (Trigger Event); w grze wypada tylko na kaflu pola minowego. Drużyna 2-4 saperów przylatuje Skipjackiem (widać go na DRADIS-ie) i sama dokuje do okrętu; gdy przylot się nie uda, ląduje kapsułą. Ogłoszenie dla załogi przychodzi po 3 minutach, ale dopiero gdy któryś saper jest już na pokładzie. \
	6) Przełącz język gry na angielski: komunikaty i ogłoszenia po angielsku."
	items = list(
		/obj/item/stack/sheet/mineral/sandbags = 15,
		/obj/item/grenade/barrier = 2,
		/obj/item/deployablemine/explosive = 1,
		/obj/item/deployablemine/stun = 1,
		/obj/item/sbeacondrop/semiautoturret = 1,
	)

/datum/test_chamber_kit/pr_736_wybrane_saperzy/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/mob/living/carbon/human/H = user
	if(!istype(H) || !H.mind)
		to_chat(user, "<span class='warning'>Musisz być człowiekiem w komorze, żeby zostać saperem. Przedmioty i tak leżą na arenie.</span>")
		return
	var/datum/antagonist/sapper/sapper = H.mind.has_antag_datum(/datum/antagonist/sapper)
	var/datum/team/sappers/team = sapper?.sapper_team
	if(!team)
		team = new
	// Czas utrzymania ustawiony przed nadaniem roli, żeby powitanie i opis celu mówiły o 2 minutach
	team.hold_required = 2 MINUTES
	team.allow_any_zone = TRUE
	for(var/datum/objective/objective as anything in team.objectives)
		objective.update_explanation_text()
	if(!sapper)
		H.mind.add_antag_datum(/datum/antagonist/sapper/leader, team)
	team.update_hud()
	if(!team.zone)
		H.put_in_hands(new /obj/item/sapper_zone_marker(get_turf(H)))

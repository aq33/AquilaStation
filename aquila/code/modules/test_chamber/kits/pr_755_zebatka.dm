// aq33/AquilaStation#755 - Kult Zębatki na NSV: prom, kompas, obrona Arki, kampania (aquila/code/modules/antagonists/zebatka/)

/datum/test_chamber_kit/pr_755
	name = "Kult Zębatki na NSV"
	pr = "aq33/AquilaStation#755"
	description = "Zestaw robi z ciebie sługę Zębatki (strój, łupek) i wysyła mosiężny prom w układ okrętu: budzisz się w łóżku na promie. Drugą postacią graj załogę. \
		1) Usiądź przy stanowisku pilota w górnej komorze i wleć w okręt: prom znika z DRADIS-u, w czacie sług jest wiadomość o przyczepieniu i 60 minutach. \
		2) Konsolą obserwacyjną (dolna komora) przenieś się na okręt, wstaw zębatkę integracji do APC. Kompas na promie (lewa dolna komora) pokazuje w opisie moc, przesłuchania i przedmioty. \
		3) Przyciągnij drugą postać na prom (Abscond z ciągniętym), przypnij ją do kompasu: po 45 s przesłuchanie się liczy (z implantem lojalności podwójnie, ale bez wasala). Bez implantu klik kompasu daje wasala. \
		4) Włóż do kompasu laser kapitana albo teleporter ręczny: znika, kult dostaje zębatki do inkantacji. \
		5) Wyłącz SMES-y i APC okrętu na 30 s: prom się odczepia, wasale wracają do załogi. Ster przyczepionego promu też go odczepia. \
		6) W VV GLOB.zebatka ustaw energia = 100000: odliczanie 3 min, słudzy wracają na prom, okręt ma 5 min blokady FTL, w pobliskim układzie pojawia się Arka. \
		7) Konsole w bocznych komorach: skarabeusz (przyciski budowy wartownika i zębatki, przestawianie zębatki) i maruder (działo włóczni, trzy strzały, trafienie wbija w okręt nieruchomy pręt). Wartownik sam strzela do wrogów. \
		8) Zniszcz Arkę (duża porażka, jednostki się rozpadają) albo w VV ustaw obrona_koniec = world.time (wygrana: układ przechodzi do kultu, okręt zostaje wyrzucony, runda się kończy). \
		9) Kampania: wleć do układu kultu, w konsoli nawigacji jest ramka podatku (Zapłać, Odmów, Datek). Odmowa: maruderzy co 5 min trafiają okręt, aż odlecisz. Przy opinii 80 (VV GLOB.hex_war.zebatka_opinia) przycisk pomocy."
	items = list(
		/obj/item/gun/energy/laser/captain = 1,
		/obj/item/hand_tele = 1,
		/obj/item/implanter/mindshield = 1,
		/obj/item/reagent_containers/food/drinks/bottle/holywater = 1,
	)

/datum/test_chamber_kit/pr_755/setup(list/spawned, list/turfs, turf/center, mob/user)
	if(GLOB.zebatka || !ishuman(user) || !user.mind)
		return
	zebatka_przygotuj_slugi(list(user.mind), new /datum/team/clock_cult)
	// Próba w komorze nie zmienia prawdziwej kampanii
	if(GLOB.zebatka)
		GLOB.zebatka.kampania = FALSE

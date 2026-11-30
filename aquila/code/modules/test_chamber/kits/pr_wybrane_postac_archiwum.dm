// aq33/AquilaStation#WYBRANE - słabości i sekrety postaci (pomysł goonstation/goonstation#6791)
// i archiwum dokumentów w szafkach na akta (pomysł Aurorastation/Aurora.3#23456)

/datum/test_chamber_kit/pr_wybrane_postac_archiwum
	name = "Wybrane pomysły: słabości postaci i archiwum dokumentów"
	pr = "aq33/AquilaStation#WYBRANE"
	description = "Słabości: 1) Kreator postaci → „Słabości i sekrety” → Edytuj: wpisz tekst, połącz się ponownie, tekst ma zostać przy tej postaci (inna postać go nie ma, losowy wygląd go nie kasuje). \
	2) Z dwoma graczami: drugi wchodzi do gry, pierwszy dostaje traitora (panel antagów) z celem zabójstwa na drugiego (Add objective → assassinate → wybierz cel). \
	3) Traitor otwiera Notatki (IC → Notes): przy wspomnieniach ma „Słabości i sekrety celu (imię)” z tekstem. Drugi gracz i duch-nie-admin tego nie widzą; examine celu, manifest i kartoteki też nie pokazują tekstu. \
	4) Zmień cel traitora na kogoś bez słabości: wpis znika z Notatek. \
	Archiwum (komora nie leży na statku, więc szafka z zestawu nie zapisuje się, sprawdź na okręcie): \
	5) Na statku obejrzyj szafkę na dokumenty postawioną z mapy: opis mówi, że to szafka archiwum. Szafka z kartoteką ochrony albo medyczną tego nie ma. \
	6) Napisz na kartkach z zestawu tekst, wypełnij i podpisz pole formularza (%sign), przybij pieczątkę, nadaj tytuł, włóż jedną kartkę do teczki i włóż kartki i teczkę do szafki na mostku. Zakończ rundę (restart). \
	7) W następnej rundzie ta sama szafka ma te kartki i teczkę z treścią, podpisem, pieczątką i tytułem; kartki z mapy się nie podwoiły. \
	8) Rozbierz albo zniszcz szafkę w rundzie: w następnej rundzie stoi z tym, co ma na mapie. \
	9) Przełącz język gry na angielski: pole w kreatorze, wpis w Notatkach i opis szafki są po angielsku."
	items = list(
		/obj/structure/filingcabinet = 1,
		/obj/item/paper = 5,
		/obj/item/folder/blue = 1,
		/obj/item/pen = 1,
		/obj/item/stamp/captain = 1,
	)

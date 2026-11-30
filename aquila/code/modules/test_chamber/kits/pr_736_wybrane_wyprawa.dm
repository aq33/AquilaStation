// aq33/AquilaStation#736 - wyprawa z zagadkami (plan wybranych, etap D 15; pomysł z niescalonych Skyrat-SS13/Skyrat-tg#21847 i Skyrat-SS13/Skyrat-tg#15876)

/datum/test_chamber_kit/pr_736_wybrane_wyprawa
	name = "Wybrane: wyprawa z zagadkami"
	pr = "aq33/AquilaStation#736"
	description = "Zestaw: cztery zagadki, terminal instrukcji, rdzeń danych, przecinaki i multitool. Terminal instrukcji pokazuje rozwiązania wszystkich zagadek obok. 1) Panel przewodów: przetnij albo pulsuj przewody według instrukcji (przecinaki albo multitool w ręce) → „Zabezpieczenie zwolnione”. Zły przewód albo zła akcja → iskry, porażenie, przewody się tasują, a instrukcja zmienia się razem z nimi. 2) Tablica pokręteł: ustaw cztery wartości z wiersza instrukcji dla hasła na panelu → zwolnione. 3) Dwie baterie kondensatorów: otwarcie którejś uruchamia ładowanie obu; „Rozładuj” zdejmuje 30%; obie trzymane między 25% a 75% przez 45 s naraz → zwolnione; przy 100% przeładowanie poraża osoby obok i licznik spada do zera. 4) Terminal rdzenia SI: wpisz odpowiedzi na pytania z instrukcji (wielkość liter i polskie znaki bez znaczenia, angielskie słowo też działa); zła odpowiedź blokuje terminal na 20 s. 5) Rdzeń danych w komorze nie należy do wyprawy: odczyt (5 s) mówi, że dane nie prowadzą do żadnej wyprawy. Na serwerze (nie w CI) zestaw pyta, czy dodać misję Wyprawa: wtedy w odprawie (konsola łączności, Status misji) jest placówka 1 z 3, na mapie hex kafel celu, a w układzie stacja-placówka. Prom albo myśliwiec z FTL i dokowaniem pojawia się przed śluzą od zachodu. Odczyt rdzenia → ogłoszenie ze współrzędnymi kolejnej placówki, po skarbcu ogłoszenie z nagrodą i misja WYKONANA."
	items = list(
		/obj/machinery/computer/expedition_puzzle/wires = 1,
		/obj/machinery/computer/expedition_puzzle/dials = 1,
		/obj/machinery/computer/expedition_puzzle/capacitor = 2,
		/obj/machinery/computer/expedition_puzzle/crossword = 1,
		/obj/machinery/computer/expedition_manual = 1,
		/obj/machinery/expedition_data_core = 1,
		/obj/item/wirecutters = 1,
		/obj/item/multitool = 1,
	)

/datum/test_chamber_kit/pr_736_wybrane_wyprawa/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
#ifndef UNIT_TESTS
	var/datum/controller/subsystem/overmap_mode/omode = SSovermap_mode
	if(!user || !omode.mode || omode.mission_choice_pending || omode.extension_choice_pending)
		return
	if(tgui_alert(user, "Dodać misję Wyprawa do obecnych celów statku? Pierwsza placówka pojawi się na mapie hex.", "Komora testowa", list("Tak", "Nie")) != "Tak")
		return
	var/datum/overmap_objective/expedition/mission = new()
	omode.mode.objectives += mission
	mission.objective_number = length(omode.mode.objectives)
	mission.instance()
	to_chat(user, span_notice("Dodano misję Wyprawa: [mission.site_name] w układzie [mission.target_system]. Placówka buduje się w tle."))
#endif

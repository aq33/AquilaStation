// AQUILA - Kult Zębatki w kampanii na mapie hex.
// Wynik rundy z kultem zmienia kampanię: wygrana zabiera układ Arki dla kultu (neutralna frakcja "clockcult"),
// mała porażka osłabia kult na kilka rund (niższy podatek), duża porażka odbiera mu jeden układ.
// Okręt w układzie kultu płaci podatek energetyczny z magazynów SMES (zależny od wielkości okrętu, liczby graczy
// i opinii kultu). Odmowa albo zwłoka psuje opinię, a maruderzy kultu nękają okręt, dopóki nie odleci. Datki i zapłata
// poprawiają opinię; przy wysokiej opinii kult nie bierze podatku i raz na rundę pomaga w walce.

/datum/hex_war
	/// Układy kultu: nazwa układu -> poprzedni właściciel (wraca do niego, gdy kult straci układ)
	var/list/zebatka_uklady = list()
	/// Opinia kultu o załodze (ZEBATKA_OPINIA_MIN..ZEBATKA_OPINIA_MAX)
	var/zebatka_opinia = 0
	/// Ile rund osłabienia zostaje po tej (zapisywane)
	var/zebatka_oslabienie = 0
	/// Kult jest osłabiony w tej rundzie
	var/zebatka_oslabiony = FALSE
	/// Pomoc kultu wykorzystana w tej rundzie
	var/zebatka_pomoc_uzyta = FALSE
	/// Układ kultu, w którym okręt ma teraz zapłacić
	var/datum/star_system/zebatka_pobor_uklad
	/// Podatek w dżulach
	var/zebatka_pobor_kwota = 0
	/// "czeka", "zaplacone", "zwolniony" albo "nekanie"
	var/zebatka_pobor_stan
	var/zebatka_pobor_termin = 0
	var/zebatka_pobor_timer
	var/zebatka_nekanie_timer

/datum/hex_war/serialize()
	. = ..()
	var/list/data = .
	data["clockcult"] = list("uklady" = zebatka_uklady.Copy(), "opinia" = zebatka_opinia, "oslabienie" = zebatka_oslabienie)

/datum/hex_war/restore_nuclear(list/saved)
	. = ..()
	zebatka_wczytaj(islist(saved) ? saved["clockcult"] : null)

/// Stan kultu z zapisu kampanii (brak klucza w starszym zapisie: kult bez układów)
/datum/hex_war/proc/zebatka_wczytaj(list/dane)
	if(!islist(dane))
		return
	var/list/uklady = dane["uklady"]
	if(islist(uklady))
		for(var/nazwa in uklady)
			if(!istext(nazwa))
				continue
			var/poprzedni = uklady[nazwa]
			zebatka_uklady[nazwa] = istext(poprzedni) ? poprzedni : "unaligned"
	if(isnum(dane["opinia"]))
		zebatka_opinia = clamp(dane["opinia"], ZEBATKA_OPINIA_MIN, ZEBATKA_OPINIA_MAX)
	if(isnum(dane["oslabienie"]) && dane["oslabienie"] > 0)
		zebatka_oslabiony = TRUE
		zebatka_oslabienie = max(0, dane["oslabienie"] - 1)
	for(var/nazwa in zebatka_uklady)
		var/datum/star_system/S = SSstar_system.system_by_id(nazwa)
		if(S)
			S.owner = ZEBATKA_FRAKCJA
			S.alignment = ZEBATKA_FRAKCJA

/// Wynik rundy z kultem przenosi się do kampanii
/proc/zebatka_kampania_wynik(wynik, datum/star_system/cel, bez_ataku)
	var/datum/hex_war/W = GLOB.hex_war
	if(!W)
		return FALSE
	switch(wynik)
		if(ZEBATKA_WYNIK_WYGRANA)
			if(cel && !W.zebatka_uklady[cel.name])
				W.zebatka_uklady[cel.name] = (cel.owner && cel.owner != ZEBATKA_FRAKCJA) ? cel.owner : "unaligned"
				cel.owner = ZEBATKA_FRAKCJA
				cel.alignment = ZEBATKA_FRAKCJA
			if(bez_ataku)
				W.zebatka_zmien_opinie(20)
		if(ZEBATKA_WYNIK_MALA_PORAZKA)
			W.zebatka_oslabienie = ZEBATKA_RUNDY_OSLABIENIA
		if(ZEBATKA_WYNIK_DUZA_PORAZKA)
			W.zebatka_strac_uklad()
	log_game("CLOCKCULT: campaign result [wynik], systems [length(W.zebatka_uklady)], opinion [W.zebatka_opinia]")
	return TRUE

/// Kult traci jeden układ (wraca do poprzedniego właściciela)
/datum/hex_war/proc/zebatka_strac_uklad()
	if(!length(zebatka_uklady))
		return null
	var/nazwa = zebatka_uklady[1]
	var/poprzedni = zebatka_uklady[nazwa]
	zebatka_uklady -= nazwa
	var/datum/star_system/S = SSstar_system.system_by_id(nazwa)
	if(S)
		S.owner = poprzedni
		S.alignment = poprzedni
	return nazwa

/datum/hex_war/proc/zebatka_zmien_opinie(ile)
	zebatka_opinia = clamp(zebatka_opinia + ile, ZEBATKA_OPINIA_MIN, ZEBATKA_OPINIA_MAX)

// ==================== Podatek za przelot ====================

/obj/structure/overmap/hex_on_arrival(datum/star_system/S)
	. = ..()
	if(role == MAIN_OVERMAP)
		GLOB.hex_war?.zebatka_przylot(src, S)

/// Podatek w dżulach: wielkość okrętu, liczba graczy, opinia, osłabienie kultu
/datum/hex_war/proc/zebatka_kwota(obj/structure/overmap/main)
	var/kwota = 400000 * clamp(main.mass, 1, 10) * (1 + length(GLOB.joined_player_list) / 30) * (1 - zebatka_opinia / 200)
	if(zebatka_oslabiony)
		kwota /= 2
	return round(max(kwota, 100000), 1000)

/datum/hex_war/proc/zebatka_przylot(obj/structure/overmap/main, datum/star_system/S)
	zebatka_pobor_reset()
	if(!ready || S?.owner != ZEBATKA_FRAKCJA || SSticker.current_state != GAME_STATE_PLAYING || SSovermap_mode?.already_ended)
		return
	zebatka_pobor_uklad = S
	zebatka_pobor_kwota = zebatka_kwota(main)
	if(zebatka_opinia >= ZEBATKA_OPINIA_BEZ_PODATKU)
		zebatka_pobor_stan = "zwolniony"
		minor_announce("Układ [S.name] należy do Kultu Zębatki. Kult pamięta waszą przychylność i przepuszcza okręt bez opłaty.", "Kult Zębatki")
		return
	zebatka_pobor_stan = "czeka"
	zebatka_pobor_termin = world.time + ZEBATKA_CZAS_NA_PODATEK
	zebatka_pobor_timer = addtimer(CALLBACK(src, PROC_REF(zebatka_termin_minal), main), ZEBATKA_CZAS_NA_PODATEK, TIMER_STOPPABLE)
	minor_announce("Układ [S.name] należy do Kultu Zębatki. Kult żąda podatku energetycznego: [round(zebatka_pobor_kwota / 1e6, 0.1)] MJ z magazynów SMES. Zapłaćcie z konsoli nawigacji w ciągu [DisplayTimeText(ZEBATKA_CZAS_NA_PODATEK)].", "Kult Zębatki")

/datum/hex_war/proc/zebatka_pobor_reset()
	if(zebatka_pobor_timer)
		deltimer(zebatka_pobor_timer)
	if(zebatka_nekanie_timer)
		deltimer(zebatka_nekanie_timer)
	zebatka_pobor_timer = null
	zebatka_nekanie_timer = null
	zebatka_pobor_uklad = null
	zebatka_pobor_stan = null
	zebatka_pobor_kwota = 0

/datum/hex_war/proc/zebatka_termin_minal(obj/structure/overmap/main)
	zebatka_pobor_timer = null
	if(zebatka_pobor_stan != "czeka")
		return
	zebatka_zmien_opinie(-5)
	zebatka_zacznij_nekanie(main, "Kult Zębatki nie doczekał się podatku. Z cienia wyłaniają się maruderzy.")

/datum/hex_war/proc/zebatka_zacznij_nekanie(obj/structure/overmap/main, tekst)
	if(zebatka_pobor_timer)
		deltimer(zebatka_pobor_timer)
		zebatka_pobor_timer = null
	zebatka_pobor_stan = "nekanie"
	minor_announce(tekst, "Kult Zębatki")
	if(!zebatka_nekanie_timer)
		zebatka_nekanie_timer = addtimer(CALLBACK(src, PROC_REF(zebatka_nekaj), main), ZEBATKA_NEKANIE_CO, TIMER_STOPPABLE|TIMER_LOOP)

/// Maruder ciska włócznią w okręt, który nie zapłacił (dopóki okręt nie opuści układu)
/datum/hex_war/proc/zebatka_nekaj(obj/structure/overmap/main)
	if(QDELETED(main) || zebatka_pobor_stan != "nekanie" || main.current_system != zebatka_pobor_uklad)
		zebatka_pobor_reset()
		return
	main.relay('nsv13/sound/effects/ship/battleship_gun2.ogg', span_userdanger("Mosiężna włócznia marudera przebija kadłub!"))
	main.take_damage(150, BRUTE, "overmap_heavy")
	zebatka_wlocznia_w_kadlub(main)

/// Pobiera energię z SMES-ów okrętu graczy; FALSE (bez poboru), gdy w magazynach jest za mało
/proc/zebatka_pobierz_energie(dzule)
	var/list/smesy = list()
	var/razem = 0
	for(var/obj/machinery/power/smes/S in GLOB.machines)
		if(!is_station_level(S.z) || S.charge <= 0)
			continue
		smesy += S
		razem += S.charge
	if(razem < dzule)
		return FALSE
	var/zostalo = dzule
	for(var/obj/machinery/power/smes/S as anything in smesy)
		var/ile = min(S.charge, zostalo)
		S.charge -= ile
		zostalo -= ile
		S.update_icon()
		if(zostalo <= 0)
			break
	return TRUE

/datum/hex_war/proc/zebatka_zaplac(obj/structure/overmap/main, mob/user)
	if(!(zebatka_pobor_stan in list("czeka", "nekanie")) || main.current_system != zebatka_pobor_uklad)
		return FALSE
	if(!zebatka_pobierz_energie(zebatka_pobor_kwota))
		to_chat(user, span_warning("W magazynach SMES jest za mało energii, żeby zapłacić podatek."))
		return FALSE
	if(zebatka_nekanie_timer)
		deltimer(zebatka_nekanie_timer)
		zebatka_nekanie_timer = null
	if(zebatka_pobor_timer)
		deltimer(zebatka_pobor_timer)
		zebatka_pobor_timer = null
	zebatka_pobor_stan = "zaplacone"
	zebatka_zmien_opinie(3)
	minor_announce("Kult Zębatki przyjął podatek. Okręt może spokojnie przelecieć przez układ.", "Kult Zębatki")
	log_game("CLOCKCULT: tax paid by [key_name(user)]")
	return TRUE

/datum/hex_war/proc/zebatka_odmow(obj/structure/overmap/main, mob/user)
	if(zebatka_pobor_stan != "czeka" || main.current_system != zebatka_pobor_uklad)
		return FALSE
	zebatka_zmien_opinie(-10)
	log_game("CLOCKCULT: tax refused by [key_name(user)]")
	zebatka_zacznij_nekanie(main, "Okręt odmówił podatku. Kult Zębatki wysyła maruderów i nie spocznie, dopóki okręt nie opuści układu.")
	return TRUE

/// Datek: energia z SMES dla kultu, opinia w górę
/datum/hex_war/proc/zebatka_datek(obj/structure/overmap/main, mob/user)
	if(!zebatka_pobor_uklad || main.current_system != zebatka_pobor_uklad)
		return FALSE
	if(!zebatka_pobierz_energie(2e6))
		to_chat(user, span_warning("Datek to 2 MJ, a w magazynach SMES jest za mało energii."))
		return FALSE
	zebatka_zmien_opinie(5)
	to_chat(user, span_brass("Kult przyjmuje datek. Opinia kultu o załodze: [zebatka_opinia]."))
	log_game("CLOCKCULT: donation by [key_name(user)], opinion [zebatka_opinia]")
	return TRUE

/datum/hex_war/proc/zebatka_pomoc_dostepna()
	return ready && !zebatka_pomoc_uzyta && zebatka_opinia >= ZEBATKA_OPINIA_POMOC && length(zebatka_uklady)

/// Pomoc kultu: przez pięć minut maruderzy co pół minuty trafiają włócznią wrogi okręt w układzie okrętu graczy
/datum/hex_war/proc/zebatka_pomoc(obj/structure/overmap/main, mob/user)
	if(!zebatka_pomoc_dostepna())
		return FALSE
	zebatka_pomoc_uzyta = TRUE
	minor_announce("Kult Zębatki odpowiada na wezwanie. Jego maruderzy przez kilka minut będą razić wrogów okrętu.", "Kult Zębatki")
	log_game("CLOCKCULT: help requested by [key_name(user)]")
	for(var/i in 1 to 10)
		addtimer(CALLBACK(src, PROC_REF(zebatka_pomoc_strzal), main), i * 30 SECONDS)
	return TRUE

/datum/hex_war/proc/zebatka_pomoc_strzal(obj/structure/overmap/main)
	if(QDELETED(main) || !main.current_system)
		return
	var/list/cele = list()
	for(var/obj/structure/overmap/OM in main.current_system.system_contents)
		if(QDELETED(OM) || !OM.z || OM.faction == ZEBATKA_FRAKCJA || !hex_factions_hostile(main.faction, OM.faction))
			continue
		cele += OM
	if(!length(cele))
		return
	var/obj/structure/overmap/cel = pick(cele)
	cel.take_damage(200, BRUTE, "overmap_heavy")
	main.relay(null, span_brass("Mosiężna włócznia marudera kultu trafia [cel]."))

// ==================== Konsola nawigacji ====================

/// Dane ramki kultu w oknie nawigacji (null, gdy kult nie ma tu nic do powiedzenia)
/proc/zebatka_ui_dane(obj/structure/overmap/main)
	var/datum/hex_war/W = GLOB.hex_war
	if(!W || !main)
		return null
	var/w_ukladzie = W.zebatka_pobor_uklad && main.current_system == W.zebatka_pobor_uklad
	var/pomoc = W.zebatka_pomoc_dostepna()
	if(!w_ukladzie && !pomoc)
		return null
	return list(
		"uklad" = w_ukladzie ? W.zebatka_pobor_uklad.name : null,
		"kwota" = round(W.zebatka_pobor_kwota / 1e6, 0.1),
		"zaplacono" = W.zebatka_pobor_stan == "zaplacone",
		"zwolniony" = W.zebatka_pobor_stan == "zwolniony",
		"termin" = max(0, round((W.zebatka_pobor_termin - world.time) / 10)),
		"opinia" = W.zebatka_opinia,
		"nekanie" = W.zebatka_pobor_stan == "nekanie",
		"pomoc" = pomoc,
	)

/obj/machinery/computer/ship/navigation/hex_build_ui_data()
	. = ..()
	var/list/data = .
	data["zebatka"] = zebatka_ui_dane(linked)

/obj/machinery/computer/ship/navigation/ui_act(action, params, datum/tgui/ui)
	if(!(action in list("zebatka_zaplac", "zebatka_odmow", "zebatka_datek", "zebatka_pomoc")))
		return ..()
	var/datum/hex_war/W = GLOB.hex_war
	if(!W || !linked || !can_control_ship || !uses_hex_map())
		return
	if(!can_interact(usr))
		return
	hex_ui_cache = null
	switch(action)
		if("zebatka_zaplac")
			W.zebatka_zaplac(linked, usr)
		if("zebatka_odmow")
			W.zebatka_odmow(linked, usr)
		if("zebatka_datek")
			W.zebatka_datek(linked, usr)
		if("zebatka_pomoc")
			W.zebatka_pomoc(linked, usr)
	return TRUE

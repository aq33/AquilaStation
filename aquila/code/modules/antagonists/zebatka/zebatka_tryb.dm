// AQUILA - Kult Zębatki na NSV (dokument „Clockiesy NSV Aquila”, raport/clockcult_01_plan.md).
// Zastępuje tryb clockcult z Bee (Reebe i Arka na stacji): słudzy budzą się na własnym promie w układzie okrętu
// graczy, przyczepiają się do niego, przenoszą się na pokład konsolą obserwacyjną, ładują kompas na promie (moc
// z zębatek w APC, przesłuchania załogi, ważne przedmioty), a potem bronią Arki w pustym układzie przez 30 minut.
// Wynik rundy trafia do kampanii na mapie hex (zebatka_kampania.dm).
//
// Pliki: zebatka_tryb.dm (ten: tryb i sterownik faz), zebatka_prom.dm (prom, mapa, warp), zebatka_kompas.dm (kompas,
// wasale), zebatka_obrona.dm (Arka, skarabeusze, maruderzy, wartownicy, zębatki), zebatka_kampania.dm (kampania).

GLOBAL_DATUM(zebatka, /datum/zebatka)

// ==================== Tryb gry ====================

/datum/game_mode/clockcult
	required_players = 20
	required_enemies = 2
	recommended_enemies = 4
	announce_text = "Słudzy Zębatki budzą się na mosiężnym promie w waszym układzie!\n<span class='danger'>Słudzy</span>: przyczepcie prom do okrętu, naładujcie kompas i obrońcie Arkę.\n<span class='notice'>Załoga</span>: utrzymajcie zasilanie, chrońcie ludzi i ważne przedmioty, a potem zniszczcie Arkę."

/// Ilu sług na tę populację: od 2 do 4 (na promie są cztery łóżka)
/proc/zebatka_liczba_slug(players)
	return clamp(round(players / 10), 2, 4)

// Reebe nie jest potrzebne: słudzy mają własny prom
/datum/game_mode/clockcult/setup_maps()
	return TRUE

/datum/game_mode/clockcult/pre_setup()
	clock_cultists = zebatka_liczba_slug(num_players())
	return ..()

/datum/game_mode/clockcult/post_setup(report)
	var/list/minds = list()
	for(var/datum/mind/servant_mind in selected_servants)
		if(servant_mind?.current)
			minds += servant_mind
	// post_setup z Bee stawia sług na Reebe: z pustą listą zostaje z niego tylko wspólny post_setup trybu
	selected_servants = list()
	. = ..()
	// Bez progu nawróceń: Arka z Bee nie otwiera się sama (check_ark_status)
	GLOB.critical_servant_count = null
	// post_setup z Bee już założył drużynę: drugi zespół zostałby pusty w raporcie końca rundy
	if(!main_cult)
		main_cult = new
	zebatka_przygotuj_slugi(minds, main_cult)

/datum/game_mode/clockcult/generate_report()
	return "Wydział spraw wyższych wymiarów Centrali wykrył w waszym sektorze mosiężne jednostki o sygnaturze sprzed kilkuset lat. Starożytni fanatycy mechanicznego bóstwa szukają miejsca, w którym bariera między wymiarami jest dość cienka, by postawić tam fortecę. Taka jednostka może przyczepić się do kadłuba, czerpać z waszej sieci energetycznej i porywać załogę. Pilnujcie zasilania, ważnych przedmiotów i każdego, kto znika bez śladu."

/datum/game_mode/clockcult/set_round_result()
	..()
	switch(GLOB.zebatka?.wynik)
		if(ZEBATKA_WYNIK_WYGRANA)
			SSticker.mode_result = "win - clockcult captured a system"
			SSticker.news_report = CLOCK_SUMMON
		if(ZEBATKA_WYNIK_DUZA_PORAZKA)
			SSticker.mode_result = "loss - crew destroyed the clockwork shuttle"
			SSticker.news_report = CLOCK_PROSELYTIZATION
		else
			SSticker.mode_result = "halfwin - clockwork shuttle left"
			SSticker.news_report = CLOCK_PROSELYTIZATION

/datum/game_mode/clockcult/check_cult_victory()
	return GLOB.zebatka?.wynik == ZEBATKA_WYNIK_WYGRANA

// Tryb dynamiczny: ta sama mechanika
/datum/dynamic_ruleset/roundstart/clockcult
	required_candidates = 2

/datum/dynamic_ruleset/roundstart/clockcult/pre_execute()
	var/count = zebatka_liczba_slug(mode.roundstart_pop_ready)
	for(var/i in 1 to count)
		if(!length(candidates))
			break
		var/mob/servant = pick_n_take(candidates)
		assigned += servant.mind
		servant.mind.assigned_role = ROLE_SERVANT_OF_RATVAR
		servant.mind.special_role = ROLE_SERVANT_OF_RATVAR
	generate_clockcult_scriptures()
	return TRUE

/datum/dynamic_ruleset/roundstart/clockcult/execute()
	main_cult = new
	zebatka_przygotuj_slugi(assigned.Copy(), main_cult)
	// Bez ..(): execute z Bee stawia sług na Reebe, a bazowy dokładałby im drugi raz rolę (LEGACY_OVERRIDES.md)
	return TRUE

/datum/dynamic_ruleset/roundstart/clockcult/round_result()
	if(GLOB.zebatka?.wynik == ZEBATKA_WYNIK_WYGRANA)
		SSticker.news_report = CLOCK_SUMMON
		SSticker.mode_result = "win - servants captured a system"
	else
		SSticker.news_report = CULT_FAILURE
		SSticker.mode_result = "loss - servants failed to capture a system"

/// Robi ze słuchaczy sług, ubiera ich i wysyła promem do układu okrętu graczy
/proc/zebatka_przygotuj_slugi(list/minds, datum/team/clock_cult/team)
	var/datum/zebatka/Z = GLOB.zebatka || new /datum/zebatka
	Z.team = team
	team.setup_objectives()
	var/turf/staging = antag_arrival_staging_turf()
	for(var/datum/mind/servant_mind as anything in minds)
		var/mob/living/carbon/human/H = servant_mind.current
		if(!istype(H))
			continue
		H.set_species(/datum/species/human)
		var/datum/antagonist/servant_of_ratvar/S = add_servant_of_ratvar(H, team = team, silent = TRUE)
		if(!S)
			continue
		S.equip_carbon(H)
		S.equip_servant()
		S.prefix = CLOCKCULT_PREFIX_MASTER
		if(staging)
			H.forceMove(staging)
		Z.slugi += servant_mind
	Z.przedmioty_wymagane = clamp(length(Z.slugi) - 1, 1, 3)
	INVOKE_ASYNC(Z, TYPE_PROC_REF(/datum/zebatka, wyslij_prom))

// ==================== Cel drużyny ====================

/datum/team/clock_cult/setup_objectives()
	if(locate(/datum/objective/zebatka) in objectives)
		return
	var/datum/objective/zebatka/O = new
	O.team = src
	objectives += O

/datum/objective/zebatka
	name = "kompas i Arka"
	explanation_text = "Przyczepcie prom do okrętu Nanotrasen, naładujcie kompas na promie (moc z zębatek w APC, przesłuchania załogi, ważne przedmioty) i obrońcie Arkę przez 30 minut."

/datum/objective/zebatka/check_completion()
	return GLOB.zebatka?.wynik == ZEBATKA_WYNIK_WYGRANA

// ==================== Sterownik faz ====================

/datum/zebatka
	var/datum/team/clock_cult/team
	/// Umysły sług ze startu (bez wasali)
	var/list/datum/mind/slugi = list()
	var/faza = ZEBATKA_FAZA_PRZYLOT
	var/wynik
	var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/prom
	var/obj/structure/destructible/clockwork/zebatka_kompas/kompas
	var/obj/structure/overmap/zebatka/arka/arka
	/// Układ Arki
	var/datum/star_system/cel
	/// Kiedy prom sam odleci (od pierwszego przyczepienia)
	var/abordaz_koniec = 0
	var/odliczanie_koniec = 0
	var/obrona_koniec = 0
	/// Od kiedy okręt graczy jest bez prądu (0 = ma prąd)
	var/bez_pradu_od = 0
	/// Moc kultu wlana w kompas
	var/energia = 0
	/// Przesłuchani: umysł -> waga (2 za mindshield)
	var/list/torturowani = list()
	/// Ilu przesłuchanych trzeba na pełny udział tortur (85% załogi z chwili przyczepienia)
	var/tortury_wymagane = 1
	var/przedmioty = 0
	var/przedmioty_wymagane = 1
	/// Zasób skarabeuszy
	var/zasob = 0
	/// Okręt graczy strzelał do Arki (kampania: opinia)
	var/arka_atakowana = FALSE
	var/datum/zebatka_blokada_ftl/blokada
	var/proby_przylotu = 0
	/// Od kiedy prom jest w innym układzie niż okręt graczy (pościg w fazie przylotu)
	var/pogon_od = 0
	/// Wynik idzie do kampanii (FALSE w komorze testowej, żeby próba nie zmieniała zapisu hexmap.json)
	var/kampania = TRUE

/datum/zebatka/New()
	GLOB.zebatka = src
	START_PROCESSING(SSprocessing, src)

/datum/zebatka/Destroy(force)
	STOP_PROCESSING(SSprocessing, src)
	QDEL_NULL(blokada)
	if(GLOB.zebatka == src)
		GLOB.zebatka = null
	team = null
	prom = null
	kompas = null
	arka = null
	cel = null
	return ..()

/// Wczytuje prom w układzie okrętu graczy i kładzie sług do łóżek (usypia)
/datum/zebatka/proc/wyslij_prom()
	if(prom || faza != ZEBATKA_FAZA_PRZYLOT)
		return
	proby_przylotu++
	var/obj/structure/overmap/craft = antag_arrival_launch(/datum/map_template/shuttle/antag_arrival/zebatka, slugi.Copy())
	if(istype(craft, /obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka))
		prom = craft
		for(var/datum/mind/M as anything in slugi)
			if(M.current)
				to_chat(M.current, span_largebrass("Budzisz się po wieloletnim śnie na mosiężnym promie. Okręt Nanotrasen jest w tym samym układzie."))
				to_chat(M.current, "<span class='brass'>Usiądź przy stanowisku pilota w górnej komorze i wleć w okręt Nanotrasen: prom przyczepi się do kadłuba. Od tej chwili konsolą obserwacyjną przeniesiecie się na pokład. Wbijajcie zębatki w APC, porywajcie załogę (Kindle, kajdany, Ucieczka ciągnie pojmanego na prom), przesłuchujcie ją na kompasie i przynoście mu ważne przedmioty. Macie godzinę od przyczepienia. Jeśli okręt straci prąd, prom się odczepi.</span>")
		return
	if(proby_przylotu < 10)
		addtimer(CALLBACK(src, PROC_REF(wyslij_prom)), 30 SECONDS)
		return
	message_admins("Kult Zębatki: prom nie dał się wczytać, słudzy zostają w poczekalni CentCom. Przenieś ich ręcznie.")

/datum/zebatka/process(delta_time)
	switch(faza)
		if(ZEBATKA_FAZA_PRZYLOT)
			if(abordaz_koniec && world.time >= abordaz_koniec)
				odlot()
				return
			pogon()
		if(ZEBATKA_FAZA_ABORDAZ)
			proces_abordazu(delta_time)
		if(ZEBATKA_FAZA_ODLICZANIE)
			if(world.time >= odliczanie_koniec)
				start_obrony()
		if(ZEBATKA_FAZA_OBRONA)
			zasob += (ZEBATKA_ZASOB_BAZA + ZEBATKA_ZASOB_ZA_ZEBATKE * zebatka_zebatki_w_apc()) * delta_time
			if(world.time >= obrona_koniec)
				wygrana()

/// Okręt graczy odskoczył od nieprzyczepionego promu: po chwili kryształ przenosi prom do układu okrętu
/datum/zebatka/proc/pogon()
	var/obj/structure/overmap/main = SSstar_system.find_main_overmap()
	if(QDELETED(prom) || prom.zebatka_przyczepiony || prom.zebatka_czeka || !main?.current_system || !main.z || prom.current_system == main.current_system)
		pogon_od = 0
		return
	if(!pogon_od)
		pogon_od = world.time
		wiadomosc_slugom("Okręt Nanotrasen skoczył do układu [main.current_system]. Kryształ promu podąży za nim za [DisplayTimeText(ZEBATKA_CZAS_POGONI)].")
		return
	if(world.time - pogon_od < ZEBATKA_CZAS_POGONI)
		return
	pogon_od = 0
	prom.zebatka_skocz_do(main)
	wiadomosc_slugom("Prom wyszedł z nadprzestrzeni przy okręcie Nanotrasen w układzie [main.current_system].")
	log_game("Clockcult shuttle followed [main] to [main.current_system]")

/datum/zebatka/proc/proces_abordazu(delta_time)
	if(world.time >= abordaz_koniec)
		odlot()
		return
	// Moc kultu ponad rezerwę na inkantacje płynie do kompasu
	var/pobor = min(ZEBATKA_KOMPAS_POBOR * delta_time, GLOB.clockcult_power - ZEBATKA_KOMPAS_REZERWA)
	if(pobor > 0)
		GLOB.clockcult_power -= pobor
		energia += pobor
	if(zebatka_okret_ma_prad())
		bez_pradu_od = 0
	else if(!bez_pradu_od)
		bez_pradu_od = world.time
		wiadomosc_slugom("Okręt Nanotrasen traci prąd! Jeśli nie wróci w ciągu [DisplayTimeText(ZEBATKA_CZAS_BEZ_PRADU)], prom się odczepi.")
	else if(world.time - bez_pradu_od >= ZEBATKA_CZAS_BEZ_PRADU)
		bez_pradu_od = 0
		odczep("Okręt Nanotrasen stracił prąd. Prom odczepił się od kadłuba i jest wystawiony na ostrzał.")
		return
	if(postep() >= 100)
		start_odliczania()

/// Postęp kompasu w procentach (0-100)
/datum/zebatka/proc/postep()
	var/tortury = postep_tortur()
	var/zaprzedmioty = postep_przedmiotow()
	// Komplet tortur i przedmiotów (66% + 33%) wystarcza bez prądu
	if(tortury >= ZEBATKA_UDZIAL_TORTUR && zaprzedmioty >= ZEBATKA_UDZIAL_PRZEDMIOTOW)
		return 100
	return min(100, postep_energii() + tortury + zaprzedmioty)

/datum/zebatka/proc/postep_energii()
	return energia / ZEBATKA_KOMPAS_ENERGIA * 100

/datum/zebatka/proc/postep_tortur()
	var/suma = 0
	for(var/datum/mind/M as anything in torturowani)
		suma += torturowani[M]
	return min(ZEBATKA_UDZIAL_TORTUR, suma / max(1, tortury_wymagane) * ZEBATKA_UDZIAL_TORTUR)

/datum/zebatka/proc/postep_przedmiotow()
	return min(ZEBATKA_UDZIAL_PRZEDMIOTOW, przedmioty / max(1, przedmioty_wymagane) * ZEBATKA_UDZIAL_PRZEDMIOTOW)

/datum/zebatka/proc/wiadomosc_slugom(msg)
	hierophant_message(msg, null, "<span class='large_brass'>", use_sanitisation = FALSE)

/// Prom wleciał w okręt graczy: przyczepia się niewidocznie, wnętrze zostaje na parkingu w rezerwacji
/datum/zebatka/proc/przyczep(obj/structure/overmap/target)
	if(faza != ZEBATKA_FAZA_PRZYLOT || QDELETED(prom) || QDELETED(target))
		return FALSE
	prom.zebatka_ukryj()
	faza = ZEBATKA_FAZA_ABORDAZ
	bez_pradu_od = 0
	if(!abordaz_koniec)
		abordaz_koniec = world.time + ZEBATKA_CZAS_ABORDAZU
		tortury_wymagane = max(1, round(zebatka_liczba_zalogi() * ZEBATKA_PROG_ZALOGI))
	wiadomosc_slugom("Prom przyczepił się do [target]. Konsola obserwacyjna przeniesie was na pokład. Zostało [DisplayTimeText(abordaz_koniec - world.time)].")
	log_game("Clockcult shuttle attached to [target]")
	return TRUE

/// Odczepia prom i wypuszcza go przy okręcie graczy (wasale tracą więź z kultem)
/datum/zebatka/proc/odczep(powod)
	if(faza != ZEBATKA_FAZA_ABORDAZ)
		return
	faza = ZEBATKA_FAZA_PRZYLOT
	zakoncz_wasali()
	if(!QDELETED(prom))
		prom.zebatka_pokaz(SSstar_system.find_main_overmap())
	if(powod)
		wiadomosc_slugom(powod)
	log_game("Clockcult shuttle detached: [powod]")

/datum/zebatka/proc/start_odliczania()
	faza = ZEBATKA_FAZA_ODLICZANIE
	odliczanie_koniec = world.time + ZEBATKA_CZAS_ODLICZANIA
	wiadomosc_slugom("Kompas wskazał układ, w którym bariera jest najcieńsza! Za [DisplayTimeText(ZEBATKA_CZAS_ODLICZANIA)] wszyscy słudzy wrócą na prom, a prom odleci postawić tam Arkę.")
	send_sound_to_servants(sound('sound/magic/clockwork/scripture_tier_up.ogg'))
	priority_announce("Czujniki wykrywają potężny skok energii przy kadłubie. Coś przygotowuje się do skoku.", "Anomalia energetyczna", SSstation.announcer.get_rand_alert_sound())

/// Prom odlatuje do pustego układu, w którym pojawia się Arka z obroną
/datum/zebatka/proc/start_obrony()
	faza = ZEBATKA_FAZA_OBRONA
	zakoncz_wasali()
	var/obj/structure/overmap/main = SSstar_system.find_main_overmap()
	zbierz_na_prom()
	cel = zebatka_wybierz_uklad(main?.current_system)
	if(!cel)
		cel = main?.current_system
	if(!cel)
		message_admins("Kult Zębatki: brak układu na Arkę, prom odlatuje bez niej.")
		nieudana_obrona()
		return
	// Arka niesie własny poziom overmapy (jak okręt graczy), więc jej układ jest wczytany, zanim przyleci załoga
	arka = new /obj/structure/overmap/zebatka/arka()
	cel.add_ship(arka)
	if(!arka.z)
		message_admins("Kult Zębatki: Arka nie dostała miejsca w układzie [cel.name], prom odlatuje bez niej.")
		var/obj/structure/overmap/zebatka/arka/bez_miejsca = arka
		arka = null
		qdel(bez_miejsca)
		nieudana_obrona()
		return
	if(main)
		blokada = new(main)
	arka.zebatka_rozstaw_obrone()
	obrona_koniec = world.time + ZEBATKA_CZAS_OBRONY
	zasob = ZEBATKA_ZASOB_START
	wiadomosc_slugom("Prom jest w Arce w układzie [cel.name]. Siadajcie do konsol skarabeuszy (lewa komora) i maruderów (prawa komora). Skarabeusze budują wartowników i zębatki, maruderzy strzelają włóczniami. Arka musi przetrwać [DisplayTimeText(ZEBATKA_CZAS_OBRONY)].")
	priority_announce("Mosiężna jednostka odczepiła się od kadłuba i skoczyła do układu [cel.name], gdzie wznosi się ogromna struktura. Napęd FTL jest zakłócony przez [DisplayTimeText(ZEBATKA_BLOKADA_FTL)]. Zniszczcie Arkę, zanim minie [DisplayTimeText(ZEBATKA_CZAS_OBRONY)].", "Arka Zębatki", 'sound/magic/clockwork/ark_activation.ogg')
	log_game("Clockcult ark spawned in [cel.name]")

/// Arka nie stanęła na mapie: prom odlatuje ze sługami (remis), zamiast wygrać bez walki
/datum/zebatka/proc/nieudana_obrona()
	zakoncz(ZEBATKA_WYNIK_REMIS)
	priority_announce("Mosiężna jednostka odczepiła się od kadłuba i skoczyła w nadprzestrzeń.", "Anomalia energetyczna")
	for(var/mob/living/L in zebatka_moby_na_promie())
		if(is_servant_of_ratvar(L))
			to_chat(L, span_largebrass("Kompas nie znalazł miejsca na Arkę. Prom skacze w nadprzestrzeń. Wrócicie innym razem."))
			L.ghostize(FALSE)
			qdel(L)
	if(!QDELETED(prom))
		var/obj/structure/overmap/craft = prom
		prom = null
		qdel(craft)

/// Słudzy wracają na prom, pojmani wracają na okręt
/datum/zebatka/proc/zbierz_na_prom()
	var/list/spawns = GLOB.servant_spawns
	for(var/datum/mind/M as anything in GLOB.servants_of_ratvar)
		var/mob/living/L = M.current
		if(!istype(L) || L.stat == DEAD || !get_turf(L) || zebatka_na_promie(L))
			continue
		if(length(spawns))
			try_warp_servant(L, get_turf(pick(spawns)), FALSE)
	for(var/mob/living/L in zebatka_moby_na_promie())
		if(is_servant_of_ratvar(L))
			continue
		L.forceMove(zebatka_bezpieczne_pole_okretu())

/// Prom skacze w nadprzestrzeń po godzinie (albo po zniknięciu okrętu): remis, gdy na pokładzie jest żywy sługa
/datum/zebatka/proc/odlot()
	if(faza >= ZEBATKA_FAZA_ODLICZANIE)
		return
	var/sludzy_na_promie = FALSE
	for(var/mob/living/L in zebatka_moby_na_promie())
		if(L.stat != DEAD && is_servant_of_ratvar(L) && !L.mind?.has_antag_datum(/datum/antagonist/servant_of_ratvar/wasal))
			sludzy_na_promie = TRUE
	zakoncz_wasali()
	zakoncz(sludzy_na_promie ? ZEBATKA_WYNIK_REMIS : ZEBATKA_WYNIK_MALA_PORAZKA)
	priority_announce("Mosiężna jednostka odczepiła się od kadłuba i skoczyła w nadprzestrzeń.", "Anomalia energetyczna")
	for(var/mob/living/L in zebatka_moby_na_promie())
		if(is_servant_of_ratvar(L))
			to_chat(L, span_largebrass("Prom skacze w nadprzestrzeń. Wrócicie innym razem."))
			L.ghostize(FALSE)
			qdel(L)
		else
			L.forceMove(zebatka_bezpieczne_pole_okretu())
	if(!QDELETED(prom))
		var/obj/structure/overmap/craft = prom
		prom = null
		qdel(craft)

/// Prom zniszczony na overmapie albo w Arce
/datum/zebatka/proc/prom_zniszczony()
	prom = null
	if(faza == ZEBATKA_FAZA_KONIEC)
		return
	zakoncz_wasali()
	zakoncz(ZEBATKA_WYNIK_DUZA_PORAZKA)
	priority_announce("Mosiężna jednostka została zniszczona.", "Kult Zębatki")

/// Arka zniszczona: razem z nią prom i wszyscy na nim
/datum/zebatka/proc/arka_zniszczona()
	arka = null
	if(faza == ZEBATKA_FAZA_KONIEC)
		return
	for(var/mob/living/L in zebatka_moby_na_promie())
		if(is_servant_of_ratvar(L))
			L.gib()
		else
			L.forceMove(zebatka_bezpieczne_pole_okretu())
	zakoncz(ZEBATKA_WYNIK_DUZA_PORAZKA)
	priority_announce("Arka Zębatki rozpadła się. Mosiężny prom spłonął razem z nią.", "Kult Zębatki")
	for(var/obj/structure/overmap/zebatka/J as anything in GLOB.zebatka_jednostki.Copy())
		J.zebatka_rozpad()
	if(!QDELETED(prom))
		var/obj/structure/overmap/craft = prom
		prom = null
		qdel(craft)

/// Arka przetrwała: fragment Ratvara przejmuje układ, okręt graczy zostaje wyrzucony, runda się kończy
/datum/zebatka/proc/wygrana()
	zakoncz(ZEBATKA_WYNIK_WYGRANA)
	GLOB.ratvar_risen = TRUE
	send_sound_to_servants(sound('sound/magic/clockwork/ark_activation.ogg'))
	priority_announce("Arka Zębatki otworzyła się. Fragment Ratvara przejmuje układ [cel?.name]. Wszystkie jednostki zostają wyrzucone z układu.", "Kult Zębatki", 'sound/magic/clockwork/ark_activation_sequence.ogg')
	var/obj/structure/overmap/main = SSstar_system.find_main_overmap()
	if(main && main.current_system == cel)
		var/datum/star_system/ucieczka = zebatka_uklad_ucieczki(cel)
		if(ucieczka && main.ftl_drive)
			main.force_jump(ucieczka.name)
	addtimer(VARSET_CALLBACK(SSticker, force_ending, TRUE), 45 SECONDS)

/datum/zebatka/proc/zakoncz(nowy_wynik)
	if(faza == ZEBATKA_FAZA_KONIEC)
		return
	faza = ZEBATKA_FAZA_KONIEC
	wynik = nowy_wynik
	QDEL_NULL(blokada)
	if(kampania)
		zebatka_kampania_wynik(wynik, cel, !arka_atakowana)
	log_game("Clockcult round result: [wynik]")
	message_admins("Kult Zębatki: wynik [wynik].")

/// Wasale tracą więź z kultem (odczepienie promu albo odlot)
/datum/zebatka/proc/zakoncz_wasali()
	for(var/datum/mind/M as anything in GLOB.all_servants_of_ratvar.Copy())
		var/datum/antagonist/servant_of_ratvar/wasal/W = M.has_antag_datum(/datum/antagonist/servant_of_ratvar/wasal)
		if(!W)
			continue
		if(M.current)
			to_chat(M.current, span_userdanger("Tykanie w głowie cichnie. Nie jesteś już wasalem Zębatki."))
		remove_servant_of_ratvar(M, TRUE)

/// Przesłuchanie na kompasie (raz na osobę)
/datum/zebatka/proc/dodaj_torturowanego(mob/living/carbon/human/H)
	if(!H.mind || torturowani[H.mind])
		return FALSE
	torturowani[H.mind] = HAS_TRAIT(H, TRAIT_MINDSHIELD) ? 2 : 1
	return TRUE

/// Ważny przedmiot oddany kompasowi: postęp i mocniejsze inkantacje
/datum/zebatka/proc/dodaj_przedmiot()
	przedmioty++
	GLOB.installed_integration_cogs += ZEBATKA_ZEBATKI_ZA_PRZEDMIOT
	for(var/obj/item/clockwork/clockwork_slab/S as anything in GLOB.clockwork_slabs)
		S.update_integration_cogs()

// ==================== Pomocnicze ====================

/// Czy okręt graczy ma prąd: działa co najmniej ZEBATKA_PROG_PRADU jego APC
/proc/zebatka_okret_ma_prad()
	var/wszystkie = 0
	var/dzialajace = 0
	for(var/obj/machinery/power/apc/A as anything in GLOB.apcs_list)
		if(!is_station_level(A.z))
			continue
		wszystkie++
		if(A.operating && A.cell?.charge > 0 && !(A.machine_stat & (BROKEN|MAINT)))
			dzialajace++
	if(!wszystkie)
		return TRUE
	return dzialajace / wszystkie >= ZEBATKA_PROG_PRADU

/// Zębatki wbite w APC okrętu graczy
/proc/zebatka_zebatki_w_apc()
	. = 0
	for(var/obj/machinery/power/apc/A as anything in GLOB.apcs_list)
		if(A.integration_cog && is_station_level(A.z))
			.++

/// Żywa załoga (ludzie z umysłem, bez sług) na okręcie graczy
/proc/zebatka_liczba_zalogi()
	. = 0
	for(var/mob/living/carbon/human/H in GLOB.carbon_list)
		if(H.stat == DEAD || !H.mind || is_servant_of_ratvar(H) || !is_station_level(H.z))
			continue
		.++

/// Obszary wnętrza promu
/proc/zebatka_obszary_promu()
	. = list()
	var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/P = GLOB.zebatka?.prom
	if(P?.shuttle_port)
		for(var/area/A as anything in P.shuttle_port.shuttle_areas)
			. += A

/proc/zebatka_na_promie(atom/A)
	return istype(get_area(A), /area/shuttle/sabre/arrival/zebatka)

/// Żywe moby na promie, także w szafkach, workach i maszynach (area zawiera tylko to, co leży na polach)
/proc/zebatka_moby_na_promie()
	. = list()
	var/list/obszary = zebatka_obszary_promu()
	if(!length(obszary))
		return
	for(var/mob/living/L as anything in GLOB.mob_living_list)
		if(get_area(L) in obszary)
			. += L

/// Bezpieczne pole na okręcie graczy (dla pojmanych odsyłanych z promu)
/proc/zebatka_bezpieczne_pole_okretu()
	var/list/turfs = get_safe_random_station_turfs(amount = 1)
	if(length(turfs))
		return turfs[1]
	return get_turf(SSmapping.get_station_center())

/// Pusty układ na Arkę: nazwany układ blisko okrętu, bez flot, obiektów i handlarza
/proc/zebatka_wybierz_uklad(datum/star_system/skad)
	var/list/kandydaci = list()
	var/datum/hex/start = GLOB.hexmap?.hex_of_system(skad)
	for(var/datum/star_system/S as anything in SSstar_system.systems)
		if(S == skad || S.hidden || length(S.fleets) || S.trader || length(S.war_facilities) || S.owner == ZEBATKA_FRAKCJA)
			continue
		if(istype(S, /datum/star_system/random/hex_empty))
			continue
		var/odleglosc = 1
		if(start)
			var/datum/hex/H = GLOB.hexmap.hex_of_system(S)
			if(!H || H.sector != start.sector)
				continue
			odleglosc = GLOB.hexmap.distance(start, H)
			if(odleglosc > 3)
				continue
		kandydaci[S] = odleglosc
	if(!length(kandydaci))
		return null
	var/najblizej = INFINITY
	for(var/datum/star_system/S as anything in kandydaci)
		najblizej = min(najblizej, kandydaci[S])
	var/list/najlepsze = list()
	for(var/datum/star_system/S as anything in kandydaci)
		if(kandydaci[S] == najblizej)
			najlepsze += S
	return pick(najlepsze)

/// Układ, do którego zwycięski fragment Ratvara wyrzuca okręt graczy
/proc/zebatka_uklad_ucieczki(datum/star_system/z_ukladu)
	var/datum/hex/H = GLOB.hexmap?.hex_of_system(z_ukladu)
	if(H)
		for(var/datum/hex/N as anything in shuffle(GLOB.hexmap.neighbours(H)))
			if(GLOB.hexmap.blocks(N))
				continue
			var/datum/star_system/S = GLOB.hexmap.system_for(N)
			if(S)
				return S
	for(var/datum/star_system/S as anything in shuffle(SSstar_system.systems))
		if(S != z_ukladu && !S.hidden)
			return S

// ==================== Blokada FTL ====================

/// Okręt graczy nie skoczy FTL przez ZEBATKA_BLOKADA_FTL (wzór: lina harpuna, harpoon.dm)
/datum/zebatka_blokada_ftl
	var/obj/structure/overmap/okret

/datum/zebatka_blokada_ftl/New(obj/structure/overmap/target)
	okret = target
	RegisterSignal(SSdcs, COMSIG_GLOB_CHECK_INTERDICT, PROC_REF(sprawdz))
	QDEL_IN(src, ZEBATKA_BLOKADA_FTL)

/datum/zebatka_blokada_ftl/Destroy(force)
	UnregisterSignal(SSdcs, COMSIG_GLOB_CHECK_INTERDICT)
	if(GLOB.zebatka?.blokada == src)
		GLOB.zebatka.blokada = null
	okret = null
	return ..()

/datum/zebatka_blokada_ftl/proc/sprawdz(datum/source, obj/structure/overmap/interdicted)
	SIGNAL_HANDLER
	if(interdicted == okret)
		return STRONG_INTERDICT

// aq33/AquilaStation#771 - kampania najemników: układ „Trzy szlaki”, wykrywanie, reputacja, kontrakty, sława, przebudzenia

/datum/test_chamber_kit/pr_771
	name = "Najemnicy: mapa, kontrakty i reputacja"
	pr = "aq33/AquilaStation#771"
	description = "Zestaw nie zrzuca przedmiotów: ładuje napęd, kładzie czarną dziurę obok okrętu i pozwala obudzić Pustkę od razu (bez czekania na drugą rundę i 30. minutę). \
		1) Konsola nawigacji: układ „Trzy szlaki” (brama Mediolanum–Guriibuu, szlak handlowy na północy sektora neutralnego bez zagrożeń, Badlands na południu). Teren w sektorze Syndykatu i w Badlands jest nieznany, dopóki okręt tam nie wleci. \
		2) Wykrywanie: kafel obok w pełni, 2 kafle dalej sam rodzaj terenu i „niezidentyfikowany kontakt”, 3 kafle dalej „?”. Kafle poza zasięgiem są ciemniejsze. \
		3) Stocznia (Czanek, Minsky): fregata, krążownik i myśliwce najemników w grafitowo-pomarańczowych barwach, z nazwą AQ. \
		4) Konsola łączności, Status misji: każda z trzech misji ma zleceniodawcę i nazwę kontraktu; pod spodem reputacja kompanii i sława. Kurier dla Półświatka, Czarodziejów albo Mrocznych Sił ma tematyczną przesyłkę. \
		5) Wykonaj misję: ogłoszenie reputacji (+15 zleceniodawca, −10 przeciwnik) i sławy (+1, w sektorze Syndykatu +2). \
		6) Skocz na inny kafel przy czarnej dziurze (na samą dziurę skoczyć się nie da): Pustka się budzi, przychodzi wędrowiec pustki (jeśli są chętni), a Pustka pojawia się w reputacji. 		7) Sława: zajęcie kwatery Syndykatu (stój w jej układzie bez wrogich flot) daje 2 punkty, w Abassi 5, a Syndykat przenosi sztab do innego układu. Stocznie sprzedają też mapy sektora Syndykatu i Badlands."

/datum/test_chamber_kit/pr_771/setup(list/spawned, list/turfs, turf/center, mob/user)
	if(!user)
		return
	var/obj/structure/overmap/main = SSstar_system.find_main_overmap()
	var/datum/hex/here = main?.current_hex()
	if(!here || !GLOB.hex_mercs)
		to_chat(user, "<span class='warning'>Okręt główny nie stoi na kaflu mapy hex.</span>")
		return
	var/obj/machinery/computer/ship/ftl_core/drive = main.ftl_drive
	if(istype(drive))
		drive.progress = drive.req_charge
		drive.active = TRUE
		main.hex_cooldown_until = 0
		main.hex_resume_charging()
	GLOB.hex_mercs.campaign_rounds = max(GLOB.hex_mercs.campaign_rounds, 1)
	GLOB.hex_mercs.awaken_min_time = 0
	// Pustka mogła się obudzić w tej kampanii wcześniej: zestaw usypia ją, żeby dało się sprawdzić przebudzenie
	GLOB.hex_mercs.awakened[HEX_CLIENT_VOID] = FALSE
	var/list/free = GLOB.hexmap.free_neighbours(here)
	if(!length(free))
		to_chat(user, "<span class='warning'>Wokół okrętu nie ma wolnego kafla na czarną dziurę.</span>")
		return
	var/datum/hex/H = pick(free)
	H.set_terrain(HEX_TERRAIN_BLACK_HOLE)
	to_chat(user, "<span class='notice'>Napęd naładowany, czarna dziura na kaflu [H.col],[H.row]. Pustka uśpiona, jej przebudzenie działa od razu.</span>")

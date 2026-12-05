// AQUILA - kwatery główne i koniec kampanii (raport/ftl_mapa_07, ftl_mapa_10 §5 i §9). Wojna frakcji nie kończy się
// utratą kwatery: Nanotrasen po HEX_WAR_END_ROUNDS rundach bez kwatery przenosi sztab na zaplecze (war_retake.dm), a kwaterę
// Syndykatu zdobywa tylko okręt gracza; wtedy Syndykat przenosi sztab do innego swojego układu, a kompania dostaje sławę.
// Kampanię kończy tylko 10. ranga sławy kompanii (war_fame.dm): z końcem rundy powstaje kopia kampanii, mapa gwiezdna
// wraca do domyślnej (jak „Hard Restart + New Campaign” admina), a wynik ogłasza start następnej rundy.

/// Strony, które po kilku rundach bez kwatery przenoszą sztab (kwaterę Syndykatu zdobywa okręt gracza)
GLOBAL_LIST_INIT(hex_war_end_sides, list("nanotrasen"))

/datum/hex_war
	/// Ile rund z rzędu strona kończy bez kwatery głównej
	var/list/hq_lost_rounds = list()
	/// Koniec tej rundy już policzony (zapis kampanii może przyjść więcej niż raz)
	var/round_tallied = FALSE
	/// Tury tej rundy i ile z nich kwatera strony była w rękach wroga (kwatera przechodzi z rąk do rąk co kilka minut,
	/// więc o rundzie decyduje to, kto ją trzymał przez większość rundy, nie stan w chwili zapisu)
	var/round_turns = 0
	var/list/hq_hostile_turns = list()
	/// Kolejne tury, w których okręt gracza stoi w kwaterze Syndykatu bez wrogich flot
	var/capture_turns = 0

/// Czy frakcja trzyma którąś ze swoich kwater (nie zajętą przez wroga)
/datum/hex_war/proc/hq_held(faction)
	for(var/datum/star_system/S as anything in SSstar_system.systems)
		if(S.owner == faction && S.has_facility(HEX_FAC_HQ) && !hex_factions_hostile(faction, S.alignment))
			return TRUE
	return FALSE

/// Co turę: która strona ma kwaterę w rękach wroga (wołane w run_turn). Tura, w której okręt gracza walczy przy kwaterze
/// NT (w jej kaflu albo obok), nie liczy się do rund bez kwatery (war_retake.dm).
/datum/hex_war/proc/track_hq_control(datum/hex/ship_hex)
	round_turns++
	for(var/faction in GLOB.hex_war_end_sides)
		if(hq_held(faction))
			continue
		if(faction == "nanotrasen" && ship_defends(nt_hq_system(), ship_hex))
			continue
		hq_hostile_turns[faction] = (hq_hostile_turns[faction] || 0) + 1

/// Czy strona straciła kwaterę w tej rundzie: wróg trzymał ją przez co najmniej połowę tur (bez tur: stan teraz)
/datum/hex_war/proc/hq_lost_this_round(faction)
	if(!round_turns)
		return !hq_held(faction)
	return (hq_hostile_turns[faction] || 0) * 2 >= round_turns

/// Co turę: okręt gracza w kwaterze Syndykatu (wołane w run_turn)
/datum/hex_war/proc/track_player_capture()
	var/obj/structure/overmap/ship = SSstar_system.find_main_overmap()
	var/datum/star_system/S = ship ? SSstar_system.ships[ship]?["current_system"] : null
	player_capture_step(S, ship?.faction)

/// Krok zdobywania: kwatera Syndykatu bez wrogich flot przez HEX_WAR_PLAYER_CAPTURE_TURNS tur przechodzi na stronę okrętu,
/// a Syndykat przenosi sztab. Zwraca TRUE, gdy kwatera właśnie padła.
/datum/hex_war/proc/player_capture_step(datum/star_system/S, faction)
	if(!S || !faction || S.owner != "syndicate" || !S.has_facility(HEX_FAC_HQ) || !hex_factions_hostile(faction, "syndicate") || hex_factions_hostile("syndicate", S.alignment))
		capture_turns = 0
		return FALSE
	if(length(hex_hostile_fleets_in(S, faction)))
		capture_turns = 0
		return FALSE
	capture_turns++
	if(capture_turns < HEX_WAR_PLAYER_CAPTURE_TURNS)
		priority_announce("Obrona kwatery głównej Syndykatu w układzie [S] rozbita. Utrzymajcie układ jeszcze kilka minut, żeby ją zająć.", "Dowództwo Floty White Rapids")
		return FALSE
	capture_turns = 0
	S.alignment = faction
	var/datum/star_system/new_hq = relocate_syndicate_hq(S)
	log_game("HEXWAR: the player's ship took the Syndicate headquarters in [S], the staff moves to [new_hq || "nowhere"]")
	if(new_hq)
		priority_announce("Kwatera główna Syndykatu w układzie [S] zajęta. Sztab Syndykatu ucieka do układu [new_hq], wojna trwa dalej.", "Dowództwo Floty White Rapids")
	else
		priority_announce("Kwatera główna Syndykatu w układzie [S] zajęta. Syndykat nie ma dokąd przenieść sztabu, ale wojna trwa dalej.", "Dowództwo Floty White Rapids")
	GLOB.hex_mercs?.add_fame(S.name == "Abassi" ? HEX_FAME_CAPITAL : HEX_FAME_SYNDICATE, "zajęcie kwatery Syndykatu w układzie [S]")
	return TRUE

/// Sztab Syndykatu po utracie kwatery: najbliższy układ Syndykatu bez kwatery, najlepiej w tym samym sektorze
/datum/hex_war/proc/relocate_syndicate_hq(datum/star_system/old_hq)
	var/datum/star_system/best
	var/best_score
	for(var/datum/star_system/S as anything in SSstar_system.systems)
		if(S == old_hq || !S.hex || S.hidden || S.owner != "syndicate" || S.has_facility(HEX_FAC_HQ) || hex_factions_hostile("syndicate", S.alignment))
			continue
		var/score = (S.hex.sector == old_hq.hex?.sector) ? GLOB.hexmap.distance(S.hex, old_hq.hex) : 1000
		if(!best || score < best_score)
			best = S
			best_score = score
	if(!best) // kwatera zostaje w zajętym układzie: zdobyć ją znowu można dopiero, gdy Syndykat ją odbije
		return null
	relocate_hq(old_hq, best)
	return best

/// Koniec rundy: liczy rundy bez kwatery; po HEX_WAR_END_ROUNDS rundach Nanotrasen przenosi sztab (war_retake.dm)
/datum/hex_war/proc/round_end_tally()
	var/list/lost_now = list()
	for(var/faction in GLOB.hex_war_end_sides)
		lost_now[faction] = hq_lost_this_round(faction)
	round_turns = 0
	hq_hostile_turns = list()
	for(var/faction in GLOB.hex_war_end_sides)
		if(!lost_now[faction])
			hq_lost_rounds[faction] = 0
			continue
		hq_lost_rounds[faction] = (hq_lost_rounds[faction] || 0) + 1
		log_game("HEXWAR: [faction] ends round [hq_lost_rounds[faction]] in a row without its headquarters")
		if(hq_lost_rounds[faction] >= HEX_WAR_END_ROUNDS && faction == "nanotrasen")
			evacuate_nt_hq()

/// Tekst końca kampanii dla graczy
/proc/hex_war_end_text(result)
	if(result != "fame") // plik końca wojny sprzed kampanii najemników
		return "Wojna frakcji zakończona."
	return "Kampania zakończona: kompania najemników zdobyła [HEX_FAME_WIN]. rangę sławy ([hex_fame_rank_name(HEX_FAME_WIN)])."

/// Koniec kampanii: kopia kampanii, mapa gwiezdna i mapa hex od nowa (z nią reputacja i sława), wynik do ogłoszenia w następnej rundzie
/datum/controller/subsystem/star_system/proc/hex_war_end_campaign(loser)
	var/path = campaign_starmap_path()
	log_game("HEXWAR: the campaign is over ([loser])")
	if(!path || !campaign_backup("koniec-wojny"))
		log_game("HEXWAR: the campaign backup failed, the campaign is kept instead of starting a new one")
		return FALSE
	var/list/result = reset_campaign_starmap(path)
	if(!result["success"])
		log_game("HEXWAR: the starmap reset failed ([result["error"]]), the campaign is kept")
		return FALSE
	campaign_reset_pending = TRUE
	fdel(HEXMAP_SAVE_PATH)
	ship_structure_wipe_all("koniec wojny frakcji")
	fdel(HEX_WAR_END_FILE)
	rustg_file_write(json_encode(list("loser" = loser, "at" = time2text(world.realtime, "YYYY-MM-DD hh:mm:ss"))), HEX_WAR_END_FILE)
	message_admins("Kampania zakończona: kompania zdobyła [HEX_FAME_WIN]. rangę sławy. Następna runda zaczyna nową kampanię (kopia: Server → Campaign Backups).")
	return TRUE

/// Start rundy po zakończonej kampanii: ogłoszenie wyniku i nowej kampanii
/datum/hex_war/proc/announce_war_end()
	if(!fexists(HEX_WAR_END_FILE))
		return
	var/list/data
	try
		data = json_decode(rustg_file_read(HEX_WAR_END_FILE))
	catch
		data = null
	fdel(HEX_WAR_END_FILE)
	if(!islist(data) || !data["loser"])
		return
	priority_announce("[hex_war_end_text(data["loser"])] Rozpoczyna się nowa kampania.", "Dowództwo Floty White Rapids")

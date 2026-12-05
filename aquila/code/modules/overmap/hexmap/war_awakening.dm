// AQUILA - najemnicy: przebudzenie Mrocznych Sił i Pustki oraz skutki reputacji (raport/ftl_mapa_10_najemnicy.md, §4 i §6).
// Pierwsze zatrzymanie przy gwieździe demonów budzi Mroczne Siły, na kaflu obok czarnej dziury Pustkę: najwcześniej w drugiej
// rundzie kampanii i po 30 minutach rundy, raz na kampanię. Przebudzenie odpala midround tej siły, a od tej chwili jest
// ona frakcją z reputacją i kontraktami. Skutki reputacji co rundę: u „Uwielbionych” frakcja raz na rundę przysyła
// pieniądze na konto zaopatrzenia, „Znienawidzeni” dostają jeden najazd jej ludzi, „Wyklęci” dwa.

/// Gwiazda demonów (typ układu z mapy gwiezdnej): tu budzą się Mroczne Siły
/proc/hex_is_demon_star(datum/star_system/S)
	return S?.system_type?["tag"] == "demonstar"

/// Eventy przebudzenia i najazdów frakcji (pierwszy, który może wystartować)
GLOBAL_LIST_INIT(hex_faction_raids, list(
	HEX_CLIENT_UNDERWORLD = list(/datum/round_event_control/pirates, /datum/round_event_control/salvagers),
	HEX_CLIENT_WIZARDS = list(/datum/round_event_control/wizard/cursed_items, /datum/round_event_control/wizard/ghost),
	HEX_CLIENT_DARK = list(/datum/round_event_control/aquila_hex_cult_portal, /datum/round_event_control/aquila_hex_demon_incursion),
	HEX_CLIENT_VOID = list(/datum/round_event_control/voidwalker),
))

/datum/hex_mercs
	/// Ile rund kampanii już się skończyło
	var/campaign_rounds = 0
	/// Najwcześniejsza chwila rundy na przebudzenie
	var/awaken_min_time = HEX_AWAKEN_MIN_TIME
	/// Czy przebudzenie i skutki reputacji odpalają eventy (test sprawdza samą logikę)
	var/trigger_events = TRUE

/datum/hex_mercs/serialize()
	. = ..()
	.["rounds"] = campaign_rounds

/datum/hex_mercs/load(list/saved)
	. = ..()
	if(islist(saved) && isnum(saved["rounds"]))
		campaign_rounds = max(saved["rounds"], 0)

/datum/hex_mercs/round_end()
	. = ..()
	campaign_rounds++

/// Która siła budzi się w tym kaflu (null = żadna)
/proc/hex_awakening_faction(datum/hex/H)
	if(!H)
		return null
	// Na czarną dziurę nie da się skoczyć: Pustkę budzi postój tuż obok niej
	for(var/datum/hex/N as anything in GLOB.hexmap.neighbours(H) + H)
		if(N.terrain == HEX_TERRAIN_BLACK_HOLE)
			return HEX_CLIENT_VOID
	if(hex_is_demon_star(H.system))
		return HEX_CLIENT_DARK
	return null

/// Okręt gracza zatrzymał się w kaflu: może obudzić Mroczne Siły albo Pustkę. Zwraca przebudzoną frakcję.
/datum/hex_mercs/proc/check_awakening(datum/hex/H)
	var/faction = hex_awakening_faction(H)
	if(!faction || awakened[faction] || campaign_rounds < 1)
		return null
	if(world.time - SSticker.round_start_time < awaken_min_time)
		return null
	awakened[faction] = TRUE
	reputation[faction] = GLOB.hex_rep_factions[faction]["start"]
	log_game("HEXMERCS: [faction] awakened at [H.id]")
	if(faction == HEX_CLIENT_DARK)
		priority_announce("Gwiazda w układzie [H.system] pulsuje czerwienią, a sensory łapią modlitwy w języku, którego nikt nie zna. Mroczne Siły się przebudziły i od teraz zlecają kontrakty.", "Kompania najemników")
	else
		priority_announce("Czarna dziura odpowiada na sygnały okrętu. Coś po drugiej stronie was zauważyło: Pustka się przebudziła i od teraz zleca kontrakty.", "Kompania najemników")
	run_faction_event(faction)
	return faction

/// Odpala pierwszy event frakcji, który może wystartować
/datum/hex_mercs/proc/run_faction_event(faction)
	// wyłącznik losowych eventów (werb admina, sandbox) obejmuje też przebudzenia i najazdy, jak eventy z kafli
	if(!trigger_events || SSovermap_mode?.already_ended || !CONFIG_GET(flag/allow_random_events))
		return
	var/players = get_active_player_count(alive_check = TRUE, afk_check = TRUE, human_check = TRUE)
	for(var/path in GLOB.hex_faction_raids[faction])
		var/datum/round_event_control/E = hex_event_control(path)
		if(!E || !hex_event_can_spawn(E, players))
			continue
		log_game("HEXMERCS: [faction] triggers [E.name] ([E.type])")
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(hex_mercs_trigger_event), E)
		return

/// Event frakcji bez minuty startu, jak event z kafla (TriggerEvent śpi na ewentualne anulowanie przez admina)
/proc/hex_mercs_trigger_event(datum/round_event_control/E)
	E.hex_triggered = TRUE
	SSevents.TriggerEvent(E)
	E.hex_triggered = FALSE

/// Skutki reputacji w tej rundzie: frakcja -> "gift" (Uwielbiani), "raid" (Znienawidzeni), "raids" (Wyklęci)
/datum/hex_mercs/proc/planned_effects()
	. = list()
	for(var/faction in GLOB.hex_rep_factions)
		if(!faction_active(faction))
			continue
		switch(tier(faction))
			if(1)
				.[faction] = "gift"
			if(HEX_REP_TIER_HATED)
				if(GLOB.hex_faction_raids[faction])
					.[faction] = "raid"
			if(HEX_REP_TIER_OUTCAST)
				if(GLOB.hex_faction_raids[faction])
					.[faction] = "raids"

/// Start rundy: planuje skutki reputacji (SSticker.OnRoundstart, hex_systems.dm)
/datum/hex_mercs/proc/schedule_round_effects()
	var/list/effects = planned_effects()
	for(var/faction in effects)
		switch(effects[faction])
			if("gift")
				addtimer(CALLBACK(src, PROC_REF(send_gift), faction), HEX_REP_GIFT_TIME)
			if("raid")
				addtimer(CALLBACK(src, PROC_REF(send_raid), faction), HEX_REP_RAID_TIME)
			if("raids")
				addtimer(CALLBACK(src, PROC_REF(send_raid), faction), HEX_REP_RAID_TIME / 2)
				addtimer(CALLBACK(src, PROC_REF(send_raid), faction), HEX_REP_RAID_TIME * 2)

/datum/hex_mercs/proc/send_gift(faction)
	if(SSovermap_mode?.already_ended || tier(faction) != 1)
		return
	var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
	cargo?.adjust_money(HEX_REP_GIFT)
	minor_announce("[hex_rep_faction_name(faction)] przesyła kompanii [HEX_REP_GIFT] kr w uznaniu za dotychczasowe kontrakty. Środki są na koncie zaopatrzenia.", "Kompania najemników")

/datum/hex_mercs/proc/send_raid(faction)
	if(tier(faction) < HEX_REP_TIER_HATED)
		return
	run_faction_event(faction)

/obj/structure/overmap/hex_on_arrival(datum/star_system/S)
	. = ..()
	// po końcu misji przebudzenie (raz na kampanię) przepadłoby bez midroundu
	if(GLOB.hex_mercs && GLOB.hexmap?.built && SSticker.current_state == GAME_STATE_PLAYING && !SSovermap_mode?.already_ended)
		GLOB.hex_mercs.check_awakening(GLOB.hexmap.hex_of_system(S))

/// Eventy czarodzieja startują tylko w trybie czarodzieja; najazd Czarodziejów z mapy hex pomija tę blokadę (reszta warunków zostaje)
/datum/round_event_control/wizard/canSpawnEvent(players_amt, gamemode)
	if(!hex_triggered)
		return ..()
	var/saved_wizardevent = wizardevent
	wizardevent = SSevents.wizardmode
	. = ..()
	wizardevent = saved_wizardevent

// AQUILA - najemnicy (raport/ftl_mapa_10_najemnicy.md): reputacja u frakcji i stan kampanii najemników. Jedna oś
// od −100 do 100, siedem progów. Syndykat jest zawsze wrogi: nie ma u niego reputacji ani kontraktów. Mroczne Siły
// i Pustka mają reputację dopiero po przebudzeniu. Stan trafia do hexmap.json razem z kampanią.

GLOBAL_DATUM(hex_mercs, /datum/hex_mercs)

/// Frakcje z reputacją: nazwa, reputacja na start kampanii, czy wymaga przebudzenia
GLOBAL_LIST_INIT(hex_rep_factions, list(
	HEX_CLIENT_NT = list("name" = "Nanotrasen", "start" = 20, "awaken" = FALSE),
	HEX_CLIENT_UNDERWORLD = list("name" = "Półświatek", "start" = 0, "awaken" = FALSE),
	HEX_CLIENT_WIZARDS = list("name" = "Czarodzieje", "start" = 0, "awaken" = FALSE),
	HEX_CLIENT_DARK = list("name" = "Mroczne Siły", "start" = 0, "awaken" = TRUE),
	HEX_CLIENT_VOID = list("name" = "Pustka", "start" = 0, "awaken" = TRUE),
))

/// Progi reputacji od najwyższego: dolna granica i nazwa
GLOBAL_LIST_INIT(hex_rep_tiers, list(
	list(75, "Uwielbiani"),
	list(40, "Lubiani"),
	list(15, "Akceptowani"),
	list(-14, "Neutralni"),
	list(-39, "Nielubiani"),
	list(-74, "Znienawidzeni"),
	list(-100, "Wyklęci"),
))

/datum/hex_mercs
	/// frakcja (HEX_CLIENT_*) -> reputacja
	var/list/reputation = list()
	/// Przebudzone siły (HEX_CLIENT_DARK, HEX_CLIENT_VOID) -> TRUE
	var/list/awakened = list()

/datum/hex_mercs/New()
	. = ..()
	for(var/faction in GLOB.hex_rep_factions)
		reputation[faction] = GLOB.hex_rep_factions[faction]["start"]

/datum/hex_mercs/proc/serialize()
	return list("reputation" = reputation, "awakened" = awakened)

/datum/hex_mercs/proc/load(list/saved)
	if(!islist(saved))
		return
	if(islist(saved["reputation"]))
		for(var/faction in saved["reputation"])
			if(GLOB.hex_rep_factions[faction] && isnum(saved["reputation"][faction]))
				reputation[faction] = clamp(saved["reputation"][faction], HEX_REP_MIN, HEX_REP_MAX)
	if(islist(saved["awakened"]))
		for(var/faction in saved["awakened"])
			if(GLOB.hex_rep_factions[faction]?["awaken"])
				awakened[faction] = TRUE

/// Czy frakcja jest w grze (przebudzone siły dopiero po przebudzeniu)
/datum/hex_mercs/proc/faction_active(faction)
	var/list/info = GLOB.hex_rep_factions[faction]
	if(!info)
		return FALSE
	return !info["awaken"] || awakened[faction]

/datum/hex_mercs/proc/get_rep(faction)
	return reputation[faction] || 0

/// Zmienia reputację; zwraca nową wartość
/datum/hex_mercs/proc/adjust_rep(faction, amount)
	if(!faction_active(faction))
		return 0
	var/old_tier = hex_rep_tier_name(get_rep(faction))
	reputation[faction] = clamp(get_rep(faction) + amount, HEX_REP_MIN, HEX_REP_MAX)
	var/new_tier = hex_rep_tier_name(reputation[faction])
	if(new_tier != old_tier)
		log_game("HEXMERCS: reputation with [faction] is now [new_tier] ([reputation[faction]])")
	return reputation[faction]

/// Próg reputacji frakcji (indeks w hex_rep_tiers: 1 = Uwielbiani, 7 = Wyklęci)
/datum/hex_mercs/proc/tier(faction)
	return hex_rep_tier_index(get_rep(faction))

/proc/hex_rep_tier_index(value)
	for(var/i in 1 to length(GLOB.hex_rep_tiers))
		if(value >= GLOB.hex_rep_tiers[i][1])
			return i
	return length(GLOB.hex_rep_tiers)

/proc/hex_rep_tier_name(value)
	return GLOB.hex_rep_tiers[hex_rep_tier_index(value)][2]

/proc/hex_rep_faction_name(faction)
	return GLOB.hex_rep_factions[faction]?["name"] || faction

/// Reputacja do okna konsoli łączności
/datum/hex_mercs/proc/rep_ui_data()
	. = list()
	for(var/faction in GLOB.hex_rep_factions)
		if(!faction_active(faction))
			continue
		var/value = get_rep(faction)
		. += list(list(
			"id" = faction,
			"name" = hex_rep_faction_name(faction),
			"value" = value,
			"tier" = hex_rep_tier_name(value),
			"tier_index" = hex_rep_tier_index(value),
		))

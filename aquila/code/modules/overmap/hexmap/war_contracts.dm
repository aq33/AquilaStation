// AQUILA - najemnicy: kontrakty (raport/ftl_mapa_10_najemnicy.md, „Misje = kontrakty”). Misje z wyboru kapitana
// (mission_choice.dm) dostają zleceniodawcę: frakcję z wariantem tej misji, u której kompania nie jest „Wyklęta”.
// Wariant zmienia nazwę w konsoli, odprawę i u Kuriera jeden ładunek; warunek wykonania zostaje ten sam. Wykonany
// kontrakt: +15 u zleceniodawcy, −10 u przeciwnika. Niewykonany do końca rundy: −5 u zleceniodawcy.

/// Warianty kontraktów: config_tag misji -> zleceniodawca -> nazwa wariantu, odprawa, przeciwnicy, ładunek Kuriera
GLOBAL_LIST_INIT(hex_contract_variants, list(
	"courier" = list(
		HEX_CLIENT_NT = list("title" = "Zaopatrzenie placówek", "brief" = "Nanotrasen płaci za dowóz zaopatrzenia do swoich placówek.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Przemyt broni", "brief" = "Półświatek zleca przerzut nielegalnej broni. Jedna ze skrzyń nie może wpaść w ręce patroli Nanotrasen.", "rivals" = list(HEX_CLIENT_NT), "cargo" = /datum/overmap_objective/cargo/transfer/aquila_contract/weapons),
		HEX_CLIENT_WIZARDS = list("title" = "Przesyłka do wieży", "brief" = "Czarodzieje z Zeta Reticuli zamawiają przewóz zapieczętowanej paczki. Nie otwierać.", "rivals" = list(HEX_CLIENT_DARK), "cargo" = /datum/overmap_objective/cargo/transfer/aquila_contract/wizard),
		HEX_CLIENT_DARK = list("title" = "Dary dla ołtarza", "brief" = "Wyznawcy Mrocznych Sił płacą za przewóz przedmiotów kultu do swojego ołtarza.", "rivals" = list(HEX_CLIENT_NT, HEX_CLIENT_WIZARDS), "cargo" = /datum/overmap_objective/cargo/transfer/aquila_contract/cult),
	),
	"derelict" = list(
		HEX_CLIENT_NT = list("title" = "Oczyszczenie stacji", "brief" = "Nanotrasen chce odzyskać opuszczoną stację: oczyśćcie ją i zabierzcie czarną skrzynkę.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Skok na wrak", "brief" = "Półświatek wie, co zostało na opuszczonej stacji, i chce to mieć przed Nanotrasen.", "rivals" = list(HEX_CLIENT_NT)),
		HEX_CLIENT_WIZARDS = list("title" = "Artefakt dla wieży", "brief" = "Czarodzieje wyczuli na opuszczonej stacji artefakt i płacą za jego odzyskanie.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_DARK = list("title" = "Relikwia", "brief" = "Mroczne Siły szukają relikwii ukrytej na opuszczonej stacji.", "rivals" = list(HEX_CLIENT_NT, HEX_CLIENT_WIZARDS)),
	),
	"expedition" = list(
		HEX_CLIENT_NT = list("title" = "Skarbiec korporacji", "brief" = "Nanotrasen wysyła was po zawartość zapomnianego skarbca korporacji.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Skok na skarbiec", "brief" = "Półświatek zleca skok na skarbiec, zanim zabierze go Nanotrasen.", "rivals" = list(HEX_CLIENT_NT)),
		HEX_CLIENT_WIZARDS = list("title" = "Zapomniana biblioteka", "brief" = "Czarodzieje szukają ksiąg z zapomnianej biblioteki.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_DARK = list("title" = "Grobowiec", "brief" = "Mroczne Siły chcą otwarcia dawnego grobowca.", "rivals" = list(HEX_CLIENT_WIZARDS)),
		HEX_CLIENT_VOID = list("title" = "Echo Pustki", "brief" = "Pustka wzywa was do ruin, w których coś słyszy wołanie z drugiej strony.", "rivals" = list(HEX_CLIENT_WIZARDS)),
	),
	"planet_survey" = list(
		HEX_CLIENT_NT = list("title" = "Rozpoznanie pod kopalnię", "brief" = "Nanotrasen planuje kopalnię i potrzebuje danych z powierzchni planety.", "rivals" = list(HEX_CLIENT_WIZARDS)),
		HEX_CLIENT_WIZARDS = list("title" = "Miejsce mocy", "brief" = "Czarodzieje wyczuli na planecie miejsce mocy i chcą je zbadać.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_DARK = list("title" = "Skażona ziemia", "brief" = "Mroczne Siły chcą wiedzieć, jak daleko sięga skażenie planety.", "rivals" = list(HEX_CLIENT_WIZARDS)),
		HEX_CLIENT_VOID = list("title" = "Szczelina", "brief" = "Pustka szuka na planecie miejsca, gdzie rzeczywistość jest cienka.", "rivals" = list(HEX_CLIENT_WIZARDS)),
	),
	"planet_evacuation" = list(
		HEX_CLIENT_NT = list("title" = "Ewakuacja kolonistów", "brief" = "Nanotrasen płaci za ewakuację swoich kolonistów.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Przerzut ludzi gangu", "brief" = "Półświatek zleca wywiezienie swoich ludzi z planety, zanim dopadnie ich Nanotrasen.", "rivals" = list(HEX_CLIENT_NT)),
		HEX_CLIENT_WIZARDS = list("title" = "Uczniowie akademii", "brief" = "Czarodzieje proszą o ewakuację uczniów swojej akademii.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_DARK = list("title" = "Wyznawcy", "brief" = "Mroczne Siły płacą za wywiezienie swoich wyznawców.", "rivals" = list(HEX_CLIENT_NT)),
	),
	"planet_drill" = list(
		HEX_CLIENT_NT = list("title" = "Dane geologiczne", "brief" = "Nanotrasen potrzebuje rdzeni z odwiertu.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Nielegalna kopalnia", "brief" = "Półświatek chce urobku z odwiertu bez wiedzy Nanotrasen.", "rivals" = list(HEX_CLIENT_NT)),
		HEX_CLIENT_WIZARDS = list("title" = "Kryształy many", "brief" = "Czarodzieje płacą za kryształy z głębi planety.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_DARK = list("title" = "Krwawy kamień", "brief" = "Mroczne Siły chcą kamienia, który leży głęboko pod powierzchnią.", "rivals" = list(HEX_CLIENT_WIZARDS)),
		HEX_CLIENT_VOID = list("title" = "Ciemna materia", "brief" = "Pustka chce tego, co odwiert wyciągnie z pustych komór pod skorupą.", "rivals" = list(HEX_CLIENT_WIZARDS)),
	),
	"planet_excavation" = list(
		HEX_CLIENT_NT = list("title" = "Wykopaliska dla nauki", "brief" = "Nanotrasen płaci za artefakty i skamieliny z wykopalisk.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Rabunek wykopalisk", "brief" = "Półświatek chce artefaktów z wykopalisk na czarny rynek.", "rivals" = list(HEX_CLIENT_NT)),
		HEX_CLIENT_WIZARDS = list("title" = "Relikwie dawnych magów", "brief" = "Czarodzieje szukają reliktów zakopanych pod powierzchnią planety.", "rivals" = list(HEX_CLIENT_DARK)),
		HEX_CLIENT_DARK = list("title" = "Zakopany ołtarz", "brief" = "Mroczne Siły chcą wydobyć to, co ktoś kiedyś zakopał na tej planecie.", "rivals" = list(HEX_CLIENT_WIZARDS)),
		HEX_CLIENT_VOID = list("title" = "Kości z Pustki", "brief" = "Pustka chce szczątków istot, które przyszły z drugiej strony.", "rivals" = list(HEX_CLIENT_WIZARDS)),
	),
	"boarding" = list(
		HEX_CLIENT_NT = list("title" = "Abordaż dla floty", "brief" = "Nanotrasen płaci za zdobycie okrętu Syndykatu.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Łup dla Tortugi", "brief" = "Półświatek chce okrętu Syndykatu dla Tortugi.", "rivals" = list(HEX_CLIENT_NT)),
	),
	"station_boarding" = list(
		HEX_CLIENT_NT = list("title" = "Zdobycie stacji", "brief" = "Nanotrasen płaci za zajęcie stacji Syndykatu.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
		HEX_CLIENT_UNDERWORLD = list("title" = "Baza dla Tortugi", "brief" = "Półświatek chce stacji Syndykatu na nową bazę.", "rivals" = list(HEX_CLIENT_NT)),
	),
	"patrol" = list(
		HEX_CLIENT_NT = list("title" = "Patrol", "brief" = "Nanotrasen wynajmuje was do patrolu.", "rivals" = list(HEX_CLIENT_UNDERWORLD)),
	),
	"hardmode" = list(
		HEX_CLIENT_NT = list("title" = "Kontrakt wojenny", "brief" = "Nanotrasen wynajmuje was do szturmu na Dolos.", "rivals" = list()),
	),
	"armada" = list(
		HEX_CLIENT_NT = list("title" = "Kontrakt wojenny", "brief" = "Nanotrasen wynajmuje was do obrony przed armadą.", "rivals" = list()),
	),
	"conquest" = list(
		HEX_CLIENT_NT = list("title" = "Kontrakt wojenny", "brief" = "Nanotrasen wynajmuje was do podboju.", "rivals" = list()),
	),
))

/datum/controller/subsystem/overmap_mode
	/// Zleceniodawcy misji do wyboru: typ misji -> HEX_CLIENT_*
	var/list/contract_clients = list()

/datum/overmap_gamemode
	/// Zleceniodawca kontraktu (HEX_CLIENT_*), null = misja bez zleceniodawcy
	var/contract_client
	/// Kontrakt już rozliczony (wykonany albo nie)
	var/contract_settled = FALSE

/// Warianty misji tego typu albo null
/proc/hex_contract_variants_for(datum/overmap_gamemode/mode_type)
	return GLOB.hex_contract_variants[initial(mode_type.config_tag)]

/// Wariant kontraktu (lista z GLOB.hex_contract_variants) albo null
/proc/hex_contract_variant(datum/overmap_gamemode/mode_type, client)
	var/list/variants = hex_contract_variants_for(mode_type)
	return client && variants ? variants[client] : null

/// Losuje zleceniodawcę misji spośród frakcji w grze, u których kompania nie jest „Wyklęta”
/proc/hex_roll_contract_client(datum/overmap_gamemode/mode_type)
	var/list/variants = hex_contract_variants_for(mode_type)
	if(!length(variants) || !GLOB.hex_mercs)
		return null
	var/list/eligible = list()
	for(var/client in variants)
		if(GLOB.hex_mercs.faction_active(client) && GLOB.hex_mercs.tier(client) < HEX_REP_TIER_OUTCAST)
			eligible += client
	return length(eligible) ? pick(eligible) : null

/// Zleceniodawca misji do wyboru (losowany raz na typ misji)
/datum/controller/subsystem/overmap_mode/proc/contract_client_for(mode_type)
	if(!(mode_type in contract_clients))
		contract_clients[mode_type] = hex_roll_contract_client(mode_type)
	return contract_clients[mode_type]

/// Nazwa misji w konsoli z wariantem zleceniodawcy
/datum/controller/subsystem/overmap_mode/proc/contract_choice_data(mode_type)
	var/client = contract_client_for(mode_type)
	var/list/variant = hex_contract_variant(mode_type, client)
	if(!variant)
		return list()
	return list(
		"client" = client,
		"client_name" = hex_rep_faction_name(client),
		"contract" = variant["title"],
		"reputation" = hex_rep_tier_name(GLOB.hex_mercs.get_rep(client)),
	)

/// Misja staje się kontraktem: zleceniodawca, odprawa i ładunek z wariantu
/datum/controller/subsystem/overmap_mode/proc/activate_contract()
	if(!mode || !GLOB.hexmap?.built || mode.contract_client || mode.contract_settled)
		return
	var/client = contract_client_for(mode.type)
	var/list/variant = hex_contract_variant(mode.type, client)
	if(!variant)
		return
	mode.contract_client = client
	mode.brief = "Zleceniodawca: [hex_rep_faction_name(client)]. [variant["title"]]: [variant["brief"]] [mode.brief]"
	var/cargo_type = variant["cargo"]
	if(cargo_type)
		mode.add_contract_cargo(cargo_type)
	log_game("HEXMERCS: contract [mode.config_tag] for [client] ([variant["title"]])")

/// Kurier dla innego zleceniodawcy niż NT: jeden ładunek (przekazanie albo darowizna) zastępuje tematyczna przesyłka
/datum/overmap_gamemode/proc/add_contract_cargo(cargo_type)
	for(var/datum/overmap_objective/cargo/O in objectives)
		if(O.instanced)
			continue
		objectives -= O
		qdel(O)
		break
	objectives += new cargo_type()

/// Nazwa frakcji w odprawie (hook w announce_objectives(), overmap_mode.dm, AQ EDIT)
/datum/overmap_gamemode/proc/contract_faction_name()
	return contract_client ? hex_rep_faction_name(contract_client) : capitalize(starting_faction)

/// Rozlicza kontrakt raz: wykonany daje reputację u zleceniodawcy i zabiera ją przeciwnikom, niewykonany zabiera trochę
/datum/overmap_gamemode/proc/settle_contract(success)
	if(contract_settled || !GLOB.hex_mercs)
		return
	contract_settled = TRUE
	if(!contract_client)
		return
	var/list/variant = hex_contract_variant(type, contract_client)
	var/client_name = hex_rep_faction_name(contract_client)
	if(!success)
		GLOB.hex_mercs.adjust_rep(contract_client, HEX_REP_CONTRACT_FAIL)
		minor_announce("Kontrakt dla frakcji [client_name] nie został wykonany. Reputacja: [hex_rep_tier_name(GLOB.hex_mercs.get_rep(contract_client))].", "Kompania najemników")
		return
	GLOB.hex_mercs.adjust_rep(contract_client, HEX_REP_CONTRACT_WIN)
	for(var/rival in variant?["rivals"])
		GLOB.hex_mercs.adjust_rep(rival, HEX_REP_CONTRACT_RIVAL)
	minor_announce("Kontrakt dla frakcji [client_name] wykonany. Reputacja: [hex_rep_tier_name(GLOB.hex_mercs.get_rep(contract_client))].", "Kompania najemników")

// statusy celów z overmap_mode.dm (tam #undef na końcu pliku)
#define STATUS_COMPLETED 1
#define STATUS_FAILED 2
#define STATUS_OVERRIDE 3

/// Czy cele misji są naprawdę wykonane, jak w check_completion(): wymuszony powrót po przypomnieniach woła victory() bez nich
/datum/overmap_gamemode/proc/objectives_done()
	for(var/datum/overmap_objective/O in objectives)
		if(O.status == STATUS_OVERRIDE)
			return TRUE
	for(var/datum/overmap_objective/O in objectives)
		if(O.status == STATUS_COMPLETED || (O.status == STATUS_FAILED && !O.ignore_check))
			continue
		return FALSE
	return TRUE

#undef STATUS_COMPLETED
#undef STATUS_FAILED
#undef STATUS_OVERRIDE

/datum/overmap_gamemode/victory()
	settle_contract(objectives_done())
	return ..()

/datum/overmap_gamemode/defeat()
	settle_contract(FALSE)
	return ..()

/// Cele misji powstają w świecie: przed tym misja staje się kontraktem (start rundy, wybór kapitana, kolejna misja)
/datum/controller/subsystem/overmap_mode/instance_objectives()
	if(!mission_choice_pending)
		activate_contract()
	return ..()

/// Kurier NT nie losuje przesyłek zleceniodawców: dostaje je tylko wariant kontraktu
/datum/overmap_gamemode/courier/New()
	. = ..()
	random_objectives -= typesof(/datum/overmap_objective/cargo/transfer/aquila_contract)

/// Kolejna misja z wyboru: zleceniodawcy losowani od nowa, reputacja mogła się zmienić
/datum/controller/subsystem/overmap_mode/request_additional_objectives()
	if(!extension_choice_pending)
		contract_clients = list()
	return ..()

/// Koniec rundy: niewykonany kontrakt kosztuje reputację (hook w save(), hex_persistence.dm)
/datum/hex_mercs/proc/round_end()
	var/datum/overmap_gamemode/M = SSovermap_mode.mode
	if(M && !M.contract_settled && !SSovermap_mode.objectives_completed)
		M.settle_contract(FALSE)

/// Konsola łączności: zleceniodawca przy każdej misji do wyboru i reputacja kompanii
/obj/machinery/computer/communications/ui_data(mob/user)
	. = ..()
	if(!.["authenticated"] || !GLOB.hex_mercs || !GLOB.hexmap?.built)
		return
	.["reputation"] = GLOB.hex_mercs.rep_ui_data()
	for(var/list/choice in .["mission_choices"])
		var/mode_type = text2path(choice["id"])
		if(mode_type)
			choice += SSovermap_mode.contract_choice_data(mode_type)

// ===== ładunki Kuriera z wariantów =====

/datum/overmap_objective/cargo/transfer/aquila_contract
	name = "Dostarcz przesyłkę zleceniodawcy"
	desc = "Dostarcz przesyłkę zleceniodawcy"
	crate_name = "Przesyłka zleceniodawcy"
	/// Przedmiot w zapieczętowanej skrzyni
	var/item_type = /obj/item/documents

/datum/overmap_objective/cargo/transfer/aquila_contract/New()
	var/datum/freight_type/single/object/C = new /datum/freight_type/single/object(item_type)
	C.send_prepackaged_item = TRUE
	C.allow_replacements = FALSE
	C.overmap_objective = src
	send_to_station_pickup_point = TRUE
	freight_type_group = new(list(C))

/datum/overmap_objective/cargo/transfer/aquila_contract/weapons
	name = "Przemyć broń"
	desc = "Przemyć skrzynię broni dla Półświatka"
	crate_name = "Skrzynia „części maszyn”"
	item_type = /obj/item/gun/ballistic/automatic/pistol

/datum/overmap_objective/cargo/transfer/aquila_contract/wizard
	name = "Dostarcz paczkę do wieży"
	desc = "Dostarcz zapieczętowaną paczkę czarodziejów"
	crate_name = "Zapieczętowana paczka z wieży"
	item_type = /obj/item/clothing/head/wizard

/datum/overmap_objective/cargo/transfer/aquila_contract/cult
	name = "Dostarcz dary dla ołtarza"
	desc = "Dostarcz przedmioty kultu Mrocznych Sił"
	crate_name = "Skrzynia darów"
	item_type = /obj/item/book/codex_gigas

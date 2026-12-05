// AQUILA - najemnicy: sława kompanii (raport/ftl_mapa_10_najemnicy.md, §5). Każda wykonana misja daje punkt, misja
// w sektorze Syndykatu albo atak na Rubikon dwa, zajęcie kwatery Syndykatu w Abassi pięć (inna kwatera Syndykatu dwa).
// Punkt to ranga; 10. ranga kończy kampanię: z końcem rundy mapa, wojna i reputacja zaczynają się od nowa.

/// Rangi sławy: indeks = punkty + 1
GLOBAL_LIST_INIT(hex_fame_ranks, list(
	"Nikt",
	"Żółtodzioby",
	"Nowicjusze",
	"Znani w portach",
	"Zaprawieni",
	"Weterani",
	"Wzięci",
	"Sławni",
	"Legendarni",
	"Bohaterowie sektora",
	"Nieśmiertelni",
))

/datum/hex_mercs
	/// Punkty sławy kompanii
	var/fame = 0

/datum/hex_mercs/serialize()
	. = ..()
	.["fame"] = fame

/datum/hex_mercs/load(list/saved)
	. = ..()
	if(islist(saved) && isnum(saved["fame"]))
		fame = clamp(saved["fame"], 0, HEX_FAME_WIN)

/proc/hex_fame_rank_name(points)
	return GLOB.hex_fame_ranks[clamp(points, 0, HEX_FAME_WIN) + 1]

/// Czy kompania zdobyła sławę, która kończy kampanię
/datum/hex_mercs/proc/campaign_won()
	return fame >= HEX_FAME_WIN

/// Dodaje sławę i ogłasza nową rangę; po 10. randze kampania kończy się z końcem rundy
/datum/hex_mercs/proc/add_fame(points, reason)
	if(points <= 0 || campaign_won())
		return
	fame = min(fame + points, HEX_FAME_WIN)
	log_game("HEXMERCS: +[points] fame ([reason]), now [fame]")
	if(campaign_won())
		priority_announce("Kompania zdobyła sławę: [reason]. Ranga: [hex_fame_rank_name(fame)]. Kampania zakończy się z końcem rundy, następna zacznie nową.", "Kompania najemników")
		return
	minor_announce("Sława kompanii: +[points] ([reason]). Ranga: [hex_fame_rank_name(fame)] ([fame]/[HEX_FAME_WIN]).", "Kompania najemników")

/datum/overmap_gamemode
	/// Sława za tę misję już przyznana
	var/fame_awarded = FALSE

/// Punkty sławy za wykonaną misję: w sektorze Syndykatu albo przy ataku na Rubikon dwa, inaczej jeden
/datum/overmap_gamemode/proc/mission_fame()
	for(var/datum/overmap_objective/clear_system/rubicon/O in objectives)
		return HEX_FAME_SYNDICATE
	var/obj/structure/overmap/ship = SSstar_system.find_main_overmap()
	if(ship?.current_hex()?.sector == HEX_SECTOR_SYNDICATE)
		return HEX_FAME_SYNDICATE
	return HEX_FAME_MISSION

/datum/overmap_gamemode/victory()
	if(!fame_awarded && GLOB.hex_mercs && GLOB.hexmap?.built && objectives_done())
		fame_awarded = TRUE
		GLOB.hex_mercs.add_fame(mission_fame(), "misja [mission_choice_name(type)]")
	return ..()

/// Atak na Rubikon po wykonanej misji to osobna misja: znów daje sławę
/datum/controller/subsystem/overmap_mode/finish_extension_choice(choice, mob/chooser)
	var/rubicon = extension_choice_pending && choice == "rubicon" && (choice in extension_choices)
	. = ..()
	if(rubicon && mode)
		mode.fame_awarded = FALSE

/// Cele przydzielone przez dowództwo (bez wyboru kapitana albo z głosowania) dochodzą do tego samego trybu: to nowa misja
/datum/controller/subsystem/overmap_mode/request_additional_objectives()
	. = ..()
	if(mode && !extension_choice_pending)
		mode.fame_awarded = FALSE

/// Konsola łączności: sława i ranga kompanii obok reputacji
/obj/machinery/computer/communications/ui_data(mob/user)
	. = ..()
	if(!.["authenticated"] || !GLOB.hex_mercs || !GLOB.hexmap?.built)
		return
	.["fame"] = GLOB.hex_mercs.fame
	.["fame_rank"] = hex_fame_rank_name(GLOB.hex_mercs.fame)
	.["fame_win"] = HEX_FAME_WIN

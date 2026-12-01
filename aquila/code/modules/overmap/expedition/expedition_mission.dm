// AQUILA - misja overmapy „Wyprawa” (plan wybranych pomysłów, etap D 15). Okręt odwiedza po kolei EXPEDITION_STOPS placówek:
// najpierw losowe ruiny z zagadkami, na końcu skarbiec. Każda placówka to mała mapa (aquila/_maps/templates/expedition/)
// wczytana na nowym poziomie Z i stacja na overmapie w układzie z mapy hex, jak „Opuszczona stacja” (derelict_ruin.dm).
// Rozwiązanie zagadki otwiera dostęp do rdzenia danych; jego odczyt zalicza przystanek i dopiero wtedy powstaje kolejny.

/// Ile placówek odwiedza wyprawa (ostatnia to zawsze skarbiec)
#define EXPEDITION_STOPS 3

// Kopie definicji z overmap_mode.dm, które są tam #undef na końcu pliku
#define STATUS_INPROGRESS 0
#define STATUS_COMPLETED 1
#define REMINDER_COMBAT_DELAY 2

/// Trwające wyprawy (rdzeń danych szuka tu swojej)
GLOBAL_LIST_EMPTY(expedition_missions)

/datum/overmap_gamemode/expedition
	name = "Wyprawa"
	config_tag = "expedition"
	desc = "Tryb wyprawy – przelecieć przez kolejne placówki z zagadkami i otworzyć skarbiec na końcu"
	brief = "Wywiad namierzył szlak starych placówek, które prowadzą do zapomnianego skarbca korporacji. Każda placówka ma zabezpieczenie, a za nim rdzeń danych ze współrzędnymi kolejnej. Dolatujcie promem desantowym albo myśliwcem z napędem FTL i komputerem dokowania."
	starting_system = "Argo"
	starting_faction = "nanotrasen"
	objective_reminder_setting = REMINDER_COMBAT_DELAY
	combat_delay = 10 MINUTES
	selection_weight = 4
	required_players = 5
	fixed_objectives = list(/datum/overmap_objective/expedition)

/// Placówka wyprawy na overmapie: jak opuszczona stacja (dokowanie, lądowanie promu)
/obj/structure/overmap/derelict_ruin/expedition
	name = "placówka"
	desc = "Mała, cicha placówka. Czujniki wykrywają słabe zasilanie zabezpieczeń."
	color = "#9fb4c8"

/datum/overmap_objective/expedition
	name = "Wyprawa"
	desc = "Przelecieć przez placówki z zagadkami i otworzyć skarbiec."
	brief = "Dolećcie do placówek z zagadkami i otwórzcie skarbiec na końcu szlaku."
	/// Szablony placówek po kolei (/datum/map_template/expedition_ruin)
	var/list/stop_templates
	/// Numer bieżącego przystanku (od 1)
	var/stop_index = 0
	var/datum/star_system/target_system
	var/obj/structure/overmap/derelict_ruin/expedition/target_site
	/// Poziom Z bieżącej placówki (null, póki się buduje)
	var/site_z
	/// Nazwa bieżącej placówki
	var/site_name
	var/payout = 30000
	var/research_payout = 8000
	/// FALSE w teście: bez poziomów Z i stacji na overmapie
	var/generate_sites = TRUE
	/// Co ile ponawiać szukanie układu, gdy dla przystanku nie ma wolnego
	var/retry_delay = 2 MINUTES

/datum/overmap_objective/expedition/New()
	. = ..()
	var/list/pool = subtypesof(/datum/map_template/expedition_ruin) - /datum/map_template/expedition_ruin/vault
	stop_templates = list()
	while(length(stop_templates) < EXPEDITION_STOPS - 1 && length(pool))
		stop_templates += pick_n_take(pool)
	stop_templates += /datum/map_template/expedition_ruin/vault
	GLOB.expedition_missions += src

/datum/overmap_objective/expedition/Destroy()
	GLOB.expedition_missions -= src
	target_site = null
	target_system = null
	return ..()

/datum/overmap_objective/expedition/instance()
	. = ..()
	next_stop()

/// Wyznacza kolejną placówkę: układ na mapie hex, stację na overmapie i mapę na nowym poziomie Z.
/// Bez wolnego układu nie kończy misji, tylko ponawia szukanie co retry_delay. Zwraca TRUE, gdy placówka powstała.
/datum/overmap_objective/expedition/proc/next_stop(datum/star_system/previous, retried = FALSE)
	if(status != STATUS_INPROGRESS || stop_index >= length(stop_templates))
		return FALSE
	var/datum/map_template/expedition_ruin/template_type = stop_templates[stop_index + 1]
	var/datum/star_system/found = pick_expedition_system()
	if(!found)
		// Załoga widzi w odprawie, że czeka na współrzędne, a nie dawną placówkę
		brief = "Wyprawa: placówka [stop_index + 1] z [length(stop_templates)]. Dowództwo floty szuka jeszcze układu z jej współrzędnymi; odprawa zmieni się, gdy go znajdzie."
		message_admins("Cel [name] nie znajduje układu dla placówki [stop_index + 1], ponowi szukanie za [DisplayTimeText(retry_delay)].")
		addtimer(CALLBACK(src, PROC_REF(next_stop), previous, TRUE), retry_delay)
		return FALSE
	stop_index++
	site_z = null
	site_name = initial(template_type.site_name)
	target_system = found
	update_brief()
	var/announcement = stop_announcement(previous, retried)
	if(announcement)
		priority_announce(announcement, "Dowództwo floty")
	if(!generate_sites)
		return TRUE
	target_site = instance_overmap(/obj/structure/overmap/derelict_ruin/expedition)
	target_site.name = site_name
	target_system.add_ship(target_site)
	target_system.objective_sector = TRUE
	INVOKE_ASYNC(src, PROC_REF(generate_site), template_type)
	return TRUE

/// Ogłoszenie współrzędnych nowej placówki: po rdzeniu danych z poprzedniej albo po udanym ponownym szukaniu układu
/// (także dla pierwszej placówki, której odprawa do tej pory mówiła tylko o szukaniu). Null przy pierwszej od razu znalezionej.
/datum/overmap_objective/expedition/proc/stop_announcement(datum/star_system/previous, retried)
	if(previous)
		return "Odczytano rdzeń danych w układzie [previous]. Współrzędne kolejnej placówki: [site_name] w układzie [target_system]."
	if(retried)
		return "Dowództwo floty ustaliło współrzędne placówki [stop_index] z [length(stop_templates)]: [site_name] w układzie [target_system]."

/datum/overmap_objective/expedition/proc/update_brief()
	brief = "Wyprawa, placówka [stop_index] z [length(stop_templates)]: [site_name] w układzie [target_system]. Dolećcie promem desantowym albo myśliwcem z napędem FTL i komputerem dokowania (śluza jest od zachodu). Zwolnijcie zabezpieczenia według terminala instrukcji i odczytajcie rdzeń danych. Nagroda za całą wyprawę: [payout] kr i [research_payout] punktów badań."

/// Jak przy opuszczonej stacji: mapa hex, a bez niej sektor 2 bez Rubikonu, czarnej dziury i bieżącego układu
/datum/overmap_objective/expedition/proc/pick_expedition_system()
	var/datum/star_system/hex_choice = hex_mission_system(null, "derelict")
	if(hex_choice)
		return hex_choice
	var/list/candidates = list()
	var/datum/star_system/current = SSstar_system.find_main_overmap()?.current_system
	for(var/datum/star_system/S in SSstar_system.neutral_zone_systems)
		if(S.hidden || S.sector != 2 || S.name == "Rubicon" || S == current || S.has_anomaly_type(/obj/effect/overmap_anomaly/singularity))
			continue
		candidates += S
	if(length(candidates))
		return pick(candidates)

/// Nowy pusty poziom Z z placówką na środku, połączony ze stacją na overmapie
/datum/overmap_objective/expedition/proc/generate_site(template_type)
	var/datum/space_level/level = SSmapping.add_new_zlevel("Placówka wyprawy: [site_name]", ZTRAITS_BOARDABLE_SHIP)
	var/new_z = level.z_value
	SSatoms.InitializeAtoms(block(locate(1, 1, new_z), locate(world.maxx, world.maxy, new_z)))
	SSmapping.setup_map_transitions(level)
	var/datum/map_template/expedition_ruin/template = new template_type()
	var/center_x = round(world.maxx / 2)
	var/center_y = round(world.maxy / 2)
	template.load(locate(center_x, center_y, new_z), centered = TRUE)
	if(target_site)
		level.linked_overmap = target_site
		target_site.occupying_levels += level
		// Myśliwiec po dokowaniu pojawia się w kosmosie kilka kratek przed śluzą od zachodu
		target_site.docking_points = list(locate(max(2, center_x - round(template.width / 2) - 5), center_y, new_z))
	site_z = new_z
	log_game("Expedition stop [stop_index] ([template_type]) loaded on Z level [new_z]")
	message_admins("Wyprawa: placówka [site_name] gotowa na poziomie Z [new_z].")

/// Rdzeń danych odczytany: TRUE, jeśli należał do bieżącej placówki tej wyprawy
/datum/overmap_objective/expedition/proc/core_read(obj/machinery/expedition_data_core/core)
	if(status != STATUS_INPROGRESS || isnull(site_z) || core.z != site_z)
		return FALSE
	stop_completed()
	return TRUE

/datum/overmap_objective/expedition/proc/stop_completed()
	if(generate_sites)
		target_system.objective_sector = FALSE
	if(stop_index >= length(stop_templates))
		finish()
		return
	var/datum/star_system/previous = target_system
	site_z = null // rdzeń tej placówki jest już odczytany; kolejna dostanie swój poziom
	next_stop(previous)

/// Skarbiec otwarty: nagroda i zaliczenie misji
/datum/overmap_objective/expedition/proc/finish()
	status = STATUS_COMPLETED
	SSeconomy.distribute_funds(payout)
	SSresearch.science_tech.add_point_list(list(TECHWEB_POINT_TYPE_GENERIC = research_payout))
	priority_announce("Wyprawa zakończona, skarbiec otwarty. [payout] kr rozdzielono między budżety działów, a dział badań dostał [research_payout] punktów.", "Dowództwo floty", SSstation.announcer.get_rand_report_sound())
	SSovermap_mode.update_reminder(objective = TRUE)
	if(SSovermap_mode.mode)
		INVOKE_ASYNC(SSovermap_mode.mode, TYPE_PROC_REF(/datum/overmap_gamemode, check_completion))

/datum/overmap_objective/expedition/check_completion()
	return

// ===== placówki =====

/datum/map_template/expedition_ruin
	name = "Placówka wyprawy"
	/// Nazwa placówki na overmapie i w odprawie
	var/site_name = "placówka"

/datum/map_template/expedition_ruin/relay
	name = "Wyprawa: przekaźnik łączności"
	mappath = "aquila/_maps/templates/expedition/przekaznik.dmm"
	site_name = "przekaźnik łączności"

/datum/map_template/expedition_ruin/observatory
	name = "Wyprawa: obserwatorium"
	mappath = "aquila/_maps/templates/expedition/obserwatorium.dmm"
	site_name = "obserwatorium"

/datum/map_template/expedition_ruin/power
	name = "Wyprawa: stacja zasilająca"
	mappath = "aquila/_maps/templates/expedition/zasilanie.dmm"
	site_name = "stacja zasilająca"

/datum/map_template/expedition_ruin/ai_satellite
	name = "Wyprawa: satelita SI"
	mappath = "aquila/_maps/templates/expedition/satelita.dmm"
	site_name = "satelita SI"

/datum/map_template/expedition_ruin/vault
	name = "Wyprawa: skarbiec"
	mappath = "aquila/_maps/templates/expedition/skarbiec.dmm"
	site_name = "skarbiec korporacji"

/area/ruin/space/has_grav/powered/aquila_expedition
	name = "Placówka wyprawy"

/area/ruin/space/has_grav/powered/aquila_expedition/relay
	name = "Przekaźnik łączności"

/area/ruin/space/has_grav/powered/aquila_expedition/observatory
	name = "Obserwatorium"

/area/ruin/space/has_grav/powered/aquila_expedition/power
	name = "Stacja zasilająca"

/area/ruin/space/has_grav/powered/aquila_expedition/ai_satellite
	name = "Satelita SI"

/area/ruin/space/has_grav/powered/aquila_expedition/vault
	name = "Skarbiec korporacji"

#undef EXPEDITION_STOPS
#undef STATUS_INPROGRESS
#undef STATUS_COMPLETED
#undef REMINDER_COMBAT_DELAY

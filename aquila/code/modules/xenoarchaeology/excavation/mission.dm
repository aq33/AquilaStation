// AQUILA - wykopaliska (nauka, PR B, XA6): misja dowództwa „Wykopaliska” i zlecenie handlowe na skamieliny.
// Misja na wzór badania planety (aquila/code/modules/planets/planet_mission.dm): dowództwo dodaje planetę, wysyła sprzęt,
// a po pierwszym lądowaniu boja wyznacza stanowisko z pewnymi żyłami dziwnej skały i głazem. Cel: dowieźć na okręt
// trzy skamieliny albo jeden duży artefakt z głazu tej planety (liczy się pochodzenie zapisane przy odsłonięciu).

/// Ile skamielin z planety zalicza misję
#define EXCAVATION_MISSION_FOSSILS 3
// Kopie definicji z overmap_mode.dm, które są tam #undef na końcu pliku
#define STATUS_INPROGRESS 0
#define REMINDER_COMBAT_DELAY 2

/datum/overmap_gamemode/planet_excavation
	name = "Wykopaliska"
	config_tag = "planet_excavation"
	desc = "Tryb wykopalisk – wydobyć z planety skamieliny albo duży artefakt i dowieźć je na okręt"
	brief = "Dowództwo wysyła was na planetę na skraju sektora, gdzie sonda wykryła ślady dawnego życia i obcych konstrukcji. Na pokład dotrze sprzęt wykopaliskowy: wydobądźcie skamieliny albo duży artefakt i dowieźcie je na okręt."
	starting_system = "Argo"
	starting_faction = "nanotrasen"
	objective_reminder_setting = REMINDER_COMBAT_DELAY
	combat_delay = 10 MINUTES
	selection_weight = 4
	required_players = 5
	fixed_objectives = list(/datum/overmap_objective/planet/excavation)

/datum/overmap_objective/planet/excavation
	name = "Wykopaliska"
	desc = "Wydobyć z planety trzy skamieliny albo jeden duży artefakt z głazu i dowieźć je na okręt."
	payout = 20000
	research_payout = 6000
	equipment = list(
		/obj/item/storage/belt/excavation/full,
		/obj/item/storage/belt/excavation/full,
		/obj/item/storage/bag/excavation,
		/obj/item/excavation_locator,
		/obj/item/excavation_sampler,
		/obj/item/pickaxe,
		/obj/item/gps/mining,
	)
	var/obj/structure/planet_survey_site/excavation/site

/datum/overmap_objective/planet/excavation/Destroy()
	QDEL_NULL(site)
	return ..()

/datum/overmap_objective/planet/excavation/update_brief()
	brief = "Dowództwo chce zbadać ślady dawnego życia na [target_planet] w układzie [target_system]. Na pokład dotrze skrzynia ze sprzętem wykopaliskowym. Po pierwszym lądowaniu na GPS pojawi się boja stanowiska: wokół niej w skale są żyły dziwnej skały i głaz z dużym artefaktem. Dowieźcie na okręt [EXCAVATION_MISSION_FOSSILS] skamieliny z tej planety albo jeden duży artefakt z jej głazu. Nagroda: [payout] kr i [research_payout] punktów badań."

/datum/overmap_objective/planet/excavation/setup_site()
	var/turf/T = pick_site_turf()
	if(!T)
		return
	site = new(T, src, "Stanowisko wykopalisk")
	// Pewne żyły i jeden głaz wokół boi (zwykłe stanowiska planety losuje strange_rock.dm)
	var/list/boulder_types = target_planet.planet_type?.get_excavation_artifacts()
	seed_excavation_sites(RANGE_TURFS(12, T), 4, boulder_types, length(boulder_types) ? 1 : 0)

/datum/overmap_objective/planet/excavation/check_completion()
	if(status != STATUS_INPROGRESS || !target_planet)
		return
	if(excavation_mission_progress(target_planet, CALLBACK(src, PROC_REF(is_delivered))) >= EXCAVATION_MISSION_FOSSILS)
		complete_mission()

/// Postęp misji: skamieliny z planety liczą się po 1, duży artefakt z głazu od razu zalicza misję
/proc/excavation_mission_progress(obj/structure/overmap/planet/planet, datum/callback/delivered_check)
	var/fossils = 0
	for(var/datum/component/excavation_origin/origin as anything in GLOB.excavation_origin_finds)
		if(origin.get_planet() != planet)
			continue
		var/atom/movable/find = origin.parent
		if(delivered_check && !delivered_check.Invoke(find))
			continue
		if(origin.from_boulder)
			return EXCAVATION_MISSION_FOSSILS
		if(istype(find, /obj/item/excavation_fossil))
			fossils++
	return fossils

/// Boja stanowiska wykopalisk (widać ją na GPS)
/obj/structure/planet_survey_site/excavation
	name = "boja stanowiska wykopalisk"
	desc = "Boja z nadajnikiem wyznaczająca stanowisko wykopalisk. W skale wokół niej są żyły dziwnej skały."

/obj/structure/planet_survey_site/excavation/Destroy()
	var/datum/overmap_objective/planet/excavation/excavation_mission = mission
	if(istype(excavation_mission) && excavation_mission.site == src)
		excavation_mission.site = null
	mission = null
	return ..()

// ---------------------------------------------------------------- zlecenie handlowe

/// Zlecenie na skamieliny obok zlecenia na artefakty (dział nauki)
/datum/aq_contract/delivery/fossil
	account = ACCOUNT_SCI
	department_name = "Nauka"
	item_type = /obj/item/excavation_fossil
	item_name = "skamieliny"
	reward = 1200
	research_points = 1500

/datum/aq_contract/delivery/fossil/setup()
	amount = rand(2, 4)
	. = ..()
	desc += " Muzeum kolonii zbiera skamieliny z całego sektora."

#undef EXCAVATION_MISSION_FOSSILS
#undef STATUS_INPROGRESS
#undef REMINDER_COMBAT_DELAY

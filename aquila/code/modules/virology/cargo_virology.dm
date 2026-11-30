// AQUILA - integracja wirusologii z Cargo: eksport szczepionek, cele badawcze i sprzedaż przeciwciał na ExoNet

GLOBAL_LIST_EMPTY(aquila_sold_antibodies)
GLOBAL_LIST_EMPTY(aquila_exported_vaccine_counts)

#define AQUILA_VACCINE_EXPORT_CAP 4

/// Eksport butelek i pojemników zawierających szczepionkę (/datum/reagent/vaccine) na promie zaopatrzenia
/datum/export/vaccine
	unit_name = "butelka ze szczepionką"
	cost = 1800
	k_elasticity = 0
	export_types = list(/obj/item/reagent_containers/glass)

/datum/export/vaccine/applies_to(obj/O, allowed_categories = EXPORT_CARGO, apply_elastic = TRUE)
	if(!..())
		return FALSE
	var/obj/item/reagent_containers/glass/container = O
	if(!container.reagents || !container.reagents.total_volume)
		return FALSE
	var/datum/reagent/vaccine/vac = locate() in container.reagents.reagent_list
	return istype(vac) && islist(vac.data) && length(vac.data)

/datum/export/vaccine/get_cost(obj/O, allowed_categories = EXPORT_CARGO, apply_elastic = TRUE)
	var/obj/item/reagent_containers/glass/container = O
	var/datum/reagent/vaccine/vac = locate() in container.reagents?.reagent_list
	if(!istype(vac) || !islist(vac.data) || !length(vac.data))
		return 0
	var/id = vac.data[1]
	var/sold_so_far = GLOB.aquila_exported_vaccine_counts[id] || 0
	if(sold_so_far >= AQUILA_VACCINE_EXPORT_CAP)
		return 200
	var/datum/disease/D = SSdisease.archive_diseases[id]
	var/base_value = cost
	if(istype(D, /datum/disease/advance))
		var/datum/disease/advance/A = D
		base_value += clamp(length(A.symptoms) * 350, 0, 2100)
	return max(250, round(base_value / (1 + sold_so_far)))

/datum/export/vaccine/sell_object(obj/O, datum/export_report/report, dry_run = TRUE, allowed_categories = EXPORT_CARGO, apply_elastic = TRUE)
	. = ..()
	if(!dry_run && .)
		var/obj/item/reagent_containers/glass/container = O
		var/datum/reagent/vaccine/vac = locate() in container.reagents?.reagent_list
		if(istype(vac) && islist(vac.data) && length(vac.data))
			var/id = vac.data[1]
			GLOB.aquila_exported_vaccine_counts[id] = (GLOB.aquila_exported_vaccine_counts[id] || 0) + 1

/// Cel Cargo: dostarczenie gotowej szczepionki dla zarchiwizowanego patogenu
/datum/bounty/virus/vaccine_goal
	reward = 4500

/datum/bounty/virus/vaccine_goal/New()
	..()
	name = "Szczepionka przeciwwirusowa"
	description = "Dział Badań Nanotrasen skupuje próbki gotowych szczepionek. Wyślijcie szczepionkę przeciwko dowolnej chorobie zaawansowanej lub epidemicznej."

/datum/bounty/virus/vaccine_goal/applies_to(obj/O)
	if(shipped)
		return FALSE
	if(O.flags_1 & HOLOGRAM_1)
		return FALSE
	if(!istype(O, /obj/item/reagent_containers) || !O.reagents || !O.reagents.reagent_list)
		return FALSE
	var/datum/reagent/vaccine/vac = locate() in O.reagents.reagent_list
	if(!istype(vac) || !islist(vac.data) || !length(vac.data))
		return FALSE
	for(var/id in vac.data)
		if(SSdisease.archive_diseases[id])
			return TRUE
	return FALSE

/// Cel Cargo: dostarczenie łagodnego, korzystnego szczepu symbiotycznego
/datum/bounty/virus/beneficial_goal
	reward = 5500
	stat_name = "pożyteczność"

/datum/bounty/virus/beneficial_goal/New()
	..()
	stat_value = -1
	name = "Wirus (szczep korzystny)"
	description = "Centrala poszukuje łagodnego, korzystnego dla nosiciela szczepu o ujemnej ciężkości objawów."

/datum/bounty/virus/beneficial_goal/accepts_virus(datum/disease/advance/A)
	return istype(A) && A.severity <= -1

/// Sprzedaje unikalne przeciwciało na giełdę ExoNet (70% dla Cargo, 30% dla Medbay)
/proc/aquila_export_antibody_exonet(disease_id)
	if(!disease_id)
		return list("ok" = FALSE, "error" = "Brak identyfikatora przeciwciała.")
	if(disease_id in GLOB.aquila_sold_antibodies)
		return list("ok" = FALSE, "error" = "Przeciwciało zostało już sprzedane na ExoNet w tej rundzie.")
	var/datum/disease/proto = SSdisease.archive_diseases[disease_id]
	if(!proto)
		return list("ok" = FALSE, "error" = "Nie rozpoznano szczepu w archiwum SSdisease.")

	var/payout = 1500
	if(istype(proto, /datum/disease/advance))
		var/datum/disease/advance/adv = proto
		payout += clamp(length(adv.symptoms) * 400 + abs(adv.resistance) * 100, 0, 3000)
	else
		payout += get_disease_danger_value(proto.danger) * 250

	var/cargo_cut = round(payout * 0.7)
	var/med_cut = payout - cargo_cut
	if(SSeconomy)
		var/datum/bank_account/cargo_acc = SSeconomy.get_dep_account(ACCOUNT_CAR)
		var/datum/bank_account/med_acc = SSeconomy.get_dep_account(ACCOUNT_MED)
		cargo_acc?.adjust_money(cargo_cut)
		med_acc?.adjust_money(med_cut)

	GLOB.aquila_sold_antibodies[disease_id] = payout
	return list(
		"ok" = TRUE,
		"payout" = payout,
		"cargo_cut" = cargo_cut,
		"med_cut" = med_cut,
		"name" = proto.name,
	)

#undef AQUILA_VACCINE_EXPORT_CAP

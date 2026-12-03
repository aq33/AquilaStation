/datum/test_chamber_kit/pr_733
	name = "PR 733: wirusologia (chmury, odporność, nowe choroby)"
	pr = "aq33/AquilaStation#733"
	description = "Załóż okulary patologiczne i wlej małpie albo testowemu człowiekowi kulturę z butelki. Chmury: chory bez maski \
		wypuszcza zieloną chmurę, która dryfuje i zaraża wdychających (bez okularów jej nie widać, obejrzyj kafel z chmurą). \
		Rzuć butelką z krwią o podłogę i wyczyść chmurę sprejem. Odporność: zeskanuj chorego analizatorem na łóżku, po rosole \
		i głodnego (wiersz „Odporność organizmu”). Rad ze strzykawki wypala tylko przeziębienie, nie Raka krabiego. \
		Mata skanująca: przejdź po niej zdrowy i chory. Jedzenie: rozlej krew z butelki, upuść burgera na plamę i zjedz (25% na chorobę \
		podłogową), z czystej podłogi nic nie grozi. Kultury w skrzyni: nowe objawy po jednym na butelkę oraz Czarna maź, \
		Vastantes Carnes, Likankaszel (lek: dowolny alkohol), Rak krabi i COVID-19 (kilka minut w łóżku leczy)."
	items = list(
		/obj/item/clothing/glasses/hud/health/pathology = 1,
		/obj/machinery/vitals_scanning_pad = 1,
		/obj/machinery/computer/pandemic = 1,
		/obj/item/healthanalyzer = 1,
		/obj/structure/bed = 1,
		/obj/item/reagent_containers/syringe = 4,
		/obj/item/reagent_containers/spray/cleaner = 1,
		/obj/item/clothing/mask/surgical = 2,
		/obj/item/food/burger/plain = 2,
		/obj/item/reagent_containers/food/drinks/beer = 2,
		/obj/item/storage/box/monkeycubes = 1,
		/mob/living/carbon/human = 1,
	)

/datum/test_chamber_kit/pr_733/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/obj/structure/closet/crate/cultures = new(center)
	cultures.name = "kultury wirusologii"
	var/static/list/symptom_types = list(
		/datum/symptom/genetic_template,
		/datum/symptom/necrotic_resurrection,
		/datum/symptom/inotropical_hyperfunction,
		/datum/symptom/neural_blockade,
		/datum/symptom/paranoia,
		/datum/symptom/alien_hand,
		/datum/symptom/wild_snaps,
		/datum/symptom/bee_egg_sneeze,
		/datum/symptom/alcohol,
	)
	for(var/datum/symptom/symptom_type as anything in symptom_types)
		var/datum/disease/advance/virus = new
		virus.AddSymptom(new symptom_type)
		virus.Refresh()
		// maksymalne statystyki, żeby każdy próg z opisu objawu był aktywny
		virus.stealth = 10
		virus.resistance = 10
		virus.stage_rate = 10
		virus.transmission = 10
		virus.AssignName(initial(symptom_type.name))
		aq_culture_bottle(cultures, virus, initial(symptom_type.name))
	var/static/list/disease_types = list(
		/datum/disease/cold,
		/datum/disease/black_goo,
		/datum/disease/vastantes_carnes,
		/datum/disease/lycancoughy,
		/datum/disease/crab_cancer,
		/datum/disease/covid19,
	)
	for(var/datum/disease/disease_type as anything in disease_types)
		aq_culture_bottle(cultures, new disease_type, initial(disease_type.name))
	var/list/syringes = list()
	for(var/obj/item/reagent_containers/syringe/syringe in spawned)
		syringes += syringe
	var/static/list/fills = list(
		list("spacyklina", /datum/reagent/medicine/spaceacillin),
		list("rad", /datum/reagent/uranium/radium),
	)
	for(var/i in 1 to min(length(syringes), length(fills)))
		var/obj/item/reagent_containers/syringe/syringe = syringes[i]
		syringe.name = "strzykawka ([fills[i][1]])"
		syringe.reagents.add_reagent(fills[i][2], 15)

/// A culture bottle with the disease in synthetic blood
/datum/test_chamber_kit/pr_733/proc/aq_culture_bottle(atom/where, datum/disease/virus, label)
	var/obj/item/reagent_containers/glass/bottle/bottle = new(where)
	bottle.name = "kultura: [label]"
	bottle.desc = "Mała butelka. Zawiera kulturę testową: [label]."
	bottle.reagents.add_reagent(/datum/reagent/blood, 20, list("viruses" = list(virus)))

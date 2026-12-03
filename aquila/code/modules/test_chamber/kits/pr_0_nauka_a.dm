/datum/test_chamber_kit/pr_nauka_a
	name = "Nauka: pracownia i artefakty"
	pr = "aq33/AquilaStation#0"
	description = "Pracownia: połóż artefakt na macie grzewczej, płycie udarowej, w wyrzutni, rentgenie i zapperze i sprawdź, który bodziec go budzi. \
		Analizator pokazuje rodzinę efektu i stabilność. Zamknięty kontener anomalii blokuje artefakt, HEV naukowca z włączoną ochroną blokuje dotyk. \
		Efekty: artefakt leczący (25 na rodzaj obrażeń), artefakt z usterką Toxic (najpierw iskry i brzęczenie, wstrzyknięcie po 3 s) i Ładunek z Odliczaniem \
		(30 s, rozbrój multitoolem albo zamknij w kontenerze). Zbieracz: połóż leczący artefakt na stole, włóż baterię, użyj; drugi zbiór zwapnia artefakt. \
		Włóż baterię do utylizatora i użyj na kimś obok. Pochodzenia: pięć artefaktów z grafiką z Goona, obejrzyj je w goglach nauki. \
		Przeklęte przedmioty: podnieś świecę i rękawice (klątwa kultu i heretyka), kapelan zdejmuje klątwę Biblią. \
		Kamienie: załóż kombinezon i pas, włóż do pasa 4 kamienie; działają 3, dwa żelazne węzły się nie sumują."
	items = list(
		/obj/machinery/xenoarchaeology_machine/lab/heating_pad = 1,
		/obj/machinery/xenoarchaeology_machine/lab/impact_pad = 1,
		/obj/machinery/xenoarchaeology_machine/lab/pitcher = 1,
		/obj/machinery/xenoarchaeology_machine/lab/zapper = 1,
		/obj/machinery/xenoarchaeology_machine/lab/xray = 1,
		/obj/machinery/xenoarchaeology_machine/lab/analyzer = 1,
		/obj/machinery/xenoarchaeology_machine/harvester = 1,
		/obj/structure/closet/crate/xenoartifact_container = 1,
		/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/science = 1,
		/obj/item/xenoa_utilizer = 1,
		/obj/item/xenoa_battery = 1,
		/obj/item/xenoa_battery/advanced = 1,
		/obj/item/xenoa_battery/super = 1,
		/obj/item/xenoa_battery/bluespace = 1,
		/obj/item/clothing/gloves/artifact_pinchers = 1,
		/obj/item/clothing/glasses/science = 1,
		/obj/item/multitool = 1,
		/obj/item/storage/book/bible = 1,
		/obj/item/clothing/under/color/grey = 1,
		/obj/item/storage/belt = 1,
		/obj/item/xenoa_stone/bullet = 2,
		/obj/item/xenoa_stone/energy = 1,
		/obj/item/xenoa_stone/regen = 1,
	)

/datum/test_chamber_kit/pr_nauka_a/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/turf/spot = turfs[min(length(items) + 1, length(turfs))]
	//Artefakty z ustalonymi cechami
	var/list/presets = list(
		list(/datum/xenoartifact_trait/activator/sturdy, /datum/xenoartifact_trait/major/healing),
		list(/datum/xenoartifact_trait/activator/sturdy, /datum/xenoartifact_trait/major/charging, /datum/xenoartifact_trait/malfunction/toxic),
		list(/datum/xenoartifact_trait/activator/sturdy, /datum/xenoartifact_trait/major/sprinkling, /datum/xenoartifact_trait/malfunction/ticking),
	)
	//Dwa losowe artefakty (poza listą items, bo test komory liczy też podtypy z setup)
	for(var/i in 1 to 2)
		new /obj/item/xenoartifact(spot)
	for(var/list/traits as anything in presets)
		var/obj/item/xenoartifact/no_traits/artifact = new(spot)
		artifact.AddComponent(/datum/component/xenoartifact, XENOA_BLUESPACE, traits, TRUE, TRUE, FALSE)
	//Pięć pochodzeń
	var/turf/origin_spot = turfs[min(length(items) + 2, length(turfs))]
	for(var/origin_type in subtypesof(/datum/xenoartifact_material/origin))
		var/obj/item/xenoartifact/no_traits/artifact = new(origin_spot)
		artifact.AddComponent(/datum/component/xenoartifact, origin_type)
	//Przeklęte przedmioty: kult i heretyk
	var/turf/cursed_spot = turfs[min(length(items) + 3, length(turfs))]
	xenoa_curse_item(new /obj/item/candle(cursed_spot), "kult")
	xenoa_curse_item(new /obj/item/clothing/gloves/color/black(cursed_spot), "heretyk")

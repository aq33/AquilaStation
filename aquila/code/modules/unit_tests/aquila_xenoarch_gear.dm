// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Expected [isnull(a) ? "null" : a] to be equal to [isnull(b) ? "null" : b].[message ? " [message]" : ""]") }

/// AQUILA - nauka PR A (XA1): zbieracz kopiuje efekt do baterii, drugi zbiór zwapnia artefakt, a utylizator leczy z baterii
/datum/unit_test/aquila_xenoarch_harvester

/datum/unit_test/aquila_xenoarch_harvester/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/obj/machinery/xenoarchaeology_machine/harvester/harvester = allocate(/obj/machinery/xenoarchaeology_machine/harvester, origin)
	var/obj/item/xenoa_battery/battery = allocate(/obj/item/xenoa_battery, origin)
	battery.forceMove(harvester)
	harvester.battery = battery
	var/obj/item/artifact = aquila_xenoa_test_artifact(src, origin, list(/datum/xenoartifact_trait/major/healing))
	var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
	TEST_ASSERT_EQUAL(harvester.harvest(), /datum/xenoartifact_trait/major/healing, "Zbieracz nie zebrał leczenia")
	TEST_ASSERT_EQUAL(battery.stored_trait, /datum/xenoartifact_trait/major/healing, "Bateria nie zapisała efektu")
	TEST_ASSERT_EQUAL(battery.charges, battery.max_charges, "Bateria nie jest pełna po zbiorze")
	TEST_ASSERT(locate(/datum/xenoartifact_trait/major/healing) in artifact_component.traits_catagories[TRAIT_PRIORITY_MAJOR], "Zbieracz zabrał efekt zamiast go skopiować")
	TEST_ASSERT(!artifact_component.calcified, "Pierwszy zbiór zwapnił artefakt")
	harvester.harvest()
	TEST_ASSERT(artifact_component.calcified, "Drugi zbiór nie zwapnił artefaktu")
	TEST_ASSERT(!xenoa_harvestable(/datum/xenoartifact_trait/major/projectile), "Efekt-pocisk da się zebrać")
	TEST_ASSERT(!xenoa_harvestable(/datum/xenoartifact_trait/major/borging), "Groźny efekt da się zebrać")
	//Regresja: utylizator buduje cechę od nowa przy każdej baterii, więc Mitotic dawałby nowy artefakt na każdy ładunek
	TEST_ASSERT(!xenoa_harvestable(/datum/xenoartifact_trait/major/mitotic), "Mitotic da się zebrać (farma artefaktów)")
	TEST_ASSERT(!xenoa_harvestable(/datum/xenoartifact_trait/major/materializing/parts), "Wytwórca części da się zebrać")
	TEST_ASSERT(!xenoa_harvestable(/datum/xenoartifact_trait/major/stunning), "Paraliż da się zebrać (utylizator jako pałka)")

	harvester.battery = null
	var/obj/item/xenoa_utilizer/utilizer = allocate(/obj/item/xenoa_utilizer, origin)
	battery.forceMove(utilizer)
	utilizer.battery = battery
	utilizer.rebuild_effect()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human, origin)
	patient.adjustBruteLoss(40)
	TEST_ASSERT(utilizer.use_on(patient, patient), "Utylizator nie odpalił efektu")
	TEST_ASSERT_EQUAL(round(patient.getBruteLoss()), 15, "Utylizator nie wyleczył 25 obrażeń")
	TEST_ASSERT_EQUAL(battery.charges, battery.max_charges - 1, "Utylizator nie zużył ładunku")
	//Regresja: bateria zniszczona w środku (kwas, wybuch) nie zostaje w zmiennej, a utylizator traci jej efekt
	qdel(battery)
	TEST_ASSERT(isnull(utilizer.battery), "Utylizator trzyma usuniętą baterię")
	TEST_ASSERT(!utilizer.GetComponent(/datum/component/xenoartifact), "Utylizatorowi został efekt bez baterii")
	var/obj/item/xenoa_battery/spare = allocate(/obj/item/xenoa_battery, harvester)
	harvester.battery = spare
	qdel(spare)
	TEST_ASSERT(isnull(harvester.battery), "Zbieracz trzyma usuniętą baterię")

/// AQUILA - nauka PR A (XA9): pochodzenie ma wygląd z Goona, opis na oko i częściej losuje swoją rodzinę efektów
/datum/unit_test/aquila_xenoarch_origins

/datum/unit_test/aquila_xenoarch_origins/Run()
	var/turf/origin = run_loc_floor_bottom_left
	for(var/origin_type in subtypesof(/datum/xenoartifact_material/origin))
		var/obj/item/xenoartifact/no_traits/artifact = allocate(/obj/item/xenoartifact/no_traits, origin)
		artifact.AddComponent(/datum/component/xenoartifact, origin_type)
		var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
		TEST_ASSERT(artifact_component.artifact_material.examine_hint, "Pochodzenie [origin_type] nie ma opisu")
		TEST_ASSERT_EQUAL(artifact.icon, 'aquila/icons/obj/xenoarchaeology/xenoartifact_origins_goon.dmi', "Pochodzenie [origin_type] nie ma grafiki z Goona")
		TEST_ASSERT(length(artifact_component.traits_catagories[TRAIT_PRIORITY_MAJOR]), "Artefakt z pochodzeniem [origin_type] nie ma efektu")
		qdel(artifact)
	var/datum/xenoartifact_material/origin/martian/martian = new()
	var/datum/xenoartifact_material/bluespace/bluespace = new()
	var/list/martian_pool = martian.get_majors()
	var/list/bluespace_pool = bluespace.get_majors()
	TEST_ASSERT_EQUAL(martian_pool[/datum/xenoartifact_trait/major/healing], bluespace_pool[/datum/xenoartifact_trait/major/healing] * martian.favored_multiplier, "Marsjańskie pochodzenie nie wzmacnia efektów organicznych")
	TEST_ASSERT_EQUAL(martian_pool[/datum/xenoartifact_trait/major/charging], bluespace_pool[/datum/xenoartifact_trait/major/charging], "Marsjańskie pochodzenie zmieniło wagę obcej rodziny")
	qdel(martian)
	qdel(bluespace)

/// AQUILA - nauka PR A (XA11): przeklęty przedmiot wygląda zwyczajnie, klątwa budzi się przy podniesieniu, kapelan ją zdejmuje
/datum/unit_test/aquila_xenoarch_cursed

/datum/unit_test/aquila_xenoarch_cursed/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/obj/item/candle/candle = allocate(/obj/item/candle, origin)
	var/old_icon_state = candle.icon_state
	var/datum/component/xenoartifact/artifact_component = xenoa_curse_item(candle)
	TEST_ASSERT(artifact_component, "Klątwa nie założyła komponentu")
	TEST_ASSERT(candle.GetComponent(/datum/component/xenoa_cursed), "Brak znaku klątwy")
	TEST_ASSERT_EQUAL(candle.icon_state, old_icon_state, "Przeklęta świeca zmieniła wygląd")
	TEST_ASSERT_EQUAL(candle.name, initial(candle.name), "Przeklęta świeca zmieniła nazwę")
	xenoa_lift_curse(candle)
	TEST_ASSERT(!candle.GetComponent(/datum/component/xenoartifact), "Zdjęcie klątwy zostawiło komponent artefaktu")
	TEST_ASSERT(!candle.GetComponent(/datum/component/xenoa_cursed), "Zdjęcie klątwy zostawiło znak")

	var/obj/item/kitchen/knife/knife = allocate(/obj/item/kitchen/knife, origin)
	knife.AddComponent(/datum/component/xenoartifact, /datum/xenoartifact_material/cursed, list(/datum/xenoartifact_trait/activator/cursed_pickup, /datum/xenoartifact_trait/major/harming), FALSE, FALSE, FALSE)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, origin)
	victim.put_in_hands(knife)
	TEST_ASSERT(victim.getBruteLoss() + victim.getFireLoss() + victim.getToxLoss() > 0, "Podniesienie nie obudziło klątwy")

/// AQUILA - nauka PR A (XA12): kamień działa na pasie, najwyżej 3 naraz, te same się nie sumują, zdjęty przestaje działać
/datum/unit_test/aquila_xenoarch_stones

/datum/unit_test/aquila_xenoarch_stones/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/carbon/human/wearer = allocate(/mob/living/carbon/human, origin)
	//pas wymaga kombinezonu
	wearer.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey, origin), ITEM_SLOT_ICLOTHING, TRUE, TRUE)
	var/obj/item/storage/belt/belt = allocate(/obj/item/storage/belt, origin)
	wearer.equip_to_slot_if_possible(belt, ITEM_SLOT_BELT, TRUE, TRUE)
	TEST_ASSERT_EQUAL(wearer.get_item_by_slot(ITEM_SLOT_BELT), belt, "Pas nie trafił na pas")
	var/list/stones = list(
		allocate(/obj/item/xenoa_stone/bullet, origin),
		allocate(/obj/item/xenoa_stone/bullet, origin),
		allocate(/obj/item/xenoa_stone/energy, origin),
		allocate(/obj/item/xenoa_stone/regen, origin),
	)
	for(var/obj/item/xenoa_stone/stone as anything in stones)
		stone.forceMove(belt)
		stone.process()
	TEST_ASSERT_EQUAL(xenoa_stones_worn(wearer), 3, "Działa inna liczba kamieni niż 3")
	var/bullet_active = 0
	for(var/datum/status_effect/xenoa_worn/effect in wearer.status_effects)
		if(effect.bonus == "bullet" && effect.active)
			bullet_active++
	TEST_ASSERT_EQUAL(bullet_active, 1, "Dwa takie same kamienie się zsumowały")
	//Regresja: tick efektu nie może zdejmować premii kamieniowi w założonym pasie (jego loc to pas, nie mob)
	var/list/effects = wearer.status_effects.Copy()
	for(var/datum/status_effect/xenoa_worn/effect in effects)
		effect.tick()
	TEST_ASSERT_EQUAL(xenoa_stones_worn(wearer), 3, "Kamienie w założonym pasie straciły premię po ticku efektu")
	//Regresja: kamień wyjęty na chwilę do ręki traci premię przy ticku, a po powrocie do pasa ma ją odzyskać
	//Czwarty kamień (regen) przekroczył limit, więc działa trzeci (energy)
	var/obj/item/xenoa_stone/handled_stone = stones[3]
	TEST_ASSERT(handled_stone.has_wearer_effect(wearer), "Trzeci kamień nie daje premii")
	wearer.put_in_hands(handled_stone)
	effects = wearer.status_effects.Copy()
	for(var/datum/status_effect/xenoa_worn/effect in effects)
		effect.tick()
	TEST_ASSERT(!handled_stone.has_wearer_effect(wearer), "Kamień w ręce dalej daje premię")
	wearer.temporarilyRemoveItemFromInventory(handled_stone, TRUE)
	handled_stone.forceMove(belt)
	handled_stone.process()
	TEST_ASSERT(handled_stone.has_wearer_effect(wearer), "Kamień odłożony do pasa nie odzyskał premii")
	TEST_ASSERT_EQUAL(xenoa_stones_worn(wearer), 3, "Po powrocie kamienia do pasa działa inna liczba kamieni niż 3")
	for(var/obj/item/xenoa_stone/stone as anything in stones)
		stone.forceMove(origin)
	TEST_ASSERT_EQUAL(xenoa_stones_worn(wearer), 0, "Kamień działa po zdjęciu z pasa")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

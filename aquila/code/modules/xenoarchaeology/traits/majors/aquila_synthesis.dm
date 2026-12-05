/*
	Efekty bluespace i ekstremalne (A59–A61) oraz syntezy materii (A62–A72) (nauka, PR A, PRC5)
	Pomysły z Goon, Monkestation, SS14 (Nyanotrasen), Unity, Bay i vg, napisane od nowa na naszym systemie cech.
	Groźne pozycje (spełniacz życzeń, cyborgizator) rzadziej (D65).
*/

/// Czy artefakt może zniszczyć ten przedmiot (bez dysków, kart, przedmiotów niezniszczalnych i innych artefaktów)
/datum/xenoartifact_trait/proc/xenoa_can_consume(obj/item/thing)
	if(!istype(thing) || thing == component_parent?.parent || thing.anchored || !isturf(thing.loc))
		return FALSE
	if(thing.resistance_flags & INDESTRUCTIBLE || HAS_TRAIT(thing, TRAIT_NODROP))
		return FALSE
	if(istype(thing, /obj/item/disk) || istype(thing, /obj/item/card/id) || thing.GetComponent(/datum/component/stationloving) || thing.GetComponent(/datum/component/xenoartifact))
		return FALSE
	return TRUE

/// A59 Klucz wymiarowy: przy drzwiach otwiera na chwilę przejście do innego wymiaru (tego z Destabilizing)
/datum/xenoartifact_trait/major/dimensional
	label_name = "Dimensional"
	label_desc = "Dimensional: artefakt pasuje do każdych drzwi. Przyłożony do drzwi otwiera przejście do innego wymiaru."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_EPIC
	weight = 33
	conductivity = 36

/datum/xenoartifact_trait/major/dimensional/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	if(!length(GLOB.destabilization_spawns))
		return
	var/obj/machinery/door/door = locate(/obj/machinery/door) in range(1, xenoa_turf())
	if(!door)
		return
	INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, open))
	create_portal_pair(get_turf(door), pick(GLOB.destabilization_spawns), null, 30 SECONDS)
	door.visible_message("<span class='warning'>Za [door] zamiast korytarza widać obcy, ciemny świat!</span>")
	xenoa_log(null, "otworzył przejście do innego wymiaru")

/// A60 Spełniacz życzeń: jedno życzenie z haczykiem, potem artefakt gaśnie
/datum/xenoartifact_trait/major/wishing
	label_name = "Wishing"
	label_desc = "Wishing: artefakt obiecuje spełnić życzenie. Zawsze jest jakiś haczyk."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_TRAITS_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	weight = 36
	conductivity = 39

/datum/xenoartifact_trait/major/wishing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/list/victims = xenoa_focus_living()
	xenoa_finish()
	var/mob/living/carbon/human/wisher = locate() in victims
	if(!wisher)
		return
	switch(rand(1, 4))
		if(1)
			to_chat(wisher, "<span class='notice'>Pragniesz siły. Artefakt ci jej udziela...</span>")
			wisher.dna?.add_mutation(HULK)
			wisher.dna?.add_mutation(CLOWNMUT)
		if(2)
			to_chat(wisher, "<span class='notice'>Pragniesz bogactwa. Artefakt ci je daje...</span>")
			for(var/i in 1 to 3)
				new /obj/item/stack/spacecash/c1000(get_turf(wisher))
			wisher.apply_status_effect(/datum/status_effect/xenoa_curse, 5 MINUTES)
		if(3)
			to_chat(wisher, "<span class='notice'>Pragniesz zdrowia. Artefakt cię uzdrawia...</span>")
			wisher.fully_heal()
			wisher.dna?.add_mutation(DWARFISM)
		if(4)
			to_chat(wisher, "<span class='notice'>Pragniesz wiedzy. Artefakt wlewa ci ją do głowy...</span>")
			SSresearch.science_tech?.add_point_type(TECHWEB_POINT_TYPE_GENERIC, 3000)
			wisher.adjustOrganLoss(ORGAN_SLOT_BRAIN, 40)
	to_chat(wisher, "<span class='warning'>...ale coś poszło nie tak.</span>")
	xenoa_log(wisher, "spełnił życzenie")
	component_parent.calcify()

/// A61 Cyborgizator
/datum/xenoartifact_trait/major/borging
	label_name = "Borging"
	label_desc = "Borging: artefakt wciąga dotykającego i przerabia go na cyborga."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_TRAITS_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	weight = 39
	conductivity = 36

/datum/xenoartifact_trait/major/borging/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		victim.visible_message("<span class='danger'>[component_parent.parent] wciąga [victim] i wypluwa cyborga!</span>")
		xenoa_log(victim, "zamienił w cyborga")
		INVOKE_ASYNC(victim, TYPE_PROC_REF(/mob/living/carbon/human, Robotize))
		break
	xenoa_finish()

/// A62 Wytwórca drobiazgów (rodzaj losowany na artefakt)
/datum/xenoartifact_trait/major/spawning
	label_name = "Spawning"
	label_desc = "Spawning: artefakt wyrzuca z siebie drobiazgi jednego rodzaju."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 45
	///Rodzaje do wylosowania
	var/list/categories = list(
		"trash" = list(/obj/item/trash/chips, /obj/item/trash/candy, /obj/item/trash/raisins),
		"bananas" = list(/obj/item/food/grown/banana),
		"instruments" = list(/obj/item/instrument/violin, /obj/item/instrument/guitar, /obj/item/instrument/harmonica, /obj/item/instrument/trumpet, /obj/item/instrument/accordion),
		"plushies" = list(/obj/item/toy/plush/carpplushie, /obj/item/toy/plush/lizardplushie, /obj/item/toy/plush/beeplushie, /obj/item/toy/plush/slimeplushie, /obj/item/toy/plush/moth),
		"bread" = list(/obj/item/food/bread/plain, /obj/item/food/breadslice/plain, /obj/item/food/baguette),
		"meat" = list(/obj/item/food/meat/slab),
	)
	var/list/chosen
	var/max_items = 3

/datum/xenoartifact_trait/major/spawning/New(atom/_parent)
	chosen = categories[pick(categories)]
	return ..()

/datum/xenoartifact_trait/major/spawning/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	for(var/i in 1 to max(1, round(max_items * xenoa_power())))
		var/spawn_type = pick(chosen)
		var/atom/movable/thing = new spawn_type(center)
		thing.throw_at(get_ranged_target_turf(center, pick(GLOB.alldirs), 2), 2, 1)

/datum/xenoartifact_trait/major/spawning/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_RANDOMISED)

/// A63 Wytwórca zwierząt: przyjazne zwierzęta
/datum/xenoartifact_trait/major/breeding
	label_name = "Breeding"
	label_desc = "Breeding: z artefaktu wyskakują przyjazne zwierzęta."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 6
	conductivity = 45
	var/list/animals = list(/mob/living/basic/pet/cat, /mob/living/basic/pet/dog/corgi, /mob/living/basic/goat, /mob/living/basic/pet/fox, /mob/living/basic/rabbit, /mob/living/basic/chicken)
	///Stworzenia, które jeszcze żyją (limit)
	var/list/spawned = list()
	var/max_spawned = 4

/datum/xenoartifact_trait/major/breeding/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/datum/weakref/ref as anything in spawned)
		var/mob/living/creature = ref.resolve()
		if(!creature || creature.stat == DEAD)
			spawned -= ref
	if(length(spawned) >= max_spawned)
		return
	var/mob/living/creature = new_creature()
	spawned += WEAKREF(creature)
	new /obj/effect/temp_visual/small_smoke/halfsecond(get_turf(creature))

/datum/xenoartifact_trait/major/breeding/proc/new_creature()
	var/creature_type = pick(animals)
	return new creature_type(xenoa_turf())

/datum/xenoartifact_trait/major/breeding/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("tworzyć przyjazne zwierzęta"))

/// A63 Wytwórca zwierząt: małpy (5% goryl)
/datum/xenoartifact_trait/major/breeding/monkeys
	label_name = "Breeding Δ"
	label_desc = "Breeding Δ: z artefaktu wyskakują małpy. Czasem coś większego."
	conductivity = 48

/datum/xenoartifact_trait/major/breeding/monkeys/new_creature()
	if(prob(5))
		return new /mob/living/simple_animal/hostile/gorilla(xenoa_turf())
	return new /mob/living/carbon/monkey(xenoa_turf())

/datum/xenoartifact_trait/major/breeding/monkeys/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("tworzyć małpy"))

/// A64 Wytwórca surowców: arkusze, rudy albo gotówka (losowane na artefakt)
/datum/xenoartifact_trait/major/materializing
	label_name = "Materializing"
	label_desc = "Materializing: artefakt wypluwa surowce."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 9
	conductivity = 45
	var/list/categories = list(
		"sheets" = list(/obj/item/stack/sheet/iron, /obj/item/stack/sheet/glass, /obj/item/stack/sheet/plastic),
		"ores" = list(/obj/item/stack/ore/gold, /obj/item/stack/ore/silver, /obj/item/stack/ore/plasma, /obj/item/stack/ore/uranium),
		"cash" = list(/obj/item/stack/spacecash/c100),
	)
	var/list/chosen
	var/stack_amount = 5
	///Ile razy jeszcze coś wytworzy (bez limitu artefakt z zegarem byłby drukarką pieniędzy)
	var/uses_left = 10

/datum/xenoartifact_trait/major/materializing/New(atom/_parent)
	chosen = categories[pick(categories)]
	return ..()

/datum/xenoartifact_trait/major/materializing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!. || uses_left <= 0)
		return
	uses_left--
	var/spawn_type = pick(chosen)
	if(ispath(spawn_type, /obj/item/stack))
		new spawn_type(xenoa_turf(), max(1, round(stack_amount * xenoa_power())))
	else
		new spawn_type(xenoa_turf())

/datum/xenoartifact_trait/major/materializing/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_RANDOMISED, XENOA_TRAIT_HINT_TWIN_VARIANT("tworzyć arkusze, rudy albo gotówkę"))

/// A64 Wytwórca surowców: części maszyn najwyższego poziomu
/datum/xenoartifact_trait/major/materializing/parts
	label_name = "Materializing Δ"
	label_desc = "Materializing Δ: artefakt wypluwa doskonałe części maszyn."
	rarity = XENOA_TRAIT_WEIGHT_EPIC
	conductivity = 48
	uses_left = 5
	categories = list("parts" = list(/obj/item/stock_parts/capacitor/quadratic, /obj/item/stock_parts/scanning_module/triphasic, /obj/item/stock_parts/manipulator/femto, /obj/item/stock_parts/micro_laser/quadultra, /obj/item/stock_parts/matter_bin/bluespace))

/datum/xenoartifact_trait/major/materializing/parts/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("tworzyć części maszyn"))

/// A65 Podział: raz na artefakt tworzy obok nowy artefakt
/datum/xenoartifact_trait/major/mitotic
	label_name = "Mitotic"
	label_desc = "Mitotic: artefakt pączkuje. Raz w życiu oddziela z siebie nowy artefakt."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 12
	conductivity = 45
	var/used = FALSE

/datum/xenoartifact_trait/major/mitotic/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!. || used)
		return
	used = TRUE
	var/obj/item/xenoartifact/child = new(xenoa_turf())
	child.visible_message("<span class='notice'>[component_parent.parent] dzieli się na dwoje!</span>")

/// A66 Przetwórnia jedzenia: przedmioty na kaflu artefaktu zamieniają się w jedzenie
/datum/xenoartifact_trait/major/digesting
	label_name = "Digesting"
	label_desc = "Digesting: artefakt trawi przedmioty leżące obok i oddaje je jako jedzenie."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 15
	conductivity = 45
	var/list/foods = list(/obj/item/food/bread/plain, /obj/item/food/donut, /obj/item/food/cookie, /obj/item/food/pizzaslice/margherita, /obj/item/food/meat/slab)

/datum/xenoartifact_trait/major/digesting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/eaten = 0
	for(var/obj/item/thing in xenoa_turf())
		if(!xenoa_can_consume(thing) || istype(thing, /obj/item/food) || thing.w_class > WEIGHT_CLASS_NORMAL)
			continue
		var/food_type = pick(foods)
		new food_type(get_turf(thing))
		qdel(thing)
		if(++eaten >= 3)
			break

/// A67 Transmutacja: przedmiot na kaflu zamienia się w ustalony przedmiot
/datum/xenoartifact_trait/major/transmuting
	label_name = "Transmuting"
	label_desc = "Transmuting: artefakt przerabia leżący obok przedmiot zawsze w tę samą rzecz."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 18
	conductivity = 45
	var/list/results = list(/obj/item/bikehorn, /obj/item/toy/eightball, /obj/item/toy/figure, /obj/item/clothing/head/that, /obj/item/toy/crayon/rainbow, /obj/item/stack/sheet/iron, /obj/item/toy/cards/deck, /obj/item/grown/bananapeel)
	var/result

/datum/xenoartifact_trait/major/transmuting/New(atom/_parent)
	result = pick(results)
	return ..()

/datum/xenoartifact_trait/major/transmuting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/obj/item/thing in xenoa_turf())
		if(!xenoa_can_consume(thing) || thing.type == result)
			continue
		new result(get_turf(thing))
		do_sparks(1, FALSE, thing)
		qdel(thing)
		return

/datum/xenoartifact_trait/major/transmuting/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_RANDOMISED)

/// A68 Kamień Midasa: drobne przedmioty obok zamieniają się w złoto
/datum/xenoartifact_trait/major/gilding
	label_name = "Gilding"
	label_desc = "Gilding: artefakt lśni złotem. Drobne przedmioty obok zamieniają się w złoto."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 21
	conductivity = 45

/datum/xenoartifact_trait/major/gilding/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/gilded = 0
	for(var/obj/item/thing in range(1, xenoa_turf()))
		if(!xenoa_can_consume(thing) || thing.w_class > WEIGHT_CLASS_SMALL || istype(thing, /obj/item/stack/sheet/mineral/gold))
			continue
		new /obj/item/stack/sheet/mineral/gold(get_turf(thing))
		qdel(thing)
		if(++gilded >= 2)
			break

/// A69 Kuźnia fantasy: losowe afiksy przedmiotów (jak RPG czarodzieja)
/datum/xenoartifact_trait/major/enchanting
	label_name = "Enchanting"
	label_desc = "Enchanting: artefakt nasyca przedmioty wokół mocą. Dostają losowe premie albo kary."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 24
	conductivity = 45

/datum/xenoartifact_trait/major/enchanting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/obj/item/thing in range(1, xenoa_turf()))
		if(thing == component_parent.parent || thing.rpg_loot)
			continue
		thing.rpg_loot = new /datum/rpg_loot(thing)

/// A70 Aura handlarza: podnosi cenę sprzedaży innych artefaktów wokół (raz na artefakt)
/datum/xenoartifact_trait/major/appraising
	label_name = "Appraising"
	label_desc = "Appraising: artefakt dodaje blasku innym artefaktom wokół. Rośnie ich cena u kupców."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 27
	conductivity = 45

/datum/xenoartifact_trait/major/appraising/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/atom/movable/thing in range(2, xenoa_turf()))
		if(thing == component_parent.parent || !thing.GetComponent(/datum/component/xenoartifact) || HAS_TRAIT(thing, TRAIT_XENOA_APPRAISED))
			continue
		thing.item_price = round(thing.item_price * 1.25)
		ADD_TRAIT(thing, TRAIT_XENOA_APPRAISED, REF(src))
		thing.add_filter("xenoa_appraised", 2, list("type" = "outline", "color" = "#ffd700", "size" = 1))

/// A71 Niespodzianka
/datum/xenoartifact_trait/major/surprising
	label_name = "Surprising"
	label_desc = "Surprising: artefakt ma dla ciebie niespodziankę."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 30
	conductivity = 45
	var/list/gifts = list(/obj/item/bikehorn, /obj/item/toy/snappop, /obj/item/food/pie/cream, /obj/item/food/cake/birthday, /obj/item/toy/cattoy, /obj/item/toy/spinningtoy, /obj/item/clothing/mask/fakemoustache, /obj/item/toy/gun, /obj/item/toy/foamblade, /obj/item/coin/gold)

/datum/xenoartifact_trait/major/surprising/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/gift_type = pick(gifts)
	new gift_type(xenoa_turf())
	playsound(xenoa_turf(), 'sound/items/party_horn.ogg', 50, TRUE)

/// A72 Mroczny ołtarz: przyjmuje mięso i narządy, daje nagrody
/datum/xenoartifact_trait/major/sacrificial
	label_name = "Sacrificial"
	label_desc = "Sacrificial: artefakt łaknie ofiar. Za mięso i narządy położone obok daje nagrodę."
	xenoa_family = XENOA_FAMILY_SYNTHESIS
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 33
	conductivity = 45
	///Czy już dał nowy artefakt
	var/gave_artifact = FALSE

/datum/xenoartifact_trait/major/sacrificial/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/offered = 0
	for(var/obj/item/thing in xenoa_turf())
		if(!istype(thing, /obj/item/organ) && !istype(thing, /obj/item/food/meat))
			continue
		if(!xenoa_can_consume(thing))
			continue
		offered += istype(thing, /obj/item/organ) ? 2 : 1
		qdel(thing)
	if(!offered)
		return
	var/turf/center = xenoa_turf()
	center.visible_message("<span class='warning'>[component_parent.parent] pochłania ofiarę i zaczyna lśnić czerwienią.</span>")
	playsound(center, 'sound/magic/enter_blood.ogg', 50, TRUE)
	//Nowy artefakt tylko raz, inaczej kostki małp dawałyby farmę artefaktów
	if(offered >= 4 && !gave_artifact && prob(25))
		gave_artifact = TRUE
		new /obj/item/xenoartifact(center)
	else if(offered >= 2)
		new /obj/item/coin/gold(center)
		for(var/mob/living/victim as anything in xenoa_living_in_range(1))
			victim.heal_overall_damage(10 * offered, 10 * offered)
	else
		new /obj/item/stack/spacecash/c100(center)

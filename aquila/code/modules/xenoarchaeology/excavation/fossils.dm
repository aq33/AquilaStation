// AQUILA - wykopaliska (nauka, PR B, XA4/XA7): skamieliny i zakonserwowane nasiona prehistoryczne.
// Na wzór Baystation12 code/modules/xenoarcheaology/finds/fossils.dm (AGPLv3): kość, czaszka, czaszka z rogami, muszla
// i skamieniała roślina. Sprite'y Baya icons/obj/xenoarchaeology_finds.dmi (CC-BY-SA 3.0) w aquila/icons/obj/excavation/finds.dmi.
// Zmiany: skamielina zwierzęcia należy do jednego z 5 wymarłych gatunków i daje fragmenty genomu w rekonstruktorze
// (pomysł z Apollo/Persistence), ma cenę 200–600 kr i 300–800 punktów badań w badaczu (D15).

/obj/item/excavation_fossil
	name = "skamielina"
	desc = "Skamieniałe szczątki dawno wymarłego stworzenia."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "bone"
	w_class = WEIGHT_CLASS_SMALL
	force = 6
	throwforce = 6
	/// Gatunek (PREHISTORIC_*); null dla skamieniałych roślin
	var/species
	/// Ile fragmentów genomu daje w rekonstruktorze
	var/genome_fragments = 1
	/// Cena przy sprzedaży (D15: 200–600 kr)
	var/fossil_value = 0
	/// Punkty badań w badaczu (D15: 300–800)
	var/research_value = 0
	/// Gatunki, do których może należeć ta skamielina
	var/list/possible_species = list(PREHISTORIC_SAMAK, PREHISTORIC_DIYAAB, PREHISTORIC_SHANTAK, PREHISTORIC_TINDALOS)
	/// Wszystkie skamieliny w świecie (misja Wykopaliska, zlecenie handlowe)
	var/static/list/all_fossils = list()

/obj/item/excavation_fossil/Initialize(mapload)
	. = ..()
	all_fossils += src
	if(!species && length(possible_species))
		species = pick(possible_species)
	fossil_value = rand(200, 600)
	research_value = rand(300, 800)
	item_price = fossil_value

/obj/item/excavation_fossil/Destroy()
	all_fossils -= src
	return ..()

/obj/item/excavation_fossil/examine(mob/user)
	. = ..()
	var/species_name = prehistoric_species_name(species)
	if(species_name)
		. += span_notice("Po kształcie to szczątki gatunku: [species_name].")

/obj/item/excavation_fossil/bone
	name = "skamieniała kość"
	desc = "Skamieniała kość dawno wymarłego stworzenia. Z kilku kości i czaszki da się złożyć szkielet."

/obj/item/excavation_fossil/skull
	name = "skamieniała czaszka"
	desc = "Skamieniała czaszka dawno wymarłego stworzenia. Od niej zaczyna się składanie szkieletu."
	icon_state = "skull"
	genome_fragments = 2

/obj/item/excavation_fossil/skull/horned
	name = "skamieniała czaszka z rogami"
	desc = "Skamieniała czaszka z potężnymi rogami. Jej właściciel musiał być groźnym drapieżnikiem."
	icon_state = "hskull"
	possible_species = list(PREHISTORIC_SAMAK, PREHISTORIC_SHANTAK)

/obj/item/excavation_fossil/shell
	name = "skamieniała muszla"
	desc = "Skamieniała muszla wielkiego ślimaka sprzed milionów lat."
	icon_state = "shell"
	possible_species = list(PREHISTORIC_YITHIAN)

/obj/item/excavation_fossil/plant
	name = "skamieniała roślina"
	desc = "Odcisk liści i łodyg dawno wymarłej rośliny. Rekonstruktor odtworzy z niej nasiona."
	icon_state = "plant1"
	possible_species = null

/obj/item/excavation_fossil/plant/Initialize(mapload)
	. = ..()
	icon_state = "plant[rand(1, 4)]"

/// Polska nazwa gatunku wymarłego zwierzęcia
/proc/prehistoric_species_name(species)
	switch(species)
		if(PREHISTORIC_SAMAK)
			return "samak"
		if(PREHISTORIC_DIYAAB)
			return "diyaab"
		if(PREHISTORIC_SHANTAK)
			return "shantak"
		if(PREHISTORIC_YITHIAN)
			return "yithian"
		if(PREHISTORIC_TINDALOS)
			return "tindalos"

/// Nasiona roślin prehistorycznych (botanika AQ#649), które dają skamieniałe rośliny i zakonserwowane nasiona
GLOBAL_LIST_INIT(prehistoric_seed_types, list(
	/obj/item/plant_seeds/preset/alien/amauri,
	/obj/item/plant_seeds/preset/alien/gelthi,
	/obj/item/plant_seeds/preset/alien/jurlmah,
	/obj/item/plant_seeds/preset/alien/surik,
	/obj/item/plant_seeds/preset/alien/telriis,
	/obj/item/plant_seeds/preset/alien/thaadra,
	/obj/item/plant_seeds/preset/alien/vale,
))

/// Zakonserwowane nasiona prehistoryczne: znalezisko, które od razu zamienia się w paczkę nasion
/obj/effect/spawner/excavation_prehistoric_seeds
	name = "zakonserwowane nasiona prehistoryczne"
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "plant1"

/obj/effect/spawner/excavation_prehistoric_seeds/Initialize(mapload)
	. = ..()
	var/seed_type = pick(GLOB.prehistoric_seed_types)
	var/obj/item/seeds = new seed_type(loc)
	seeds.desc += " Przetrwały w skale miliony lat."
	return INITIALIZE_HINT_QDEL

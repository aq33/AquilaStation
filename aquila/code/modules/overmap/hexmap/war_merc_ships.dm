// AQUILA - najemnicy: okręty kompanii w sklepach stoczni (raport/ftl_mapa_10_najemnicy.md, §7). Przemalowane okręty
// NT (grafit i pomarańcz: kopie aquilas.dmi, „grzmot” i „wrobel” z innymi barwami) z prefiksem AQ. Stocznie sprzedają tylko je.

/// Nazwy okrętów kompanii (po prefiksie AQ)
GLOBAL_LIST_INIT(aquila_merc_ship_names, list(
	"Sokół", "Jastrząb", "Kruk", "Orlik", "Krogulec", "Pustułka", "Bielik", "Myszołów", "Kania", "Raróg",
	"Kobuz", "Błotniak", "Gadożer", "Puchacz", "Sęp", "Drzemlik",
))

/// Nazwa okrętu kompanii: prefiks AQ, nazwa z listy i klasa
/proc/aquila_merc_ship_name(ship_class)
	return "AQ [pick(GLOB.aquila_merc_ship_names)] ([ship_class])"

/obj/structure/overmap/nanotrasen/frigate/ai/aquila_merc
	icon = 'aquila/icons/overmap/ships/najemnicy_fregata.dmi'

/obj/structure/overmap/nanotrasen/frigate/ai/aquila_merc/Initialize(mapload)
	. = ..()
	name = aquila_merc_ship_name("fregata")

/obj/structure/overmap/nanotrasen/patrol_cruiser/ai/aquila_merc
	icon = 'aquila/icons/overmap/ships/najemnicy_krazownik.dmi'

/obj/structure/overmap/nanotrasen/patrol_cruiser/ai/aquila_merc/Initialize(mapload)
	. = ..()
	name = aquila_merc_ship_name("krążownik")

/obj/structure/overmap/nanotrasen/ai/fighter/aquila_merc
	icon = 'aquila/icons/overmap/ships/najemnicy_mysliwiec.dmi'

/obj/structure/overmap/nanotrasen/ai/fighter/aquila_merc/Initialize(mapload)
	. = ..()
	name = aquila_merc_ship_name("myśliwiec")

// AQUILA - technologie B.E.P.I.S. w nagrodach bitrunningu (decyzja PKT3 planu nauki).
// tg usunął maszynę B.E.P.I.S. (tgstation/tgstation#77259) i przeniósł jej technologie do nagród bitrunningu
// (tgstation/tgstation#82872). U nas bitrunning za ocenę A/S daje /obj/item/disk/tech_disk/research/random, który losuje
// z podtypów /obj/item/disk/tech_disk/research. Dawne węzły B.E.P.I.S. bez żadnej drogi odblokowania (ukryte, bez dysku)
// dostają tu swoje dyski. Pozostałe ukryte węzły B.E.P.I.S. (wszczepy bojowe, wszczep chirurgiczny, rafineria plazmy)
// miały dyski już wcześniej (code/modules/shuttle/super_cruise/orbital_poi_generator/loot/research_disks.dm).
// Dysk badawczy tylko odsłania węzeł w techwebie (copy_research_to z jednym odkrytym węzłem na świeżym techwebie dysku),
// więc nie kopiuje cudzych badań (tgstation/tgstation#89853).

/// Wszystkie technologie B.E.P.I.S., które bitrunning może dać jako dysk
GLOBAL_LIST_INIT(bepis_node_ids, list(
	"mod_experimental",
	"sticky_basic",
	"sticky_advanced",
	"ship_shield_tech",
	"adv_combat_cyber_implants",
	"linkedsurgery_implant",
	"plasmarefiner",
))

/obj/item/disk/tech_disk/research/mod_experimental
	node_id = "mod_experimental"

/obj/item/disk/tech_disk/research/sticky_basic
	node_id = "sticky_basic"

/obj/item/disk/tech_disk/research/sticky_advanced
	node_id = "sticky_advanced"

/obj/item/disk/tech_disk/research/ship_shield_tech
	node_id = "ship_shield_tech"

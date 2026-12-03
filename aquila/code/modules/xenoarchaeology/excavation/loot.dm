// AQUILA - wykopaliska (nauka, PR B, XA4): co siedzi w dziwnych skałach.
// Stopnie jak w Nova Sector (xenoarch_reward.dm: 50 / 37 / 13%), ale bez śmieci: ze skał wypadają tylko skamieliny,
// nasiona prehistoryczne i specjalne przedmioty anomaliowe (uwaga użytkownika przy XA4). Broń rzadko i tylko uszkodzona,
// do naprawy w odzyskiwaczu (D16). Klucze to stopnie jako tekst (BYOND 516 nie przyjmuje liczbowych kluczy w list()).

GLOBAL_LIST_INIT(excavation_loot, list(
	"[EXCAVATION_TIER_COMMON]" = list(
		/obj/item/excavation_fossil/bone = 30,
		/obj/item/excavation_fossil/skull = 12,
		/obj/item/excavation_fossil/skull/horned = 5,
		/obj/item/excavation_fossil/shell = 12,
		/obj/item/excavation_fossil/plant = 16,
		/obj/effect/spawner/excavation_prehistoric_seeds = 10,
	),
	"[EXCAVATION_TIER_UNCOMMON]" = list(
		/obj/item/excavation_fossil/skull = 8,
		/obj/item/excavation_fossil/skull/horned = 6,
		/obj/item/xenoartifact = 10,
	),
	"[EXCAVATION_TIER_RARE]" = list(
		/obj/item/xenoartifact = 10,
		/obj/item/excavation_broken/tech = 8,
		/obj/item/excavation_broken/weapon = 4,
	),
))

/// Co wychodzi z odzyskiwacza: rodzaj uszkodzonego znaleziska -> typ -> waga
GLOBAL_LIST_INIT(excavation_recover_loot, list(
	"weapon" = list(
		/obj/item/gun/energy/laser/retro = 10,
	),
	"tech" = list(
		/obj/item/stock_parts/cell/high = 10,
	),
))

/// Losuje stopień znaleziska: 50 / 37 / 13%
/proc/excavation_roll_tier()
	switch(rand(1, 100))
		if(1 to 50)
			return EXCAVATION_TIER_COMMON
		if(51 to 87)
			return EXCAVATION_TIER_UNCOMMON
	return EXCAVATION_TIER_RARE

/// Losuje typ znaleziska danego stopnia
/proc/excavation_pick_find(tier)
	var/list/table = GLOB.excavation_loot["[tier]"]
	if(!length(table))
		table = GLOB.excavation_loot["[EXCAVATION_TIER_COMMON]"]
	return pickweight(table)

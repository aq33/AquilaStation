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
		/obj/item/excavation_glowing_crystal = 6,
		/obj/effect/spawner/excavation_anomalous_item = 6,
		/obj/item/excavation_talking_crystal = 3,
	),
	"[EXCAVATION_TIER_UNCOMMON]" = list(
		/obj/item/excavation_fossil/skull = 8,
		/obj/item/excavation_fossil/skull/horned = 6,
		/obj/item/xenoartifact = 10,
		/obj/effect/spawner/excavation_anomalous_item = 6,
		/obj/item/storage/box/excavation_surprise = 4,
		/obj/item/reagent_containers/glass/beaker/excavation_bottomless = 4,
		/obj/item/reagent_containers/food/drinks/drinkingglass/excavation_bottomless = 3,
		/obj/item/clothing/mask/gas/excavation_breather = 3,
		/obj/item/clothing/mask/gas/excavation_poltergeist = 3,
		/obj/effect/spawner/excavation_tele_dice = 3,
		/obj/item/stock_parts/cell/excavation_crystal = 3,
		/obj/item/stock_parts/cell/excavation_alien = 3,
		/obj/item/stack/ore/bluespace_crystal = 3,
		/obj/item/excavation_activator_key = 3,
		/obj/item/pickaxe/excavation_alien = 3,
		/obj/item/instrument/piano_synth/excavation = 2,
		/obj/item/excavation_vampiric_statuette = 2,
		/obj/item/soulstone/anybody = 1,
	),
	"[EXCAVATION_TIER_RARE]" = list(
		/obj/item/xenoartifact = 10,
		/obj/item/excavation_broken/tech = 8,
		/obj/item/excavation_broken/weapon = 6,
		/obj/item/excavation_wand/teleport = 2,
		/obj/item/excavation_wand/fire = 2,
		/obj/item/excavation_wand/frost = 2,
		/obj/item/excavation_wand/lightning = 2,
		/obj/item/excavation_wand/walls = 2,
		/obj/item/excavation_wand/staff_light = 2,
		/obj/item/excavation_wand/staff_light/shadow = 2,
		/obj/item/excavation_wand/staff_light/animalize = 1,
		/obj/item/storage/backpack/holding/excavation = 2,
		/obj/effect/spawner/excavation_alien_tool = 3,
		/obj/item/bedsheet/excavation_invisibility = 1,
	),
))

/// Co wychodzi z odzyskiwacza: rodzaj uszkodzonego znaleziska -> typ -> waga.
/// Broń jest tylko tutaj: ze skały wychodzi uszkodzona i trzeba ją naprawić (D16).
GLOBAL_LIST_INIT(excavation_recover_loot, list(
	"weapon" = list(
		/obj/item/gun/energy/laser/excavation_relic = 10,
		/obj/item/gun/ballistic/revolver/excavation_alien = 8,
		/obj/item/excavation_alien_blade = 8,
		/obj/item/gun/energy/excavation_alien = 6,
		/obj/item/spear/excavation_tele = 5,
		/obj/item/melee/sabre/excavation_cutlass = 5,
		/obj/item/shield/riot/buckler/excavation = 5,
		/obj/item/melee/sabre/excavation_rapier = 4,
		/obj/item/excavation_phase_claws = 3,
		/obj/item/melee/sabre/excavation_burning = 2,
	),
	"tech" = list(
		/obj/item/stock_parts/cell/excavation_alien = 8,
		/obj/item/stock_parts/cell/excavation_crystal = 6,
		/obj/item/pickaxe/excavation_alien = 6,
		/obj/effect/spawner/excavation_alien_tool = 6,
		/obj/item/excavation_activator_key = 4,
	),
))

/// Losuje stopień znaleziska: 50 / 37 / 13%
/proc/excavation_roll_tier()
	var/roll = rand(1, 100)
	if(roll <= 50)
		return EXCAVATION_TIER_COMMON
	if(roll <= 87)
		return EXCAVATION_TIER_UNCOMMON
	return EXCAVATION_TIER_RARE

/// Losuje typ znaleziska danego stopnia
/proc/excavation_pick_find(tier)
	var/list/table = GLOB.excavation_loot["[tier]"]
	if(!length(table))
		table = GLOB.excavation_loot["[EXCAVATION_TIER_COMMON]"]
	return pickweight(table)

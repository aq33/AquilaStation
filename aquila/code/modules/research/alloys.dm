// AQUILA - stopy specjalne (MA4, decyzja D51 planu nauki: stałe receptury w maszynie badań, kadłub bez zmian).
// Pomysł z Apollo Station: metal łączony z minerałem daje stop o własnych cechach, a ze stopu buduje się ściany.
// U nas bez dowolnych proporcji (nie przetrwałyby zapisu struktury statku): trzy stałe receptury w protolacie,
// odblokowane w węźle zaawansowanej technologii górniczej. Arkusz kładzie się na dźwigar jak zwykły minerał.
// Kadłub okrętu (durastal, duran) zostaje bez zmian.

/// Stop specjalny: arkusz z protolatu, z którego na dźwigarze powstaje ściana o własnych cechach
/obj/item/stack/sheet/aquila_alloy
	name = "stop"
	singular_name = "arkusz stopu"
	icon_state = "sheet-plasteel"
	item_state = "sheet-plasteel"
	throwforce = 10
	flags_1 = CONDUCT_1
	resistance_flags = FIRE_PROOF
	material_flags = NONE

/obj/item/stack/sheet/aquila_alloy/uranium_steel
	name = "stal uranowa"
	singular_name = "arkusz stali uranowej"
	desc = "Ciężki stop żelaza i zubożonego uranu. Ściana z niego wytrzymuje wybuchy, które rozrywają zwykłe ściany."
	color = "#8fae7a"
	mats_per_unit = list(/datum/material/iron = MINERAL_MATERIAL_AMOUNT, /datum/material/uranium = MINERAL_MATERIAL_AMOUNT)
	merge_type = /obj/item/stack/sheet/aquila_alloy/uranium_steel
	walltype = /turf/closed/wall/mineral/iron/aquila_uranium_steel

/obj/item/stack/sheet/aquila_alloy/acidproof
	name = "stop kwasoodporny"
	singular_name = "arkusz stopu kwasoodpornego"
	desc = "Stop tytanu ze złotem. Kwas spływa po nim, nie zostawiając śladu."
	color = "#d6c27a"
	armor = list("melee" = 0, "bullet" = 0, "laser" = 0, "energy" = 0, "bomb" = 0, "bio" = 0, "rad" = 0, "fire" = 100, "acid" = 100, "stamina" = 0, "bleed" = 0)
	mats_per_unit = list(/datum/material/titanium = MINERAL_MATERIAL_AMOUNT, /datum/material/gold = MINERAL_MATERIAL_AMOUNT * 0.5)
	merge_type = /obj/item/stack/sheet/aquila_alloy/acidproof
	walltype = /turf/closed/wall/mineral/iron/aquila_acidproof

/obj/item/stack/sheet/aquila_alloy/thermosteel
	name = "termostal"
	singular_name = "arkusz termostali"
	desc = "Plastal z domieszką pyłu diamentowego. Nie przewodzi ciepła, a termit nie potrafi jej przepalić."
	color = "#c8744a"
	mats_per_unit = list(/datum/material/iron = MINERAL_MATERIAL_AMOUNT, /datum/material/plasma = MINERAL_MATERIAL_AMOUNT, /datum/material/diamond = MINERAL_MATERIAL_AMOUNT * 0.25)
	merge_type = /obj/item/stack/sheet/aquila_alloy/thermosteel
	walltype = /turf/closed/wall/mineral/diamond/aquila_thermosteel

/obj/item/stack/sheet/aquila_alloy/uranium_steel/fifty
	amount = 50

/obj/item/stack/sheet/aquila_alloy/acidproof/fifty
	amount = 50

/obj/item/stack/sheet/aquila_alloy/thermosteel/fifty
	amount = 50

// Ściany ze stopów: wygląd żelaznej ściany w kolorze stopu, łączą się z resztą ścian jak ściany mineralne

/turf/closed/wall/mineral/iron/aquila_uranium_steel
	name = "ściana ze stali uranowej"
	desc = "Ściana obłożona stalą uranową. Bardzo trudno ją rozbić, nawet wybuchem."
	color = "#8fae7a"
	sheet_type = /obj/item/stack/sheet/aquila_alloy/uranium_steel
	explosion_block = 4
	hardness = 10
	slicing_duration = 200
	rust_resistance = RUST_RESISTANCE_REINFORCED

/// Wybuch działa na ścianę ze stali uranowej o stopień słabiej, a lekki jej nie rusza
/turf/closed/wall/mineral/iron/aquila_uranium_steel/ex_act(severity, target)
	if(target == src)
		return ..()
	if(severity >= EXPLODE_LIGHT)
		return
	return ..(severity + 1, target)

/turf/closed/wall/mineral/iron/aquila_acidproof
	name = "ściana kwasoodporna"
	desc = "Ściana obłożona stopem tytanu ze złotem. Kwas jej nie rusza."
	color = "#d6c27a"
	sheet_type = /obj/item/stack/sheet/aquila_alloy/acidproof
	explosion_block = 2

/turf/closed/wall/mineral/iron/aquila_acidproof/acid_act(acidpwr, acid_volume)
	return FALSE

/// Podtyp diamentowej ściany: komponent termitu zna diamentową ścianę razem z podtypami i jej nie przepala
/turf/closed/wall/mineral/diamond/aquila_thermosteel
	name = "ściana z termostali"
	desc = "Ściana obłożona termostalą. Nie przepuszcza ciepła i nie da się jej przepalić termitem."
	icon = 'aquila/icons/paradise/turf/walls/32x40iron_wall.dmi'
	icon_state = "iron_wall-0"
	base_icon_state = "iron_wall"
	color = "#c8744a"
	sheet_type = /obj/item/stack/sheet/aquila_alloy/thermosteel
	explosion_block = 2
	thermal_conductivity = 0
	heat_capacity = 1e6

// Stałe receptury w protolacie

/datum/design/aquila_uranium_steel
	name = "Stal uranowa (stop żelaza i uranu)"
	desc = "Arkusz stopu na ściany odporne na wybuchy."
	id = "aq_uranium_steel"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = MINERAL_MATERIAL_AMOUNT, /datum/material/uranium = MINERAL_MATERIAL_AMOUNT)
	build_path = /obj/item/stack/sheet/aquila_alloy/uranium_steel
	category = list("Stock Parts")
	departmental_flags = DEPARTMENTAL_FLAG_CARGO | DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_ENGINEERING
	maxstack = 50

/datum/design/aquila_acidproof
	name = "Stop kwasoodporny (stop tytanu i złota)"
	desc = "Arkusz stopu na ściany odporne na kwas."
	id = "aq_acidproof_alloy"
	build_type = PROTOLATHE
	materials = list(/datum/material/titanium = MINERAL_MATERIAL_AMOUNT, /datum/material/gold = MINERAL_MATERIAL_AMOUNT * 0.5)
	build_path = /obj/item/stack/sheet/aquila_alloy/acidproof
	category = list("Stock Parts")
	departmental_flags = DEPARTMENTAL_FLAG_CARGO | DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_ENGINEERING
	maxstack = 50

/datum/design/aquila_thermosteel
	name = "Termostal (stop żelaza, plazmy i diamentu)"
	desc = "Arkusz stopu na ściany, które nie przewodzą ciepła i są odporne na termit."
	id = "aq_thermosteel"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = MINERAL_MATERIAL_AMOUNT, /datum/material/plasma = MINERAL_MATERIAL_AMOUNT, /datum/material/diamond = MINERAL_MATERIAL_AMOUNT * 0.25)
	build_path = /obj/item/stack/sheet/aquila_alloy/thermosteel
	category = list("Stock Parts")
	departmental_flags = DEPARTMENTAL_FLAG_CARGO | DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_ENGINEERING
	maxstack = 50

/datum/techweb_node/adv_mining/New()
	. = ..()
	design_ids += list("aq_uranium_steel", "aq_acidproof_alloy", "aq_thermosteel")

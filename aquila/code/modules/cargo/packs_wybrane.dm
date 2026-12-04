// Skrzynie wybrane z przeglądu zaopatrzenia w innych kodach (raport/skrzynie_01_przeglad_kodow.md).
// Pierwsze pięć zawiera przedmioty, które już mamy w grze, ale nie dało się ich zamówić.

/datum/supply_pack/emergency/inflatable
	name = "Nadmuchiwane ściany"
	desc = "Sześć złożonych nadmuchiwanych ścian do szybkiego odcięcia wyłomu i uszczelniacz Flexi do łatania rozdartych."
	cost = 600
	contains = list(
		/obj/item/inflatable,
		/obj/item/inflatable,
		/obj/item/inflatable,
		/obj/item/inflatable,
		/obj/item/inflatable,
		/obj/item/inflatable,
		/obj/item/sealant,
	)
	crate_name = "skrzynia z nadmuchiwanymi ścianami"
	crate_type = /obj/structure/closet/crate/internals

/datum/supply_pack/security/holster
	name = "Kabury naramienne"
	desc = "Dwie kabury naramienne na pistolet i amunicję. Broń sprzedawana osobno."
	cost = 500
	contains = list(
		/obj/item/clothing/accessory/holster,
		/obj/item/clothing/accessory/holster,
	)
	crate_name = "skrzynia z kaburami"

/datum/supply_pack/medical/medipens
	name = "Medipeny ratunkowe"
	desc = "Dwa medipeny z epinefryną i trzy medipeny pierwszej pomocy do szybkiego ustabilizowania rannych."
	cost = 600
	contains = list(
		/obj/item/reagent_containers/hypospray/medipen,
		/obj/item/reagent_containers/hypospray/medipen,
		/obj/item/reagent_containers/hypospray/medipen/ekit,
		/obj/item/reagent_containers/hypospray/medipen/ekit,
		/obj/item/reagent_containers/hypospray/medipen/ekit,
	)
	crate_name = "skrzynia z medipenami"
	crate_type = /obj/structure/closet/crate/medical

/datum/supply_pack/medical/wheelchair
	name = "Wózek inwalidzki"
	desc = "Składany wózek inwalidzki dla pacjentów, którzy na razie nie wstaną o własnych siłach."
	cost = 400
	contains = list(/obj/vehicle/ridden/wheelchair)
	crate_name = "skrzynia z wózkiem inwalidzkim"
	crate_type = /obj/structure/closet/crate/medical

/datum/supply_pack/service/jukebox
	name = "Szafa grająca"
	desc = "Szafa grająca na drugą imprezę. Przykręć ją kluczem w wybranym miejscu."
	cost = 3000
	contains = list(/obj/machinery/jukebox)
	crate_name = "skrzynia z szafą grającą"
	crate_type = /obj/structure/closet/crate/large

/datum/supply_pack/service/jukebox/fill(obj/structure/closet/crate/C)
	..()
	// Maszyny powstają przykręcone, a szafę trzeba najpierw postawić na miejscu
	for(var/obj/machinery/jukebox/jukebox in C)
		jukebox.setAnchored(FALSE)

// Nowe przedmioty: racje (port Yogstation), skrzynia ślubna i przenośna jednostka grawitacji (port tg)

/datum/supply_pack/organic/mre
	name = "Racje żywnościowe"
	desc = "Pięć racji żywnościowych na wypadek kryzysu: odcięty pokład, drużyna abordażowa albo pusta kuchnia. Dwie racje z menu 1 i po jednej z menu 2, 3 i 4."
	cost = 1000
	contains = list(
		/obj/item/storage/box/mre,
		/obj/item/storage/box/mre,
		/obj/item/storage/box/mre/menu2,
		/obj/item/storage/box/mre/menu3,
		/obj/item/storage/box/mre/menu4,
	)
	crate_name = "skrzynia z racjami żywnościowymi"

/datum/supply_pack/service/wedding
	name = "Skrzynia ślubna"
	desc = "Wszystko na ślub na pokładzie, brakuje tylko kapłana. Zawiera suknię ślubną, smoking, pas smokingowy, welon, trzy bukiety i butelkę szampana."
	cost = 600
	contains = list(
		/obj/item/clothing/under/dress/wedding_dress,
		/obj/item/clothing/under/suit/tuxedo,
		/obj/item/storage/belt/fannypack/cummerbund,
		/obj/item/clothing/head/weddingveil,
		/obj/item/bouquet,
		/obj/item/bouquet/sunflower,
		/obj/item/bouquet/poppy,
		/obj/item/reagent_containers/food/drinks/bottle/champagne,
	)
	crate_name = "skrzynia ślubna"

/datum/supply_pack/engineering/portagrav
	name = "Przenośna jednostka grawitacji"
	desc = "Przenośna jednostka grawitacji na wypadek awarii generatora grawitacji. Daje grawitację w promieniu kilku kratek, zasilana z ogniwa albo z kabla."
	cost = 1500
	contains = list(/obj/machinery/power/portagrav)
	crate_name = "skrzynia z przenośną jednostką grawitacji"
	crate_type = /obj/structure/closet/crate/engineering

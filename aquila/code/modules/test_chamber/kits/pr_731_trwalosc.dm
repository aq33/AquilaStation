// aq33/AquilaStation#731 - trwałość między zmianami (aquila/code/modules/persistence/)

/datum/test_chamber_kit/pr_731
	name = "Trwałość: kolekcja, kulki z pluszakami, trwałe szafy"
	pr = "aq33/AquilaStation#731"
	description = "Otwórz paczkę kart i kulki z pluszakami (w ręce, 2,5 s). Włóż karty i pluszaki do klasera (pierwsze włożenie przypisuje klaser do postaci), obejrzyj postęp kolekcji, wyjmij coś z klasera. Pluszak z granatem w środku i pluszowa Nar'Sie nie wchodzą. Zbuduj trwałą szafę albo postaw zrzuconą, włóż zapasy i słoik z okazem (kliknij słoik dowolnym przedmiotem). Szafy i lodówki wracają tylko wtedy, gdy załoga zachowa okręt w głosowaniu po rundzie; nowy okręt zaczyna z pustymi."
	items = list(
		/obj/item/aquila_card_pack = 2,
		/obj/item/aquila_plush_capsule = 3,
		/obj/item/aquila_card_binder = 1,
		/obj/item/toy/plush/narplush = 1,
		/obj/structure/closet/aquila_persistent = 1,
		/obj/item/aquila_specimen = 2,
		/obj/item/stack/sheet/iron/ten = 1,
	)

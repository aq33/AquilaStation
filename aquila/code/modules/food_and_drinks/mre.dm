// Racje żywnościowe (MRE), port z Yogstation (yogstation/code/game/objects/items/storage/mre.dm).
// Jedzenie z naszej kuchni, własne są tylko pizza z racji i kawa rozpuszczalna z menu 3.

/obj/item/storage/box/mre
	name = "racja żywnościowa Nanotrasen (menu 1)"
	desc = "Opakowanie z jedzeniem zawieszonym w kieszeni bluespace, które przetrwa wieki, jeśli masz szczęście. Może trafisz na legendarne menu 3 z pizzą pepperoni i kawą rozpuszczalną typu 2!"
	icon = 'aquila/icons/obj/mre.dmi'
	icon_state = "mre"
	item_state = "box"
	illustration = null
	foldable = null
	/// Data ważności losowana dla każdej racji, zbierz je wszystkie!
	var/expiry_date = 2401
	/// Opis zestawu pokazywany przy oglądaniu
	var/menu_desc = "Chleb z ketchupem i serkiem, stek, tabliczka czekolady."

/obj/item/storage/box/mre/Initialize(mapload)
	. = ..()
	expiry_date = rand(2300, 2700)

/obj/item/storage/box/mre/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Zawartość: [menu_desc]</span>"
	. += "<span class='notice'>Na opakowaniu jest data ważności: [expiry_date].</span>"

/obj/item/storage/box/mre/PopulateContents()
	new /obj/item/food/breadslice/creamcheese(src)
	new /obj/item/reagent_containers/food/condiment/pack/ketchup(src)
	new /obj/item/food/meat/steak/plain(src)
	new /obj/item/food/chocolatebar(src)

/obj/item/storage/box/mre/menu2
	name = "racja żywnościowa Nanotrasen (menu 2)"
	menu_desc = "Omlet warzywny, frytki, kotlet, tabliczka czekolady."

/obj/item/storage/box/mre/menu2/PopulateContents()
	new /obj/item/food/omelette(src)
	new /obj/item/food/fries(src)
	new /obj/item/food/meat/cutlet/plain(src)
	new /obj/item/food/chocolatebar(src)

/obj/item/storage/box/mre/menu3
	name = "racja żywnościowa Nanotrasen (menu 3)"
	desc = "Święty Graal racji żywnościowych: legendarna pizza z racji i próbka kawy rozpuszczalnej typu 2. Kto z pracowników Nanotrasen na nią trafi, ma prawdziwe szczęście."
	icon_state = "menu3"
	menu_desc = "Pizza pepperoni, chleb, ser, papryczka chili, kawa rozpuszczalna typu 2."

/obj/item/storage/box/mre/menu3/PopulateContents()
	new /obj/item/food/pizzaslice/mre_pepperoni(src)
	new /obj/item/food/breadslice/plain(src)
	new /obj/item/food/cheese/wedge(src)
	new /obj/item/food/grown/chili(src)
	new /obj/item/reagent_containers/food/drinks/coffee/type2(src)

/obj/item/storage/box/mre/menu4
	name = "racja żywnościowa Nanotrasen (menu 4)"
	menu_desc = "Duszone mięso sojowe, krokiety ziemniaczane, krakers, ser, tabliczka czekolady."

/obj/item/storage/box/mre/menu4/PopulateContents()
	new /obj/item/food/stewedsoymeat(src)
	new /obj/item/food/tatortot(src)
	new /obj/item/food/cracker(src)
	new /obj/item/food/cheese/wedge(src)
	new /obj/item/food/chocolatebar(src)

/obj/item/reagent_containers/food/drinks/coffee/type2
	name = "kawa rozpuszczalna (typ 2)"
	desc = "Kawa wysuszona na granulat. Saszetka zawiera samopodgrzewającą się wodę dla twojej przyjemności."
	icon = 'icons/obj/food/containers.dmi'
	icon_state = "condi_cornoil"

/obj/item/food/pizzaslice/mre_pepperoni
	name = "kawałek pizzy pepperoni z racji"
	desc = "Liofilizowany, odwodniony kawałek chleba z sosem pomidorowym, pepperoni i serem."
	icon_state = "meatpizzaslice"
	tastes = list("tektura" = 1, "pomidor" = 1, "ser" = 1, "pepperoni" = 2)
	foodtypes = GRAIN | VEGETABLES | DAIRY | MEAT

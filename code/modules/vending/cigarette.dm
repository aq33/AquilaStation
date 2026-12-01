/obj/machinery/vending/cigarette
	name = "\improper ShadyCigs Deluxe"
	desc = "Skoro już masz dostać raka, to przynajmniej w dobrym stylu."
	product_slogans = "Kosmiczne cygarety smakują tak dobrze jak powinny smakować.;Prędzej kogoś jebnę, niż rzucę.;Pal!;Nie wierz badaniom - pal już dziś!"
	product_ads = "Prawdopodobnie nieszkodliwe dla ciebie!;Nie wierz naukowcom!;To dla ciebie dobre!;Nie odchodź, kup więcej!;Pal!;Nikotynowy raj.;Najlepsze papierosy od 2137.;Papierosy zgarniające nagrody."
	icon_state = "cigs"
	light_color = LIGHT_COLOR_CYAN
	products = list(/obj/item/storage/fancy/cigarettes = 5,
					/obj/item/storage/fancy/cigarettes/cigpack_uplift = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_robust = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_carp = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_midori = 3,
					/obj/item/storage/box/matches = 10,
					/obj/item/lighter/greyscale = 4,
					/obj/item/storage/fancy/rollingpapers = 5,
					/obj/item/scratchcard = 8) // AQ EDIT - zdrapki loteryjne w kioskach ShadyCigs
	contraband = list(/obj/item/clothing/mask/vape = 5)
	premium = list(/obj/item/storage/fancy/cigarettes/cigpack_robustgold = 3,
				   /obj/item/lighter = 3,
		           /obj/item/storage/fancy/cigarettes/cigars = 1,
		           /obj/item/storage/fancy/cigarettes/cigars/havana = 1,
		           /obj/item/storage/fancy/cigarettes/cigars/cohiba = 1)
	refill_canister = /obj/item/vending_refill/cigarette
	default_price = 5
	extra_price = 40
	payment_department = ACCOUNT_SRV

/obj/machinery/vending/cigarette/syndicate
	products = list(/obj/item/storage/fancy/cigarettes/cigpack_syndicate = 7,
					/obj/item/storage/fancy/cigarettes/cigpack_uplift = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_robust = 2,
					/obj/item/storage/fancy/cigarettes/cigpack_carp = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_midori = 1,
					/obj/item/storage/box/matches = 10,
					/obj/item/lighter/greyscale = 4,
					/obj/item/storage/fancy/rollingpapers = 5,
					/obj/item/scratchcard = 8) // AQ EDIT - zdrapki loteryjne w kioskach ShadyCigs

/obj/machinery/vending/cigarette/beach //Used in the lavaland_biodome_beach.dmm ruin
	name = "\improper ShadyCigs Ultra"
	desc = "Teraz z dodatkowymi produktami premium!"
	product_ads = "Chyba nie szkodzi!;Zioło przeprowadzi cię przez czasy bez pieniędzy lepiej, niż pieniądze przez czasy bez zioła!;To dla twojego dobra!"
	product_slogans = "Włącz się, dostrój, odpłyń!;Lepsze życie dzięki chemii!;Bucha!;Nie zapominaj o uśmiechu na ustach i piosence w sercu!"
	products = list(/obj/item/storage/fancy/cigarettes = 5,
					/obj/item/storage/fancy/cigarettes/cigpack_uplift = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_robust = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_carp = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_midori = 3,
					/obj/item/storage/fancy/cigarettes/cigpack_cannabis = 5,
					/obj/item/storage/box/matches = 10,
					/obj/item/lighter/greyscale = 4,
					/obj/item/storage/fancy/rollingpapers = 5,
					/obj/item/scratchcard = 8) // AQ EDIT - zdrapki loteryjne w kioskach ShadyCigs
	premium = list(/obj/item/storage/fancy/cigarettes/cigpack_mindbreaker = 5,
					/obj/item/clothing/mask/vape = 5,
					/obj/item/lighter = 3)

/obj/item/vending_refill/cigarette
	machine_name = "ShadyCigs Deluxe"
	icon_state = "refill_smoke"

/obj/machinery/vending/cigarette/pre_throw(obj/item/I)
	if(istype(I, /obj/item/lighter))
		var/obj/item/lighter/L = I
		L.set_lit(TRUE)

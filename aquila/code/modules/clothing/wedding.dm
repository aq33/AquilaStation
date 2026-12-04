// Stroje i bukiety ślubne, port z tg (code/modules/clothing/under/skirt_dress.dm, suits.dm, head/hat.dm,
// storage/belt.dm, hydroponics/bouquets.dm). Zamawiane w skrzyni ślubnej.

/obj/item/clothing/under/dress/wedding_dress
	name = "suknia ślubna"
	desc = "Luksusowa suknia na okazje, które zdarzają się raz w życiu."
	icon = 'aquila/icons/obj/clothing/wedding.dmi'
	worn_icon = 'aquila/icons/mob/clothing/wedding.dmi'
	icon_state = "wedding_dress"
	item_state = null
	body_parts_covered = CHEST|GROIN|LEGS
	flags_inv = HIDESHOES

/obj/item/clothing/under/suit/tuxedo
	name = "smoking"
	desc = "Elegancki czarny smoking. Aż bije od niego klasą."
	icon = 'aquila/icons/obj/clothing/wedding.dmi'
	worn_icon = 'aquila/icons/mob/clothing/wedding.dmi'
	icon_state = "tuxedo"
	item_state = null
	can_adjust = FALSE
	supports_variations = DIGITIGRADE_VARIATION_NO_NEW_ICON

/obj/item/storage/belt/fannypack/cummerbund
	name = "pas smokingowy"
	desc = "Plisowana szarfa, która dobrze pasuje do marynarki."
	icon = 'aquila/icons/obj/clothing/wedding.dmi'
	worn_icon = 'aquila/icons/mob/clothing/wedding.dmi'
	icon_state = "cummerbund"
	item_state = null
	worn_icon_state = "cummerbund"
	dying_key = null

/obj/item/clothing/head/weddingveil
	name = "welon ślubny"
	desc = "Zwiewny biały welon."
	icon = 'aquila/icons/obj/clothing/wedding.dmi'
	worn_icon = 'aquila/icons/mob/clothing/wedding.dmi'
	icon_state = "weddingveil"
	item_state = null

/obj/item/bouquet
	name = "mieszany bukiet"
	desc = "Bukiet słoneczników, lilii i pelargonii. Jaki uroczy."
	icon = 'aquila/icons/obj/bouquet.dmi'
	icon_state = "mixedbouquet"
	// tg ma sprite w ręku tylko dla bukietu róż, więc wszystkie trzy go używają
	item_state = "bouquet"
	lefthand_file = 'aquila/icons/mob/inhands/bouquet_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/bouquet_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL

/obj/item/bouquet/sunflower
	name = "bukiet słoneczników"
	desc = "Jasny bukiet słoneczników."
	icon_state = "sunbouquet"

/obj/item/bouquet/poppy
	name = "bukiet maków"
	desc = "Bukiet maków. Na sam jego widok czujesz miłość."
	icon_state = "poppybouquet"

/datum/crafting_recipe/mixedbouquet
	name = "mieszany bukiet"
	result = /obj/item/bouquet
	reqs = list(
		/obj/item/food/grown/poppy/lily = 2,
		/obj/item/grown/sunflower = 2,
		/obj/item/food/grown/poppy/geranium = 2)
	category = CAT_MISC

/datum/crafting_recipe/sunbouquet
	name = "bukiet słoneczników"
	result = /obj/item/bouquet/sunflower
	reqs = list(/obj/item/grown/sunflower = 6)
	category = CAT_MISC

/datum/crafting_recipe/poppybouquet
	name = "bukiet maków"
	result = /obj/item/bouquet/poppy
	reqs = list(/obj/item/food/grown/poppy = 6)
	// Lilie i pelargonie to podtypy maku, a idą do bukietu mieszanego
	blacklist = list(/obj/item/food/grown/poppy/lily, /obj/item/food/grown/poppy/geranium)
	category = CAT_MISC

// Stroje ślubne w automacie z kostiumami, jak w oryginale
/obj/machinery/vending/autodrobe/Initialize(mapload)
	products[/obj/item/clothing/under/dress/wedding_dress] = 1
	products[/obj/item/clothing/under/suit/tuxedo] = 1
	products[/obj/item/clothing/head/weddingveil] = 1
	products[/obj/item/storage/belt/fannypack/cummerbund] = 1
	return ..()

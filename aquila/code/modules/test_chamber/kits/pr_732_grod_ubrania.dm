// aq33/AquilaStation#732 - Grod: kolorowe kombinezony, kolorowe cylindry w ClothesMate, podpowiedź przy oglądaniu ubrań

/datum/test_chamber_kit/pr_732
	name = "PR 732: ubrania Groda"
	pr = "aq33/AquilaStation#732"
	description = "Grod, człowiek, ClothesMate, pralka i ubrania do sprawdzenia. \
	1) Wejdź w Groda (admin: Aghost → posiądź) i załóż różowy kombinezon, niebieską spódnicę i zielony kombinezon: kamizelki mają być różowa, jasnoniebieska i jasnozielona, nie szare. \
	2) Obejrzyj (Shift+klik) kombinezon, skafander EVA, pachołek i słuchawki: przy kombinezonie i słuchawkach (wchodzą na uszy) „Pasuje na ciało Groda”, przy skafandrze i pachołku „Nie pasuje”. Człowiek tej linijki nie widzi. \
	3) Wypierz w pralce biały kombinezon z czerwoną kredką: na Grodzie kamizelka ma być czerwona, nie biała. \
	4) ClothesMate (sto kredytów w zestawie): kolorowe cylindry Groda i kolorowe kombinezony. Kup cylinder i załóż go Grodowi (zasłania koronę), potem spróbuj założyć go człowiekowi: odmowa. \
	5) Admin: Grodowi w cylindrze zmień rasę na człowieka (VV → Ustaw gatunek): cylinder spada na podłogę."
	items = list(
		/mob/living/carbon/human/species/grod = 1,
		/mob/living/carbon/human = 1,
		/obj/machinery/vending/clothing = 1,
		/obj/machinery/washing_machine = 1,
		/obj/item/clothing/under/color/pink = 1,
		/obj/item/clothing/under/color/jumpskirt/blue = 1,
		/obj/item/clothing/under/color/green = 1,
		/obj/item/clothing/under/color/white = 1,
		/obj/item/toy/crayon/red = 1,
		/obj/item/clothing/ears/headphones = 1,
		/obj/item/clothing/suit/space/eva = 1,
		/obj/item/clothing/head/cone = 1,
		/obj/item/clothing/head/grodhat/pink = 1,
		/obj/item/stack/spacecash/c100 = 1,
	)

// Bibliotekarz: rzeźba, trofea, kamera nasobna, manuskrypty, specjalizacje (AQ#753).
// Mecenat sprawdzaj na obrazie z galerii w bibliotece na mapie: patronat w komorze zapisałby się w archiwum galerii.

/datum/test_chamber_kit/pr_753
	name = "PR 753: bibliotekarz (rzeźba, trofea, kamera nasobna, manuskrypty, specjalizacje)"
	pr = "aq33/AquilaStation#753"
	description = "1) Dłuto: klik w złoty blok, w siebie (albo w małpę), znowu w blok; 30 s, posąg złoty z wyglądem celu. Odejście przerywa, postęp zostaje. 2) Tabliczka na trofea z ręki na ścianę, nóż kliknięty w róg tabliczki wisi w rogu; pusta ręka zdejmuje, łom odrywa. 3) Kamera nasobna na szyję, przycisk akcji: obraz w telewizorze rozrywkowym, ręce wolne; w ręce plecaka nie nadaje. 4) Manuskrypt + długopis: bibliotekarz i antagonista wybierają dowolny zawód, inni piszą o własnym; drugi manuskrypt dopiero po 15 min. 5) Karta specjalizacji w ręce: wybór Dziennikarz daje zestaw i napis na karcie ID. 6) Mecenat: karta z konta 5000 kr przeciągnięta po obrazie w galerii biblioteki, wpłata 400 kr, wybór ramy, Alt+klik zmienia ramę."
	items = list(
		/obj/item/chisel = 1,
		/obj/structure/statue/carving_block/gold = 1,
		/obj/structure/statue/carving_block = 1,
		/mob/living/carbon/monkey = 1,
		/obj/item/wallframe/trophy_mount = 1,
		/obj/item/kitchen/knife = 1,
		/obj/item/crowbar = 1,
		/obj/item/broadcast_camera/bodycam = 1,
		/obj/machinery/computer/security/telescreen/entertainment = 1,
		/obj/item/book/manuscript = 2,
		/obj/item/pen = 1,
		/obj/item/choice_beacon/curator_specialty = 1,
		/obj/item/card/id/gold = 1,
	)

/datum/test_chamber_kit/pr_753/setup(list/spawned, list/turfs, turf/center, mob/user)
	for(var/obj/item/card/id/gold/card in spawned)
		var/datum/bank_account/account = new("Mecenas z komory", SSjob.GetJob(JOB_NAME_ASSISTANT))
		account.account_balance = 5000
		card.registered_account = account
		card.registered_name = "Mecenas z komory"
		card.update_label()

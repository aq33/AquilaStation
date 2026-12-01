// aq33/AquilaStation#730 - ekonomia: Żetony Syndykatu, bankomat, NFZ, giełda działów, loteria, zdrapki i Sejf CentCom

/datum/test_chamber_kit/pr_730
	name = "PR 730: ekonomia i Żetony Syndykatu"
	pr = "aq33/AquilaStation#730"
	description = "Bankomat, Sejf CentCom, uplink czarnego rynku, stos Żetonów Syndykatu, zdrapki i karta kapitana podpięta do twojego konta (bez konta: nowe konto testowe z 2 000 kr.). \
	1) Kliknij bankomat kartą: zakładki Konto, Przelewy, Waluty i Bitrunning, Giełda Działów, Loteria i Zdrapki, NFZ i Związek. Nie ma portfela NtOS ani historii transakcji. \
	2) Wpłać żetony do bankomatu (kliknij nimi obudowę), wymień je na kredyty i z powrotem: każda wymiana w kółko traci kilka kredytów. \
	3) Kup los i akcję działu, dołącz do Związku (50 kr.), wybierz pakiet NFZ: saldo spada o podaną kwotę. Karta budżetu działu nie otwiera bankomatu. \
	4) Kliknij żetonami uplink czarnego rynku i kup coś bez karty z kontem: z uplinku znikają żetony (cena / kurs, w górę). Przycisk Wysuń żetony oddaje resztę. \
	5) Poza komorą: nuke op, załoga Syndykatu w PvP, zdrajca, Incursion i boty abordażowe Syndykatu mają przy sobie stos Żetonów Syndykatu. \
	6) Zdrapka w ręce: losuje wygraną, która trafia na konto z karty przy sobie. \
	7) Sejf CentCom: wpłata i wypłata kredytów (limit 3 000 kr. na rundę), czapka albo pluszak do skrytki."
	items = list(
		/obj/machinery/personal_atm = 1,
		/obj/machinery/centcom_vault = 1,
		/obj/item/market_uplink/blackmarket = 1,
		/obj/item/stack/syndicate_tokens/c50 = 1,
		/obj/item/scratchcard = 3,
		/obj/item/toy/plush/carpplushie = 1,
		/obj/item/card/id/job/captain = 1,
	)

/// Karta kapitana z zestawu dostaje konto: własne konto testera albo nowe konto testowe
/datum/test_chamber_kit/pr_730/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/obj/item/card/id/job/captain/card = locate() in spawned
	if(!card || card.registered_account)
		return
	var/datum/bank_account/account
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		account = H.get_personal_bank_account()
	if(!account)
		account = new("Tester ekonomii", SSjob.GetJob(JOB_NAME_CAPTAIN))
		account.adjust_money(2000)
	card.registered_account = account
	account.bank_cards += card

/obj/machinery/paystand
	name = "niezarejestrowane stoisko płatnicze"
	desc = "Patrz nazwa."
	icon = 'icons/obj/economy.dmi'
	icon_state = "card_scanner"
	density = TRUE
	anchored = TRUE
	var/locked = FALSE
	var/obj/item/card/id/my_card
	var/obj/item/assembly/signaler/signaler //attached signaler, let people attach signalers that get activated if the user's transaction limit is achieved.
	var/signaler_threshold = 0 //signaler threshold amount
	var/amount_deposited = 0 //keep track of the amount deposited over time so you can pay multiple times to reach the signaler threshold

/obj/machinery/paystand/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/card/id))
		if(W == my_card)
			locked = !locked
			to_chat(user, "<span class='notice'>[src.locked ? "Blokujesz" : "Odblokowujesz"] śruby stoiska płatniczego.</span>")
			return
		if(!my_card)
			var/obj/item/card/id/assistant_mains_need_to_die = W
			if(assistant_mains_need_to_die.registered_account)
				var/msg = stripped_input(user, "Nazwa stoiska płatniczego:", "Nazywanie stoiska płatniczego", "Super stoisko [user]")
				if(!msg)
					return
				name = msg
				desc = "Właściciel: [assistant_mains_need_to_die.registered_account.account_holder]. Wpłaty trafiają prosto na jego konto."
				my_card = assistant_mains_need_to_die
				to_chat(user, "Łączysz stoisko ze swoim kontem.")
				return
		var/obj/item/card/id/vbucks = W
		if(vbucks.registered_account)
			var/momsdebitcard = input(user, "Ile chcesz wpłacić?", "Wpłata") as null|num
			if(!isnum(momsdebitcard) || momsdebitcard < 1)
				to_chat(user, "<span class='warning'>BŁĄD: podano nieprawidłową kwotę.</span>")
				return
			// AQ EDIT START - atomowy przelew miedzy kontem klienta a wlascicielem stoiska
			momsdebitcard = round(momsdebitcard)
			if(my_card?.registered_account && my_card.registered_account.transfer_money(vbucks.registered_account, momsdebitcard, "Wpłata na stoisku [name]"))
				record_purchase(vbucks.registered_account.account_holder, momsdebitcard)
				to_chat(user, "Dziękujemy za zakup! Sprzedawca został powiadomiony.")
				return
			// AQ EDIT END
			else
				to_chat(user, "<span class='warning'>BŁĄD: na koncie brakuje środków na tę transakcję.</span>")
				return
		else
			to_chat(user, "<span class='warning'>BŁĄD: do karty identyfikacyjnej nie przypisano konta bankowego.</span>")
			return
	if(istype(W, /obj/item/holochip))
		var/obj/item/holochip/H = W
		var/cashmoney = input(user, "Ile chcesz wpłacić?", "Wpłata") as null|num
		if(isnum(cashmoney) && cashmoney >= 1 && H.spend(round(cashmoney), FALSE))
			purchase(user, round(cashmoney))
			to_chat(user, "Dziękujemy za zakup! Sprzedawca został powiadomiony.")
			return
		else
			to_chat(user, "<span class='warning'>BŁĄD: brak środków na tę transakcję.</span>")
			return
	if(istype(W, /obj/item/stack/spacecash))
		to_chat(user, "Co to, lata 2000? Tutaj przyjmujemy tylko karty.")
		return
	if(istype(W, /obj/item/coin))
		to_chat(user, "Co to, XIX wiek? Tutaj przyjmujemy tylko karty.")
		return
	if(istype(W, /obj/item/assembly/signaler))
		var/obj/item/assembly/signaler/S = W
		if(S.secured)
			to_chat(user, "<span class='warning'>Aby dodać sygnalizator do stoiska płatniczego, musi być w trybie łączenia!</span>")
			return
		if(!my_card)
			to_chat(user, "<span class='warning'>BŁĄD: do tego stoiska płatniczego nie przypisano jeszcze żadnej karty identyfikacyjnej!</span>")
			return
		if(!signaler)
			var/cash_limit = input(user, "Podaj minimalną kwotę wpłaty, po której zostanie aktywowany sygnalizator.", "Próg aktywacji sygnalizatora") as null|num
			if(cash_limit < 1)
				to_chat(user, "<span class='warning'>BŁĄD: podano nieprawidłową kwotę.</span>")
				return
			if(cash_limit)
				S.forceMove(src)
				signaler = S
				signaler_threshold = cash_limit
				to_chat(user, "Mocujesz sygnalizator do stoiska płatniczego.")
				desc += " Wygląda na to, że do skanera jest przymocowany sygnalizator."
		else
			to_chat(user, "<span class='warning'>Do tego urządzenia jest już przymocowany sygnalizator!</span>")

	if(default_deconstruction_screwdriver(user, "card_scanner", "card_scanner", W))
		return

	else if(default_pry_open(W))
		return

	else if(default_unfasten_wrench(user, W))
		return

	else if(default_deconstruction_crowbar(W))
		return
	else
		return ..()

// AQ EDIT START - płatność zbliżeniowa Holopay pustą ręką / tabletem i rozliczenie holożetonów przez CentCom
/obj/machinery/paystand/attack_hand(mob/living/user)
	. = ..()
	if(. || !my_card?.registered_account)
		return
	var/datum/bank_account/payer = ishuman(user) ? user.aquila_get_holopay_account() : null
	if(!payer)
		to_chat(user, "<span class='warning'>Nie wykryto karty ID ani portfela Holopay.</span>")
		return
	var/amount = input(user, "Ile chcesz zapłacić zbliżeniowo (Holopay)?", "Płatność zbliżeniowa Holopay") as null|num
	if(!isnum(amount) || amount < 1)
		return
	amount = round(amount)
	if(payer.aquila_pay_to(my_card.registered_account, amount, "Płatność Holopay na stoisku [name]"))
		record_purchase(payer.account_holder, amount)
		to_chat(user, "<span class='notice'>Zapłacono zbliżeniowo [amount] kr. przez Holopay.</span>")
	else
		to_chat(user, "<span class='warning'>BŁĄD: brak wystarczających środków na koncie lub w portfelu NtOS.</span>")

/obj/machinery/paystand/proc/record_purchase(buyer, price)
	my_card.registered_account.bank_card_talk("[buyer] dokonał zakupu w twoim stoisku za [price] kr.")
	amount_deposited = amount_deposited + price
	if(signaler && amount_deposited >= signaler_threshold)
		signaler.activate()
		amount_deposited = 0

/obj/machinery/paystand/proc/purchase(buyer, price)
	aquila_centcom_payout(my_card.registered_account, price, "Rozliczenie holożetonu ze stoiska [name]")
	record_purchase(buyer, price)
// AQ EDIT END

/obj/machinery/paystand/default_unfasten_wrench(mob/user, obj/item/I, time = 20)
	if(locked)
		to_chat(user, "<span class='warning'>Śruby kotwiące tego stoiska płatniczego są obecnie zablokowane!</span>")
		return
	. = ..()

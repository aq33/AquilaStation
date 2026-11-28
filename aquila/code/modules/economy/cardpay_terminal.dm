// AQUILA - przenośny / nablokowy terminal płatniczy CardPay z holoceną i szybkim zwrotem ostatniej transakcji

/obj/item/cardpay_terminal
	name = "terminal płatniczy CardPay"
	desc = "Przenośny terminal zbliżeniowy z wyświetlaczem holoceny. Obsługuje karty ID, holożetony i portfel Holopay oraz szybki zwrot ostatniej transakcji."
	icon = 'icons/obj/economy.dmi'
	icon_state = "card_scanner"
	w_class = WEIGHT_CLASS_SMALL
	force = 2
	throwforce = 2
	/// Konto sprzedawcy odbierające wpłaty
	var/datum/bank_account/merchant_account
	/// Ustalona cena transakcji w kr. (0 = cena otwarta / konfiguracja)
	var/price = 0
	/// Krótki opis towaru lub usługi
	var/product_label = "Usługa / Towar"
	/// Dane ostatniej transakcji (do bezpiecznego jednorazowego zwrotu)
	var/datum/bank_account/last_payer_account
	var/last_amount = 0
	var/last_tx_time

/obj/item/cardpay_terminal/Destroy()
	merchant_account = null
	last_payer_account = null
	return ..()

/obj/item/cardpay_terminal/proc/update_holoprice()
	if(merchant_account && price > 0)
		maptext = MAPTEXT("<span class='maptext' style='color:#55ff99; text-align:center'>[price] kr.</span>")
		name = "terminal CardPay ([product_label] — [price] kr.)"
	else if(merchant_account)
		maptext = MAPTEXT("<span class='maptext' style='color:#ffcc55; text-align:center'>CARDPAY</span>")
		name = "terminal CardPay ([merchant_account.account_holder])"
	else
		maptext = null
		name = initial(name)

/obj/item/cardpay_terminal/examine(mob/user)
	. = ..()
	if(!merchant_account)
		. += "<span class='notice'>Niepodpięty do konta sprzedawcy. Użyj na nim swojej karty ID, aby go sparować.</span>"
		return
	. += "<span class='notice'>Właściciel terminala: <b>[merchant_account.account_holder]</b>.</span>"
	if(price > 0)
		. += "<span class='notice'>Holocena: <b>[price] kr.</b> za: <i>[product_label]</i>. Dotknij terminal, kliknij kartą ID lub holożetonem, aby zapłacić.</span>"
	else
		. += "<span class='notice'>Cena nieustalona (tryb dowolnej kwoty). [user.secondary_click_text()] lub Alt+Klik przez właściciela otwiera menu.</span>"
	if(last_payer_account && last_amount > 0)
		. += "<span class='info'>Ostatnia wpłata: [last_amount] kr. od [last_payer_account.account_holder] ([last_tx_time]).</span>"

/obj/item/cardpay_terminal/proc/is_merchant(mob/user)
	if(!merchant_account)
		return FALSE
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		var/obj/item/card/id/id = H.get_idcard(TRUE)
		if(id?.registered_account == merchant_account)
			return TRUE
		if(H.get_personal_bank_account() == merchant_account)
			return TRUE
		if(H.ckey && merchant_account.owner_ckey && H.ckey == merchant_account.owner_ckey)
			return TRUE
	return FALSE

/obj/item/cardpay_terminal/proc/merchant_menu(mob/user)
	if(!merchant_account)
		to_chat(user, "<span class='warning'>Najpierw sparuj terminal ze swoją kartą ID.</span>")
		return
	if(!is_merchant(user))
		to_chat(user, "<span class='warning'>Tylko właściciel konta [merchant_account.account_holder] może zarządzać tym terminalem.</span>")
		return
	var/list/choices = list("Ustaw holocenę i opis")
	var/refund_choice = null
	if(last_payer_account && last_amount > 0)
		refund_choice = "Zwróć ostatnią transakcję ([last_amount] kr.)"
		choices += refund_choice
	choices += "Rozłącz konto sprzedawcy"
	var/choice = tgui_input_list(user, "Konfiguracja terminala CardPay", "CardPay", choices)
	if(!choice || !user.canUseTopic(src, BE_CLOSE))
		return
	if(choice == "Ustaw holocenę i opis")
		var/new_label = tgui_input_text(user, "Nazwa towaru lub usługi:", "CardPay — Opis", product_label, max_length = 40)
		if(isnull(new_label) || !user.canUseTopic(src, BE_CLOSE))
			return
		var/new_price = tgui_input_number(user, "Ustal cenę w kredytach (0 = tryb otwarty):", "CardPay — Holocena", price, max_value = 100000, min_value = 0)
		if(isnull(new_price) || !user.canUseTopic(src, BE_CLOSE))
			return
		product_label = trim(new_label) || "Usługa / Towar"
		price = FLOOR(new_price, 1)
		update_holoprice()
		to_chat(user, "<span class='notice'>Ustawiono holocenę CardPay: [price > 0 ? "[price] kr." : "dowolna kwota"] ([product_label]).</span>")
	else if(refund_choice && choice == refund_choice)
		refund_last_transaction(user)
	else if(choice == "Rozłącz konto sprzedawcy")
		merchant_account = null
		price = 0
		last_payer_account = null
		last_amount = 0
		last_tx_time = null
		update_holoprice()
		to_chat(user, "<span class='notice'>Rozłączono konto sprzedawcy z terminala CardPay.</span>")

/obj/item/cardpay_terminal/proc/refund_last_transaction(mob/user)
	if(!merchant_account || !last_payer_account || last_amount <= 0)
		to_chat(user, "<span class='warning'>Brak kwalifikującej się transakcji do zwrotu.</span>")
		return FALSE
	if(!is_merchant(user))
		to_chat(user, "<span class='warning'>Brak uprawnień właściciela terminala do wykonania zwrotu.</span>")
		return FALSE
	var/datum/bank_account/recipient = last_payer_account
	var/refund_amt = last_amount
	if(!recipient.transfer_money(merchant_account, refund_amt, "Zwrot CardPay: [product_label]"))
		to_chat(user, "<span class='warning'>Niewystarczające środki na koncie sprzedawcy, by zwrócić [refund_amt] kr.</span>")
		return FALSE
	// Wyczyść przed komunikatami, aby wykluczyć podwójny zwrot
	last_payer_account = null
	last_amount = 0
	last_tx_time = null
	playsound(src, 'sound/machines/chime.ogg', 40, TRUE)
	recipient.bank_card_talk("Otrzymano zwrot [refund_amt] kr. z terminala CardPay ([merchant_account.account_holder]).")
	to_chat(user, "<span class='notice'>Zwrócono [refund_amt] kr. do [recipient.account_holder].</span>")
	return TRUE

/obj/item/cardpay_terminal/proc/process_account_payment(datum/bank_account/payer, mob/user, custom_amount = null)
	if(!merchant_account || !istype(payer))
		return FALSE
	var/amount_to_pay = price > 0 ? price : custom_amount
	if(!isnum(amount_to_pay) || amount_to_pay <= 0)
		amount_to_pay = tgui_input_number(user, "Podaj kwotę zapłaty dla [merchant_account.account_holder]:", "Płatność CardPay", 10, max_value = 100000, min_value = 1)
	if(!isnum(amount_to_pay) || amount_to_pay <= 0)
		return FALSE
	amount_to_pay = FLOOR(amount_to_pay, 1)
	if(payer == merchant_account)
		to_chat(user, "<span class='warning'>Nie możesz zapłacić na własne konto przez terminal CardPay.</span>")
		return FALSE
	if(!payer.aquila_pay_to(merchant_account, amount_to_pay, "Płatność CardPay: [product_label]"))
		playsound(src, 'sound/machines/buzz-sigh.ogg', 40, TRUE)
		to_chat(user, "<span class='warning'>Transakcja odrzucona — brak wystarczających środków ([amount_to_pay] kr.).</span>")
		return FALSE
	last_payer_account = payer
	last_amount = amount_to_pay
	last_tx_time = station_time_timestamp()
	playsound(src, 'sound/machines/chime.ogg', 45, TRUE)
	merchant_account.bank_card_talk("[payer.account_holder] zapłacił(a) [amount_to_pay] kr. przez CardPay ([product_label]).")
	to_chat(user, "<span class='notice'>Zapłacono [amount_to_pay] kr. za [product_label] (odbiorca: [merchant_account.account_holder]).</span>")
	return TRUE

/obj/item/cardpay_terminal/attack_self(mob/user)
	. = ..()
	if(.)
		return
	if(!merchant_account && ishuman(user))
		var/mob/living/carbon/human/H = user
		var/datum/bank_account/acc = H.aquila_get_holopay_account()
		if(acc)
			merchant_account = acc
			update_holoprice()
			to_chat(user, "<span class='notice'>Sparowano terminal CardPay z kontem [merchant_account.account_holder].</span>")
			return
	merchant_menu(user)

/obj/item/cardpay_terminal/attack_hand(mob/user, list/modifiers)
	if(!user.is_secondary_click(modifiers) && isturf(loc) && merchant_account)
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			var/datum/bank_account/payer = H.aquila_get_holopay_account()
			if(!payer)
				to_chat(user, "<span class='warning'>Nie wykryto karty ID ani aktywnego portfela Holopay.</span>")
				return TRUE
			if(price > 0)
				var/confirm = tgui_alert(user, "Zapłacić zbliżeniowo [price] kr. za „[product_label]” do [merchant_account.account_holder]?", "Płatność CardPay", list("Zapłać [price] kr.", "Anuluj"))
				if(confirm != "Zapłać [price] kr." || !user.canUseTopic(src, BE_CLOSE))
					return TRUE
			process_account_payment(payer, user)
			return TRUE
	if(user.is_secondary_click(modifiers) && is_merchant(user))
		merchant_menu(user)
		return TRUE
	return ..()

/obj/item/cardpay_terminal/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	if(user.canUseTopic(src, BE_CLOSE) && is_merchant(user))
		merchant_menu(user)
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/item/cardpay_terminal/AltClick(mob/user)
	if(user.canUseTopic(src, BE_CLOSE) && is_merchant(user))
		merchant_menu(user)
		return TRUE
	return ..()

/obj/item/cardpay_terminal/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/card/id))
		var/obj/item/card/id/card = W
		if(!card.registered_account)
			to_chat(user, "<span class='warning'>Karta [card] nie ma połączonego konta bankowego.</span>")
			return TRUE
		if(!merchant_account)
			merchant_account = card.registered_account
			update_holoprice()
			to_chat(user, "<span class='notice'>Sparowano terminal CardPay z kontem [merchant_account.account_holder].</span>")
			return TRUE
		if(card.registered_account == merchant_account)
			merchant_menu(user)
			return TRUE
		process_account_payment(card.registered_account, user)
		return TRUE

	if(istype(W, /obj/item/holochip))
		var/obj/item/holochip/chip = W
		if(!merchant_account)
			to_chat(user, "<span class='warning'>Terminal CardPay nie jest sparowany z żadnym kontem sprzedawcy.</span>")
			return TRUE
		var/amount_to_pay = price > 0 ? price : tgui_input_number(user, "Ile kr. zapłacić holożetonem?", "Płatność CardPay", min(chip.credits, 100), max_value = chip.credits, min_value = 1)
		if(!isnum(amount_to_pay) || amount_to_pay <= 0)
			return TRUE
		amount_to_pay = FLOOR(amount_to_pay, 1)
		if(!chip.spend(amount_to_pay, FALSE))
			to_chat(user, "<span class='warning'>Holożeton ma zbyt niską wartość ([chip.credits] kr.).</span>")
			return TRUE
		aquila_centcom_payout(merchant_account, amount_to_pay, "Holożeton CardPay: [product_label]")
		last_payer_account = null
		last_amount = 0
		playsound(src, 'sound/machines/chime.ogg', 45, TRUE)
		merchant_account.bank_card_talk("[user] zapłacił(a) holożetonem [amount_to_pay] kr. przez CardPay ([product_label]).")
		to_chat(user, "<span class='notice'>Zapłacono holożetonem [amount_to_pay] kr.</span>")
		return TRUE

	return ..()

/datum/design/cardpay_terminal
	name = "Terminal płatniczy CardPay"
	id = "cardpay_terminal"
	build_type = AUTOLATHE | PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500)
	build_path = /obj/item/cardpay_terminal
	category = list("initial", "Misc", "Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ALL

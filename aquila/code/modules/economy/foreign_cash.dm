// AQUILA - fizyczna waluta obca (Żetony Syndykatu) oraz jej skup/eksport

/obj/item/stack/syndicate_tokens
	name = "żeton Syndykatu"
	singular_name = "żeton Syndykatu"
	desc = "Ciężki żeton z czarnego kompozytu wybijany w placówkach Syndykatu. Można go wymienić w bankomacie lub sprzedać w Cargo."
	icon = 'icons/obj/economy.dmi'
	icon_state = "coin_plasma_heads"
	w_class = WEIGHT_CLASS_TINY
	force = 1
	throwforce = 1
	max_amount = 500
	novariants = TRUE
	merge_type = /obj/item/stack/syndicate_tokens

/obj/item/stack/syndicate_tokens/proc/get_currency_id()
	return CURRENCY_SYNDICATE

/obj/item/stack/syndicate_tokens/examine(mob/user)
	. = ..()
	var/rate = aquila_get_currency_rate(CURRENCY_SYNDICATE)
	. += "<span class='notice'>Bieżący kurs wymiany: 1 żeton = [rate] kr. (wartość stosu brutto: [amount * rate] kr.).</span>"

/obj/item/stack/syndicate_tokens/proc/deposit_to_account(datum/bank_account/account, mob/user)
	if(!istype(account) || amount <= 0)
		return FALSE
	var/deposited = amount
	account.foreign_balances[CURRENCY_SYNDICATE] = account.get_foreign_balance(CURRENCY_SYNDICATE) + deposited
	if(user)
		to_chat(user, "<span class='notice'>Wpłacasz [deposited] żet. na swoje konto walutowe.</span>")
	qdel(src)
	return deposited

/obj/item/stack/syndicate_tokens/c1
	amount = 1

/obj/item/stack/syndicate_tokens/c5
	amount = 5

/obj/item/stack/syndicate_tokens/c10
	amount = 10

/obj/item/stack/syndicate_tokens/c25
	amount = 25

/obj/item/stack/syndicate_tokens/c50
	amount = 50

/// Wypłata fizycznych żetonów z salda obcej waluty (bez tworzenia kredytów NT)
/proc/aquila_withdraw_syndicate_tokens(datum/bank_account/account, token_amount, turf/drop_loc)
	if(!istype(account) || !isnum(token_amount) || token_amount <= 0)
		return null
	token_amount = clamp(FLOOR(token_amount, 1), 0, 500)
	if(token_amount <= 0 || account.get_foreign_balance(CURRENCY_SYNDICATE) < token_amount)
		return null
	account.foreign_balances[CURRENCY_SYNDICATE] -= token_amount
	return new /obj/item/stack/syndicate_tokens(drop_loc, token_amount)

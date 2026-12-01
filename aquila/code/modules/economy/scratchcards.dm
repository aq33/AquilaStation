// AQUILA - zdrapki loteryjne (sprzedawane w automatach ShadyCigs i bankomatach; wygrana to nowe kredyty, wartość oczekiwana ~13 kr. przy cenie 20 kr.)

#define AQUILA_SCRATCHCARD_PRICE 20

/obj/item/scratchcard
	name = "zdrapka „Szczęśliwa Siódemka”"
	desc = "Złocony kupon loteryjny Nanotrasen. Zdrap warstwę ścieralną w dłoni, by sprawdzić wygraną."
	icon = 'icons/obj/economy.dmi'
	icon_state = "spacecash"
	color = "#ffd966"
	w_class = WEIGHT_CLASS_TINY
	custom_price = AQUILA_SCRATCHCARD_PRICE
	/// Czy zdrapka została już zdrapana
	var/scratched = FALSE
	/// Wygrana wylosowana przy zdrapaniu
	var/prize_won = 0

/obj/item/scratchcard/examine(mob/user)
	. = ..()
	if(!scratched)
		. += "<span class='notice'>Koszt: [AQUILA_SCRATCHCARD_PRICE] kr. Użyj w dłoni, aby zdrapać pola.</span>"
	else if(prize_won > 0)
		. += "<span class='nicegreen'>Kupon wygrany! Wypłacono <b>[prize_won] kr.</b></span>"
	else
		. += "<span class='warning'>Pusty los — spróbuj ponownie!</span>"

/obj/item/scratchcard/proc/roll_prize()
	var/roll = rand(1, 100)
	if(roll <= 55)
		return 0
	if(roll <= 80)
		return 10
	if(roll <= 92)
		return 25
	if(roll <= 98)
		return 60
	return 200

/obj/item/scratchcard/attack_self(mob/user)
	. = ..()
	if(.)
		return
	if(scratched)
		to_chat(user, "<span class='warning'>Ta zdrapka została już zużyta ([prize_won > 0 ? "wygrana: [prize_won] kr." : "brak wygranej"]).</span>")
		return
	scratched = TRUE
	prize_won = roll_prize()
	icon_state = "holochip"
	color = prize_won > 0 ? "#88ff99" : "#aaaaaa"
	playsound(src, 'sound/items/handling/paper_pickup.ogg', 50, TRUE)

	if(prize_won <= 0)
		to_chat(user, "<span class='warning'>Zdrapujesz srebrną folię... niestety, brak wygranej!</span>")
		name = "zużyta zdrapka (0 kr.)"
		return

	name = "wygrana zdrapka ([prize_won] kr.)"
	var/obj/item/card/id/id_card = user.get_idcard(TRUE)
	var/datum/bank_account/account = id_card?.registered_account
	if(account?.adjust_money(prize_won))
		to_chat(user, "<span class='nicegreen'>JACKPOT! Wygrywasz [prize_won] kr. — przelano bezpośrednio na konto [account.account_holder]!</span>")
	else
		var/obj/item/holochip/chip = new(user.drop_location(), prize_won)
		user.put_in_hands(chip)
		to_chat(user, "<span class='nicegreen'>Wygrywasz [prize_won] kr.! Otrzymujesz holożeton na okaziciela.</span>")

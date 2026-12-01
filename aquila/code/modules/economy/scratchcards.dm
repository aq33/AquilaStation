// AQUILA - zdrapki loteryjne (sprzedawane w automatach ShadyCigs i bankomatach). Małe wygrane to nowe kredyty
// (wartość oczekiwana ~11 kr. przy cenie 20 kr.), a pole kumulacji (1%) wypłaca 200 kr. i całą kumulację,
// do której trafia 5 kr. z każdej zdrapanej zdrapki. Kumulacja przechodzi między rundami (jackpots.dm).

#define AQUILA_SCRATCHCARD_PRICE 20
/// Część ceny każdej zdrapanej zdrapki, która trafia do kumulacji
#define AQUILA_SCRATCHCARD_JACKPOT_SHARE 5
/// Wygrana podstawowa pola kumulacji (dokładana do samej kumulacji)
#define AQUILA_SCRATCHCARD_JACKPOT_BASE 200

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
	/// Czy trafiono pole kumulacji
	var/jackpot_won = FALSE
#ifdef UNIT_TESTS
	/// Test: wymuszony wynik losowania 1–100 (100 = pole kumulacji)
	var/forced_roll
#endif

/obj/item/scratchcard/examine(mob/user)
	. = ..()
	if(!scratched)
		. += "<span class='notice'>Koszt: [AQUILA_SCRATCHCARD_PRICE] kr. Użyj w dłoni, aby zdrapać pola.</span>"
		. += "<span class='notice'>Kumulacja zdrapek: [AQUILA_SCRATCHCARD_JACKPOT_BASE + round(GLOB.aquila_scratchcard_jackpot)] kr.</span>"
	else if(prize_won > 0)
		. += "<span class='nicegreen'>Kupon wygrany! Wypłacono <b>[prize_won] kr.</b></span>"
	else
		. += "<span class='warning'>Pusty los — spróbuj ponownie!</span>"

/// Wygrana dla wyniku losowania; pole kumulacji (100) liczy attack_self
/obj/item/scratchcard/proc/roll_prize(roll)
	if(roll <= 55)
		return 0
	if(roll <= 80)
		return 10
	if(roll <= 92)
		return 25
	if(roll <= 98)
		return 60
	return 200 // 99; 100 to pole kumulacji

/obj/item/scratchcard/attack_self(mob/user)
	. = ..()
	if(.)
		return
	if(scratched)
		to_chat(user, "<span class='warning'>Ta zdrapka została już zużyta ([prize_won > 0 ? "wygrana: [prize_won] kr." : "brak wygranej"]).</span>")
		return
	scratched = TRUE
	var/roll = rand(1, 100)
#ifdef UNIT_TESTS
	if(isnum(forced_roll))
		roll = forced_roll
#endif
	GLOB.aquila_scratchcard_jackpot += AQUILA_SCRATCHCARD_JACKPOT_SHARE
	if(roll >= 100)
		jackpot_won = TRUE
		prize_won = AQUILA_SCRATCHCARD_JACKPOT_BASE + round(GLOB.aquila_scratchcard_jackpot)
		GLOB.aquila_scratchcard_jackpot = 0
	else
		prize_won = roll_prize(roll)
	aquila_jackpots_save()
	icon_state = "holochip"
	color = prize_won > 0 ? "#88ff99" : "#aaaaaa"
	playsound(src, 'sound/items/handling/paper_pickup.ogg', 50, TRUE)

	if(prize_won <= 0)
		to_chat(user, "<span class='warning'>Zdrapujesz srebrną folię... niestety, brak wygranej!</span>")
		name = "zużyta zdrapka (0 kr.)"
		return

	name = "wygrana zdrapka ([prize_won] kr.)"
	if(jackpot_won)
		to_chat(user, "<span class='nicegreen'><b>KUMULACJA!</b> Trafiasz pole kumulacji zdrapek!</span>")
	var/obj/item/card/id/id_card = user.get_idcard(TRUE)
	var/datum/bank_account/account = id_card?.registered_account
	if(account?.adjust_money(prize_won))
		to_chat(user, "<span class='nicegreen'>JACKPOT! Wygrywasz [prize_won] kr. — przelano bezpośrednio na konto [account.account_holder]!</span>")
	else
		var/obj/item/holochip/chip = new(user.drop_location(), prize_won)
		user.put_in_hands(chip)
		to_chat(user, "<span class='nicegreen'>Wygrywasz [prize_won] kr.! Otrzymujesz holożeton na okaziciela.</span>")

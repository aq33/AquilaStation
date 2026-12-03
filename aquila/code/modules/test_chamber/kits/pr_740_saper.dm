// aq33/AquilaStation#740 - Żandarmeria, część 2: saper w celi (C20) i prom z więźniami od dowództwa (F10)

/datum/test_chamber_kit/pr_740_saper
	name = "PR 740: saper w celi, prom z więźniami"
	pr = "aq33/AquilaStation#740"
	description = "1) Saper: otwórz automat, pierwsze pole jest zawsze bezpieczne, puste pola odkrywają się kaskadą. Włącz przełącznik „Flaga” i postaw flagę (działa tak samo w combat mode i na intencjach), kliknięcie w flagę nic nie robi. Rozminuj planszę: automat wydaje żeton (żeton wrzucony do automatu daje nagrodę). 2) Emag na saperze: przegrana wybucha (lekko), wygrana puszcza EMP; po jednym wyniku automat wraca do normy. 3) Prom z więźniami: zestaw od razu przyjmuje zlecenie „Rozkaz osadzenia”. Po ankiecie duchów (20 s) kapsuła ląduje w permie (albo w brygu) ze skutymi więźniami i rozkazem osadzenia. Osadź ich terminalem GenPop albo zegarem celi z zarzutami i czasem z rozkazu, jednego za krótko, jednego z innymi zarzutami. Po odsiadce (albo zwolnieniu w GenPopie) zlecenie się rozlicza: raport na okręcie, nagroda dla Ochrony 7500 na więźnia razy średnia ocena, kary za śmierć i rany. Postęp widać w konsoli zgłoszeń (zlecenie z zestawu nie jest przypisane do handlarza, więc w jego oknie go nie ma)."
	items = list(
		/obj/machinery/computer/arcade/minesweeper = 1,
		/obj/item/card/emag = 1,
		/obj/item/card/id/captains_spare = 1,
		/obj/item/clothing/glasses/hud/security/sunglasses = 1,
		/obj/machinery/door_timer = 1,
	)

/datum/test_chamber_kit/pr_740_saper/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/datum/aq_contract/prisoners/contract = new(null)
	var/error = contract.accept_error()
	if(error)
		to_chat(user, "<span class='warning'>[error]</span>")
		qdel(contract)
		return
	contract.accept(user)

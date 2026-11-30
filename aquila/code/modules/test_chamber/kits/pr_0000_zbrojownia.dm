// aq33/AquilaStation#0000 - Żandarmeria, część 2, zbrojownia: autoryzacja na dwie karty, spis zbrojowni, rejestr broni

/datum/test_chamber_kit/pr_0000_zbrojownia
	name = "PR 0000: zbrojownia na dwie karty, spis, rejestr broni"
	pr = "aq33/AquilaStation#0000"
	description = "Karta kapitana i karta Żandarma (bez dostępu do zbrojowni). 1) Dwa urządzenia uwierzytelniania kartą: kartą kapitana wybierz „Autoryzacja zbrojowni” na jednym, tą samą kartą potwierdź na drugim (odmowa), potem kartą Żandarma (autoryzacja i ogłoszenie). Karta Żandarma bez dowództwa nie rozpoczyna autoryzacji. Na okręcie Żandarm otwiera wtedy drzwi i szafki zbrojowni, a poza zbrojownią nic się nie zmienia; w logu dostępu (program „Czytnik logów dostępu”) wejście ma dopisek „autoryzacja zbrojowni”. Odwołanie tym samym przyciskiem najwcześniej po 5 minutach. 2) Szafka Naczelnika: w środku papier „spis zbrojowni” (spis robi się po starcie rundy; w komorze pokazuje zbrojownię okrętu). 3) Konsola rekordów ochrony, przycisk „Broń”: rejestr broni (Żandarmi z rundy mają swoje pistolety), „Sprawdź braki” po wyniesieniu broni ze zbrojowni okrętu. 4) Pistolet i paralizator mają numer seryjny (oględziny z bliska). Podnieś pistolet w zbrojowni okrętu: trafia do rejestru na twoje nazwisko. Skaner detektywa na broni z rejestru pokazuje „Zarejestrowana na”. Śrubokręt prawym przyciskiem spiłowuje numer i skaner przestaje pokazywać właściciela."
	items = list(
		/obj/item/card/id/captains_spare = 1,
		/obj/item/card/id/job/security_officer = 1,
		/obj/machinery/keycard_auth = 2,
		/obj/machinery/computer/secure_data = 1,
		/obj/structure/closet/secure_closet/warden = 1,
		/obj/item/gun/ballistic/automatic/pistol/glock/security = 1,
		/obj/item/gun/energy/disabler = 1,
		/obj/item/detective_scanner = 1,
		/obj/item/screwdriver = 1,
	)

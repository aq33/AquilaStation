/datum/test_chamber_kit/pr_0000_sprzet
	name = "Żandarmeria: paralizator na uwięzi, zamek, młot, ładunek wyłomowy, szybkie ogniwa, wykrywacz ruchu, skórki pałki"
	pr = "aq33/AquilaStation#0000"
	description = "Zrzuć też zestaw „Króliki doświadczalne” (człowiek bez gracza jako cel). 1) Paralizator X24 z kasetą: strzel w człowieka 3–4 pola dalej → oczekiwane: za elektrodami ciągnie się przewód, cel krzyczy, drży i traci staminę, po ok. 3 s pada; dopóki trzymasz paralizator i widzisz cel, rażenie trwa do 8 s. Odejdź na 6 pól albo schowaj/upuść paralizator → przewód się zrywa. Prawy przycisk (w starym trybie: intencja rozbrajania) w dowolne miejsce → też zrywa. Cel z wolną ręką: „Wyrwij się” albo klik w alert → po 1 s wyrywa elektrody. Cel nie odejdzie od strzelca dalej niż 5 pól. 2) Załóż okulary HUD ochrony, ustaw człowiekowi w kartotece status „Arrest” i strzel obok niego (1–2 pola obok) → elektrody dociągają do niego. 3) Zamek magnetyczny: zamknij śluzę Żandarmerii z zestawu, kliknij ją zamkiem → po 3,5 s zamek wisi na drzwiach, drzwi nie otwierają się kartą, łomem ani szczękami życia. Zapasowa karta kapitana (dostęp ochrony) na zamku → odblokowany, pusta ręka → zdejmujesz. Spawarka (bez trybu walki) → po 2,5 s obudowa rozpruta, zamek da się zdjąć ręką; drugie spawanie naprawia. Emag → zamek się psuje i odpada. Cios bronią o sile poniżej 18 nic nie robi. 4) Młot taranujący: kliknij nim zamkniętą śluzę i stój → co 2 s uderzenie, po ok. 16 s drzwi pękają (iskry, otwarty panel) i otwierają się siłą, ale zostają na miejscu (spawarka je naprawi). Odejście przerywa. 5) Ładunek wyłomowy (gumowy): przyklej do drzwi albo ściany (do przedmiotu i człowieka się nie da), stań z boku, człowieka postaw za przeszkodą → po 3 s przeszkoda znika, a człowieka za nią zasypuje gumowy śrut (stamina). Wersja odłamkowa: to samo z odłamkami i małym wybuchem za przeszkodą. 6) Szybkie ogniwo: wystrzelaj e-gun, kliknij go ogniwem → 3 s ładowania, w trakcie broń nie strzela, potem pełna; ogniwo ma 2 ładowania (duże 4). Przerwij ładowanie (zrób krok) → broń wraca do poprzedniego ładunku. 7) Wykrywacz ruchu: weź do ręki, użyj → włączony; każ człowiekowi chodzić (VV albo drugi gracz) → pika i pokazuje niebieski blip tylko tobie, licznik na sprite'cie. Alt+klik przełącza tryb daleki (14 pól) i bliski (7 pól). Odłożony na ziemię wyłącza się. 8) Pałki ogłuszające: Alt+klik → wybór skórki (Klasyczna, Nowoczesna, Futurystyczna); po wyborze włącz pałkę i wyjmij ogniwo śrubokrętem → sprite zmienia się w ramach wybranej skórki (włączona, bez ogniwa)."
	items = list(
		/obj/item/gun/ballistic/tazer = 1,
		/obj/item/ammo_box/magazine/tazer_cartridge_storage = 1,
		/obj/item/clothing/glasses/hud/security = 1,
		/obj/machinery/door/airlock/security = 1,
		/obj/item/aq_magnetic_lock = 2,
		/obj/item/card/id/captains_spare = 1,
		/obj/item/weldingtool/largetank = 1,
		/obj/item/card/emag = 1,
		/obj/item/crowbar = 1,
		/obj/item/melee/aq_breaching_hammer = 1,
		/obj/item/grenade/plastic/x4/aq_breaching = 2,
		/obj/item/grenade/plastic/x4/aq_breaching/metal = 1,
		/obj/item/gun/energy/e_gun = 1,
		/obj/item/aq_quick_cell = 1,
		/obj/item/aq_quick_cell/large = 1,
		/obj/item/aq_motion_detector = 1,
		/obj/item/melee/baton/loaded = 2,
		/obj/item/screwdriver = 1,
	)

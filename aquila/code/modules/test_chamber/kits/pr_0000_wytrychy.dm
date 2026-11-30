// aq33/AquilaStation#0000 - Żandarmeria, część 2: wytrychy z minigrą, kajdanki i kraty celi (aquila/code/modules/locks/)

/datum/test_chamber_kit/pr_0000_wytrychy
	name = "PR 0000: wytrychy, kajdanki, kraty celi"
	pr = "aq33/AquilaStation#0000"
	description = "Sprawdź w combat mode i na intencjach. 1) Wytrych w ręce, śrubokręt w drugiej, klik w zamkniętą szafkę: na środku ekranu zamek, tło rozmyte. Ruch myszy nad zamkiem obraca wytrych, przytrzymany przycisk obraca zamek, przy złym kącie zamek odskakuje z dźwiękiem, przy dobrym dochodzi do 90° i szafka się otwiera (wytrych może pęknąć). Krzyżyk w rogu, prawy przycisk albo krok kończą minigrę. Bez śrubokręta komunikat o naprężaczu. 2) Szafka zbrojowni: zwykły wytrych odmawia (zamek mistrzowski), zestaw wytrychów otwiera bez śrubokręta. Oględziny z wytrychem w ręce pokazują klasę zamku. 3) Skuj kukłę albo siebie, wytrych w kieszeni, Opór: minigra na kajdankach, sukces rozkuwa. Wytrychem ze śrubokrętem można też rozkuć kogoś obok. 4) Kraty celi (połączone z zegarem obok): ręką się nie otwierają, klucz otwiera i rozsuwa, drugi raz zasuwa i zamyka; wytrych otwiera zamek. Start zegara zamyka kraty, koniec otwiera. 5) Zhakowana tokarka ma Wytrych w Narzędziach, automat YouTool ma go w kontrabandzie, uplink ma Zestaw wytrychów."
	items = list(
		/obj/item/lockpick = 3,
		/obj/item/lockpick/professional = 1,
		/obj/item/screwdriver = 1,
		/obj/item/cell_key = 1,
		/obj/item/restraints/handcuffs = 2,
		/obj/item/clothing/under/color/grey = 1,
		/obj/structure/closet/secure_closet = 1,
		/obj/structure/closet/secure_closet/armory1 = 1,
		/obj/structure/closet/crate/secure = 1,
		/obj/structure/mineral_door/cell_bars = 1,
		/obj/machinery/door_timer = 1,
		/obj/machinery/modular_fabricator/autolathe/hacked = 1,
		/obj/machinery/vending/tool = 1,
	)

/datum/test_chamber_kit/pr_0000_wytrychy/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/obj/machinery/door_timer/timer = locate() in spawned
	var/obj/structure/mineral_door/cell_bars/bars = locate() in spawned
	if(timer && bars)
		timer.id = "aq_kraty_komora"
		bars.id = timer.id
		LAZYADD(timer.cell_bars, WEAKREF(bars))
		timer.set_machine_stat(timer.machine_stat & ~BROKEN)
		timer.update_icon()

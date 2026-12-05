// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Żandarmeria cz. 2, sprzęt: po jednym sprawdzeniu działania na pozycję (A27, E11, B10, G09, C17, H23, F13), jedna scena
/datum/unit_test/aquila_zandarmeria_sprzet

/datum/unit_test/aquila_zandarmeria_sprzet/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/mob/living/carbon/human/officer = allocate(/mob/living/carbon/human, origin)
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human, locate(origin.x + 2, origin.y, origin.z))

	// A27: trafienie elektrodą X24 nakłada rażenie na uwięzi, przewód nie puszcza dalej niż na swoją długość,
	// a upuszczenie paralizatora kończy rażenie
	var/obj/item/gun/ballistic/tazer/taser = allocate(/obj/item/gun/ballistic/tazer)
	officer.put_in_active_hand(taser)
	var/obj/item/projectile/energy/electrode/aq_tether/electrode = allocate(/obj/item/projectile/energy/electrode/aq_tether, origin)
	var/obj/item/ammo_casing/tazer/casing = allocate(/obj/item/ammo_casing/tazer)
	TEST_ASSERT_EQUAL(casing.projectile_type, /obj/item/projectile/energy/electrode/aq_tether, "X24 nie strzela elektrodą na uwięzi")
	electrode.firer = officer
	electrode.fired_from = taser
	electrode.tase_range = 3 // arena testów ma 5 pól
	electrode.on_hit(suspect)
	var/datum/status_effect/aq_tased/tase = suspect.has_status_effect(/datum/status_effect/aq_tased)
	TEST_ASSERT(tase, "Trafienie elektrodą nie nałożyło rażenia")
	var/stamina_before = suspect.stamina.current
	tase.tick(1)
	TEST_ASSERT(suspect.stamina.current < stamina_before, "Rażenie nie zabiera staminy")
	var/turf/suspect_turf = suspect.loc
	suspect.Move(get_step(suspect, EAST), EAST)
	TEST_ASSERT_EQUAL(suspect.loc, suspect_turf, "Przewód nie zatrzymał ucieczki poza zasięg")
	officer.dropItemToGround(taser)
	TEST_ASSERT(!suspect.has_status_effect(/datum/status_effect/aq_tased), "Upuszczenie paralizatora nie przerwało rażenia")

	// E11: zamek magnetyczny blokuje nawet otwarcie siłą, karta Żandarmerii go odblokowuje i zamek da się zdjąć
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, locate(origin.x + 1, origin.y + 1, origin.z))
	var/obj/item/aq_magnetic_lock/maglock = allocate(/obj/item/aq_magnetic_lock)
	maglock.attach_time = 0
	officer.put_in_active_hand(maglock)
	TEST_ASSERT(maglock.attach_to(door, officer), "Zamek nie dał się przyczepić do zamkniętej śluzy")
	TEST_ASSERT(door.aq_maglock == maglock && !door.open(2) && door.density, "Zamek nie zablokował otwarcia siłą")
	var/obj/item/card/id/card = allocate(/obj/item/card/id)
	card.access = list(ACCESS_SECURITY)
	maglock.attackby(card, officer)
	maglock.attack_hand(officer)
	TEST_ASSERT(!door.aq_maglock && !maglock.target, "Karta Żandarmerii nie pozwoliła zdjąć zamka")

	// B10: młot taranujący rozbija śluzę i otwiera ją siłą, a drzwi zostają na miejscu
	var/obj/machinery/door/airlock/hammer_door = allocate(/obj/machinery/door/airlock, locate(origin.x, origin.y + 1, origin.z))
	var/obj/item/melee/aq_breaching_hammer/hammer = allocate(/obj/item/melee/aq_breaching_hammer)
	hammer.breaching_delay = 0
	officer.drop_all_held_items()
	officer.put_in_active_hand(hammer)
	TEST_ASSERT(hammer.breach(hammer_door, officer), "Młot nie wyważył śluzy")
	TEST_ASSERT(!QDELETED(hammer_door) && (hammer_door.machine_stat & BROKEN), "Śluza po młocie nie jest rozbita albo zniknęła")
	TEST_ASSERT(hammer_door.operating || !hammer_door.density, "Rozbita śluza się nie otwiera")

	// G09: ładunek wyłomowy niszczy przeszkodę i wyrzuca za nią stożek gumowego śrutu
	var/obj/item/grenade/plastic/x4/aq_breaching/charge = new(origin)
	charge.target = door
	charge.aim_dir = NORTH
	charge.prime()
	TEST_ASSERT(QDELETED(door), "Ładunek wyłomowy nie zniszczył drzwi")
	var/obj/item/grenade/plastic/x4/aq_breaching/spare = allocate(/obj/item/grenade/plastic/x4/aq_breaching)
	var/list/pellets = spare.fire_pellets(origin, NORTH)
	TEST_ASSERT_EQUAL(length(pellets), spare.pellet_count, "Ładunek nie wyrzucił całego stożka śrutu")
	TEST_ASSERT(istype(pellets[1], /obj/item/projectile/bullet/pellet/stingball), "Gumowy ładunek nie strzela gumowym śrutem")
	for(var/obj/item/projectile/pellet as anything in pellets)
		if(!QDELETED(pellet))
			qdel(pellet)

	// C17: szybkie ogniwo ładuje pustą broń energetyczną do pełna i zużywa jedno ładowanie
	var/obj/item/gun/energy/e_gun/egun = allocate(/obj/item/gun/energy/e_gun)
	egun.cell.charge = 0
	var/obj/item/aq_quick_cell/quick_cell = allocate(/obj/item/aq_quick_cell)
	quick_cell.reload_time = 0
	TEST_ASSERT(quick_cell.recharge_gun(egun, officer), "Szybkie ogniwo nie naładowało broni")
	TEST_ASSERT_EQUAL(egun.cell.charge, egun.cell.maxcharge, "Broń nie jest naładowana do pełna")
	TEST_ASSERT_EQUAL(quick_cell.uses, 1, "Ładowanie nie zużyło jednego użycia ogniwa")

	// H23: wykrywacz ruchu liczy tylko moby, które się ruszyły, i pomija posiadacza
	var/obj/item/aq_motion_detector/detector = allocate(/obj/item/aq_motion_detector)
	suspect.last_move_time = world.time
	officer.last_move_time = world.time
	TEST_ASSERT_EQUAL(detector.scan(officer), 1, "Wykrywacz nie wykrył idącego człowieka")
	suspect.last_move_time = 0
	TEST_ASSERT_EQUAL(detector.scan(officer), 0, "Wykrywacz wykrył kogoś, kto stoi")

	// F13: skórka pałki zmienia bazę stanu, a stan włączonej pałki zostaje w skórce
	var/obj/item/melee/baton/loaded/baton = allocate(/obj/item/melee/baton/loaded)
	for(var/skin in baton.unique_reskin)
		for(var/suffix in list("", "_active", "_nocell"))
			TEST_ASSERT("[baton.unique_reskin[skin]][suffix]" in icon_states(baton.icon), "Brak stanu [baton.unique_reskin[skin]][suffix] w [baton.icon]")
	baton.current_skin = "Nowoczesna"
	baton.turned_on = TRUE
	baton.update_icon()
	TEST_ASSERT_EQUAL(baton.icon_state, "stunbaton_tg_active", "Włączona pałka zgubiła skórkę")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

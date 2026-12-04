// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_NULL(a, message) if (!isnull(a)) { return Fail("Assertion failed: [message || "No message"]. Expected null, got [a]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - wytrychy (aquila/code/modules/locks/): ticki minigry (właściwe ułożenie wytrycha dochodzi do 90°, złe cofa),
/// otwarcie szafki, zamek mistrzowski odmawia zwykłemu wytrychowi, rozkucie kajdanek oporem z wytrychem w kieszeni,
/// otwarcie krat celi wytrychem i zamknięcie ich kluczem.
/datum/unit_test/aquila_zandarmeria_wytrychy

/// Przekręca zamek do skutku albo do limitu ticków, zwraca największy osiągnięty kąt
/datum/unit_test/aquila_zandarmeria_wytrychy/proc/turn_lock(datum/lockpicking/game, ticks)
	. = 0
	game.turning = TRUE
	for(var/i in 1 to ticks)
		if(QDELETED(game))
			return LOCKPICK_OPEN_ANGLE
		game.tick()
		. = max(., game.lock_angle)

/datum/unit_test/aquila_zandarmeria_wytrychy/Run()
	var/mob/living/carbon/human/picker = allocate(/mob/living/carbon/human)
	var/obj/item/lockpick/lockpick = allocate(/obj/item/lockpick)
	var/obj/item/screwdriver/screwdriver = allocate(/obj/item/screwdriver)
	lockpick.break_chance = 0
	var/obj/structure/closet/secure_closet/closet = allocate(/obj/structure/closet/secure_closet)
	TEST_ASSERT(closet.locked, "zabezpieczona szafka startuje zamknięta")
	TEST_ASSERT_EQUAL(closet.lockpick_difficulty(picker), LOCKPICK_DIFFICULTY_STANDARD, "zwykła szafka ma zwykły zamek")

	// Bez naprężacza w drugiej ręce wytrych nie rusza
	picker.put_in_active_hand(lockpick)
	TEST_ASSERT(!lockpick.try_pick(picker, closet), "wytrych bez śrubokręta w drugiej ręce nie powinien zacząć otwierania")
	TEST_ASSERT_NULL(GLOB.lockpicking_by_user[picker], "odmowa nie zostawia minigry")
	picker.put_in_inactive_hand(screwdriver)
	TEST_ASSERT(lockpick.try_pick(picker, closet), "wytrych ze śrubokrętem w drugiej ręce zaczyna otwieranie")
	var/datum/lockpicking/game = GLOB.lockpicking_by_user[picker]
	TEST_ASSERT(game, "trwające otwieranie jest zapisane przy graczu")

	// Wytrych daleko od właściwego ułożenia: zamek stawia opór i odskakuje, nigdy nie dochodzi do 90°
	game.sweet_spot = 30
	game.pick_angle = 120
	var/highest = turn_lock(game, 20)
	TEST_ASSERT(highest < LOCKPICK_OPEN_ANGLE, "zły kąt wytrycha nie może otworzyć zamka (doszło do [highest]°)")
	TEST_ASSERT(game.lock_angle <= LOCKPICK_TURN_STEP, "przy złym kącie zamek odskakuje (jest [game.lock_angle]°)")
	TEST_ASSERT(closet.locked, "szafka zostaje zamknięta przy złym kącie")
	// Puszczony przycisk cofa zamek do zera
	game.turning = FALSE
	game.pick_angle = 30
	for(var/i in 1 to 3)
		game.tick()
	TEST_ASSERT_EQUAL(game.lock_angle, 0, "puszczony przycisk cofa zamek")

	// Wytrych we właściwym ułożeniu: 9 ticków po 10° i zamek otwarty
	game.turning = TRUE
	for(var/i in 1 to 8)
		game.tick()
	TEST_ASSERT_EQUAL(game.lock_angle, 80, "przy właściwym kącie zamek obraca się o 10° na tick")
	TEST_ASSERT(closet.locked, "przed 90° szafka jest jeszcze zamknięta")
	game.tick()
	TEST_ASSERT(QDELETED(game), "otwarty zamek kończy minigrę")
	TEST_ASSERT(!closet.locked, "wytrych otworzył zamek szafki")
	TEST_ASSERT_NULL(GLOB.lockpicking_by_user[picker], "po otwarciu gracz nie ma już minigry")

	// Zbrojownia: zamek mistrzowski, zwykły wytrych odmawia, zestaw wytrychów (bez śrubokręta) bierze
	var/obj/structure/closet/secure_closet/armory = allocate(/obj/structure/closet/secure_closet)
	armory.req_access = list(ACCESS_ARMORY)
	TEST_ASSERT_EQUAL(armory.lockpick_difficulty(picker), LOCKPICK_DIFFICULTY_MASTER, "szafka zbrojowni ma zamek mistrzowski")
	TEST_ASSERT(!lockpick.try_pick(picker, armory), "zwykły wytrych nie bierze zamka mistrzowskiego")
	TEST_ASSERT_NULL(GLOB.lockpicking_by_user[picker], "odmowa przy zamku mistrzowskim nie zostawia minigry")
	var/obj/item/lockpick/professional/pro_set = allocate(/obj/item/lockpick/professional)
	pro_set.break_chance = 0
	picker.dropItemToGround(screwdriver)
	TEST_ASSERT(pro_set.try_pick(picker, armory), "zestaw wytrychów bierze zamek mistrzowski bez śrubokręta")
	game = GLOB.lockpicking_by_user[picker]
	game.pick_angle = game.sweet_spot
	turn_lock(game, 9)
	TEST_ASSERT(!armory.locked, "zestaw wytrychów otworzył szafkę zbrojowni")

	// Kajdanki: opór z wytrychem w kieszeni otwiera minigrę na własnych kajdankach
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human)
	prisoner.equip_to_slot_or_del(new /obj/item/clothing/under/color/grey(prisoner), ITEM_SLOT_ICLOTHING)
	var/obj/item/lockpick/hidden = allocate(/obj/item/lockpick)
	hidden.break_chance = 0
	TEST_ASSERT(prisoner.equip_to_slot_if_possible(hidden, ITEM_SLOT_LPOCKET, disable_warning = TRUE), "wytrych mieści się w kieszeni")
	var/obj/item/restraints/handcuffs/cuffs = allocate(/obj/item/restraints/handcuffs)
	cuffs.forceMove(prisoner)
	prisoner.handcuffed = cuffs
	prisoner.update_handcuffed()
	TEST_ASSERT_EQUAL(prisoner.lockpick_difficulty(prisoner), LOCKPICK_DIFFICULTY_NOVICE, "metalowe kajdanki mają prosty zamek")
	prisoner.resist_restraints()
	game = GLOB.lockpicking_by_user[prisoner]
	TEST_ASSERT(game, "opór w kajdankach z wytrychem w kieszeni zaczyna minigrę")
	TEST_ASSERT_EQUAL(game.target, prisoner, "skuty otwiera własne kajdanki")
	game.pick_angle = game.sweet_spot
	turn_lock(game, 9)
	TEST_ASSERT_NULL(prisoner.handcuffed, "wytrych rozkuł kajdanki")
	// Opaski zaciskowe nie mają zamka
	var/obj/item/restraints/handcuffs/cable/zipties/zipties = allocate(/obj/item/restraints/handcuffs/cable/zipties)
	zipties.forceMove(prisoner)
	prisoner.handcuffed = zipties
	prisoner.update_handcuffed()
	TEST_ASSERT_NULL(prisoner.lockpick_difficulty(prisoner), "opasek zaciskowych nie otwiera się wytrychem")
	// Regresja z review: taśma i atrapa kajdanek nie mają zamka, a przypiętemu wytrych nic nie da
	for(var/no_lock_type in list(/obj/item/restraints/handcuffs/tape, /obj/item/restraints/handcuffs/fake))
		var/obj/item/restraints/handcuffs/no_lock = allocate(no_lock_type)
		no_lock.forceMove(prisoner)
		prisoner.handcuffed = no_lock
		TEST_ASSERT_NULL(prisoner.lockpick_difficulty(prisoner), "[no_lock_type] otwiera się wytrychem")
	var/obj/item/restraints/handcuffs/chair_cuffs = allocate(/obj/item/restraints/handcuffs)
	chair_cuffs.forceMove(prisoner)
	prisoner.handcuffed = chair_cuffs
	var/obj/structure/chair/chair = allocate(/obj/structure/chair, prisoner.loc)
	chair.buckle_mob(prisoner, TRUE)
	TEST_ASSERT_NULL(prisoner.lockpick_difficulty(prisoner), "wytrych zaczyna przy kajdankach przypiętego do krzesła")
	chair.unbuckle_mob(prisoner, TRUE)
	prisoner.handcuffed = zipties

	// Kraty celi: zamknięte na klucz nie otwierają się ręką, wytrych otwiera zamek, klucz zamyka
	var/obj/structure/mineral_door/cell_bars/bars = allocate(/obj/structure/mineral_door/cell_bars)
	TEST_ASSERT(bars.locked && bars.density, "kraty startują zasunięte i zamknięte na klucz")
	bars.TryToSwitchState(picker)
	TEST_ASSERT(bars.density && !bars.door_opened, "zamkniętych krat nie da się rozsunąć ręką")
	TEST_ASSERT_EQUAL(bars.lockpick_difficulty(picker), LOCKPICK_DIFFICULTY_EXPERT, "kraty celi mają zamek ekspercki")
	picker.put_in_inactive_hand(screwdriver)
	TEST_ASSERT(lockpick.try_pick(picker, bars), "wytrych ze śrubokrętem zaczyna otwieranie krat")
	game = GLOB.lockpicking_by_user[picker]
	game.pick_angle = game.sweet_spot
	turn_lock(game, 9)
	TEST_ASSERT(!bars.locked, "wytrych otworzył zamek krat")
	bars.use_key(picker)
	TEST_ASSERT(bars.locked, "klucz zamyka zasunięte kraty")

	// Regresja z review: żądania zegara w trakcie animacji czekają na jej koniec, liczy się ostatnie (stan animacji ustawiony ręcznie)
	bars.door_opened = TRUE
	bars.isSwitchingStates = TRUE // zasuwanie
	bars.timer_release()
	TEST_ASSERT(bars.aq_timer_request == TRUE && !bars.locked, "koniec wyroku w trakcie zasuwania nie czeka na otwarcie krat")
	bars.timer_lock()
	TEST_ASSERT(bars.aq_timer_request == FALSE, "nowy wyrok w trakcie zasuwania nie zastąpił zwolnienia")
	bars.isSwitchingStates = FALSE
	bars.door_opened = FALSE // koniec zasuwania
	bars.aq_apply_timer_request()
	TEST_ASSERT(isnull(bars.aq_timer_request) && bars.locked && !bars.door_opened, "po zasunięciu nowy wyrok nie zostawił krat zamkniętych")
	bars.isSwitchingStates = TRUE // otwieranie po zwolnieniu
	bars.timer_lock()
	TEST_ASSERT(bars.aq_timer_request == FALSE, "nowy wyrok w trakcie otwierania nie czeka na koniec animacji")
	bars.timer_release()
	bars.isSwitchingStates = FALSE
	bars.door_opened = TRUE // koniec otwierania
	bars.aq_apply_timer_request()
	TEST_ASSERT(isnull(bars.aq_timer_request) && !bars.locked && bars.door_opened, "zwolnienie po nowym wyroku nie zostawiło krat otwartych")
	bars.door_opened = FALSE

#undef TEST_ASSERT
#undef TEST_ASSERT_NULL
#undef TEST_ASSERT_EQUAL

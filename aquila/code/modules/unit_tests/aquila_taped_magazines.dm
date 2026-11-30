// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - magazynki sklejone taśmą: sklejenie pary, odwrócenie pary w broni po opróżnieniu, rozklejenie
/datum/unit_test/aquila_taped_magazines

/datum/unit_test/aquila_taped_magazines/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/item/gun/ballistic/automatic/pistol/gun = allocate(/obj/item/gun/ballistic/automatic/pistol)
	if(gun.magazine)
		QDEL_NULL(gun.magazine)
	gun.chambered = null
	var/obj/item/ammo_box/magazine/m10mm/first = allocate(/obj/item/ammo_box/magazine/m10mm)
	var/obj/item/ammo_box/magazine/m10mm/second = allocate(/obj/item/ammo_box/magazine/m10mm)
	var/obj/item/ammo_box/magazine/m45/other_kind = allocate(/obj/item/ammo_box/magazine/m45)

	// Tylko dwa takie same magazynki
	TEST_ASSERT(!first.aq_tape_together(other_kind), "A 10mm magazine got taped to a .45 one")
	TEST_ASSERT(first.aq_tape_together(second), "Two identical magazines did not tape together")
	TEST_ASSERT_EQUAL(first.aq_taped_mag, second, "Pair partner not stored")
	TEST_ASSERT_EQUAL(second.loc, first, "Partner is not carried with the pair")
	TEST_ASSERT(first.aq_tape_overlay, "Pair has no tape overlay")
	TEST_ASSERT(!first.aq_tape_together(other_kind), "A pair accepted a third magazine")

	// Para w broni: wyjęcie pustego od razu wkłada drugi
	user.put_in_active_hand(gun)
	user.put_in_inactive_hand(first)
	TEST_ASSERT(gun.insert_magazine(user, first, FALSE), "Pair did not go into the gun")
	for(var/obj/item/ammo_casing/casing as anything in first.stored_ammo)
		qdel(casing)
	first.stored_ammo.Cut()
	gun.attack_self(user)
	TEST_ASSERT_EQUAL(gun.magazine, second, "Ejecting the empty magazine did not load the second one of the pair")
	TEST_ASSERT_EQUAL(second.aq_taped_mag, first, "The empty magazine is no longer taped to the fresh one")
	TEST_ASSERT_EQUAL(first.loc, second, "The empty magazine is not attached to the fresh one")

	// Pełny magazynek wychodzi zwykłą drogą, razem z przyklejonym pustym
	gun.eject_magazine(user)
	TEST_ASSERT(isnull(gun.magazine), "Full magazine was not ejected")
	// Pistolet trzymany oburącz: wyjęty magazynek ląduje pod nogami, inaczej w ręce
	TEST_ASSERT(user.is_holding(second) || second.loc == get_turf(user), "Ejected pair went somewhere odd ([second.loc])")
	TEST_ASSERT_EQUAL(second.aq_taped_mag, first, "Pair fell apart on a normal eject")

	// Rozklejenie
	var/obj/item/ammo_box/magazine/freed = second.aq_untape(user)
	TEST_ASSERT_EQUAL(freed, first, "Untaping returned the wrong magazine")
	TEST_ASSERT(isnull(second.aq_taped_mag), "Pair still taped after untaping")
	TEST_ASSERT(first.loc != second, "Untaped magazine still inside the other one")
	TEST_ASSERT(isnull(second.aq_tape_overlay), "Tape overlay stayed after untaping")

	// Magazynek wyjęty z pary inną drogą też zrywa parę
	TEST_ASSERT(second.aq_tape_together(first), "Could not tape the pair again")
	first.forceMove(get_turf(user))
	TEST_ASSERT(isnull(second.aq_taped_mag), "Pair kept a magazine that left it")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

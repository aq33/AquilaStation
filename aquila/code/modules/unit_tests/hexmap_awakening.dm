// AQUILA - najemnicy: przebudzenie Pustki na kaflu obok czarnej dziury i Mrocznych Sił przy gwieździe demonów (najwcześniej w drugiej
// rundzie kampanii, raz) oraz skutki reputacji: dar u „Uwielbionych”, najazd u „Znienawidzonych”, dwa u „Wyklętych”.
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/datum/unit_test/hexmap_awakening
	var/datum/hex_mercs/saved_mercs
	/// Kafel zamieniony na czarną dziurę na czas testu
	var/datum/hex/black_hole

/datum/unit_test/hexmap_awakening/Run()
	if(!GLOB.hexmap?.built)
		return // No hex map
	saved_mercs = GLOB.hex_mercs
	var/datum/hex_mercs/M = new
	GLOB.hex_mercs = M
	M.trigger_events = FALSE
	M.awaken_min_time = 0

	// postój na wolnym kaflu obok czarnej dziury (na samą dziurę nie da się skoczyć)
	var/datum/hex/hole
	var/datum/hex/beside
	for(var/datum/hex/H as anything in GLOB.hexmap.free_hexes())
		for(var/datum/hex/N as anything in GLOB.hexmap.neighbours(H))
			if(!N.system && N.terrain == HEX_TERRAIN_EMPTY && !hex_awakening_faction(N))
				hole = H
				beside = N
				break
		if(hole)
			break
	TEST_ASSERT(hole, "No free hex pair for the black hole check")
	black_hole = hole
	hole.terrain = HEX_TERRAIN_BLACK_HOLE
	var/datum/hex/demon
	for(var/name in GLOB.hexmap.system_hexes)
		demon = GLOB.hexmap.system_hexes[name]
		if(hex_is_demon_star(demon.system) && hex_awakening_faction(demon) == HEX_CLIENT_DARK) // nie obok podstawionej czarnej dziury
			break
		demon = null

	// pierwsza runda kampanii: nic się nie budzi
	TEST_ASSERT(!M.check_awakening(beside), "The Void awoke in the first round of the campaign")
	M.campaign_rounds = 1 // round_end() rozliczyłby też kontrakt bieżącej rundy
	TEST_ASSERT_EQUAL(M.check_awakening(beside), HEX_CLIENT_VOID, "The Void did not awake at a black hole")
	TEST_ASSERT(M.faction_active(HEX_CLIENT_VOID), "The awakened Void has no reputation")
	TEST_ASSERT(!M.check_awakening(beside), "The Void awoke twice")
	if(demon)
		TEST_ASSERT_EQUAL(M.check_awakening(demon), HEX_CLIENT_DARK, "The Dark Powers did not awake at a demon star")
	var/datum/hex_mercs/loaded = new
	loaded.load(json_decode(json_encode(M.serialize())))
	TEST_ASSERT_EQUAL(loaded.campaign_rounds, 1, "The campaign round count was not saved")

	// skutki reputacji
	M.reputation[HEX_CLIENT_NT] = 80
	M.reputation[HEX_CLIENT_UNDERWORLD] = -50
	M.reputation[HEX_CLIENT_WIZARDS] = -90
	M.reputation[HEX_CLIENT_VOID] = 0
	var/list/effects = M.planned_effects()
	TEST_ASSERT_EQUAL(effects[HEX_CLIENT_NT], "gift", "An idolized faction sends no gift")
	TEST_ASSERT_EQUAL(effects[HEX_CLIENT_UNDERWORLD], "raid", "A hated faction sends no raid")
	TEST_ASSERT_EQUAL(effects[HEX_CLIENT_WIZARDS], "raids", "A vilifying faction does not raid twice")
	TEST_ASSERT(!effects[HEX_CLIENT_VOID], "A neutral faction has a reputation effect")
	for(var/faction in GLOB.hex_faction_raids)
		for(var/path in GLOB.hex_faction_raids[faction])
			TEST_ASSERT(ispath(path, /datum/round_event_control), "The raid of [faction] has a bad event [path]")
	// najazd Czarodziejów działa poza trybem czarodzieja
	var/datum/round_event_control/cursed = hex_event_control(/datum/round_event_control/wizard/cursed_items)
	if(cursed && !SSevents.wizardmode && cursed.occurrences < cursed.max_occurrences)
		TEST_ASSERT(hex_event_can_spawn(cursed, 100), "The wizard raid cannot start outside the wizard mode")
		TEST_ASSERT(!cursed.canSpawnEvent(100, null), "A wizard event started outside the wizard mode without the hex map")
	// event uruchamiany z mapy (śpi z hex_triggered na okno anulowania) nie trafia w tym czasie do losowania SSevents
	if(cursed)
		cursed.hex_triggered = TRUE
		var/rollable = hex_random_event_allowed(cursed)
		cursed.hex_triggered = FALSE
		TEST_ASSERT(!rollable, "A faction raid waiting for its admin cancel window could be rolled again by SSevents")

/datum/unit_test/hexmap_awakening/Destroy()
	if(black_hole)
		black_hole.terrain = HEX_TERRAIN_EMPTY
	if(saved_mercs)
		GLOB.hex_mercs = saved_mercs
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

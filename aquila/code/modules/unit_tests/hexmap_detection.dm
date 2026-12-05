// AQUILA - wykrywanie na mapie hex (war_fog.dm): trzy poziomy wokół okrętu, „nieznane zjawisko” na skraju zasięgu,
// ostatni znany stan poza nim i stały teren tylko w znanych rejonach.
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/datum/unit_test/hexmap_detection

/datum/unit_test/hexmap_detection/Run()
	var/obj/structure/overmap/ship = SSstar_system.find_main_overmap()
	var/datum/hex/here = ship?.current_hex()
	// bez wczesnego wyjścia: przy starcie kampanii okręt stoi w układzie, a kafel układu nie ma terenu (mgławicy)
	TEST_ASSERT(here, "The main ship is not on a hex")
	TEST_ASSERT_EQUAL(ship.hex_sensor_range(), HEX_FOG_SHIP, "The main ship has a reduced sensor range")
	hex_fog_reset_cache()
	var/list/visible = hex_fog_visible(ship)

	// poziomy wykrycia według odległości (sojuszniczy układ może dać lepszy poziom, nigdy gorszy)
	var/datum/hex/vague_hex
	for(var/datum/hex/H as anything in GLOB.hexmap.hexes_in_range(here, HEX_FOG_SHIP))
		var/d = GLOB.hexmap.distance(here, H)
		var/expected = d <= 1 ? HEX_DETECT_FULL : (d == 2 ? HEX_DETECT_TYPE : HEX_DETECT_VAGUE)
		TEST_ASSERT(visible[H] && visible[H] <= expected, "Hex [H.id] [d] hexes from the ship has detection [visible[H] || "none"], expected [expected] or better")
		if(!vague_hex && visible[H] == HEX_DETECT_VAGUE && !H.system && H.terrain == HEX_TERRAIN_EMPTY)
			vague_hex = H

	/// Ile przypadków panelu kafla w konsoli się wykonało (układ mapy i start kampanii są stałe, więc oba muszą)
	var/console_cases = 0

	// na skraju zasięgu nierozpoznane zjawisko to „nieznane zjawisko”, a pamięć tego nie zmienia
	if(vague_hex)
		vague_hex.set_terrain(HEX_TERRAIN_SIGNAL)
		GLOB.hexmap.terrain_memory -= vague_hex
		var/shown = hex_fog_terrain(vague_hex, visible)
		var/name = hex_fog_name(vague_hex, visible)
		// panel zaznaczonego kafla: nieznany teren nie zdradza, że zatrzymuje skok
		vague_hex.set_terrain(HEX_TERRAIN_CARP) // ruchomy: nie jest znany z mapy rejonu
		var/list/vague_data = hex_console_data(ship, vague_hex)
		console_cases++
		vague_hex.set_terrain(HEX_TERRAIN_EMPTY)
		TEST_ASSERT_EQUAL(shown, HEX_TERRAIN_UNKNOWN, "A signal at the edge of the sensor range was shown as [shown]")
		TEST_ASSERT_EQUAL(vague_data["terrain"], HEX_TERRAIN_UNKNOWN, "The console showed an unknown carp shoal as [vague_data["terrain"]]")
		TEST_ASSERT(!vague_data["stops"] && !vague_data["blocks"], "The console revealed that an unknown hex stops the jump")
		TEST_ASSERT(findtext(name, "Nieznane zjawisko"), "A signal at the edge of the sensor range was named [name]")

	// poza zasięgiem: ruchomy teren tylko z pamięci, stały tylko w znanym rejonie
	var/datum/hex/far_hex
	var/datum/hex/syndicate_static
	for(var/id in GLOB.hexmap.hexes)
		var/datum/hex/H = GLOB.hexmap.hexes[id]
		if(visible[H] || H.system)
			continue
		if(!far_hex && H.terrain == HEX_TERRAIN_EMPTY && H.sector == SECTOR_NEUTRAL)
			far_hex = H
		if(!syndicate_static && H.sector == SECTOR_SYNDICATE && H.terrain != HEX_TERRAIN_EMPTY && GLOB.hexmap.terrain_is_static(H))
			syndicate_static = H
	if(far_hex)
		far_hex.set_terrain(HEX_TERRAIN_SIGNAL)
		GLOB.hexmap.terrain_memory -= far_hex
		var/unseen = hex_fog_terrain(far_hex, visible)
		GLOB.hexmap.terrain_memory[far_hex] = HEX_TERRAIN_SIGNAL
		var/remembered = hex_fog_terrain(far_hex, visible)
		GLOB.hexmap.terrain_memory -= far_hex
		far_hex.set_terrain(HEX_TERRAIN_EMPTY)
		// panel zaznaczonego kafla: zapamiętane asteroidy (teren już się zmienił) zatrzymują skok jak na mapie
		GLOB.hexmap.terrain_memory[far_hex] = HEX_TERRAIN_ASTEROIDS
		var/list/far_data = hex_console_data(ship, far_hex)
		console_cases++
		GLOB.hexmap.terrain_memory -= far_hex
		TEST_ASSERT_EQUAL(far_data["terrain"], HEX_TERRAIN_ASTEROIDS, "The console did not show remembered asteroids")
		TEST_ASSERT(far_data["stops"], "Remembered asteroids do not stop the jump in the console")
		TEST_ASSERT_EQUAL(unseen, HEX_TERRAIN_EMPTY, "A signal out of sensor range was shown without being seen")
		TEST_ASSERT_EQUAL(remembered, HEX_TERRAIN_SIGNAL, "A remembered signal out of sensor range was not shown")
	TEST_ASSERT_EQUAL(console_cases, 2, "The console panel checks were skipped: no unidentified hex at the sensor edge or no hex out of range")
	if(syndicate_static)
		var/list/saved_regions = GLOB.hexmap.known_regions.Copy()
		var/saved_memory = GLOB.hexmap.terrain_memory[syndicate_static]
		GLOB.hexmap.terrain_memory -= syndicate_static
		GLOB.hexmap.known_regions = list()
		var/before = hex_fog_terrain(syndicate_static, visible)
		var/first_discovery = GLOB.hexmap.discover_region("[SECTOR_SYNDICATE]")
		var/after = hex_fog_terrain(syndicate_static, visible)
		GLOB.hexmap.known_regions = saved_regions
		if(!isnull(saved_memory))
			GLOB.hexmap.terrain_memory[syndicate_static] = saved_memory
		hex_fog_reset_cache()
		TEST_ASSERT_EQUAL(before, HEX_TERRAIN_EMPTY, "Static terrain of the undiscovered Syndicate sector was shown")
		TEST_ASSERT(first_discovery, "Discovering the Syndicate sector did not count as new")
		TEST_ASSERT_EQUAL(after, syndicate_static.terrain, "Static terrain of the discovered Syndicate sector was not shown")
	TEST_ASSERT(GLOB.hexmap.region_known("[SECTOR_NEUTRAL]"), "The neutral sector is not known from the start")

	// mapa rejonu ze stacji odkrywa rejon
	var/list/saved_regions = GLOB.hexmap.known_regions.Copy()
	GLOB.hexmap.known_regions = list()
	var/datum/trader_item/aquila_region_map/badlands/map = new
	map.on_purchase(ship)
	var/bought = GLOB.hexmap.region_known(HEX_REGION_BADLANDS)
	qdel(map)
	// mapy znanego już rejonu nie da się kupić (pieniądze schodziłyby bez skutku), a nieznanego tak, z tym samym kupującym
	var/datum/trader/station = new
	var/mob/living/carbon/human/buyer = allocate(/mob/living/carbon/human, ship) // na pokładzie okrętu
	var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
	TEST_ASSERT(cargo, "No cargo account")
	var/saved_balance = cargo.account_balance
	cargo.account_balance = 100000
	var/datum/trader_item/aquila_region_map/badlands/known_map = new
	var/known_purchase = station.attempt_purchase(known_map, buyer)
	var/balance_after_known = cargo.account_balance
	GLOB.hexmap.known_regions = list()
	var/datum/trader_item/aquila_region_map/badlands/new_map = new
	var/new_purchase = station.attempt_purchase(new_map, buyer)
	var/balance_after_new = cargo.account_balance
	cargo.account_balance = saved_balance
	qdel(known_map)
	qdel(station)
	GLOB.hexmap.known_regions = saved_regions
	hex_fog_reset_cache()
	TEST_ASSERT(bought, "A bought Badlands map did not reveal the Badlands")
	TEST_ASSERT(!known_purchase, "A map of an already known region could be bought")
	TEST_ASSERT_EQUAL(balance_after_known, 100000, "A refused map of a known region still cost money")
	TEST_ASSERT(new_purchase, "A map of an unknown region could not be bought by the same buyer")
	TEST_ASSERT(balance_after_new < 100000, "A bought map of an unknown region cost nothing")

/// Dane panelu zaznaczonego kafla z konsoli nawigacji okrętu (bez trasy: okręt „w locie”)
/datum/unit_test/hexmap_detection/proc/hex_console_data(obj/structure/overmap/ship, datum/hex/H)
	var/obj/machinery/computer/ship/navigation/nav = allocate(/obj/machinery/computer/ship/navigation, ship)
	nav.has_overmap()
	nav.hex_selected = H
	return nav.hex_selected_data(null)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

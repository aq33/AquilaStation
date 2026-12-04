// AQUILA - układ mapy „Trzy szlaki” (config/starmap/hexmap_layout.json): kafle układów, bramy, szlak handlowy,
// Badlands, teren w podobnych ilościach, dryf poza zapisem kampanii i tunel jako para pól anomalii.
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/datum/unit_test/hexmap_layout

/datum/unit_test/hexmap_layout/Run()
	if(!GLOB.hexmap?.built || !GLOB.hexmap.layout)
		return // No layout file on this map
	var/list/layout = GLOB.hexmap.layout

	// układy z pliku leżą na swoich kaflach
	for(var/name in list("Sol", "Medea", "Tortuga", "Rubicon", "Abassi"))
		var/list/pos = layout["systems"][name]
		var/datum/hex/H = GLOB.hexmap.system_hexes[name]
		TEST_ASSERT(H, "[name] is not on the hex map")
		TEST_ASSERT_EQUAL(H.id, HEX_ID(pos[1], pos[2], pos[3]), "[name] is not on its layout hex")

	// trzecia brama, której nie ma w starmap.json
	var/datum/hex/mediolanum = GLOB.hexmap.system_hexes["Mediolanum"]
	var/datum/hex/guriibuu = GLOB.hexmap.system_hexes["Guriibuu"]
	TEST_ASSERT(mediolanum && guriibuu && (guriibuu in mediolanum.gates), "No gate between Mediolanum and Guriibuu")
	for(var/list/pair in layout["gates"])
		var/datum/hex/A = GLOB.hexmap.system_hexes[pair[1]]
		var/datum/hex/B = GLOB.hexmap.system_hexes[pair[2]]
		TEST_ASSERT(A && B && (B in A.gates) && (A in B.gates), "The layout gate [pair[1]] - [pair[2]] is not linked both ways")

	// szlak handlowy bez zagrożeń i bez ruchomych zjawisk
	TEST_ASSERT(length(GLOB.hexmap.trade_lane), "The trade lane is empty")
	for(var/datum/hex/H as anything in GLOB.hexmap.trade_lane)
		TEST_ASSERT(!GLOB.hexmap.stops(H), "Trade lane hex [H.id] has a hazard ([H.terrain])")
		TEST_ASSERT(!GLOB.hexmap.moving_laid[H], "A drifter lies on the trade lane hex [H.id]")
	for(var/datum/hex/H as anything in GLOB.hexmap.free_hexes())
		TEST_ASSERT(!GLOB.hexmap.trade_lane[H], "Free hexes for random terrain include the trade lane hex [H.id]")

	// każdy rodzaj stałego terenu w podobnej liczbie kafli, a teren z pliku leży na mapie
	var/list/counts = list()
	var/on_map = 0
	for(var/list/entry in layout["terrain"])
		counts[entry[4]]++
		var/datum/hex/H = GLOB.hexmap.hex_at(entry[1], entry[2], entry[3])
		if(H?.terrain == entry[4])
			on_map++
	for(var/kind in list(HEX_TERRAIN_ASTEROIDS, HEX_TERRAIN_JUNK, HEX_TERRAIN_NEBULA, HEX_TERRAIN_STORM, HEX_TERRAIN_RADIATION, HEX_TERRAIN_FLARE, HEX_TERRAIN_GRAVITY, HEX_TERRAIN_MINES))
		TEST_ASSERT(counts[kind] >= 6 && counts[kind] <= 14, "The layout has [counts[kind] || 0] hexes of [kind] (expected 6-14)")
	TEST_ASSERT(on_map >= length(layout["terrain"]) * 0.8, "Only [on_map] of [length(layout["terrain"])] layout terrain hexes are on the map")

	// losowy układ Badlands Lite trafia do obszaru Badlands
	TEST_ASSERT(length(GLOB.hexmap.badlands_area), "The Badlands area is empty")
	var/datum/hex/area_hex = GLOB.hexmap.badlands_area[1]
	var/datum/star_system/random/randy = new(name = "Aquila layout test", x = 40, y = 140, sector = area_hex.sector)
	var/datum/hex/randy_hex = GLOB.hexmap.hexmap_layout_position(randy, GLOB.hexmap.sectors["[area_hex.sector]"])
	qdel(randy)
	var/area_has_room = FALSE
	for(var/datum/hex/H as anything in GLOB.hexmap.badlands_area)
		if(!H.system && H.terrain == HEX_TERRAIN_EMPTY)
			area_has_room = TRUE
			break
	if(area_has_room)
		TEST_ASSERT(GLOB.hexmap.badlands_area[randy_hex], "A random Badlands system landed outside the Badlands area ([randy_hex?.id])")

	// burza z dryfu nie trafia do zapisu kampanii; tunel to para pól anomalii, która zostaje po odlocie
	var/list/free = GLOB.hexmap.free_hexes()
	TEST_ASSERT(length(free) >= 3, "Not enough free hexes for the drift and wormhole check")
	var/datum/hex/drift_hex = free[1]
	var/datum/hex/end_a = free[2]
	var/datum/hex/end_b = free[3]
	GLOB.hexmap.put_moving(drift_hex, HEX_TERRAIN_STORM)
	GLOB.hexmap.link_wormhole(end_a, end_b)
	var/list/saved = GLOB.hexmap.save_terrain()
	var/saved_drift = saved["tiles"][drift_hex.id]
	var/pair_saved = FALSE
	for(var/list/pair in saved["wormholes"])
		if((pair[1] == end_a.id && pair[2] == end_b.id) || (pair[1] == end_b.id && pair[2] == end_a.id))
			pair_saved = TRUE
	var/end_terrain = end_a.terrain
	end_a.on_player_left()
	var/end_after = end_a.terrain
	var/end_name = end_a.display_name()
	drift_hex.set_terrain(HEX_TERRAIN_EMPTY)
	GLOB.hexmap.moving_laid -= drift_hex
	end_a.set_terrain(HEX_TERRAIN_EMPTY)
	TEST_ASSERT(!saved_drift, "A drifting storm on [drift_hex.id] was saved with the campaign")
	TEST_ASSERT(pair_saved, "The wormhole [end_a.id] - [end_b.id] is missing from the campaign save")
	TEST_ASSERT_EQUAL(end_terrain, HEX_TERRAIN_ANOMALIES, "A wormhole end is not an anomaly field")
	TEST_ASSERT_EQUAL(end_after, HEX_TERRAIN_ANOMALIES, "A wormhole end disappeared after the ship left")
	TEST_ASSERT(findtext(end_name, "Tunel"), "A wormhole end is not named as a wormhole ([end_name])")
	TEST_ASSERT_EQUAL(end_b.terrain, HEX_TERRAIN_EMPTY, "Clearing one wormhole end left the other one")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

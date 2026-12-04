// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - maszyny produkcyjne mają podwójny magazyn na każdej mapie. Robiło to globalne `base_storage *= 2`
/// w job_changes.dm Shrike'a; po usunięciu mapy magazyn spadłby o połowę.
/datum/unit_test/aquila_lathe_storage

/datum/unit_test/aquila_lathe_storage/Run()
	var/obj/machinery/rnd/production/protolathe/lathe = allocate(/obj/machinery/rnd/production/protolathe)
	TEST_ASSERT(lathe.materials, "Protolathe has no material storage")
	var/expected = 0
	for(var/obj/item/stock_parts/matter_bin/bin in lathe.component_parts)
		expected += bin.rating * 150000
	TEST_ASSERT(expected > 0, "Protolathe has no matter bins")
	TEST_ASSERT(lathe.materials.local_size == expected, "Protolathe storage is [lathe.materials.local_size] instead of [expected] (doubled base storage)")

#undef TEST_ASSERT

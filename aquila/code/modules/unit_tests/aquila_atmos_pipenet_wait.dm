// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - a device that is on but has no pipenet yet (template still loading) must skip atmos processing and queue a rebuild, not runtime on parents[i]
/datum/unit_test/aquila_atmos_pipenet_wait

/datum/unit_test/aquila_atmos_pipenet_wait/Run()
	var/obj/machinery/atmospherics/components/trinary/mixer/airmix/mixer = allocate(/obj/machinery/atmospherics/components/trinary/mixer/airmix, run_loc_floor_bottom_left)
	for(var/i in 1 to mixer.device_type)
		mixer.parents[i] = null
	mixer.rebuilding = FALSE
	SSair.rebuild_queue -= mixer
	TEST_ASSERT(mixer.aq_waiting_for_pipenet(), "A mixer without a pipenet is processed by atmos (process_atmos() would read a null parent)")
	TEST_ASSERT(mixer in SSair.rebuild_queue, "A mixer waiting for its pipenet did not queue a rebuild")

	for(var/i in 1 to mixer.device_type)
		mixer.parents[i] = allocate(/datum/pipeline)
	TEST_ASSERT(!mixer.aq_waiting_for_pipenet(), "A mixer with all pipenets built still skips atmos processing")
	for(var/i in 1 to mixer.device_type)
		mixer.parents[i] = null
	SSair.rebuild_queue -= mixer

#undef TEST_ASSERT

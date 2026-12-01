// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// Records whether atmos could fire while this atom was initialized by a template load
/obj/effect/aq_test_air_pause_probe
	var/air_could_fire = null

/obj/effect/aq_test_air_pause_probe/Initialize(mapload)
	. = ..()
	air_could_fire = SSair.can_fire

/// AQUILA - atmos must not fire while a template initializes its atoms and builds its pipenets (devices that are on started processing with no pipenet yet)
/datum/unit_test/aquila_template_air_pause

/datum/unit_test/aquila_template_air_pause/Run()
	var/turf/probe_turf = run_loc_floor_bottom_left
	var/air_before = SSair.can_fire
	var/loads_before = GLOB.lazy_template_loads
	SSatoms.map_loader_begin()
	var/obj/effect/aq_test_air_pause_probe/probe = new(probe_turf)
	SSatoms.map_loader_stop()
	allocated += probe
	TEST_ASSERT(isnull(probe.air_could_fire), "The probe was initialized outside the template load")

	var/datum/map_template/template = new()
	allocated += template
	template.initTemplateBounds(list(probe_turf.x, probe_turf.y, probe_turf.z, probe_turf.x, probe_turf.y, probe_turf.z))
	TEST_ASSERT(probe.air_could_fire == FALSE, "Atmos could fire while the template was initializing (SSair.can_fire = [probe.air_could_fire])")
	TEST_ASSERT(GLOB.lazy_template_loads == loads_before, "The template load left the atmos pause counter at [GLOB.lazy_template_loads] (was [loads_before])")
	TEST_ASSERT(SSair.can_fire == air_before, "Atmos did not come back after the template load")

/// AQUILA - SSair already queued or paused mid-run is resumed by the Master without checking can_fire; during a template load it must not process the rebuild queue
/datum/unit_test/aquila_template_air_pause_queued

/datum/unit_test/aquila_template_air_pause_queued/Run()
	var/obj/machinery/atmospherics/pipe/simple/pipe = allocate(/obj/machinery/atmospherics/pipe/simple, run_loc_floor_bottom_left)
	var/old_state = SSair.state
	lazy_template_load_started()
	SSair.rebuild_queue += pipe
	SSair.state = SS_RUNNING
	SSair.fire(TRUE)
	var/state_after = SSair.state
	var/still_queued = (pipe in SSair.rebuild_queue)
	SSair.rebuild_queue -= pipe
	SSair.state = old_state
	lazy_template_load_finished()
	TEST_ASSERT(still_queued, "SSair resumed during a template load processed the pipe rebuild queue")
	TEST_ASSERT(state_after == SS_PAUSED, "SSair resumed during a template load did not pause itself (state [state_after])")

#undef TEST_ASSERT

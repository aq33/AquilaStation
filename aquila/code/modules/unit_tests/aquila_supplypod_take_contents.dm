// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - a supply pod created during a template load (mapload) gets the closet timer calling take_contents() without a holder; it must collect into itself instead of runtiming
/datum/unit_test/aquila_supplypod_take_contents

/datum/unit_test/aquila_supplypod_take_contents/Run()
	var/turf/pod_turf = run_loc_floor_bottom_left
	var/obj/structure/closet/supplypod/pod = allocate(/obj/structure/closet/supplypod/centcompod, pod_turf)
	pod.reverseOptionList["Unanchored"] = TRUE
	var/obj/item/toy/crayon/red/item = allocate(/obj/item/toy/crayon/red, pod_turf)
	pod.take_contents()
	TEST_ASSERT(item.loc == pod, "take_contents() without a holder did not put the item lying under the pod into the pod (item is in [item.loc])")

#undef TEST_ASSERT

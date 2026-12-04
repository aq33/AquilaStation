/// AQUILA - regresja: take_contents() kapsuły zaopatrzenia bez holdera (timer z mapload szafki) nie sypie runtime'em
/datum/unit_test/aquila_supplypod_take_contents

/datum/unit_test/aquila_supplypod_take_contents/Run()
	var/obj/structure/closet/supplypod/pod = allocate(/obj/structure/closet/supplypod, run_loc_floor_bottom_left)
	var/runtimes_before = GLOB.total_runtimes
	pod.take_contents()
	if(GLOB.total_runtimes != runtimes_before)
		Fail("take_contents() kapsuły bez holdera dał runtime")

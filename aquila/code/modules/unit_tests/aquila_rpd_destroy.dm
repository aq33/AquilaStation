// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - RPD w samym trybie Niszczenie rozbiera zamontowaną rurę (aquila/code/game/objects/items/rpd_destroy.dm),
/// domyślne RPD (wszystkie tryby, z malowaniem i budową) jej nie rusza, a rury pod wysokim ciśnieniem nie rozbiera wcale
/datum/unit_test/aquila_rpd_destroy

/datum/unit_test/aquila_rpd_destroy/Run()
	var/mob/living/carbon/human/engineer = allocate(/mob/living/carbon/human)
	var/obj/item/pipe_dispenser/rpd = allocate(/obj/item/pipe_dispenser)
	engineer.put_in_active_hand(rpd)
	rpd.destroy_speed = 0
	rpd.paint_speed = 0
	var/turf/pipe_turf = get_step(run_loc_floor_bottom_left, EAST)
	var/obj/machinery/atmospherics/pipe/simple/general/visible/pipe = allocate(/obj/machinery/atmospherics/pipe/simple/general/visible, pipe_turf, TRUE, EAST)
	SSair.setup_template_machinery(list(pipe))
	TEST_ASSERT(pipe.parent, "The test pipe has no pipeline")

	rpd.pre_attack(pipe, engineer)
	TEST_ASSERT(!QDELETED(pipe), "The default RPD (build and paint modes on) took the clicked pipe apart")

	rpd.mode = 4 // DESTROY_MODE (#undef na końcu RPD.dm)
	var/datum/gas_mixture/pipe_air = pipe.return_air() // to samo powietrze, które sprawdza RPD (air_temporary przed siecią)
	var/old_nitrogen = pipe_air.get_moles(GAS_N2)
	var/old_temperature = pipe_air.return_temperature()
	pipe_air.set_temperature(T20C) // pusta rura ma 2,7 K, więc sam gaz nie dałby ciśnienia
	pipe_air.set_moles(GAS_N2, 10 * ONE_ATMOSPHERE * pipe_air.return_volume() / (R_IDEAL_GAS_EQUATION * T20C))
	rpd.pre_attack(pipe, engineer)
	TEST_ASSERT(!QDELETED(pipe), "The RPD took apart a pipe under high pressure ([pipe_air.return_pressure()] kPa)")
	pipe_air.set_moles(GAS_N2, old_nitrogen)
	pipe_air.set_temperature(old_temperature)

	rpd.pre_attack(pipe, engineer)
	TEST_ASSERT(QDELETED(pipe), "The RPD in destroy mode left the clicked pipe")

#undef TEST_ASSERT

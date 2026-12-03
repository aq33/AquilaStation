// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - NAUKA C: każdy nowy program nanitów da się wgrać, przetworzyć i (jeśli ma) odpalić, a każdy ma projekt w techwebie
/datum/unit_test/aquila_nanites_nauka_c

/datum/unit_test/aquila_nanites_nauka_c/Run()
	var/list/program_types = list(
		/datum/nanite_program/armblade,
		/datum/nanite_program/vampire,
		/datum/nanite_program/signaler,
		/datum/nanite_program/sensor/receiver,
		/datum/nanite_program/sensor/blood,
		/datum/nanite_program/sensor/nutrition,
		/datum/nanite_program/sensor/emote,
		/datum/nanite_program/dermal_button/toggle,
		/datum/nanite_program/protocol/pyramid,
		/datum/nanite_program/protocol/hive,
		/datum/nanite_program/protocol/synergy,
		/datum/nanite_program/protocol/unsafe_storage,
		/datum/nanite_program/gravity,
		/datum/nanite_program/nanite_injector,
		/datum/nanite_program/oxygen_rush,
		/datum/nanite_program/slow,
		/datum/nanite_program/conversation_filter,
	)
	var/list/designed = list()
	for(var/datum/design/nanites/design as anything in subtypesof(/datum/design/nanites))
		designed[initial(design.program_type)] = TRUE

	for(var/program_type in program_types)
		TEST_ASSERT(designed[program_type], "[program_type] has no nanite design")
		var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
		var/datum/component/nanites/nanites = host.AddComponent(/datum/component/nanites, 400)
		var/datum/nanite_program/program = new program_type
		TEST_ASSERT_EQUAL(nanites.add_program(null, program), COMPONENT_PROGRAM_INSTALLED, "[program_type] was not installed")
		program.on_process()
		program.on_process()
		if(program.can_trigger)
			program.trigger()
		program.deactivate()
		TEST_ASSERT(!QDELETED(program), "[program_type] deleted itself during a normal run")
		qdel(nanites)
		qdel(host)

	// Ostrze pojawia się w ręce i znika po wyłączeniu
	var/mob/living/carbon/human/bladed = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/blade_nanites = bladed.AddComponent(/datum/component/nanites, 400)
	var/datum/nanite_program/armblade/blade = new
	blade_nanites.add_program(null, blade)
	blade.on_process()
	TEST_ASSERT(istype(bladed.get_active_held_item(), /obj/item/melee/arm_blade/nanite), "Nanite blade did not form in the host's hand")
	blade.deactivate()
	TEST_ASSERT(!bladed.get_active_held_item(), "Nanite blade stayed in hand after deactivation")

	// Odbiornik dostaje sygnał radiowy przez pośrednika SSradio i wysyła swój kod nanitom
	var/mob/living/carbon/human/listener_host = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/listener_nanites = listener_host.AddComponent(/datum/component/nanites, 400)
	var/datum/nanite_program/sensor/receiver/receiver = new
	listener_nanites.add_program(null, receiver)
	receiver.set_extra_setting(NES_SENT_CODE, 42)
	var/datum/nanite_program/armblade/target_program = new
	target_program.activated = FALSE
	listener_nanites.add_program(null, target_program)
	target_program.activation_code = 42
	receiver.on_process()
	TEST_ASSERT(receiver.listener, "Receiver did not register a radio listener")
	var/datum/radio_frequency/frequency = SSradio.return_frequency(FREQ_SIGNALER)
	frequency.post_signal(null, new /datum/signal(list("code" = DEFAULT_SIGNALER_CODE)), RADIO_SIGNALER)
	TEST_ASSERT(target_program.activated, "A remote signaler pulse did not reach the nanite receiver")
	receiver.deactivate()
	TEST_ASSERT(!receiver.listener, "Receiver kept its radio listener after deactivation")

	// Czujnik krwi jako reguła
	var/mob/living/carbon/human/bleeder = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/bleeder_nanites = bleeder.AddComponent(/datum/component/nanites, 400)
	var/datum/nanite_program/sensor/blood/blood_sensor = new
	var/datum/nanite_program/vampire/ruled = new
	bleeder_nanites.add_program(null, ruled)
	var/datum/nanite_rule/blood/rule = blood_sensor.make_rule(ruled)
	rule.threshold = 50
	rule.above = TRUE
	bleeder.blood_volume = BLOOD_VOLUME_NORMAL
	TEST_ASSERT(ruled.check_conditions(), "Blood rule (above 50%) failed at full blood")
	bleeder.blood_volume = BLOOD_VOLUME_NORMAL * 0.3
	TEST_ASSERT(!ruled.check_conditions(), "Blood rule (above 50%) passed at 30% blood")
	qdel(blood_sensor)

	// Dwa protokoły replikacji się wykluczają (S.L.O. w tej samej klasie co piramida, D2)
	var/mob/living/carbon/human/protocol_host = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/protocol_nanites = protocol_host.AddComponent(/datum/component/nanites, 400)
	var/datum/nanite_program/protocol/unsafe_storage/slo = new
	var/datum/nanite_program/protocol/hive/hive = new
	protocol_nanites.add_program(null, slo)
	slo.on_process()
	protocol_nanites.add_program(null, hive)
	TEST_ASSERT_EQUAL(protocol_nanites.max_nanites, 2000, "S.L.O. did not raise the max volume to 2000")
	TEST_ASSERT(!hive.check_conditions(), "Hive protocol ran alongside S.L.O. although both are replication protocols")

	// Czujnik emotek reaguje tylko na świadomą emotkę
	var/mob/living/carbon/human/winker = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/winker_nanites = winker.AddComponent(/datum/component/nanites, 400)
	var/datum/nanite_program/sensor/emote/emote_sensor = new
	winker_nanites.add_program(null, emote_sensor)
	emote_sensor.set_extra_setting(NES_SENT_CODE, 7)
	var/datum/nanite_program/armblade/emote_target = new
	emote_target.activated = FALSE
	winker_nanites.add_program(null, emote_target)
	emote_target.activation_code = 7
	emote_sensor.on_process() // czujnik działa, gdy jego efekt pasywny jest włączony (reguły spełnione)
	winker.emote("wink", intentional = FALSE)
	TEST_ASSERT(!emote_target.activated, "Emote sensor reacted to a forced emote")
	winker.emote("wink", intentional = TRUE)
	TEST_ASSERT(emote_target.activated, "Emote sensor did not react to an intentional wink")

	// Macka: gdy w trakcie wbijania zapas spadł poniżej kosztu, nic nie przechodzi; przy zapasie 200 → 150
	var/mob/living/carbon/human/donor = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/donor_nanites = donor.AddComponent(/datum/component/nanites, 150)
	var/obj/item/nanite_injection_tentacle/tentacle = allocate(/obj/item/nanite_injection_tentacle)
	TEST_ASSERT(!tentacle.transfer_nanites(recipient, donor, donor_nanites, FALSE), "The nanite tentacle transferred nanites it could not pay for")
	TEST_ASSERT(!recipient.GetComponent(/datum/component/nanites), "The recipient got nanites although the donor could not pay 200")
	TEST_ASSERT_EQUAL(donor_nanites.nanite_volume, 150, "A failed nanite transfer still took nanites from the donor")
	donor_nanites.adjust_nanites(null, 250)
	TEST_ASSERT(tentacle.transfer_nanites(recipient, donor, donor_nanites, FALSE), "The nanite tentacle did not transfer with enough nanites")
	var/datum/component/nanites/recipient_nanites = recipient.GetComponent(/datum/component/nanites)
	TEST_ASSERT_EQUAL(recipient_nanites?.nanite_volume, 150, "The recipient did not get 150 nanites")

	// Dwie kopie programu grawitacji dzieliłyby jeden element, więc nowa zastępuje starą (unique)
	var/mob/living/carbon/human/floater = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/datum/component/nanites/floater_nanites = floater.AddComponent(/datum/component/nanites, 400)
	var/datum/nanite_program/gravity/first_gravity = new
	floater_nanites.add_program(null, first_gravity)
	floater_nanites.add_program(null, new /datum/nanite_program/gravity)
	var/gravity_programs = 0
	for(var/datum/nanite_program/gravity/installed in floater_nanites.programs)
		gravity_programs++
	TEST_ASSERT(QDELETED(first_gravity) && gravity_programs == 1, "Two gravity programs ran side by side ([gravity_programs])")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

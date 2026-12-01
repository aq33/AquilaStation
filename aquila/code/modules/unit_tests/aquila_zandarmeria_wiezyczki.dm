// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - Żandarmeria cz. 2, wieżyczki (D18) i ochroniarz z kriokapsuły (C16):
/// wieżyczka wartownicza nie strzela poza łukiem, w łuku strzela dopiero po obrocie lufy, zużywa prawdziwe naboje,
/// a podajnik dopełnia magazyn; program „Sterowanie wieżyczkami” listuje i przełącza wieżyczkę;
/// kriokapsuła budzi jednego Żandarma z kartą, kontem i rekordem, druga aktywacja nic nie robi.
/datum/unit_test/aquila_zandarmeria_wiezyczki
	var/list/guard_names = list()
	var/datum/bank_account/guard_account

/datum/unit_test/aquila_zandarmeria_wiezyczki/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/turret_turf = locate(origin.x + 2, origin.y + 2, origin.z)
	var/turf/north_turf = locate(origin.x + 2, origin.y + 4, origin.z)
	var/turf/south_turf = origin

	// ===== łuk ostrzału i obrót =====
	var/obj/machinery/porta_turret/aq_sentry/turret = allocate(/obj/machinery/porta_turret/aq_sentry, turret_turf)
	turret.setDir(NORTH)
	turret.aq_set_facing(NORTH)
	turret.setup(new /obj/item/gun/ballistic/automatic/wt550(turret))
	var/obj/item/gun/ballistic/gun = turret.stored_gun
	TEST_ASSERT(istype(gun) && gun.magazine, "The sentry did not take the WT-550 with its magazine")
	var/full_magazine = length(gun.magazine.stored_ammo)
	turret.use_power = NO_POWER_USE
	turret.machine_stat = NONE
	turret.raised = TRUE // bez animacji wysuwania (popUp śpi)
	turret.always_up = TRUE // bez animacji chowania przy wyłączaniu
	turret.mode = TURRET_LETHAL
	turret.stun_all = TRUE // człowiek bez karty to cel
	turret.aq_turn_rate = 45
	turret.aq_bearing = 90 // lufa na wschód, na granicy łuku północnego

	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, south_turf)
	turret.process(1)
	TEST_ASSERT(!turret.last_fired, "The sentry fired at a target behind it, outside its 180° arc")
	TEST_ASSERT_EQUAL(length(gun.magazine.stored_ammo), full_magazine, "A round was used without a shot")

	victim.forceMove(north_turf)
	turret.process(1)
	TEST_ASSERT(!turret.last_fired, "The sentry fired before its barrel turned to the target")
	TEST_ASSERT_EQUAL(turret.aq_bearing, 45, "The barrel did not turn by 45° in one second")
	turret.process(1)
	TEST_ASSERT(turret.last_fired, "The sentry did not fire once its barrel faced the target")
	TEST_ASSERT_EQUAL(length(gun.magazine.stored_ammo), full_magazine - 1, "The shot did not use a round from the magazine")
	var/obj/item/ammo_casing/spent = locate() in turret_turf
	TEST_ASSERT(spent && !spent.BB, "The sentry did not eject a spent casing")
	TEST_ASSERT_EQUAL(length(turret.aq_shot_log), 1, "The shot was not written to the turret log")

	// ===== podajnik amunicji =====
	for(var/i in 1 to 4)
		qdel(gun.magazine.get_round())
	var/obj/item/aq_turret_ammo_feeder/feeder = new(turret)
	for(var/i in 1 to 5)
		TEST_ASSERT(feeder.aq_store_round(new /obj/item/ammo_casing/c46x30mm(feeder)), "The feeder refused a 4.6x30mm round")
	TEST_ASSERT(!feeder.aq_store_round(new /obj/item/ammo_casing/c38(feeder)), "The feeder took a round of another caliber")
	turret.aq_install_feeder(feeder)
	turret.process(1) // strzał jeszcze w odstępie, więc tylko przeładowanie
	TEST_ASSERT_EQUAL(length(gun.magazine.stored_ammo), full_magazine - 3, "The feeder did not reload two rounds into the magazine")
	TEST_ASSERT_EQUAL(length(feeder.stored_ammo), 3, "The feeder did not give up its rounds")

	// ===== program „Sterowanie wieżyczkami” =====
	var/obj/item/modular_computer/tablet/tablet = allocate(/obj/item/modular_computer/tablet, turret_turf)
	var/datum/computer_file/program/aq_turret_control/program = new(tablet)
	var/list/data = program.ui_data(null)
	var/list/entry
	for(var/list/candidate_entry as anything in data["turrets"])
		if(candidate_entry["ref"] == REF(turret))
			entry = candidate_entry
	TEST_ASSERT(entry, "The program does not list the sentry")
	TEST_ASSERT_EQUAL(entry["area"], get_area_name(turret, TRUE), "The sentry is listed in the wrong area")
	TEST_ASSERT(entry["on"] && entry["lethal"], "The program shows the wrong turret state")
	TEST_ASSERT_EQUAL(entry["ammo"], full_magazine - 3, "The program shows the wrong magazine count")
	TEST_ASSERT_EQUAL(length(entry["log"]), 1, "The program does not show the shot log")
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human, turret_turf)
	var/datum/tgui/fake_ui = new(operator, program, "NtosTurretControl")
	fake_ui.status = UI_INTERACTIVE
	program.ui_act("power", list("ref" = REF(turret)), fake_ui, GLOB.default_state)
	TEST_ASSERT(!turret.on, "The program did not turn the sentry off")
	program.ui_act("mode", list("ref" = REF(turret)), fake_ui, GLOB.default_state)
	TEST_ASSERT_EQUAL(turret.mode, TURRET_STUN, "The program did not switch the sentry to stun")
	program.ui_act("target", list("ref" = REF(turret), "flag" = "stun_all"), fake_ui, GLOB.default_state)
	TEST_ASSERT(!turret.stun_all, "The program did not change the targeting setting")
	program.ui_act("target", list("ref" = REF(turret), "flag" = "on"), fake_ui, GLOB.default_state)
	TEST_ASSERT(!turret.on, "The program let a forbidden variable be changed")
	qdel(fake_ui)
	qdel(program)

	// ===== kriokapsuła ochroniarza =====
	var/obj/structure/aq_hired_cryopod/pod = allocate(/obj/structure/aq_hired_cryopod, origin)
	var/mob/dead/observer/candidate = allocate(/mob/dead/observer, origin)
	var/mob/living/carbon/human/guard = pod.spawn_guard(candidate)
	TEST_ASSERT(istype(guard), "The cryopod did not wake a guard")
	allocated += guard
	guard_names += guard.real_name
	TEST_ASSERT_EQUAL(guard.mind?.assigned_role, JOB_NAME_SECURITYOFFICER, "The guard has the wrong job")
	var/obj/item/card/id/card = guard.get_idcard()
	TEST_ASSERT(card && (ACCESS_SECURITY in card.GetAccess()), "The guard has no ID card with security access")
	for(var/datum/bank_account/account as anything in SSeconomy.bank_accounts)
		if(account.account_id == guard.account_id)
			guard_account = account
	TEST_ASSERT(guard.account_id && guard_account, "The guard has no bank account")
	TEST_ASSERT(find_record("name", guard.real_name, GLOB.data_core.general), "The guard is not in the crew manifest")
	TEST_ASSERT(isnull(pod.spawn_guard(candidate)), "An empty cryopod woke a second guard")
	var/humans = 0
	for(var/mob/living/carbon/human/human in origin)
		humans++
	TEST_ASSERT_EQUAL(humans, 1, "The cryopod made more than one guard")

	// ===== oferta White Rapids =====
	var/datum/trader_item/aq_hired_guard/offer = new
	TEST_ASSERT_EQUAL(offer.price, 4000, "The hired guard has the wrong price")
	TEST_ASSERT_EQUAL(offer.unlock_path, /obj/structure/aq_hired_cryopod, "The hired guard offer does not send the cryopod")
	qdel(offer)

	// ===== wieżyczka ze zbrojowni: luźna i wyłączona, przykręcona patrzy tam, gdzie przykręcający =====
	var/turf/armory_turf = locate(origin.x + 4, origin.y + 2, origin.z)
	var/obj/machinery/porta_turret/aq_sentry/loaded/armory/armory_turret = allocate(/obj/machinery/porta_turret/aq_sentry/loaded/armory, armory_turf)
	TEST_ASSERT(!armory_turret.anchored && !armory_turret.on, "The armory sentry is not loose and off")
	TEST_ASSERT(isnull(armory_turret.cover), "The loose armory sentry spawned a cover")
	TEST_ASSERT(!armory_turret.invisibility, "The loose armory sentry is invisible without its cover")
	TEST_ASSERT(istype(armory_turret.stored_gun, /obj/item/gun/ballistic/automatic/wt550), "The armory sentry has no WT-550")
	TEST_ASSERT_EQUAL(length(armory_turret.aq_feeder?.stored_ammo), 40, "The armory sentry has no full ammo feeder")
	TEST_ASSERT(ACCESS_ARMORY in armory_turret.req_access, "The armory sentry controls are not locked to armory access")
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench, armory_turf)
	operator.forceMove(armory_turf)
	operator.setDir(EAST)
	armory_turret.attackby(wrench, operator)
	TEST_ASSERT(armory_turret.anchored, "The wrench did not anchor the armory sentry")
	TEST_ASSERT_EQUAL(armory_turret.aq_facing, 90, "The anchored armory sentry does not face where its installer looks")
	TEST_ASSERT(armory_turret.cover, "The anchored armory sentry got no cover")

/datum/unit_test/aquila_zandarmeria_wiezyczki/Destroy()
	for(var/name in guard_names)
		for(var/list/record_list in list(GLOB.data_core.general, GLOB.data_core.medical, GLOB.data_core.security, GLOB.data_core.locked))
			for(var/datum/data/record/record as anything in record_list.Copy())
				if(record.fields["name"] == name)
					record_list -= record
	QDEL_NULL(guard_account)
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

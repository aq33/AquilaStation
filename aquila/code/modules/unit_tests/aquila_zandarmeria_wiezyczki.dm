// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - Żandarmeria cz. 2, wieżyczka ST-580 (D18) i ochroniarz z kriokapsuły (C16):
/// ST-580 rozstawia się z przedmiotu z amunicją, w trybie sektora nie strzela za siebie, w trybie dookólnym się obraca,
/// każdy pocisk zużywa nabój, nie celuje w Żandarmów (IFF), przewraca się od mocnego trafienia i alarmuje Żandarmerię,
/// przeładowuje się skrzynką i składa z powrotem; program „Sterowanie wieżyczkami” listuje i przełącza wieżyczkę;
/// kriokapsuła budzi jednego Żandarma z kartą, kontem i rekordem, druga aktywacja nic nie robi.
/datum/unit_test/aquila_zandarmeria_wiezyczki
	var/list/guard_names = list()
	var/datum/bank_account/guard_account
	var/list/announcements = list()

/datum/unit_test/aquila_zandarmeria_wiezyczki/proc/on_announce(datum/source, message, list/channels)
	SIGNAL_HANDLER
	announcements += message

/datum/unit_test/aquila_zandarmeria_wiezyczki/Run()
	RegisterSignal(SSdcs, COMSIG_GLOB_AQ_SECURITY_ANNOUNCE, PROC_REF(on_announce))
	var/turf/origin = run_loc_floor_bottom_left
	var/turf/turret_turf = locate(origin.x + 2, origin.y + 2, origin.z)
	var/turf/north_turf = locate(origin.x + 2, origin.y + 4, origin.z)
	var/turf/south_turf = locate(origin.x + 2, origin.y, origin.z)

	// ===== rozstawienie z przedmiotu =====
	var/obj/item/aq_st580/folded = allocate(/obj/item/aq_st580, turret_turf)
	folded.aq_rounds = 50
	var/obj/machinery/porta_turret/aq_st580/turret = folded.aq_deploy(turret_turf, NORTH)
	allocated += turret
	TEST_ASSERT(istype(turret) && QDELETED(folded), "The folded ST-580 did not turn into a turret")
	TEST_ASSERT_EQUAL(turret.dir, NORTH, "The turret does not face where it was deployed")
	TEST_ASSERT_EQUAL(turret.aq_rounds, 50, "The turret lost the rounds of the folded item")
	TEST_ASSERT(turret.on && turret.raised && turret.mode == TURRET_LETHAL, "The deployed turret is not ready to fire")
	turret.stun_all = TRUE // człowiek bez karty to cel

	// ===== sektor: za sobą nie strzela, przed sobą strzela i zużywa nabój =====
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, south_turf)
	turret.process(1)
	TEST_ASSERT(!turret.last_fired, "The ST-580 fired at a target behind it in sector mode")
	TEST_ASSERT_EQUAL(turret.aq_rounds, 50, "A round was used without a shot")
	victim.forceMove(north_turf)
	turret.process(1)
	TEST_ASSERT(turret.last_fired, "The ST-580 did not fire at a target in its sector")
	TEST_ASSERT_EQUAL(turret.aq_rounds, 49, "The first round of the burst was not used")
	TEST_ASSERT_EQUAL(turret.dir, NORTH, "The ST-580 turned in sector mode")
	TEST_ASSERT_EQUAL(length(turret.aq_shot_log), 1, "The shot was not written to the turret log")
	TEST_ASSERT(length(announcements) == 1 && findtext(announcements[1], "otwiera ogień"), "Security was not told the turret opened fire")

	// ===== tryb dookólny: krótszy zasięg i obrót do celu =====
	victim.forceMove(south_turf)
	var/datum/weakref/victim_ref = WEAKREF(victim)
	TEST_ASSERT(!turret.aq_fire_round(victim_ref), "The ST-580 fired behind itself in sector mode")
	turret.aq_set_radial(TRUE)
	TEST_ASSERT_EQUAL(turret.scan_range, 5, "Radial mode did not shorten the range")
	TEST_ASSERT(turret.aq_fire_round(victim_ref), "The ST-580 did not fire behind itself in radial mode")
	TEST_ASSERT_EQUAL(turret.dir, SOUTH, "The ST-580 did not turn to its target in radial mode")
	TEST_ASSERT_EQUAL(turret.aq_rounds, 48, "The radial shot did not use a round")
	victim.forceMove(north_turf) // kafelek kriokapsuły ma zostać pusty

	// ===== IFF: Żandarm nie jest celem i pociski przez niego przelatują =====
	var/mob/living/carbon/human/friend = allocate(/mob/living/carbon/human, north_turf)
	var/obj/item/card/id/friend_card = allocate(/obj/item/card/id, north_turf)
	friend_card.access = list(ACCESS_SECURITY)
	friend.put_in_active_hand(friend_card)
	TEST_ASSERT_EQUAL(turret.assess_perp(friend), 0, "The ST-580 treats a security officer as a threat")
	var/obj/item/projectile/bullet/aq_st580/bullet = allocate(/obj/item/projectile/bullet/aq_st580, north_turf)
	bullet.firer = turret
	bullet.original = victim
	TEST_ASSERT(!bullet.can_hit_target(friend, FALSE, TRUE), "An ST-580 round hit a security officer on its way")
	TEST_ASSERT(bullet.can_hit_target(victim, TRUE, TRUE), "An ST-580 round cannot hit its target")

	// ===== przeładowanie skrzynką =====
	var/obj/item/aq_st580_ammo/box = allocate(/obj/item/aq_st580_ammo, turret_turf)
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human, turret_turf)
	turret.attackby(box, operator)
	TEST_ASSERT_EQUAL(turret.aq_rounds, 300, "The ammo box did not fill the drum")
	TEST_ASSERT_EQUAL(box.aq_rounds, 48, "The ammo box gave the wrong number of rounds")

	// ===== przewrócenie mocnym trafieniem =====
	turret.take_damage(50, BRUTE, "bullet")
	TEST_ASSERT(turret.aq_knocked_down && !turret.density, "A heavy hit did not knock the ST-580 over")
	TEST_ASSERT(findtext(announcements[length(announcements)], "przewrócona"), "Security was not told the turret was knocked over")
	TEST_ASSERT(!turret.aq_fire_round(victim_ref), "A knocked over ST-580 still fires")
	turret.aq_stand_up()
	TEST_ASSERT(!turret.aq_knocked_down && turret.density, "The ST-580 could not be set upright")

	// ===== program „Sterowanie wieżyczkami” =====
	var/obj/item/modular_computer/tablet/pda/tablet = allocate(/obj/item/modular_computer/tablet/pda, turret_turf)
	var/obj/item/card/id/sec_card = allocate(/obj/item/card/id, turret_turf)
	sec_card.access = list(ACCESS_SECURITY)
	var/obj/item/computer_hardware/card_slot/card_slot = tablet.all_components[MC_CARD]
	TEST_ASSERT(card_slot?.try_insert(sec_card), "The security card did not go into the tablet")
	var/datum/computer_file/program/aq_turret_control/program = new(tablet)
	var/list/data = program.ui_data(null)
	var/list/entry
	for(var/list/candidate_entry as anything in data["turrets"])
		if(candidate_entry["ref"] == REF(turret))
			entry = candidate_entry
	TEST_ASSERT(entry, "The program does not list the ST-580")
	TEST_ASSERT_EQUAL(entry["area"], get_area_name(turret, TRUE), "The ST-580 is listed in the wrong area")
	TEST_ASSERT(entry["on"] && entry["lethal"] && entry["st580"] && entry["radial"], "The program shows the wrong turret state")
	TEST_ASSERT_EQUAL(entry["ammo"], 300, "The program shows the wrong drum count")
	TEST_ASSERT_EQUAL(entry["ammo_max"], 300, "The program shows the wrong drum size")
	var/datum/tgui/fake_ui = new(operator, program, "NtosTurretControl")
	fake_ui.status = UI_INTERACTIVE
	program.ui_act("mode", list("ref" = REF(turret)), fake_ui, GLOB.default_state)
	TEST_ASSERT_EQUAL(turret.mode, TURRET_LETHAL, "The program switched the ST-580 to stun")
	program.ui_act("radial", list("ref" = REF(turret)), fake_ui, GLOB.default_state)
	TEST_ASSERT(!turret.aq_radial && turret.scan_range == 7, "The program did not switch the ST-580 back to sector mode")
	program.ui_act("target", list("ref" = REF(turret), "flag" = "stun_all"), fake_ui, GLOB.default_state)
	TEST_ASSERT(!turret.stun_all, "The program did not change the targeting setting")
	program.ui_act("target", list("ref" = REF(turret), "flag" = "on"), fake_ui, GLOB.default_state)
	TEST_ASSERT(turret.on, "The program let a forbidden variable be changed")
	// Wieżyczka pod panelem z dostępem do uploadu SI (rdzeń SI): sama karta Żandarmerii nią nie steruje
	var/obj/machinery/turretid/ai_panel = allocate(/obj/machinery/turretid, turret_turf)
	turret.cp = ai_panel
	program.ui_act("power", list("ref" = REF(turret)), fake_ui, GLOB.default_state)
	TEST_ASSERT(turret.on, "A security card turned off a turret behind an AI upload panel")
	turret.cp = null
	program.ui_act("power", list("ref" = REF(turret)), fake_ui, GLOB.default_state)
	TEST_ASSERT(!turret.on, "The program did not turn the ST-580 off")
	qdel(fake_ui)
	qdel(program)

	// ===== złożenie i skrzynia ze zbrojowni =====
	turret.aq_rounds = 120
	turret.obj_integrity = 50
	var/obj/item/aq_st580/refolded = turret.aq_fold()
	allocated += refolded
	TEST_ASSERT(QDELETED(turret) && istype(refolded), "The ST-580 did not fold into an item")
	TEST_ASSERT_EQUAL(refolded.aq_rounds, 120, "The folded ST-580 lost its rounds")
	// Regresja z review: złożenie nie naprawia uszkodzeń
	var/obj/machinery/porta_turret/aq_st580/redeployed = refolded.aq_deploy(run_loc_floor_top_right, NORTH)
	allocated += redeployed
	TEST_ASSERT_EQUAL(redeployed.obj_integrity, 50, "Folding and redeploying repaired the ST-580")
	var/obj/item/storage/aq_st580_case/case = allocate(/obj/item/storage/aq_st580_case, origin)
	var/turrets_in_case = 0
	var/boxes_in_case = 0
	for(var/obj/item/content as anything in case.contents)
		if(istype(content, /obj/item/aq_st580))
			turrets_in_case++
		else if(istype(content, /obj/item/aq_st580_ammo))
			boxes_in_case++
	TEST_ASSERT(turrets_in_case == 1 && boxes_in_case == 2, "The ST-580 case does not hold a turret and two ammo boxes")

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

/datum/unit_test/aquila_zandarmeria_wiezyczki/Destroy()
	UnregisterSignal(SSdcs, COMSIG_GLOB_AQ_SECURITY_ANNOUNCE)
	for(var/name in guard_names)
		for(var/list/record_list in list(GLOB.data_core.general, GLOB.data_core.medical, GLOB.data_core.security, GLOB.data_core.locked))
			for(var/datum/data/record/record as anything in record_list.Copy())
				if(record.fields["name"] == name)
					record_list -= record
	QDEL_NULL(guard_account)
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

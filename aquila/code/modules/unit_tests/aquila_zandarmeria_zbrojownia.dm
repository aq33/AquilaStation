// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return "Assertion failed: [reason || "No reason"]" }

/// AQUILA - Żandarmeria cz. 2, zbrojownia: autoryzacja na dwie karty (G18), spis zbrojowni (F34), rejestr broni (G20)
/datum/unit_test/aquila_zandarmeria_zbrojownia

/datum/unit_test/aquila_zandarmeria_zbrojownia/Run()
	var/turf/armory_turf = run_loc_floor_bottom_left
	var/area/old_area = armory_turf.loc
	var/area/armory = GLOB.areas_by_type[/area/ai_monitored/security/armory]
	if(!armory)
		armory = new /area/ai_monitored/security/armory
	armory.contents += armory_turf
	armory_turf.change_area(old_area, armory)
	GLOB.aq_armory_authorized = FALSE
	// Testy stoją na zarezerwowanym poziomie, a zbrojownia działa tylko na okręcie gracza: na czas testu poziom udaje okręt
	var/datum/space_level/level = SSmapping.get_level(armory_turf.z)
	var/was_station = level.traits[ZTRAIT_STATION]
	level.traits[ZTRAIT_STATION] = TRUE

	var/fail = check_armory_auth(armory_turf)
	if(!fail)
		fail = check_manifest_and_registry(armory_turf)

	GLOB.aq_armory_authorized = FALSE
	if(was_station)
		level.traits[ZTRAIT_STATION] = was_station
	else
		level.traits -= ZTRAIT_STATION
	old_area.contents += armory_turf
	armory_turf.change_area(armory, old_area)
	if(fail)
		Fail(fail)

/// Szafka ACCESS_ARMORY w zbrojowni: karta ochrony przed autoryzacją, po niej, po odwołaniu i poza zbrojownią; keycard na dwie karty
/datum/unit_test/aquila_zandarmeria_zbrojownia/proc/check_armory_auth(turf/armory_turf)
	var/turf/outside_turf = locate(armory_turf.x + 1, armory_turf.y + 1, armory_turf.z)
	TEST_ASSERT(!aq_is_station_armory(outside_turf), "the neighbouring floor already counts as the armory")

	var/obj/structure/closet/secure_closet/locker = allocate(/obj/structure/closet/secure_closet, armory_turf)
	locker.req_access = list(ACCESS_ARMORY)
	var/obj/structure/closet/secure_closet/outside_locker = allocate(/obj/structure/closet/secure_closet, outside_turf)
	outside_locker.req_access = list(ACCESS_ARMORY)

	var/mob/living/carbon/human/officer = allocate(/mob/living/carbon/human, armory_turf)
	var/obj/item/card/id/officer_card = allocate(/obj/item/card/id, armory_turf)
	officer_card.access = list(ACCESS_SECURITY, ACCESS_KEYCARD_AUTH)
	officer.put_in_active_hand(officer_card)
	var/mob/living/carbon/human/head = allocate(/mob/living/carbon/human, armory_turf)
	var/obj/item/card/id/head_card = allocate(/obj/item/card/id, armory_turf)
	head_card.access = list(ACCESS_HEADS, ACCESS_KEYCARD_AUTH)
	head.put_in_active_hand(head_card)

	TEST_ASSERT(!locker.allowed(officer), "a security card opens the armory locker before the authorization")

	var/obj/machinery/keycard_auth/first = allocate(/obj/machinery/keycard_auth, locate(armory_turf.x + 1, armory_turf.y, armory_turf.z))
	var/obj/machinery/keycard_auth/second = allocate(/obj/machinery/keycard_auth, locate(armory_turf.x, armory_turf.y + 1, armory_turf.z))
	var/datum/tgui/first_ui = new(head, first, "KeycardAuth")
	var/datum/tgui/head_ui = new(head, second, "KeycardAuth")
	var/datum/tgui/officer_ui = new(officer, second, "KeycardAuth")

	// Karta ochrony nie rozpoczyna autoryzacji
	usr = officer
	var/officer_started = first.ui_act("armory_auth", list(), first_ui)
	// Karta dowództwa rozpoczyna, ta sama karta na drugim urządzeniu nie potwierdza
	usr = head
	var/head_started = first.ui_act("armory_auth", list(), first_ui)
	second.ui_act("auth_swipe", list(), head_ui)
	var/same_card_authorized = GLOB.aq_armory_authorized
	// Druga, inna karta potwierdza
	usr = officer
	second.ui_act("auth_swipe", list(), officer_ui)
	usr = null
	qdel(first_ui)
	qdel(head_ui)
	qdel(officer_ui)
	TEST_ASSERT(!officer_started, "a plain security card started the armory authorization")
	TEST_ASSERT(head_started, "a command card could not start the armory authorization")
	TEST_ASSERT(!same_card_authorized, "the same card swiped twice authorized the armory")
	TEST_ASSERT(GLOB.aq_armory_authorized, "two different cards did not authorize the armory")
	// Regresja z review: drugie potwierdzenie tego samego żądania (trzecie urządzenie w oknie 2 s) nie przełącza stanu
	GLOB.aq_armory_authorized_at -= 5 MINUTES
	first.trigger_event(officer)
	TEST_ASSERT(GLOB.aq_armory_authorized, "a second confirmation of the same request revoked the armory authorization")
	TEST_ASSERT(first.aq_armory_request_used, "the confirmed armory request was not marked as used")
	GLOB.aq_armory_authorized_at += 5 MINUTES

	TEST_ASSERT(locker.allowed(officer), "a security card does not open the armory locker after the authorization")
	TEST_ASSERT(!outside_locker.allowed(officer), "the authorization opened an armory-access locker outside the armory")
	var/datum/space_level/level = SSmapping.get_level(armory_turf.z)
	level.traits -= ZTRAIT_STATION
	var/opens_off_ship = locker.allowed(officer)
	level.traits[ZTRAIT_STATION] = TRUE
	TEST_ASSERT(!opens_off_ship, "the authorization opened an armory outside the player ship")

	TEST_ASSERT(!aq_set_armory_authorization(FALSE), "the authorization was revoked before 5 minutes")
	TEST_ASSERT(GLOB.aq_armory_authorized, "an early revoke cleared the authorization")
	GLOB.aq_armory_authorized_at -= 5 MINUTES
	TEST_ASSERT(aq_set_armory_authorization(FALSE), "the authorization could not be revoked after 5 minutes")
	TEST_ASSERT(!locker.allowed(officer), "a security card still opens the armory locker after the revoke")

/// Spis zbrojowni z numerem i brakami, rejestr po wyposażeniu Żandarma, spiłowanie numeru
/datum/unit_test/aquila_zandarmeria_zbrojownia/proc/check_manifest_and_registry(turf/armory_turf)
	var/obj/structure/closet/crate = allocate(/obj/structure/closet, armory_turf)
	var/obj/item/gun/ballistic/automatic/pistol/glock/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol/glock, crate)
	var/obj/item/gun/energy/disabler/disabler = allocate(/obj/item/gun/energy/disabler, crate)
	TEST_ASSERT(pistol.serial_number, "a pistol has no serial number")
	TEST_ASSERT(disabler.serial_number, "an energy gun has no serial number")

	var/list/manifest = aq_armory_manifest_scan(list(crate))
	var/manifest_text = aq_armory_manifest_text(manifest, "12:00:00")
	TEST_ASSERT(findtext(manifest_text, pistol.serial_number), "the armory manifest does not list the pistol serial number")
	TEST_ASSERT(findtext(manifest_text, disabler.serial_number), "the armory manifest does not list the energy gun serial number")
	pistol.forceMove(armory_turf)
	var/list/missing = aq_armory_missing(manifest, aq_armory_manifest_scan(list(crate)))
	TEST_ASSERT(length(missing) == 1, "expected exactly one missing armory item, got [length(missing)]")
	var/list/missing_entry = missing[1]
	TEST_ASSERT(missing_entry["serial"] == pistol.serial_number, "the missing armory item is not the taken pistol")

	var/mob/living/carbon/human/officer = allocate(/mob/living/carbon/human, armory_turf)
	officer.equipOutfit(/datum/outfit/job/security)
	var/obj/item/gun/issued
	for(var/obj/item/gun/gun in officer.GetAllContents())
		if(gun.serial_number)
			issued = gun
			break
	TEST_ASSERT(issued, "the military police outfit has no gun with a serial number")
	var/list/entry = GLOB.aq_gun_registry[issued.serial_number]
	TEST_ASSERT(entry, "the issued gun is not in the gun registry")
	TEST_ASSERT(entry["owner"] == officer.real_name, "the gun is registered to [entry["owner"]], not [officer.real_name]")
	TEST_ASSERT(issued.aq_registered_owner() == officer.real_name, "the gun does not report its registered owner")

	var/obj/item/screwdriver/screwdriver = allocate(/obj/item/screwdriver, armory_turf)
	screwdriver.toolspeed = 0
	officer.put_in_active_hand(screwdriver)
	issued.screwdriver_act_secondary(officer, screwdriver)
	TEST_ASSERT(issued.serial_filed, "the screwdriver did not file off the serial number")
	TEST_ASSERT(!issued.aq_registered_owner(), "a gun with a filed serial number still reports its owner")

#undef TEST_ASSERT


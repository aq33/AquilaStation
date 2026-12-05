// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_NULL(a, message) if (!isnull(a)) { return Fail("Assertion failed: [message || "No message"]. Expected null, got [a]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"]. Expected [b], got [a]") }

/// AQUILA - Żandarmeria cz. 2, grupa „obroże”:
/// maszyna przyjęcia zatrzymanego (aquila/code/game/machinery/intake_processor.dm) i obroże więzienne
/// (aquila/code/modules/clothing/neck/prisoner_collar.dm): blokada mocy, porażenie z odstępem, detonacja tylko zatrzaśniętej.
/datum/unit_test/aquila_zandarmeria_obroze
	var/prisoner_name

/datum/unit_test/aquila_zandarmeria_obroze/Destroy()
	if(prisoner_name)
		for(var/list/record_list in list(GLOB.data_core.general, GLOB.data_core.medical, GLOB.data_core.security, GLOB.data_core.locked))
			for(var/datum/data/record/record as anything in record_list.Copy())
				if(record.fields["name"] == prisoner_name)
					record_list -= record
					qdel(record)
	return ..()

/datum/unit_test/aquila_zandarmeria_obroze/Run()
	// --- Przyjęcie zatrzymanego: osoba spoza kartoteki
	var/obj/machinery/gulag_item_reclaimer/reclaimer = allocate(/obj/machinery/gulag_item_reclaimer, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/obj/machinery/gulag_teleporter/intake/intake = allocate(/obj/machinery/gulag_teleporter/intake)
	TEST_ASSERT_EQUAL(intake.linked_reclaimer, reclaimer, "Maszyna przyjęcia nie znalazła pobliskiej stacji odbioru rzeczy")
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human)
	prisoner_name = "Testowy Zatrzymany [rand(1000, 9999)]"
	prisoner.real_name = prisoner_name
	prisoner.name = prisoner_name
	prisoner.mind_initialize()
	var/obj/item/storage/backpack/backpack = new(prisoner)
	TEST_ASSERT(prisoner.equip_to_slot_if_possible(backpack, ITEM_SLOT_BACK), "Nie udało się założyć plecaka")
	TEST_ASSERT(!find_record("name", prisoner_name, GLOB.data_core.security), "Zatrzymany miał rekord przed przyjęciem")

	// bez karty: przyjęcie przerwane, nic nie zdjęte
	intake.open_machine()
	intake.close_machine(prisoner)
	TEST_ASSERT_EQUAL(prisoner.back, backpack, "Maszyna bez karty rozebrała zatrzymanego")
	intake.open_machine()

	var/obj/item/card/id/prisoner/card = new(null, 300, "Test", prisoner_name)
	intake.inserted_id = card
	intake.close_machine(prisoner)
	TEST_ASSERT(istype(prisoner.w_uniform, /obj/item/clothing/under/rank/prisoner), "Zatrzymany nie dostał stroju więziennego")
	TEST_ASSERT(istype(prisoner.shoes, /obj/item/clothing/shoes/sneakers/orange), "Zatrzymany nie dostał pomarańczowych butów")
	TEST_ASSERT_EQUAL(prisoner.wear_id, card, "Karta więźnia nie trafiła do slotu ID")
	TEST_ASSERT(backpack.loc == reclaimer && (backpack in reclaimer.stored_items[prisoner]), "Plecak nie trafił do stacji odbioru rzeczy")
	var/datum/data/record/record = find_record("name", prisoner_name, GLOB.data_core.security)
	TEST_ASSERT(record, "Maszyna nie założyła rekordu osobie spoza kartoteki")
	TEST_ASSERT(find_record("name", prisoner_name, GLOB.data_core.general), "Brak rekordu ogólnego po przyjęciu")
	TEST_ASSERT_EQUAL(record.fields["criminal"], "Incarcerated", "Status w kartotece po przyjęciu")
	TEST_ASSERT(prisoner.IsParalyzed(), "Zatrzymany nie został ogłuszony")
	TEST_ASSERT(prisoner.handcuffed, "Zatrzymany nie dostał opasek")
	TEST_ASSERT(intake.state_open && !intake.occupant, "Maszyna nie otworzyła się po przyjęciu")
	TEST_ASSERT(isnull(intake.inserted_id), "Karta została w maszynie")

	// --- Obroża antymagiczna: blokuje rzucanie, nie chroni przed magią
	var/mob/living/carbon/human/mage = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/neck/aq_prisoner_collar/antimagic/antimagic = allocate(/obj/item/clothing/neck/aq_prisoner_collar/antimagic)
	TEST_ASSERT(mage.equip_to_slot_if_possible(antimagic, ITEM_SLOT_NECK), "Nie udało się założyć obroży antymagicznej")
	TEST_ASSERT(antimagic.locked && HAS_TRAIT(antimagic, TRAIT_NODROP), "Obroża nie zatrzasnęła się po założeniu")
	TEST_ASSERT_EQUAL(mage.anti_magic_check(TRUE, FALSE, FALSE, TRUE), antimagic, "Obroża nie blokuje starych zaklęć")
	TEST_ASSERT_NULL(mage.anti_magic_check(TRUE, FALSE, FALSE, FALSE), "Obroża chroni przed cudzą magią")
	TEST_ASSERT(SEND_SIGNAL(mage, COMSIG_MOB_BEFORE_SPELL_CAST, null, mage) & SPELL_CANCEL_CAST, "Obroża nie blokuje nowych zaklęć")
	TEST_ASSERT(mage.occult_muted(), "Obroża nie blokuje mocy kultu krwi")
	// zaklęcie krwi z dłoni (ogłuszenie) nie idzie przez akcję kultu, więc obroża blokuje je osobno
	mage.mind_initialize()
	var/datum/antagonist/cult/cult_datum = new
	cult_datum.ignore_implant = TRUE
	mage.mind.add_antag_datum(cult_datum)
	var/datum/action/innate/cult/blood_spell/stun/stun_spell = new
	var/obj/item/melee/blood_magic/stun/stun_hand = allocate(/obj/item/melee/blood_magic/stun, null, stun_spell)
	var/mob/living/carbon/human/stun_target = allocate(/mob/living/carbon/human)
	TEST_ASSERT(!stun_hand.pre_attack(stun_target, mage), "Obroża nie blokuje zaklęcia krwi z dłoni")
	QDEL_NULL(stun_hand)
	qdel(stun_spell)
	mage.mind.remove_antag_datum(/datum/antagonist/cult)
	var/datum/action/vampire/vampire_power = new
	vampire_power.Grant(mage)
	TEST_ASSERT(!vampire_power.can_use(), "Obroża nie blokuje mocy wampira")
	// odblokowanie z konsoli i zdjęcie: moce wracają
	TEST_ASSERT(antimagic.remote_act("collar_lock", mage), "Odblokowanie obroży nie zadziałało")
	TEST_ASSERT(!antimagic.locked && !HAS_TRAIT(antimagic, TRAIT_NODROP), "Obroża po odblokowaniu dalej trzyma")
	TEST_ASSERT(mage.dropItemToGround(antimagic), "Nie da się zdjąć odblokowanej obroży")
	TEST_ASSERT(isnull(antimagic.wearer), "Zdjęta obroża dalej pamięta noszącego")
	TEST_ASSERT(!mage.occult_muted(), "Kult krwi zablokowany bez obroży")
	TEST_ASSERT(vampire_power.can_use(), "Moc wampira zablokowana bez obroży")
	TEST_ASSERT(!(SEND_SIGNAL(mage, COMSIG_MOB_BEFORE_SPELL_CAST, null, mage) & SPELL_CANCEL_CAST), "Zaklęcia zablokowane bez obroży")
	qdel(vampire_power)

	// --- Obroża wstrząsowa: porażenie i odstęp 10 s
	var/mob/living/carbon/human/shocked = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/neck/aq_prisoner_collar/shock/shock = allocate(/obj/item/clothing/neck/aq_prisoner_collar/shock)
	TEST_ASSERT(shocked.equip_to_slot_if_possible(shock, ITEM_SLOT_NECK), "Nie udało się założyć obroży wstrząsowej")
	TEST_ASSERT(shock.remote_act("collar_shock", mage), "Porażenie nie zadziałało")
	TEST_ASSERT(shocked.IsParalyzed(), "Porażony nie upadł")
	TEST_ASSERT(shocked.has_status_effect(/datum/status_effect/aq_collar_shock_slow), "Porażony nie jest spowolniony")
	TEST_ASSERT(!shock.remote_act("collar_shock", mage), "Drugie porażenie przeszło mimo odstępu")

	// --- Obroża wybuchowa: niezatrzaśnięta nic nie robi, zatrzaśnięta rani głowę (timer wołany ręcznie)
	var/mob/living/carbon/human/convict = allocate(/mob/living/carbon/human)
	convict.set_species(/datum/species/golem) // odporny gatunek: same obrażenia głowy by go nie zabiły
	var/obj/item/clothing/neck/aq_prisoner_collar/explosive/bomb = allocate(/obj/item/clothing/neck/aq_prisoner_collar/explosive)
	TEST_ASSERT(convict.equip_to_slot_if_possible(bomb, ITEM_SLOT_NECK), "Nie udało się założyć obroży wybuchowej")
	bomb.set_locked(FALSE)
	TEST_ASSERT(!bomb.start_detonation(mage), "Detonacja niezatrzaśniętej obroży ruszyła")
	TEST_ASSERT(!bomb.detonate(), "Niezatrzaśnięta obroża wybuchła")
	TEST_ASSERT(!QDELETED(bomb) && convict.getBruteLoss() == 0, "Niezatrzaśnięta obroża zraniła noszącego")
	bomb.set_locked(TRUE)
	TEST_ASSERT(bomb.start_detonation(mage), "Detonacja zatrzaśniętej obroży nie ruszyła")
	TEST_ASSERT(bomb.detonation_timer, "Brak odliczania detonacji")
	// Regresja z review: zdjęcie obroży w trakcie odliczania je kasuje (nie przechodzi na kolejnego noszącego)
	bomb.set_locked(FALSE)
	convict.dropItemToGround(bomb)
	TEST_ASSERT(!bomb.detonation_timer, "Zdjęcie obroży nie skasowało odliczania")
	TEST_ASSERT(convict.equip_to_slot_if_possible(bomb, ITEM_SLOT_NECK), "Nie udało się ponownie założyć obroży wybuchowej")
	bomb.set_locked(TRUE)
	TEST_ASSERT(bomb.start_detonation(mage), "Ponowna detonacja nie ruszyła")
	// Regresja z review: każdy pilot ma inny numer
	var/obj/item/aq_collar_remote/remote_a = allocate(/obj/item/aq_collar_remote)
	var/obj/item/aq_collar_remote/remote_b = allocate(/obj/item/aq_collar_remote)
	TEST_ASSERT(remote_a.remote_id != remote_b.remote_id, "Dwa piloty mają ten sam numer")
	TEST_ASSERT(bomb.detonate(), "Zatrzaśnięta obroża nie wybuchła")
	TEST_ASSERT(QDELETED(bomb), "Obroża została po wybuchu")
	TEST_ASSERT_EQUAL(convict.stat, DEAD, "Noszący przeżył wybuch obroży")

#undef TEST_ASSERT
#undef TEST_ASSERT_NULL
#undef TEST_ASSERT_EQUAL

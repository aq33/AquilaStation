// Makra asercji z upstreamu są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc ten test ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - stary kult krwi z limitem i rytuałami: wspólna scena (kult z 5 kultystami) dla kilku sprawdzeń
/datum/unit_test/aquila_cult_rituals
	var/list/mob/living/carbon/human/cultists = list()
	var/datum/team/cult/cult_team

/datum/unit_test/aquila_cult_rituals/Destroy()
	for(var/mob/living/carbon/human/cultist as anything in cultists)
		cultist.mind?.remove_antag_datum(/datum/antagonist/cult)
	cultists = null
	if(cult_team)
		QDEL_NULL(cult_team)
	return ..()

/datum/unit_test/aquila_cult_rituals/proc/make_cultist(turf/where)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human, where)
	body.mind_initialize()
	var/datum/antagonist/cult/new_cultist = new
	new_cultist.ignore_implant = TRUE
	new_cultist.cult_team = cult_team
	var/datum/antagonist/cult/cultist_datum = body.mind.add_antag_datum(new_cultist, cult_team)
	cultists += body
	return cultist_datum

/datum/unit_test/aquila_cult_rituals/Run()
	var/turf/left = run_loc_floor_bottom_left
	TEST_ASSERT(!locate_team(/datum/team/cult), "Przed testem istnieje już kult")
	cult_team = new
	cult_team.setup_objectives()
	TEST_ASSERT(locate(/datum/objective/aquila_cult_power) in cult_team.objectives, "Kult nie ma celu mocy")
	TEST_ASSERT(!(locate(/datum/objective/sacrifice) in cult_team.objectives), "Kult dalej ma cel ofiary z wybranej osoby")
	TEST_ASSERT_EQUAL(length(cult_team.aquila_rituals), 3, "Kult nie ma 3 wspólnych rytuałów")

	var/datum/antagonist/cult/first = make_cultist(left)
	TEST_ASSERT(first, "Nie udało się zrobić kultysty")
	TEST_ASSERT_EQUAL(length(first.aquila_rituals), 2, "Kultysta nie ma 2 rytuałów osobistych")
	for(var/i in 1 to 4)
		make_cultist(left)
	TEST_ASSERT_EQUAL(cult_team.aquila_cultist_cap, 5, "Limit przy pustym serwerze to nie 5")
	TEST_ASSERT(!cult_team.aquila_has_free_slot(), "Kult z 5 kultystami ma jeszcze miejsce")
	// Dalej liczymy moc dokładnie, więc wylosowane rytuały nie mogą się same kończyć
	QDEL_LIST(cult_team.aquila_rituals)
	for(var/mob/living/carbon/human/cultist as anything in cultists)
		var/datum/antagonist/cult/cultist_datum = cultist.mind.has_antag_datum(/datum/antagonist/cult)
		QDEL_LIST(cultist_datum.aquila_rituals)

	// Pełny kult: runa Ofiary skuwa ofiarę zamiast ją nawracać
	var/turf/rune_turf = get_step(left, EAST)
	var/obj/effect/rune/convert/rune = allocate(/obj/effect/rune/convert, rune_turf)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, rune_turf)
	victim.mind_initialize()
	TEST_ASSERT(rune.do_convert(victim, list(cultists[1], cultists[2])), "Runa nie skuła ofiary przy pełnym kulcie")
	TEST_ASSERT(istype(victim.handcuffed, /obj/item/restraints/handcuffs/cult), "Więzień nie ma upiornych więzów")
	TEST_ASSERT(!iscultist(victim), "Więzień został kultystą mimo pełnego kultu")
	TEST_ASSERT(victim.mind in cult_team.aquila_prisoners, "Więzień nie jest na liście więźniów")
	var/mob/living/carbon/human/last = cultists[5]
	last.death()
	TEST_ASSERT(cult_team.aquila_has_free_slot(), "Śmierć kultysty nie zwolniła miejsca w limicie")

	// Rytuał wspólny: moc i nowy rytuał w miejsce ukończonego
	cult_team.aquila_rituals += new /datum/aquila_cult_ritual/sacrifice_head
	cult_team.aquila_ritual_key("sacrifice_head")
	TEST_ASSERT_EQUAL(cult_team.aquila_power, 25, "Ofiara z dowództwa nie dała 25% mocy")
	TEST_ASSERT_EQUAL(length(cult_team.aquila_rituals), 1, "Ukończony rytuał wspólny nie został zastąpiony")
	TEST_ASSERT(!istype(cult_team.aquila_rituals[1], /datum/aquila_cult_ritual/sacrifice_head), "Nowy rytuał jest tego samego rodzaju co ukończony")
	// Losowanie zastępstwa nie może trafić w rodzaj ukończonego rytuału (wcześniej raz na kilka przebiegów)
	for(var/i in 1 to 20)
		var/datum/aquila_cult_ritual/old_ritual = cult_team.aquila_rituals[1]
		var/old_type = old_ritual.type
		cult_team.aquila_rituals -= old_ritual
		qdel(old_ritual)
		var/datum/aquila_cult_ritual/fresh_ritual = cult_team.aquila_add_ritual(old_type)
		TEST_ASSERT(fresh_ritual && !istype(fresh_ritual, old_type), "Zastępstwo za rytuał [old_type] jest tego samego rodzaju")

	// Rytuał osobisty z różnymi celami: ta sama osoba liczy się raz
	QDEL_LIST(first.aquila_rituals)
	first.aquila_rituals += new /datum/aquila_cult_ritual/harm_crew
	var/mob/living/carbon/human/cultist_body = cultists[1]
	cult_team.aquila_ritual_key("harm", 1, victim, cultist_body)
	cult_team.aquila_ritual_key("harm", 1, victim, cultist_body)
	var/datum/aquila_cult_ritual/harm = first.aquila_rituals[1]
	TEST_ASSERT_EQUAL(harm.progress, 1, "Ta sama osoba liczy się kilka razy do rytuału „Pierwsza krew”")
	cult_team.aquila_ritual_key("harm", 1, cultists[3], cultist_body)
	cult_team.aquila_ritual_key("harm", 1, cultists[4], cultist_body)
	TEST_ASSERT_EQUAL(cult_team.aquila_power, 29, "Ukończona „Pierwsza krew” nie dała 4% mocy")
	TEST_ASSERT(QDELETED(harm), "Ukończony rytuał osobisty nie zniknął")

	// Ofiara ze zwierzęcia na runie Ofiary posuwa rytuał kultysty, który ją złożył
	QDEL_LIST(first.aquila_rituals)
	first.aquila_rituals += new /datum/aquila_cult_ritual/sacrifice_animal
	var/mob/living/carbon/monkey/monkey = allocate(/mob/living/carbon/monkey, rune_turf)
	rune.do_sacrifice(monkey, list(cultist_body))
	TEST_ASSERT_EQUAL(cult_team.aquila_power, 32, "Ofiara z małpy nie posunęła rytuału „Ofiara ze zwierzęcia”")
	// Flaki od razu sprzątamy: ich rozbryzg bez grawitacji daje znany runtime komponentu drift (aq33/AquilaStation#756)
	for(var/obj/effect/decal/cleanable/blood/gibs/gib in range(2, rune_turf))
		qdel(gib)
	for(var/obj/item/soulstone/stone in rune_turf)
		qdel(stone)

	// „Nowa dusza” raz na osobę: więzień skuty wyżej już się liczył, ponowne skucie nic nie daje
	QDEL_LIST(first.aquila_rituals)
	first.aquila_rituals += new /datum/aquila_cult_ritual/convert_one
	cult_team.aquila_count_soul(victim, list(cultist_body))
	TEST_ASSERT_EQUAL(cult_team.aquila_power, 32, "Ponowne skucie tego samego więźnia nabiło rytuał „Nowa dusza”")
	var/mob/living/carbon/human/new_soul = allocate(/mob/living/carbon/human, rune_turf)
	new_soul.mind_initialize()
	cult_team.aquila_count_soul(new_soul, list(cultist_body))
	TEST_ASSERT_EQUAL(cult_team.aquila_power, 37, "Nowa osoba nie posunęła rytuału „Nowa dusza”")

	// Impuls EMP: kamera nie zmienia status, tylko traci sieć (camera.dm), a rytuał ma to policzyć
	QDEL_LIST(first.aquila_rituals)
	first.aquila_rituals += new /datum/aquila_cult_ritual/blind_cameras
	for(var/i in 1 to 3)
		allocate(/obj/machinery/camera, get_step(cultist_body, NORTH))
	var/datum/action/innate/cult/blood_spell/emp/emp_spell = new
	emp_spell.charges = 2
	emp_spell.Grant(cultist_body, null)
	emp_spell.Activate()
	TEST_ASSERT_EQUAL(cult_team.aquila_power, 40, "Impuls EMP na 3 kamery nie ukończył rytuału „Oślep kamery”")
	qdel(emp_spell)

	// Runa Nar'Sie: 3 kultystów i pełna moc
	var/datum/objective/aquila_cult_power/power_objective = locate() in cult_team.objectives
	TEST_ASSERT(!power_objective.check_completion(), "Cel mocy jest wykonany przy 40%")
	var/obj/effect/rune/narsie/narsie_rune = allocate(/obj/effect/rune/narsie, get_step(left, NORTH))
	TEST_ASSERT_EQUAL(narsie_rune.req_cultists, 3, "Runa Nar'Sie nie wymaga 3 kultystów")
	narsie_rune.invoke(list(cultists[1], cultists[2], cultists[3]))
	TEST_ASSERT(!narsie_rune.used, "Runa Nar'Sie zadziałała bez pełnej mocy")
	cult_team.aquila_add_power(100, "Test.")
	TEST_ASSERT(power_objective.check_completion(), "Cel mocy nie jest wykonany przy 100%")
	TEST_ASSERT(cult_team.cult_risen && cult_team.cult_ascendent, "Pełna moc nie dała oczu i aureoli")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// Warianty frakcji KNPC: każdy wariant zakłada swój pancerz (hardsuit z hełmem), zostawia butlę i oddychanie z niej,
/// chroni przed kulami co najmniej jak skafander Syndykatu, nie daje plecaka odrzutowego, daje dodatki; cała załoga okrętu
/// Syndykatu (przez post_load_interior) i jednej kapsuły dostaje ten sam wariant, a okręt innej frakcji żadnego
/datum/unit_test/aquila_knpc_variants

/datum/unit_test/aquila_knpc_variants/Run()
	TEST_ASSERT(length(GLOB.aq_knpc_variants) >= 4, "Za mało wariantów frakcji: [length(GLOB.aq_knpc_variants)]")
	for(var/variant_type in GLOB.aq_knpc_variants)
		var/datum/knpc_variant/variant = GLOB.aq_knpc_variants[variant_type]
		var/mob/living/carbon/human/ai_boarder/syndicate/assault/knpc = allocate(/mob/living/carbon/human/ai_boarder/syndicate/assault, run_loc_floor_bottom_left)
		TEST_ASSERT(!knpc.knpc_variant, "KNPC poza okrętem i kapsułą dostał wariant [knpc.knpc_variant?.name]")
		var/frags_before = aquila_knpc_count(knpc, /obj/item/grenade/frag)
		var/pens_before = aquila_knpc_count(knpc, /obj/item/reagent_containers/hypospray/medipen/survival)
		var/mags_before = aquila_knpc_count(knpc, /obj/item/ammo_box/magazine/smgm45)
		TEST_ASSERT(knpc.apply_knpc_variant(variant), "[variant.name]: wariant się nie nadał")
		TEST_ASSERT(!knpc.apply_knpc_variant(variant), "[variant.name]: wariant nadał się drugi raz")
		if(variant.suit)
			TEST_ASSERT(istype(knpc.wear_suit, variant.suit), "[variant.name]: skafander [knpc.wear_suit?.type] zamiast [variant.suit]")
			var/obj/item/clothing/suit/space/hardsuit/hardsuit = knpc.wear_suit
			if(istype(hardsuit))
				TEST_ASSERT(hardsuit.helmet && knpc.head == hardsuit.helmet, "[variant.name]: hardsuit bez założonego hełmu (na głowie [knpc.head?.type])")
				TEST_ASSERT(!hardsuit.jetpack, "[variant.name]: hardsuit KNPC z plecakiem odrzutowym (darmowy łup)")
			else if(variant.head)
				TEST_ASSERT(istype(knpc.head, variant.head), "[variant.name]: hełm [knpc.head?.type] zamiast [variant.head]")
		var/obj/item/clothing/worn_suit = knpc.wear_suit
		TEST_ASSERT(worn_suit?.armor?.getRating("bullet") >= 50, "[variant.name]: skafander chroni przed kulami słabiej niż skafander Syndykatu ([worn_suit?.armor?.getRating("bullet")])")
		TEST_ASSERT(!istype(worn_suit, /obj/item/clothing/suit/space/hardsuit/syndi), "[variant.name]: hardsuit nukeopsów z uplinku jako strój KNPC")
		TEST_ASSERT(istype(knpc.s_store, /obj/item/tank), "[variant.name]: butla wypadła ze schowka skafandra ([knpc.s_store?.type])")
		TEST_ASSERT(knpc.internal && knpc.internal == knpc.s_store, "[variant.name]: KNPC nie oddycha z butli")
		var/expected_frags = frags_before + (variant.extra_gear?[/obj/item/grenade/frag] || 0)
		TEST_ASSERT(aquila_knpc_count(knpc, /obj/item/grenade/frag) == expected_frags, "[variant.name]: [aquila_knpc_count(knpc, /obj/item/grenade/frag)] granatów odłamkowych zamiast [expected_frags]")
		var/expected_pens = pens_before + (variant.extra_gear?[/obj/item/reagent_containers/hypospray/medipen/survival] || 0)
		TEST_ASSERT(aquila_knpc_count(knpc, /obj/item/reagent_containers/hypospray/medipen/survival) == expected_pens, "[variant.name]: [aquila_knpc_count(knpc, /obj/item/reagent_containers/hypospray/medipen/survival)] medipenów zamiast [expected_pens]")
		TEST_ASSERT(aquila_knpc_count(knpc, /obj/item/ammo_box/magazine/smgm45) == mags_before + variant.extra_magazines, "[variant.name]: zła liczba zapasowych magazynków")
		TEST_ASSERT(knpc.aq_knpc_main_gun(), "[variant.name]: KNPC zgubił broń")
		qdel(knpc)

	// Wczytane wnętrze okrętu: Syndykat nadaje załodze swój wariant, inna frakcja żadnego (rezerwacja podstawiona na pola testu)
	var/datum/knpc_variant/cybersun = GLOB.aq_knpc_variants[/datum/knpc_variant/cybersun]
	var/mob/living/carbon/human/ai_boarder/syndicate/one = allocate(/mob/living/carbon/human/ai_boarder/syndicate/medic, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/ai_boarder/syndicate/two = allocate(/mob/living/carbon/human/ai_boarder/syndicate/sapper, get_step(run_loc_floor_bottom_left, EAST))
	var/mob/living/carbon/human/ai_boarder/syndicate/three = allocate(/mob/living/carbon/human/ai_boarder/syndicate/medic, get_step(run_loc_floor_bottom_left, NORTH))
	var/obj/structure/overmap/ship = allocate(/obj/structure/overmap/syndicate/ai/gunboat/morale_test)
	var/datum/turf_reservation/fake_interior = new
	ship.roomReservation = fake_interior
	ship.aq_knpc_variant = cybersun
	fake_interior.reserved_turfs = list(get_turf(one), get_turf(two))
	ship.post_load_interior()
	ship.faction = "nanotrasen"
	fake_interior.reserved_turfs = list(get_turf(three))
	ship.post_load_interior()
	// sprzątanie przed asercjami: zwolnienie rezerwacji z polami testu (Destroy okrętu albo rezerwacji) by je wyczyściło
	ship.roomReservation = null
	fake_interior.reserved_turfs = list()
	qdel(fake_interior)
	TEST_ASSERT(one.knpc_variant == cybersun && two.knpc_variant == cybersun, "Załoga okrętu Syndykatu nie dostała jego wariantu: [one.knpc_variant?.name], [two.knpc_variant?.name]")
	TEST_ASSERT(!three.knpc_variant, "Okręt Nanotrasenu nadał KNPC wariant [three.knpc_variant?.name]")
	qdel(one)
	qdel(two)
	qdel(three)

	// Kapsuła desantowa: wszyscy w środku z jednej korporacji
	var/obj/structure/closet/supplypod/syndicate_odst/pod = allocate(/obj/structure/closet/supplypod/syndicate_odst, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/ai_boarder/syndicate/first = allocate(/mob/living/carbon/human/ai_boarder/syndicate/pistol, pod)
	var/mob/living/carbon/human/ai_boarder/syndicate/second = allocate(/mob/living/carbon/human/ai_boarder/syndicate/shotgun, pod)
	TEST_ASSERT(pod.aq_knpc_variant, "Kapsuła nie wylosowała wariantu")
	TEST_ASSERT(first.knpc_variant == pod.aq_knpc_variant && second.knpc_variant == pod.aq_knpc_variant, "Boarderzy z jednej kapsuły mają różne warianty")
	qdel(first)
	qdel(second)

/// Ile przedmiotów danego typu KNPC ma przy sobie
/proc/aquila_knpc_count(mob/living/carbon/human/knpc, item_type)
	. = 0
	for(var/obj/item/thing in knpc.GetAllContents())
		if(istype(thing, item_type))
			.++

#undef TEST_ASSERT

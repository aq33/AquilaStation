// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// Warianty frakcji KNPC: każdy wariant zakłada swój pancerz (hardsuit z hełmem), zostawia butlę i oddychanie z niej,
/// daje dodatki i implanty; cała załoga na polach wnętrza i w jednej kapsule dostaje ten sam wariant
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
			else if(variant.head)
				TEST_ASSERT(istype(knpc.head, variant.head), "[variant.name]: hełm [knpc.head?.type] zamiast [variant.head]")
		TEST_ASSERT(istype(knpc.s_store, /obj/item/tank), "[variant.name]: butla wypadła ze schowka skafandra ([knpc.s_store?.type])")
		TEST_ASSERT(knpc.internal && knpc.internal == knpc.s_store, "[variant.name]: KNPC nie oddycha z butli")
		var/expected_frags = frags_before + (variant.extra_gear?[/obj/item/grenade/frag] || 0)
		TEST_ASSERT(aquila_knpc_count(knpc, /obj/item/grenade/frag) == expected_frags, "[variant.name]: [aquila_knpc_count(knpc, /obj/item/grenade/frag)] granatów odłamkowych zamiast [expected_frags]")
		var/expected_pens = pens_before + (variant.extra_gear?[/obj/item/reagent_containers/hypospray/medipen/survival] || 0)
		TEST_ASSERT(aquila_knpc_count(knpc, /obj/item/reagent_containers/hypospray/medipen/survival) == expected_pens, "[variant.name]: [aquila_knpc_count(knpc, /obj/item/reagent_containers/hypospray/medipen/survival)] medipenów zamiast [expected_pens]")
		TEST_ASSERT(aquila_knpc_count(knpc, /obj/item/ammo_box/magazine/smgm45) == mags_before + variant.extra_magazines, "[variant.name]: zła liczba zapasowych magazynków")
		for(var/implant_type in variant.implants)
			TEST_ASSERT(locate(implant_type) in knpc.implants, "[variant.name]: brak implantu [implant_type]")
		TEST_ASSERT(knpc.aq_knpc_main_gun(), "[variant.name]: KNPC zgubił broń")
		qdel(knpc)

	// Cała załoga na polach wnętrza dostaje jeden wariant
	var/datum/knpc_variant/cybersun = GLOB.aq_knpc_variants[/datum/knpc_variant/cybersun]
	var/mob/living/carbon/human/ai_boarder/syndicate/one = allocate(/mob/living/carbon/human/ai_boarder/syndicate/medic, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/ai_boarder/syndicate/two = allocate(/mob/living/carbon/human/ai_boarder/syndicate/sapper, get_step(run_loc_floor_bottom_left, EAST))
	aq_apply_knpc_variant_to_turfs(list(get_turf(one), get_turf(two)), cybersun)
	TEST_ASSERT(one.knpc_variant == cybersun && two.knpc_variant == cybersun, "Załoga wnętrza ma różne warianty: [one.knpc_variant?.name], [two.knpc_variant?.name]")
	qdel(one)
	qdel(two)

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

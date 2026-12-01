// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - "Słabości i sekrety": only the antagonist whose objective targets the character sees the text
/datum/unit_test/aquila_target_weaknesses

/datum/unit_test/aquila_target_weaknesses/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, T)
	var/mob/living/carbon/human/traitor = allocate(/mob/living/carbon/human, T)
	var/mob/living/carbon/human/other_traitor = allocate(/mob/living/carbon/human, T)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human, T)
	for(var/mob/living/carbon/human/H as anything in list(victim, traitor, other_traitor, bystander))
		H.mind_initialize()

	// Postać z kreatora: tekst z features przechodzi na umysł i znika z DNA
	var/datum/character_save/character = new
	var/secret = "Boi się ciemności <b>i ma długi</b>"
	character.features["aq_weaknesses"] = secret
	victim.dna.features["aq_weaknesses"] = secret
	aq_store_weaknesses(victim, character)
	TEST_ASSERT_EQUAL(victim.mind.aq_weaknesses, secret, "Weaknesses were not copied from the character to the mind")
	TEST_ASSERT(isnull(victim.dna.features["aq_weaknesses"]), "Weaknesses stayed in the DNA features of the spawned character")
	// Losowy wygląd nie kasuje pola
	character.randomise()
	TEST_ASSERT_EQUAL(character.features["aq_weaknesses"], secret, "Randomising the character's look erased the weaknesses")
	// Pusta wartość = brak słabości
	var/datum/character_save/empty_character = new
	empty_character.features["aq_weaknesses"] = "   "
	aq_store_weaknesses(bystander, empty_character)
	TEST_ASSERT(isnull(bystander.mind.aq_weaknesses), "A blank field was stored as weaknesses")

	// Zdrajca, którego celem jest ofiara
	var/datum/antagonist/custom/antag = traitor.mind.add_antag_datum(/datum/antagonist/custom)
	var/datum/objective/assassinate/kill = new
	kill.owner = traitor.mind
	kill.set_target(victim.mind)
	antag.objectives += kill
	// Inny zdrajca z celem na kogoś innego
	var/datum/antagonist/custom/other_antag = other_traitor.mind.add_antag_datum(/datum/antagonist/custom)
	var/datum/objective/assassinate/other_kill = new
	other_kill.owner = other_traitor.mind
	other_kill.set_target(bystander.mind)
	other_antag.objectives += other_kill

	var/list/notes = traitor.mind.aq_target_weakness_notes()
	TEST_ASSERT_EQUAL(length(notes), 1, "The traitor targeting the victim got [length(notes)] weakness notes instead of 1")
	TEST_ASSERT(findtext(notes[1], html_encode(secret)), "The traitor's note does not contain the victim's weaknesses")
	TEST_ASSERT(!findtext(notes[1], "<b>i ma"), "The weaknesses text was not HTML-escaped")
	if(!GLOB.memory_panel)
		GLOB.memory_panel = new /datum/memory_panel()
	var/list/traitor_data = GLOB.memory_panel.ui_data(traitor)
	TEST_ASSERT(aq_list_has_text(traitor_data["antag_memories"], html_encode(secret)), "The weaknesses are missing from the traitor's Notes window")

	for(var/mob/living/carbon/human/outsider as anything in list(other_traitor, bystander, victim))
		TEST_ASSERT(!length(outsider.mind.aq_target_weakness_notes()), "[outsider == victim ? "The victim" : "Someone who does not target the victim"] sees the victim's weaknesses")
		var/list/outsider_data = GLOB.memory_panel.ui_data(outsider)
		TEST_ASSERT(!aq_list_has_text(outsider_data["antag_memories"], html_encode(secret)), "The weaknesses leaked into someone else's Notes window")
	// Oglądanie (examine) ich nie pokazuje
	var/examine_text = jointext(victim.examine(bystander), "")
	TEST_ASSERT(!findtext(examine_text, "Boi się ciemności"), "Weaknesses are visible when examining the character")

	traitor.mind.remove_antag_datum(/datum/antagonist/custom)
	other_traitor.mind.remove_antag_datum(/datum/antagonist/custom)
	qdel(kill)
	qdel(other_kill)

/// Czy któryś tekst listy zawiera fragment
/datum/unit_test/aquila_target_weaknesses/proc/aq_list_has_text(list/texts, fragment)
	for(var/text in texts)
		if(findtext(text, fragment))
			return TRUE
	return FALSE

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL

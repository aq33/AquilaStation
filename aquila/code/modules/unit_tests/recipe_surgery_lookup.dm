// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - katalogi wyszukiwarek receptur i operacji: niepuste, bez losowanych receptur, każda operacja ma opis, narzędzia, wymagania i sekcję
/datum/unit_test/recipe_surgery_lookup

/datum/unit_test/recipe_surgery_lookup/Run()
	var/list/recipes = get_recipe_catalog()
	TEST_ASSERT(length(recipes) > 100, "Katalog receptur ma tylko [length(recipes)] pozycji")
	for(var/list/recipe as anything in recipes)
		TEST_ASSERT(recipe["name"], "Receptura [recipe["id"]] nie ma nazwy")
		TEST_ASSERT(length(recipe["reagents"]), "Receptura [recipe["id"]] nie ma składników")
		TEST_ASSERT(!ispath(text2path(recipe["id"]), /datum/chemical_reaction/randomized), "Losowana receptura [recipe["id"]] trafiła do katalogu")

	var/list/surgeries = get_surgery_catalog()
	var/list/section_ids = list()
	for(var/list/section as anything in GLOB.surgery_catalog_sections)
		section_ids[section["id"]] = TRUE
	TEST_ASSERT(length(surgeries) > 20, "Katalog operacji ma tylko [length(surgeries)] pozycji")
	for(var/list/surgery as anything in surgeries)
		TEST_ASSERT(surgery["name"] && surgery["desc"], "Operacja [surgery["id"]] nie ma nazwy albo opisu")
		TEST_ASSERT(length(surgery["tools"]), "Operacja [surgery["id"]] nie ma narzędzi")
		TEST_ASSERT(length(surgery["requirements"]) == 4, "Operacja [surgery["id"]] nie ma czterech grup wymagań")
		TEST_ASSERT(length(surgery["sections"]), "Operacja [surgery["id"]] nie ma sekcji w katalogu (catalog_sections)")
		for(var/section in surgery["sections"])
			TEST_ASSERT(section_ids[section], "Operacja [surgery["id"]] ma nieznaną sekcję [section]")

	var/list/extracts = get_slime_extract_catalog()
	TEST_ASSERT(length(extracts) > 10, "Katalog ekstraktów ma tylko [length(extracts)] pozycji")
	for(var/list/extract as anything in extracts)
		TEST_ASSERT(length(extract["reactions"]), "Ekstrakt [extract["id"]] nie ma reakcji")
		for(var/list/reaction as anything in extract["reactions"])
			TEST_ASSERT(reaction["desc"], "Reakcja [reaction["id"]] nie ma opisu (catalog_desc w slime_extract_descs.dm)")

	var/list/symptoms = get_symptom_catalog()
	TEST_ASSERT(length(symptoms) > 20, "Katalog symptomów ma tylko [length(symptoms)] pozycji")
	var/sourced = 0
	for(var/list/symptom as anything in symptoms)
		if(length(symptom["sources"]))
			sourced++
	TEST_ASSERT(sourced > 10, "Tylko [sourced] symptomów ma odczynnik, który je losuje")

	var/list/law = get_space_law_catalog()
	TEST_ASSERT(length(law) >= 4, "Prawo kosmiczne ma tylko [length(law)] kategorii")
	for(var/list/category as anything in law)
		TEST_ASSERT(length(category["crimes"]), "Kategoria prawa [category["name"]] jest pusta")

	var/list/cookbook = get_cookbook_catalog()
	TEST_ASSERT(length(cookbook) > 200, "Książka kucharska ma tylko [length(cookbook)] przepisów")
	var/list/methods = list()
	var/list/ids = list()
	var/kula_ciasta = FALSE
	var/with_icon = 0
	// Te zakładki zawsze dają jedzenie (przedmiot), więc każdy wpis powinien mieć obrazek; stół i mieszanki dają też odczynniki
	var/static/list/food_methods = list("Mikrofalówka", "Grill", "Piekarnik", "Krojenie")
	var/food_recipes = 0
	var/food_with_icon = 0
	var/list/food_without_icon = list()
	for(var/list/recipe as anything in cookbook)
		TEST_ASSERT(recipe["name"], "Przepis [recipe["id"]] nie ma nazwy")
		if(recipe["icon"])
			with_icon++
		if(recipe["method"] in food_methods)
			food_recipes++
			if(recipe["icon"])
				food_with_icon++
			else
				food_without_icon += recipe["id"]
		// Powtórzone id myliło wiersze w oknie (jajko na twardo w każdej zakładce)
		TEST_ASSERT(!ids[recipe["id"]], "Dwa przepisy w książce kucharskiej mają to samo id [recipe["id"]]")
		ids[recipe["id"]] = TRUE
		methods[recipe["method"]] = TRUE
		if(recipe["method"] == "Mieszanki" && findtext(recipe["name"], "ciasta"))
			kula_ciasta = TRUE
	TEST_ASSERT(kula_ciasta, "W zakładce „Mieszanki” nie ma kuli ciasta")
	// Obrazki dań (arkusz „cookbook”)
	TEST_ASSERT(food_with_icon >= food_recipes * 0.9, "Tylko [food_with_icon] z [food_recipes] dań z mikrofalówki, grilla, piekarnika i krojenia ma obrazek, bez obrazka: [english_list(food_without_icon)]")
	TEST_ASSERT(with_icon > 200, "Tylko [with_icon] przepisów w książce kucharskiej ma obrazek")
	for(var/method in list("Stół", "Procesor", "Mikrofalówka", "Grill", "Piekarnik", "Krojenie", "Mieszanki"))
		TEST_ASSERT(methods[method], "W książce kucharskiej nie ma przepisów typu „[method]”")

	// Dyski zawodowe mają programy; dysk ma też drugą definicję Initialize() w logprobe.dm
	TEST_ASSERT(disk_has_program(/obj/item/computer_hardware/hard_drive/role/medical, /datum/computer_file/program/surgery_lookup), "Dysk medyczny nie ma programu „Operacje”")
	TEST_ASSERT(disk_has_program(/obj/item/computer_hardware/hard_drive/role/chemistry, /datum/computer_file/program/recipe_lookup), "Dysk chemiczny nie ma programu „Receptury”")
	TEST_ASSERT(disk_has_program(/obj/item/computer_hardware/hard_drive/role/signal/toxins, /datum/computer_file/program/slime_extracts), "Dysk naukowy nie ma programu „Ekstrakty”")
	TEST_ASSERT(disk_has_program(/obj/item/computer_hardware/hard_drive/role/security, /datum/computer_file/program/space_law), "Dysk ochrony nie ma programu „Prawo kosmiczne”")

/datum/unit_test/recipe_surgery_lookup/proc/disk_has_program(disk_type, program_type)
	var/obj/item/computer_hardware/hard_drive/disk = allocate(disk_type)
	return !!(locate(program_type) in disk.stored_files)

#undef TEST_ASSERT

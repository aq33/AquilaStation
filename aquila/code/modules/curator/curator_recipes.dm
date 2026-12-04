// AQUILA: przepisy kuratora w menu arkuszy: bloki do rzeźbienia i tabliczka na trofea.
// Wołane przy budowie menu craftingu (aquila_init_crafting_recipes) i przy pierwszym arkuszu minerału,
// jak foremki na cukierki (aquila/code/modules/cooking/machines/ice_cream_mixer.dm).

GLOBAL_VAR_INIT(curator_stack_recipes_added, FALSE)

/proc/add_curator_stack_recipes()
	if(GLOB.curator_stack_recipes_added)
		return
	GLOB.curator_stack_recipes_added = TRUE
	GLOB.sandstone_recipes += new /datum/stack_recipe("blok do rzeźbienia", /obj/structure/statue/carving_block, 5, time = 2 SECONDS, one_per_turf = TRUE, on_floor = TRUE)
	GLOB.silver_recipes += new /datum/stack_recipe("srebrny blok do rzeźbienia", /obj/structure/statue/carving_block/silver, 5, time = 2 SECONDS, one_per_turf = TRUE, on_floor = TRUE)
	GLOB.gold_recipes += new /datum/stack_recipe("złoty blok do rzeźbienia", /obj/structure/statue/carving_block/gold, 5, time = 2 SECONDS, one_per_turf = TRUE, on_floor = TRUE)
	GLOB.plasma_recipes += new /datum/stack_recipe("plazmowy blok do rzeźbienia", /obj/structure/statue/carving_block/plasma, 5, time = 2 SECONDS, one_per_turf = TRUE, on_floor = TRUE)
	GLOB.uranium_recipes += new /datum/stack_recipe("uranowy blok do rzeźbienia", /obj/structure/statue/carving_block/uranium, 5, time = 2 SECONDS, one_per_turf = TRUE, on_floor = TRUE)
	GLOB.diamond_recipes += new /datum/stack_recipe("diamentowy blok do rzeźbienia", /obj/structure/statue/carving_block/diamond, 5, time = 2 SECONDS, one_per_turf = TRUE, on_floor = TRUE)
	GLOB.wood_recipes += new /datum/stack_recipe("tabliczka na trofea", /obj/item/wallframe/trophy_mount, 2, time = 2 SECONDS)

/obj/item/stack/sheet/mineral/Initialize(mapload, new_amount, merge = TRUE, mob/user = null)
	add_curator_stack_recipes()
	return ..()

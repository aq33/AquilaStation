// aq33/AquilaStation#716 - mapy Atlantis, Trawnika i Padalca, nowe silniki Padalca (aquila/code/modules/mapping/random_engines.dm)

/datum/test_chamber_kit/pr_716
	name = "Mapy i silniki Padalca"
	pr = "aq33/AquilaStation#716"
	description = "Silnik Padalca losuje się przy ładowaniu mapy spośród trzech: singularność, Tesla i supermateria (który wypadł, napisze się w czacie, z linkiem do skoku). Każdy wariant sprawdza się w osobnej rundzie. \
	1) Singularność: zespawaj generatory pola, odpal emitery i akcelerator. Pole ma się zamknąć, a singularność zostać w klatce. Kolektory z plazmą mają dawać prąd na monitorze mocy w sterowni. \
	2) Tesla: odpal emitery i akcelerator. Kula ma zostać w polu, cewki dają prąd, pręty uziemiające łapią wyładowania. \
	3) Supermateria: włóż plazmę do kolektorów, przykręć kanister N2 do pętli, włącz pompy i zamrażarki, potem emitery. Temperatura w komorze ma się ustabilizować. \
	4) Na każdym wariancie: obie śluzy do hali przepuszczają (cykl wypompowuje powietrze przez wylot w hali), brak dziur na granicy szablonu, konsole w sterowni po lewej i ściana po prawej stoją jak na mapie. \
	5) Wybór silnika w preferencjach ma „Silnik singularności”. Główny Inżynier z tym wyborem na Padalcu dostaje singularność, a na Atlasie halę Tesli (ma też generator singularności). \
	6) Obejrzyj zmienione działy Padalca, Trawnika i Atlantis: drzwi, dostępy, zasilanie, wentylacja."
	items = list(
		/obj/item/geiger_counter = 1,
		/obj/item/clothing/glasses/meson/engine = 1,
		/obj/item/clothing/suit/radiation = 1,
		/obj/item/clothing/head/radiation = 1,
		/obj/item/tank/internals/plasma = 6,
	)

/datum/test_chamber_kit/pr_716/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/datum/map_template/random_room/rolled
	for(var/id in SSmapping.random_room_templates)
		var/datum/map_template/random_room/template = SSmapping.random_room_templates[id]
		if(template.spawned && findtext(id, "aq_engine_snk_"))
			rolled = template
			break
	if(!rolled)
		to_chat(user, "<span class='warning'>To nie jest Padalec albo silnik się nie wczytał.</span>")
		return
	to_chat(user, "<span class='notice'>W tej rundzie wylosowany silnik: [rolled.name].</span>")
	var/atom/engine
	if(findtext(rolled.room_id, "supermatter"))
		engine = GLOB.main_supermatter_engine
	else if(findtext(rolled.room_id, "tesla"))
		engine = (locate(/obj/machinery/the_singularitygen/tesla) in GLOB.machines) || (locate(/obj/anomaly/energy_ball) in world)
	else
		for(var/obj/machinery/the_singularitygen/generator in GLOB.machines)
			if(!istype(generator, /obj/machinery/the_singularitygen/tesla) && is_station_level(generator.z))
				engine = generator
				break
		if(!engine)
			engine = locate(/obj/anomaly/singularity) in world
	if(engine)
		to_chat(user, "<span class='notice'>Silnik: [ADMIN_VERBOSEJMP(engine)]</span>")

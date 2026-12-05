GLOBAL_LIST_INIT(high_priority_sentience, typecacheof(list(
	/mob/living/basic/pet, // AQ EDIT - basic moby (the empty simple_animal/pet base is gone)
	/mob/living/simple_animal/parrot,
	/mob/living/basic/lizard, // AQ EDIT - basic moby
	/mob/living/basic/sloth, // AQ EDIT - basic moby
	/mob/living/basic/mouse/brown/tom, // AQ EDIT - basic moby
	/mob/living/basic/goat, // AQ EDIT - basic moby
	/mob/living/basic/chicken, // AQ EDIT - basic moby
	/mob/living/basic/cow, // AQ EDIT - basic moby
	/mob/living/basic/bat, // AQ EDIT - basic moby
	/mob/living/basic/carp/pet/cayenne, // AQ EDIT - basic moby
	/mob/living/basic/butterfly, // AQ EDIT - basic moby
	/mob/living/basic/snake, // AQ EDIT - basic moby
	/mob/living/basic/bot/secbot/beepsky // AQ EDIT - basic boty
)))

/datum/round_event_control/sentience
	name = "Random Human-level Intelligence"
	typepath = /datum/round_event/ghost_role/sentience
	weight = 10


/datum/round_event/ghost_role/sentience
	minimum_required = 1
	role_name = "losowe zwierzę"
	var/animals = 1
	var/one = "jedno"
	fakeable = TRUE

/datum/round_event/ghost_role/sentience/announce(fake)
	var/sentience_report = ""

	var/data = pick("odczyty naszych czujników dalekiego zasięgu", "nasze wyrafinowane modele probabilistyczne", "naszą wszechmoc", "ruch komunikacyjny na waszym statku", "wykryte przez nas emisje energii", "\[UTAJNIONE\]")
	var/pets = pick("zwierząt/botów", "botów/zwierząt", "pupili", "prostych zwierząt", "niższych form życia", "\[UTAJNIONE\]")
	var/strength = pick("ludzki", "umiarkowany", "jaszczurczy", "ochroniarski", "dowódczy", "klauński", "niski", "bardzo niski", "\[UTAJNIONE\]")

	sentience_report += "W oparciu o [data] sądzimy, że [one] z [pets] na statku [one == "wszystkie" ? "osiągnęły" : "osiągnęło"] poziom inteligencji: [strength], oraz zdolność komunikacji."

	priority_announce(sentience_report,"Komunikat średniego priorytetu: [command_name()]", 'aquila/sound/ai/events/sentience.ogg') // AQ EDIT - własne nagranie ogłoszenia

/datum/round_event/ghost_role/sentience/spawn_role()
	var/list/mob/dead/observer/candidates
	candidates = get_candidates(ROLE_SENTIENT_ANIMAL, null)

	// find our chosen mob to breathe life into
	// Mobs have to be simple animals, mindless, on station, and NOT holograms.
	// prioritize starter animals that people will recognise


	var/list/potential = list()

	var/list/hi_pri = list()
	var/list/low_pri = list()

	for(var/mob/living/L in GLOB.alive_mob_list) // AQ EDIT - basic moby (Bee: osobna pętla dla /mob/living/basic)
		if(!isanimal_or_basicmob(L)) // AQ EDIT - basic moby
			continue
		var/turf/T = get_turf(L)
		if(!T || !is_station_level(T.z))
			continue
		if((L in GLOB.player_list) || L.mind || (L.flags_1 & HOLOGRAM_1))
			continue
		if(istype(L, /mob/living/basic/fleshmind)) // AQ EDIT - moby Umysłu z ciała są tylko NPC
			continue
		if(is_type_in_typecache(L, GLOB.high_priority_sentience))
			hi_pri += L
		else
			low_pri += L

	shuffle_inplace(hi_pri)
	shuffle_inplace(low_pri)

	potential = hi_pri + low_pri

	if(!potential.len)
		return WAITING_FOR_SOMETHING
	if(!candidates.len)
		return NOT_ENOUGH_PLAYERS

	var/spawned_animals = 0
	while(spawned_animals < animals && candidates.len && potential.len)
		var/mob/living/simple_animal/SA = popleft(potential)
		var/mob/dead/observer/SG = pick_n_take(candidates)

		spawned_animals++

		SA.key = SG.key

		SA.grant_all_languages(TRUE, FALSE, FALSE)

		SA.sentience_act()

		SA.maxHealth = max(SA.maxHealth, 200)
		SA.health = SA.maxHealth
		// AQ EDIT START - basic moby
		if(isbasicmob(SA))
			var/mob/living/basic/basic_selected = SA
			basic_selected.basic_mob_flags &= ~DEL_ON_DEATH
		else
			SA.del_on_death = FALSE
		// AQ EDIT END

		spawned_mobs += SA

		to_chat(SA, "<span class='userdanger'>Witaj, świecie!</span>")
		to_chat(SA, "<span class='warning'>Wskutek dziwnego promieniowania i/lub substancji chemicznych i/lub szczęśliwego trafu zyskałeś inteligencję na poziomie ludzkim oraz zdolność mówienia i rozumienia ludzkiego języka!</span>")

	return SUCCESSFUL_SPAWN

/datum/round_event_control/sentience/all
	name = "Station-wide Human-level Intelligence"
	typepath = /datum/round_event/ghost_role/sentience/all
	weight = 0

/datum/round_event/ghost_role/sentience/all
	one = "wszystkie"
	animals = INFINITY // as many as there are ghosts and animals
	// cockroach pride, station wide

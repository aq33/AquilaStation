// AQUILA - fauna planet, grupa pustynia: fenek.
// Port: Skyrat modular_skyrat/master_files/code/modules/mob/living/simple_animal/friendly/cat/fennec.dm (/mob/living/basic/pet/cat/fennec,
// Bubber tak samo), AGPLv3. Sprite'y: Skyrat modular_skyrat/master_files/icons/mob/pets.dmi (fennec, fennec_dead),
// inhands/pets_held_lh.dmi, pets_held_rh.dmi, clothing/head/pets_head.dmi (fennec), CC BY-SA 3.0.
// Różnice względem oryginału (decyzja D12 planu portu fauny):
// - podtyp naszego basic lisa zamiast kota: bez domu, polowania na myszy, noszenia jedzenia młodym i rozmnażania; fenek wędruje
//   i ucieka przed napastnikiem (kontroler łagodnego lisa) i gada jak w Skyracie (random_speech/fennecs);
// - bez stanów siedzenia i leżenia (nasz lis ich nie używa) i bez nakładek trzymanej zdobyczy.

/mob/living/basic/pet/fox/fennec
	name = "fenek"
	desc = "Vulpes zerda. Mały pustynny lis o wielkich uszach."
	icon = 'aquila/icons/planets/fauna/pustynia/fenek.dmi'
	icon_state = "fennec"
	icon_living = "fennec"
	icon_dead = "fennec_dead"
	held_state = "fennec"
	held_lh = 'aquila/icons/planets/fauna/pustynia/fenek_lh.dmi'
	held_rh = 'aquila/icons/planets/fauna/pustynia/fenek_rh.dmi'
	head_icon = 'aquila/icons/planets/fauna/pustynia/fenek_glowa.dmi'
	speak_emote = list("skrzeczy", "piszczy", "parska")
	butcher_results = list(/obj/item/food/meat/slab = 1)
	ai_controller = /datum/ai_controller/basic_controller/fox/fennec

/datum/ai_controller/basic_controller/fox/fennec
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/pet_planning,
		/datum/ai_planning_subtree/target_retaliate/to_flee,
		/datum/ai_planning_subtree/flee_target/from_flee_key,
		/datum/ai_planning_subtree/random_speech/fennecs,
	)

/datum/ai_planning_subtree/random_speech/fennecs
	speech_chance = 2 // Skyrat: 5, rzadziej, żeby dzikie fenki nie zasypywały czatu
	speak = list("Skrzek!", "Rrrrf!", "Iiiii!", "Aaaaaa!", "Pisk!", "Jip!", "Piii!")
	emote_hear = list("skrzeczy.", "piszczy.")
	emote_see = list("strzyże uszami.", "węszy w piasku.")

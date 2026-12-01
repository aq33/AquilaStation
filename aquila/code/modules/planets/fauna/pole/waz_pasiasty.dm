// AQUILA - fauna planet, grupa pole: wąż pasiasty (i jego niegroźny sobowtór).
// Port: tgstation code/modules/mob/living/basic/space_fauna/snake/banded_snake.dm (/mob/living/basic/snake/banded i /harmless),
// AGPLv3, jako podtyp naszego basic węża. Sprite: tgstation icons/mob/simple/animal.dmi (bandedsnake: stan ruchu i spoczynku,
// bandedsnake_dead), CC BY-SA 3.0. Syk: nasze sound/voice/hiss*.ogg zamiast tg snake_hissing.
// Jak w tg: groźny wariant wstrzykuje cyjanek (2 j.), atakuje wszystko, co zobaczy, i trzyma się w roju; niegroźny „jad” to
// mleko (0,4 j.), 1 obrażenia i zwykłe AI węża. Wierszyk do odróżnienia pasków przy oględzinach z bliska, po polsku z rymem.
// Różnice: nasze oględziny nie mają examine_more, więc wierszyk widać przy zwykłych oględzinach z sąsiedniego pola; dzikie węże
// z planet nie wołają duchów (nasz wąż ogłasza się duchom przy każdym pojawieniu).

/mob/living/basic/snake/banded
	name = "wąż pasiasty"
	desc = "Kolorowy wąż w paski. To albo niegroźny asteroidowy wąż królewski, albo jadowita i agresywna żmija mgławicowa. Jest wierszyk, żeby je odróżnić: wystarczy przyjrzeć się kolorom z bliska..."
	icon = 'aquila/icons/planets/fauna/pole/waz_pasiasty.dmi'
	icon_state = "bandedsnake"
	icon_living = "bandedsnake"
	icon_dead = "bandedsnake_dead"
	maxHealth = 30
	health = 30
	melee_damage = 10
	venom_dose = 2
	venom_type = /datum/reagent/toxin/cyanide
	gold_core_spawnable = HOSTILE_SPAWN
	playable = FALSE
	ai_controller = /datum/ai_controller/basic_controller/snake/banded
	/// Wierszyki groźnego węża
	var/static/list/rhymes_dangerous = list(
		"Czerwień przy żółci – jad ci krew zakłóci.",
		"Czerń przy żółci – w trumnę cię wyrzuci.",
		"Pasy żółte, pasy czarne – twoje szanse bardzo marne.",
		"Czarne pasy, żółte pasy – zaraz skończą ci się czasy.",
	)
	/// Wierszyki niegroźnego węża
	var/static/list/rhymes_harmless = list(
		"Żółć przy czerwieni – nic się nie zmieni.",
		"Żółć przy czerwieni, całkiem w porządku. Chwila, to się nie rymuje...",
		"Żółć na czerni – przyjaciel wierny.",
		"Czerń przy żółci – nikt się nie zasmuci.",
	)

/mob/living/basic/snake/banded/Initialize(mapload, special_reagent)
	. = ..()
	AddComponent(/datum/component/swarming)

/// Dzikie węże z planet nie ogłaszają się duchom
/mob/living/basic/snake/banded/find_candidates()
	return

/mob/living/basic/snake/banded/examine(mob/user)
	. = ..()
	if(stat == DEAD || !user.Adjacent(src))
		return
	. += span_notice("<i>Przyglądasz się z bliska paskom na wężu...</i>")
	if(is_harmless())
		. += span_info(pick(rhymes_harmless))
		. += span_notice("Ten wąż nie jest groźny!")
	else
		. += span_info(pick(rhymes_dangerous))
		. += span_notice("Ten wąż jest groźny!")

/mob/living/basic/snake/banded/proc/is_harmless()
	return venom_type == /datum/reagent/consumable/milk

/mob/living/basic/snake/banded/harmless
	melee_damage = 1
	venom_dose = 0.4
	venom_type = /datum/reagent/consumable/milk
	gold_core_spawnable = FRIENDLY_SPAWN
	ai_controller = /datum/ai_controller/basic_controller/snake

/// Groźny wąż pasiasty atakuje wszystko, co zobaczy
/datum/ai_controller/basic_controller/snake/banded
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/banded_snake,
	)

/datum/ai_planning_subtree/random_speech/banded_snake
	speech_chance = 2
	emote_hear = list("syczy.")
	emote_see = list("pełznie wokoło.", "rozgląda się.", "wpatruje się.")
	sound = list('sound/voice/hiss1.ogg', 'sound/voice/hiss2.ogg')

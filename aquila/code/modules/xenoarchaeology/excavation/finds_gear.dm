// AQUILA - wykopaliska (nauka, PR B, XA4 partia 4): sprzęt ze skał z pomysłów SS14 (Nyanotrasen) i Nova/Skyrat (D48–D62).
// Dziwne okulary, łatane rękawice, nieizolowane żółte rękawice (SS14); rękawice złodzieja, doorjack, rękawice szarży,
// uprząż grawitacyjna, przypinka „Nadzieja”, „Pogromca smoków”, narządy zwierząt, hak z liną (Nova Sector, stary Skyrat).
// Kod napisany od nowa na istniejących mechanikach (zoom widoku, Touch rękawic, forced_gravity, emag_act, throw_at).
// Sprite'y z gry (tg/Bee, CC-BY-SA 3.0), przebarwione.

// ---------------------------------------------------------------- dziwne okulary (D48)

/// Dziwne okulary: pozwalają patrzeć daleko przed siebie, jak przez kamerę
/obj/item/clothing/glasses/regular/circle/excavation_farsight
	name = "dziwne okulary"
	desc = "Okrągłe okulary o szkłach mętnych jak mleko. Kiedy się przez nie skupi wzrok, widać miejsca daleko przed sobą."
	color = "#b0a0ff"
	item_price = 800
	actions_types = list(/datum/action/item_action/excavation_farsight)
	/// Kto teraz patrzy w dal
	var/datum/weakref/viewer_ref
	/// Jak daleko przesuwa widok (w polach)
	var/sight_offset = 8

/obj/item/clothing/glasses/regular/circle/excavation_farsight/ui_action_click(mob/user, datum/actiontype)
	if(viewer_ref?.resolve())
		stop_viewing()
	else
		start_viewing(user)

/obj/item/clothing/glasses/regular/circle/excavation_farsight/dropped(mob/user, silent)
	. = ..()
	stop_viewing()

/obj/item/clothing/glasses/regular/circle/excavation_farsight/Destroy()
	stop_viewing()
	return ..()

/obj/item/clothing/glasses/regular/circle/excavation_farsight/proc/start_viewing(mob/living/user)
	if(!user?.client || user.get_item_by_slot(ITEM_SLOT_EYES) != src)
		return
	viewer_ref = WEAKREF(user)
	RegisterSignal(user, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_turn))
	user.client.view_size.zoomOut(0, sight_offset, user.dir)
	to_chat(user, span_notice("Skupiasz wzrok, a obraz przesuwa się daleko przed ciebie."))

/obj/item/clothing/glasses/regular/circle/excavation_farsight/proc/stop_viewing()
	var/mob/living/user = viewer_ref?.resolve()
	viewer_ref = null
	if(!user)
		return
	UnregisterSignal(user, COMSIG_ATOM_DIR_CHANGE)
	user.client?.view_size.zoomIn()

/obj/item/clothing/glasses/regular/circle/excavation_farsight/proc/on_turn(mob/living/source, old_dir, new_dir)
	SIGNAL_HANDLER
	source.client?.view_size.zoomOut(0, sight_offset, new_dir)

/datum/action/item_action/excavation_farsight
	name = "Spójrz w dal"

// ---------------------------------------------------------------- łatane rękawice (D50)

/// Łatane rękawice: dotyk rozprasza klątwy, magiczne znamiona i przemiany
/obj/item/clothing/gloves/color/grey/excavation_dispel
	name = "łatane rękawice"
	desc = "Stare rękawice pozszywane z kilkunastu różnych kawałków skóry, każdy pokryty innym znakiem. Dotyk nimi rozprasza magię: klątwy, znamiona i przemiany."
	color = "#c0b090"
	item_price = 1000
	/// Efekty, które rozprasza dotyk
	var/static/list/dispel_typecache

/obj/item/clothing/gloves/color/grey/excavation_dispel/Initialize(mapload)
	. = ..()
	if(!dispel_typecache)
		dispel_typecache = typecacheof(list(
			/datum/status_effect/necropolis_curse,
			/datum/status_effect/trance,
			/datum/status_effect/heretic_curse,
			/datum/status_effect/corrosion_curse,
			/datum/status_effect/star_mark,
			/datum/status_effect/eldritch_painting,
			/datum/status_effect/crimson_cleaver_curse,
			/datum/status_effect/progenitor_curse,
			/datum/status_effect/cloudstruck,
			/datum/status_effect/syphon_mark,
			/datum/status_effect/moon_slept,
			/datum/status_effect/eldritch_sleep,
			/datum/status_effect/darkspawn_slow,
			/datum/status_effect/shadowflame,
		))

/obj/item/clothing/gloves/color/grey/excavation_dispel/Touch(atom/A, proximity)
	if(!proximity || !ismob(loc))
		return FALSE
	return dispel(A, loc)

/// Rozprasza magię na dotkniętym celu. Zwraca TRUE, jeśli coś rozproszył.
/obj/item/clothing/gloves/color/grey/excavation_dispel/proc/dispel(atom/target, mob/living/user)
	if(!isliving(target))
		return FALSE
	var/mob/living/victim = target
	var/dispelled = FALSE
	// Przemiana (np. artefakt zamieniający w zwierzę): oryginał siedzi w uchwycie wewnątrz zwierzęcia
	var/obj/shapeshift_holder/holder = locate() in victim
	if(holder)
		holder.restore()
		dispelled = TRUE
	for(var/datum/status_effect/effect as anything in victim.status_effects?.Copy())
		if(is_type_in_typecache(effect, dispel_typecache))
			qdel(effect)
			dispelled = TRUE
	if(dispelled)
		playsound(victim, 'sound/magic/charge.ogg', 30, TRUE)
		user?.visible_message(span_notice("[user] dotyka [victim], a coś niewidzialnego pęka z cichym brzękiem."), span_notice("Dotykasz [victim] i czujesz, jak rozprasza się obca magia."))
	return dispelled

// ---------------------------------------------------------------- nieizolowane żółte rękawice (D51)

/// Nieizolowane żółte rękawice: nie chronią przed prądem, za to w trybie walki porażają dotkniętego
/obj/item/clothing/gloves/color/yellow/excavation_shocking
	name = "nieizolowane żółte rękawice"
	desc = "Wyglądają jak zwykłe izolowane rękawice, ale po wewnętrznej stronie biegną cienkie, iskrzące druty. Nie chronią przed prądem, za to porażają tego, kogo uderzysz w trybie walki."
	siemens_coefficient = 1
	item_price = 600
	/// Obrażenia porażenia
	var/shock_damage = 10
	COOLDOWN_DECLARE(shock_cooldown)

/obj/item/clothing/gloves/color/yellow/excavation_shocking/Touch(atom/A, proximity)
	var/mob/living/carbon/human/wearer = loc
	if(!proximity || !istype(wearer) || !wearer.combat_mode || !isliving(A) || A == wearer)
		return FALSE
	if(!COOLDOWN_FINISHED(src, shock_cooldown))
		return FALSE
	return shock(A, wearer)

/// Poraża cel prądem. Zwraca TRUE, jeśli poraził.
/obj/item/clothing/gloves/color/yellow/excavation_shocking/proc/shock(mob/living/victim, mob/living/user)
	COOLDOWN_START(src, shock_cooldown, 5 SECONDS)
	do_sparks(3, TRUE, victim)
	// Bez paraliżu z porażenia: przy odnowieniu 5 s byłby to prawie ciągły stun
	if(!victim.electrocute_act(shock_damage, src, 1, stun = FALSE))
		return FALSE
	user.visible_message(span_danger("[user] poraża [victim] prądem z rękawic!"), span_danger("Porażasz [victim] prądem z rękawic!"))
	log_combat(user, victim, "shocked", src)
	return TRUE

// ---------------------------------------------------------------- rękawice złodzieja (D53)

/// Rękawice złodzieja: zdejmują rzeczy z ludzi po cichu i dwa razy szybciej
/obj/item/clothing/gloves/color/black/excavation_thief
	name = "rękawice złodzieja"
	desc = "Cienkie, miękkie rękawice z czarnej skóry, która tłumi każdy dźwięk. Kto je nosi, zdejmuje rzeczy z innych po cichu i dwa razy szybciej."
	color = "#404050"
	item_price = 1200

/// Czy zdejmujący nosi rękawice złodzieja
/proc/excavation_thief_gloves(mob/user)
	var/mob/living/carbon/human/thief = user
	return istype(thief) && istype(thief.gloves, /obj/item/clothing/gloves/color/black/excavation_thief)

/// Ciche zdejmowanie w rękawicach złodzieja: bez ostrzeżenia ofiary i w połowie czasu
/proc/excavation_thief_unequip(datum/strippable_item/slot, atom/source, mob/user)
	var/obj/item/item = slot.get_item(source)
	if(isnull(item) || HAS_TRAIT(item, TRAIT_NO_STRIP) || !ismob(source))
		return FALSE
	to_chat(user, span_notice("Po cichu sięgasz po [item.name]..."))
	source.log_message("[key_name(source)] is being silently stripped of [item.name] by [key_name(user)] (thief gloves)", LOG_ATTACK, color="red")
	user.log_message("[key_name(source)] is being silently stripped of [item.name] by [key_name(user)] (thief gloves)", LOG_ATTACK, color="red", log_globally=FALSE)
	return start_unequip_mob(item, source, user, item.strip_delay * 0.5, hidden = TRUE)

/datum/strippable_item/mob_item_slot/start_unequip(atom/source, mob/user)
	if(excavation_thief_gloves(user))
		return excavation_thief_unequip(src, source, user)
	return ..()

/datum/strippable_item/hand/start_unequip(atom/source, mob/user)
	if(excavation_thief_gloves(user))
		return excavation_thief_unequip(src, source, user)
	return ..()

// ---------------------------------------------------------------- doorjack (D54)

/// Doorjack: wyłamuje elektronikę śluz jak sekwencer kryptograficzny, ale ma tylko kilka ładunków
/obj/item/excavation_doorjack
	name = "wytrych do śluz"
	desc = "Płaska karta z obcego metalu z wystającą wiązką igieł. Przyłożona do śluzy przepala jej zamek, ale wytrzyma tylko kilka razy."
	icon = 'icons/obj/card.dmi'
	icon_state = "emag"
	color = "#90ffa0"
	item_state = "card-id"
	lefthand_file = 'icons/mob/inhands/equipment/idcards_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/idcards_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	item_flags = NO_MAT_REDEMPTION | NOBLUDGEON
	item_price = 2000
	/// Ile śluz jeszcze otworzy
	var/charges = 5

/obj/item/excavation_doorjack/examine(mob/user)
	. = ..()
	. += span_notice("Zostało mu [charges] ładunków.")

/obj/item/excavation_doorjack/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(proximity_flag && istype(target, /obj/machinery/door/airlock))
		jack(target, user)

/// Wyłamuje śluzę. Zwraca TRUE, jeśli zużył ładunek.
/obj/item/excavation_doorjack/proc/jack(obj/machinery/door/airlock/airlock, mob/user)
	if(charges <= 0)
		user?.balloon_alert(user, "wyczerpany!")
		return FALSE
	if(!airlock.density || (airlock.obj_flags & EMAGGED) || airlock.operating || !airlock.hasPower() || airlock.protected_door)
		user?.balloon_alert(user, "nic z tego!")
		return FALSE
	charges--
	if(user)
		log_combat(user, airlock, "doorjacked")
	INVOKE_ASYNC(airlock, TYPE_PROC_REF(/atom, emag_act), user)
	if(charges <= 0)
		visible_message(span_warning("Igły [src] stapiają się w bezużyteczną grudkę."))
	return TRUE

// ---------------------------------------------------------------- rękawice szarży (D56)

/// Rękawice szarży: w trybie rzutu klik pustą ręką rzuca noszącego szarżą na cel
/obj/item/clothing/gloves/fingerless/excavation_charge
	name = "rękawice szarży"
	desc = "Grube rękawice ze wzmocnionymi kostkami i dziwnymi dyszami na grzbietach dłoni. Włącz tryb rzutu i kliknij cel pustą ręką, żeby rzucić się na niego szarżą."
	color = "#d08040"
	item_price = 900
	/// Zasięg szarży
	var/charge_range = 5
	/// Jak długo leży trafiony cel
	var/charge_knockdown = 3 SECONDS
	/// Leci właśnie szarżą
	var/charging = FALSE
	/// Kto nosi rękawice
	var/datum/weakref/wearer_ref
	COOLDOWN_DECLARE(charge_cooldown)

/obj/item/clothing/gloves/fingerless/excavation_charge/equipped(mob/user, slot, initial)
	. = ..()
	if(slot == ITEM_SLOT_GLOVES)
		wearer_ref = WEAKREF(user)
		RegisterSignal(user, COMSIG_MOB_CLICKON, PROC_REF(on_click), override = TRUE)
	else
		release_wearer()

/obj/item/clothing/gloves/fingerless/excavation_charge/dropped(mob/user, silent)
	. = ..()
	release_wearer()

/obj/item/clothing/gloves/fingerless/excavation_charge/Destroy()
	release_wearer()
	return ..()

/obj/item/clothing/gloves/fingerless/excavation_charge/proc/release_wearer()
	var/mob/living/wearer = wearer_ref?.resolve()
	wearer_ref = null
	charging = FALSE
	if(wearer)
		UnregisterSignal(wearer, list(COMSIG_MOB_CLICKON, COMSIG_MOVABLE_IMPACT))

/obj/item/clothing/gloves/fingerless/excavation_charge/proc/on_click(mob/living/carbon/source, atom/target, list/modifiers)
	SIGNAL_HANDLER
	if(source.throw_mode == THROW_MODE_DISABLED || source.get_active_held_item())
		return NONE
	if(LAZYACCESS(modifiers, SHIFT_CLICK) || LAZYACCESS(modifiers, CTRL_CLICK) || LAZYACCESS(modifiers, ALT_CLICK) || LAZYACCESS(modifiers, MIDDLE_CLICK))
		return NONE
	if(!isturf(source.loc) || source.buckled || source.incapacitated() || source.resting || charging)
		return NONE
	if(!COOLDOWN_FINISHED(src, charge_cooldown) || get_turf(target) == get_turf(source))
		return NONE
	source.throw_mode_off(THROW_MODE_TOGGLE)
	COOLDOWN_START(src, charge_cooldown, 4 SECONDS)
	charging = TRUE
	source.adjustStaminaLoss(15)
	source.visible_message(span_warning("Dysze rękawic [source] buchają ogniem, a [source] rzuca się szarżą!"), span_danger("Rzucasz się szarżą!"))
	RegisterSignal(source, COMSIG_MOVABLE_IMPACT, PROC_REF(on_impact))
	INVOKE_ASYNC(source, TYPE_PROC_REF(/atom/movable, throw_at), target, charge_range, 2, source, FALSE, FALSE, CALLBACK(src, PROC_REF(charge_end), source), MOVE_FORCE_WEAK)
	return COMSIG_MOB_CANCEL_CLICKON

/obj/item/clothing/gloves/fingerless/excavation_charge/proc/charge_end(mob/living/carbon/source)
	charging = FALSE
	if(source)
		UnregisterSignal(source, COMSIG_MOVABLE_IMPACT)

/obj/item/clothing/gloves/fingerless/excavation_charge/proc/on_impact(mob/living/carbon/source, atom/hit_atom, datum/thrownthing/throwingdatum)
	SIGNAL_HANDLER
	UnregisterSignal(source, COMSIG_MOVABLE_IMPACT)
	charging = FALSE
	if(isliving(hit_atom))
		var/mob/living/victim = hit_atom
		victim.Knockdown(charge_knockdown)
		source.Knockdown(1 SECONDS)
		source.visible_message(span_danger("[source] powala [victim] szarżą!"), span_userdanger("Powalasz [victim] szarżą!"), ignored_mobs = list(victim))
		to_chat(victim, span_userdanger("[source] powala cię szarżą!"))
		log_combat(source, victim, "tackled", "charge gloves")
	else if(hit_atom.density)
		source.Knockdown(2 SECONDS)
		source.visible_message(span_danger("[source] wbija się w [hit_atom]!"), span_userdanger("Wbijasz się w [hit_atom]!"))

// ---------------------------------------------------------------- uprząż grawitacyjna (D57)

#define EXCAVATION_GRAVITY_OFF 0
#define EXCAVATION_GRAVITY_ON 1
#define EXCAVATION_GRAVITY_ZERO 2

/// Uprząż grawitacyjna: noszona na pasie daje noszącemu stałą grawitację albo nieważkość
/obj/item/excavation_gravity_harness
	name = "uprząż grawitacyjna"
	desc = "Uprząż z pasów i ciężkich, ciepłych płytek, noszona w miejscu pasa. Przełącznik na klamrze daje noszącemu własną grawitację albo nieważkość."
	icon = 'icons/obj/clothing/belts.dmi'
	icon_state = "bandolier"
	item_state = "bandolier"
	color = "#8090c0"
	slot_flags = ITEM_SLOT_BELT
	w_class = WEIGHT_CLASS_NORMAL
	item_price = 1000
	actions_types = list(/datum/action/item_action/excavation_gravity)
	/// Tryb uprzęży
	var/mode = EXCAVATION_GRAVITY_OFF
	/// Komu nadano grawitację i jaką (do zdjęcia elementu z tym samym argumentem)
	var/datum/weakref/affected_ref
	var/applied_gravity

/obj/item/excavation_gravity_harness/examine(mob/user)
	. = ..()
	. += span_notice("Tryb: [mode_name()]. Użyj jej w ręce albo przyciskiem akcji, żeby go zmienić.")

/obj/item/excavation_gravity_harness/proc/mode_name()
	switch(mode)
		if(EXCAVATION_GRAVITY_ON)
			return "stała grawitacja"
		if(EXCAVATION_GRAVITY_ZERO)
			return "nieważkość"
	return "wyłączona"

/obj/item/excavation_gravity_harness/attack_self(mob/user)
	cycle_mode(user)

/obj/item/excavation_gravity_harness/ui_action_click(mob/user, datum/actiontype)
	cycle_mode(user)

/obj/item/excavation_gravity_harness/equipped(mob/user, slot, initial)
	. = ..()
	update_gravity(user)

/obj/item/excavation_gravity_harness/dropped(mob/user, silent)
	. = ..()
	clear_gravity()

/obj/item/excavation_gravity_harness/Destroy()
	clear_gravity()
	return ..()

/obj/item/excavation_gravity_harness/proc/cycle_mode(mob/user)
	mode = (mode + 1) % 3
	if(user)
		balloon_alert(user, mode_name())
	update_gravity(ismob(loc) ? loc : null)

/// Nakłada albo zdejmuje grawitację noszącego według trybu
/obj/item/excavation_gravity_harness/proc/update_gravity(mob/living/user)
	clear_gravity()
	if(!istype(user) || user.get_item_by_slot(ITEM_SLOT_BELT) != src || mode == EXCAVATION_GRAVITY_OFF)
		return
	applied_gravity = mode == EXCAVATION_GRAVITY_ON ? 1 : 0
	user.AddElement(/datum/element/forced_gravity, applied_gravity)
	affected_ref = WEAKREF(user)

/obj/item/excavation_gravity_harness/proc/clear_gravity()
	var/mob/living/user = affected_ref?.resolve()
	if(user)
		user.RemoveElement(/datum/element/forced_gravity, applied_gravity)
	affected_ref = null
	applied_gravity = null

/datum/action/item_action/excavation_gravity
	name = "Zmień tryb uprzęży"

#undef EXCAVATION_GRAVITY_OFF
#undef EXCAVATION_GRAVITY_ON
#undef EXCAVATION_GRAVITY_ZERO

// ---------------------------------------------------------------- przypinka „Nadzieja” (D58)

/// Przypinka „Nadzieja”: przypięta do munduru poprawia nastrój
/obj/item/clothing/accessory/excavation_hope
	name = "przypinka „Nadzieja”"
	desc = "Mała, stara przypinka w kształcie serca z wytartym napisem „Nadzieja”. Kto ją nosi, jakoś łatwiej znosi zły dzień."
	icon_state = "bronze_heart"
	item_price = 300

/obj/item/clothing/accessory/excavation_hope/on_uniform_equip(obj/item/clothing/under/U, user)
	var/mob/living/L = user
	if(L?.mind)
		SEND_SIGNAL(L, COMSIG_ADD_MOOD_EVENT, "excavation_hope", /datum/mood_event/excavation_hope)

/obj/item/clothing/accessory/excavation_hope/on_uniform_dropped(obj/item/clothing/under/U, user)
	var/mob/living/L = user
	if(L?.mind)
		SEND_SIGNAL(L, COMSIG_CLEAR_MOOD_EVENT, "excavation_hope")

/datum/mood_event/excavation_hope
	description = "<span class='nicegreen'>Noszę przypinkę „Nadzieja”. Jakoś to będzie.</span>\n"
	mood_change = 3

// ---------------------------------------------------------------- Pogromca smoków (D59, broń do odzyskiwacza)

/// „Pogromca smoków”: ciężki miecz, który rani zwierzęta i bestie znacznie mocniej niż ludzi
/obj/item/claymore/excavation_dragonslayer
	name = "„Pogromca smoków”"
	desc = "Ogromny, wyszczerbiony miecz z wyrytą na głowni sceną walki z ziejącą ogniem bestią. Na ludzi jest za ciężki, ale bestie tnie jak masło."
	color = "#b0a090"
	force = 22
	w_class = WEIGHT_CLASS_BULKY
	item_price = 1500
	/// Dodatkowe obrażenia dla zwierząt i bestii
	var/beast_bonus = 20

/obj/item/claymore/excavation_dragonslayer/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag || !(isanimal(target) || isbasicmob(target)))
		return
	var/mob/living/beast = target
	if(beast.stat == DEAD)
		return
	beast.apply_damage(beast_bonus, BRUTE)

// ---------------------------------------------------------------- narządy zwierząt (D61)

/// Gruczoł pędu: zjedzony daje krótki zryw szybkości
/obj/item/food/excavation_speed_gland
	name = "gruczoł pędu"
	desc = "Skamieniały, ale wciąż jędrny gruczoł jakiegoś szybkiego zwierzęcia. Podobno po zjedzeniu nogi same niosą."
	icon = 'icons/obj/surgery.dmi'
	icon_state = "fugu_gland"
	color = "#ffd060"
	food_reagents = list(/datum/reagent/medicine/ephedrine = 10, /datum/reagent/consumable/nutriment = 2)
	tastes = list("goryczy" = 2, "surowego mięsa" = 1)
	foodtypes = MEAT | RAW
	w_class = WEIGHT_CLASS_TINY

/// Worek wybuchowego pyłu: rzucony pęka z hukiem
/obj/item/excavation_dust_sac
	name = "worek wybuchowego pyłu"
	desc = "Pomarszczony worek z jakiegoś narządu, wypchany drobnym, ciepłym pyłem. Rzucony pęka z hukiem i błyskiem."
	icon = 'icons/obj/surgery.dmi'
	icon_state = "neurotox"
	color = "#ff9040"
	w_class = WEIGHT_CLASS_SMALL
	throwforce = 0
	item_price = 300

/obj/item/excavation_dust_sac/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	. = ..()
	// Złapany worek nie pęka
	if(!isturf(loc))
		return
	burst()

/obj/item/excavation_dust_sac/proc/burst()
	var/turf/T = get_turf(src)
	if(!T)
		return
	visible_message(span_danger("[src] pęka i wybucha chmurą płonącego pyłu!"))
	explosion(T, 0, 0, 1, 3, flame_range = 1)
	qdel(src)

/// Jajo obserwatora: liczy kroki tego, kto je nosi
/obj/item/excavation_watcher_egg
	name = "jajo obserwatora"
	desc = "Skamieniałe jajo o oczku, które cały czas śledzi ruch. Liczy kroki tego, kto je nosi."
	icon = 'icons/obj/food/egg.dmi'
	icon_state = "egg-purple"
	w_class = WEIGHT_CLASS_TINY
	item_price = 200
	/// Policzone kroki
	var/steps = 0
	/// Kogo kroki liczy
	var/datum/weakref/carrier_ref

/obj/item/excavation_watcher_egg/examine(mob/user)
	. = ..()
	. += span_notice("Oczko pokazuje liczbę: [steps].")

/obj/item/excavation_watcher_egg/equipped(mob/user, slot, initial)
	. = ..()
	set_carrier(user)

/obj/item/excavation_watcher_egg/dropped(mob/user, silent)
	. = ..()
	set_carrier(null)

/obj/item/excavation_watcher_egg/Destroy()
	set_carrier(null)
	return ..()

/obj/item/excavation_watcher_egg/proc/set_carrier(mob/user)
	var/mob/old = carrier_ref?.resolve()
	if(old == user)
		return
	if(old)
		UnregisterSignal(old, COMSIG_MOVABLE_MOVED)
	carrier_ref = user ? WEAKREF(user) : null
	if(user)
		RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_step))

/obj/item/excavation_watcher_egg/proc/on_step(atom/movable/source, atom/old_loc, dir, forced)
	SIGNAL_HANDLER
	if(!forced && isturf(source.loc))
		steps++

// ---------------------------------------------------------------- hak z liną (D62)

/// Hak z liną: wbija się w ścianę albo coś ciężkiego w zasięgu i przyciąga do niego trzymającego
/obj/item/excavation_grapple
	name = "hak z liną"
	desc = "Trójzębny hak na cienkiej, niezwykle mocnej linie. Wyceluj nim w ścianę albo coś ciężkiego w zasięgu, a lina przyciągnie cię do celu."
	icon = 'icons/obj/guns/magic.dmi'
	icon_state = "hook"
	item_state = "chain"
	lefthand_file = 'icons/mob/inhands/weapons/melee_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/melee_righthand.dmi'
	color = "#c0c0a0"
	w_class = WEIGHT_CLASS_NORMAL
	item_price = 800
	/// Zasięg liny
	var/grapple_range = 7
	COOLDOWN_DECLARE(grapple_cooldown)

/obj/item/excavation_grapple/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(proximity_flag)
		return
	grapple(user, target)

/// Przyciąga trzymającego do celu. Zwraca TRUE, jeśli lina chwyciła.
/obj/item/excavation_grapple/proc/grapple(mob/living/user, atom/target)
	if(!istype(user) || !isturf(user.loc) || user.buckled)
		return FALSE
	if(!COOLDOWN_FINISHED(src, grapple_cooldown))
		user.balloon_alert(user, "zwijasz jeszcze linę!")
		return FALSE
	var/turf/target_turf = get_turf(target)
	var/atom/movable/movable_target = target
	var/anchored_target = isclosedturf(target) || (istype(movable_target) && movable_target.anchored && movable_target.density)
	if(!target_turf || !anchored_target || get_dist(user, target_turf) > grapple_range || !(target_turf in view(grapple_range, user)))
		user.balloon_alert(user, "hak nie ma się czego chwycić!")
		return FALSE
	COOLDOWN_START(src, grapple_cooldown, 3 SECONDS)
	playsound(user, 'sound/weapons/batonextend.ogg', 50, TRUE)
	user.Beam(target_turf, icon_state = "chain", time = 1 SECONDS, maxdistance = grapple_range + 1)
	user.visible_message(span_notice("[user] zarzuca hak i przyciąga się do [target]."), span_notice("Hak chwyta, a lina ciągnie cię do celu."))
	// Słaba siła: lina przyciąga, a nie rzuca o ścianę (przy mocniejszej throw_impact paraliżuje i rani)
	INVOKE_ASYNC(user, TYPE_PROC_REF(/atom/movable, throw_at), target_turf, get_dist(user, target_turf), 2, user, FALSE, FALSE, null, MOVE_FORCE_WEAK)
	return TRUE

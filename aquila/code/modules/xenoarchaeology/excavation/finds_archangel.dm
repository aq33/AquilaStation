// AQUILA - wykopaliska (nauka, PR B, XA4 partia 4): znaleziska z pomysłów Archangela i Cadii (D33–D37).
// Bez nazw i lore Games Workshop: zasłona (przeskok), całun koszmaru (strach i cień), pancerz z żywego metalu
// (sam się naprawia), obce laski uzdrowienia i ożywienia, ostrze z duchem gracza (leczy albo wysysa nosiciela).
// Działanie napisane od nowa na istniejących mechanikach. Sprite'y z gry (Bay finds.dmi CC-BY-SA 3.0, tg/Bee
// cloaks.dmi, armor, magic.dmi, items_and_weapons.dmi; CC-BY-SA 3.0), przebarwione.

// ---------------------------------------------------------------- zasłona (D33)

/// Zasłona: przenosi trzymającego na wskazane pole w zasięgu wzroku i na chwilę ukrywa go w cieniu
/obj/item/excavation_veil
	name = "zasłona"
	desc = "Płaski dysk z ciemnego kamienia, owinięty strzępem tkaniny, która nie odbija światła. Wskaż nim miejsce w zasięgu wzroku, a znajdziesz się tam."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "unknown3"
	color = "#606080"
	w_class = WEIGHT_CLASS_SMALL
	item_price = 1200
	/// Największa odległość przeskoku
	var/jump_range = 7
	COOLDOWN_DECLARE(jump_cooldown)

/obj/item/excavation_veil/examine(mob/user)
	. = ..()
	if(!COOLDOWN_FINISHED(src, jump_cooldown))
		. += span_notice("Tkanina jeszcze drży po ostatnim przeskoku.")

/obj/item/excavation_veil/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(proximity_flag)
		return
	jump(user, get_turf(target))

/// Przenosi trzymającego na pole. Zwraca TRUE, jeśli się udało.
/obj/item/excavation_veil/proc/jump(mob/living/user, turf/destination)
	if(!istype(user) || !destination)
		return FALSE
	if(!COOLDOWN_FINISHED(src, jump_cooldown))
		user.balloon_alert(user, "zasłona jeszcze drży!")
		return FALSE
	if(get_dist(user, destination) > jump_range || !(destination in view(jump_range, user)) || is_blocked_turf(destination, TRUE))
		user.balloon_alert(user, "nie tam!")
		return FALSE
	if(!do_teleport(user, destination, 0, asoundin = 'sound/effects/phasein.ogg', channel = TELEPORT_CHANNEL_BLUESPACE))
		return FALSE
	COOLDOWN_START(src, jump_cooldown, 20 SECONDS)
	// Cały cykl w jednej animacji: ukrycie mija także wtedy, gdy zasłona zniknie w międzyczasie
	animate(user, alpha = 40, time = 0.5 SECONDS)
	animate(time = 3.5 SECONDS)
	animate(alpha = 255, time = 1 SECONDS)
	return TRUE

// ---------------------------------------------------------------- całun koszmaru (D34)

/// Całun koszmaru: noszony w cieniu ukrywa właściciela, a na żądanie budzi lęk w ludziach wokół
/obj/item/clothing/neck/cloak/excavation_nightmare
	name = "całun koszmaru"
	desc = "Ciężki, postrzępiony całun w kolorze nocnego nieba. W ciemności zdaje się wciągać noszącego w cień, a ci, którzy go widzą, czują nagły lęk."
	color = "#2a2238"
	item_price = 1000
	actions_types = list(/datum/action/item_action/excavation_nightmare)
	/// Kto nosi całun
	var/datum/weakref/wearer_ref
	/// Czy noszący jest teraz ukryty
	var/hiding = FALSE
	COOLDOWN_DECLARE(scare_cooldown)

/obj/item/clothing/neck/cloak/excavation_nightmare/Destroy()
	stop_hiding()
	return ..()

/obj/item/clothing/neck/cloak/excavation_nightmare/equipped(mob/user, slot, initial)
	. = ..()
	if(slot == ITEM_SLOT_NECK)
		wearer_ref = WEAKREF(user)
		START_PROCESSING(SSobj, src)
	else
		stop_hiding()

/obj/item/clothing/neck/cloak/excavation_nightmare/dropped(mob/user, silent)
	. = ..()
	stop_hiding()

/obj/item/clothing/neck/cloak/excavation_nightmare/process(delta_time)
	var/mob/living/wearer = wearer_ref?.resolve()
	if(!wearer || wearer.get_item_by_slot(ITEM_SLOT_NECK) != src)
		stop_hiding()
		return
	var/turf/T = get_turf(wearer)
	var/dark = T && T.get_lumcount() < 0.2
	if(dark == hiding)
		return
	hiding = dark
	animate(wearer, alpha = dark ? 70 : 255, time = 1 SECONDS)

/obj/item/clothing/neck/cloak/excavation_nightmare/proc/stop_hiding()
	STOP_PROCESSING(SSobj, src)
	var/mob/living/wearer = wearer_ref?.resolve()
	wearer_ref = null
	if(wearer && hiding)
		animate(wearer, alpha = 255, time = 1 SECONDS)
	hiding = FALSE

/obj/item/clothing/neck/cloak/excavation_nightmare/ui_action_click(mob/user, datum/actiontype)
	scare(user)

/// Budzi lęk w ludziach wokół noszącego. Zwraca liczbę przestraszonych.
/obj/item/clothing/neck/cloak/excavation_nightmare/proc/scare(mob/living/user)
	if(!COOLDOWN_FINISHED(src, scare_cooldown))
		user.balloon_alert(user, "całun jeszcze nie odpoczął!")
		return 0
	COOLDOWN_START(src, scare_cooldown, 1 MINUTES)
	playsound(user, 'sound/hallucinations/wail.ogg', 40, TRUE)
	user.visible_message(span_warning("Całun [user] rozwiewa się, a cienie wokół na chwilę gęstnieją."), span_notice("Rozpościerasz całun i wypuszczasz z niego koszmar."))
	var/scared = 0
	for(var/mob/living/carbon/human/victim in view(4, user))
		if(victim == user || victim.stat != CONSCIOUS)
			continue
		victim.confused = max(victim.confused, 5)
		victim.Jitter(10)
		SEND_SIGNAL(victim, COMSIG_ADD_MOOD_EVENT, "excavation_nightmare", /datum/mood_event/excavation_nightmare)
		to_chat(victim, span_userdanger("Ogarnia cię paraliżujący lęk, a cienie zdają się po ciebie sięgać!"))
		scared++
	return scared

/datum/action/item_action/excavation_nightmare
	name = "Wypuść koszmar"

/datum/mood_event/excavation_nightmare
	description = "<span class='boldwarning'>Widziałem coś w cieniach. Coś, co patrzyło prosto na mnie.</span>\n"
	mood_change = -3
	timeout = 2 MINUTES

// ---------------------------------------------------------------- pancerz z żywego metalu (D35)

/// Pancerz z żywego metalu: sam zasklepia uszkodzenia
/obj/item/clothing/suit/armor/vest/excavation_living_metal
	name = "pancerz z żywego metalu"
	desc = "Pancerz z ciemnego, lekko połyskującego metalu, który powoli płynie pod palcami. Zarysowania i dziury same się zasklepiają."
	color = "#6a8a7c"
	armor = list("melee" = 35, "bullet" = 30, "laser" = 30, "energy" = 30, "bomb" = 30, "bio" = 0, "rad" = 0, "fire" = 50, "acid" = 50, "stamina" = 30)
	item_price = 1500
	/// Ile wytrzymałości odzyskuje na sekundę
	var/regen_rate = 2

/obj/item/clothing/suit/armor/vest/excavation_living_metal/take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armour_penetration)
	. = ..()
	// Pracuje tylko, gdy jest co naprawiać
	if(!QDELETED(src) && obj_integrity < max_integrity)
		START_PROCESSING(SSobj, src)

/obj/item/clothing/suit/armor/vest/excavation_living_metal/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/clothing/suit/armor/vest/excavation_living_metal/process(delta_time)
	regenerate(regen_rate * delta_time)

/// Zasklepia uszkodzenia
/obj/item/clothing/suit/armor/vest/excavation_living_metal/proc/regenerate(amount)
	if(obj_integrity >= max_integrity)
		STOP_PROCESSING(SSobj, src)
		return
	obj_integrity = min(max_integrity, obj_integrity + amount)
	if(obj_integrity >= max_integrity)
		STOP_PROCESSING(SSobj, src)
	if(damaged_clothes && obj_integrity >= max_integrity)
		update_clothes_damaged_state(FALSE)
		if(ismob(loc))
			to_chat(loc, span_notice("[src] zasklepia ostatnie uszkodzenia."))

// ---------------------------------------------------------------- obce laski (D36)

/// Obca laska uzdrowienia: laska uzdrowienia w obcym kształcie
/obj/item/gun/magic/staff/healing/excavation
	name = "obca laska uzdrowienia"
	desc = "Długa laska z zielonym kryształem osadzonym w obcym metalu. Jej pociski leczą rany, a nawet przywracają zmarłych."
	color = "#80ffb0"
	item_price = 2000

/// Obca laska ożywienia: laska ożywienia w obcym kształcie
/obj/item/gun/magic/staff/animate/excavation
	name = "obca laska ożywienia"
	desc = "Laska z ciemnego metalu, po której pełzną drobne iskry. Przedmioty trafione jej pociskiem ożywają i rzucają się na najbliższych."
	color = "#c080ff"
	item_price = 1500

// ---------------------------------------------------------------- ostrze z duchem (D37)

/// Ostrze z duchem: budzi się w nim duch gracza, który może leczyć nosiciela albo wysysać z niego siły dla mocniejszych cięć
/obj/item/excavation_possessed_blade
	name = "szepczące ostrze"
	desc = "Stary miecz o falistym ostrzu. Kiedy go trzymasz, masz wrażenie, że ktoś w nim nasłuchuje."
	icon = 'icons/obj/items_and_weapons.dmi'
	icon_state = "talking_sword"
	item_state = "talking_sword"
	lefthand_file = 'icons/mob/inhands/weapons/swords_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/swords_righthand.dmi'
	color = "#c0a0ff"
	hitsound = 'sound/weapons/rapierhit.ogg'
	slot_flags = ITEM_SLOT_BELT | ITEM_SLOT_BACK
	w_class = WEIGHT_CLASS_BULKY
	sharpness = IS_SHARP
	force = 18
	throwforce = 10
	attack_verb = list("tnie", "rąbie", "kroi")
	item_price = 2000
	/// Duch w ostrzu
	var/mob/living/simple_animal/shade/spirit
	/// Czy duch wysysa nosiciela (zamiast go leczyć)
	var/draining = FALSE
	/// Trwa szukanie ducha
	var/polling = FALSE

/obj/item/excavation_possessed_blade/Destroy()
	STOP_PROCESSING(SSobj, src)
	if(spirit)
		to_chat(spirit, span_userdanger("Ostrze pęka, a ty rozpraszasz się w nicość!"))
		QDEL_NULL(spirit)
	return ..()

/obj/item/excavation_possessed_blade/relaymove(mob/user)
	return

/obj/item/excavation_possessed_blade/examine(mob/user)
	. = ..()
	if(spirit)
		. += span_notice(draining ? "Ostrze pulsuje głodnym blaskiem." : "Od ostrza bije łagodne ciepło.")
	else
		. += span_notice("Użyj go w ręce, żeby spróbować obudzić to, co w nim drzemie.")

/obj/item/excavation_possessed_blade/attack_self(mob/living/user)
	if(spirit || polling)
		return
	if(!(GLOB.ghost_role_flags & GHOSTROLE_STATION_SENTIENCE))
		to_chat(user, span_notice("Coś w ostrzu drży, ale nie chce się obudzić. Spróbuj później."))
		return
	to_chat(user, span_notice("Próbujesz obudzić ducha ostrza..."))
	INVOKE_ASYNC(src, PROC_REF(awaken), user)

/obj/item/excavation_possessed_blade/proc/awaken(mob/living/user)
	polling = TRUE
	var/list/mob/dead/observer/candidates = pollGhostCandidates("Chcesz zagrać jako duch w starożytnym ostrzu, które trzyma [user.real_name]?", ROLE_SPECTRAL_BLADE, null, 10 SECONDS, ignore_category = POLL_IGNORE_SPECTRAL_BLADE)
	polling = FALSE
	if(QDELETED(src) || spirit)
		return
	if(!LAZYLEN(candidates))
		to_chat(user, span_notice("Ostrze milczy. Może spróbuj później."))
		return
	var/mob/dead/observer/candidate = pick(candidates)
	spirit = new(src)
	spirit.ckey = candidate.ckey
	spirit.fully_replace_character_name(null, "Duch ostrza")
	spirit.status_flags |= GODMODE
	spirit.copy_languages(user, LANGUAGE_MASTER)
	spirit.update_atom_languages()
	var/datum/action/excavation_spirit_mode/mode_action = new(src)
	mode_action.Grant(spirit)
	to_chat(spirit, span_boldnotice("Jesteś duchem uwięzionym w starożytnym ostrzu. Możesz mówić do tego, kto cię trzyma. Przyciskiem akcji wybierasz, czy go leczysz, czy wysysasz z niego siły, żeby ostrze cięło mocniej."))
	to_chat(user, span_notice("Ostrze drży w twojej dłoni. Coś się w nim obudziło."))
	START_PROCESSING(SSobj, src)

/// Przełącza ducha między leczeniem a wysysaniem nosiciela
/obj/item/excavation_possessed_blade/proc/toggle_mode()
	draining = !draining
	force = draining ? 26 : initial(force)
	var/mob/living/holder = loc
	if(istype(holder))
		to_chat(holder, draining ? span_warning("Ostrze robi się zimne i głodne. Czujesz, jak wysysa z ciebie siły.") : span_notice("Od ostrza bije łagodne ciepło."))
	if(spirit)
		to_chat(spirit, draining ? span_notice("Wysysasz siły nosiciela. Ostrze tnie mocniej.") : span_notice("Leczysz nosiciela."))

/obj/item/excavation_possessed_blade/process(delta_time)
	if(!spirit)
		return PROCESS_KILL
	var/mob/living/holder = loc
	if(!istype(holder) || holder.stat == DEAD || !(src in holder.held_items))
		return
	if(draining)
		holder.adjustBruteLoss(0.5 * delta_time)
	else
		holder.adjustBruteLoss(-0.5 * delta_time)
		holder.adjustFireLoss(-0.5 * delta_time)

/// Przycisk ducha: leczenie albo wysysanie nosiciela
/datum/action/excavation_spirit_mode
	name = "Lecz albo wysysaj nosiciela"
	icon_icon = 'icons/mob/actions/actions_spells.dmi'
	button_icon_state = "spell_default"

/datum/action/excavation_spirit_mode/Trigger()
	if(!..())
		return FALSE
	var/obj/item/excavation_possessed_blade/blade = target
	if(istype(blade))
		blade.toggle_mode()
	return TRUE

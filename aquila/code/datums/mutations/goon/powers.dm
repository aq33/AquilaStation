// AQUILA - moce genetyczne z Goonstation (code/modules/medical/genetics/bioEffects/powers.dm)
// i Przenikanie z CEV-Eris (code/modules/genetics/mutations_T4.dm, human_powers.dm).
// Ikony przycisków: goon/icons/mob/genetics_powers.dmi (CC BY-NC-SA 3.0, opis w goon/README.md).

/// Złoto i mięso z Dotyku Midasa są tylko na wierzchu: przedmiot nie zmienia materiału
#define TRAIT_AQ_MIDAS_TOUCHED "aq_midas_touched"
/// Kolor złota z Dotyku Midasa (jak złoty materiał)
#define AQ_MIDAS_GOLD_COLOR "#f0c838"
/// Kolor mięsa z nieudanego Dotyku Midasa
#define AQ_MIDAS_FLESH_COLOR "#c4625a"

// ---------------------------------------------------------------------------
// Masowe wymioty (Mass Emesis + Acidic Mass Emesis)
// ---------------------------------------------------------------------------

/datum/mutation/aq_mass_emesis
	name = "Masowe wymioty"
	desc = "Pozwala nosicielowi wyrzucić ustami wszystkie chemikalia z organizmu."
	quality = POSITIVE
	text_gain_indication = "<span class='warning'>Robi ci się niedobrze.</span>"
	text_lose_indication = "<span class='notice'>Od razu ci lepiej!</span>"
	instability = 20
	difficulty = 12
	power_coeff = 1
	energy_coeff = 1
	action_path = /datum/action/cooldown/spell/pointed/aq_mass_emesis
	conflicts = list(/datum/mutation/aq_mass_emesis/acid)

/datum/mutation/aq_mass_emesis/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	update_power()

/datum/mutation/aq_mass_emesis/modify()
	. = ..()
	update_power()

/datum/mutation/aq_mass_emesis/proc/update_power()
	var/datum/action/cooldown/spell/pointed/aq_mass_emesis/spell = action_power
	if(istype(spell))
		spell.stream_range = 3 * GET_MUTATION_POWER(src)

/datum/mutation/aq_mass_emesis/acid
	name = "Kwasowe masowe wymioty"
	desc = "Pozwala nosicielowi wyrzucić ustami wszystkie chemikalia z organizmu, dorzucając do nich kwas i rad."
	instability = 35
	locked = TRUE
	action_path = /datum/action/cooldown/spell/pointed/aq_mass_emesis/acid
	conflicts = list(/datum/mutation/aq_mass_emesis)

/datum/action/cooldown/spell/pointed/aq_mass_emesis
	name = "Masowe wymioty"
	desc = "Wyrzucasz z ust strumień na kilka kratek przed sobą. Wszystko, co masz we krwi, ląduje na podłodze i na ludziach w tej linii."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "bigpuke"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 30 SECONDS
	check_flags = AB_CHECK_CONSCIOUS
	spell_requirements = NONE
	antimagic_flags = NONE
	active_msg = "Czujesz, jak coś podchodzi ci do gardła..."
	deactive_msg = "Przełykasz to z powrotem."
	/// Na ile kratek sięga strumień
	var/stream_range = 3
	/// Odczynniki dodawane do strumienia (typ = ilość)
	var/list/extra_reagents

/datum/action/cooldown/spell/pointed/aq_mass_emesis/acid
	name = "Kwasowe masowe wymioty"
	desc = "Wyrzucasz z ust strumień kwasu, radu i wszystkiego, co masz we krwi, na kilka kratek przed sobą."
	cooldown_time = 35 SECONDS
	extra_reagents = list(/datum/reagent/toxin/acid/fluacid = 10, /datum/reagent/uranium/radium = 5)

/datum/action/cooldown/spell/pointed/aq_mass_emesis/can_cast_spell(feedback = TRUE)
	. = ..()
	if(!.)
		return
	if(!iscarbon(owner))
		return FALSE
	if(!get_location_accessible(owner, BODY_ZONE_PRECISE_MOUTH))
		if(feedback)
			to_chat(owner, "<span class='warning'>Coś zasłania ci usta!</span>")
		return FALSE

/datum/action/cooldown/spell/pointed/aq_mass_emesis/is_valid_target(atom/cast_on)
	return get_turf(cast_on) != get_turf(owner)

/datum/action/cooldown/spell/pointed/aq_mass_emesis/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/user = owner
	var/turf/start = get_turf(user)
	var/list/affected_turfs = list()
	for(var/turf/line_turf as anything in getline(start, get_turf(cast_on)))
		if(line_turf == start)
			continue
		if(get_dist(start, line_turf) > stream_range)
			break
		if(line_turf.density || isspaceturf(line_turf) || is_blocked_turf(line_turf, TRUE))
			break
		affected_turfs += line_turf
	for(var/reagent_type in extra_reagents)
		user.reagents.add_reagent(reagent_type, extra_reagents[reagent_type])
	user.visible_message("<span class='danger'>[user] wyrzuca z siebie potężny strumień wymiocin!</span>", \
		"<span class='userdanger'>Wyrzucasz z siebie potężny strumień wymiocin!</span>")
	user.log_message("used [name] with [user.reagents.log_list()]", LOG_ATTACK)
	playsound(user, 'sound/effects/splat.ogg', 50, TRUE)
	user.adjust_nutrition(-20)
	if(length(affected_turfs))
		var/share = 1 / length(affected_turfs)
		for(var/turf/hit_turf as anything in affected_turfs)
			new /obj/effect/decal/cleanable/vomit(hit_turf)
			if(!user.reagents.total_volume)
				continue
			user.reagents.reaction(hit_turf, TOUCH, share)
			for(var/atom/movable/thing as anything in hit_turf)
				if(isliving(thing) || isitem(thing))
					user.reagents.reaction(thing, TOUCH, share)
	user.reagents.clear_reagents()

// ---------------------------------------------------------------------------
// Duchowa wędrówka (Spectral Ascent)
// ---------------------------------------------------------------------------

/datum/mutation/aq_spectral_ascent
	name = "Duchowa wędrówka"
	desc = "Pozwala nosicielowi na krótko opuścić ciało jako duch. Ciało czeka w tym czasie bezwładne."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Czujesz, że twoja dusza zrobiła się giętka.</span>"
	text_lose_indication = "<span class='notice'>Twoja dusza znów jest mocno zakotwiczona.</span>"
	instability = 40
	difficulty = 16
	energy_coeff = 1
	action_path = /datum/action/cooldown/spell/aq_spectral_ascent

/datum/action/cooldown/spell/aq_spectral_ascent
	name = "Duchowa wędrówka"
	desc = "Na 30 sekund opuszczasz ciało jako duch, który przenika przez ściany. Ciało leży w tym czasie bezwładne."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "ghost_ascend"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 2 MINUTES
	check_flags = AB_CHECK_CONSCIOUS
	spell_requirements = NONE
	antimagic_flags = NONE
	sound = 'sound/magic/ethereal_enter.ogg'
	/// Jak długo trwa wędrówka
	var/duration = 30 SECONDS
	/// Jak daleko od ciała może odejść duch
	var/max_distance = 15

/datum/action/cooldown/spell/aq_spectral_ascent/can_cast_spell(feedback = TRUE)
	. = ..()
	if(!.)
		return
	if(!iscarbon(owner) || !owner.key || !isturf(owner.loc))
		return FALSE

/datum/action/cooldown/spell/aq_spectral_ascent/cast(atom/cast_on)
	. = ..()
	new /mob/camera/aq_spectral(get_turf(owner), owner, duration, max_distance)

/// Duch z Duchowej wędrówki: niewidzialny, przenika ściany, słyszy i widzi, ale niczego nie dotyka i nie mówi
/mob/camera/aq_spectral
	name = "duch"
	real_name = "duch"
	desc = "Dusza, która na chwilę wyszła z ciała."
	icon = 'icons/mob/mob.dmi'
	icon_state = "ghost"
	alpha = 150
	invisibility = INVISIBILITY_OBSERVER
	see_in_dark = 8
	lighting_alpha = LIGHTING_PLANE_ALPHA_MOSTLY_VISIBLE
	can_hear_init = TRUE
	/// Ciało, do którego duch wraca
	var/mob/living/carbon/body
	/// Jak daleko od ciała może odejść
	var/max_distance = 15
	/// Czy już wraca (żeby nie wrócić dwa razy)
	var/returning = FALSE
	/// Przycisk powrotu do ciała
	var/datum/action/innate/aq_spectral_return/return_action
	/// Najwcześniejszy czas następnego kroku
	var/next_step = 0

/mob/camera/aq_spectral/Initialize(mapload, mob/living/carbon/new_body, duration = 30 SECONDS, distance = 15)
	. = ..()
	if(!istype(new_body) || !new_body.key)
		return INITIALIZE_HINT_QDEL
	body = new_body
	max_distance = distance
	RegisterSignal(body, COMSIG_MOB_DEATH, PROC_REF(on_body_death))
	RegisterSignal(body, COMSIG_PARENT_QDELETING, PROC_REF(on_body_deleted))
	return_action = new(src)
	return_action.Grant(src)
	body.visible_message("<span class='warning'>[body] nagle wiotczeje i osuwa się bezwładnie.</span>")
	body.Unconscious(duration, ignore_canstun = TRUE) // ciało bez gracza ma leżeć także u odpornych na ogłuszenie
	key = body.key
	to_chat(src, "<span class='notice'>Wychodzisz z ciała. Masz [DisplayTimeText(duration)], możesz odejść najwyżej [max_distance] kratek. Przycisk na pasku sprowadza cię z powrotem.</span>")
	addtimer(CALLBACK(src, PROC_REF(return_to_body)), duration)

/mob/camera/aq_spectral/Destroy()
	QDEL_NULL(return_action)
	// Usunięty z zewnątrz (np. przez admina) - gracz nie może utknąć bez ciała
	if(!returning && key && !QDELETED(body))
		body.key = key
		body.SetUnconscious(0, ignore_canstun = TRUE)
	if(body)
		UnregisterSignal(body, list(COMSIG_MOB_DEATH, COMSIG_PARENT_QDELETING))
		body = null
	return ..()

/mob/camera/aq_spectral/Move(NewLoc, Dir = 0)
	if(world.time < next_step)
		return FALSE
	var/turf/destination = get_turf(NewLoc)
	var/turf/body_turf = get_turf(body)
	if(!destination || !body_turf || destination.z != body_turf.z || get_dist(destination, body_turf) > max_distance)
		return FALSE
	if(destination.flags_1 & NOJAUNT_1)
		return FALSE
	abstract_move(destination)
	if(Dir)
		setDir(Dir)
	next_step = world.time + 1.5
	return TRUE

/mob/camera/aq_spectral/ClickOn(atom/A, params)
	var/list/modifiers = params2list(params)
	if(modifiers["shift"])
		examinate(A)

/mob/camera/aq_spectral/say(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language = null, ignore_spam = FALSE, forced = null)
	to_chat(src, "<span class='warning'>Jako duch nie wydobędziesz z siebie głosu.</span>")

/mob/camera/aq_spectral/proc/on_body_death(datum/source, gibbed)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(return_to_body))

/mob/camera/aq_spectral/proc/on_body_deleted(datum/source)
	SIGNAL_HANDLER
	body = null
	INVOKE_ASYNC(src, PROC_REF(return_to_body))

/// Kończy wędrówkę: gracz wraca do ciała, a gdy ciała już nie ma, zostaje zwykłym duchem
/mob/camera/aq_spectral/proc/return_to_body()
	if(returning || QDELETED(src))
		return
	returning = TRUE
	if(QDELETED(body))
		ghostize(FALSE)
	else
		if(key)
			body.key = key
		body.SetUnconscious(0, ignore_canstun = TRUE)
		to_chat(body, "<span class='notice'>Wracasz do swojego ciała.</span>")
		playsound(body, 'sound/magic/ethereal_exit.ogg', 30, TRUE)
	qdel(src)

/datum/action/innate/aq_spectral_return
	name = "Powrót do ciała"
	desc = "Kończysz wędrówkę i wracasz do swojego ciała."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "ghost_ascend"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"

/datum/action/innate/aq_spectral_return/Activate()
	var/mob/camera/aq_spectral/spirit = owner
	if(istype(spirit))
		spirit.return_to_body()

// ---------------------------------------------------------------------------
// Fotokineza i erebokineza (Photokinesis / Erebokinesis)
// ---------------------------------------------------------------------------

/datum/mutation/aq_photokinesis
	name = "Fotokineza"
	desc = "Pozwala nosicielowi wytworzyć w wybranym miejscu silne źródło światła."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Wszystko wydaje się za ciemne!</span>"
	text_lose_indication = "<span class='notice'>Jest za jasno!</span>"
	instability = 10
	locked = TRUE
	power_coeff = 1
	energy_coeff = 1
	action_path = /datum/action/cooldown/spell/pointed/aq_photokinesis
	/// Kolor światła, losowany raz na mutację
	var/glow_color

/datum/mutation/aq_photokinesis/New(class_ = MUT_OTHER, timer, datum/mutation/copymut)
	. = ..()
	glow_color = rgb(rand(128, 255), rand(128, 255), rand(128, 255))

/datum/mutation/aq_photokinesis/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	update_power()

/datum/mutation/aq_photokinesis/modify()
	. = ..()
	update_power()

/datum/mutation/aq_photokinesis/proc/update_power()
	var/datum/action/cooldown/spell/pointed/aq_photokinesis/spell = action_power
	if(!istype(spell))
		return
	spell.glow_color = glow_color
	spell.strength = GET_MUTATION_POWER(src)

/datum/action/cooldown/spell/pointed/aq_photokinesis
	name = "Fotokineza"
	desc = "Zapalasz w wybranym miejscu mocne światło na około pół minuty."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "photokinesis"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 1 MINUTES
	check_flags = AB_CHECK_CONSCIOUS
	spell_requirements = NONE
	antimagic_flags = NONE
	aim_assist = FALSE
	sound = 'sound/magic/charge.ogg'
	active_msg = "Zbierasz w dłoniach światło..."
	deactive_msg = "Światło rozprasza się między palcami."
	/// Kolor światła
	var/glow_color = COLOR_WHITE
	/// Mnożnik zasięgu i czasu
	var/strength = 1

/datum/action/cooldown/spell/pointed/aq_photokinesis/is_valid_target(atom/cast_on)
	return !!get_turf(cast_on)

/datum/action/cooldown/spell/pointed/aq_photokinesis/cast(atom/cast_on)
	. = ..()
	owner.visible_message("<span class='warning'><b>[owner]</b> unosi ręce w górę!</span>")
	new /obj/effect/dummy/lighting_obj(get_turf(cast_on), 5 * strength, 1.5, glow_color, 30 SECONDS * strength)

/datum/mutation/aq_erebokinesis
	name = "Erebokineza"
	desc = "Pozwala nosicielowi zgasić całe światło w wybranym miejscu."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Wszystko wydaje się za jasne!</span>"
	text_lose_indication = "<span class='notice'>Jest za ciemno!</span>"
	instability = 25
	locked = TRUE
	power_coeff = 1
	energy_coeff = 1
	action_path = /datum/action/cooldown/spell/pointed/aq_erebokinesis
	/// Promień pola ciemności, losowany raz na mutację
	var/field_size
	/// Czas trwania pola, losowany raz na mutację
	var/field_time

/datum/mutation/aq_erebokinesis/New(class_ = MUT_OTHER, timer, datum/mutation/copymut)
	. = ..()
	field_size = rand(4, 6)
	field_time = rand(10, 30) SECONDS

/datum/mutation/aq_erebokinesis/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	update_power()

/datum/mutation/aq_erebokinesis/modify()
	. = ..()
	update_power()

/datum/mutation/aq_erebokinesis/proc/update_power()
	var/datum/action/cooldown/spell/pointed/aq_erebokinesis/spell = action_power
	if(!istype(spell))
		return
	spell.field_size = field_size * GET_MUTATION_POWER(src)
	spell.field_time = field_time * GET_MUTATION_POWER(src)

/datum/action/cooldown/spell/pointed/aq_erebokinesis
	name = "Erebokineza"
	desc = "Tworzysz w wybranym miejscu pole ciemności, przez które nie przebija żadna lampa."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "erebokinesis"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 1 MINUTES
	check_flags = AB_CHECK_CONSCIOUS
	spell_requirements = NONE
	antimagic_flags = NONE
	aim_assist = FALSE
	sound = 'sound/magic/curse.ogg'
	active_msg = "Ściągasz do siebie mrok..."
	deactive_msg = "Mrok się rozwiewa."
	/// Promień pola
	var/field_size = 5
	/// Czas trwania pola
	var/field_time = 20 SECONDS

/datum/action/cooldown/spell/pointed/aq_erebokinesis/is_valid_target(atom/cast_on)
	return !!get_turf(cast_on)

/datum/action/cooldown/spell/pointed/aq_erebokinesis/cast(atom/cast_on)
	. = ..()
	owner.visible_message("<span class='warning'><b>[owner]</b> unosi ręce w górę!</span>")
	new /obj/effect/dummy/lighting_obj(get_turf(cast_on), field_size, -3, COLOR_WHITE, field_time)

// ---------------------------------------------------------------------------
// Rozpłynięcie (Self Biomass Manipulation / Dissolve)
// ---------------------------------------------------------------------------

/datum/mutation/aq_melt
	name = "Rozpłynięcie"
	desc = "Pozwala nosicielowi zamienić na chwilę komórki ciała w ciecz."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Czujesz się dziwnie galaretowato.</span>"
	text_lose_indication = "<span class='notice'>Znów czujesz się zwarty.</span>"
	instability = 25
	difficulty = 12
	energy_coeff = 1
	synchronizer_coeff = 1
	action_path = /datum/action/cooldown/spell/jaunt/ethereal_jaunt/aq_melt

/datum/mutation/aq_melt/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	update_power()

/datum/mutation/aq_melt/modify()
	. = ..()
	update_power()

/datum/mutation/aq_melt/proc/update_power()
	var/datum/action/cooldown/spell/jaunt/ethereal_jaunt/aq_melt/spell = action_power
	if(istype(spell))
		spell.synchronized = GET_MUTATION_SYNCHRONIZER(src) < 1

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/aq_melt
	name = "Rozpłyń się"
	desc = "Na kilka sekund zamieniasz się w kałużę, której nikt nie widzi. Bez synchronizatora gubisz przy tym cały ekwipunek."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "melt"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 2 MINUTES
	cooldown_reduction_per_rank = 0
	check_flags = AB_CHECK_CONSCIOUS
	antimagic_flags = NONE
	sound = 'sound/effects/blobattack.ogg'
	exit_jaunt_sound = 'sound/effects/splat.ogg'
	jaunt_duration = 5 SECONDS
	/// Czy mutacja jest zsynchronizowana (chroni ekwipunek)
	var/synchronized = FALSE
	/// Szansa na nieudane rozpłynięcie (%)
	var/misfire_chance = 10

/datum/action/cooldown/spell/jaunt/ethereal_jaunt/aq_melt/cast(mob/living/cast_on)
	if(iscarbon(cast_on))
		lose_belongings(cast_on, prob(misfire_chance))
	return ..()

/// Cena rozpłynięcia: bez synchronizatora wypada ekwipunek albo narząd, z nim czasem jedna rzecz
/datum/action/cooldown/spell/jaunt/ethereal_jaunt/aq_melt/proc/lose_belongings(mob/living/carbon/user, misfire)
	if(!synchronized)
		to_chat(user, "<span class='userdanger'>Wszystko, co miałeś przy sobie, spada z ciebie, gdy się rozpływasz!</span>")
		user.unequip_everything()
		if(!misfire)
			return
		var/list/organs = list()
		for(var/slot in list(ORGAN_SLOT_APPENDIX, ORGAN_SLOT_LIVER, ORGAN_SLOT_STOMACH))
			var/obj/item/organ/organ = user.getorganslot(slot)
			if(organ)
				organs += organ
		if(!length(organs))
			return
		var/obj/item/organ/lost = pick(organs)
		lost.Remove(user)
		lost.forceMove(get_turf(user))
		user.log_message("lost [lost] to a misfire of [name]", LOG_ATTACK)
		to_chat(user, "<span class='userdanger'>Rozpływasz się... prawie cały. Ups.</span>")
		return
	if(!misfire)
		return
	var/list/held = user.get_equipped_items(TRUE) + user.held_items
	list_clear_nulls(held)
	for(var/obj/item/item as anything in held)
		if(HAS_TRAIT(item, TRAIT_NODROP))
			held -= item
	if(!length(held))
		return
	var/obj/item/dropped = pick(held)
	if(user.dropItemToGround(dropped))
		to_chat(user, "<span class='warning'>[dropped] wypada ci, gdy się rozpływasz!</span>")

// ---------------------------------------------------------------------------
// Dotyk Midasa (Midas Touch)
// ---------------------------------------------------------------------------

/datum/mutation/aq_midas
	name = "Dotyk Midasa"
	desc = "Pozwala nosicielowi pozłacać przedmioty samym dotykiem. Złoto zostaje na wierzchu, w środku przedmiot się nie zmienia."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Twoje palce lśnią i błyszczą.</span>"
	text_lose_indication = "<span class='notice'>Twoje palce wracają do normy.</span>"
	instability = 20
	difficulty = 12
	power_coeff = 1
	energy_coeff = 1
	synchronizer_coeff = 1
	action_path = /datum/action/cooldown/spell/pointed/aq_midas

/datum/mutation/aq_midas/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	update_power()

/datum/mutation/aq_midas/modify()
	. = ..()
	update_power()

/datum/mutation/aq_midas/proc/update_power()
	var/datum/action/cooldown/spell/pointed/aq_midas/spell = action_power
	if(!istype(spell))
		return
	spell.strong = GET_MUTATION_POWER(src) > 1
	spell.misfire_chance = 15 * GET_MUTATION_SYNCHRONIZER(src)

/datum/action/cooldown/spell/pointed/aq_midas
	name = "Dotyk Midasa"
	desc = "Dotykasz przedmiot w ręce albo tuż obok, a ten pokrywa się złotem. Mocniejsza mutacja pozłaca też meble i maszyny."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "midas"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 30 SECONDS
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED
	spell_requirements = NONE
	antimagic_flags = NONE
	cast_range = 1
	aim_assist = FALSE
	active_msg = "Twoje palce zaczynają błyszczeć..."
	deactive_msg = "Blask znika z twoich palców."
	/// Czy pozłaca też meble i maszyny
	var/strong = FALSE
	/// Szansa, że zamiast złota wyjdzie mięso (%)
	var/misfire_chance = 15

/datum/action/cooldown/spell/pointed/aq_midas/is_valid_target(atom/cast_on)
	var/obj/target = cast_on
	if(!isobj(target) || iseffect(target) || (target.resistance_flags & INDESTRUCTIBLE) || HAS_TRAIT(target, TRAIT_AQ_MIDAS_TOUCHED))
		to_chat(owner, "<span class='warning'>Nie dasz rady tego pozłocić!</span>")
		return FALSE
	if(isitem(target))
		var/obj/item/item = target
		if(item.item_flags & ABSTRACT)
			to_chat(owner, "<span class='warning'>Nie dasz rady tego pozłocić!</span>")
			return FALSE
		return TRUE
	if(!strong)
		to_chat(owner, "<span class='warning'>Twój dotyk jest za słaby na coś tak dużego.</span>")
		return FALSE
	return TRUE

/datum/action/cooldown/spell/pointed/aq_midas/cast(atom/cast_on)
	. = ..()
	aq_midas_transmute(cast_on, owner, prob(misfire_chance))

/// Pozłaca przedmiot (albo pokrywa go mięsem przy nieudanym użyciu). Sam wygląd: materiał i wartość się nie zmieniają.
/proc/aq_midas_transmute(obj/target, mob/user, misfire = FALSE)
	ADD_TRAIT(target, TRAIT_AQ_MIDAS_TOUCHED, GENETIC_MUTATION)
	if(misfire)
		target.add_atom_colour(AQ_MIDAS_FLESH_COLOR, FIXED_COLOUR_PRIORITY)
		target.desc = "[target.desc] Całość pokrywa warstwa żywego mięsa."
		user?.visible_message("<span class='warning'>[user] dotyka [target], a ten pokrywa się warstwą mięsa!</span>")
		playsound(target, 'sound/effects/splat.ogg', 40, TRUE)
		return
	target.add_atom_colour(AQ_MIDAS_GOLD_COLOR, FIXED_COLOUR_PRIORITY)
	target.desc = "[target.desc] Całość lśni szczerym złotem."
	user?.visible_message("<span class='warning'>[user] dotyka [target], a ten zamienia się w złoto!</span>")
	playsound(target, 'sound/effects/magic.ogg', 40, TRUE)

// ---------------------------------------------------------------------------
// Przenikanie (CEV-Eris: Phazing)
// ---------------------------------------------------------------------------

/datum/mutation/aq_phazing
	name = "Przenikanie"
	desc = "Pozwala nosicielowi powoli przeniknąć przez ścianę albo inną stałą przeszkodę."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Ściany wokół ciebie wydają się dziwnie cienkie.</span>"
	text_lose_indication = "<span class='notice'>Ściany znów są twarde jak zawsze.</span>"
	instability = 50
	difficulty = 16
	locked = TRUE
	energy_coeff = 1
	action_path = /datum/action/cooldown/spell/aq_phaze

/datum/action/cooldown/spell/aq_phaze
	name = "Przeniknij"
	desc = "Stajesz przodem do ściany albo przeszkody i przez 15 sekund powoli się w nią wsuwasz, żeby wyjść po drugiej stronie. Nie przejdziesz w próżnię."
	icon_icon = 'goon/icons/mob/genetics_powers.dmi'
	button_icon_state = "dimensionshift"
	button_icon = 'aquila/icons/mob/actions/tlo_puste.dmi'
	background_icon_state = "puste"
	cooldown_time = 1 MINUTES
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_IMMOBILE
	spell_requirements = NONE
	antimagic_flags = NONE
	/// Jak długo trwa przenikanie
	var/phase_time = 15 SECONDS
	/// Czy właśnie przenika
	var/phasing = FALSE

/datum/action/cooldown/spell/aq_phaze/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	var/reason = aq_phaze_blocked_reason(owner, owner.dir)
	if(phasing)
		reason = "Już przenikasz!"
	if(reason)
		to_chat(owner, "<span class='warning'>[reason]</span>")
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/aq_phaze/cast(atom/cast_on)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(phase_through), owner, owner.dir)

/datum/action/cooldown/spell/aq_phaze/proc/phase_through(mob/living/user, direction)
	var/turf/front = get_step(user, direction)
	var/atom/obstacle = aq_phaze_obstacle(front)
	if(!obstacle)
		return
	phasing = TRUE
	user.visible_message("<span class='warning'>[user] zaczyna powoli wsuwać się w [obstacle]!</span>", \
		"<span class='notice'>Zaczynasz przenikać przez [obstacle]...</span>")
	var/start_x = user.pixel_x
	var/start_y = user.pixel_y
	var/offset_x = (direction & EAST) ? 32 : ((direction & WEST) ? -32 : 0)
	var/offset_y = (direction & NORTH) ? 32 : ((direction & SOUTH) ? -32 : 0)
	animate(user, pixel_x = start_x + offset_x, pixel_y = start_y + offset_y, time = phase_time, easing = LINEAR_EASING, flags = ANIMATION_END_NOW)
	var/success = do_after(user, phase_time, FALSE, obstacle)
	animate(user, pixel_x = start_x, pixel_y = start_y, time = 0, flags = ANIMATION_END_NOW)
	phasing = FALSE
	if(QDELETED(user))
		return
	var/reason = aq_phaze_blocked_reason(user, direction)
	if(!success || reason)
		to_chat(user, "<span class='warning'>Wysuwasz się z powrotem. [reason || "Coś ci przerwało."]</span>")
		return
	var/turf/exit = get_step(front, direction)
	user.forceMove(exit)
	playsound(exit, 'sound/effects/phasein.ogg', 25, TRUE)
	user.visible_message("<span class='warning'>[user] wyłania się z [obstacle]!</span>", \
		"<span class='notice'>Wychodzisz po drugiej stronie.</span>")

/// Pierwsza przeszkoda na polu przed nosicielem: sama ściana albo gęsty obiekt (bez mobów)
/proc/aq_phaze_obstacle(turf/front)
	if(!front)
		return null
	if(front.density)
		return front
	for(var/obj/thing in front)
		if(thing.density)
			return thing
	return null

/// Powód, dla którego nie da się przeniknąć w danym kierunku, albo null, gdy się da
/proc/aq_phaze_blocked_reason(mob/living/user, direction)
	if(!isturf(user.loc))
		return "Musisz stać na podłodze."
	var/turf/front = get_step(user, direction)
	var/atom/obstacle = aq_phaze_obstacle(front)
	if(!obstacle)
		return "Przed tobą nie ma przez co przenikać."
	var/obj/obstacle_obj = obstacle
	if(istype(front, /turf/closed/indestructible) || (isobj(obstacle) && (obstacle_obj.resistance_flags & INDESTRUCTIBLE)))
		return "Tej przeszkody nic nie przeniknie."
	var/turf/exit = get_step(front, direction)
	if(!exit || exit.density || isspaceturf(exit) || is_blocked_turf(exit, TRUE))
		return "Po drugiej stronie nie ma miejsca."
	if((front.flags_1 & NOJAUNT_1) || (exit.flags_1 & NOJAUNT_1))
		return "Nieziemska siła nie pozwala ci tu przeniknąć."
	var/area/exit_area = get_area(exit)
	var/area/user_area = get_area(user)
	if(exit_area?.teleport_restriction == TELEPORT_ALLOW_NONE || user_area?.teleport_restriction == TELEPORT_ALLOW_NONE)
		return "Jakaś tępa, wszechobecna siła nie pozwala ci tu przeniknąć."
	var/datum/gas_mixture/exit_air = exit.return_air()
	if(!exit_air || exit_air.return_pressure() < HAZARD_LOW_PRESSURE)
		return "Po drugiej stronie czujesz próżnię. Nie przenikniesz tam."
	return null

#undef AQ_MIDAS_GOLD_COLOR
#undef AQ_MIDAS_FLESH_COLOR

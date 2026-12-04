// AQUILA - mutacje pasywne i wady z Goonstation (code/modules/medical/genetics/bioEffects/beneficial.dm,
// harmful.dm, useless.dm) oraz Nadwrażliwość elektromagnetyczna z vgstation (code/modules/dna/genes/disabilities.dm).

/// Mgła umysłu: tej postaci nie da się obejrzeć
#define TRAIT_AQ_MIND_HAZE "aq_mind_haze"

// ---------------------------------------------------------------------------
// Odwrócony słuch (Antitemporal / Leisurely / Hurried Inner Ear)
// ---------------------------------------------------------------------------

/// Mnożnik prędkości dźwięków słyszanych przez moba (ujemny = od tyłu)
/mob/living/carbon/var/aq_heard_pitch = 1

/mob/living/carbon/playsound_local(turf/turf_source, soundin, vol as num, vary, frequency, falloff_exponent = SOUND_FALLOFF_EXPONENT, channel = 0, pressure_affected = TRUE, sound/S, max_distance, falloff_distance = SOUND_DEFAULT_FALLOFF_DISTANCE, distance_multiplier = 1, use_reverb = TRUE, volume_pref)
	if(aq_heard_pitch == 1)
		return ..()
	// playsound() daje wszystkim słuchaczom ten sam obiekt /sound, więc po wysłaniu oddajemy mu jego częstotliwość
	var/original_frequency = S?.frequency
	var/base_frequency = frequency
	if(!base_frequency)
		if(vary)
			base_frequency = get_rand_frequency()
		else if(original_frequency)
			base_frequency = original_frequency
		else
			base_frequency = 1
	. = ..(turf_source, soundin, vol, TRUE, base_frequency * aq_heard_pitch, falloff_exponent, channel, pressure_affected, S, max_distance, falloff_distance, distance_multiplier, use_reverb, volume_pref)
	if(S)
		S.frequency = original_frequency

/datum/mutation/aq_inner_ear
	name = "Odwrócony słuch"
	desc = "Ucho wewnętrzne nosiciela cofa się w czasie, przez co wszystkie dźwięki słyszy od tyłu."
	quality = MINOR_NEGATIVE
	text_gain_indication = "<span class='notice'>Zaczynasz słyszeć wszystko od tyłu.</span>"
	text_lose_indication = "<span class='notice'>Już nie słyszysz wszystkiego od tyłu.</span>"
	/// O ile mnoży prędkość słyszanych dźwięków
	var/pitch = -1

/datum/mutation/aq_inner_ear/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	owner.aq_heard_pitch *= pitch

/datum/mutation/aq_inner_ear/on_losing(mob/living/carbon/owner)
	if(..())
		return TRUE
	owner.aq_heard_pitch /= pitch

/datum/mutation/aq_inner_ear/slow
	name = "Leniwe ucho"
	desc = "Ucho wewnętrzne nosiciela zwalnia, przez co wszystkie dźwięki słyszy wolniej i niżej."
	text_gain_indication = "<span class='notice'>Wszystko brzmi wolniej i niżej.</span>"
	text_lose_indication = "<span class='notice'>Dźwięki wracają do normalnej prędkości.</span>"
	pitch = 0.5
	conflicts = list(/datum/mutation/aq_inner_ear/fast)

/datum/mutation/aq_inner_ear/fast
	name = "Pośpieszne ucho"
	desc = "Ucho wewnętrzne nosiciela przetwarza dźwięki za szybko, przez co wszystko słyszy szybciej i wyżej."
	text_gain_indication = "<span class='notice'>Wszystko brzmi szybciej i wyżej.</span>"
	text_lose_indication = "<span class='notice'>Dźwięki wracają do normalnej prędkości.</span>"
	pitch = 2
	conflicts = list(/datum/mutation/aq_inner_ear/slow)

// ---------------------------------------------------------------------------
// Pseudonekroza (Pseudonecrosis)
// ---------------------------------------------------------------------------

/datum/mutation/aq_pseudonecrosis
	name = "Pseudonekroza"
	desc = "Komórki nosiciela udają stan śmierci: skanery i oględziny pokazują trupa, choć nosiciel żyje i działa normalnie."
	quality = MINOR_NEGATIVE
	text_gain_indication = "<span class='notice'>Twoja skóra robi się zimna i woskowa.</span>"
	text_lose_indication = "<span class='notice'>Do twojej skóry wraca ciepło.</span>"
	mutation_traits = list(TRAIT_FAKEDEATH)

// ---------------------------------------------------------------------------
// Pole elektromagnetyczne (Electromagnetic Field) + Nadwrażliwość elektromagnetyczna (vg)
// ---------------------------------------------------------------------------

/datum/mutation/aq_emp_field
	name = "Pole elektromagnetyczne"
	desc = "Nosiciel wytwarza wokół siebie małe, losowe impulsy elektromagnetyczne."
	quality = NEGATIVE
	text_gain_indication = "<span class='warning'>Czujesz się mocniej związany z polami elektromagnetycznymi.</span>"
	text_lose_indication = "<span class='notice'>Czujesz się mniej związany z polami elektromagnetycznymi.</span>"
	synchronizer_coeff = 1
	/// Szansa na impuls przy każdym cyklu życia (%)
	var/pulse_chance = 10
	/// Jak daleko od nosiciela może trafić impuls
	var/pulse_radius = 2

/datum/mutation/aq_emp_field/on_life()
	if(!prob(pulse_chance * GET_MUTATION_SYNCHRONIZER(src)))
		return
	aq_emp_field_pulse()

/// Jeden impuls: zwykle na pobliskim polu, czasem pod samym nosicielem
/datum/mutation/aq_emp_field/proc/aq_emp_field_pulse()
	var/turf/center = get_turf(owner)
	if(!center)
		return
	var/turf/target = center
	if(!prob(5))
		target = locate(clamp(center.x + rand(-pulse_radius, pulse_radius), 1, world.maxx), clamp(center.y + rand(-pulse_radius, pulse_radius), 1, world.maxy), center.z)
	if(!target)
		return
	new /obj/effect/temp_visual/emp/pulse(target)
	for(var/atom/thing as anything in target)
		thing.emp_act(EMP_LIGHT)
	return target

/datum/mutation/aq_emp_hypersensitivity
	name = "Nadwrażliwość elektromagnetyczna"
	desc = "Układ nerwowy nosiciela wyłapuje pola elektromagnetyczne, więc impulsy EMP ranią go dużo mocniej niż innych."
	quality = NEGATIVE
	text_gain_indication = "<span class='warning'>Czujesz brzęczenie każdego urządzenia wokół siebie.</span>"
	text_lose_indication = "<span class='notice'>Brzęczenie urządzeń cichnie.</span>"
	synchronizer_coeff = 1

/datum/mutation/aq_emp_hypersensitivity/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	RegisterSignal(owner, COMSIG_ATOM_EMP_ACT, PROC_REF(on_emp))

/datum/mutation/aq_emp_hypersensitivity/on_losing(mob/living/carbon/owner)
	if(..())
		return TRUE
	UnregisterSignal(owner, COMSIG_ATOM_EMP_ACT)

/datum/mutation/aq_emp_hypersensitivity/proc/on_emp(datum/source, severity)
	SIGNAL_HANDLER
	var/heavy = (severity == EMP_HEAVY)
	var/sync = GET_MUTATION_SYNCHRONIZER(src)
	owner.adjustFireLoss((heavy ? 15 : 7) * sync)
	owner.Jitter(heavy ? 20 : 10)
	owner.stuttering = max(owner.stuttering, heavy ? 10 : 5)
	if(heavy)
		owner.Paralyze(3 SECONDS * sync)
	to_chat(owner, "<span class='userdanger'>Impuls elektromagnetyczny przeszywa ci nerwy!</span>")

// ---------------------------------------------------------------------------
// Pole mutagenne (Mutagenic Field + High-Power Mutagenic Field)
// ---------------------------------------------------------------------------

/datum/mutation/aq_mutagenic_field
	name = "Pole mutagenne"
	desc = "Nosiciel emituje słabe promieniowanie, przez które od czasu do czasu sam mutuje."
	quality = NEGATIVE
	text_gain_indication = "<span class='warning'>Twoje ciało zaczyna się dziwnie wyginać i skręcać!</span>"
	text_lose_indication = "<span class='notice'>Przestajesz się wyginać i skręcać. Co za ulga...</span>"
	conflicts = list(/datum/mutation/aq_mutagenic_field/strong)
	/// Szansa na mutację przy każdym cyklu życia (%)
	var/mutate_chance = 1
	/// Czy mutuje też ludzi obok
	var/affect_others = FALSE
	/// Zasięg mutowania innych
	var/field_range = 2
	/// Jakie mutacje daje pole (losowane raz na mutację)
	var/rolled_quality = POSITIVE | NEGATIVE | MINOR_NEGATIVE

/datum/mutation/aq_mutagenic_field/New(class_ = MUT_OTHER, timer, datum/mutation/copymut)
	. = ..()
	if(prob(25))
		rolled_quality = prob(5) ? POSITIVE : (NEGATIVE | MINOR_NEGATIVE)

/datum/mutation/aq_mutagenic_field/on_life()
	if(!prob(mutate_chance))
		return
	aq_mutagenic_pulse()

/// Daje losową mutację nosicielowi (a w mocnej wersji też ludziom obok)
/datum/mutation/aq_mutagenic_field/proc/aq_mutagenic_pulse()
	owner.easy_randmut(rolled_quality)
	if(!affect_others)
		return
	for(var/mob/living/carbon/victim in range(field_range, owner))
		if(victim != owner)
			victim.easy_randmut(rolled_quality)

/datum/mutation/aq_mutagenic_field/strong
	name = "Silne pole mutagenne"
	desc = "Nosiciel emituje silne promieniowanie, przez które mutuje on sam i wszyscy wokół niego."
	locked = TRUE
	affect_others = TRUE
	conflicts = list(/datum/mutation/aq_mutagenic_field)

// ---------------------------------------------------------------------------
// Mgła umysłu (Meta-Neural Haze)
// ---------------------------------------------------------------------------

/datum/mutation/aq_mind_haze
	name = "Mgła umysłu"
	desc = "Mózg nosiciela wysyła fale, przez które bardzo trudno mu się przyjrzeć."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Twoje myśli zasnuwa przyjemna mgła.</span>"
	text_lose_indication = "<span class='notice'>Mgła w twojej głowie się rozwiewa.</span>"
	instability = 30
	difficulty = 14
	mutation_traits = list(TRAIT_AQ_MIND_HAZE, TRAIT_UNKNOWN_APPEARANCE)

/mob/living/carbon/human/examine(mob/user)
	if(user != src && !isobserver(user) && HAS_TRAIT(src, TRAIT_AQ_MIND_HAZE))
		return list("<span class='notice'>Próbujesz się przyjrzeć, ale wzrok ciągle ześlizguje się z tej postaci.</span>")
	return ..()

// ---------------------------------------------------------------------------
// Noir
// ---------------------------------------------------------------------------

/datum/mutation/aq_noir
	name = "Noir"
	desc = "Wokół nosiciela powstaje aura, która wyrównuje fotony tak, że wygląda on zupełnie szaro. Mocniejsza odmiana szarzy też wszystko, co nosiciel widzi."
	quality = MINOR_NEGATIVE
	text_gain_indication = "<span class='notice'>Czujesz chromatyczny ból.</span>"
	text_lose_indication = "<span class='notice'>Kolory wokół ciebie wracają do normy.</span>"
	power_coeff = 1
	/// Czy szarzy też widok nosiciela
	var/grey_vision = FALSE

/datum/mutation/aq_noir/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	owner.add_filter("aq_noir", 10, color_matrix_filter(color_matrix_saturation(0)))
	update_vision()

/datum/mutation/aq_noir/modify()
	. = ..()
	update_vision()

/datum/mutation/aq_noir/on_losing(mob/living/carbon/owner)
	if(..())
		return TRUE
	owner.remove_filter("aq_noir")
	if(grey_vision)
		owner.remove_client_colour(/datum/client_colour/monochrome)
		grey_vision = FALSE

/datum/mutation/aq_noir/proc/update_vision()
	if(!owner)
		return
	var/want_grey = GET_MUTATION_POWER(src) > 1
	if(want_grey == grey_vision)
		return
	grey_vision = want_grey
	if(grey_vision)
		owner.add_client_colour(/datum/client_colour/monochrome)
	else
		owner.remove_client_colour(/datum/client_colour/monochrome)

// ---------------------------------------------------------------------------
// Metabolizm plazmy (Plasma Metabolism)
// ---------------------------------------------------------------------------

/datum/mutation/aq_plasma_metabolism
	name = "Metabolizm plazmy"
	desc = "Ciało nosiciela potrafi przyswajać stałą i ciekłą plazmę, zamieniając ją w ładunek elektryczny."
	quality = POSITIVE
	text_gain_indication = "<span class='notice'>Nagle masz straszną ochotę na plazmę...</span>"
	text_lose_indication = "<span class='notice'>Głód fioletu ustępuje.</span>"
	instability = 20
	locked = TRUE
	/// Przyswojona plazma
	var/stored = 0
	/// Plazma od ostatniego beknięcia
	var/burp_counter = 0
	/// Kiedy ostatnio przyswoił plazmę
	var/last_absorb = 0
	/// Najwcześniejszy czas następnego wyładowania
	var/next_discharge = 0
	/// Najwcześniejszy czas następnego beknięcia
	var/next_burp = 0
	/// Szansa, że wyładowanie pójdzie w powietrze zamiast do ogniwa (%)
	var/wild_arc_chance = 15
	/// Poziom świecenia oczu (0-2)
	var/eye_level = 0
	/// Światło świecących oczu
	var/obj/effect/dummy/lighting_obj/moblight/eye_glow

/datum/mutation/aq_plasma_metabolism/on_acquiring(mob/living/carbon/owner)
	if(..())
		return TRUE
	RegisterSignal(owner, COMSIG_PARENT_ATTACKBY, PROC_REF(on_attackby))

/datum/mutation/aq_plasma_metabolism/on_losing(mob/living/carbon/owner)
	if(..())
		return TRUE
	UnregisterSignal(owner, COMSIG_PARENT_ATTACKBY)
	QDEL_NULL(eye_glow)
	eye_level = 0

/// Kliknięcie siebie plazmą w ręce = zjedzenie kawałka
/datum/mutation/aq_plasma_metabolism/proc/on_attackby(datum/source, obj/item/item, mob/user, params)
	SIGNAL_HANDLER
	if(user != owner || !aq_plasma_food_value(item))
		return
	INVOKE_ASYNC(src, PROC_REF(aq_eat_plasma), item)
	return COMPONENT_NO_AFTERATTACK

/// Ile plazmy daje kawałek tego przedmiotu (0 = to nie plazma)
/datum/mutation/aq_plasma_metabolism/proc/aq_plasma_food_value(obj/item/item)
	if(istype(item, /obj/item/stack/sheet/mineral/plasma))
		return 10
	if(istype(item, /obj/item/stack/ore/plasma))
		return 5
	return 0

/datum/mutation/aq_plasma_metabolism/proc/aq_eat_plasma(obj/item/stack/food)
	var/value = aq_plasma_food_value(food)
	if(!value || !food.use(1))
		return FALSE
	owner.visible_message("<span class='notice'>[owner] chrupie kawałek plazmy.</span>", \
		"<span class='notice'>Chrupiesz kawałek plazmy. Pyszne!</span>")
	playsound(owner, 'sound/items/eatfood.ogg', 40, TRUE)
	aq_gain_plasma(value)
	return TRUE

/datum/mutation/aq_plasma_metabolism/proc/aq_gain_plasma(amount)
	stored = min(stored + amount, 60)
	burp_counter += amount
	last_absorb = world.time
	if(burp_counter > 20 && world.time >= next_burp)
		burp_counter = 0
		next_burp = world.time + 5 SECONDS
		owner.emote("burp")
		var/turf/burp_turf = get_turf(owner)
		burp_turf?.atmos_spawn_air("plasma=2;TEMP=[T20C]")
	update_eyes()

/datum/mutation/aq_plasma_metabolism/on_life()
	// ciekła plazma we krwi nie truje, tylko jest przyswajana
	var/datum/reagent/liquid = owner.reagents.has_reagent(/datum/reagent/toxin/plasma)
	if(liquid)
		var/amount = liquid.volume
		owner.reagents.remove_reagent(/datum/reagent/toxin/plasma, amount)
		aq_gain_plasma(amount)
	if(stored < 10)
		if(world.time > last_absorb + 10 SECONDS)
			stored = max(0, stored - 0.5)
			update_eyes()
		return
	if(world.time < next_discharge || prob(20))
		return
	aq_discharge()

/// Wyładowanie: ładuje ogniwo przy sobie, a gdy nie ma czego ładować, prąd strzela w pobliski przedmiot
/datum/mutation/aq_plasma_metabolism/proc/aq_discharge()
	next_discharge = world.time + 7 SECONDS
	stored -= 5
	update_eyes()
	if(!prob(wild_arc_chance))
		for(var/obj/item/stock_parts/cell/cell in owner.GetAllContents())
			if(cell.charge >= cell.maxcharge)
				continue
			cell.give(500)
			to_chat(owner, "<span class='notice'>[cell] cicho iskrzy!</span>")
			playsound(owner, "sparks", 50, TRUE)
			return cell
	to_chat(owner, "<span class='warning'>Prąd nie ma gdzie uciec i strzela ci z palców!</span>")
	do_sparks(2, TRUE, owner)
	var/list/targets = list()
	for(var/obj/item/thing in oview(3, owner))
		targets += thing
	if(length(targets))
		owner.Beam(pick(targets), icon_state = "lightning[rand(1, 12)]", time = 5, maxdistance = 4)

/datum/mutation/aq_plasma_metabolism/proc/update_eyes()
	var/new_level = stored >= 15 ? 2 : (stored >= 1 ? 1 : 0)
	if(new_level == eye_level)
		return
	eye_level = new_level
	QDEL_NULL(eye_glow)
	if(eye_level)
		eye_glow = owner.mob_light(eye_level + 0.5, eye_level * 0.5, LIGHT_COLOR_PURPLE)

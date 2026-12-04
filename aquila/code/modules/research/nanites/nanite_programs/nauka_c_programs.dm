/*
 * NAUKA C: nowe programy nanitów.
 * - BeeStation/BeeStation-Hornet#9216 („Nanitemania”): ostrze, wampiryczna synteza, sygnalizator, odbiornik radiowy, przełącznik skórny.
 * - Monkestation (monkestation/code/modules/research/nanites): czujniki krwi i odżywienia z regułami, piramida, Hive, S.L.O.,
 *   grawitacja, macka-iniektor, dotlenienie, spowolnienie, filtr słuchu.
 * - Citadel-Station-13: protokół synergii. HippieStation: czujnik emotek.
 * Kod AGPLv3, sprite ostrza z Bee (CC BY-SA 3.0). Klasa magazynu (NANITE_PROTOCOL_STORAGE) jest u nas wyłączona, więc
 * wszystkie nowe protokoły są w klasie replikacji (decyzja D2): nosiciel ma jeden aktywny protokół.
 */

// ---------------------------------------------------------------------------
// Ostrze z nanitów (Bee)
// ---------------------------------------------------------------------------
/datum/nanite_program/armblade
	name = "Ostrze z nanitów"
	desc = "Po aktywacji nanity formują wokół ramienia nosiciela ostre ostrze."
	use_rate = 1
	rogue_types = list(/datum/nanite_program/necrotic, /datum/nanite_program/skin_decay)
	/// Ponowne włączenie najwcześniej po tym czasie (Bee: activate_cooldown)
	var/activate_cooldown = 10 SECONDS
	var/next_activate = 0
	var/obj/item/melee/arm_blade/nanite/blade

/datum/nanite_program/armblade/activate()
	if(world.time < next_activate)
		return
	next_activate = world.time + activate_cooldown
	return ..()

/// Restart z timera, który wypadł w trakcie cooldownu, czeka do końca cooldownu (bazowe on_process by go wyzerowało)
/datum/nanite_program/armblade/on_process()
	if(!activated && timer_restart_next && world.time > timer_restart_next && world.time < next_activate)
		timer_restart_next = next_activate
	return ..()

/datum/nanite_program/armblade/enable_passive_effect()
	. = ..()
	if(blade)
		QDEL_NULL(blade)
	if(!host_mob)
		return
	blade = new(host_mob, TRUE)
	host_mob.dropItemToGround(host_mob.get_active_held_item())
	if(!host_mob.put_in_hands(blade))
		to_chat(host_mob, span_danger("Czujesz przeszywający ból, gdy nanitom nie udaje się uformować ostrza!"))
		host_mob.adjustBruteLoss(10)
		QDEL_NULL(blade)
		return
	host_mob.visible_message(span_danger("Wokół ramienia [host_mob] błyskawicznie formuje się metaliczne ostrze!"), span_warning("Wokół twojego ramienia szybko formuje się ostrze z nanitów!"))

/datum/nanite_program/armblade/disable_passive_effect()
	. = ..()
	if(blade)
		host_mob?.visible_message(span_danger("Metaliczne ostrze na ramieniu [host_mob] cofa się i rozpada!"), span_warning("Twoje ostrze z nanitów rozpada się."))
		QDEL_NULL(blade)

/datum/nanite_program/armblade/on_mob_remove()
	. = ..()
	QDEL_NULL(blade)

/obj/item/melee/arm_blade/nanite
	name = "metaliczne ostrze"
	desc = "Nanity uformowały wokół twojego ramienia niezwykle ostre ostrze. Auć."
	icon = 'aquila/icons/obj/nanites/nanite_blade.dmi'
	icon_state = "nanite_blade"
	item_state = "nanite_blade"
	lefthand_file = 'aquila/icons/mob/inhands/nanites/nanite_blade_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/nanites/nanite_blade_righthand.dmi'
	force = 20

// ---------------------------------------------------------------------------
// Wampiryczna synteza (Bee)
// ---------------------------------------------------------------------------
/datum/nanite_program/vampire
	name = "Wampiryczna synteza"
	desc = "Nanity zużywają krew nosiciela, by replikować się znacznie szybciej. Nie mają wbudowanego ogranicznika."
	use_rate = -0.75
	rogue_types = list(/datum/nanite_program/toxic)

/datum/nanite_program/vampire/check_conditions()
	if(!iscarbon(host_mob) || host_mob.blood_volume <= 0)
		return FALSE
	if(ishuman(host_mob))
		var/mob/living/carbon/human/host_human = host_mob
		if(host_human.dna?.species && (NOBLOOD in host_human.dna.species.species_traits))
			return FALSE
	return ..()

/datum/nanite_program/vampire/active_effect()
	host_mob.blood_volume = max(host_mob.blood_volume - 1.5, 0)

// ---------------------------------------------------------------------------
// Zdalny sygnalizator i odbiornik (Bee)
// ---------------------------------------------------------------------------
/datum/nanite_program/signaler
	name = "Zdalny sygnalizator"
	desc = "Nanity wysyłają impuls do wszystkich zdalnych sygnalizatorów na danej częstotliwości i kodzie."
	can_trigger = TRUE
	trigger_cost = 10
	trigger_cooldown = 5
	rogue_types = list(/datum/nanite_program/glitch)
	var/datum/radio_frequency/radio_connection

/datum/nanite_program/signaler/register_extra_settings()
	. = ..()
	extra_settings[NES_SIGNAL_FREQUENCY] = new /datum/nanite_extra_setting/number(FREQ_SIGNALER, MIN_FREQ, MAX_FREQ)
	extra_settings[NES_SIGNAL_CODE] = new /datum/nanite_extra_setting/number(DEFAULT_SIGNALER_CODE, 1, 100)

/datum/nanite_program/signaler/on_trigger(comm_message)
	var/datum/nanite_extra_setting/frequency = extra_settings[NES_SIGNAL_FREQUENCY]
	var/datum/nanite_extra_setting/code = extra_settings[NES_SIGNAL_CODE]
	radio_connection = SSradio.return_frequency(frequency.get_value())
	if(!radio_connection)
		return
	var/datum/signal/signal = new(list("code" = code.get_value()))
	radio_connection.post_signal(null, signal, RADIO_SIGNALER)
	host_mob?.investigate_log("'s nanites sent a remote signal on [format_frequency(frequency.get_value())]/[code.get_value()] at [AREACOORD(host_mob)].", INVESTIGATE_NANITES)

/**
 * Pośrednik radiowy dla odbiornika nanitów. SSradio woła `receive_signal(datum/signal)`, a u nas ta nazwa jest
 * zajęta przez sygnały nanitów (`/datum/nanite_program/proc/receive_signal(code, source)`), więc odbiornik rejestruje
 * w SSradio ten datum zamiast siebie.
 */
/datum/nanite_radio_listener
	var/datum/nanite_program/sensor/receiver/program
	var/frequency

/datum/nanite_radio_listener/New(datum/nanite_program/sensor/receiver/_program, _frequency)
	program = _program
	frequency = _frequency
	SSradio.add_object(src, frequency, RADIO_SIGNALER)

/datum/nanite_radio_listener/Destroy()
	SSradio.remove_object(src, frequency)
	program = null
	return ..()

/datum/nanite_radio_listener/proc/receive_signal(datum/signal/signal)
	return program?.radio_signal_received(signal)

/datum/nanite_program/sensor/receiver
	name = "Odbiornik zdalnych sygnałów"
	desc = "Nanity odbierają sygnały ze zdalnych sygnalizatorów i zamieniają je na sygnały nanitów."
	var/datum/nanite_radio_listener/listener

/datum/nanite_program/sensor/receiver/register_extra_settings()
	. = ..()
	extra_settings[NES_SIGNAL_FREQUENCY] = new /datum/nanite_extra_setting/number(FREQ_SIGNALER, MIN_FREQ, MAX_FREQ)
	extra_settings[NES_SIGNAL_CODE] = new /datum/nanite_extra_setting/number(DEFAULT_SIGNALER_CODE, 1, 100)

/datum/nanite_program/sensor/receiver/enable_passive_effect()
	. = ..()
	var/datum/nanite_extra_setting/frequency = extra_settings[NES_SIGNAL_FREQUENCY]
	QDEL_NULL(listener)
	listener = new(src, frequency.get_value())

/datum/nanite_program/sensor/receiver/disable_passive_effect()
	. = ..()
	QDEL_NULL(listener)

/// Synchronizacja z chmurą może zmienić częstotliwość w trakcie pracy: przepinamy nasłuch
/datum/nanite_program/sensor/receiver/on_process()
	. = ..()
	var/datum/nanite_extra_setting/frequency = extra_settings[NES_SIGNAL_FREQUENCY]
	if(listener && listener.frequency != frequency.get_value())
		QDEL_NULL(listener)
		listener = new(src, frequency.get_value())

/datum/nanite_program/sensor/receiver/Destroy()
	QDEL_NULL(listener)
	return ..()

/datum/nanite_program/sensor/receiver/proc/radio_signal_received(datum/signal/signal)
	if(!signal || !activated || !host_mob)
		return FALSE
	var/datum/nanite_extra_setting/code = extra_settings[NES_SIGNAL_CODE]
	if(signal.data["code"] != code.get_value())
		return FALSE
	send_code()
	return TRUE

// ---------------------------------------------------------------------------
// Czujniki krwi i odżywienia z regułami (Monke, reguły z Bee)
// ---------------------------------------------------------------------------
/datum/nanite_program/sensor/blood
	name = "Czujnik krwi"
	desc = "Nanity odbierają sygnał, gdy objętość krwi nosiciela jest powyżej/poniżej docelowego progu procentowego."
	can_rule = TRUE

/datum/nanite_program/sensor/blood/register_extra_settings()
	. = ..()
	extra_settings[NES_BLOOD_PERCENT] = new /datum/nanite_extra_setting/number(90, 0, 1000, "%")
	extra_settings[NES_DIRECTION] = new /datum/nanite_extra_setting/boolean(TRUE, "Powyżej", "Poniżej")

/datum/nanite_program/sensor/blood/check_event()
	var/datum/nanite_extra_setting/blood_percent = extra_settings[NES_BLOOD_PERCENT]
	var/datum/nanite_extra_setting/direction = extra_settings[NES_DIRECTION]
	var/host_blood_percent = host_mob.blood_volume / BLOOD_VOLUME_NORMAL * 100
	return direction.get_value() == (host_blood_percent >= blood_percent.get_value())

/datum/nanite_program/sensor/blood/make_rule(datum/nanite_program/target)
	var/datum/nanite_rule/blood/rule = new(target)
	var/datum/nanite_extra_setting/blood_percent = extra_settings[NES_BLOOD_PERCENT]
	var/datum/nanite_extra_setting/direction = extra_settings[NES_DIRECTION]
	rule.threshold = blood_percent.get_value()
	rule.above = direction.get_value()
	return rule

/datum/nanite_program/sensor/nutrition
	name = "Czujnik odżywienia"
	desc = "Nanity odbierają sygnał, gdy odżywienie nosiciela jest powyżej/poniżej docelowego progu procentowego."
	can_rule = TRUE

/datum/nanite_program/sensor/nutrition/register_extra_settings()
	. = ..()
	extra_settings[NES_NUTRITION_PERCENT] = new /datum/nanite_extra_setting/number(90, 0, 1000, "%")
	extra_settings[NES_DIRECTION] = new /datum/nanite_extra_setting/boolean(TRUE, "Powyżej", "Poniżej")

/datum/nanite_program/sensor/nutrition/check_event()
	var/datum/nanite_extra_setting/nutrition_percent = extra_settings[NES_NUTRITION_PERCENT]
	var/datum/nanite_extra_setting/direction = extra_settings[NES_DIRECTION]
	var/host_nutrition_percent = host_mob.nutrition / NUTRITION_LEVEL_FED * 100
	return direction.get_value() == (host_nutrition_percent >= nutrition_percent.get_value())

/datum/nanite_program/sensor/nutrition/make_rule(datum/nanite_program/target)
	var/datum/nanite_rule/nutrition/rule = new(target)
	var/datum/nanite_extra_setting/nutrition_percent = extra_settings[NES_NUTRITION_PERCENT]
	var/datum/nanite_extra_setting/direction = extra_settings[NES_DIRECTION]
	rule.threshold = nutrition_percent.get_value()
	rule.above = direction.get_value()
	return rule

/datum/nanite_rule/blood
	name = "Krew"
	desc = "Sprawdza objętość krwi nosiciela."
	var/threshold = 90
	var/above = TRUE

/datum/nanite_rule/blood/check_rule()
	var/host_blood_percent = program.host_mob.blood_volume / BLOOD_VOLUME_NORMAL * 100
	return above == (host_blood_percent >= threshold)

/datum/nanite_rule/blood/copy_to(datum/nanite_program/new_program)
	var/datum/nanite_rule/blood/rule = new(new_program)
	rule.threshold = threshold
	rule.above = above

/datum/nanite_rule/blood/display()
	return "[name] [above ? ">" : "<"] [threshold]%"

/datum/nanite_rule/nutrition
	name = "Odżywienie"
	desc = "Sprawdza odżywienie nosiciela."
	var/threshold = 90
	var/above = TRUE

/datum/nanite_rule/nutrition/check_rule()
	var/host_nutrition_percent = program.host_mob.nutrition / NUTRITION_LEVEL_FED * 100
	return above == (host_nutrition_percent >= threshold)

/datum/nanite_rule/nutrition/copy_to(datum/nanite_program/new_program)
	var/datum/nanite_rule/nutrition/rule = new(new_program)
	rule.threshold = threshold
	rule.above = above

/datum/nanite_rule/nutrition/display()
	return "[name] [above ? ">" : "<"] [threshold]%"

// ---------------------------------------------------------------------------
// Czujnik emotek (Hippie, z poprawionym podpisem sygnału)
// ---------------------------------------------------------------------------
/datum/nanite_program/sensor/emote
	name = "Czujnik emotek"
	desc = "Nanity wysyłają sygnał, gdy nosiciel świadomie wykona daną emotkę (podaj jej angielską komendę, np. wink)."

/datum/nanite_program/sensor/emote/register_extra_settings()
	. = ..()
	extra_settings[NES_EMOTE] = new /datum/nanite_extra_setting/text("wink")

/datum/nanite_program/sensor/emote/on_mob_add()
	. = ..()
	RegisterSignal(host_mob, COMSIG_MOB_EMOTE, PROC_REF(on_emote))

/datum/nanite_program/sensor/emote/on_mob_remove()
	. = ..()
	if(host_mob)
		UnregisterSignal(host_mob, COMSIG_MOB_EMOTE)

/datum/nanite_program/sensor/emote/proc/on_emote(datum/source, datum/emote/emote, act, m_type, message, intentional)
	SIGNAL_HANDLER
	if(!intentional || !emote || !passive_enabled) // passive_enabled: reguły programu są spełnione
		return
	var/datum/nanite_extra_setting/wanted = extra_settings[NES_EMOTE]
	if(lowertext(emote.key) == lowertext(wanted.get_value()))
		send_code()

// ---------------------------------------------------------------------------
// Przełącznik skórny (Bee)
// ---------------------------------------------------------------------------
/datum/nanite_program/dermal_button/toggle
	name = "Przełącznik skórny"
	desc = "Wyświetla na skórze nosiciela przełącznik, którym można wysłać nanitom sygnał włączenia i wyłączenia."
	var/active = FALSE

/datum/nanite_program/dermal_button/toggle/register_extra_settings()
	extra_settings[NES_ACTIVATION_CODE] = new /datum/nanite_extra_setting/number(1, 1, 9999)
	extra_settings[NES_DEACTIVATION_CODE] = new /datum/nanite_extra_setting/number(1, 1, 9999)
	extra_settings[NES_BUTTON_NAME] = new /datum/nanite_extra_setting/text("Przełącznik")
	extra_settings[NES_ICON] = new /datum/nanite_extra_setting/type("power", list("one","two","three","four","five","plus","minus","power"))
	extra_settings[NES_COLOR] = new /datum/nanite_extra_setting/type("green", list("green","red","yellow","blue"))

/datum/nanite_program/dermal_button/toggle/press()
	if(!activated)
		return
	var/datum/nanite_extra_setting/icon_setting = extra_settings[NES_ICON]
	var/datum/nanite_extra_setting/sent_code = extra_settings[active ? NES_DEACTIVATION_CODE : NES_ACTIVATION_CODE]
	button?.set_look(icon_setting.get_value(), active ? "green" : "red")
	host_mob.visible_message(span_notice("[host_mob] przełącza coś na przedramieniu."),
		span_notice("[active ? "Wyłączasz" : "Włączasz"] przełącznik nanitów na przedramieniu."), null, 2)
	active = !active
	SEND_SIGNAL(host_mob, COMSIG_NANITE_SIGNAL, sent_code.get_value(), "program [name]")

/// Zmienia wygląd przycisku (Bee: nanite_button/update_icon)
/datum/action/innate/nanite_button/proc/set_look(icon_name, color_name)
	button_icon_state = "[icon_name]_[color_name]"
	UpdateButtonIcon()

// ---------------------------------------------------------------------------
// Protokoły (Monke, Citadel). Wszystkie w klasie replikacji (D2).
// ---------------------------------------------------------------------------
/datum/nanite_program/protocol/pyramid
	name = "Protokół piramidy"
	desc = "Protokół replikacji: nanity stosują alternatywny, kooperacyjny protokół replikacji, aktywny, dopóki nasycenie nanitami przekracza 80%. Daje dodatkowe 1,2 jednostki objętości na sekundę."
	use_rate = 0
	rogue_types = list(/datum/nanite_program/necrotic)
	protocol_class = NANITE_PROTOCOL_REPLICATION
	var/boost = 1.2

/datum/nanite_program/protocol/pyramid/check_conditions()
	if((nanites.nanite_volume / nanites.max_nanites) < 0.8)
		return FALSE
	return ..()

/datum/nanite_program/protocol/pyramid/active_effect()
	nanites.adjust_nanites(null, boost)

/datum/nanite_program/protocol/hive
	name = "Protokół roju"
	desc = "Protokół replikacji: nanity układają się w wydajniejszą siatkę magazynową, co zwiększa ich maksymalną objętość o 250."
	use_rate = 0
	rogue_types = list(/datum/nanite_program/necrotic)
	protocol_class = NANITE_PROTOCOL_REPLICATION
	var/extra_volume = 250

/datum/nanite_program/protocol/hive/enable_passive_effect()
	. = ..()
	nanites.set_max_volume(null, nanites.max_nanites + extra_volume)

/datum/nanite_program/protocol/hive/disable_passive_effect()
	. = ..()
	nanites.set_max_volume(null, nanites.max_nanites - extra_volume)

/datum/nanite_program/protocol/synergy
	name = "Protokół synergii"
	desc = "Protokół replikacji: nanity synchronizują zadania w mniejszych skupiskach, co przyspiesza replikację o do 2 jednostek na sekundę, zależnie od nasycenia."
	use_rate = 0.2
	rogue_types = list(/datum/nanite_program/necrotic)
	protocol_class = NANITE_PROTOCOL_REPLICATION
	var/max_boost = 2

/datum/nanite_program/protocol/synergy/active_effect()
	var/saturation = clamp(nanites.nanite_volume / nanites.max_nanites, 0, 1)
	nanites.adjust_nanites(null, round(max_boost * saturation, 0.1))

/datum/nanite_program/protocol/unsafe_storage
	name = "Protokół S.L.O."
	desc = "Protokół replikacji: S.L.O. (Storage Level Override) całkowicie wyłącza zabezpieczenia nanitów, pozwalając im osiągnąć maksymalną objętość aż 2000, kosztem uszkodzeń ciała nosiciela przy stężeniu powyżej standardowego limitu 500."
	use_rate = 0
	rogue_types = list(/datum/nanite_program/necrotic)
	protocol_class = NANITE_PROTOCOL_REPLICATION
	var/extra_volume = 1500
	var/next_warning = 0
	var/min_warning_cooldown = 120
	var/max_warning_cooldown = 350
	var/static/list/volume_warnings = list(
		list("Czujesz tępy ból w podbrzuszu.", "Czujesz łaskotanie w podbrzuszu."),
		list("Czujesz tępy ból w żołądku.", "Czujesz tępy ból przy oddychaniu.", "Burczy ci w brzuchu.", "Czujesz łaskotanie w gardle.", "Czujesz łaskotanie w płucach.", "Czujesz łaskotanie w żołądku.", "Twoje płuca są sztywne."),
		list("Czujesz tępy ból w klatce piersiowej.", "Słyszysz ciche brzęczenie znikąd.", "Słyszysz ciche brzęczenie w głowie.", "Boli cię głowa."),
		list("Czujesz tępy ból w uszach.", "Czujesz tępy ból za oczami.", "Słyszysz głośne, odbijające się echem brzęczenie w uszach.", "Kręci ci się w głowie.", "Swędzi cię za oczami.", "Swędzą cię bębenki uszu.", "Widzisz drobne szare punkciki dryfujące przed oczami."),
		list("Robi ci się niedobrze.", "Czujesz tępy ból w całym ciele.", "Masz mdłości."),
		list("Skóra cię swędzi i piecze.", "Bolą cię mięśnie.", "Czujesz zmęczenie.", "Czujesz, jak coś drobnego przebiega ci pod skórą."),
	)

/datum/nanite_program/protocol/unsafe_storage/enable_passive_effect()
	. = ..()
	nanites.set_max_volume(null, nanites.max_nanites + extra_volume)

/datum/nanite_program/protocol/unsafe_storage/disable_passive_effect()
	. = ..()
	nanites.set_max_volume(null, nanites.max_nanites - extra_volume)

/datum/nanite_program/protocol/unsafe_storage/active_effect()
	if(!iscarbon(host_mob))
		if(prob(10))
			host_mob.adjustBruteLoss(((max(nanites.nanite_volume - 450, 0) / 450) ** 2) * 0.5)
		return
	var/mob/living/carbon/C = host_mob
	if(nanites.nanite_volume < 500)
		return
	var/stage = 1
	if(prob(10))
		C.adjustOrganLoss(ORGAN_SLOT_LIVER, 0.6)
	if(nanites.nanite_volume > 750)
		stage++
		if(prob(10))
			C.adjustOrganLoss(ORGAN_SLOT_STOMACH, 0.75)
		if(prob(10))
			C.adjustOrganLoss(ORGAN_SLOT_LUNGS, 0.75)
	if(nanites.nanite_volume > 1000)
		stage++
		if(prob(10))
			C.adjustOrganLoss(ORGAN_SLOT_HEART, 0.75)
		if(prob(10))
			C.adjustOrganLoss(ORGAN_SLOT_BRAIN, 0.75)
	if(nanites.nanite_volume > 1250)
		stage++
		if(prob(13))
			C.adjustOrganLoss(ORGAN_SLOT_EYES, 0.75)
		if(prob(13))
			C.adjustOrganLoss(ORGAN_SLOT_EARS, 0.75)
	if(nanites.nanite_volume > 1500)
		stage++
		if(prob(15))
			C.adjustToxLoss(0.5, TRUE, TRUE)
	if(nanites.nanite_volume > 1750)
		stage++
		if(prob(15))
			C.adjustBruteLoss(0.75, TRUE)
	volume_warning(stage)

/datum/nanite_program/protocol/unsafe_storage/proc/volume_warning(stage)
	if(world.time < next_warning)
		return
	var/list/pool = list()
	for(var/i in 1 to min(stage, length(volume_warnings)))
		pool += volume_warnings[i]
	var/list/main_warnings = volume_warnings[min(stage, length(volume_warnings))]
	if(prob(35))
		to_chat(host_mob, span_warning(pick(main_warnings)))
	else
		to_chat(host_mob, span_warning(pick(pool)))
	next_warning = world.time + rand(min_warning_cooldown, max_warning_cooldown)

// ---------------------------------------------------------------------------
// Programy z Monke i Hippie
// ---------------------------------------------------------------------------
/datum/nanite_program/gravity
	name = "Przewodzenie pola grawitacyjno-kinetycznego"
	desc = "Nanity przewodzą przez nosiciela sztuczne pole grawitacyjne."
	use_rate = 3
	// unique zostaje TRUE: dwie kopie z tym samym trybem dzieliłyby jeden element forced_gravity, a wyłączenie jednej zdejmowało go obu
	rogue_types = list(/datum/nanite_program/glitch)
	var/gravitymod = 0
	var/current_mode

/datum/nanite_program/gravity/register_extra_settings()
	. = ..()
	extra_settings[NES_GRAVITY] = new /datum/nanite_extra_setting/type(NANITE_GRAV_NORMAL, list(NANITE_GRAV_NORMAL, NANITE_GRAV_HIGH))

/datum/nanite_program/gravity/active_effect()
	var/datum/nanite_extra_setting/mode = extra_settings[NES_GRAVITY]
	if(current_mode != mode.get_value() && passive_enabled)
		disable_passive_effect()
		enable_passive_effect()

/datum/nanite_program/gravity/enable_passive_effect()
	. = ..()
	var/datum/nanite_extra_setting/mode = extra_settings[NES_GRAVITY]
	current_mode = mode.get_value()
	gravitymod = (current_mode == NANITE_GRAV_HIGH) ? 2 : 1
	to_chat(host_mob, span_warning("Grawitacja wokół ciebie zaczyna się wykrzywiać!"))
	host_mob.AddElement(/datum/element/forced_gravity, gravitymod)

/datum/nanite_program/gravity/disable_passive_effect()
	. = ..()
	if(!host_mob || !gravitymod)
		return
	to_chat(host_mob, span_notice("Nienewtonowskie dziwy na szczęście ustają."))
	host_mob.RemoveElement(/datum/element/forced_gravity, gravitymod)
	gravitymod = 0

/datum/nanite_program/oxygen_rush
	name = "Odtlenianie pęcherzykowe"
	desc = "Nanity szybkimi impulsami elektrycznymi odtleniają dwutlenek węgla we krwi w płucach nosiciela, lecząc 10 punktów niedotlenienia na sekundę. Proces jest jednak bardzo niebezpieczny: zostawia w płucach złogi węgla i zadaje im 4 punkty obrażeń na sekundę."
	use_rate = 10
	rogue_types = list(/datum/nanite_program/suffocating)
	var/next_warning = 0
	var/next_ending = 0

/datum/nanite_program/oxygen_rush/check_conditions()
	if(!iscarbon(host_mob))
		return FALSE
	var/mob/living/carbon/C = host_mob
	var/obj/item/organ/lungs/lungs = C.getorganslot(ORGAN_SLOT_LUNGS)
	if(!lungs || (lungs.organ_flags & ORGAN_FAILING))
		return FALSE
	return ..()

/datum/nanite_program/oxygen_rush/active_effect()
	host_mob.adjustOxyLoss(-10, TRUE)
	host_mob.adjustOrganLoss(ORGAN_SLOT_LUNGS, 4)
	var/mob/living/carbon/carbon_host = host_mob
	if(prob(8) && istype(carbon_host))
		to_chat(host_mob, span_userdanger("Czujesz nagły zalew bólu w klatce piersiowej!"))
		carbon_host.vomit(blood = TRUE, stun = FALSE)

/datum/nanite_program/oxygen_rush/enable_passive_effect()
	. = ..()
	if(world.time >= next_warning)
		to_chat(host_mob, span_warning("Czujesz piekielne pieczenie w klatce piersiowej!"))
		next_warning = world.time + 10 SECONDS

/datum/nanite_program/oxygen_rush/disable_passive_effect()
	. = ..()
	if(host_mob && world.time >= next_ending)
		to_chat(host_mob, span_notice("Ogień w klatce piersiowej ustępuje."))
		next_ending = world.time + 10 SECONDS

/datum/nanite_program/slow
	name = "Upośledzenie mięśni"
	desc = "Nanity wymuszają skurcze mięśni, spowalniając nosiciela."
	use_rate = 2
	rogue_types = list(/datum/nanite_program/nerve_decay)

/datum/nanite_program/slow/enable_passive_effect()
	. = ..()
	to_chat(host_mob, span_warning("Twoje mięśnie się spinają! Poruszanie się staje się trudne!"))
	host_mob.add_movespeed_modifier(MOVESPEED_ID_NANITE_SLOW, update = TRUE, priority = 100, multiplicative_slowdown = 1)
	if(ishuman(host_mob))
		var/mob/living/carbon/human/H = host_mob
		H.physiology.stun_mod *= 1.25

/datum/nanite_program/slow/disable_passive_effect()
	. = ..()
	if(!host_mob)
		return
	to_chat(host_mob, span_notice("Twoje mięśnie się rozluźniają i znów możesz swobodnie się poruszać."))
	host_mob.remove_movespeed_modifier(MOVESPEED_ID_NANITE_SLOW)
	if(ishuman(host_mob) && !QDELING(host_mob))
		var/mob/living/carbon/human/H = host_mob
		H.physiology.stun_mod *= 0.8

/// Filtr słuchu (Monke „Conversation Filter”, D6: filtruje to, co nosiciel słyszy)
/datum/nanite_program/conversation_filter
	name = "Filtr rozmów"
	desc = "Nanity wstępnie przetwarzają słyszane słowa i pozwalają odfiltrować wybrane wyrażenia z tego, co słyszy nosiciel."
	use_rate = 0.1
	unique = FALSE
	rogue_types = list(/datum/nanite_program/brain_misfire)

/datum/nanite_program/conversation_filter/register_extra_settings()
	. = ..()
	extra_settings[NES_INVALID_PHRASE] = new /datum/nanite_extra_setting/text("")
	extra_settings[NES_PHRASE_REPLACEMENT] = new /datum/nanite_extra_setting/text("\[Wykryto niedozwolone wyrażenie.\]")
	extra_settings[NES_REPLACEMENT_MODE] = new /datum/nanite_extra_setting/boolean(TRUE, "Całe zdanie", "Tylko wyrażenie")

/datum/nanite_program/conversation_filter/on_mob_add()
	. = ..()
	RegisterSignal(host_mob, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))

/datum/nanite_program/conversation_filter/on_mob_remove()
	. = ..()
	if(host_mob)
		UnregisterSignal(host_mob, COMSIG_MOVABLE_HEAR)

/datum/nanite_program/conversation_filter/proc/on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	if(!passive_enabled) // nie działa, gdy reguły albo brak nanitów wyłączyły efekt
		return
	var/datum/nanite_extra_setting/phrase = extra_settings[NES_INVALID_PHRASE]
	var/datum/nanite_extra_setting/replacement_mode = extra_settings[NES_REPLACEMENT_MODE]
	var/datum/nanite_extra_setting/replacement_setting = extra_settings[NES_PHRASE_REPLACEMENT]
	var/wanted = phrase.get_value()
	if(!wanted)
		return
	var/replacement_phrase = replacement_setting.get_value() || ""
	var/message = hearing_args[HEARING_RAW_MESSAGE]
	if(!findtext(message, wanted))
		return
	if(replacement_mode.get_value())
		hearing_args[HEARING_RAW_MESSAGE] = replacement_phrase
	else
		hearing_args[HEARING_RAW_MESSAGE] = replacetext(message, wanted, replacement_phrase)

// ---------------------------------------------------------------------------
// Macka-iniektor (Monke „Nanomechanical Injection System”; opis bez łagodzenia, D7)
// ---------------------------------------------------------------------------
/datum/nanite_program/nanite_injector
	name = "Nanomechaniczny układ iniekcyjny"
	desc = "Gdy jest aktywny, wciąga dużą część nanitów nosiciela do iniektora z nanitów, którym można przekazać je innym."
	use_rate = 0.5
	rogue_types = list(/datum/nanite_program/glitch, /datum/nanite_program/toxic)
	var/obj/item/nanite_injection_tentacle/pokey
	var/next_form = 0

/datum/nanite_program/nanite_injector/enable_passive_effect()
	. = ..()
	if(world.time < next_form)
		return
	if(pokey)
		QDEL_NULL(pokey)
	if(!host_mob)
		return
	next_form = world.time + 0.5 SECONDS
	pokey = new(host_mob)
	host_mob.dropItemToGround(host_mob.get_active_held_item())
	if(!host_mob.put_in_hands(pokey))
		to_chat(host_mob, span_warning("Twoim nanitom nie udaje się uformować iniektora."))
		QDEL_NULL(pokey)
		return
	host_mob.visible_message(span_notice("Wokół ramienia [host_mob] formuje się macka ze srebrzystego pyłu."), span_notice("Wokół twojego ramienia formuje się nanomechaniczna macka iniekcyjna."))

/datum/nanite_program/nanite_injector/disable_passive_effect()
	. = ..()
	if(pokey)
		host_mob?.visible_message(span_notice("Metalowa masa wokół ramienia [host_mob] rozpada się."), span_notice("Twój iniektor rozpada się."))
		QDEL_NULL(pokey)

/datum/nanite_program/nanite_injector/on_mob_remove()
	. = ..()
	QDEL_NULL(pokey)

/obj/item/nanite_injection_tentacle
	name = "nanomechaniczna masa"
	desc = "Ta zagęszczona macka z nanomaszyn pozwala przekazać (choć nieefektywnie) część twoich nanitów innym nosicielom nanitów. Może nawet zastąpić urządzenie do wszczepiania, choć proces jest powolny i niezwykle bolesny."
	icon = 'icons/obj/changeling_items.dmi'
	icon_state = "tentacle"
	item_state = "tentacle"
	lefthand_file = 'icons/mob/inhands/antag/changeling_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/antag/changeling_righthand.dmi'
	item_flags = ABSTRACT | DROPDEL | NOBLUDGEON
	resistance_flags = INDESTRUCTIBLE
	color = COLOR_SILVER
	/// Trwa wbijanie, drugie kliknięcie nic nie robi
	var/busy = FALSE

/obj/item/nanite_injection_tentacle/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, INNATE_TRAIT)

/obj/item/nanite_injection_tentacle/attack(mob/living/M, mob/living/user)
	if(iscarbon(M))
		INVOKE_ASYNC(src, PROC_REF(inject), M, user)
		return
	return ..()

/obj/item/nanite_injection_tentacle/proc/inject(mob/living/carbon/target, mob/living/user)
	if(busy)
		return
	if(!(MOB_ORGANIC in target.mob_biotypes) && !(MOB_UNDEAD in target.mob_biotypes) && !(MOB_ROBOTIC in target.mob_biotypes))
		target.balloon_alert(user, "niezgodny")
		return
	var/datum/component/nanites/nanos = user.GetComponent(/datum/component/nanites)
	if(!nanos || nanos.nanite_volume < (200 + nanos.safety_threshold))
		target.balloon_alert(user, "za mało nanitów")
		return
	var/has_nanites = !!target.GetComponent(/datum/component/nanites)
	busy = TRUE
	. = do_injection(target, user, nanos, has_nanites)
	busy = FALSE

/obj/item/nanite_injection_tentacle/proc/do_injection(mob/living/carbon/target, mob/living/user, datum/component/nanites/nanos, has_nanites)
	target.visible_message(span_warning("[user] wbija [src] w [target], a masa zaczyna wpływać pod skórę!"), ignored_mobs = list(user, target))
	to_chat(target, span_danger("Twoje ciało [has_nanites ? "boli" : "płonie i rozdziera się w agonii"], gdy [user] zaczyna wpychać [src] [has_nanites ? "w" : "prosto przez"] twoją klatkę piersiową!"))
	if(has_nanites)
		if(!do_after(user, 5 SECONDS, target))
			return FALSE
	else
		playsound(target.loc, 'sound/weapons/pierce.ogg', 50, TRUE, -1)
		target.emote("scream")
		if(!do_after(user, 5 SECONDS, target))
			return FALSE
		playsound(target.loc, 'sound/weapons/pierce.ogg', 50, TRUE, -1)
		target.emote("scream")
		target.add_splatter_floor(get_turf(target))
		target.visible_message(span_warning("[user] obraca [src] w kółko, wiercąc ziejącą dziurę w klatce piersiowej [target]!"), ignored_mobs = list(user, target))
		to_chat(target, span_danger("[user] obraca [src], a zlepiona metalowa masa pieni się, wiercąc prosto przez ciebie!"))
		if(!do_after(user, 5 SECONDS, target))
			target.visible_message(span_warning("[target] napina się, gdy [src] zostaje wyrwana z [target.p_their()] klatki piersiowej!"), ignored_mobs = list(user, target))
			to_chat(target, span_danger("[src] zostaje wyrwana z twojej klatki piersiowej, a ziejąca dziura powoli wypełnia się nowym ciałem! AUĆ..."))
			return FALSE
		playsound(target.loc, 'sound/effects/splat.ogg', 50, TRUE, -1)
		target.emote("scream")
		target.add_splatter_floor(get_turf(target))
		target.visible_message(span_warning("Z [src] wysuwa się wijąca się sieć ziarnistych macek i wbija w otwartą klatkę piersiową [target]!"), ignored_mobs = list(user, target))
		to_chat(target, span_danger("Z [src] wyrasta sieć palących macek i rozchodzi się po całej twojej otwartej klatce piersiowej! Wielki Boże, jak to PALI!"))
		if(!do_after(user, 5 SECONDS, target))
			to_chat(target, span_danger("[src] zostaje z ciebie wyrwana, a wijące się macki szarpią twoje wnętrzności! To CZYSTA [span_hypnophrase("AGONIA")]!"))
			target.visible_message(span_warning("[target] wije się w drgawkach, gdy masa metalowych macek zostaje brutalnie wyrwana z [target.p_their()] klatki piersiowej!"), ignored_mobs = list(user, target))
			return FALSE
	return transfer_nanites(target, user, nanos, has_nanites)

/// Koniec wstrzyknięcia: pobiera 200 nanitów i przekazuje 150. FALSE, gdy w trakcie oczekiwania zapas spadł poniżej kosztu.
/obj/item/nanite_injection_tentacle/proc/transfer_nanites(mob/living/carbon/target, mob/living/user, datum/component/nanites/nanos, has_nanites)
	if(QDELETED(src)) // program wyłączył się w trakcie wbijania i macka się rozpadła
		return FALSE
	if(QDELETED(nanos) || nanos.nanite_volume < (200 + nanos.safety_threshold))
		target.balloon_alert(user, "za mało nanitów")
		return FALSE
	nanos.consume_nanites(200)
	if(!has_nanites)
		target.visible_message(span_warning("[target] osuwa się do przodu, drżąc, gdy część [src] wpływa do otwartej klatki piersiowej. Dziura w ciele zaczyna powoli zasklepiać się od środka."), ignored_mobs = list(user, target))
	to_chat(target, span_warning("[has_nanites ? "Ból ustępuje" : "Przez twoje ciało przepływa okropne, palące uczucie"], gdy [src] [has_nanites ? "przenika przez skórę." : "rozpuszcza się w twojej klatce piersiowej, a zrobiona przez nią dziura kurczy się do maleńkiego nakłucia."]"))
	var/datum/component/nanites/theirs = target.GetComponent(/datum/component/nanites)
	if(theirs)
		theirs.adjust_nanites(null, 150)
	else
		target.AddComponent(/datum/component/nanites, 150)
		SEND_SIGNAL(target, COMSIG_NANITE_SYNC, nanos)
		SEND_SIGNAL(target, COMSIG_NANITE_SET_CLOUD, nanos.cloud_id)
		to_chat(target, span_userdanger("...Dlaczego czuję swoją krew? DLACZEGO CZUJĘ SWO-"))
		target.emote("scream")
		to_chat(target, span_reallybig(span_robot("Integracja zakończona.")))
		SEND_SOUND(target, sound('sound/machines/chime.ogg', volume = 150))
		to_chat(target, span_robot("Szok integracyjny powinien zacząć ustępować za około PIĘTNAŚCIE sekund."))
	target.investigate_log("was injected with nanites by [key_name(user)] using a nanite injection tentacle at [AREACOORD(target)].", INVESTIGATE_NANITES)
	return TRUE

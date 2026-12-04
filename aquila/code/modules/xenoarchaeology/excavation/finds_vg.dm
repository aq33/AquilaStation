// AQUILA - wykopaliska (nauka, PR B, XA4 partia 4): znaleziska z vgstation (D27–D30).
// Pomysły: vgstation13 code/modules/research/xenoarchaeology/artifact/ (artifact_communication.dm, artifact_essenceprinter.dm,
// artifact_losetta.dm, artifact_vendor.dm; kod AGPLv3 tylko jako wzór, napisany od nowa pod nasze systemy).
// Automat jest wzorowany na SCP-261, ale bez nazw SCP. Sprite'y z vgstation13 icons/obj/xenoarchaeology.dmi i
// icons/obj/vending.dmi (CC BY-SA 3.0) w aquila/icons/obj/excavation/finds_vg.dmi.

// ---------------------------------------------------------------- kamienie łączności (D27)

/// Starożytne urządzenie: posiadacze jego kamieni rozmawiają szeptem na prywatnym kanale, póki urządzenie stoi przykręcone i zasilone
/obj/machinery/excavation_comm_device
	name = "starożytne urządzenie"
	desc = "Dziwna konstrukcja z sześcioma gniazdami na małe kryształy. Pusta ręka wyjmuje kryształ, kryształ wkłada się z powrotem."
	icon = 'aquila/icons/obj/excavation/finds_vg.dmi'
	icon_state = "communication"
	density = TRUE
	anchored = FALSE
	use_power = IDLE_POWER_USE
	idle_power_usage = 1000
	interaction_flags_machine = INTERACT_MACHINE_OFFLINE
	/// Wszystkie kamienie tego urządzenia, także te wyjęte
	var/list/obj/item/excavation_commstone/stones = list()

/obj/machinery/excavation_comm_device/Initialize(mapload)
	. = ..()
	for(var/i in 1 to 6)
		var/obj/item/excavation_commstone/stone = new(src)
		stone.number = i
		stone.icon_state = "crystal[i]"
		stone.device = src
		stones += stone

/obj/machinery/excavation_comm_device/Destroy()
	for(var/obj/item/excavation_commstone/stone as anything in stones)
		stone.device = null
	stones.Cut()
	return ..()

/obj/machinery/excavation_comm_device/examine(mob/user)
	. = ..()
	var/inside = 0
	for(var/obj/item/excavation_commstone/stone in contents)
		inside++
	. += span_notice("W gniazdach tkwi [inside] z 6 kryształów.")
	if(!is_active())
		. += span_notice("Urządzenie jest ciemne. Może ożyje przykręcone w zasilanym miejscu.")

/obj/machinery/excavation_comm_device/wrench_act(mob/living/user, obj/item/I)
	. = ..()
	default_unfasten_wrench(user, I)
	return TRUE

/obj/machinery/excavation_comm_device/interact(mob/user)
	var/obj/item/excavation_commstone/stone = locate() in contents
	if(!stone)
		to_chat(user, span_warning("W gniazdach nie ma już żadnego kryształu."))
		return
	user.put_in_hands(stone)
	to_chat(user, span_notice("Ostrożnie wyjmujesz kryształ z gniazda. Szepnij, trzymając go przy sobie, a usłyszą cię posiadacze pozostałych."))

/obj/machinery/excavation_comm_device/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/excavation_commstone) && (I in stones))
		if(user.transferItemToLoc(I, src))
			to_chat(user, span_notice("Wkładasz kryształ z powrotem do gniazda. Wskakuje na miejsce z cichym trzaskiem."))
		return TRUE
	return ..()

/// Czy urządzenie przenosi rozmowy
/obj/machinery/excavation_comm_device/proc/is_active()
	return anchored && !(machine_stat & (NOPOWER|BROKEN))

/// Przekazuje szept z jednego kamienia posiadaczom pozostałych. Zwraca liczbę słuchaczy.
/obj/machinery/excavation_comm_device/proc/relay(obj/item/excavation_commstone/source, mob/speaker, message)
	if(!is_active() || !message)
		return 0
	// Kilka kamieni u jednego posiadacza: szept przekazuje tylko pierwszy z nich, a słuchacz dostaje go raz
	for(var/obj/item/excavation_commstone/stone as anything in stones)
		if(stone.loc != src && get(stone, /mob/living) == speaker)
			if(stone != source)
				return 0
			break
	var/list/mob/living/listeners = list()
	for(var/obj/item/excavation_commstone/stone as anything in stones)
		if(stone == source || stone.loc == src)
			continue
		var/mob/living/listener = get(stone, /mob/living)
		if(!listener || listener == speaker || (listener in listeners))
			continue
		listeners += listener
		to_chat(listener, span_notice("<i>Kryształ w twoim ręku szepcze głosem [speaker.name]: „[message]”</i>"))
	return length(listeners)

/// Kamień łączności: szept posiadacza słyszą posiadacze pozostałych kamieni tego samego urządzenia
/obj/item/excavation_commstone
	name = "dziwny kryształ"
	desc = "Mały, ciepły kryształ. Słychać z niego ciche głosy, jakby ktoś szeptał z bardzo daleka."
	icon = 'aquila/icons/obj/excavation/finds_vg.dmi'
	icon_state = "crystal1"
	w_class = WEIGHT_CLASS_SMALL
	/// Urządzenie, do którego należy
	var/obj/machinery/excavation_comm_device/device
	/// Numer gniazda (wygląd)
	var/number = 1

/obj/item/excavation_commstone/Initialize(mapload)
	. = ..()
	become_hearing_sensitive(ROUNDSTART_TRAIT)

/obj/item/excavation_commstone/Destroy()
	device?.stones -= src
	device = null
	return ..()

/obj/item/excavation_commstone/examine(mob/user)
	. = ..()
	if(!device?.is_active())
		. += span_notice("Kryształ stracił blask. Może urządzenie, z którego pochodzi, nie działa.")

/obj/item/excavation_commstone/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, list/message_mods = list())
	. = ..()
	if(!device || speaker != loc || !ismob(speaker) || !raw_message || !message_mods[WHISPER_MODE])
		return
	device.relay(src, speaker, raw_message)

// ---------------------------------------------------------------- drukarka istoty (D28)

/// Drukarka istoty: dotyk wiąże z nią istotę, a po śmierci związanego drukuje mu raz nowe ciało
/obj/structure/excavation_essence_printer
	name = "drukarka istoty"
	desc = "Kamienny blok, który świeci niepokojącym, czerwonym blaskiem. Kiedy się go dotyka, ma się wrażenie, że coś zapamiętuje dotykającego."
	icon = 'aquila/icons/obj/excavation/finds_vg.dmi'
	icon_state = "Essence_imprinter_idle"
	density = TRUE
	anchored = FALSE
	max_integrity = 400
	/// Kopia DNA związanej istoty
	var/datum/dna/stored_dna
	/// Umysł związanej istoty
	var/datum/weakref/bound_mind
	/// Ciało, którego śmierć obserwuje
	var/datum/weakref/bound_body
	/// Wydrukował już ciało (działa raz)
	var/used = FALSE
	/// Ile czeka od śmierci do wydruku
	var/print_delay = 30 SECONDS

/obj/structure/excavation_essence_printer/Initialize(mapload)
	. = ..()
	set_light(3, 1, LIGHT_COLOR_RED)

/obj/structure/excavation_essence_printer/Destroy()
	unbind()
	return ..()

/obj/structure/excavation_essence_printer/examine(mob/user)
	. = ..()
	if(used)
		. += span_notice("Blask zgasł. Kamień wygląda na wypalony.")
	else if(bound_mind?.resolve())
		. += span_notice("Kamień pulsuje, jakby na kogoś czekał.")

/obj/structure/excavation_essence_printer/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(used)
		to_chat(user, span_notice("Dotykasz kamienia, ale nic się nie dzieje."))
		return TRUE
	if(!ishuman(user) || user.stat != CONSCIOUS)
		return TRUE
	bind(user)
	to_chat(user, span_notice("Kładziesz dłoń na kamieniu. Czujesz, jak coś zapamiętuje każdą twoją cząstkę."))
	return TRUE

/// Wiąże istotę z kamieniem: zapamiętuje DNA i czeka na śmierć
/obj/structure/excavation_essence_printer/proc/bind(mob/living/carbon/human/user)
	unbind()
	stored_dna = new
	user.dna.copy_dna(stored_dna)
	bound_mind = user.mind ? WEAKREF(user.mind) : null
	watch_body(user)

/// Obserwuje śmierć tego ciała (także nowego ciała tego samego umysłu)
/obj/structure/excavation_essence_printer/proc/watch_body(mob/living/body)
	var/mob/living/old_body = bound_body?.resolve()
	if(old_body && old_body != body)
		UnregisterSignal(old_body, COMSIG_MOB_DEATH)
	bound_body = WEAKREF(body)
	RegisterSignal(body, COMSIG_MOB_DEATH, PROC_REF(on_bound_death), override = TRUE)

/obj/structure/excavation_essence_printer/proc/unbind()
	var/mob/living/body = bound_body?.resolve()
	if(body)
		UnregisterSignal(body, COMSIG_MOB_DEATH)
	bound_body = null
	bound_mind = null
	QDEL_NULL(stored_dna)

/obj/structure/excavation_essence_printer/proc/on_bound_death(mob/living/source, gibbed)
	SIGNAL_HANDLER
	UnregisterSignal(source, COMSIG_MOB_DEATH)
	if(used)
		return
	icon_state = "Essence_imprinter_scan_loop"
	visible_message(span_warning("[src] rozjarza się i zaczyna głośno brzęczeć."))
	addtimer(CALLBACK(src, PROC_REF(print_body)), print_delay)

/// Drukuje nowe ciało związanej istoty i przenosi do niego jej umysł. Zwraca nowe ciało albo null.
/obj/structure/excavation_essence_printer/proc/print_body()
	icon_state = "Essence_imprinter_idle"
	if(used || !stored_dna)
		return null
	var/datum/mind/mind = bound_mind?.resolve()
	if(mind)
		var/mob/living/old_body = mind.current
		if(QDELETED(old_body))
			old_body = null
		if(old_body && old_body.stat != DEAD)
			// Ożył w międzyczasie: kamień czeka na następną śmierć
			watch_body(old_body)
			return null
		// Gracz odszedł albo nie chce wracać (DNR): nie wciągamy go siłą, także gdy ciało zgibowano
		if(!old_body?.client && !mind.get_ghost(FALSE, TRUE))
			if(old_body)
				watch_body(old_body)
			return null
	var/mob/living/carbon/human/body = new(get_turf(src))
	stored_dna.transfer_identity(body)
	body.real_name = stored_dna.real_name
	body.name = body.real_name
	body.updateappearance(mutcolor_update = TRUE)
	used = TRUE
	set_light(0)
	if(mind)
		mind.transfer_to(body, TRUE)
		to_chat(body, span_notice("Budzisz się w nowym ciele, wydrukowanym przez drukarkę istoty. Pamiętasz wszystko do chwili śmierci."))
		log_game("[key_name(body)] got a new body from an essence printer at [AREACOORD(src)]")
	visible_message(span_warning("[src] gaśnie, a obok niego leży nagie, oddychające ciało."))
	unbind()
	return body

// ---------------------------------------------------------------- kamień mowy (D29)

/// Kamień mowy: kto przyłoży go do czoła, zaczyna rozumieć i mówić losowym językiem
/obj/item/excavation_speech_stone
	name = "kamień mowy"
	desc = "Matowy kamień pokryty gęstymi rzędami znaków. Patrząc na niego, czujesz dziwną pustkę, jakby czegoś ci brakowało."
	icon = 'aquila/icons/obj/excavation/finds_vg.dmi'
	icon_state = "loss"
	w_class = WEIGHT_CLASS_NORMAL
	item_price = 600
	/// Język, którego uczy
	var/datum/language/taught_language
	var/static/list/possible_languages = list(
		/datum/language/draconic,
		/datum/language/moffic,
		/datum/language/beachbum,
		/datum/language/sylvan,
		/datum/language/terrum,
		/datum/language/uncommon,
		/datum/language/calcic,
		/datum/language/voltaic,
		/datum/language/apidite,
		/datum/language/piratespeak,
		/datum/language/mushroom,
		/datum/language/slime,
		/datum/language/monkey,
	)

/obj/item/excavation_speech_stone/Initialize(mapload)
	. = ..()
	taught_language = taught_language || pick(possible_languages)

/obj/item/excavation_speech_stone/examine(mob/user)
	. = ..()
	. += span_notice("Użyj go w ręce, żeby przyłożyć go do czoła.")

/obj/item/excavation_speech_stone/attack_self(mob/living/user)
	teach(user)

/// Uczy dotykającego języka kamienia. Zwraca TRUE, jeśli nauczył.
/obj/item/excavation_speech_stone/proc/teach(mob/living/user)
	if(!istype(user))
		return FALSE
	if(user.has_language(taught_language, TRUE))
		to_chat(user, span_notice("Przykładasz kamień do czoła, ale nic szczególnego się nie dzieje."))
		return FALSE
	user.grant_language(taught_language, TRUE, TRUE, LANGUAGE_MIND)
	to_chat(user, span_notice("Przykładasz kamień do czoła i nagle rozumiesz nowy język: [initial(taught_language.name)]!"))
	return TRUE

// ---------------------------------------------------------------- tajemniczy automat (D30)

/// Tajemniczy automat: za monetę wydaje losowe przekąski, a im częściej się go używa, tym dziwniejsze rzeczy
/obj/structure/excavation_vendor
	name = "tajemniczy automat"
	desc = "Stary automat z przekąskami nieznanego pochodzenia. Na wrzutni widać wytarty napis: „Wrzuć monetę”. Działa bez prądu."
	icon = 'aquila/icons/obj/excavation/finds_vg.dmi'
	icon_state = "artifact"
	density = TRUE
	anchored = FALSE
	max_integrity = 300
	/// Ile monet wrzucono ostatnio: im więcej, tym dziwniejszy towar
	var/recent_uses = 0
	COOLDOWN_DECLARE(calm_cooldown)
	var/static/list/safe_stock = list(
		/obj/item/food/candy = 5,
		/obj/item/food/chips = 5,
		/obj/item/food/sosjerky = 5,
		/obj/item/food/no_raisin = 5,
		/obj/item/food/spacetwinkie = 5,
		/obj/item/food/cheesiehonkers = 5,
		/obj/item/food/energybar = 3,
		/obj/item/reagent_containers/food/drinks/soda_cans/cola = 5,
		/obj/item/reagent_containers/food/drinks/soda_cans/space_up = 5,
		/obj/item/reagent_containers/food/drinks/soda_cans/starkist = 5,
		/obj/item/reagent_containers/food/drinks/soda_cans/space_mountain_wind = 5,
		/obj/item/reagent_containers/food/drinks/soda_cans/dr_gibb = 5,
	)
	var/static/list/odd_stock = list(
		/obj/item/food/syndicake = 3,
		/obj/item/reagent_containers/food/drinks/soda_cans/shamblers = 3,
		/obj/item/reagent_containers/food/drinks/soda_cans/thirteenloko = 2,
		/obj/item/stock_parts/cell/potato = 2,
		/obj/item/excavation_glowing_crystal = 2,
		/obj/item/toy/plush/carpplushie = 2,
		/obj/item/dice/d20 = 2,
		/obj/item/coin/iron = 2,
	)
	var/static/list/dangerous_stock = list(
		/obj/item/food/badrecipe = 4,
		/obj/item/grenade/smokebomb = 2,
		/mob/living/basic/cockroach = 2,
	)

/obj/structure/excavation_vendor/examine(mob/user)
	. = ..()
	. += span_notice("Wrzuć do niego monetę.")

/obj/structure/excavation_vendor/wrench_act(mob/living/user, obj/item/I)
	. = ..()
	default_unfasten_wrench(user, I)
	return TRUE

/obj/structure/excavation_vendor/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/coin))
		vend(I, user)
		return TRUE
	return ..()

/// Zjada monetę i wydaje losowy towar. Zwraca wydany przedmiot.
/obj/structure/excavation_vendor/proc/vend(obj/item/coin/coin, mob/living/user)
	if(user && !user.temporarilyRemoveItemFromInventory(coin))
		return null
	qdel(coin)
	if(COOLDOWN_FINISHED(src, calm_cooldown))
		recent_uses = 0
	recent_uses++
	COOLDOWN_START(src, calm_cooldown, 2 MINUTES)
	var/list/stock = safe_stock
	var/roll = rand(1, 100)
	if(roll <= recent_uses * 4)
		stock = dangerous_stock
	else if(roll <= 25 + recent_uses * 6)
		stock = odd_stock
	var/product_type = pickweight(stock)
	var/atom/movable/product = new product_type(get_turf(src))
	flick("artifact-vend", src)
	playsound(src, 'sound/machines/machine_vend.ogg', 50, TRUE, extrarange = -3)
	visible_message(span_notice("[src] warczy chwilę i wypluwa: [product.name]."))
	return product

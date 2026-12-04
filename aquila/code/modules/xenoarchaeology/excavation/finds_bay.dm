// AQUILA - wykopaliska (nauka, PR B, XA4 partia 1): specjalne znaleziska z Baya i jego forków.
// Pomysły: Baystation12 code/modules/xenoarchaeology/finds/special.dm (wampiryczna statuetka, maska poltergeista,
// naczynie bez dna), Polaris/CHOMP (laser reliktowy, telekostki, anomalny przedmiot), Bay ARCHAEO_GUN, ARCHAEO_CRYSTAL,
// Hypatia/Tegu (telewłócznia). Kod napisany od nowa pod nasze systemy (Bay AGPLv3 tylko jako wzór).
// Sprite'y Baya xenoarchaeology_finds.dmi (CC-BY-SA 3.0) w aquila/icons/obj/excavation/finds.dmi.

// ---------------------------------------------------------------- maski

/// Maska, która oddycha za noszącego: nie potrzebuje butli (prośba użytkownika „maski bez butli”)
/obj/item/clothing/mask/gas/excavation_breather
	name = "maska oddechowa prekursorów"
	desc = "Dziwnie lekka maska obcej roboty. Gdy się ją założy, wnętrze wypełnia się świeżym powietrzem, choć nie ma podłączonej butli."
	color = "#7fb8a4"
	clothing_flags = BLOCK_GAS_SMOKE_EFFECT

/obj/item/clothing/mask/gas/excavation_breather/equipped(mob/user, slot, initial)
	. = ..()
	if(slot == ITEM_SLOT_MASK)
		ADD_TRAIT(user, TRAIT_NOBREATH, REF(src))
	else
		REMOVE_TRAIT(user, TRAIT_NOBREATH, REF(src))

/obj/item/clothing/mask/gas/excavation_breather/dropped(mob/user, silent)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_NOBREATH, REF(src))

/// Maska poltergeista: działająca maska gazowa, która zapamiętuje zasłyszane słowa i szepcze je noszącemu
/obj/item/clothing/mask/gas/excavation_poltergeist
	name = "maska poltergeista"
	desc = "Stara maska gazowa o pustych, zbyt ciemnych szkłach. Kiedy nikt jej nie nosi, zdaje się nasłuchiwać."
	color = "#5a5a70"
	/// Zapamiętane zdania
	var/list/heard = list()
	COOLDOWN_DECLARE(whisper_cooldown)

/obj/item/clothing/mask/gas/excavation_poltergeist/Initialize(mapload)
	. = ..()
	become_hearing_sensitive(ROUNDSTART_TRAIT)
	START_PROCESSING(SSobj, src)

/obj/item/clothing/mask/gas/excavation_poltergeist/Destroy()
	STOP_PROCESSING(SSobj, src)
	heard = null
	return ..()

/obj/item/clothing/mask/gas/excavation_poltergeist/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, list/message_mods = list())
	. = ..()
	if(!ismob(speaker) || speaker == loc || !raw_message)
		return
	heard += raw_message
	if(length(heard) > 20)
		heard.Cut(1, 2)

/obj/item/clothing/mask/gas/excavation_poltergeist/process(delta_time)
	var/mob/living/carbon/wearer = loc
	if(!istype(wearer) || wearer.wear_mask != src || !length(heard))
		return
	if(!COOLDOWN_FINISHED(src, whisper_cooldown) || !prob(10))
		return
	COOLDOWN_START(src, whisper_cooldown, rand(30, 90) SECONDS)
	to_chat(wearer, span_notice("<i>Coś szepcze ci do ucha: „[pick(heard)]”</i>"))

// ---------------------------------------------------------------- gadający kryształ

/// Gadający kryształ: uczy się słów z rozmów i sam je powtarza
/obj/item/excavation_talking_crystal
	name = "gadający kryształ"
	desc = "Mętny odłamek kryształu. Czasem drga, jakby chciał coś powiedzieć."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "sliver2"
	w_class = WEIGHT_CLASS_SMALL
	item_price = 400
	var/list/heard = list()
	COOLDOWN_DECLARE(talk_cooldown)

/obj/item/excavation_talking_crystal/Initialize(mapload)
	. = ..()
	become_hearing_sensitive(ROUNDSTART_TRAIT)
	START_PROCESSING(SSobj, src)

/obj/item/excavation_talking_crystal/Destroy()
	STOP_PROCESSING(SSobj, src)
	heard = null
	return ..()

/obj/item/excavation_talking_crystal/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, list/message_mods = list())
	. = ..()
	if(speaker == src || !ismob(speaker) || !raw_message)
		return
	// Zapamiętuje pojedyncze słowa, a potem składa z nich własne zdania
	for(var/word in splittext(raw_message, " "))
		if(length(word) > 2)
			heard += word
	if(length(heard) > 60)
		heard.Cut(1, length(heard) - 59)

/obj/item/excavation_talking_crystal/process(delta_time)
	if(length(heard) < 3 || !COOLDOWN_FINISHED(src, talk_cooldown) || !prob(5))
		return
	COOLDOWN_START(src, talk_cooldown, rand(45, 120) SECONDS)
	var/list/words = list()
	for(var/i in 1 to rand(2, 5))
		words += pick(heard)
	say(jointext(words, " "))

// ---------------------------------------------------------------- naczynia bez dna

/// Zlewka bez dna: sama napełnia się jednym odczynnikiem
/obj/item/reagent_containers/glass/beaker/excavation_bottomless
	name = "zlewka bez dna"
	desc = "Zlewka z dziwnego, opalizującego szkła. Na jej dnie wciąż zbiera się płyn, choć nikt jej nie napełnia."
	color = "#b0e0ff"
	item_price = 500
	/// Czym się napełnia
	var/refill_reagent
	/// Odczynniki do wylosowania
	var/static/list/possible_refills = list(
		/datum/reagent/water = 30,
		/datum/reagent/water/holywater = 10,
		/datum/reagent/medicine/salglu_solution = 10,
		/datum/reagent/consumable/ethanol = 10,
		/datum/reagent/fuel = 10,
		/datum/reagent/space_cleaner = 10,
		/datum/reagent/blood = 10,
		/datum/reagent/toxin/chloralhydrate = 5,
	)

/obj/item/reagent_containers/glass/beaker/excavation_bottomless/Initialize(mapload)
	. = ..()
	refill_reagent = refill_reagent || pickweight(possible_refills)
	START_PROCESSING(SSobj, src)

/obj/item/reagent_containers/glass/beaker/excavation_bottomless/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/reagent_containers/glass/beaker/excavation_bottomless/process(delta_time)
	if(!reagents || reagents.total_volume >= reagents.maximum_volume)
		return
	reagents.add_reagent(refill_reagent, 0.5 * delta_time)

/// Kielich bez dna: sam napełnia się winem
/obj/item/reagent_containers/food/drinks/drinkingglass/excavation_bottomless
	name = "kielich bez dna"
	desc = "Starożytny kielich. Kiedy postoi chwilę, znów jest pełen ciemnego wina."
	color = "#e0c080"
	item_price = 500

/obj/item/reagent_containers/food/drinks/drinkingglass/excavation_bottomless/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/item/reagent_containers/food/drinks/drinkingglass/excavation_bottomless/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/reagent_containers/food/drinks/drinkingglass/excavation_bottomless/process(delta_time)
	if(!reagents || reagents.total_volume >= reagents.maximum_volume)
		return
	reagents.add_reagent(/datum/reagent/consumable/ethanol/wine, 0.25 * delta_time)

// ---------------------------------------------------------------- wampiryczna statuetka

/// Wampiryczna statuetka: wysysa krew z ludzi w pobliżu, szepcze im i z zebranej krwi wydaje nietoperze
/obj/item/excavation_vampiric_statuette
	name = "wampiryczna statuetka"
	desc = "Mała, ciężka figurka istoty o długich zębach. Jest dziwnie ciepła, a na jej podstawie widać zaschniętą krew."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "statuette"
	w_class = WEIGHT_CLASS_SMALL
	item_price = 800
	/// Zebrana krew
	var/stored_blood = 0
	COOLDOWN_DECLARE(drain_cooldown)
	var/static/list/whispers = list(
		"Słyszysz cichy szept: „Krew…”",
		"Czujesz na karku czyjś zimny oddech.",
		"Przez chwilę kręci ci się w głowie.",
		"Coś obserwuje cię z cienia.",
	)

/obj/item/excavation_vampiric_statuette/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/item/excavation_vampiric_statuette/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/excavation_vampiric_statuette/examine(mob/user)
	. = ..()
	if(stored_blood > 50)
		. += span_warning("Figurka lśni od świeżej krwi.")

/obj/item/excavation_vampiric_statuette/process(delta_time)
	if(!COOLDOWN_FINISHED(src, drain_cooldown))
		return
	COOLDOWN_START(src, drain_cooldown, rand(10, 30) SECONDS)
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/list/victims = list()
	for(var/mob/living/carbon/human/H in view(5, T))
		if(H.stat == DEAD || (NOBLOOD in H.dna?.species?.species_traits))
			continue
		victims += H
	if(!length(victims))
		return
	var/mob/living/carbon/human/victim = pick(victims)
	var/drained = min(victim.blood_volume, rand(5, 15))
	victim.blood_volume -= drained
	stored_blood += drained
	to_chat(victim, span_warning(pick(whispers)))
	if(stored_blood >= 100 && prob(25))
		stored_blood -= 100
		new /mob/living/basic/bat(T)
		visible_message(span_danger("Z cienia za [src] wylatuje nietoperz!"))

// ---------------------------------------------------------------- broń (do odzyskania w odzyskiwaczu, D16)

/// Laser reliktowy: obcy laser, zwykle rozładowany, czasem z ogniwem nie do naładowania
/obj/item/gun/energy/laser/excavation_relic
	name = "laser reliktowy"
	desc = "Pradawna broń energetyczna obcej roboty. Wciąż działa, choć jej ogniwo pamięta lepsze czasy."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "egun1"
	item_state = "laser"
	automatic_charge_overlays = FALSE
	item_price = 1000

/obj/item/gun/energy/laser/excavation_relic/Initialize(mapload)
	icon_state = "egun[rand(1, 6)]"
	. = ..()
	if(prob(10))
		// Ogniwo nie do naładowania (Polaris: 10%)
		can_charge = FALSE
		cell.charge = rand(0, cell.maxcharge)
		desc += " Gniazdo ładowania jest stopione."
	else if(prob(15))
		cell.charge = rand(0, cell.maxcharge)
	else
		cell.charge = 0
	update_icon()

/// Obcy rewolwer: bęben na 1–12 naboi, zwykle w nieznanym kalibrze (strzela tylko tym, co ma w bębnie)
/obj/item/gun/ballistic/revolver/excavation_alien
	name = "obcy rewolwer"
	desc = "Broń o dziwnie długim bębnie. Nie wiadomo, kto ją zrobił ani do jakiej amunicji."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "gun1"
	item_state = "gun"
	item_price = 1000
	/// Wylosowany wygląd (gun1–gun4)
	var/variant = 1

/obj/item/gun/ballistic/revolver/excavation_alien/Initialize(mapload)
	variant = rand(1, 4)
	magazine = new mag_type(src)
	magazine.max_ammo = rand(1, 12)
	while(length(magazine.stored_ammo) > magazine.max_ammo)
		var/obj/item/ammo_casing/extra = magazine.stored_ammo[length(magazine.stored_ammo)]
		magazine.stored_ammo -= extra
		qdel(extra)
	while(length(magazine.stored_ammo) < magazine.max_ammo)
		magazine.stored_ammo += new magazine.ammo_type(magazine)
	if(prob(66))
		// Nieznany kaliber: tych naboi nie da się dołożyć
		magazine.caliber = "obcy"
	return ..()

/obj/item/gun/ballistic/revolver/excavation_alien/update_icon()
	. = ..()
	icon_state = "gun[variant]"

// ---------------------------------------------------------------- kryształy

/// Świecący kryształ: ozdoba, która świeci własnym światłem
/obj/item/excavation_glowing_crystal
	name = "świecący kryształ"
	desc = "Odłamek kryształu, który świeci miękkim, zimnym światłem. Ładna ozdoba i dobra lampka."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "sliver1"
	w_class = WEIGHT_CLASS_SMALL
	item_price = 300
	light_range = 3
	light_power = 1

/obj/item/excavation_glowing_crystal/Initialize(mapload)
	. = ..()
	var/glow = pick("#7fd4ff", "#b07fff", "#7fffb0", "#ffd27f", "#ff7fb0")
	color = glow
	set_light(3, 1, glow)

/// Kryształ energii: ogniwo, które samo się ładuje
/obj/item/stock_parts/cell/excavation_crystal
	name = "kryształ energii"
	desc = "Kryształ, w którym drga uwięziona energia. Pasuje do gniazd ogniw i sam powoli się ładuje."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "sliver3"
	maxcharge = 15000
	chargerate = 400
	self_recharge = TRUE
	ratingdesc = FALSE
	item_price = 800

/obj/item/stock_parts/cell/excavation_crystal/update_icon()
	return

// ---------------------------------------------------------------- telewłócznia i telekostki

/// Telewłócznia: trafiony cel czasem przeskakuje w losowe miejsce obok
/obj/item/spear/excavation_tele
	name = "telewłócznia"
	desc = "Włócznia z grotem z niebieskiego, migoczącego kryształu. Trafieni nią mają zwyczaj znikać."
	color = "#80a0ff"
	item_price = 1000

/obj/item/spear/excavation_tele/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag || !isliving(target) || !prob(30))
		return
	var/mob/living/victim = target
	if(victim.anchored)
		return
	do_teleport(victim, get_turf(victim), 6, asoundin = 'sound/effects/phasein.ogg', channel = TELEPORT_CHANNEL_BLUESPACE)

/// Telekostki: para kości, z których rzucona przeskakuje do drugiej
/obj/item/dice/d6/excavation_tele
	name = "telekostka"
	desc = "Kostka z ciemnego kryształu. Ma bliźniaczkę i nie lubi być od niej daleko."
	color = "#6060c0"
	item_price = 250
	var/datum/weakref/twin

/obj/item/dice/d6/excavation_tele/diceroll(mob/user)
	. = ..()
	var/obj/item/dice/d6/excavation_tele/other = twin?.resolve()
	if(QDELETED(other))
		return
	var/turf/destination = get_turf(other)
	if(!destination || destination == get_turf(src))
		return
	if(do_teleport(src, destination, 1, channel = TELEPORT_CHANNEL_BLUESPACE))
		visible_message(span_notice("[src] znika i pojawia się przy bliźniaczej kostce."))

/// Para telekostek ze skały
/obj/effect/spawner/excavation_tele_dice
	name = "telekostki"

/obj/effect/spawner/excavation_tele_dice/Initialize(mapload)
	. = ..()
	var/obj/item/dice/d6/excavation_tele/first = new(loc)
	var/obj/item/dice/d6/excavation_tele/second = new(loc)
	first.twin = WEAKREF(second)
	second.twin = WEAKREF(first)
	return INITIALIZE_HINT_QDEL

// ---------------------------------------------------------------- anomalny przedmiot

/// Anomalny przedmiot: zwykły przedmiot z losowymi cechami artefaktu (Polaris random/anomalous.dm)
/obj/effect/spawner/excavation_anomalous_item
	name = "anomalny przedmiot"
	var/static/list/possible_items = list(
		/obj/item/crowbar,
		/obj/item/wrench,
		/obj/item/screwdriver,
		/obj/item/wirecutters,
		/obj/item/multitool,
		/obj/item/flashlight,
		/obj/item/stock_parts/cell/high,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/capacitor,
		/obj/item/pen,
		/obj/item/lighter,
		/obj/item/toy/plush/carpplushie,
	)

/obj/effect/spawner/excavation_anomalous_item/Initialize(mapload)
	. = ..()
	var/item_type = pick(possible_items)
	var/obj/item/anomalous = new item_type(loc)
	anomalous.name = "anomalny [anomalous.name]"
	anomalous.AddComponent(/datum/component/xenoartifact, null, null, FALSE, FALSE)
	return INITIALIZE_HINT_QDEL

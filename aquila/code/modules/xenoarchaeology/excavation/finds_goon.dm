// AQUILA - wykopaliska (nauka, PR B, XA4 partia 2): gotowe artefakty Goona i obce przedmioty.
// Pomysły: Goonstation code/obj/artifacts/artifact_items/ (attack_wand, telewand, wallwand, activator_key, melee,
// energygun, powercell, mining, bag_of_holding, container, instrument; licencja CC-BY-NC-SA, projekt niekomercyjny).
// Różdżki i laski to artefakty z ustalonymi cechami z naszego systemu (D67): etykieciarka, kalibrator i sprzedaż
// działają na nich jak na każdym artefakcie. Sprite'y różdżek z icons/obj/guns/magic.dmi (tg), przebarwione.

// ---------------------------------------------------------------- różdżki z ustalonymi cechami (D67)

/// Różdżka-artefakt: przedmiot z artefaktem o ustalonych cechach (aktywator dotyku, zasięg, efekt)
/obj/item/excavation_wand
	name = "obca różdżka"
	desc = "Smukła różdżka z nieznanego materiału. Wyczuwasz w niej uśpioną moc."
	icon = 'icons/obj/guns/magic.dmi'
	icon_state = "nothingwand"
	item_state = "wand"
	lefthand_file = 'icons/mob/inhands/weapons/staves_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/staves_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	/// Materiał artefaktu
	var/artifact_material = XENOA_BLUESPACE
	/// Ustalone cechy artefaktu
	var/list/artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
	)

/obj/item/excavation_wand/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/xenoartifact, artifact_material, artifact_traits.Copy(), FALSE, FALSE, FALSE)

/obj/item/excavation_wand/teleport
	name = "różdżka przesunięcia"
	desc = "Różdżka, która drży, gdy się nią w coś celuje. Trafione rzeczy i ludzie znikają i pojawiają się kawałek dalej."
	icon_state = "telewand"
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/displaced,
	)

/obj/item/excavation_wand/fire
	name = "różdżka płomieni"
	desc = "Różdżka ciepła w dotyku. Z jej końca bucha ogień."
	icon_state = "firewand"
	artifact_material = XENOA_PLASMA
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/combusting,
	)

/obj/item/excavation_wand/frost
	name = "różdżka mrozu"
	desc = "Różdżka pokryta szronem. To, w co nią wycelujesz, zamarza."
	icon_state = "nothingwand"
	color = "#9fdfff"
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/freezing,
	)

/obj/item/excavation_wand/lightning
	name = "różdżka piorunów"
	desc = "Różdżka, po której przebiegają iskry. Razi prądem to, w co wycelujesz."
	icon_state = "doorwand"
	color = "#ffff90"
	artifact_material = XENOA_URANIUM
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/shock,
	)

/obj/item/excavation_wand/walls
	name = "różdżka ścian"
	desc = "Ciężka różdżka. Tam, gdzie wskażesz, wyrastają ściany siłowe."
	icon_state = "polywand"
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/forcefield,
	)

/// Obca laska światła (Archangel, D36): rozświetla miejsce, które wskażesz
/obj/item/excavation_wand/staff_light
	name = "obca laska światła"
	desc = "Długa laska z kryształem na końcu. Rozświetla to, na co wskażesz."
	icon_state = "staffofnothing"
	item_state = "staff"
	lefthand_file = 'icons/mob/inhands/weapons/staves_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/staves_righthand.dmi'
	w_class = WEIGHT_CLASS_BULKY
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/illuminating,
	)

/// Obca laska otchłani (Archangel, D36): przyciemnia to, co wskażesz
/obj/item/excavation_wand/staff_light/shadow
	name = "obca laska otchłani"
	desc = "Długa laska z czarnym kamieniem na końcu. To, na co wskażesz, tonie w cieniu."
	icon_state = "staffofsapping"
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/illuminating/shadow,
	)

/// Obca laska przemiany (Archangel, D36): na chwilę zmienia cel w zwierzę
/obj/item/excavation_wand/staff_light/animalize
	name = "obca laska przemiany"
	desc = "Laska oplątana czymś, co wygląda jak skamieniałe pnącza. Trafieni na chwilę stają się zwierzętami."
	icon_state = "staffofchange"
	artifact_traits = list(
		/datum/xenoartifact_trait/activator/sturdy,
		/datum/xenoartifact_trait/minor/scoped,
		/datum/xenoartifact_trait/major/animalize,
	)

// ---------------------------------------------------------------- klucz aktywujący

/// Klucz aktywujący: wymusza działanie artefaktu bez względu na jego aktywator (Goon activator_key)
/obj/item/excavation_activator_key
	name = "klucz aktywujący"
	desc = "Kawałek obcego metalu w kształcie klucza. Przyłożony do artefaktu budzi go, nawet jeśli nie wiadomo, jak to zrobić inaczej."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "strange"
	w_class = WEIGHT_CLASS_TINY
	item_price = 600
	/// Ile razy jeszcze zadziała
	var/charges = 3

/obj/item/excavation_activator_key/examine(mob/user)
	. = ..()
	. += span_notice("Wygląda na to, że wytrzyma jeszcze [charges] użycia.")

/obj/item/excavation_activator_key/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag)
		return
	var/datum/component/xenoartifact/artifact = target.GetComponent(/datum/component/xenoartifact)
	if(!artifact)
		return
	if(!do_after(user, 2 SECONDS, target = target))
		return
	if(QDELETED(src) || QDELETED(target) || QDELETED(artifact) || charges <= 0)
		return
	user.visible_message(span_notice("[user] przykłada [src] do [target]."), span_notice("Przykładasz [src] do [target]. Artefakt budzi się."))
	artifact.trigger(TRUE)
	charges--
	if(charges <= 0)
		visible_message(span_warning("[src] kruszy się w pył."))
		qdel(src)

// ---------------------------------------------------------------- obca broń

/// Obce ostrze: broń biała o losowych właściwościach, czasem z cechami artefaktu (Goon melee, CHOMP artifact_blade)
/obj/item/excavation_alien_blade
	name = "obce ostrze"
	desc = "Długie, lekko zakrzywione ostrze z materiału, który nie przypomina żadnego metalu."
	icon_state = "claymore"
	item_state = "claymore"
	lefthand_file = 'icons/mob/inhands/weapons/swords_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/swords_righthand.dmi'
	hitsound = 'sound/weapons/bladeslice.ogg'
	slot_flags = ITEM_SLOT_BELT | ITEM_SLOT_BACK
	w_class = WEIGHT_CLASS_NORMAL
	sharpness = IS_SHARP
	attack_verb = list("tnie", "sieka", "dźga", "kroi")
	force = 15
	throwforce = 10
	item_price = 800

/obj/item/excavation_alien_blade/Initialize(mapload)
	. = ..()
	force = rand(10, 25)
	throwforce = rand(5, 20)
	armour_penetration = pick(0, 0, 10, 20, 30)
	color = pick("#a0ffd0", "#d0a0ff", "#ffd0a0", "#a0d0ff")
	if(prob(25))
		AddComponent(/datum/component/xenoartifact, null, null, FALSE, FALSE)

/// Obca broń energetyczna: strzela losowym rodzajem pocisku (Goon energygun, Monke artifact_gun)
/obj/item/gun/energy/excavation_alien
	name = "obca broń energetyczna"
	desc = "Broń o kształcie, który trudno opisać. Nie wiadomo, czym strzela, dopóki się nie spróbuje."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "egun3"
	item_state = "laser"
	automatic_charge_overlays = FALSE
	item_price = 1200
	var/static/list/possible_shots = list(
		/obj/item/ammo_casing/energy/laser = 30,
		/obj/item/ammo_casing/energy/disabler = 25,
		/obj/item/ammo_casing/energy/ion = 15,
		/obj/item/ammo_casing/energy/laser/scatter = 10,
		/obj/item/ammo_casing/energy/xray = 10,
		/obj/item/ammo_casing/energy/laser/heavy = 5,
	)

/obj/item/gun/energy/excavation_alien/Initialize(mapload)
	ammo_type = list(pickweight(possible_shots))
	icon_state = pick("egun3", "egun4", "egun5")
	. = ..()
	cell.charge = rand(0, cell.maxcharge)
	update_icon()

// ---------------------------------------------------------------- obce narzędzia i pojemniki

/// Obce ogniwo: bardzo pojemne ogniwo (Goon powercell)
/obj/item/stock_parts/cell/excavation_alien
	name = "obce ogniwo"
	desc = "Gładki walec z ciemnego metalu. Pasuje do gniazd ogniw i mieści zaskakująco dużo energii."
	color = "#80ffc0"
	maxcharge = 40000
	chargerate = 2000
	ratingdesc = FALSE
	item_price = 800

/obj/item/stock_parts/cell/excavation_alien/Initialize(mapload)
	. = ..()
	charge = rand(0, maxcharge)
	update_icon()

/// Obce narzędzie górnicze: kruszy skałę bardzo szybko (Goon mining)
/obj/item/pickaxe/excavation_alien
	name = "obce narzędzie górnicze"
	desc = "Narzędzie o ostrzu, które drży przy dotknięciu skały. Kruszy ją w mgnieniu oka."
	color = "#c0a0ff"
	toolspeed = 0.2
	item_price = 800

/// Torba bez dna (Goon bag_of_holding): mieści tyle co plecak bluespace
/obj/item/storage/backpack/holding/excavation
	name = "torba bez dna"
	desc = "Stara torba z obcej tkaniny. W środku jest znacznie więcej miejsca, niż powinno."
	color = "#a08060"

/// Pojemnik z niespodzianką (Goon container): w środku leży coś losowego
/obj/item/storage/box/excavation_surprise
	name = "obcy pojemnik"
	desc = "Szczelnie zamknięty pojemnik obcej roboty. Coś w nim grzechocze."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "box"
	illustration = null
	var/static/list/possible_contents = list(
		/obj/item/stack/sheet/mineral/gold/five = 10,
		/obj/item/stack/sheet/mineral/silver/five = 10,
		/obj/item/stack/sheet/mineral/diamond = 5,
		/obj/item/stack/spacecash/c200 = 10,
		/obj/item/coin/gold = 10,
		/obj/item/coin/silver = 10,
		/obj/item/excavation_glowing_crystal = 8,
		/obj/item/excavation_fossil/bone = 8,
		/obj/item/toy/plush/carpplushie = 4,
		/obj/item/food/candy = 10,
		/obj/item/clothing/mask/gas/excavation_breather = 2,
	)

/obj/item/storage/box/excavation_surprise/PopulateContents()
	for(var/i in 1 to rand(2, 4))
		var/content_type = pickweight(possible_contents)
		new content_type(src)

/// Obcy instrument (Goon instrument): gra dźwiękami wielu instrumentów
/obj/item/instrument/piano_synth/excavation
	name = "obcy instrument"
	desc = "Instrument z rurek i strun, jakiego nie zna żaden muzyk. Potrafi brzmieć jak wiele innych."
	color = "#c0ffa0"
	item_price = 400

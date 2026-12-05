/*
	Przeklęte przedmioty i demon (nauka, PR A, XA11, D24: klątwy powiązane z kultem albo heretykiem)

	Pomysł: Archangel i Cadia (tylko pomysł, bez kodu). Zwykły z wyglądu przedmiot nosi pod spodem komponent artefaktu
	bez zmiany wyglądu: ukryty aktywator (podniesienie, założenie, użycie albo cios), jeden efekt z puli kultu albo
	heretyka i licznik użyć (Exhaustible). Rzadko siedzi w nim demon sterowany przez ducha (rozbudowa minor/sentient).
	Kapelan zdejmuje klątwę Biblią albo świętą bronią. Kultysta, heretyk i kapelan rozpoznają klątwę na oko.
	Przedmioty trafiają do łupów ruin (ruinloot), także na planetach.
*/

#define XENOA_CURSE_CULT "kult"
#define XENOA_CURSE_HERETIC "heretyk"

/// Materiał przeklętego przedmiotu: bez wyglądu, bez narastającej niestabilności
/datum/xenoartifact_material/cursed
	name = "przeklęty"
	material_color = "#7a1020"
	material_parent = XENOA_URANIUM
	trait_flags = XENOA_URANIUM_TRAIT
	trait_malfunctions = 0
	max_trait_malfunctions = 0
	instability_step = 0
	custom_price = 300

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
// Ukryte aktywatory przeklętych przedmiotów. XENOA_HIDE_TRAIT: nie losują się do zwykłych artefaktów i nie ma ich w etykieciarce.

/datum/xenoartifact_trait/activator/cursed_pickup
	label_name = "Cursed: pickup"
	label_desc = "Cursed: klątwa budzi się, gdy ktoś podniesie przedmiot."
	flags = XENOA_HIDE_TRAIT
	weight = 0

/datum/xenoartifact_trait/activator/cursed_pickup/register_parent(datum/source)
	. = ..()
	if(component_parent?.parent)
		RegisterSignal(component_parent.parent, COMSIG_ITEM_PICKUP, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_a))

/datum/xenoartifact_trait/activator/cursed_pickup/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, COMSIG_ITEM_PICKUP)
	return ..()

/datum/xenoartifact_trait/activator/cursed_equip
	label_name = "Cursed: equip"
	label_desc = "Cursed: klątwa budzi się, gdy ktoś założy przedmiot."
	flags = XENOA_HIDE_TRAIT
	weight = 0

/datum/xenoartifact_trait/activator/cursed_equip/register_parent(datum/source)
	. = ..()
	if(component_parent?.parent)
		RegisterSignal(component_parent.parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equip))

/datum/xenoartifact_trait/activator/cursed_equip/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, COMSIG_ITEM_EQUIPPED)
	return ..()

/datum/xenoartifact_trait/activator/cursed_equip/proc/on_equip(datum/source, mob/equipper, slot)
	SIGNAL_HANDLER

	if(slot & ITEM_SLOT_HANDS)
		return
	trigger_artifact(equipper)

/datum/xenoartifact_trait/activator/cursed_use
	label_name = "Cursed: use"
	label_desc = "Cursed: klątwa budzi się, gdy ktoś użyje przedmiotu w dłoni."
	flags = XENOA_HIDE_TRAIT
	weight = 0

/datum/xenoartifact_trait/activator/cursed_use/register_parent(datum/source)
	. = ..()
	if(component_parent?.parent)
		RegisterSignal(component_parent.parent, COMSIG_ITEM_ATTACK_SELF, TYPE_PROC_REF(/datum/xenoartifact_trait/activator, translation_type_a))

/datum/xenoartifact_trait/activator/cursed_use/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, COMSIG_ITEM_ATTACK_SELF)
	return ..()

/datum/xenoartifact_trait/activator/cursed_hit
	label_name = "Cursed: hit"
	label_desc = "Cursed: klątwa spada na tego, kogo uderzy się przedmiotem."
	flags = XENOA_HIDE_TRAIT
	weight = 0

/datum/xenoartifact_trait/activator/cursed_hit/register_parent(datum/source)
	. = ..()
	if(component_parent?.parent)
		RegisterSignal(component_parent.parent, COMSIG_ITEM_ATTACK, PROC_REF(on_hit))

/datum/xenoartifact_trait/activator/cursed_hit/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, COMSIG_ITEM_ATTACK)
	return ..()

/datum/xenoartifact_trait/activator/cursed_hit/proc/on_hit(datum/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER

	trigger_artifact(target)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Demon w przedmiocie: świadomość z minor/sentient pod inną nazwą i z zasadami.
	Ograniczenia: nie wychodzi z przedmiotu, klątwę rzuca tylko obok (zasięg artefaktu), z odnowieniem artefaktu,
	a każda klątwa zużywa licznik użyć. Gdy licznik się skończy albo kapelan zdejmie klątwę, demon znika.
*/
/datum/xenoartifact_trait/minor/sentient/demon
	label_name = "Demonic"
	label_desc = "Demonic: w przedmiocie mieszka demon, który sam rzuca klątwę."
	flags = XENOA_HIDE_TRAIT

/datum/xenoartifact_trait/minor/sentient/demon/setup_sentience(ckey)
	. = ..()
	if(!sentience)
		return
	sentience.name = "demon [sentience.name]"
	sentience.real_name = "[sentience.name] - [component_parent?.parent]"
	to_chat(sentience, "<span class='cult'>Jesteś demonem uwięzionym w przedmiocie. Rzucasz jego klątwę na kogoś obok. Nie możesz opuścić przedmiotu, a każda klątwa przybliża twój koniec.</span>")
	var/atom/cursed_item = component_parent?.parent
	log_game("[key_name(sentience)] został demonem w przeklętym przedmiocie [cursed_item] w [AREACOORD(cursed_item)]")

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Znak klątwy: kto ją rozpozna i jak ją zdjąć
*/
/datum/component/xenoa_cursed
	///XENOA_CURSE_CULT albo XENOA_CURSE_HERETIC
	var/lore = XENOA_CURSE_CULT

/datum/component/xenoa_cursed/Initialize(set_lore)
	if(!isitem(parent))
		return COMPONENT_INCOMPATIBLE
	lore = set_lore || lore

/datum/component/xenoa_cursed/RegisterWithParent()
	RegisterSignal(parent, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(parent, COMSIG_PARENT_ATTACKBY, PROC_REF(on_attackby))

/datum/component/xenoa_cursed/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_PARENT_EXAMINE, COMSIG_PARENT_ATTACKBY))

/datum/component/xenoa_cursed/proc/on_examine(datum/source, mob/user, list/examine_text)
	SIGNAL_HANDLER

	var/datum/component/xenoartifact/artifact_component = parent.GetComponent(/datum/component/xenoartifact)
	if(!artifact_component || artifact_component.calcified)
		return
	if(user.mind?.holy_role)
		examine_text += "<span class='warning'>Ciąży na tym przedmiocie klątwa. Modlitwa z Biblią albo święta broń mogą ją zdjąć.</span>"
	else if(lore == XENOA_CURSE_CULT && IS_CULTIST(user))
		examine_text += "<span class='cult'>Wyczuwasz na nim znak Geometry Krwi. Ktoś z naszych zostawił tu klątwę.</span>"
	else if(lore == XENOA_CURSE_HERETIC && IS_HERETIC(user))
		examine_text += "<span class='hypnophrase'>Na przedmiocie lśni ślad Mansusa. Ktoś przeszedł tędy przez Drzwi i zostawił klątwę.</span>"

/datum/component/xenoa_cursed/proc/on_attackby(datum/source, obj/item/tool, mob/living/user, params)
	SIGNAL_HANDLER

	if(!user.mind?.holy_role || !(istype(tool, /obj/item/storage/book/bible) || istype(tool, /obj/item/nullrod)))
		return
	INVOKE_ASYNC(src, PROC_REF(purify), user)
	return COMPONENT_NO_AFTERATTACK

/// Kapelan zdejmuje klątwę (z krótką modlitwą)
/datum/component/xenoa_cursed/proc/purify(mob/living/user)
	var/obj/item/item_parent = parent
	user.visible_message("<span class='notice'>[user] zaczyna się modlić nad [item_parent].</span>", "<span class='notice'>Modlisz się nad [item_parent]...</span>")
	if(!do_after(user, 3 SECONDS, item_parent))
		return
	if(QDELETED(src))
		return
	user.visible_message("<span class='notice'>Z [item_parent] ulatuje ciemny dym. Klątwa została zdjęta.</span>")
	playsound(item_parent, 'sound/effects/pray_chaplain.ogg', 50, TRUE)
	log_game("[key_name(user)] zdjął klątwę z [item_parent] w [AREACOORD(item_parent)]")
	xenoa_lift_curse(item_parent)

/// Zdejmuje klątwę: przedmiot staje się zwykłym przedmiotem
/proc/xenoa_lift_curse(obj/item/target)
	var/datum/component/xenoartifact/artifact_component = target.GetComponent(/datum/component/xenoartifact)
	if(artifact_component)
		qdel(artifact_component)
	var/datum/component/xenoa_cursed/curse = target.GetComponent(/datum/component/xenoa_cursed)
	if(curse)
		qdel(curse)

/// Nakłada na zwykły przedmiot klątwę z puli kultu albo heretyka. Zwraca komponent artefaktu.
/proc/xenoa_curse_item(obj/item/target, lore, demon = FALSE)
	lore = lore || pick(XENOA_CURSE_CULT, XENOA_CURSE_HERETIC)
	var/list/activators = list(/datum/xenoartifact_trait/activator/cursed_pickup, /datum/xenoartifact_trait/activator/cursed_use)
	if(target.slot_flags & ~ITEM_SLOT_HANDS)
		activators += /datum/xenoartifact_trait/activator/cursed_equip
	if(target.force)
		activators += /datum/xenoartifact_trait/activator/cursed_hit
	var/list/curses
	if(lore == XENOA_CURSE_CULT)
		curses = list(
			/datum/xenoartifact_trait/major/bloodletting,
			/datum/xenoartifact_trait/major/cursing,
			/datum/xenoartifact_trait/major/harming,
			/datum/xenoartifact_trait/major/umbral,
			/datum/xenoartifact_trait/major/bonking,
		)
	else
		curses = list(
			/datum/xenoartifact_trait/major/haunting,
			/datum/xenoartifact_trait/major/empathic/dread,
			/datum/xenoartifact_trait/major/blinding,
			/datum/xenoartifact_trait/major/seeing,
			/datum/xenoartifact_trait/major/polymorphic,
			/datum/xenoartifact_trait/major/petrifying,
		)
	var/list/traits = list(pick(activators), pick(curses), /datum/xenoartifact_trait/minor/exhaustible)
	if(demon)
		traits += /datum/xenoartifact_trait/minor/sentient/demon
	var/datum/component/xenoartifact/artifact_component = target.AddComponent(/datum/component/xenoartifact, /datum/xenoartifact_material/cursed, traits, FALSE, FALSE, FALSE)
	target.AddComponent(/datum/component/xenoa_cursed, lore)
	return artifact_component

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/// Losowy przeklęty przedmiot (w łupach ruin)
/obj/effect/spawner/xenoa_cursed_item
	name = "przeklęty przedmiot"
	icon = 'icons/effects/landmarks_spawners.dmi'
	icon_state = "random_loot"
	///Szansa na demona w środku
	var/demon_chance = 10

/obj/effect/spawner/xenoa_cursed_item/Initialize(mapload)
	. = ..()
	var/static/list/bases = list(
		/obj/item/clothing/gloves/color/black,
		/obj/item/clothing/neck/scarf/black,
		/obj/item/clothing/glasses/regular,
		/obj/item/clothing/head/fedora,
		/obj/item/clothing/mask/bandana/black,
		/obj/item/kitchen/knife,
		/obj/item/candle,
		/obj/item/pen/fountain,
		/obj/item/lighter,
		/obj/item/toy/plush/carpplushie,
		/obj/item/flashlight/lantern,
		/obj/item/cane,
	)
	var/base_type = pick(bases)
	var/obj/item/cursed = new base_type(get_turf(src))
	xenoa_curse_item(cursed, null, prob(demon_chance))
	return INITIALIZE_HINT_QDEL

// Łupy ruin (także planet) czasem kryją przeklęty przedmiot
/obj/effect/spawner/lootdrop/ruinloot/basic/Initialize(mapload)
	loot[/obj/effect/spawner/xenoa_cursed_item] = 1
	return ..()

/obj/effect/spawner/lootdrop/ruinloot/important/Initialize(mapload)
	loot[/obj/effect/spawner/xenoa_cursed_item] = 2
	return ..()

#undef XENOA_CURSE_CULT
#undef XENOA_CURSE_HERETIC

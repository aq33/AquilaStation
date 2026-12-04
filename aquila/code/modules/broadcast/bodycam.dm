// AQUILA: kamera nasobna (pomysł i sprite z Shiptest code/game/objects/items/bodycamera.dm)
// Mała kamera na szyję albo pasek. Nadaje jak kamera reporterska (telewizory rozrywkowe, Spess.tv, kanał rozrywkowy),
// ale nie zajmuje rąk: reporter relacjonuje abordaż albo desant z bronią w ręku.
// Różnice względem Shiptest: zamiast osobnego typu kamery w sieci kamer to odmiana naszej kamery reporterskiej
// (sieć kuratora, mikrofon, nazwa programu), włączana przyciskiem akcji, bez zmiany sieci multitoolem.

/obj/item/broadcast_camera/bodycam
	name = "kamera nasobna"
	desc = "Mała, wytrzymała kamera na szyję albo pasek. Nadaje obraz i dźwięk na żywo do telewizorów rozrywkowych, nie zajmując rąk."
	icon = 'aquila/icons/obj/curator.dmi'
	icon_state = "bodycamera-off"
	item_state = "electronic"
	lefthand_file = 'icons/mob/inhands/misc/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/misc/devices_righthand.dmi'
	force = 1
	throwforce = 3
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = FIRE_PROOF
	slot_flags = ITEM_SLOT_NECK | ITEM_SLOT_BELT
	broadcast_slots = ITEM_SLOT_HANDS | ITEM_SLOT_NECK | ITEM_SLOT_BELT
	broadcast_name = "Relacja z pierwszej linii"
	light_range = 0
	actions_types = list(/datum/action/item_action/toggle_bodycam)

/obj/item/broadcast_camera/bodycam/update_icon_state()
	. = ..()
	icon_state = active ? "bodycamera-on" : "bodycamera-off"
	item_state = "electronic"

/obj/item/broadcast_camera/bodycam/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Nadaje także z szyi i z paska. Włącza się przyciskiem akcji albo w ręce.</span>"

/datum/action/item_action/toggle_bodycam
	name = "Włącz/wyłącz kamerę nasobną"

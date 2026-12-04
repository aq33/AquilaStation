// AQUILA - Żandarmeria cz. 2, kajdanki: siła więzów, narzędzia do ich przecinania (A12) i przedmioty,
// które można przykuć do ręki (A11). Element przecinania: aquila/code/datums/elements/cuffsnapping.dm,
// przykuwanie: aquila/code/datums/elements/cuffable_item.dm.

/obj/item/restraints/handcuffs
	/// 0: kabel, opaski, taśma (tnie byle co), 1: metalowe kajdanki (tylko szczęki życia i ciężki sprzęt)
	var/restraint_strength = 1

/obj/item/restraints/handcuffs/cable
	restraint_strength = 0

/obj/item/restraints/handcuffs/fake
	restraint_strength = 0

// Narzędzia: przecinanie akcją dodatkową. Stary lewy klik przecinakiem (więzy z kabla) zostaje w core.
/obj/item/wirecutters/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffsnapping, 0 SECONDS, null)

/obj/item/kitchen/knife/combat/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffsnapping, 1 SECONDS, null)

/obj/item/powertool/jaws_of_life/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffsnapping, 0 SECONDS, 1 SECONDS)

/obj/item/fireaxe/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffsnapping, 1 SECONDS, 3 SECONDS)

// Przedmioty, które można przykuć do ręki (lista jak w tg, bez latarki)
/obj/item/storage/briefcase/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffable_item)

/obj/item/storage/lockbox/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffable_item)

/obj/item/pet_carrier/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffable_item)

/obj/item/storage/firstaid/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffable_item)

/obj/item/storage/toolbox/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffable_item)

/obj/item/shield/riot/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/cuffable_item)

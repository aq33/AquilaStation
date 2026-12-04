// AQUILA - uchwyt defibrylatora PENLITE, port z tgstation (code/game/machinery/defibrillator_mount.dm),
// sprite ramki z icons/obj/machines/defib_mount.dmi (CC-BY-SA 3.0); sprite na ścianie to nasz kierunkowy uchwyt
// z aquila/icons/obj/nascienne/ przemalowany na niebiesko jak PENLITE.
// Różnica: u nas zwykły uchwyt też ładuje defibrylator (stary kod Bee), więc PENLITE różni się tym, że ładuje od razu
// po postawieniu (także zmapowany z defibrylatorem w środku), a zwykły zaczyna ładować dopiero po włożeniu defibrylatora.

/obj/machinery/defibrillator_mount/charging
	name = "uchwyt defibrylatora PENLITE"
	desc = "Trzyma defibrylatory. Jeśli jakiś jest zamontowany, możesz chwycić elektrody. Wersja PENLITE sama powoli doładowuje włożony defibrylator."
	icon = 'aquila/icons/obj/nascienne/defib_mount_penlite.dmi'

/obj/machinery/defibrillator_mount/charging/Initialize(mapload)
	. = ..()
	begin_processing()

/obj/item/wallframe/defib_mount/charging
	name = "niepodłączony uchwyt defibrylatora PENLITE"
	desc = "Rama uchwytu defibrylatora PENLITE, który sam doładowuje włożony defibrylator. Po zamontowaniu nie da się jej zdjąć."
	icon = 'aquila/icons/obj/medical/techweb_medycyna.dmi'
	icon_state = "penlite_mount"
	custom_materials = list(/datum/material/iron = 2000, /datum/material/glass = 1000, /datum/material/silver = 1000)
	result_path = /obj/machinery/defibrillator_mount/charging

// AQUILA - projekty z przeglądu techweb innych kodów (raport/techweb_01_przeglad_kodow.md): medycyna i serwis.
// Koszty przeliczone z tg (arkusz tg = 100 jednostek, u nas 2000). Węzły najbliższe oryginałom:
// tg medbay_equip i chem_synthesis -> biotech, medbay_equip_adv -> adv_biotech, office_equip -> base (+ autolat),
// sanitation -> janitor. Kubek Mauna był w tg w węźle BEPIS, którego nie mamy, więc leży przy kawie w base.

/datum/design/chem_pack
	name = "Worek na lek do kroplówki"
	desc = "Plastikowy worek ciśnieniowy do podawania leków przez kroplówkę."
	id = "chem_pack"
	build_type = PROTOLATHE
	materials = list(/datum/material/plastic = 2000)
	build_path = /obj/item/reagent_containers/chem_pack
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/design/portable_chem_mixer
	name = "Przenośny mikser chemiczny"
	desc = "Przenośne urządzenie, które wydaje i miesza odczynniki. Odczynniki trzeba mu dać w zlewkach."
	id = "portable_chem_mixer"
	build_type = PROTOLATHE
	materials = list(/datum/material/plastic = 5000, /datum/material/iron = 10000, /datum/material/glass = 3000)
	build_path = /obj/item/storage/portable_chem_mixer
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/design/defibrillator_mount_charging
	name = "Uchwyt ścienny defibrylatora PENLITE"
	desc = "Rama ścienna na defibrylatory z zaciskami blokowanymi identyfikatorem i kablami, które powoli doładowują defibrylator."
	id = "defibrillator_mount_charging"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 2000, /datum/material/glass = 1000, /datum/material/silver = 1000)
	build_path = /obj/item/wallframe/defib_mount/charging
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/design/medical_bed
	name = "Łóżko medyczne"
	desc = "Łóżko ze sterylnych materiałów, w sam raz dla medycyny. Do przewożenia pacjentów albo do przejażdżek."
	id = "medical_bed"
	build_type = PROTOLATHE
	materials = list(/datum/material/titanium = 5400, /datum/material/plastic = 3400)
	build_path = /obj/structure/bed/medical
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/design/mauna_mug
	name = "Kubek Mauna"
	desc = "Ten wspaniały kubek nie pozwoli kawie wystygnąć!"
	id = "mauna_mug"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 2000, /datum/material/glass = 200)
	build_path = /obj/item/reagent_containers/glass/maunamug
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_SERVICE

/datum/design/ticket_machine
	name = "Rama automatu z numerkami"
	desc = "Automat na ścianę, który wydaje numerki do kolejki."
	id = "ticket_machine"
	build_type = AUTOLATHE | PROTOLATHE
	materials = list(/datum/material/iron = 14000, /datum/material/glass = 8000)
	build_path = /obj/item/wallframe/ticket_machine
	category = list("initial", "Construction", "Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SERVICE

/datum/design/ticket_machine_controller
	name = "Sterownik automatu z numerkami"
	desc = "Włożony do ramy przycisku wywołuje kolejny numerek automatu."
	id = "ticket_machine_controller"
	build_type = AUTOLATHE | PROTOLATHE
	materials = list(/datum/material/iron = 500, /datum/material/glass = 100)
	build_path = /obj/item/assembly/control/ticket_machine
	category = list("initial", "Misc", "Electronics")
	departmental_flags = DEPARTMENTAL_FLAG_SERVICE

/datum/design/vacuum_upgrade
	name = "Ulepszenie: odkurzacz"
	desc = "Odkurzacz, który można zamontować na wózku woźnego."
	id = "vacuum_upgrade"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 3000, /datum/material/glass = 200)
	build_path = /obj/item/janicart_upgrade/vacuum
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SERVICE

/datum/techweb_node/base/New()
	. = ..()
	design_ids += list("mauna_mug", "ticket_machine", "ticket_machine_controller")

/datum/techweb_node/biotech/New()
	. = ..()
	design_ids += list("chem_pack", "portable_chem_mixer", "medical_bed")

/datum/techweb_node/adv_biotech/New()
	. = ..()
	design_ids += "defibrillator_mount_charging"

/datum/techweb_node/janitor/New()
	. = ..()
	design_ids += "vacuum_upgrade"

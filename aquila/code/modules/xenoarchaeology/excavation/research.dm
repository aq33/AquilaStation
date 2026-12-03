// AQUILA - wykopaliska (nauka, PR B, XA3): węzeł techwebu, projekty i skrzynia zaopatrzenia.

/datum/techweb_node/aq_excavation
	id = "aq_excavation"
	tech_tier = 1
	display_name = "Ksenoarcheologia terenowa"
	description = "Narzędzia i maszyny do skuwania dziwnych skał z planet i asteroid."
	prereq_ids = list("basic_mining")
	design_ids = list(
		"excavation_hammer",
		"excavation_brush",
		"excavation_tape",
		"excavation_scanner",
		"excavation_bag",
		"excavation_belt",
		"excavation_digger",
		"excavation_researcher",
		"excavation_recoverer",
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = 1500)
	export_price = 2000

/datum/techweb_node/aq_excavation_advanced
	id = "aq_excavation_advanced"
	tech_tier = 3
	display_name = "Zaawansowana ksenoarcheologia"
	description = "Szybsze narzędzia wykopaliskowe i sprzęt do wydobywania dużych artefaktów z głazów."
	prereq_ids = list("aq_excavation", "anomaly_research")
	design_ids = list(
		"excavation_hammer_adv",
		"excavation_brush_adv",
		"excavation_scanner_adv",
		"excavation_bag_adv",
		"excavation_locator",
		"excavation_sampler",
		"excavation_spectrometer",
		"excavation_suspension",
		"excavation_reconstructor",
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = 4000)
	export_price = 4000

/datum/design/excavation_hammer
	name = "Młotek wykopaliskowy"
	desc = "Młotek z regulowaną głębokością uderzenia do skuwania dziwnych skał."
	id = "excavation_hammer"
	build_type = PROTOLATHE | AUTOLATHE
	materials = list(/datum/material/iron = 500, /datum/material/glass = 100)
	build_path = /obj/item/excavation_tool/hammer
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_brush
	name = "Pędzel wykopaliskowy"
	desc = "Pędzel do odsłaniania znalezisk z dziwnych skał."
	id = "excavation_brush"
	build_type = PROTOLATHE | AUTOLATHE
	materials = list(/datum/material/iron = 200, /datum/material/glass = 100)
	build_path = /obj/item/excavation_tool/brush
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_tape
	name = "Taśma miernicza"
	desc = "Taśma do mierzenia, ile skuto z dziwnej skały."
	id = "excavation_tape"
	build_type = PROTOLATHE | AUTOLATHE
	materials = list(/datum/material/iron = 200, /datum/material/glass = 100)
	build_path = /obj/item/excavation_tool/measuring_tape
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_scanner
	name = "Skaner głębokości"
	desc = "Skaner podający, na jakiej głębokości w skale leży znalezisko."
	id = "excavation_scanner"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 300, /datum/material/glass = 300)
	build_path = /obj/item/excavation_tool/depth_scanner
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_bag
	name = "Torba wykopaliskowa"
	desc = "Torba, która sama zgarnia dziwne skały spod nóg."
	id = "excavation_bag"
	build_type = PROTOLATHE | AUTOLATHE
	materials = list(/datum/material/iron = 500)
	build_path = /obj/item/storage/bag/excavation
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_belt
	name = "Pas ksenoarcheologa"
	desc = "Pas na narzędzia wykopaliskowe."
	id = "excavation_belt"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 300, /datum/material/glass = 100)
	build_path = /obj/item/storage/belt/excavation
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_hammer_adv
	name = "Zaawansowany młotek wykopaliskowy"
	desc = "Młotek wykopaliskowy z napędem udarowym: skuwa do 30 cm naraz, dwa razy szybciej."
	id = "excavation_hammer_adv"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 400, /datum/material/glass = 100, /datum/material/uranium = 400, /datum/material/gold = 200)
	build_path = /obj/item/excavation_tool/hammer/advanced
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/excavation_brush_adv
	name = "Zaawansowany pędzel wykopaliskowy"
	desc = "Pędzel z drgającym włosiem, cztery razy szybszy."
	id = "excavation_brush_adv"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 200, /datum/material/glass = 100, /datum/material/uranium = 400, /datum/material/gold = 200)
	build_path = /obj/item/excavation_tool/brush/advanced
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/excavation_scanner_adv
	name = "Zaawansowany skaner głębokości"
	desc = "Skaner podający dokładną głębokość znaleziska."
	id = "excavation_scanner_adv"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 200, /datum/material/glass = 200, /datum/material/uranium = 400, /datum/material/gold = 200)
	build_path = /obj/item/excavation_tool/depth_scanner/advanced
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/excavation_bag_adv
	name = "Pojemna torba wykopaliskowa"
	desc = "Torba wykopaliskowa na 50 skał."
	id = "excavation_bag_adv"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 500, /datum/material/uranium = 500, /datum/material/gold = 250)
	build_path = /obj/item/storage/bag/excavation/advanced
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/excavation_digger
	name = "Projekt maszyny (kopacz automatyczny)"
	desc = "Płytka drukowana kopacza automatycznego, który sam skuwa dziwne skały."
	id = "excavation_digger"
	build_path = /obj/item/circuitboard/machine/excavation_digger
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/excavation_researcher
	name = "Projekt maszyny (badacz znalezisk)"
	desc = "Płytka drukowana badacza, który zamienia znaleziska w punkty badań i odkryć."
	id = "excavation_researcher"
	build_path = /obj/item/circuitboard/machine/excavation_researcher
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/excavation_recoverer
	name = "Projekt maszyny (odzyskiwacz znalezisk)"
	desc = "Płytka drukowana odzyskiwacza, który naprawia uszkodzone znaleziska."
	id = "excavation_recoverer"
	build_path = /obj/item/circuitboard/machine/excavation_recoverer
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/// Zestaw ksenoarcheologa z zaopatrzenia: narzędzia na start, zanim nauka zbada węzeł
/datum/design/excavation_locator
	name = "Licznik anomalii"
	desc = "Wykrywacz, który wskazuje najbliższy głaz z dużym artefaktem."
	id = "excavation_locator"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500, /datum/material/silver = 500)
	build_path = /obj/item/excavation_locator
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/excavation_sampler
	name = "Próbnik rdzeniowy"
	desc = "Wiertło do pobierania próbek z głazów i dziwnych skał."
	id = "excavation_sampler"
	build_type = PROTOLATHE | AUTOLATHE
	materials = list(/datum/material/iron = 800, /datum/material/glass = 200)
	build_path = /obj/item/excavation_sampler
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

/datum/design/board/excavation_spectrometer
	name = "Projekt maszyny (spektrometr)"
	desc = "Płytka drukowana spektrometru, który bada próbki skał."
	id = "excavation_spectrometer"
	build_path = /obj/item/circuitboard/machine/excavation_spectrometer
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/excavation_suspension
	name = "Projekt maszyny (generator pola zawieszenia)"
	desc = "Płytka drukowana generatora pola, które chroni kruche znaleziska."
	id = "excavation_suspension"
	build_path = /obj/item/circuitboard/machine/suspension_generator
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/board/excavation_reconstructor
	name = "Projekt maszyny (rekonstruktor)"
	desc = "Płytka drukowana rekonstruktora, który odtwarza wymarłe gatunki ze skamielin."
	id = "excavation_reconstructor"
	build_path = /obj/item/circuitboard/machine/excavation_reconstructor
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/supply_pack/science/excavation
	name = "Zestaw ksenoarcheologa"
	desc = "Dwa pasy ksenoarcheologa z młotkiem, pędzlem, taśmą, skanerem głębokości i GPS oraz dwie torby wykopaliskowe."
	cost = 1500
	contains = list(
		/obj/item/storage/belt/excavation/full,
		/obj/item/storage/belt/excavation/full,
		/obj/item/storage/bag/excavation,
		/obj/item/storage/bag/excavation,
	)
	crate_name = "skrzynia ksenoarcheologa"
	crate_type = /obj/structure/closet/crate/science

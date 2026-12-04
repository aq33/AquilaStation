// NAUKA C: projekty i dyski nowych programów nanitów (nauka_c_programs.dm). Węzły techwebu w all_nodes.dm

/datum/design/nanites/armblade
	name = "Ostrze z nanitów"
	desc = "Po aktywacji nanity formują wokół ramienia nosiciela ostre ostrze."
	id = "armblade_nanites"
	program_type = /datum/nanite_program/armblade
	category = list("Weaponized Nanites")

/datum/design/nanites/vampire
	name = "Wampiryczna synteza"
	desc = "Nanity zużywają krew nosiciela, by replikować się znacznie szybciej. Nie mają wbudowanego ogranicznika."
	id = "vampire_nanites"
	program_type = /datum/nanite_program/vampire
	category = list("Utility Nanites")

/datum/design/nanites/signaler
	name = "Zdalny sygnalizator"
	desc = "Nanity wysyłają impuls do wszystkich zdalnych sygnalizatorów na danej częstotliwości i kodzie."
	id = "remote_signal_nanites"
	program_type = /datum/nanite_program/signaler
	category = list("Utility Nanites")

/datum/design/nanites/sensor_receiver
	name = "Odbiornik zdalnych sygnałów"
	desc = "Nanity odbierają sygnały ze zdalnych sygnalizatorów i zamieniają je na sygnały nanitów."
	id = "sensor_receiver_nanites"
	program_type = /datum/nanite_program/sensor/receiver
	category = list("Sensor Nanites")

/datum/design/nanites/sensor_blood
	name = "Czujnik krwi"
	desc = "Nanity odbierają sygnał, gdy objętość krwi nosiciela jest powyżej/poniżej docelowego progu procentowego."
	id = "sensor_blood_nanites"
	program_type = /datum/nanite_program/sensor/blood
	category = list("Sensor Nanites")

/datum/design/nanites/sensor_nutrition
	name = "Czujnik odżywienia"
	desc = "Nanity odbierają sygnał, gdy odżywienie nosiciela jest powyżej/poniżej docelowego progu procentowego."
	id = "sensor_nutrition_nanites"
	program_type = /datum/nanite_program/sensor/nutrition
	category = list("Sensor Nanites")

/datum/design/nanites/sensor_emote
	name = "Czujnik emotek"
	desc = "Nanity wysyłają sygnał, gdy nosiciel świadomie wykona daną emotkę."
	id = "sensor_emote_nanites"
	program_type = /datum/nanite_program/sensor/emote
	category = list("Sensor Nanites")

/datum/design/nanites/dermal_toggle
	name = "Przełącznik skórny"
	desc = "Wyświetla na skórze nosiciela przełącznik, którym można wysłać nanitom sygnał włączenia i wyłączenia."
	id = "dermal_toggle_nanites"
	program_type = /datum/nanite_program/dermal_button/toggle
	category = list("Utility Nanites")

/datum/design/nanites/pyramid
	name = "Protokół piramidy"
	desc = "Protokół replikacji: dodatkowe 1,2 jednostki objętości na sekundę, gdy nasycenie nanitami przekracza 80%."
	id = "pyramid_nanites"
	program_type = /datum/nanite_program/protocol/pyramid
	category = list("Protocols_Nanites")

/datum/design/nanites/hive
	name = "Protokół roju"
	desc = "Protokół replikacji: wydajniejsza siatka magazynowa zwiększa maksymalną objętość nanitów o 250."
	id = "hive_nanites"
	program_type = /datum/nanite_program/protocol/hive
	category = list("Protocols_Nanites")

/datum/design/nanites/synergy
	name = "Protokół synergii"
	desc = "Protokół replikacji: przyspiesza replikację o do 2 jednostek na sekundę, zależnie od nasycenia."
	id = "synergy_nanites"
	program_type = /datum/nanite_program/protocol/synergy
	category = list("Protocols_Nanites")

/datum/design/nanites/unsafe_storage
	name = "Protokół S.L.O."
	desc = "Protokół replikacji: wyłącza zabezpieczenia, maksymalna objętość do 2000, ale powyżej 500 nanity uszkadzają narządy nosiciela."
	id = "unsafe_storage_nanites"
	program_type = /datum/nanite_program/protocol/unsafe_storage
	category = list("Protocols_Nanites")

/datum/design/nanites/gravity
	name = "Przewodzenie pola grawitacyjno-kinetycznego"
	desc = "Nanity przewodzą przez nosiciela sztuczne pole grawitacyjne."
	id = "gravity_nanites"
	program_type = /datum/nanite_program/gravity
	category = list("Utility Nanites")

/datum/design/nanites/nanite_injector
	name = "Nanomechaniczny układ iniekcyjny"
	desc = "Gdy jest aktywny, wciąga dużą część nanitów nosiciela do iniektora z nanitów, którym można przekazać je innym."
	id = "injector_nanites"
	program_type = /datum/nanite_program/nanite_injector
	category = list("Utility Nanites")

/datum/design/nanites/oxygen_rush
	name = "Odtlenianie pęcherzykowe"
	desc = "Nanity leczą 10 punktów niedotlenienia na sekundę kosztem 4 punktów obrażeń płuc na sekundę."
	id = "oxygen_rush_nanites"
	program_type = /datum/nanite_program/oxygen_rush
	category = list("Medical Nanites")

/datum/design/nanites/slow
	name = "Upośledzenie mięśni"
	desc = "Nanity wymuszają skurcze mięśni, spowalniając nosiciela."
	id = "slowing_nanites"
	program_type = /datum/nanite_program/slow
	category = list("Suppression Nanites")

/datum/design/nanites/conversation_filter
	name = "Filtr rozmów"
	desc = "Nanity pozwalają odfiltrować wybrane wyrażenia z tego, co słyszy nosiciel."
	id = "word_filter_nanites"
	program_type = /datum/nanite_program/conversation_filter
	category = list("Suppression Nanites")

/obj/item/disk/nanite_program/armblade
	program_type = /datum/nanite_program/armblade

/obj/item/disk/nanite_program/vampire
	program_type = /datum/nanite_program/vampire

/obj/item/disk/nanite_program/signaler
	program_type = /datum/nanite_program/signaler

/obj/item/disk/nanite_program/sensor_receiver
	program_type = /datum/nanite_program/sensor/receiver

/obj/item/disk/nanite_program/sensor_blood
	program_type = /datum/nanite_program/sensor/blood

/obj/item/disk/nanite_program/sensor_nutrition
	program_type = /datum/nanite_program/sensor/nutrition

/obj/item/disk/nanite_program/sensor_emote
	program_type = /datum/nanite_program/sensor/emote

/obj/item/disk/nanite_program/dermal_toggle
	program_type = /datum/nanite_program/dermal_button/toggle

/obj/item/disk/nanite_program/pyramid
	program_type = /datum/nanite_program/protocol/pyramid

/obj/item/disk/nanite_program/hive
	program_type = /datum/nanite_program/protocol/hive

/obj/item/disk/nanite_program/synergy
	program_type = /datum/nanite_program/protocol/synergy

/obj/item/disk/nanite_program/unsafe_storage
	program_type = /datum/nanite_program/protocol/unsafe_storage

/obj/item/disk/nanite_program/gravity
	program_type = /datum/nanite_program/gravity

/obj/item/disk/nanite_program/nanite_injector
	program_type = /datum/nanite_program/nanite_injector

/obj/item/disk/nanite_program/oxygen_rush
	program_type = /datum/nanite_program/oxygen_rush

/obj/item/disk/nanite_program/slow
	program_type = /datum/nanite_program/slow

/obj/item/disk/nanite_program/conversation_filter
	program_type = /datum/nanite_program/conversation_filter

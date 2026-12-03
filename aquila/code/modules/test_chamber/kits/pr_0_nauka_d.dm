// Nauka: planety i maszyny (aquila/code/modules/research/telescience/ i reszta PR-a D)

/datum/test_chamber_kit/pr_nauka_d
	name = "Nauka: telenauka, planety i maszyny"
	pr = "aq33/AquilaStation#0"
	description = "Telenauka z Goona. 1) Postaw telepad i konsolę z zestawu, przyłóż multitool do padu, potem do konsoli: lampka „brak połączenia” na padzie gaśnie. \
		2) Zakładka „Współrzędne”: wybierz sektor (pokład okrętu, planeta z powierzchnią, wrak), wpisz X i Y, połóż kartkę na padzie i wciśnij Wyślij. GPS z zestawu pokaże, gdzie wylądowała (ślad energii znika po 10 s). Dwa strzały wystarczą, żeby wyliczyć mnożnik (1, 2 albo 4) i przesunięcie (0–100) każdej osi; potem trzeci trafia w kratkę. Podręcznik opisuje zasadę bez liczb. \
		3) Skanuj pokazuje atmosferę w celu; złe współrzędne (ułamek albo poza sektorem) dają w dzienniku oś z błędem, a przy Wyślij/Ściągnij efekt uboczny (błysk, iskry, rozrzut, ogień, mutacja, przywołanie myszy albo karaluchów, na planecie fauny planety). \
		4) Zakładka „Nadajniki”: włącz nadajnik z zestawu i połóż go gdzieś (także na planecie), wybierz go w konsoli i wyślij albo ściągnij: trafia dokładnie w kratkę nadajnika, ściąga to, co na niej stoi, a sam nadajnik zostaje. Portal otwiera przejście na 30 s, drugi raz zamyka. \
		5) Po skoku FTL i w czasie niestabilności napędu wartości wzoru losują się od nowa. Każdy strzał jest w logu (Investigate: telesci)."
	items = list(
		/obj/item/circuitboard/machine/telesci_pad = 1,
		/obj/item/circuitboard/computer/telescience = 1,
		/obj/item/multitool = 1,
		/obj/item/gps = 2,
		/obj/item/beacon = 2,
		/obj/item/book/manual/telescience_goon = 1,
		/obj/item/paper = 5,
	)

/datum/test_chamber_kit/pr_nauka_d/setup(list/spawned, list/turfs, turf/center, mob/user)
	var/turf/pad_turf = locate(center.x - 1, center.y, center.z)
	var/turf/console_turf = locate(center.x + 1, center.y, center.z)
	if(!pad_turf || !console_turf)
		return
	var/obj/machinery/telesci_pad/pad = new(pad_turf)
	var/obj/machinery/computer/telescience/console = new(console_turf)
	console.link_pad(pad)
	spawned += pad
	spawned += console

// Nauka: planety i maszyny (aquila/code/modules/research/telescience/ i reszta PR-a D)

/datum/test_chamber_kit/pr_nauka_d
	name = "Nauka: telenauka, planety i maszyny"
	pr = "aq33/AquilaStation#0"
	description = "Telenauka z Goona. 1) Postaw telepad i konsolę z zestawu, przyłóż multitool do padu, potem do konsoli: lampka „brak połączenia” na padzie gaśnie. \
		2) Zakładka „Współrzędne”: wybierz sektor (pokład okrętu, planeta z powierzchnią, wrak), wpisz X i Y, połóż kartkę na padzie i wciśnij Wyślij. GPS z zestawu pokaże, gdzie wylądowała (ślad energii znika po 10 s). Dwa strzały wystarczą, żeby wyliczyć mnożnik (1, 2 albo 4) i przesunięcie (0–100) każdej osi; potem trzeci trafia w kratkę. Podręcznik opisuje zasadę bez liczb. \
		3) Skanuj pokazuje atmosferę w celu; złe współrzędne (ułamek albo poza sektorem) dają w dzienniku oś z błędem, a przy Wyślij/Ściągnij efekt uboczny (błysk, iskry, rozrzut, ogień, mutacja, przywołanie myszy albo karaluchów, na planecie fauny planety). \
		4) Zakładka „Nadajniki”: włącz nadajnik z zestawu i połóż go gdzieś (także na planecie), wybierz go w konsoli i wyślij albo ściągnij: trafia dokładnie w kratkę nadajnika, ściąga to, co na niej stoi, a sam nadajnik zostaje. Portal otwiera przejście na 30 s, drugi raz zamyka. \
		5) Po skoku FTL i w czasie niestabilności napędu wartości wzoru losują się od nowa. Każdy strzał jest w logu (Investigate: telesci). \
		6) Gogle naukowe: obejrzyj (Shift+klik) nieznany obiekt z komponentem badań i stój przy nim 5 s, żeby go zbadać. Skaner odkryć z zestawu zbiera też dane z raportu autopsji, chorego z objawami, ekstraktu szlamu i mecha (każde źródło raz). \
		7) Dyski B.E.P.I.S. z zestawu: włóż do konsoli badań, odblokowują po jednym węźle. \
		8) Teleskop kwantowy (komputer obok padu): wybierz sygnał, klikaj w niebo, okręgi wskazują odległość. Trafienie blisko celu odkrywa planetę, wrak albo ukryty układ; przy planecie i wraku wydrukuj dysk i włóż go do teleportera dalekiego zasięgu, potem Wyślij (stań na nim) i Ściągnij. \
		9) Skaner pomiarowy na planecie: kliknij zwierzę albo roślinę (także z dystansu do 7 kratek), nowy gatunek daje punkty, katalog widać przy oglądaniu skanera. \
		10) Pad kwantowy zabrany na planetę wraca obok połączonego padu, gdy powierzchnia znika po odlocie. \
		11) Stopy: stal uranowa, stop kwasoodporny i termostal (protolat, węzeł zaawansowanej technologii górniczej). Dwa arkusze na dźwigarze dają ścianę: uranowa znosi wybuchy, kwasoodporna kwas, termostali nie przepali termit."
	items = list(
		/obj/item/circuitboard/machine/telesci_pad = 1,
		/obj/item/circuitboard/computer/telescience = 1,
		/obj/item/multitool = 1,
		/obj/item/gps = 2,
		/obj/item/beacon = 2,
		/obj/item/book/manual/telescience_goon = 1,
		/obj/item/paper = 5,
		/obj/item/clothing/glasses/science = 1,
		/obj/item/discovery_scanner = 1,
		/obj/item/slime_extract/grey = 1,
		/obj/item/disk/tech_disk/research/mod_experimental = 1,
		/obj/item/disk/tech_disk/research/sticky_basic = 1,
		/obj/item/pinpointer/survey = 1,
		/obj/item/circuitboard/machine/quantumpad = 2,
		/obj/item/stack/sheet/aquila_alloy/uranium_steel/fifty = 1,
		/obj/item/stack/sheet/aquila_alloy/acidproof/fifty = 1,
		/obj/item/stack/sheet/aquila_alloy/thermosteel/fifty = 1,
		/obj/item/stack/sheet/iron/fifty = 1,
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
	var/turf/scope_turf = locate(center.x + 1, center.y + 2, center.z)
	var/turf/lrt_turf = locate(center.x - 1, center.y + 2, center.z)
	if(scope_turf)
		spawned += new /obj/machinery/computer/telescope(scope_turf)
	if(lrt_turf)
		spawned += new /obj/machinery/long_range_teleporter(lrt_turf)

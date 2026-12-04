// Techweb z innych kodów: przedmioty do druku wybrane w przeglądzie raport/techweb_01_przeglad_kodow.md.
// Projekty sprawdź też w protolacie i fabrykatorze po odblokowaniu węzłów (konsola R&D z adminowskim odblokowaniem wszystkiego).

/datum/test_chamber_kit/pr_754_medycyna_serwis
	name = "PR 754: techweb - medycyna i serwis"
	pr = "aq33/AquilaStation#754"
	description = "1) Worek na chemikalia: wlej coś strzykawką, Alt+klik zamyka go na stałe, potem podłącz do kroplówki. 2) Przenośny mikser chemiczny: włóż zlewki z odczynnikami, otwórz w ręce i dozuj jak z dozownika. 3) Uchwyt defibrylatora PENLITE: postaw na ścianie, włóż rozładowany defibrylator, ładuje się powoli. 4) Łóżko medyczne: przypnij na nim kogoś i pchaj, Alt+klik zaciąga i zwalnia hamulce. 5) Kubek grzejący: śrubokrętem otwórz, włóż ogniwo, Ctrl+klik w ręce włącza grzanie. 6) Automat z numerkami: postaw na ścianie i weź numerek kliknięciem; sterownik włóż do ramy przycisku, zapisz automat multitoolem i użyj multitoola na przycisku, który potem wzywa kolejny numer. 7) Odkurzacz do wózka woźnego: włóż do wózka, zbiera śmieci z podłogi przy jeździe; wyklucza polerkę."
	items = list(
		/obj/item/reagent_containers/chem_pack = 2,
		/obj/item/storage/portable_chem_mixer = 1,
		/obj/item/reagent_containers/glass/beaker/large = 2,
		/obj/item/wallframe/defib_mount/charging = 1,
		/obj/item/defibrillator = 1,
		/obj/structure/bed/medical = 1,
		/obj/item/reagent_containers/glass/maunamug = 1,
		/obj/item/stock_parts/cell/high = 1,
		/obj/item/wallframe/ticket_machine = 1,
		/obj/item/assembly/control/ticket_machine = 1,
		/obj/item/wallframe/button = 1,
		/obj/item/multitool = 1,
		/obj/vehicle/ridden/janicart = 1,
		/obj/item/janicart_upgrade/vacuum = 1,
		/obj/item/wrench = 1,
		/obj/item/screwdriver = 1,
	)

/datum/test_chamber_kit/pr_754_inzynieria
	name = "PR 754: techweb - inżynieria"
	pr = "aq33/AquilaStation#754"
	description = "1) Gogle obrazowania atmosfery: widać temperaturę i ciśnienie gazów. 2) Generator osłony atmosferycznej: przykręć dwa naprzeciw siebie, włącz ręką, pole trzyma gaz, a ludzie przechodzą. 3) Klucz ryglujący: przy otwartym panelu śluzy podnosi rygle, także bez zasilania. 4) RCD: bez dysku chłodzenia druga równoległa budowa trwa 3x dłużej, bez dysku przeciw przerwaniu hologram budowy da się zbić ręką; dysk mebli dodaje kategorię mebli. 5) RPD z dyskiem odkręcania: w trybie Niszczenie odkręca rury zamiast je rozbierać. 6) RTD: menu kołowe płytek, kładzie i zdejmuje płytki podłogi. 7) Rękawice majsterkowicza: szybsza budowa. 8) Świeca tlenowa: użyj w ręce (pociągnij za linkę), wypuszcza tlen i zapala łatwopalne gazy. 9) Dyski emitera: wkręć do emitera, zmienia rodzaj promienia (leczący, ogłuszający, zapalający, magnetyczny). 10) Zwykły zbiornik gazu. 11) Pręty lawowe: kładka odporna na lawę."
	items = list(
		/obj/item/clothing/glasses/meson/engine/atmos_imaging = 1,
		/obj/item/circuitboard/machine/atmos_shield_gen = 1,
		/obj/machinery/atmos_shield_gen = 2,
		/obj/item/wrench/bolter = 1,
		/obj/item/construction/rcd/loaded = 1,
		/obj/item/rcd_upgrade/furnishing = 1,
		/obj/item/rcd_upgrade/anti_interrupt = 1,
		/obj/item/rcd_upgrade/cooling = 1,
		/obj/item/pipe_dispenser = 1,
		/obj/item/rpd_upgrade/unwrench = 1,
		/obj/item/construction/rtd/loaded = 1,
		/obj/item/clothing/gloves/tinkerer = 1,
		/obj/item/oxygen_candle = 2,
		/obj/machinery/power/emitter = 1,
		/obj/item/emitter_disk/healing = 1,
		/obj/item/emitter_disk/stamina = 1,
		/obj/item/emitter_disk/incendiary = 1,
		/obj/item/emitter_disk/magnetic = 1,
		/obj/item/tank/internals/generic = 1,
		/obj/item/stack/rods/lava/thirty = 1,
		/obj/item/crowbar = 1,
	)

/datum/test_chamber_kit/pr_754_ochrona_nauka
	name = "PR 754: techweb - ochrona, nauka i zaopatrzenie"
	pr = "aq33/AquilaStation#754"
	description = "1) Tarcza balistyczna: dobrze blokuje pociski, ciosy gorzej. 2) Iglica odkrywcy: broń strzela tylko poza głównym okrętem i okrętem górniczym. 3) Hipnotyczny fotel: posadź kogoś, wpisz słowo-wyzwalacz w oknie, po sesji ofiara słysząc słowo wpada w trans. 4) Kotwica bluespace: włóż ogniwo, rozłóż, blokuje teleport w promieniu 8 pól (sprawdź teleporterem ręcznym). 5) Wyrzutnia botów i pilot: przy otwartym panelu wyrzutni zapisz ją multitoolem, potem użyj multitoola na pilocie; pilot wysyła stojącego na niej bota kapsułą. 6) Biszkopt papierowy: włóż kartkę, zapieczętuj w ręce; otworzyć go można tylko rozrywając, bez powrotu."
	items = list(
		/obj/item/shield/ballistic = 1,
		/obj/item/firing_pin/explorer = 1,
		/obj/item/circuitboard/machine/hypnochair = 1,
		/obj/machinery/hypnochair = 1,
		/obj/item/bluespace_anchor = 1,
		/obj/item/stock_parts/cell/high = 1,
		/obj/item/hand_tele = 1,
		/obj/machinery/botpad = 1,
		/obj/item/botpad_remote = 1,
		/obj/item/multitool = 1,
		/obj/item/folder/biscuit/unsealed = 2,
		/obj/item/paper = 2,
	)

/datum/test_chamber_kit/pr_754_robotyka
	name = "PR 754: techweb - robotyka"
	pr = "aq33/AquilaStation#754"
	description = "1) Cybernetyczne uszy (wszczep chirurgicznie albo przez admina): rentgenowskie słyszą mowę przez ścianę w zasięgu mowy, czułe na szept słyszą szept z 7 pól. 2) Zbiornik powietrza mecha: zamontuj w mechu, pompa dobija powietrze z otoczenia, filtr usuwa dwutlenek węgla z kabiny. 3) Moduły hardsuitu: kineza (przenosi przedmioty i maszyny z dystansu, na żywe istoty nie działa), pojmanie przestępcy i transport pacjenta (worki z twardego światła), skręt stawów (ładowanie przy chodzeniu), recykler (zbiera odłamki), klakson, promień mikrofalowy i kaczy chód."
	items = list(
		/obj/item/organ/ears/cybernetic = 1,
		/obj/item/organ/ears/cybernetic/xray = 1,
		/obj/item/organ/ears/cybernetic/whisper = 1,
		/obj/mecha/combat/gygax = 1,
		/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank = 1,
		/obj/item/clothing/suit/space/hardsuit = 1,
		/obj/item/mod/module/anomaly_locked/kinesis/prebuilt = 1,
		/obj/item/mod/module/criminalcapture = 1,
		/obj/item/mod/module/criminalcapture/patienttransport = 1,
		/obj/item/mod/module/joint_torsion = 1,
		/obj/item/mod/module/recycler = 1,
		/obj/item/mod/module/bikehorn = 1,
		/obj/item/mod/module/microwave_beam = 1,
		/obj/item/mod/module/waddle = 1,
		/obj/item/shard = 3,
	)

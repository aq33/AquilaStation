// AQUILA - rework mapy FTL: mapa strategiczna z kafli hex (raport/ftl_mapa_06_plan_pr.md, PR A)

/// Ile jednostek współrzędnych starmap.json przypada na jeden hex (jak w makiecie)
#define HEX_UNITS_PER_HEX 4.6
/// Margines pustych hexów wokół układów sektora
#define HEX_MARGIN 2

/// Koszt skoku o jeden hex, w procentach naładowania napędu: pełny napęd starcza na 3 kafle (okno pokazuje 34%)
#define HEX_FTL_COST_HEX (100 / 3)
/// Koszt przejścia przez bramę do innego sektora: jak dwa kafle
#define HEX_FTL_COST_GATE (200 / 3)
/// Pełny napęd
#define HEX_FTL_FULL_CHARGE 100
/// Po skoku napęd stygnie i się nie ładuje
#define HEX_FTL_COOLDOWN (60 SECONDS)
/// Rozruch przed skokiem po hexach (zamiast 30 s komputera Seegson) i jego krótszy dźwięk
#define HEX_FTL_STARTUP (10 SECONDS)
#define HEX_FTL_START_SOUND 'nsv13/sound/effects/ship/slipstream_start.ogg'
/// Czas lotu: stała część + za każdy hex trasy
#define HEX_FTL_TRAVEL_BASE (20 SECONDS)
#define HEX_FTL_TRAVEL_PER_HEX (10 SECONDS)

/// Bonusy układu FTL w konsoli nawigacji (hex_ftl_chip.dm): wybiera się jeden, poziom układu (2 albo 3) ustala jego siłę
#define HEX_CHIP_CHEAP "cheap"
#define HEX_CHIP_DOUBLE "double"
#define HEX_CHIP_QUICK "quick"
#define HEX_CHIP_RANGE "range"
/// Skok awaryjny trafia w losowy hex w tym promieniu
#define HEX_EMERGENCY_MIN 1
#define HEX_EMERGENCY_MAX 2
/// Floty AI przechodzą jeden kafel co tyle
#define HEX_FLEET_STEP_MIN (2 MINUTES)
#define HEX_FLEET_STEP_MAX (5 MINUTES)
/// Pusty hex bez nikogo i bez zawartości oddaje swój układ po tym czasie
#define HEX_EMPTY_CLEANUP_DELAY (2 MINUTES)

/// Typy terenu (identyfikatory jak w makiecie v4; zapisywane w hexmap.json)
#define HEX_TERRAIN_EMPTY "empty"
#define HEX_TERRAIN_ASTEROIDS "meteor"
#define HEX_TERRAIN_JUNK "junk"
#define HEX_TERRAIN_NEBULA "nebula"
/// Burza: dawne burze elektryczna ("estorm") i jonowa ("storm") w jednym terenie
#define HEX_TERRAIN_STORM "storm"
#define HEX_TERRAIN_RADIATION "rad"
#define HEX_TERRAIN_FLARE "flare"
#define HEX_TERRAIN_ANOMALIES "anom"
#define HEX_TERRAIN_GRAVITY "grav"
#define HEX_TERRAIN_CARP "carp"
#define HEX_TERRAIN_BLACK_HOLE "bh"
#define HEX_TERRAIN_MINES "mines"
#define HEX_TERRAIN_SIGNAL "signal"

/// Nowy nieznany sygnał albo pole anomalii pojawia się co tyle (decyzja: losowo na całej mapie, co jakiś czas)
#define HEX_RANDOM_TERRAIN_MIN (10 MINUTES)
#define HEX_RANDOM_TERRAIN_MAX (20 MINUTES)
/// Najwięcej sygnałów i pól anomalii naraz na całej mapie
#define HEX_MAX_SIGNALS 10
#define HEX_MAX_ANOMALY_FIELDS 12
/// Dryfujące burze, komety (asteroidy w ruchu) i karpie przesuwają się o kafel co tyle
#define HEX_DRIFT_MIN (10 MINUTES)
#define HEX_DRIFT_MAX (15 MINUTES)

/// Kolejny event, gdy okręt stoi na kaflu zagrożenia
#define HEX_STAY_EVENT_MIN (8 MINUTES)
#define HEX_STAY_EVENT_MAX (12 MINUTES)
/// Event z kafla i event statkowy nie wypadają bliżej siebie niż tyle
#define HEX_EVENT_SPACING (4 MINUTES)
/// Znacznik w puli kafla: wadliwa SI z istniejącej SI zamiast eventu
#define HEX_POOL_MALF "malf"

/// Wojna frakcji (część D): sztaby, ekonomia i depoty co tyle
#define HEX_WAR_TICK (5 MINUTES)
/// Pierwsze przejęcie flot ze startu rundy: po spawnie losowych flot układów (generate_anomaly po 15 s)
#define HEX_WAR_SETUP_DELAY (30 SECONDS)
/// Najwięcej flot sztabu na frakcję (bez konwojów)
#define HEX_WAR_MAX_FLEETS 5
#define HEX_WAR_MAX_PIRATE_FLEETS 5
/// Najwięcej konwojów naraz na frakcję (przy 2 kopalnie stały pełne: symulacja w raport/ftl_mapa_07)
#define HEX_WAR_MAX_CONVOYS 3
/// Stacja handlowa po napadzie piratów nie handluje przez tyle
#define HEX_WAR_RAID_TIME (10 MINUTES)
/// Ta sama stacja może być złupiona najwyżej raz na tyle
#define HEX_WAR_RAID_COOLDOWN (30 MINUTES)
/// Szansa (%), że wroga flota w sąsiednim kaflu przechwyci przelatujący konwój (piraci i reszta)
#define HEX_WAR_INTERCEPT_PIRATE 50
#define HEX_WAR_INTERCEPT 25
/// Szansa (%), że przechwycony konwój od razu ginie (piraci zabierają ładunek); inaczej ucieka, a w kaflu zaczyna się zwykła walka
#define HEX_WAR_INTERCEPT_KILL 60
/// Szansa (%), że wolna flota piratów zamiast napadu idzie zająć słaby układ
#define HEX_WAR_PIRATE_CONQUEST 35
/// Ranny dowódca wraca z nową flotą po tylu minutach
#define HEX_WAR_RETURN_MIN (15 MINUTES)
#define HEX_WAR_RETURN_MAX (25 MINUTES)
/// Zasięg sztabu: cele i floty dalej niż tyle kafli nie wchodzą w plan
#define HEX_WAR_REACH 8
/// Kwatera główna wroga jest celem z dalszej odległości (inaczej kwatera w głębi sektora byłaby nietykalna)
#define HEX_WAR_REACH_HQ 16
/// Garnizon kwatery głównej ma na starcie rundy co najmniej tyle okrętów (Medea miała 2–3, Rubicon kilka razy więcej)
#define HEX_WAR_HQ_GARRISON 6
/// Natarcie na wrogą kwaterę zbiera do tylu flot z tylu kafli (zwykłe natarcie: 3 floty z 4 kafli)
#define HEX_WAR_HQ_GROUP 5
#define HEX_WAR_HQ_GROUP_RANGE 6
/// Szturm na wrogą kwaterę już przy takim stosunku sił (walka kośćmi jest losowa, a garnizon wraca dopiero w następnej rundzie)
#define HEX_WAR_HQ_ADVANTAGE 0.8
/// Natarcie tylko przy takiej przewadze sił
#define HEX_WAR_ADVANTAGE 1.2

/// Najwięcej okrętów eskorty kupionej na stacjach (część F)
#define HEX_ESCORT_MAX 4
/// Myśliwce eskorty liczone osobno od okrętów
#define HEX_ESCORT_FIGHTERS_MAX 6

/// Części na nową atomówkę w fabryce przy kwaterze głównej (tylko nadwyżka, której nie wysłano do stoczni)
#define HEX_WAR_NUKE_PARTS 24
/// Frakcja składa nową atomówkę najwyżej raz na tyle
#define HEX_WAR_NUKE_COOLDOWN (3 HOURS)
/// Po odpaleniu lub detonacji DEFCON 1 przez tyle
#define HEX_WAR_DEFCON_LOCK (15 MINUTES)
/// Tyle rund z rzędu bez kwatery głównej na koniec rundy kończy wojnę
#define HEX_WAR_END_ROUNDS 2
/// Okręt gracza zdobywa kwaterę Syndykatu, gdy stoi w niej bez wrogich flot przez tyle tur sztabów
#define HEX_WAR_PLAYER_CAPTURE_TURNS 2
/// Wynik zakończonej wojny, ogłaszany na starcie następnej rundy (nowej kampanii)
#define HEX_WAR_END_FILE "data/hex_war_end.json"

/// Obiekty strategiczne układów
#define HEX_FAC_MINE "mine"
#define HEX_FAC_FACTORY "factory"
#define HEX_FAC_YARD "yard"
#define HEX_FAC_DEPOT "depot"
#define HEX_FAC_POST "post"
#define HEX_FAC_HQ "hq"
#define HEX_FAC_TRADE "trade"

/// Rozkazy flot sztabu
#define HEX_ORDER_IDLE "idle"
#define HEX_ORDER_HOLD "hold"
#define HEX_ORDER_DEFEND "defend"
#define HEX_ORDER_ATTACK "attack"
#define HEX_ORDER_ESCORT "escort"
#define HEX_ORDER_REPAIR "repair"
#define HEX_ORDER_RAID "raid"
#define HEX_ORDER_HOME "home"
#define HEX_ORDER_HUNT "hunt"
#define HEX_ORDER_CONVOY "convoy"

/// Pościg nemezis (Komitet Powitalny Dolos): pierwszy krok po wykryciu okrętu gracza, potem kroki co tyle
#define HEX_NEMESIS_HUNT_FIRST (1 MINUTES)
#define HEX_NEMESIS_HUNT_STEP_MIN (1 MINUTES)
#define HEX_NEMESIS_HUNT_STEP_MAX (3 MINUTES)
/// Tyle kroków powrotu w miejscu i boss przestaje wracać (czeka, gdzie jest)
#define HEX_NEMESIS_STUCK_LIMIT 5

/// Los dowódcy
#define HEX_CMD_ACTIVE "active"
#define HEX_CMD_WOUNDED "wounded"
#define HEX_CMD_DEAD "dead"

/// Mgła wojny: zasięg widoku w kaflach (dla okrętu: najdalszy poziom wykrycia)
#define HEX_FOG_SHIP 3
/// Poziomy wykrycia kafla (war_fog.dm): pełne, sam rodzaj terenu i kontaktu, nieznane zjawisko albo kontakt
#define HEX_DETECT_FULL 1
#define HEX_DETECT_TYPE 2
#define HEX_DETECT_VAGUE 3
/// Teren pokazywany w oknie dla kafla z czymś nierozpoznanym (nie ma własnego datumu)
#define HEX_TERRAIN_UNKNOWN "unknown"
/// Rejony mapy do odkrycia: sektor Syndykatu i obszar Badlands (Sol i sektor neutralny są znane od początku)
#define HEX_REGION_BADLANDS "badlands"
#define HEX_FOG_ALLY 1
#define HEX_FOG_POST 3

/// Zapis stanu mapy hex obok starmap.json
#define HEXMAP_SAVE_PATH "config/starmap/hexmap.json"
/// 2: układ „Trzy szlaki” (hexmap_layout.json), Burza, tunele jako pary pól anomalii. Starszy zapis = nowa kampania.
#define HEXMAP_SAVE_VERSION 2
/// Układ mapy hex: wymiary sektorów, pozycje układów, bramy, stały teren, Badlands i szlak handlowy
#define HEXMAP_LAYOUT_PATH "config/starmap/hexmap_layout.json"
/// Kopie kampanii
#define CAMPAIGN_BACKUP_DIR "data/campaign_backups/"
#define CAMPAIGN_BACKUP_AUTO_KEEP 10

/// Identyfikator hexa: sektor, kolumna, wiersz (współrzędne offsetowe, nieparzyste wiersze przesunięte w prawo)
#define HEX_ID(sector, col, row) "[sector]:[col]:[row]"

// Najemnicy: frakcje z reputacją (Syndykat jest zawsze wrogi i reputacji nie ma)
#define HEX_CLIENT_NT "nt"
#define HEX_CLIENT_UNDERWORLD "polswiatek"
#define HEX_CLIENT_WIZARDS "czarodzieje"
#define HEX_CLIENT_DARK "mrok"
#define HEX_CLIENT_VOID "pustka"
#define HEX_REP_MIN -100
#define HEX_REP_MAX 100
/// Indeksy progów w GLOB.hex_rep_tiers (1 = Uwielbiani)
#define HEX_REP_TIER_ACCEPTED 3
#define HEX_REP_TIER_OUTCAST 7
/// Kontrakt: wykonany u zleceniodawcy, wykonany u przeciwnika, niewykonany u zleceniodawcy
#define HEX_REP_CONTRACT_WIN 15
#define HEX_REP_CONTRACT_RIVAL -10
#define HEX_REP_CONTRACT_FAIL -5
/// Sława: punkt za misję, dwa w sektorze Syndykatu (i atak na Rubikon albo inna kwatera Syndykatu), pięć za kwaterę w Abassi
#define HEX_FAME_MISSION 1
#define HEX_FAME_SYNDICATE 2
#define HEX_FAME_CAPITAL 5
/// Tyle punktów (rang) kończy kampanię
#define HEX_FAME_WIN 10
#define HEX_SECTOR_SYNDICATE 3
/// Przebudzenie Mrocznych Sił i Pustki najwcześniej po tylu minutach rundy
#define HEX_AWAKEN_MIN_TIME (30 MINUTES)
#define HEX_REP_TIER_HATED 6
/// Dar od frakcji, u której kompania jest „Uwielbiona” (raz na rundę, na konto zaopatrzenia)
#define HEX_REP_GIFT 5000
#define HEX_REP_GIFT_TIME (10 MINUTES)
/// Najazd frakcji, u której kompania jest „Znienawidzona” („Wyklęci”: w połowie i w dwukrotności tego czasu)
#define HEX_REP_RAID_TIME (30 MINUTES)

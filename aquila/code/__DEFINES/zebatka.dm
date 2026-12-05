// AQUILA - Kult Zębatki na NSV (aquila/code/modules/antagonists/zebatka/)

// Fazy trybu
/// Prom leci do okrętu graczy
#define ZEBATKA_FAZA_PRZYLOT 1
/// Prom przyczepiony do okrętu, słudzy ładują kompas
#define ZEBATKA_FAZA_ABORDAZ 2
/// Kompas naładowany, za chwilę prom się odczepia
#define ZEBATKA_FAZA_ODLICZANIE 3
/// Arka w pustym układzie, słudzy jej bronią
#define ZEBATKA_FAZA_OBRONA 4
/// Po wszystkim (wynik zapisany)
#define ZEBATKA_FAZA_KONIEC 5

// Wyniki rundy (klucze zapisu kampanii, nie tłumaczyć)
#define ZEBATKA_WYNIK_REMIS "remis"
#define ZEBATKA_WYNIK_MALA_PORAZKA "mala_porazka"
#define ZEBATKA_WYNIK_DUZA_PORAZKA "duza_porazka"
#define ZEBATKA_WYNIK_WYGRANA "wygrana"

/// Frakcja kultu na overmapie i w kampanii (klucz porównywany w kodzie i w HexStarmap.tsx)
#define ZEBATKA_FRAKCJA "clockcult"

/// Ile prom może wisieć na okręcie, zanim sam odleci
#define ZEBATKA_CZAS_ABORDAZU (60 MINUTES)
/// Po takim czasie nieprzyczepiony prom podąża za okrętem graczy do innego układu
#define ZEBATKA_CZAS_POGONI (2 MINUTES)
/// Odliczanie od naładowania kompasu do odczepienia promu
#define ZEBATKA_CZAS_ODLICZANIA (3 MINUTES)
/// Ile Arka musi przetrwać
#define ZEBATKA_CZAS_OBRONY (30 MINUTES)
/// Blokada FTL okrętu graczy po odlocie promu do Arki
#define ZEBATKA_BLOKADA_FTL (5 MINUTES)
/// Jak długo okręt może być bez prądu, zanim prom się odczepi
#define ZEBATKA_CZAS_BEZ_PRADU (30 SECONDS)
/// Część APC okrętu, które muszą działać, żeby okręt „miał prąd”
#define ZEBATKA_PROG_PRADU 0.25

/// Moc kultu (GLOB.clockcult_power), która sama naładuje kompas do pełna: zębatka w APC daje ok. 600 na minutę,
/// więc pięć zębatek ładuje kompas w ok. pół godziny
#define ZEBATKA_KOMPAS_ENERGIA 100000
/// Tyle mocy kompas zostawia sługom na inkantacje
#define ZEBATKA_KOMPAS_REZERWA 1000
/// Ile mocy kompas bierze na sekundę
#define ZEBATKA_KOMPAS_POBOR 100
/// Udział tortur w postępie kompasu (procent przy 85% załogi)
#define ZEBATKA_UDZIAL_TORTUR 66
/// Udział ważnych przedmiotów w postępie kompasu (procent przy komplecie)
#define ZEBATKA_UDZIAL_PRZEDMIOTOW 33
/// Część załogi, którą trzeba przesłuchać na kompasie
#define ZEBATKA_PROG_ZALOGI 0.85
/// Jak długo trwa przesłuchanie na kompasie
#define ZEBATKA_CZAS_TORTUR (45 SECONDS)
/// Ile zębatek do inkantacji daje jeden ważny przedmiot
#define ZEBATKA_ZEBATKI_ZA_PRZEDMIOT 2

/// Zasób skarabeuszy: na start, odnowa na sekundę za każdą zębatkę w APC okrętu graczy i bez zębatek
#define ZEBATKA_ZASOB_START 300
#define ZEBATKA_ZASOB_ZA_ZEBATKE 0.5
#define ZEBATKA_ZASOB_BAZA 0.5
#define ZEBATKA_KOSZT_WARTOWNIKA 250
#define ZEBATKA_KOSZT_ZEBATKI 100
/// Skarabeusz przestawia zębatkę z tej odległości (pola overmapy)
#define ZEBATKA_ZASIEG_PRZESTAWIANIA 15
/// Odnowa jednego pocisku włóczni marudera
#define ZEBATKA_ODNOWA_WLOCZNI (60 MINUTES)

// Kampania
/// Opinia kultu o załodze: zakres
#define ZEBATKA_OPINIA_MIN -100
#define ZEBATKA_OPINIA_MAX 100
/// Od tej opinii kult nie bierze podatku
#define ZEBATKA_OPINIA_BEZ_PODATKU 50
/// Od tej opinii kult raz na rundę przysyła maruderów na pomoc
#define ZEBATKA_OPINIA_POMOC 80
/// Ile rund po małej porażce kult jest osłabiony (podatek o połowę)
#define ZEBATKA_RUNDY_OSLABIENIA 3
/// Ile czasu jest na zapłatę podatku po wejściu do układu kultu
#define ZEBATKA_CZAS_NA_PODATEK (3 MINUTES)
/// Co ile maruderzy nękają okręt, który nie zapłacił
#define ZEBATKA_NEKANIE_CO (5 MINUTES)

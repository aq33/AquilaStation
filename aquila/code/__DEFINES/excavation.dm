// AQUILA - wykopaliska (nauka, PR B): dziwne skały, głazy z dużymi artefaktami, skamieliny i rekonstruktor

/// Wynik użycia narzędzia na wykopie (/datum/component/excavatable)
#define EXCAVATION_RESULT_NONE 0
#define EXCAVATION_RESULT_DUG 1
#define EXCAVATION_RESULT_REVEALED 2
#define EXCAVATION_RESULT_DESTROYED 3

/// Stopnie znalezisk w dziwnej skale (od nich zależy też głębokość)
#define EXCAVATION_TIER_COMMON 1
#define EXCAVATION_TIER_UNCOMMON 2
#define EXCAVATION_TIER_RARE 3

/// Szansa (%), że kruche znalezisko rozsypie się przy odsłonięciu bez pola zawieszenia (D20)
#define EXCAVATION_DELICATE_CRUMBLE_CHANCE 50

/// Gatunki wymarłych zwierząt (rekonstruktor, skamieliny)
#define PREHISTORIC_SAMAK "samak"
#define PREHISTORIC_DIYAAB "diyaab"
#define PREHISTORIC_SHANTAK "shantak"
#define PREHISTORIC_YITHIAN "yithian"
#define PREHISTORIC_TINDALOS "tindalos"
/// Ile fragmentów genomu potrzeba do odtworzenia gatunku
#define PREHISTORIC_GENOME_FRAGMENTS 4

/// Znalezisko odsłonięte: (atom/movable/found, mob/user)
#define COMSIG_EXCAVATION_REVEALED "excavation_revealed"
/// Znalezisko zniszczone przy skuwaniu: (mob/user)
#define COMSIG_EXCAVATION_DESTROYED "excavation_destroyed"

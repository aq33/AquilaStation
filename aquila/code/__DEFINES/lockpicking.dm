// AQUILA - wytrychy (aquila/code/modules/locks/). Trudność zamka to tolerancja w stopniach: jak daleko od właściwego
// ułożenia może być wytrych, gdy zamek jest obrócony do końca. Mniejsza = trudniejszy (skala z Mojave Sun).

/// Zbrojownia: tylko zestaw wytrychów (zwykły wytrych odmawia)
#define LOCKPICK_DIFFICULTY_MASTER 3
/// Szafki ochrony i dowództwa, kraty celi
#define LOCKPICK_DIFFICULTY_EXPERT 6
/// Zwykłe zamykane szafki i skrzynie
#define LOCKPICK_DIFFICULTY_STANDARD 12
/// Kajdanki
#define LOCKPICK_DIFFICULTY_NOVICE 18

/// O ile stopni zamek obraca się na tick przy wciśniętym przycisku (i cofa po puszczeniu)
#define LOCKPICK_TURN_STEP 10
/// O ile zamek odskakuje, gdy wytrych jest za daleko od właściwego ułożenia
#define LOCKPICK_TENSION_KNOCKBACK 20
/// Kąt otwartego zamka
#define LOCKPICK_OPEN_ANGLE 90

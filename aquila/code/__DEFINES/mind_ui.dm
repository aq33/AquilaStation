// AQUILA - obszar UI (mind_ui z vgstation, przez Monkestation#3867): panele przypięte do umysłu, nie do moba.
// Używa ich panel rewolucji i lootpanel. U nas zwykłe przyciski HUD leżą na HUD_PLANE z layer = HUD_LAYER,
// więc warstwy mind_ui są nad HUD_LAYER, żeby panel nie chował się pod przyciskami.
#define MIND_UI_BACK 				(HUD_LAYER + 10)
#define MIND_UI_BUTTON 				(HUD_LAYER + 11)
#define MIND_UI_FRONT 				(HUD_LAYER + 12)

#define MIND_UI_GROUP_A 			0
#define MIND_UI_GROUP_B 			3
#define MIND_UI_GROUP_C 			6
#define MIND_UI_GROUP_D 			9

#define MINDUI_FLAG_PROCESSING	1
#define MINDUI_FLAG_TOOLTIP		2
#define MINDUI_FLAG_HOVERINFO	4

// AQUILA - zgodność z nowszym tg (plany, których nie mamy)
#define ABOVE_GAME_PLANE GAME_PLANE

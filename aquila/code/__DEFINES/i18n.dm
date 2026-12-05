// Język gry gracza (preferencja game_language), zob. aquila/code/modules/i18n/
#define GAME_LANGUAGE_PL "pl"
#define GAME_LANGUAGE_EN "en"
#define GAME_LANGUAGE_RU "ru"
/// Tag języka gry w tabeli preferencji. Zapis i odczyt robi moduł (game_language.dm), core go nie zna,
/// więc numer jest daleko od kolejnych tagów core (code/__DEFINES/preferences.dm, teraz do 33)
#define PREFERENCE_TAG_GAME_LANGUAGE "90"

// Obcokrajowiec i tłumacz (aquila/code/modules/i18n/foreigner.dm, translation_api.dm)
/// Gracz ma przy sobie tłumacza (źródło: REF przedmiotu)
#define TRAIT_AQ_TRANSLATOR "aq_translator"
/// Źródło języków nadanych obcokrajowcowi przy spawnie
#define LANGUAGE_FOREIGNER "foreigner"
/// Źródło Angielskiego rozumianego dzięki tłumaczowi
#define LANGUAGE_TRANSLATOR "translator"
/// Kody języków DeepL
#define DEEPL_LANG_PL "PL"
#define DEEPL_LANG_EN "EN"
#define DEEPL_LANG_RU "RU"
/// DeepL przyjmuje "EN" tylko jako język źródłowy, docelowy musi mieć wariant
#define DEEPL_LANG_EN_TARGET "EN-GB"
/// message_mods: mowa już przetłumaczona dla tego słuchacza, nie wraca do tłumacza
#define MODE_AQ_TRANSLATED "aq_translated"
/// Źródło wbudowanego tłumacza (silikony, obcokrajowcy spoza prac); siedzi w umyśle i przechodzi z nim na nowe ciało
#define AQ_TRANSLATOR_BUILTIN "wbudowany"
/// Źródło tłumacza w korpusie silikonu: zostaje w korpusie, gdy umysł obcokrajowca z niego wyjdzie
#define AQ_TRANSLATOR_SILICON "korpus"
/// message_mods szeptu: cała treść (send_speech), bo dalsi słuchacze dostają ją z gwiazdkami, a tłumacz potrzebuje całej
#define MODE_AQ_SPOKEN "aq_spoken"
/// message_mods u słuchacza: dostał treść z gwiazdkami, więc tłumaczenie też dostaje gwiazdki
#define MODE_AQ_STARRED "aq_starred"

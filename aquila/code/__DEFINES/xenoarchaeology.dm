//Material defines
///Safe
#define XENOA_BLUESPACE /datum/xenoartifact_material/bluespace
///Mild
#define XENOA_PLASMA /datum/xenoartifact_material/plasma
///Dangerous
#define XENOA_URANIUM /datum/xenoartifact_material/uranium
///Wildcard
#define XENOA_BANANIUM /datum/xenoartifact_material/bananium
///Artificial
#define XENOA_PEARL /datum/xenoartifact_material/pearl
///The gods are about to do something stupid
#define XENOA_DEBUGIUM /datum/xenoartifact_material

//Trait priorities
#define TRAIT_PRIORITY_ACTIVATOR "activator"
#define TRAIT_PRIORITY_MINOR "minor"
#define TRAIT_PRIORITY_MAJOR "major"
#define TRAIT_PRIORITY_MALFUNCTION "malfunction"

//Trait incompatabilities
#define TRAIT_INCOMPATIBLE_ITEM (1<<0)
#define TRAIT_INCOMPATIBLE_MOB (1<<1)
#define TRAIT_INCOMPATIBLE_STRUCTURE (1<<2)

///Signal for artifact trigger
#define COMSIG_XENOA_TRIGGER "COMSIG_XENOA_TRIGGER"
///Signal for artifact calcified
#define COMSIG_XENOA_CALCIFIED "COMSIG_XENOA_CALCIFIED"

///Signal for SS needing new mainc onsole
#define COMSIG_XENOA_REQUEST_NEW_CONSOLE "COMSIG_XENOA_REQUEST_NEW_CONSOLE"

///generic starting cooldown timer for triggers
#define XENOA_GENERIC_COOLDOWN 5 SECONDS

//Artifact trait strengths
#define XENOA_TRAIT_STRENGTH_NORMAL 50
#define XENOA_TRAIT_STRENGTH_MILD 75
#define XENOA_TRAIT_STRENGTH_STRONG 100

///trait flags
#define XENOA_BLUESPACE_TRAIT	(1<<0) //Github's webview fucks these up, but they look fine in the editor
#define XENOA_PLASMA_TRAIT		(1<<1)
#define XENOA_URANIUM_TRAIT		(1<<2)
#define XENOA_BANANIUM_TRAIT	(1<<3)
#define XENOA_PEARL_TRAIT		(1<<4)
#define XENOA_MISC_TRAIT		(1<<5)
#define XENOA_HIDE_TRAIT		(1<<6)

///trait cooldowns
#define XENOA_TRAIT_COOLDOWN_EXTRA_SAFE -3 SECONDS
#define XENOA_TRAIT_COOLDOWN_SAFE 3 SECONDS
#define XENOA_TRAIT_COOLDOWN_DANGEROUS 5 SECONDS
#define XENOA_TRAIT_COOLDOWN_GAMER 8 SECONDS

///trait weights, for rarities
#define XENOA_TRAIT_WEIGHT_COMMON 100
#define XENOA_TRAIT_WEIGHT_UNCOMMON 80
#define XENOA_TRAIT_WEIGHT_RARE 50
#define XENOA_TRAIT_WEIGHT_EPIC 10
#define XENOA_TRAIT_WEIGHT_MYTHIC 1

///Label reward and punishment values
#define XENOA_LABEL_REWARD 1.8 //Increases custom price by %80
#define XENOA_LABEL_PUNISHMENT 0.5 //Decreases price by 50%

///Types of artifact activation
#define XENOA_ACTIVATION_TOUCH "XENOA_ACTIVATION_TOUCH"
#define XENOA_ACTIVATION_CONTACT "XENOA_ACTIVATION_CONTACT"
#define XENOA_ACTIVATION_SPECIAL "XENOA_ACTIVATION_SPECIAL"

///Distance for trait name balloon hint
#define XENOA_TRAIT_BALLOON_HINT_DIST 3

///Common defines for trait hints
#define XENOA_TRAIT_HINT_MATERIAL list("icon" = "eye", "desc" = "Ta cecha może pojawić się w opisie materiału artefaktu.")
#define XENOA_TRAIT_HINT_INHAND list("icon" = "hand-sparkles", "desc" = "Tę cechę można wykryć, „wyczuwając” artefakt.")
#define XENOA_TRAIT_HINT_TRIGGER(X) list("icon" = "wrench", "desc" = "Tę cechę można aktywować za pomocą: [X].")
#define XENOA_TRAIT_HINT_DETECT(X) list("icon" = "search", "desc" = "Tę cechę można wykryć za pomocą: [X].")
#define XENOA_TRAIT_HINT_TWIN list("icon" = "clone", "desc" = "Ta cecha ma siostrzane cechy, które działają podobnie, ale każda na swój sposób.")
#define XENOA_TRAIT_HINT_TWIN_VARIANT(X) list("icon" = "fingerprint", "desc" = "Ten wariant potrafi [X].")
#define XENOA_TRAIT_HINT_RANDOMISED list("icon" = "dice", "desc" = "Efekty tej cechy mogą się różnić między egzemplarzami.")
#define XENOA_TRAIT_HINT_APPEARANCE(X) list("icon" = "snowflake", "desc" = "Ta cecha zmienia wygląd artefaktu. [X]")
#define XENOA_TRAIT_HINT_SOUND(X) list("icon" = "volume-up", "desc" = "Ta cecha wydaje dźwięki. Nasłuchuj: [X].")

// Zgodność z nowszym kodem Bee (aquila)
#ifndef ICON_SIZE_X
#define ICON_SIZE_X 32
#endif
#ifndef ICON_SIZE_Y
#define ICON_SIZE_Y 32
#endif
#define TECHWEB_TIER_1_POINTS 40
#define TECHWEB_TIER_2_POINTS 80
#define EXPLORATION_TRACKING "exploration_tracking"
#define LOWEST_EVER_PLANE -200

// Bodźce z maszyn pracowni (nauka, PR A): maszyna podaje bodziec, artefakt reaguje, jeśli ma pasujący aktywator
#define XENOA_STIMULUS_IMPACT "impact"
#define XENOA_STIMULUS_THROW "throw"
#define XENOA_STIMULUS_PRESSURE "pressure"
#define XENOA_STIMULUS_HEAT "heat"
#define XENOA_STIMULUS_COLD "cold"
#define XENOA_STIMULUS_SHOCK "shock"
#define XENOA_STIMULUS_RADIATION "radiation"
#define XENOA_STIMULUS_GAS "gas"
#define XENOA_STIMULUS_MICROWAVE "microwave"

///Wynik apply_stimulus(): brak pasującego aktywatora
#define XENOA_STIMULUS_RESULT_NONE 0
///Artefakt zareagował i się aktywował
#define XENOA_STIMULUS_RESULT_REACTED 1
///Pasujący aktywator, ale artefakt się jeszcze ładuje
#define XENOA_STIMULUS_RESULT_RESTING 2
///Artefakt zwapniony albo zamknięty w kontenerze anomalii
#define XENOA_STIMULUS_RESULT_BLOCKED 3

// Rodziny efektów (analizator anomalii)
#define XENOA_FAMILY_ORGANIC "organiczna"
#define XENOA_FAMILY_PSIONIC "psioniczna"
#define XENOA_FAMILY_ELECTROMAGNETIC "elektromagnetyczna"
#define XENOA_FAMILY_ENVIRONMENT "energetyczna"
#define XENOA_FAMILY_BLUESPACE "bluespace"
#define XENOA_FAMILY_SYNTHESIS "syntezy"
#define XENOA_FAMILY_NECROTIC "nekrotyczna"
#define XENOA_FAMILY_PASSIVE "bierna"

///Rzadkość groźnych efektów i usterek (D65, D66: rzadziej niż pozostałe)
#define XENOA_TRAIT_WEIGHT_DANGEROUS 15
#define XENOA_TRAIT_HINT_MACHINE(X) list("icon" = "flask", "desc" = "Tę cechę budzi w pracowni maszyna: [X].")
///Pojemnik, w którym artefakt nie działa (kontener anomalii)
#define TRAIT_XENOA_CONTAINER "xenoa_container"

///aquila: flagi materiałów dla nowych cech: zwykłe (wszystkie materiały) i groźne (bez bluespace z technicznych, bez bananium)
#define XENOA_TRAITS_ALL (XENOA_BLUESPACE_TRAIT | XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT)
#define XENOA_TRAITS_DANGEROUS (XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT)
#define TRAIT_XENOA_APPRAISED "xenoa_appraised"

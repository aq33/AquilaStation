/*
 * NAUKA C (BIO6): wpisy infusera DNA z narządami ksenobiologicznymi Paradise (organ_sets/xeno_organs.dm).
 * Każdy wpis daje swój narząd specjalny (podwójna szansa) albo jeden z dwóch losowych narządów ogólnych, jak sekcja w Paradise.
 * Duże moby (megafauna, elity) dają próbkę tkanki po śmierci, a infuser przyjmuje też trofea z crushera.
 * Pierwsza udana infuzja z danego wpisu w rundzie daje punkty badań i kredyty nauki, kolejne 25% (C.3 w nauka_07_dane/02).
 */

/// Mnożniki nagrody za zbadanie gatunku: punkty techwebu i kredyty za punkt ceny analizy z Paradise
#define XENO_INFUSION_POINTS_PER_PRICE 40
#define XENO_INFUSION_CREDITS_PER_PRICE 10
/// Kolejne infuzje tego samego wpisu: procent nagrody
#define XENO_INFUSION_REPEAT_PERCENT 25

/// Wpisy infusera zbadane w tej rundzie (typ wpisu => liczba infuzji)
GLOBAL_LIST_EMPTY(xeno_infusions_studied)

/datum/infuser_entry
	/// Cena analizy z Paradise (5–80); 0 = wpis bez nagrody za badanie
	var/analyzer_price = 0

/// Narządy ogólne z Paradise: każdy wpis ksenobiologiczny losuje dwa z nich jako „szum”
GLOBAL_LIST_INIT(xeno_generic_organs, list(
	/obj/item/organ/liver/xeno_toxic,
	/obj/item/organ/liver/xeno_detox,
	/obj/item/organ/heart/xeno_vestigial,
	/obj/item/organ/heart/xeno_incompatible,
	/obj/item/organ/appendix/xeno_feverish,
	/obj/item/organ/appendix/xeno_freezing,
	/obj/item/organ/kidneys/xeno_lethargic,
	/obj/item/organ/ears/xeno_colorful,
))

/datum/infuser_entry/xeno
	name = "Ksenobiologia"
	infuse_mob_name = "obce stworzenia"
	desc = "Narządy obcych stworzeń, opisane przez ksenobiologów Paradise. Infuzja daje narząd gatunku albo jeden z narządów ogólnych."
	threshold_desc = DNA_INFUSION_NO_THRESHOLD
	qualities = list("obcy narząd")
	infusion_desc = "obco"
	tier = DNA_MUTANT_UNOBTAINABLE
	/// narządy specjalne wpisu
	var/list/special_organs = list()

/datum/infuser_entry/xeno/New()
	. = ..()
	// test organ_set_bonus_sanity wkłada output_organs naraz; tu narządy losuje get_output_organs, a bonus zestawu opisuje desc
	threshold_desc = DNA_INFUSION_NO_THRESHOLD

/datum/infuser_entry/xeno/get_output_organs(mob/living/carbon/human/target, atom/movable/infused_from)
	var/list/organs = list()
	for(var/organ_type in special_organs)
		organs += organ_type
		organs += organ_type // podwójna szansa na narząd gatunku
	var/list/generic = GLOB.xeno_generic_organs.Copy()
	for(var/i in 1 to 2)
		organs += pick_n_take(generic)
	return organs

/datum/infuser_entry/xeno/matches_input(atom/movable/source)
	if(istype(source, /obj/item/infuser_sample))
		var/obj/item/infuser_sample/sample = source
		for(var/input_type in input_obj_or_mob)
			if(ispath(sample.source_type, input_type))
				return TRUE
		return FALSE
	return ..()

/datum/infuser_entry/xeno/megacarp
	name = "Megakarp"
	infuse_mob_name = "megakarpie"
	desc = "Megakarp to karp, który za dużo jadł. Jego zbita masa pozwala na chwilę przybrać rybią formę."
	qualities = list("łuski na zawołanie", "ruch w próżni na chwilę")
	input_obj_or_mob = list(/mob/living/basic/carp/mega)
	special_organs = list(/obj/item/organ/heart/xeno_megacarp)
	infusion_desc = "rybio"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 40

/datum/infuser_entry/xeno/spider
	name = "Pająk"
	infuse_mob_name = "pająki"
	desc = "Pajęcze żądło da się ukryć pod ludzką skórą. Nikt nie pyta, po co."
	qualities = list("ciche ukłucie jadem")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/spider)
	excluded_input = list(/mob/living/simple_animal/hostile/spider/giant/tarantula, /mob/living/simple_animal/hostile/spider/growing/young/tarantula, /mob/living/simple_animal/hostile/spider/growing/spiderling/tarantula)
	special_organs = list(/obj/item/organ/appendix/xeno_stinger)
	infusion_desc = "pajęczo"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 35

/datum/infuser_entry/xeno/tarantula
	name = "Tarantula"
	infuse_mob_name = "tarantule i królowe pająków"
	desc = "Żądło tarantuli albo królowej pająków ma znacznie mocniejszy jad."
	qualities = list("ukłucie mocnym jadem")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/spider/giant/tarantula, /mob/living/simple_animal/hostile/spider/growing/young/tarantula, /mob/living/simple_animal/hostile/spider/growing/spiderling/tarantula, /mob/living/simple_animal/hostile/asteroid/elite/broodmother, /obj/item/crusher_trophy/broodmother_tongue)
	special_organs = list(/obj/item/organ/appendix/xeno_stinger/terror)
	infusion_desc = "groźnie"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 60

/datum/infuser_entry/xeno/migo
	name = "Migo"
	infuse_mob_name = "migo"
	desc = "Migo powtarza wszystko, co usłyszy. Teraz ty też możesz."
	qualities = list("dziwne dźwięki", "to żart")
	input_obj_or_mob = list(/mob/living/basic/migo)
	special_organs = list(/obj/item/organ/appendix/xeno_mimicry)
	infusion_desc = "hałaśliwie"
	tier = DNA_MUTANT_TIER_ZERO
	analyzer_price = 15

/datum/infuser_entry/xeno/clown
	name = "Klaun"
	infuse_mob_name = "klauny"
	desc = "Serce z bananium leczy klaunów, a wszystkich innych powoli truje. Podobno rzadko trafia się przeklęte."
	qualities = list("klaunom dobrze", "innym źle", "rzadko przeklęte serce")
	input_obj_or_mob = list(/mob/living/basic/clown)
	special_organs = list(/obj/item/organ/heart/xeno_bananium)
	infusion_desc = "śmiesznie"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 5

/datum/infuser_entry/xeno/clown/get_output_organs(mob/living/carbon/human/target, atom/movable/infused_from)
	. = ..()
	if(prob(5))
		. -= /obj/item/organ/heart/xeno_bananium
		. += /obj/item/organ/heart/xeno_bananium/cursed

/datum/infuser_entry/xeno/killer_tomato
	name = "Pomidor zabójca"
	infuse_mob_name = "pomidory zabójcy"
	desc = "Narząd zupny pozwala wymiotować zupą pomidorową. Nikt nie wie, po co ewolucja to wymyśliła."
	qualities = list("zupa na zawołanie", "to żart")
	input_obj_or_mob = list(/mob/living/basic/killer_tomato)
	special_organs = list(/obj/item/organ/liver/xeno_soupy)
	infusion_desc = "pomidorowo"
	tier = DNA_MUTANT_TIER_ZERO
	analyzer_price = 15

/datum/infuser_entry/xeno/morph
	name = "Morf"
	infuse_mob_name = "morfy"
	desc = "Narząd głodny morfa pozwala jeść więcej i szybciej, ale ciągle głodzi."
	qualities = list("obżarstwo", "szybki głód")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/morph)
	special_organs = list(/obj/item/organ/liver/xeno_hungry)
	infusion_desc = "żarłocznie"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 55

/datum/infuser_entry/xeno/hellhound
	name = "Ogar piekielny"
	infuse_mob_name = "ogary piekielne"
	desc = "Kolczasty narząd ogara wzmacnia ciosy, ale wszczepienie boli."
	qualities = list("mocniejsze ciosy", "bolesne wszczepienie")
	input_obj_or_mob = list(/mob/living/basic/aquila_hellhound)
	special_organs = list(/obj/item/organ/liver/xeno_sharp)
	infusion_desc = "kolczasto"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 30

/datum/infuser_entry/xeno/space_whale
	name = "Wieloryb kosmiczny"
	infuse_mob_name = "wieloryby kosmiczne"
	desc = "Nerka z płetwami pozwala odpychać się w próżni bez plecaka odrzutowego."
	qualities = list("ruch w próżni")
	input_obj_or_mob = list(/mob/living/basic/aquila_void_fauna/space_whale)
	special_organs = list(/obj/item/organ/kidneys/xeno_finned)
	infusion_desc = "płetwiasto"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 40

/datum/infuser_entry/xeno/blobbernaut
	name = "Blobernaut"
	infuse_mob_name = "blobernauty"
	desc = "Receptory blobernauta widzą w niemal całkowitej ciemności."
	qualities = list("widzenie w ciemności")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/blob/blobbernaut)
	special_organs = list(/obj/item/organ/eyes/xeno_receptors)
	infusion_desc = "lepko"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 55

/datum/infuser_entry/xeno/revenant
	name = "Rewenant"
	infuse_mob_name = "ektoplazma rewenanta"
	desc = "Ektoplazma rewenanta zostawia w ciele wiązki, które gromadzą ładunek."
	qualities = list("wyładowanie wokół siebie")
	input_obj_or_mob = list(/obj/item/ectoplasm/revenant)
	special_organs = list(/obj/item/organ/appendix/xeno_electro)
	infusion_desc = "upiornie"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 50

/datum/infuser_entry/xeno/headcrab
	name = "Krab głowowy"
	infuse_mob_name = "kraby głowowe zmiennokształtnych"
	desc = "Włókna kraba głowowego pozwalają wyginać ciało i przeczołgiwać się pod stołami."
	qualities = list("przeczołgiwanie pod stołami")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/headcrab)
	special_organs = list(/obj/item/organ/heart/xeno_contortion)
	infusion_desc = "giętko"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 75

//-- Fauna lawy --//

/datum/infuser_entry/xeno/goliath
	name = "Goliat"
	infuse_mob_name = "goliaty"
	desc = "Macki goliata wyrastają spod podłogi i chwytają przedmioty. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("chwytna macka", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/goliath, /obj/item/crusher_trophy/goliath_tentacle)
	special_organs = list(/obj/item/organ/appendix/xeno_tendril)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "mackowato"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 20

/datum/infuser_entry/xeno/watcher
	name = "Obserwator"
	infuse_mob_name = "obserwatory"
	desc = "Ścięgna obserwatora da się wyciągnąć jako więzy. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("więzy ze ścięgien", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/watcher, /obj/item/crusher_trophy/watcher_wing)
	special_organs = list(/obj/item/organ/kidneys/xeno_sinew)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "ścięgniście"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 25

/datum/infuser_entry/xeno/hivelord
	name = "Hivelord"
	infuse_mob_name = "hivelordy"
	desc = "Nadaktywny narząd hivelorda leczy rany kosztem głodu. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("powolne leczenie", "głód", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/hivelord)
	special_organs = list(/obj/item/organ/heart/xeno_hyperactive)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "nadaktywnie"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 80

/datum/infuser_entry/xeno/goldgrub
	name = "Złotopędrak"
	infuse_mob_name = "złotopędraki"
	desc = "Procesor metaliczny złotopędraka pozwala jeść arkusze metalu. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("jedzenie metalu", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/goldgrub)
	special_organs = list(/obj/item/organ/kidneys/xeno_metallic)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "metalicznie"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 20

/datum/infuser_entry/xeno/basilisk
	name = "Bazyliszek"
	infuse_mob_name = "bazyliszki"
	desc = "Narząd potny bazyliszka ciągle chłodzi ciało. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("chłodzenie ciała", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/basilisk)
	special_organs = list(/obj/item/organ/kidneys/xeno_sweating)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "chłodno"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 30

/datum/infuser_entry/xeno/ice_demon
	name = "Demon lodu"
	infuse_mob_name = "demony lodu"
	desc = "Narząd drżący demona lodu ciągle ogrzewa ciało. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("ogrzewanie ciała", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/ice_demon)
	special_organs = list(/obj/item/organ/kidneys/xeno_shivering)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "drżąco"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 30

/datum/infuser_entry/xeno/legion
	name = "Legion"
	infuse_mob_name = "legiony"
	desc = "Wijący się narząd legionu szybciej odnawia siły kosztem głodu. Część zestawu „Fauna lawy”: 4 jego narządy dają odporność na gorąco i burze popiołu."
	qualities = list("szybsza regeneracja sił", "zestaw fauny lawy")
	input_obj_or_mob = list(/mob/living/basic/mining/legion, /obj/item/crusher_trophy/legion_skull)
	special_organs = list(/obj/item/organ/heart/xeno_squirming)
	status_effect_type = /datum/status_effect/organ_set_bonus/lava_fauna
	infusion_desc = "wijąco"
	tier = DNA_MUTANT_TIER_ONE
	analyzer_price = 80

//-- Pomiot nekropolii --//

/datum/infuser_entry/xeno/herald
	name = "Herold"
	infuse_mob_name = "herold (elita)"
	desc = "Posrebrzane płuca herolda wyrzygują lustro odbijające wiązki. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("lustro", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/asteroid/elite/herald)
	special_organs = list(/obj/item/organ/lungs/xeno_mirror)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "lustrzanie"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 50

/datum/infuser_entry/xeno/pandora
	name = "Pandora"
	infuse_mob_name = "pandora (elita)"
	desc = "Paradoksalny narząd pandory co jakiś czas robi coś innego. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("losowe efekty", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/asteroid/elite/pandora)
	special_organs = list(/obj/item/organ/heart/xeno_paradox)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "paradoksalnie"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 80

/datum/infuser_entry/xeno/legionnaire
	name = "Legionista"
	infuse_mob_name = "legionista (elita)"
	desc = "Złowrogi narząd legionisty wypuszcza latającą głowę. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("latająca głowa", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/asteroid/elite/legionnaire, /obj/item/crusher_trophy/legionnaire_spine)
	excluded_input = list(/mob/living/simple_animal/hostile/asteroid/elite/legionnairehead)
	special_organs = list(/obj/item/organ/ears/xeno_sinister)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "złowrogo"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 70

/datum/infuser_entry/xeno/colossus
	name = "Kolos"
	infuse_mob_name = "kolos (megafauna)"
	desc = "Harmonizator anielski kolosa chroni przed magią. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("ochrona przed magią", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/megafauna/colossus, /obj/item/crusher_trophy/blaster_tubes)
	special_organs = list(/obj/item/organ/tongue/xeno_harmonizer)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "anielsko"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 70

/datum/infuser_entry/xeno/bubblegum
	name = "Bubblegum"
	infuse_mob_name = "bubblegum (megafauna)"
	desc = "Krwawy worek bubbleguma wchłania krew z podłogi i leczy nią. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("leczenie krwią z podłogi", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/megafauna/bubblegum, /obj/item/crusher_trophy/demon_claws)
	special_organs = list(/obj/item/organ/heart/xeno_bloody)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "krwawo"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 80

/datum/infuser_entry/xeno/dragon
	name = "Smok popielny"
	infuse_mob_name = "smok popielny (megafauna)"
	desc = "Worek ognia smoka pozwala zionąć ogniem. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("oddech smoka", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/megafauna/dragon, /obj/item/crusher_trophy/tail_spike)
	special_organs = list(/obj/item/organ/lungs/xeno_flame)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "ogniście"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 60

/datum/infuser_entry/xeno/hierophant
	name = "Hierofant"
	infuse_mob_name = "hierofant (megafauna)"
	desc = "Świecący rdzeń hierofanta przesuwa dotkniętych w bluespace. Część zestawu „Pomiot nekropolii”: 3 jego narządy sprawiają, że rany nie spowalniają, a krew sama się odnawia."
	qualities = list("mignięcie celu", "zestaw nekropolii")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/megafauna/hierophant, /obj/item/crusher_trophy/vortex_talisman)
	special_organs = list(/obj/item/organ/eyes/xeno_glowing)
	status_effect_type = /datum/status_effect/organ_set_bonus/necropolis
	infusion_desc = "świetliście"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 55

/datum/infuser_entry/xeno/blood_drunk_miner
	name = "Górnik upojony krwią"
	infuse_mob_name = "górnik upojony krwią (megafauna)"
	desc = "Przeładowany rdzeń górnika pasuje tylko do IPC, w miejsce baterii. Inni dostają narządy ogólne."
	qualities = list("detonacja (tylko IPC)")
	input_obj_or_mob = list(/mob/living/simple_animal/hostile/megafauna/blood_drunk_miner, /obj/item/crusher_trophy/miner_eye)
	special_organs = list(/obj/item/organ/stomach/battery/ipc/xeno_supercharged)
	infusion_desc = "wybuchowo"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 80

/datum/infuser_entry/xeno/blood_drunk_miner/get_output_organs(mob/living/carbon/human/target, atom/movable/infused_from)
	. = ..()
	if(!isipc(target))
		. -= /obj/item/organ/stomach/battery/ipc/xeno_supercharged
		. -= /obj/item/organ/stomach/battery/ipc/xeno_supercharged

/// D75: ksenomorf z naszymi narządami obcych (nie z Paradise)
/datum/infuser_entry/xeno/xenomorph
	name = "Ksenomorf"
	infuse_mob_name = "ksenomorfy"
	desc = "Martwy ksenomorf to skarbnica narządów: worek plazmy, gruczoł kwasu, przędzarka żywicy i gruczoł neurotoksyny."
	qualities = list("plazma i żywica obcych", "kwas", "neurotoksyna")
	input_obj_or_mob = list(/mob/living/carbon/alien)
	special_organs = list(/obj/item/organ/alien/plasmavessel, /obj/item/organ/alien/acid, /obj/item/organ/alien/resinspinner, /obj/item/organ/alien/neurotoxin)
	infusion_desc = "obco"
	tier = DNA_MUTANT_TIER_TWO
	analyzer_price = 50

/// Megakarp jest podtypem karpia, więc karp go wyklucza (C.1)
/datum/infuser_entry/carp/New()
	. = ..()
	LAZYADD(excluded_input, /mob/living/basic/carp/mega)

//-- Próbki tkanki z dużych mobów --//

/obj/item/infuser_sample
	name = "próbka tkanki"
	desc = "Zamrożony wycinek tkanki dużego stworzenia. Pasuje do infusera DNA."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "tube"
	color = "#b33a3a"
	w_class = WEIGHT_CLASS_TINY
	/// typ moba, z którego pochodzi próbka
	var/source_type

/obj/item/infuser_sample/Initialize(mapload, mob/living/source)
	. = ..()
	ADD_TRAIT(src, TRAIT_VALID_DNA_INFUSION, INNATE_TRAIT)
	if(source)
		source_type = source.type
		name = "próbka tkanki ([source.name])"

/mob/living/simple_animal/hostile/megafauna/death(gibbed, list/force_grant)
	var/was_dead = stat == DEAD
	. = ..()
	if(!was_dead && stat == DEAD)
		new /obj/item/infuser_sample(drop_location(), src)

/mob/living/simple_animal/hostile/asteroid/elite/death(gibbed)
	var/was_dead = stat == DEAD
	. = ..()
	if(!was_dead && stat == DEAD && !istype(src, /mob/living/simple_animal/hostile/asteroid/elite/broodmother_child) && !istype(src, /mob/living/simple_animal/hostile/asteroid/elite/legionnairehead))
		new /obj/item/infuser_sample(drop_location(), src)

/obj/item/crusher_trophy/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_VALID_DNA_INFUSION, INNATE_TRAIT)

/obj/item/ectoplasm/revenant/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_VALID_DNA_INFUSION, INNATE_TRAIT)

//-- Nagroda za zbadanie gatunku --//

/obj/machinery/dna_infuser/check_tier_progression(mob/living/carbon/human/target)
	. = ..()
	if(infusing_into?.analyzer_price)
		grant_xeno_study_reward(infusing_into)

/// Punkty badań i kredyty nauki za infuzję wpisu ksenobiologicznego. Zwraca liczbę punktów.
/obj/machinery/dna_infuser/proc/grant_xeno_study_reward(datum/infuser_entry/entry)
	var/times = GLOB.xeno_infusions_studied[entry.type] || 0
	GLOB.xeno_infusions_studied[entry.type] = times + 1
	var/percent = times ? XENO_INFUSION_REPEAT_PERCENT : 100
	var/points = round(entry.analyzer_price * XENO_INFUSION_POINTS_PER_PRICE * percent / 100)
	var/credits = round(entry.analyzer_price * XENO_INFUSION_CREDITS_PER_PRICE * percent / 100)
	SSresearch.science_tech.add_point_type(TECHWEB_POINT_TYPE_DEFAULT, points)
	var/datum/bank_account/science = SSeconomy.get_dep_account(ACCOUNT_SCI)
	science?.adjust_money(credits)
	playsound(src, 'sound/machines/terminal_success.ogg', 40, TRUE)
	visible_message(span_notice("[src] drukuje raport z badania gatunku: [entry.name], [points] punktów badań i [credits] kr dla nauki[times ? " (gatunek już zbadany w tej zmianie)" : ""]."))
	var/obj/item/paper/report = new(drop_location())
	report.name = "raport z badania gatunku: [entry.name]"
	report.add_raw_text("Gatunek: [entry.name]<br>Punkty badań: [points]<br>Kredyty dla działu nauki: [credits]<br>[times ? "Gatunek był już badany w tej zmianie: nagroda obniżona do [XENO_INFUSION_REPEAT_PERCENT]%." : "Pierwsze badanie gatunku w tej zmianie."]")
	report.update_icon()
	return points

#undef XENO_INFUSION_POINTS_PER_PRICE
#undef XENO_INFUSION_CREDITS_PER_PRICE
#undef XENO_INFUSION_REPEAT_PERCENT

/*
 * NAUKA C (BIO6): narządy ksenobiologiczne z Paradise (code/modules/research/xenobiology/xenobiology_organs.dm,
 * ikony icons/obj/xeno_organs.dmi, CC BY-SA 3.0) jako wyniki infusera DNA. Bez sekcji i komory analizy (decyzja użytkownika:
 * „połącz z infuserem, niepotrzebna nowa mechanika”). Działanie przepisane prościej na nasze systemy; pominięte 3 narządy flocka
 * i siatka regeneracyjna. Jakość narządów (kruchy/zwykły/nieskazitelny) nie przechodzi: jeden poziom siły.
 */

/obj/item/organ
	/// NAUKA C: akcje nadawane właścicielowi, dopóki narząd jest w ciele
	var/list/xeno_action_types
	/// utworzone akcje z xeno_action_types
	var/list/xeno_actions

/obj/item/organ/Insert(mob/living/carbon/M, special = 0, drop_if_replaced = TRUE)
	. = ..()
	if(owner != M || !length(xeno_action_types))
		return
	LAZYINITLIST(xeno_actions)
	for(var/action_type in xeno_action_types)
		var/datum/action/new_action = locate(action_type) in xeno_actions
		if(!new_action)
			new_action = new action_type(src)
			xeno_actions += new_action
		new_action.Grant(M)

/obj/item/organ/Remove(mob/living/carbon/M, special = FALSE)
	for(var/datum/action/old_action as anything in xeno_actions)
		old_action.Remove(M)
	return ..()

/obj/item/organ/Destroy()
	QDEL_LIST(xeno_actions)
	return ..()

/// Narządy obcych z wpisu ksenomorfa: człowiek nie ma ich slotów, więc dla infusera „wyrastają” jak ogon (D75)
/obj/item/organ/alien/plasmavessel
	infuser_external = TRUE

/obj/item/organ/alien/acid
	infuser_external = TRUE

/obj/item/organ/alien/resinspinner
	infuser_external = TRUE

/obj/item/organ/alien/neurotoxin
	infuser_external = TRUE

//-- Zestawy --//

/datum/status_effect/organ_set_bonus/lava_fauna
	id = "organ_set_bonus_lava_fauna"
	organs_needed = 4
	bonus_activate_text = "<span class='notice'>Narządy fauny lawy zgrywają się ze sobą! Żar i pył przestają ci szkodzić.</span>"
	bonus_deactivate_text = "<span class='notice'>Twoje ciało traci zahartowanie fauny lawy.</span>"
	bonus_traits = list(TRAIT_RESISTHEAT, TRAIT_ASHSTORM_IMMUNE)

/datum/status_effect/organ_set_bonus/necropolis
	id = "organ_set_bonus_necropolis"
	organs_needed = 3
	tick_interval = 2 SECONDS
	bonus_activate_text = "<span class='notice'>Pomiot nekropolii budzi się w twoich trzewiach! Rany cię nie spowalniają, a krew sama się odnawia.</span>"
	bonus_deactivate_text = "<span class='notice'>Moc nekropolii w tobie gaśnie.</span>"
	bonus_traits = list(TRAIT_IGNOREDAMAGESLOWDOWN)

/datum/status_effect/organ_set_bonus/necropolis/tick()
	if(bonus_active && owner.blood_volume < BLOOD_VOLUME_NORMAL)
		owner.blood_volume = min(owner.blood_volume + 0.5, BLOOD_VOLUME_NORMAL)

//-- Narządy ogólne („szum” każdego wpisu) --//

/obj/item/organ/liver/xeno_toxic
	name = "gruczoły toksyczne"
	desc = "Mięsiste gruczoły o obcej chemii, niezgodnej z większością humanoidów."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ1"

/obj/item/organ/liver/xeno_toxic/on_life()
	. = ..()
	if(owner && owner.stat != DEAD && prob(10))
		owner.adjustToxLoss(2)
		to_chat(owner, span_warning("Mdli cię, jakby trzewia się rozpuszczały."))

/obj/item/organ/liver/xeno_detox
	name = "neutralizatory chemiczne"
	desc = "Narząd, który rozkłada toksyny we krwi szybciej niż zwykła wątroba."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ2"

/obj/item/organ/liver/xeno_detox/on_life()
	. = ..()
	if(owner?.reagents)
		owner.reagents.remove_all_type(/datum/reagent/toxin, 1)

/obj/item/organ/heart/xeno_vestigial
	name = "narząd szczątkowy"
	desc = "Pozostałość po czymś, co kiedyś było potrzebne. Bije, ale niewiele więcej."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ3"

/obj/item/organ/heart/xeno_vestigial/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_incompatible
	name = "narząd niezgodny"
	desc = "Obcy narząd, który ledwo współpracuje z resztą ciała."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ5"

/obj/item/organ/heart/xeno_incompatible/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_incompatible/on_life()
	. = ..()
	if(owner && owner.stat != DEAD && prob(2))
		owner.adjustToxLoss(5)
		to_chat(owner, span_warning("Coś w twojej piersi kłuje i odrzuca resztę ciała."))

/obj/item/organ/appendix/xeno_feverish
	name = "narząd gorączkowy"
	desc = "Gorący w dotyku narząd, który stale podgrzewa ciało."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ6"

/obj/item/organ/appendix/xeno_feverish/on_life()
	. = ..()
	if(owner && owner.bodytemperature < BODYTEMP_NORMAL + 15)
		owner.adjust_bodytemperature(3)

/obj/item/organ/appendix/xeno_freezing
	name = "narząd mrożący"
	desc = "Zimny w dotyku narząd, który stale wychładza ciało."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ7"

/obj/item/organ/appendix/xeno_freezing/on_life()
	. = ..()
	if(owner && owner.bodytemperature > BODYTEMP_NORMAL - 15)
		owner.adjust_bodytemperature(-3)

/obj/item/organ/kidneys/xeno_lethargic
	name = "narząd ospały"
	desc = "Nerka obcego, która filtruje krew, ale przy okazji wysysa siły."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ8"

/obj/item/organ/kidneys/xeno_lethargic/on_life()
	. = ..()
	if(owner && owner.stat == CONSCIOUS && owner.getStaminaLoss() < 40)
		owner.adjustStaminaLoss(1)

/obj/item/organ/ears/xeno_colorful
	name = "narząd barwiący"
	desc = "Mieni się kolorami. Po wszczepieniu farbuje włosy nosiciela."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ9"

/obj/item/organ/ears/xeno_colorful/Insert(mob/living/carbon/M, special = 0, drop_if_replaced = TRUE)
	. = ..()
	if(owner == M && ishuman(M))
		var/mob/living/carbon/human/human_owner = M
		human_owner.hair_color = random_short_color()
		human_owner.facial_hair_color = human_owner.hair_color
		human_owner.update_hair()

//-- Narządy specjalne --//

/// Megakarp: zbita masa
/obj/item/organ/heart/xeno_megacarp
	name = "zbita masa"
	desc = "Cuchnąca, zbita masa z wnętrza megakarpia. Pozwala na chwilę przybrać rybią formę."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ10"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/fish_form)

/obj/item/organ/heart/xeno_megacarp/update_icon()
	icon_state = initial(icon_state)

/// Pająk: ukryte żądło
/obj/item/organ/appendix/xeno_stinger
	name = "ukryte żądło"
	desc = "Żądło jadowe, które da się wysunąć spod skóry."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ11"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/sting)

/// Tarantula i królowa pająków: ukryte żądło grozy
/obj/item/organ/appendix/xeno_stinger/terror
	name = "ukryte żądło grozy"
	desc = "Większe żądło z mocniejszym jadem."
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/sting/terror)

/// Migo: narząd naśladujący
/obj/item/organ/appendix/xeno_mimicry
	name = "narząd naśladujący"
	desc = "Drgający narząd, który potrafi powtórzyć zasłyszane dźwięki."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ12"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/noise)

/// Klaun: serce z bananium
/obj/item/organ/heart/xeno_bananium
	name = "serce z bananium"
	desc = "Serce przetykane bananium. Klaunom służy, innym szkodzi."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ13"

/obj/item/organ/heart/xeno_bananium/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_bananium/on_life()
	. = ..()
	if(!owner || owner.stat == DEAD)
		return
	if(owner.mind?.assigned_role == JOB_NAME_CLOWN)
		owner.heal_overall_damage(0.5, 0.5)
	else
		owner.adjustToxLoss(0.2)

/// Klaun (rzadko): serce z przeklętego bananium
/obj/item/organ/heart/xeno_bananium/cursed
	name = "serce z przeklętego bananium"
	desc = "Serce z przeklętego bananium. Daje szybkość i leczy każdego, ale kto wie, jaką cenę weźmie."

/obj/item/organ/heart/xeno_bananium/cursed/on_life()
	if(owner && owner.stat != DEAD)
		owner.heal_overall_damage(1, 1)
	return ..()

/obj/item/organ/heart/xeno_bananium/cursed/Insert(mob/living/carbon/M, special = 0, drop_if_replaced = TRUE)
	. = ..()
	if(owner == M)
		M.add_movespeed_modifier("xeno_cursed_bananium", update = TRUE, priority = 100, multiplicative_slowdown = -0.25)

/obj/item/organ/heart/xeno_bananium/cursed/Remove(mob/living/carbon/M, special = FALSE)
	M?.remove_movespeed_modifier("xeno_cursed_bananium")
	return ..()

/// Pomidor zabójca: narząd zupny
/obj/item/organ/liver/xeno_soupy
	name = "narząd zupny"
	desc = "Pachnie pomidorami. Wytwarza zupę, którą da się zwymiotować do miski."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ14"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/soup)

/// Morf: narząd głodny
/obj/item/organ/liver/xeno_hungry
	name = "narząd głodny"
	desc = "Ciągle domaga się jedzenia. Pozwala jeść więcej i szybciej."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ15"
	organ_traits = list(TRAIT_VORACIOUS)

/obj/item/organ/liver/xeno_hungry/on_life()
	. = ..()
	if(owner && owner.stat != DEAD)
		owner.adjust_nutrition(-0.5)

/// Ogar piekielny: narząd kolczasty
/obj/item/organ/liver/xeno_sharp
	name = "narząd kolczasty"
	desc = "Najeżony kolcami narząd. Wzmacnia ciosy, ale wszczepienie boli."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ16"
	/// o ile wzrosły obrażenia pięści
	var/punch_bonus = 0

/obj/item/organ/liver/xeno_sharp/Insert(mob/living/carbon/M, special = 0, drop_if_replaced = TRUE)
	. = ..()
	if(owner != M || !ishuman(M))
		return
	var/mob/living/carbon/human/human_owner = M
	if(!special)
		human_owner.apply_damage(20, BRUTE, BODY_ZONE_CHEST)
	punch_bonus = 4
	human_owner.dna.species.punchdamage += punch_bonus

/obj/item/organ/liver/xeno_sharp/Remove(mob/living/carbon/M, special = FALSE)
	if(punch_bonus && ishuman(M))
		var/mob/living/carbon/human/human_owner = M
		human_owner.dna.species.punchdamage -= punch_bonus
	punch_bonus = 0
	return ..()

/// Wieloryb kosmiczny: narząd z płetwami
/obj/item/organ/kidneys/xeno_finned
	name = "narząd z płetwami"
	desc = "Nerka z drobnymi płetwami, które pozwalają odpychać się w próżni."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ17"
	organ_traits = list(TRAIT_SPACEWALK)

/// Blobernaut: receptory światłoczułe
/obj/item/organ/eyes/xeno_receptors
	name = "receptory światłoczułe"
	desc = "Wrażliwe receptory, które widzą w niemal całkowitej ciemności."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ18"
	see_in_dark = 8
	lighting_alpha = LIGHTING_PLANE_ALPHA_MOSTLY_VISIBLE

/// Rewenant: wiązki elektromagnetyczne
/obj/item/organ/appendix/xeno_electro
	name = "wiązki elektromagnetyczne"
	desc = "Iskrzące pasma, które gromadzą ładunek i uwalniają go wokół nosiciela."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ4"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/discharge)

/// Krab głowowy zmiennokształtnego: włókna wygięcia
/obj/item/organ/heart/xeno_contortion
	name = "włókna wygięcia"
	desc = "Elastyczne włókna, które pozwalają przeczołgać się pod stołami."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ12"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/contort)

/obj/item/organ/heart/xeno_contortion/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_contortion/Remove(mob/living/carbon/M, special = FALSE)
	if(M)
		M.pass_flags &= ~PASSTABLE
	return ..()

//-- Fauna lawy --//

/// Goliat: wijące się macki
/obj/item/organ/appendix/xeno_tendril
	name = "wijące się macki"
	desc = "Macki goliata, które potrafią chwycić przedmiot z odległości."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ2"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/tendril)

/obj/item/organ/appendix/xeno_tendril/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/// Obserwator: pasma ścięgien
/obj/item/organ/kidneys/xeno_sinew
	name = "pasma ścięgien"
	desc = "Nerka obserwatora oplątana ścięgnami, z których da się upleść więzy."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ3"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/sinew)

/obj/item/organ/kidneys/xeno_sinew/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/// Hivelord: narząd nadaktywny
/obj/item/organ/heart/xeno_hyperactive
	name = "narząd nadaktywny"
	desc = "Pulsuje jak oszalały. Leczy rany kosztem głodu."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ5"

/obj/item/organ/heart/xeno_hyperactive/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/obj/item/organ/heart/xeno_hyperactive/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_hyperactive/on_life()
	. = ..()
	if(!owner || owner.stat == DEAD || owner.nutrition < NUTRITION_LEVEL_STARVING)
		return
	if(owner.getBruteLoss() || owner.getFireLoss())
		owner.heal_overall_damage(0.5, 0.5)
		owner.adjust_nutrition(-1)

/// Złotopędrak: procesor metaliczny
/obj/item/organ/kidneys/xeno_metallic
	name = "procesor metaliczny"
	desc = "Nerka złotopędraka, która pozwala trawić szlachetne metale."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ6"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/eat_metal)

/obj/item/organ/kidneys/xeno_metallic/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/// Bazyliszek: narząd potny
/obj/item/organ/kidneys/xeno_sweating
	name = "narząd potny"
	desc = "Ciągle się poci i chłodzi ciało. Dobry na lawie, groźny w zimnie."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ7"

/obj/item/organ/kidneys/xeno_sweating/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/obj/item/organ/kidneys/xeno_sweating/on_life()
	. = ..()
	if(owner && owner.stat != DEAD)
		owner.adjust_bodytemperature(-2)

/// Demon lodu: narząd drżący
/obj/item/organ/kidneys/xeno_shivering
	name = "narząd drżący"
	desc = "Ciągle drży i ogrzewa ciało. Dobry na lodzie."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ8"

/obj/item/organ/kidneys/xeno_shivering/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/obj/item/organ/kidneys/xeno_shivering/on_life()
	. = ..()
	if(owner && owner.stat != DEAD)
		owner.adjust_bodytemperature(2)

/// Legion: narząd wijący
/obj/item/organ/heart/xeno_squirming
	name = "narząd wijący"
	desc = "Wije się bez przerwy. Szybciej odnawia siły kosztem głodu."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "legion1"

/obj/item/organ/heart/xeno_squirming/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/lava_fauna)

/obj/item/organ/heart/xeno_squirming/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_squirming/on_life()
	. = ..()
	if(owner && owner.stat != DEAD && owner.getStaminaLoss())
		owner.adjustStaminaLoss(-3)
		owner.adjust_nutrition(-0.5)

//-- Pomiot nekropolii --//

/// Herold: narząd posrebrzany
/obj/item/organ/lungs/xeno_mirror
	name = "narząd posrebrzany"
	desc = "Płuca pokryte lustrzaną błoną. Można z nich wyrzygać lustro odbijające wiązki."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "vetus1"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/mirror)

/obj/item/organ/lungs/xeno_mirror/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/// Pandora: narząd paradoksalny
/obj/item/organ/heart/xeno_paradox
	name = "narząd paradoksalny"
	desc = "Narząd, który zdaje się istnieć w kilku stanach naraz. Co jakiś czas robi coś innego."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "vetus2"
	COOLDOWN_DECLARE(paradox_cooldown)

/obj/item/organ/heart/xeno_paradox/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/obj/item/organ/heart/xeno_paradox/update_icon()
	icon_state = initial(icon_state)

/obj/item/organ/heart/xeno_paradox/on_life()
	. = ..()
	if(!owner || owner.stat == DEAD || !COOLDOWN_FINISHED(src, paradox_cooldown))
		return
	COOLDOWN_START(src, paradox_cooldown, 2 MINUTES)
	switch(rand(1, 4))
		if(1)
			owner.heal_overall_damage(10, 10)
			to_chat(owner, span_notice("Twoje rany na chwilę wyglądają, jakby ich nigdy nie było."))
		if(2)
			do_teleport(owner, get_turf(owner), 3, channel = TELEPORT_CHANNEL_BLUESPACE)
			to_chat(owner, span_warning("Rzeczywistość przesuwa cię kawałek dalej."))
		if(3)
			owner.add_movespeed_modifier("xeno_paradox", update = TRUE, priority = 100, multiplicative_slowdown = -0.3)
			addtimer(CALLBACK(owner, TYPE_PROC_REF(/mob, remove_movespeed_modifier), "xeno_paradox"), 20 SECONDS)
			to_chat(owner, span_notice("Czas wokół ciebie zwalnia."))
		if(4)
			to_chat(owner, span_notice("Coś w twojej piersi zmienia stan, ale nic się nie dzieje. Chyba."))

/// Legionista: narząd złowrogi
/obj/item/organ/ears/xeno_sinister
	name = "narząd złowrogi"
	desc = "Słyszy szepty nekropolii. Pozwala wypuścić latającą głowę, która atakuje wrogów."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "legion2"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/bud)

/obj/item/organ/ears/xeno_sinister/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/// Kolos: harmonizator anielski
/obj/item/organ/tongue/xeno_harmonizer
	name = "harmonizator anielski"
	desc = "Śpiewa cicho w gardle. Chroni przed magią."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "colossus1"

/obj/item/organ/tongue/xeno_harmonizer/Initialize(mapload)
	. = ..()
	icon_state = "colossus[rand(1, 4)]"
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/obj/item/organ/tongue/xeno_harmonizer/Insert(mob/living/carbon/M, special = 0, drop_if_replaced = TRUE)
	. = ..()
	if(owner == M)
		ADD_TRAIT(M, TRAIT_ANTIMAGIC, REF(src))

/obj/item/organ/tongue/xeno_harmonizer/Remove(mob/living/carbon/M, special = FALSE)
	if(M)
		REMOVE_TRAIT(M, TRAIT_ANTIMAGIC, REF(src))
	return ..()

/// Bubblegum: krwawy worek
/obj/item/organ/heart/xeno_bloody
	name = "krwawy worek"
	desc = "Worek pełen krwi, który potrafi wchłonąć krew z otoczenia."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "bubblegum1"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/blood_call)

/obj/item/organ/heart/xeno_bloody/Initialize(mapload)
	. = ..()
	icon_state = "bubblegum[rand(1, 4)]"
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/obj/item/organ/heart/xeno_bloody/update_icon()
	return

/// Smok popielny: worek ognia
/obj/item/organ/lungs/xeno_flame
	name = "worek ognia"
	desc = "Płuca smoka, które pozwalają zionąć ogniem."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ10"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/dragon_breath)

/obj/item/organ/lungs/xeno_flame/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/// Hierofant: świecący rdzeń
/obj/item/organ/eyes/xeno_glowing
	name = "świecący rdzeń"
	desc = "Oczy hierofanta. Dotknięty cel na chwilę przesuwa się w bluespace."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "hiero1"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/blink)

/obj/item/organ/eyes/xeno_glowing/Initialize(mapload)
	. = ..()
	icon_state = "hiero[rand(1, 2)]"
	AddElement(/datum/element/organ_set_bonus, /datum/status_effect/organ_set_bonus/necropolis)

/// Górnik upojony krwią: rdzeń przeładowany (tylko IPC, w miejscu baterii)
/obj/item/organ/stomach/battery/ipc/xeno_supercharged
	name = "rdzeń przeładowany"
	desc = "Przeładowana bateria z ciała górnika. Może zdetonować nadmiar energii wokół nosiciela."
	icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	icon_state = "organ9"
	xeno_action_types = list(/datum/action/cooldown/mob_cooldown/xeno_organ/detonate)

//-- Akcje narządów --//

/datum/action/cooldown/mob_cooldown/xeno_organ
	name = "Zdolność narządu"
	desc = "Zdolność wszczepionego narządu obcego."
	icon_icon = 'aquila/icons/dna_infuser/xeno_organs.dmi'
	button_icon_state = "organ4"
	cooldown_time = 30 SECONDS
	click_to_activate = FALSE
	shared_cooldown = NONE

/// Cel w zasięgu ręki (dla akcji z kliknięciem)
/datum/action/cooldown/mob_cooldown/xeno_organ/proc/adjacent_living(atom/target)
	if(!isliving(target) || target == owner || !owner.Adjacent(target))
		owner.balloon_alert(owner, "za daleko")
		return null
	return target

/datum/action/cooldown/mob_cooldown/xeno_organ/fish_form
	name = "Forma ryby"
	desc = "Na 30 sekund skóra twardnieje jak łuski megakarpia, a ciało porusza się w próżni."
	cooldown_time = 3 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/fish_form/Activate(atom/target)
	var/mob/living/carbon/human/human_owner = owner
	if(!istype(human_owner))
		return FALSE
	human_owner.physiology.brute_mod *= 0.7
	ADD_TRAIT(human_owner, TRAIT_SPACEWALK, REF(src))
	human_owner.visible_message(span_warning("Skóra [human_owner] pokrywa się łuskami!"), span_notice("Twoja skóra pokrywa się łuskami."))
	addtimer(CALLBACK(src, PROC_REF(end_form), human_owner), 30 SECONDS)
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/fish_form/proc/end_form(mob/living/carbon/human/human_owner)
	if(QDELETED(human_owner))
		return
	human_owner.physiology.brute_mod /= 0.7
	REMOVE_TRAIT(human_owner, TRAIT_SPACEWALK, REF(src))
	to_chat(human_owner, span_notice("Łuski opadają z twojej skóry."))

/datum/action/cooldown/mob_cooldown/xeno_organ/sting
	name = "Ukłucie jadem"
	desc = "Ciche ukłucie żądłem: wstrzykuje jad osobie obok. Kliknij cel."
	cooldown_time = 5 MINUTES
	click_to_activate = TRUE
	var/venom_amount = 5

/datum/action/cooldown/mob_cooldown/xeno_organ/sting/Activate(atom/target)
	var/mob/living/carbon/victim = adjacent_living(target)
	if(!iscarbon(victim) || !victim.reagents)
		return FALSE
	victim.reagents.add_reagent(/datum/reagent/toxin/venom, venom_amount)
	to_chat(owner, span_notice("Cicho kłujesz [victim] żądłem."))
	to_chat(victim, span_warning("Czujesz drobne ukłucie."))
	log_combat(owner, victim, "stung with a xeno organ ([venom_amount]u venom)")
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/sting/terror
	name = "Ukłucie grozy"
	venom_amount = 12

/datum/action/cooldown/mob_cooldown/xeno_organ/noise
	name = "Narób hałasu"
	desc = "Powtarza jeden z zasłyszanych dźwięków."
	cooldown_time = 20 SECONDS
	var/static/list/noises = list('sound/items/bikehorn.ogg', 'sound/effects/glassbr1.ogg', 'sound/weapons/gunshot.ogg', 'sound/machines/airlock.ogg', 'sound/voice/human/manlaugh1.ogg', 'sound/effects/bang.ogg')

/datum/action/cooldown/mob_cooldown/xeno_organ/noise/Activate(atom/target)
	playsound(owner, pick(noises), 50, TRUE)
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/soup
	name = "Zwymiotuj zupę"
	desc = "Wymiotujesz do miski zupą pomidorową."
	cooldown_time = 2 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/soup/Activate(atom/target)
	var/obj/item/reagent_containers/glass/bowl/soup_bowl = new(owner.drop_location())
	soup_bowl.reagents.add_reagent(/datum/reagent/consumable/tomatojuice, 15)
	owner.visible_message(span_warning("[owner] wymiotuje zupą pomidorową prosto do miski!"), span_notice("Wymiotujesz zupą do miski. Smacznego."))
	playsound(owner, 'sound/effects/splat.ogg', 40, TRUE)
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/discharge
	name = "Wyładowanie"
	desc = "Razi prądem wszystkich w promieniu 4 kafli."
	cooldown_time = 1 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/discharge/Activate(atom/target)
	for(var/mob/living/carbon/victim in view(4, owner))
		if(victim == owner)
			continue
		owner.Beam(victim, icon_state = "lightning[rand(1, 12)]", time = 5)
		victim.electrocute_act(10, owner, 1, stun = FALSE)
	for(var/obj/machinery/light/lamp in view(4, owner))
		lamp.flicker()
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/contort
	name = "Wygięcie"
	desc = "Włącza i wyłącza przeczołgiwanie się pod stołami."
	cooldown_time = 2 SECONDS

/datum/action/cooldown/mob_cooldown/xeno_organ/contort/Activate(atom/target)
	if(owner.pass_flags & PASSTABLE)
		owner.pass_flags &= ~PASSTABLE
		owner.balloon_alert(owner, "prostujesz się")
	else
		owner.pass_flags |= PASSTABLE
		owner.balloon_alert(owner, "wyginasz się")
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/tendril
	name = "Chwytna macka"
	desc = "Macka spod podłogi chwyta przedmiot do 5 kafli i przyciąga go do ciebie. Kliknij przedmiot."
	cooldown_time = 20 SECONDS
	click_to_activate = TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/tendril/Activate(atom/target)
	var/obj/item/grabbed = target
	if(!istype(grabbed) || grabbed.anchored || !isturf(grabbed.loc) || get_dist(owner, grabbed) > 5 || !(grabbed in view(5, owner)))
		owner.balloon_alert(owner, "nie sięgniesz")
		return FALSE
	new /obj/effect/temp_visual/goliath_tentacle(get_turf(grabbed))
	grabbed.throw_at(owner, 5, 1)
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/sinew
	name = "Więzy ze ścięgien"
	desc = "Wyciąga z ciała więzy ze ścięgien."
	cooldown_time = 5 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/sinew/Activate(atom/target)
	var/obj/item/restraints/handcuffs/cable/sinew/cuffs = new(owner.drop_location())
	owner.put_in_hands(cuffs)
	to_chat(owner, span_notice("Wyciągasz spod skóry pasmo ścięgien."))
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/eat_metal
	name = "Zjedz metal"
	desc = "Zjada arkusz szlachetnego metalu trzymany w ręce."
	cooldown_time = 2 SECONDS
	var/static/list/edible_sheets = list(/obj/item/stack/sheet/mineral/gold, /obj/item/stack/sheet/mineral/silver, /obj/item/stack/sheet/mineral/uranium, /obj/item/stack/sheet/mineral/diamond, /obj/item/stack/sheet/mineral/titanium, /obj/item/stack/sheet/iron)

/datum/action/cooldown/mob_cooldown/xeno_organ/eat_metal/Activate(atom/target)
	var/obj/item/stack/sheet/sheet = owner.get_active_held_item()
	if(!istype(sheet) || !is_type_in_list(sheet, edible_sheets))
		owner.balloon_alert(owner, "weź metal do ręki")
		return FALSE
	sheet.use(1)
	owner.adjust_nutrition(40)
	playsound(owner, 'sound/items/eatfood.ogg', 40, TRUE)
	owner.visible_message(span_warning("[owner] chrupie kawałek metalu!"), span_notice("Chrupiesz metal. Pyszne."))
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/mirror
	name = "Wyrzyguj lustro"
	desc = "Wyrzygujesz lustro, które przez minutę odbija wiązki."
	cooldown_time = 3 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/mirror/Activate(atom/target)
	var/turf/front = get_step(owner, owner.dir)
	if(!front || front.density)
		owner.balloon_alert(owner, "brak miejsca")
		return FALSE
	var/obj/structure/reflector/single/anchored/mirror = new(front)
	mirror.setDir(owner.dir)
	QDEL_IN(mirror, 1 MINUTES)
	owner.visible_message(span_warning("[owner] wyrzyguje srebrzyste lustro!"))
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/bud
	name = "Agresywne pączkowanie"
	desc = "Wypuszcza latającą głowę, która atakuje twoich wrogów."
	cooldown_time = 3 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/bud/Activate(atom/target)
	var/mob/living/basic/mining/legion_brood/head = new(owner.drop_location())
	head.faction = owner.faction.Copy()
	head.name = "głowa [owner]"
	QDEL_IN(head, 1 MINUTES)
	owner.visible_message(span_warning("Z [owner] odrywa się latająca głowa!"))
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/blood_call
	name = "Zew krwi"
	desc = "Wchłania krew z podłogi w promieniu 3 kafli i leczy się nią."
	cooldown_time = 30 SECONDS

/datum/action/cooldown/mob_cooldown/xeno_organ/blood_call/Activate(atom/target)
	var/healed = 0
	for(var/obj/effect/decal/cleanable/blood/splatter in view(3, owner))
		if(healed >= 30)
			break
		owner.Beam(splatter, icon_state = "drainbeam", time = 5)
		qdel(splatter)
		healed += 5
	if(!healed)
		owner.balloon_alert(owner, "brak krwi")
		return FALSE
	var/mob/living/living_owner = owner
	living_owner.heal_overall_damage(healed / 2, healed / 2)
	if(living_owner.blood_volume < BLOOD_VOLUME_NORMAL)
		living_owner.blood_volume = min(living_owner.blood_volume + healed, BLOOD_VOLUME_NORMAL)
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/dragon_breath
	name = "Oddech smoka"
	desc = "Zionie linią ognia na kilka kafli. Kliknij kierunek."
	cooldown_time = 3 MINUTES
	click_to_activate = TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/dragon_breath/Activate(atom/target)
	var/turf/start = get_turf(owner)
	var/turf/aim = get_turf(target)
	if(!aim || aim == start)
		return FALSE
	var/list/turfs = getline(start, aim) - start
	var/burned = 0
	for(var/turf/flame_turf as anything in turfs)
		if(burned >= 5 || flame_turf.density)
			break
		new /obj/effect/hotspot(flame_turf)
		flame_turf.hotspot_expose(700, 50, 1)
		for(var/mob/living/victim in flame_turf)
			if(victim == owner)
				continue
			victim.adjust_fire_stacks(2)
			victim.ignite_mob()
		burned++
	playsound(owner, 'sound/magic/fireball.ogg', 50, TRUE)
	log_combat(owner, target, "breathed fire with a xeno organ at")
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/blink
	name = "Niestabilne mignięcie"
	desc = "Dotyk przesuwa osobę obok w bluespace o kilka kafli. Kliknij cel."
	cooldown_time = 30 SECONDS
	click_to_activate = TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/blink/Activate(atom/target)
	var/mob/living/victim = adjacent_living(target)
	if(!victim)
		return FALSE
	do_teleport(victim, get_turf(victim), 3, channel = TELEPORT_CHANNEL_BLUESPACE)
	log_combat(owner, victim, "blinked with a xeno organ")
	StartCooldown()
	return TRUE

/datum/action/cooldown/mob_cooldown/xeno_organ/detonate
	name = "Detonacja"
	desc = "Uwalnia nadmiar energii: wybuch wokół ciebie, przed którym przez chwilę jesteś odporny."
	cooldown_time = 5 MINUTES

/datum/action/cooldown/mob_cooldown/xeno_organ/detonate/Activate(atom/target)
	ADD_TRAIT(owner, TRAIT_BOMBIMMUNE, REF(src))
	empulse(get_turf(owner), 0, 2)
	explosion(get_turf(owner), 0, 0, 1, 2)
	addtimer(TRAIT_CALLBACK_REMOVE(owner, TRAIT_BOMBIMMUNE, REF(src)), 2 SECONDS)
	log_combat(owner, owner, "detonated a supercharged core")
	StartCooldown()
	return TRUE

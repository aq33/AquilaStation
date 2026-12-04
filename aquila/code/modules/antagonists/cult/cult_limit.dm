// AQUILA - limit kultystów starego kultu krwi (pomysł z Cult 4: Monkestation#3867).
// Limit liczony od liczby graczy, nigdy nie maleje. Pełny kult nie nawraca na runie Ofiary, tylko skuwa ofiarę
// upiornymi więzami: więzień czeka, aż zwolni się miejsce (śmierć albo odejście kultysty).

/// Najmniejszy i największy limit kultystów
#define AQUILA_CULT_CAP_MIN 5
#define AQUILA_CULT_CAP_MAX 9
/// Jeden kultysta w limicie na tylu graczy
#define AQUILA_CULT_CAP_PLAYERS 5

/datum/team/cult
	/// Najwięcej żywych kultystów naraz (bez konstruktów). 0 = jeszcze nie policzony.
	var/aquila_cultist_cap = 0
	/// Umysły więźniów kultu (skutych na runie Ofiary przy pełnym kulcie)
	var/list/datum/mind/aquila_prisoners = list()
	/// Umysły, które już raz nabiły rytuał „Nowa dusza” (nawrócenie albo uwięzienie liczy się raz na osobę)
	var/list/datum/mind/aquila_counted_souls = list()

/// Przelicza limit: gracze / 5, od 5 do 9, bez zmniejszania
/datum/team/cult/proc/aquila_update_cap()
	var/players = length(GLOB.joined_player_list) // gracze w rundzie, bez obserwatorów i lobby
	aquila_cultist_cap = max(aquila_cultist_cap, clamp(round(players / AQUILA_CULT_CAP_PLAYERS), AQUILA_CULT_CAP_MIN, AQUILA_CULT_CAP_MAX))
	return aquila_cultist_cap

/// Liczba żywych kultystów, którzy zajmują miejsce w limicie (konstrukty i cienie się nie liczą)
/datum/team/cult/proc/aquila_cultist_count()
	. = 0
	for(var/datum/mind/member as anything in members)
		var/mob/living/body = member.current
		if(!istype(body) || body.stat == DEAD)
			continue
		if(isconstruct(body) || isshade(body))
			continue
		.++

/// Czy kult ma wolne miejsce dla nowego członka
/datum/team/cult/proc/aquila_has_free_slot()
	aquila_update_cap()
	return aquila_cultist_count() < aquila_cultist_cap

/// Pełny kult: runa Ofiary skuwa ofiarę zamiast ją nawracać
/obj/effect/rune/convert/do_convert(mob/living/convertee, list/invokers)
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	if(cult_team && !cult_team.aquila_has_free_slot())
		return aquila_make_prisoner(convertee, invokers, cult_team)
	. = ..()
	if(!. || !cult_team)
		return
	cult_team.aquila_prisoners -= convertee.mind
	cult_team.aquila_count_soul(convertee, invokers)
	if(!cult_team.aquila_has_free_slot())
		cult_team.aquila_ritual_key("cap")

/// Skuwa ofiarę upiornymi więzami. Te same warunki co nawrócenie (dwóch przywołujących, brak ochrony umysłu).
/obj/effect/rune/convert/proc/aquila_make_prisoner(mob/living/convertee, list/invokers, datum/team/cult/cult_team)
	if(length(invokers) < 2)
		for(var/invoker in invokers)
			to_chat(invoker, "<span class='danger'>Potrzebujesz co najmniej dwóch przywołujących, by skuć [convertee]!</span>")
		return FALSE
	if(convertee.anti_magic_check(TRUE, TRUE, major = FALSE) || istype(convertee.get_item_by_slot(ITEM_SLOT_HEAD), /obj/item/clothing/head/foilhat))
		for(var/invoker in invokers)
			to_chat(invoker, "<span class='warning'>Coś osłania umysł [convertee]!</span>")
		return FALSE
	if(iscarbon(convertee))
		var/mob/living/carbon/prisoner_body = convertee
		if(!istype(prisoner_body.handcuffed, /obj/item/restraints/handcuffs/cult))
			if(prisoner_body.handcuffed)
				prisoner_body.dropItemToGround(prisoner_body.handcuffed, TRUE)
			prisoner_body.handcuffed = new /obj/item/restraints/handcuffs/cult(prisoner_body)
			prisoner_body.update_handcuffed()
	if(convertee.mind)
		cult_team.aquila_prisoners |= convertee.mind
	convertee.visible_message("<span class='warning'>Krwawe macki oplatają ręce [convertee]!</span>", \
		"<span class='cultlarge'><i>Coś obcego sięga do twojego umysłu, ale się cofa. Krwawe więzy krępują ci ręce.</i></span>")
	to_chat(convertee, "<span class='cult italic'>Jesteś więźniem kultu. Kult jest pełny, więc na razie cię nie nawróci. Uciekaj, zanim zwolni się miejsce.</span>")
	for(var/invoker in invokers)
		to_chat(invoker, "<span class='cult italic'>Kult jest pełny ([cult_team.aquila_cultist_count()]/[cult_team.aquila_cultist_cap]). [convertee] zostaje więźniem. Nawrócicie go na runie Ofiary, gdy zwolni się miejsce.</span>")
	log_game("[key_name(convertee)] was made a cult prisoner, the cult is full ([cult_team.aquila_cultist_cap]).")
	cult_team.aquila_count_soul(convertee, invokers)
	return TRUE

/// Rytuał „Nowa dusza” dla przywołujących, raz na osobę (ponowne skucie albo nawrócenie po wodzie święconej nie nabija go)
/datum/team/cult/proc/aquila_count_soul(mob/living/soul, list/invokers)
	if(!soul.mind || (soul.mind in aquila_counted_souls))
		return
	aquila_counted_souls += soul.mind
	for(var/mob/living/invoker in invokers)
		aquila_ritual_key("convert", 1, null, invoker)

/// Upiorne więzy: kajdany więźnia kultu
/obj/item/restraints/handcuffs/cult
	name = "upiorne więzy"
	desc = "Krwawe macki zaciśnięte na nadgarstkach. Z czasem da się je zerwać."
	icon = 'aquila/icons/obj/cult_aquila.dmi'
	icon_state = "cultcuff"
	breakouttime = 60 SECONDS
	item_flags = DROPDEL

/obj/item/restraints/handcuffs/cult/narsie_act()
	return

/obj/item/restraints/handcuffs/cult/dropped(mob/user)
	user?.visible_message("<span class='danger'>Więzy [user] rozpadają się w krwawą mgłę!</span>", \
		"<span class='userdanger'>[src] rozpadają się w krwawą mgłę!</span>")
	return ..()

#undef AQUILA_CULT_CAP_MIN
#undef AQUILA_CULT_CAP_MAX
#undef AQUILA_CULT_CAP_PLAYERS

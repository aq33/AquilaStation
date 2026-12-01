// AQUILA - Żetony Syndykatu przy agentach Syndykatu: drużyny i załoga Syndykatu dostają żetony zamiast kredytów NT,
// zdrajcy i członkowie Incursion (z przykrywką konta NT) mają dodatkowo stos żetonów, a boty abordażowe noszą je jako łup.

/// Żetony drużyn Syndykatu (nuke opsi, klauni, załoga Syndykatu w PvP, abordaż z widm)
#define AQUILA_SYNDICATE_TEAM_TOKENS 25
/// Żetony ukrytych agentów z załogi (zdrajca, Incursion)
#define AQUILA_SYNDICATE_AGENT_TOKENS 15
/// Zakres żetonów przy botach abordażowych Syndykatu (łup)
#define AQUILA_SYNDICATE_BOARDER_TOKENS_MIN 3
#define AQUILA_SYNDICATE_BOARDER_TOKENS_MAX 12

/// Daje stos żetonów: do plecaka, potem do kieszeni, a gdy nie ma miejsca, na podłogę pod nogi
/proc/aquila_give_syndicate_tokens(mob/living/carbon/human/H, amount)
	if(!istype(H) || amount <= 0)
		return null
	var/obj/item/stack/syndicate_tokens/tokens = new(H, amount)
	var/static/list/slots = list(
		"plecak" = ITEM_SLOT_BACKPACK,
		"lewa kieszeń" = ITEM_SLOT_LPOCKET,
		"prawa kieszeń" = ITEM_SLOT_RPOCKET,
	)
	if(!H.equip_in_one_of_slots(tokens, slots, qdel_on_fail = FALSE))
		tokens.forceMove(H.drop_location())
	return tokens

/// Ile żetonów dostaje nosiciel stroju (boty abordażowe losują mniejszy łup)
/proc/aquila_syndicate_outfit_tokens(mob/living/carbon/human/H)
	if(istype(H, /mob/living/carbon/human/ai_boarder))
		return rand(AQUILA_SYNDICATE_BOARDER_TOKENS_MIN, AQUILA_SYNDICATE_BOARDER_TOKENS_MAX)
	return AQUILA_SYNDICATE_TEAM_TOKENS

/datum/outfit/syndicate/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(!visualsOnly)
		aquila_give_syndicate_tokens(H, aquila_syndicate_outfit_tokens(H))

// Rdzeniowy post_equip załogi Syndykatu w PvP (nsv13/.../pvp/roles.dm) nie woła ..(), więc nadpisanie /datum/outfit/syndicate
// do niego nie dochodzi i żetony trzeba dać tutaj
/datum/outfit/syndicate/no_crystals/syndi_crew/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(!visualsOnly)
		aquila_give_syndicate_tokens(H, aquila_syndicate_outfit_tokens(H))

/datum/outfit/syndicate_empty/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(!visualsOnly)
		aquila_give_syndicate_tokens(H, aquila_syndicate_outfit_tokens(H))

/datum/antagonist/traitor/equip(silent = FALSE)
	. = ..()
	if(traitor_kind == TRAITOR_HUMAN && ishuman(owner?.current))
		aquila_give_syndicate_tokens(owner.current, AQUILA_SYNDICATE_AGENT_TOKENS)

/datum/antagonist/incursion/equip(silent = FALSE)
	. = ..()
	if(ishuman(owner?.current))
		aquila_give_syndicate_tokens(owner.current, AQUILA_SYNDICATE_AGENT_TOKENS)

#undef AQUILA_SYNDICATE_TEAM_TOKENS
#undef AQUILA_SYNDICATE_AGENT_TOKENS
#undef AQUILA_SYNDICATE_BOARDER_TOKENS_MIN
#undef AQUILA_SYNDICATE_BOARDER_TOKENS_MAX

/*
	Kombinezon HEV jako ochrona przed artefaktami (nauka, PR A, pozycja HEV)

	HEV blokuje dotyk artefaktu i bycie celem efektu (komponent anti_artifact w hardsuit.dm). Tu: przełącznik ochrony,
	komunikat przy blokadzie i lżejszy HEV naukowca, który na mapach zastąpił antydotykowe szczypce.
	Kombinezony bio i radiacyjny zostawiają swoją ochronę (D71).
*/

/datum/action/item_action/hev_artifact_protection
	name = "Ochrona przed anomaliami"

/datum/action/item_action/hev_artifact_protection/Trigger()
	//Bez ..() (item_action przełączyłby hełm), więc dostępność sprawdzamy sami: nie działa w ogłuszeniu ani w kajdankach
	if(!IsAvailable())
		return FALSE
	var/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/suit = target
	if(!istype(suit))
		return FALSE
	suit.toggle_artifact_protection(owner)
	button.icon_state = suit.artifact_protection ? "template_active" : "template"
	return TRUE

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit
	///Czy ochrona przed anomaliami jest włączona
	var/artifact_protection = TRUE
	COOLDOWN_DECLARE(artifact_warning_cooldown)

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/proc/toggle_artifact_protection(mob/user)
	artifact_protection = !artifact_protection
	var/datum/component/anti_artifact/protection = GetComponent(/datum/component/anti_artifact)
	if(protection)
		protection.override = !artifact_protection
	if(user)
		to_chat(user, "<span class='notice'>Ochrona przed anomaliami: [artifact_protection ? "włączona" : "wyłączona"].</span>")
	playsound(src, 'sound/machines/twobeep.ogg', 30, TRUE)

/// Wywoływane przez komponent anti_artifact, gdy kombinezon zablokował artefakt
/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/proc/artifact_blocked(mob/user)
	if(!COOLDOWN_FINISHED(src, artifact_warning_cooldown))
		return
	COOLDOWN_START(src, artifact_warning_cooldown, 3 SECONDS)
	if(user)
		to_chat(user, "<span class='warning'>Wykryto anomalię. Kontakt zablokowany.</span>")
	playsound(src, 'sound/machines/triple_beep.ogg', 30, TRUE)

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Ochrona przed anomaliami jest [artifact_protection ? "włączona" : "wyłączona"]. Blokuje dotyk artefaktów i ich efekty wymierzone w noszącego, ale nie fale obszarowe.</span>"

/*
	HEV naukowca: słabszy pancerz, bez adrenaliny i bez radaru dopplerowskiego w hełmie
*/
/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/science
	name = "kombinezon HEV naukowca"
	desc = "Lżejsza wersja kombinezonu HEV dla pracowni ksenoarcheologii. Chroni przed dotykiem artefaktów, ale ma słabszy pancerz i nie ma automatycznego systemu medycznego."
	armor = list("melee" = 20, "bullet" = 5, "laser" = 5, "energy" = 10, "bomb" = 60, "bio" = 100, "rad" = 40, "fire" = 40, "acid" = 60, "stamina" = 20, "bleed" = 50)
	helmettype = /obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit/science

//Bez adrenaliny: odliczanie nigdy się nie kończy
/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/science/Initialize(mapload)
	. = ..()
	morphine_cooldown = INFINITY

/obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit/science
	name = "hełm kombinezonu HEV naukowca"
	desc = "Hełm lżejszego kombinezonu HEV. Ma wyświetlacz HUD dla naukowców, ale bez radaru dopplerowskiego."
	armor = list("melee" = 20, "bullet" = 5, "laser" = 5, "energy" = 10, "bomb" = 60, "bio" = 100, "rad" = 40, "fire" = 40, "acid" = 60, "stamina" = 20, "bleed" = 50)

/obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit/science/Initialize(mapload)
	. = ..()
	QDEL_NULL(bomb_radar)

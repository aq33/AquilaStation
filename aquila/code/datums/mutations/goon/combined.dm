// AQUILA - przepisy na zablokowane mutacje z Goonstation i CEV-Eris (konsola DNA łączy dwie aktywne mutacje)

/datum/generecipe/aq_photokinesis
	required = "/datum/mutation/glow; /datum/mutation/telekinesis"
	result = /datum/mutation/aq_photokinesis

/datum/generecipe/aq_erebokinesis
	required = "/datum/mutation/glow/anti; /datum/mutation/telekinesis"
	result = /datum/mutation/aq_erebokinesis

/datum/generecipe/aq_mass_emesis_acid
	required = "/datum/mutation/aq_mass_emesis; /datum/mutation/acidooze"
	result = /datum/mutation/aq_mass_emesis/acid

/datum/generecipe/aq_phazing
	required = "/datum/mutation/aq_melt; /datum/mutation/void"
	result = /datum/mutation/aq_phazing

/datum/generecipe/aq_plasma_metabolism
	required = "/datum/mutation/rock_eater; /datum/mutation/shock"
	result = /datum/mutation/aq_plasma_metabolism

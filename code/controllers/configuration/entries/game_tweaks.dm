//Maximum citation fine
/datum/config_entry/number/maxfine
	config_entry_value = 1000
	min_val = 0

//Brig timer limits and presets, in minutes
/datum/config_entry/number/brig_timer_max
	config_entry_value = 15
	min_val = 1

/datum/config_entry/number/brig_timer_preset_short
	config_entry_value = 2
	min_val = 1

/datum/config_entry/number/brig_timer_preset_med
	config_entry_value = 3
	min_val = 1

/datum/config_entry/number/brig_timer_preset_long
	config_entry_value = 5
	min_val = 1

// AQ EDIT START - Aquila economy, species payday toggle & CentCom persistent vault limits
/datum/config_entry/flag/species_payday_modifiers

/datum/config_entry/number/vault_max_credits
	config_entry_value = 50000
	min_val = 0

/datum/config_entry/number/vault_round_withdraw_limit
	config_entry_value = 3000
	min_val = 0

/datum/config_entry/number/centcom_starting_reserve
	config_entry_value = 10000000
	min_val = 100000
// AQ EDIT END

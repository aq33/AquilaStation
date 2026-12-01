// AQUILA - okresowa ocena i premie za faktyczną pracę działową zamiast biernego AFK

/// Czas następnego automatycznego przeglądu aktywności załogi (co ~45 sekund)
GLOBAL_VAR_INIT(aquila_next_job_tasks_time, 0)

/// Przyznaje premię zadaniową z zachowaniem limitu na cykl wypłaty oraz cooldownu
/proc/aquila_award_job_task(mob_or_account, task_key, reward, label = "Zadanie zawodowe")
	var/datum/bank_account/account
	if(istype(mob_or_account, /datum/bank_account))
		account = mob_or_account
	else if(ishuman(mob_or_account))
		var/mob/living/carbon/human/H = mob_or_account
		account = H.get_personal_bank_account()
	if(!istype(account) || !task_key || !isnum(reward) || reward <= 0)
		return 0
	if(aquila_is_dead_in_medical_records(account))
		return 0
	var/next_allowed = account.job_task_cooldowns[task_key] || 0
	if(world.time < next_allowed)
		return 0
	var/remaining_cap = MAX_JOB_TASK_BONUS - account.job_task_bonus_earned
	if(remaining_cap <= 0)
		return 0
	var/payout = min(FLOOR(reward, 1), remaining_cap)
	if(payout <= 0)
		return 0
	account.adjust_money(payout)
	account.job_task_bonus_earned += payout
	account.job_task_cooldowns[task_key] = world.time + JOB_TASK_COOLDOWN
	account.bank_card_talk("Premia za pracę ([label]): +[payout] kr.")
	return payout

/// Okresowa ocena aktywnej pracy ról (lekka pętla co ~45 s)
/proc/aquila_process_job_tasks_cycle()
	if(!SSeconomy || SSticker?.current_state < GAME_STATE_PLAYING)
		return 0
	if(world.time < GLOB.aquila_next_job_tasks_time)
		return 0
	GLOB.aquila_next_job_tasks_time = world.time + 45 SECONDS

	var/active_brig = aquila_count_active_brig_prisoners()
	var/rewarded = 0
	// Obszary Medbay już sprawdzone w tym cyklu: obszar => liczba rannych w nim ludzi
	var/list/injured_areas = list()

	for(var/datum/mind/player_mind as anything in SSticker.minds)
		var/mob/living/carbon/human/worker = player_mind.current
		if(!istype(worker) || !worker.client || worker.stat == DEAD)
			continue
		if(!worker.mind?.assigned_role)
			continue
		// Pomijamy postacie długo bezczynne (AFK / SSD)
		if(worker.client.inactivity > 3 MINUTES)
			continue
		var/datum/job/job = SSjob.GetJob(worker.mind.assigned_role)
		if(!job?.paycheck_department)
			continue
		var/area/loc_area = get_area(worker)
		if(!loc_area)
			continue

		switch(job.paycheck_department)
			if(ACCOUNT_SEC)
				if(active_brig > 0 && istype(loc_area, /area/security))
					if(aquila_award_job_task(worker, "sec_brig_duty", 20 * active_brig, "Nadzór nad brygiem ([active_brig])"))
						rewarded++
				else if(istype(loc_area, /area/security) || loc_area.outdoors)
					if(aquila_award_job_task(worker, "sec_patrol", 15, "Służba i patrol ochrony"))
						rewarded++
			if(ACCOUNT_MED)
				if(istype(loc_area, /area/medical))
					if(isnull(injured_areas[loc_area]))
						var/injured_count = 0
						for(var/mob/living/carbon/human/patient in loc_area)
							if(patient.health < patient.maxHealth * 0.9 || patient.stat != CONSCIOUS)
								injured_count++
						injured_areas[loc_area] = injured_count
					// Ranny medyk nie liczy się jako własny pacjent
					var/self_injured = (worker.health < worker.maxHealth * 0.9) ? 1 : 0
					if(injured_areas[loc_area] - self_injured > 0 && aquila_award_job_task(worker, "med_care", 25, "Opieka nad pacjentami w Medbay"))
						rewarded++
			if(ACCOUNT_ENG)
				if(istype(loc_area, /area/engineering) || istype(loc_area, /area/engine))
					if(aquila_award_job_task(worker, "eng_ops", 20, "Utrzymanie zasilania i maszynowni"))
						rewarded++
			if(ACCOUNT_CAR)
				if(istype(loc_area, /area/cargo))
					if(aquila_award_job_task(worker, "cargo_ops", 20, "Obsługa logistyki i zaopatrzenia"))
						rewarded++
			if(ACCOUNT_SCI)
				if(istype(loc_area, /area/science))
					if(aquila_award_job_task(worker, "sci_ops", 20, "Prace badawcze w dziale Nauki"))
						rewarded++
			if(ACCOUNT_SRV)
				if(istype(loc_area, /area/service) || istype(loc_area, /area/crew_quarters/bar) || istype(loc_area, /area/crew_quarters/kitchen))
					if(aquila_award_job_task(worker, "srv_ops", 15, "Obsługa załogi w dziale Usług"))
						rewarded++
			if(ACCOUNT_MUN)
				if(istype(loc_area, /area/nsv/weapons) || istype(loc_area, /area/security) || istype(loc_area, /area/cargo))
					if(aquila_award_job_task(worker, "mun_ops", 20, "Obsługa uzbrojenia okrętowego"))
						rewarded++

	return rewarded

/// Lekki timer co 45 sekund uruchamiany na starcie rundy, niezależnie od 5-minutowej wypłaty SSeconomy
/proc/aquila_start_job_tasks_timer()
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(aquila_job_tasks_timer_step)), 45 SECONDS)

/proc/aquila_job_tasks_timer_step()
	aquila_process_job_tasks_cycle()
	if(SSticker && SSticker.current_state < GAME_STATE_FINISHED)
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(aquila_job_tasks_timer_step)), 45 SECONDS)

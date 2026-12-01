// AQUILA - haki ekonomii w SSeconomy: giełda działów, loteria i premie zadaniowe oraz wymiana punktów bitrunningu

/datum/controller/subsystem/economy/Initialize(timeofday)
	. = ..()
	aquila_start_job_tasks_timer()
	aquila_jackpots_load()

/datum/controller/subsystem/economy/fire(resumed = 0)
	. = ..()
	aquila_process_department_stocks()
	aquila_process_lottery()

/// Kurs wymiany punktów bitrunningu na kredyty NT (1 pkt = 2 kr.)
#define AQUILA_BITRUNNING_POINT_VALUE 2

/// Wymienia punkty bitrunningu z konta na kredyty NT
/proc/aquila_exchange_bitrunning_points(datum/bank_account/account, points)
	if(!istype(account) || !isnum(points) || points != points || points <= 0)
		return 0
	points = FLOOR(points, 1)
	if(points <= 0 || account.bitrunning_points < points)
		return 0
	var/payout = points * AQUILA_BITRUNNING_POINT_VALUE
	account.bitrunning_points -= points
	account.adjust_money(payout)
	return payout

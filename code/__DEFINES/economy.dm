#define STARTING_PAYCHECKS 5

#define PAYCHECK_ASSISTANT 10
#define PAYCHECK_MINIMAL 10
#define PAYCHECK_EASY 15
#define PAYCHECK_MEDIUM 40
#define PAYCHECK_HARD 70
#define PAYCHECK_COMMAND 100
#define PAYCHECK_VIP 2000
/*	Note: The current intention for crazy amount of money to VIP is that they can be a rich shitter
		  or be targeted by antags for their money - oh, my, being rich isn't always good.
		  The first buff to their money was to 2,000 credits. Nerf is fine if you think it's necessary,
		  but if you decrease their payment too much, they'll be no longer interested.
		  I recommend to nerf their gimmick spawn chance instead. */


#define PAYCHECK_WELFARE 20 //NEETbucks

#define ACCOUNT_CIV "CIV"
#define ACCOUNT_CIV_NAME "Civil Budget"
#define ACCOUNT_ENG "ENG"
#define ACCOUNT_ENG_NAME "Engineering Budget"
#define ACCOUNT_SCI "SCI"
#define ACCOUNT_SCI_NAME "Scientific Budget"
#define ACCOUNT_MED "MED"
#define ACCOUNT_MED_NAME "Medical Budget"
#define ACCOUNT_SRV "SRV"
#define ACCOUNT_SRV_NAME "Service Budget"
#define ACCOUNT_CAR "CAR"
#define ACCOUNT_CAR_NAME "Cargo Budget"
#define ACCOUNT_SEC "SEC"
#define ACCOUNT_SEC_NAME "Defense Budget"
#define ACCOUNT_VIP "VIP"
#define ACCOUNT_VIP_NAME "Nanotrasen VIP Expense Account Budget"
#define ACCOUNT_MUN "MUN" //NSV13 Munitions Department
#define ACCOUNT_MUN_NAME "Munitions Budget" //NSV13 Munitions Department
#define ACCOUNT_SYN "SYN" //Nsv13 - Syndicate ship gets their own cargo budget!
#define ACCOUNT_SYN_NAME "Syndicate Defense Budget" //Nsv13 - Syndicate ship gets their own cargo budget!
// AQ EDIT START - closed-loop bank accounts, multi-currency, NFZ insurance, job tasks & ledger defines
#define ACCOUNT_CENTCOM "CENTCOM"
#define ACCOUNT_CENTCOM_NAME "Rezerwa Bankowa CentCom"
#define ACCOUNT_LOTTERY "LOTTERY"
#define ACCOUNT_LOTTERY_NAME "Pula Loterii Stacyjnej"

#define CURRENCY_NT "NT_CREDITS"
#define CURRENCY_SYNDICATE "SYNDICATE_TOKENS"
#define CURRENCY_EXCHANGE_FEE 0.05
#define CURRENCY_SYNDICATE_BASE_RATE 10

#define NFZ_INSURANCE_NONE "brak"
#define NFZ_INSURANCE_STANDARD "standard"
#define NFZ_INSURANCE_PREMIUM "premium"
#define NFZ_INSURANCE_STANDARD_COST 15
#define NFZ_INSURANCE_PREMIUM_COST 45
#define NFZ_PREMIUM_CRIT_COOLDOWN (90 SECONDS)

#define MAX_JOB_TASK_BONUS 300
#define JOB_TASK_COOLDOWN (20 SECONDS)
#define UNION_PAYDAY_BONUS_RATE 0.20
#define BRIG_PRISONER_SECURITY_BONUS 50
#define PAYDAY_DEAD_SKIP "DEAD_IN_RECORDS"

#define AQUILA_LEDGER_MAX_LOGS 250
// AQ EDIT END

#define NO_FREEBIES "commies go home"

/// How much mail the Economy SS will create per minute, regardless of firing time.
#define MAX_MAIL_PER_MINUTE 3
/// Probability of using letters of envelope sprites on all letters.
#define FULL_CRATE_LETTER_ODDS 70

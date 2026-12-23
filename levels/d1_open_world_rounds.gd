extends RefCounted
## Keeps the original three spawn schedules as templates, not exit gates.
## Round numbers are one-based. Later rounds reuse the third schedule.
static func schedule_index(round_no: int) -> int:
	return clampi(round_no, 1, 3) - 1

## Extra enemies in the round budget, not simultaneous active enemies.
static func extra_reinforcements(round_no: int) -> int:
	return clampi(round_no, 3, 27) - 3

## Exact integer ceil(HP * (1 + 2/25 per round past R10)). Saturate
## rather than wrap on unbounded wave numbers or very large modded HP.
@warning_ignore_start("integer_division")
static func health(base_hp:int, round_no:int)->int:
	if round_no<=10:return base_hp
	const LIMIT:=9223372036854775807
	var base:=maxi(base_hp,0)
	if base==0:return 1
	var extra:=round_no-10
	var partial:=2*(extra%25)
	var factor:=1+2*(extra/25)+partial/25
	if base>LIMIT/factor:return LIMIT
	var integral:=base*factor
	var frac:=partial%25
	var remainder:=(base/25)*frac+((base%25)*frac+24)/25
	return integral+mini(remainder,LIMIT-integral)
@warning_ignore_restore("integer_division")

## Input is a one-based ticket from the run RNG. Quotas belong to the director.
static func ammo_ticket(ticket:int)->bool:
	return ticket>=1 and ticket<=500

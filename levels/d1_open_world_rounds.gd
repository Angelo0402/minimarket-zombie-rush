extends RefCounted
## Keeps the original three spawn schedules as templates, not exit gates.
## Round numbers are one-based. Later rounds reuse the third schedule.
static func schedule_index(round_no: int) -> int:
	return clampi(round_no, 1, 3) - 1

## Extra enemies in the round budget, not simultaneous active enemies.
static func extra_reinforcements(round_no: int) -> int:
	return clampi(round_no, 3, 27) - 3

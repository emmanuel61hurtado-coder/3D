class_name RaceRewards
extends RefCounted
## Premios de carrera: victoria completa, participación reducida, nada si hay descalificación.

const PARTICIPATION_RATIO: float = 0.2


static func prize(config: RaceConfig, player: Racer, won: bool) -> int:
	if not player.is_valid():
		return 0
	return config.prize_money if won else roundi(config.prize_money * PARTICIPATION_RATIO)

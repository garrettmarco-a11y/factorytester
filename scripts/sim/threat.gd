class_name Threat
extends RefCounted
## A raid or a riot that has been announced, and the daily check for a new one.
## Spec: hub/specs/threats.md

enum Kind { GANG_RAID, BANDIT_RAID, RIOT }

var kind: Kind
## True for a large threat, false for a small one.
var is_large: bool
## Days until it strikes. Stays 0 once a riot has broken out.
var days_left: int
## 0 until a riot breaks out, then 1 on that day. Always 0 for a raid.
var riot_days: int = 0


## The daily check (rule H2): a new threat, or null if none forms. The order of
## the draws is fixed, and a failed first draw is the only one made. Active
## informants only lengthen the warning. They do not change the draws.
static func form(
	rng: RandomNumberGenerator,
	hungry: bool,
	informants_active: bool = false,
) -> Threat:
	var chance := Balance.THREAT_CHANCE_HUNGRY if hungry else Balance.THREAT_CHANCE
	if rng.randf() >= chance:
		return null

	var threat := Threat.new()
	var riot_share := Balance.RIOT_SHARE_HUNGRY if hungry else Balance.RIOT_SHARE
	if rng.randf() < riot_share:
		threat.kind = Kind.RIOT
	elif rng.randf() < Balance.GANG_SHARE:
		threat.kind = Kind.GANG_RAID
	else:
		threat.kind = Kind.BANDIT_RAID
	threat.is_large = rng.randf() < Balance.LARGE_SHARE
	threat.days_left = (
		Balance.WARNING_DAYS_LARGE if threat.is_large else Balance.WARNING_DAYS_SMALL
	)
	if informants_active:
		threat.days_left += Balance.INFORMANT_WARNING_DAYS
	return threat


## The size and the kind as the log writes them, such as "small riot".
func full_name() -> String:
	var kind_name := "riot"
	if kind == Kind.GANG_RAID:
		kind_name = "underhive gang raid"
	elif kind == Kind.BANDIT_RAID:
		kind_name = "outland bandit raid"
	return "%s %s" % ["large" if is_large else "small", kind_name]

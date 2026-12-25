class_name Balance
extends RefCounted
## The balance numbers of Stages B, C and D, for the owner to tune.
## Rules: hub/specs/resources.md, R7, for the economy, hub/specs/threats.md,
## "The balance numbers", for threats, and hub/specs/favours.md, "Balance", for
## informants and favours. No other script repeats one of these.

## Progress needed to finish Foundry Quota.
const QUOTA_PROGRESS := 15
## Materials paid each time Foundry Quota is finished.
const QUOTA_PAYOUT := 12
## Progress needed to finish Hydroponics Harvest.
const HARVEST_PROGRESS := 15
## Biologics paid each time Hydroponics Harvest is finished.
const HARVEST_PAYOUT := 12
## People in the city in a new game.
const POPULATION := 4000
## Biologics eaten each day by each 1,000 people.
const BIOLOGICS_PER_THOUSAND := 1
## Hungry days in a row that end the game.
const HUNGRY_DAYS_LIMIT := 3
## Days until the first tribute is due in a new game.
const FIRST_TRIBUTE_DAYS := 7
## Materials due at the first tribute.
const FIRST_TRIBUTE_AMOUNT := 30
## Days from a paid tribute to the next one.
const TRIBUTE_INTERVAL := 10
## Materials added to the amount due after each paid tribute that is not held.
const TRIBUTE_GROWTH := 10
## Chance that a threat forms on a day with a full meal.
const THREAT_CHANCE := 0.08
## Chance that a threat forms on a hungry day.
const THREAT_CHANCE_HUNGRY := 0.24
## Share of new threats that are riots, on a day with a full meal.
const RIOT_SHARE := 0.5
## Share of new threats that are riots, on a hungry day.
const RIOT_SHARE_HUNGRY := 0.75
## Share of raids that are gang raids. The rest are bandit raids.
const GANG_SHARE := 0.5
## Share of threats that are large. The rest are small.
const LARGE_SHARE := 0.3
## Days from the announcement of a small threat until it strikes, without
## informants.
const WARNING_DAYS_SMALL := 3
## Days from the announcement of a large threat until it strikes, without
## informants.
const WARNING_DAYS_LARGE := 4
## Progress needed to stop a small threat.
const RESPONSE_PROGRESS_SMALL := 12
## Progress needed to stop a large threat.
const RESPONSE_PROGRESS_LARGE := 24
## The most a small raid takes.
const RAID_LOSS_SMALL := 15
## The most a large raid takes.
const RAID_LOSS_LARGE := 30
## Share of riot days that destroy food. The three riot shares must add up to 1.
const RIOT_FOOD_SHARE := 0.5
## Share of riot days that freeze work.
const RIOT_FREEZE_SHARE := 0.35
## Share of riot days that injure a subordinate.
const RIOT_INJURY_SHARE := 0.15
## Biologics a small riot destroys if its first day destroys food.
const RIOT_FOOD_SMALL := 6
## Biologics a large riot destroys if its first day destroys food.
const RIOT_FOOD_LARGE := 10
## Biologics added to that for each earlier day of the riot.
const RIOT_FOOD_GROWTH := 2
## Days of paying work lost to one freeze.
const FREEZE_DAYS := 1
## Days an injured subordinate cannot be assigned.
const INJURY_DAYS := 3
## Progress needed to finish Informant Network.
const INFORMANT_PROGRESS := 10
## Days informants are active, counting the day the task is finished.
const INFORMANT_DAYS := 15
## Days added to the warning of a threat that forms while informants are active.
const INFORMANT_WARNING_DAYS := 3
## Progress needed to finish Court the Garrison.
const GARRISON_PROGRESS := 15
## Progress a soldiers' favour adds to the response task.
const GARRISON_RESPONSE := 12
## Progress needed to finish Court the Noble Houses the first time.
const NOBLES_PROGRESS := 20
## Progress added to that each time it is finished.
const NOBLES_PROGRESS_GROWTH := 10
## The most favours of one faction that can be banked.
const FAVOUR_LIMIT := 2
## Days a delay adds to the tribute countdown.
const TRIBUTE_DELAY_DAYS := 5

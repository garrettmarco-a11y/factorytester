class_name Balance
extends RefCounted
## The Stage B balance numbers, for the owner to tune.
## Rules: hub/specs/resources.md, R7. No other script repeats one of these.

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
## Materials added to the amount due after each paid tribute.
const TRIBUTE_GROWTH := 10

# Lake knock-off

_Status: first playable ([Issue #78](https://github.com/aatrostle/deck-game/issues/78)), not yet played on a Steam Deck. The owner approved the issue's proposed rules for this first version on 2027-01-01. Values are untested first guesses in `data/knock_off.tres`._

## Approved rules

- Last player standing wins the round; best of three.
- No free flying: jetpacks only hover low and dash.
- Stronger knockback than in the ring race.
- The ground starts shrinking after about 30 seconds, until there is a winner.
- Short rounds and quick rematches.
- 2-4 players.
- The lower lake if it works, otherwise the upper. (The lower lake is used.)
- Ground breaks off from the edges inward, with a visible warning before each piece drops.
- If the last players fall together, they tie.

## How the first version reads these rules

Choices made while implementing. They are not owner decisions.

- "Hover low" means the pack keeps you on the ground: rise and sink do nothing. Off the ground you fall, except during a dash, which holds your height for 0.2 s.
- A dash pushes the rival the way the dash is going. Two players dashing into each other are both knocked back.
- A "GROUND WARNING" banner shows at the bottom of each view while pieces flash, adding "MOVE!" for a player standing on one.
- The ground is square pieces of 3 m, 12 m radius. Each flashes and shakes for 1.5 s, then drops. The last one drops about 60 s into the round.
- "Fall together" means within 0.5 s. Each tied player gets the round.
- A match is at most three rounds and ends early at two wins. Equal wins share a place.
- Match points by place: 50, 35, 20, 10.

# Toxic or Tasty (working title)

- **Pitch:** A rare mushroom just grew. Everyone runs. Then someone has to decide if it's safe to eat.
- **Players do this over and over:** hear the announcement, find the mushroom, read its signs, then eat it, sell it or brew it.
- **Reason to come back:** permanent stats, better equipment and potions other players want.
- **First five minutes:** find a common mushroom near the camp, learn one warning sign, make the first choice, and buy a bigger basket.
- **For sale:** one game pass, Big Basket, suggested price 99 Robux: 5 more basket slots, for good.
- **Leave out for now:** trading potions for coins, a collection book, pets, weather, more maps, more passes.

## The choice

| Action | Mushroom was valuable                  | Mushroom was poisonous              |
| ------ | -------------------------------------- | ----------------------------------- |
| Eat    | Permanent points in one stat           | Poisoned: every stat drops          |
| Sell   | Coins                                  | Nothing: the merchant throws it out |
| Brew   | Nothing: it boils down to plain soup   | One potion                          |

The mushroom is used up either way, so no action is a free test.

## Telling them apart

- Every mushroom has four signs: cap, spots, gills and smell. Each has three looks.
- Three of those looks are warnings. **Two or more warnings means poisonous.** One warning is still safe.
- The warnings change every 15 minutes, for the whole server. A wiki can't solve it, but players who share what they learned can.
- A lens marks one or more warnings for you.
- About 4 in 10 mushrooms are poisonous, at every rarity.

The server never sends "poisonous" to a player's device, because a cheater could read it there.

## Stats

Speed, jump and nose (how far away you can sense a mushroom). Each goes from 0 to 100.

## Poison and potions

- Poison lowers all three stats, by 10 points for a common mushroom and up to 50 for a mythic one. A second poisoning keeps the worse of the two.
- A potion raises one stat for 3 minutes. Anyone can drink it.
- A potion also weakens poison, **only when another player brewed it**.
- Poison wears off by itself after 10 minutes of playing. Without this, someone alone on a server would stay poisoned.

## Safe for Roblox's rules

Roblox bans recreational drugs and showing people intoxicated. So: made-up mushrooms only, no real species. Poison means slow, low jumps and a green face. No wobbling screen, bright swirling colours or dizziness, and never the words "shroom", "trip" or "high". Potions are fantasy drinks, never alcohol or medicine.

## Map

Everything goes in `Workspace.Map`:

```
Camp/        spawn, Merchant, Cauldron, Shop
Zones/       MossyHollow, OldMill, FoggyMarsh, PineRidge, StoneArch
  <Zone>/
    Spots/   at least 8 small parts, where a mushroom can grow
```

An announcement names the rarity and the zone, never the exact spot.

## To do

- [x] Rules and tests
- [ ] Server: spawning, announcements, picking, saving, merchant, cauldron, shop, giving potions
- [ ] Screen: announcement, basket with signs, action buttons, stats and poison
- [ ] Map and mushroom models in Studio
- [ ] Playtest with two players, for the potion cure

## Place

- Place ID: not published
- Big Basket pass ID: not created

# Toxic or Tasty

- **Pitch:** A rare mushroom just grew. Everyone runs. Then someone has to decide if it's safe to eat.
- **Players do this over and over:** hear the announcement, find the mushroom, read its signs, then eat it, sell it or brew it.
- **Reason to come back:** permanent stats, role levels, better equipment and potions other players want.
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

Everyone senses mushrooms within 40 studs, plus 1 stud for each nose point. Poison can cut that to 10 studs, never to nothing.

## Roles

| Role    | Earned by                       | Levels up with           |
| ------- | ------------------------------- | ------------------------ |
| Witch   | Brewing your first potion       | Potions brewed           |
| Forager | Eating your first valuable find | Valuable mushrooms eaten |

- The first role you earn is active right away. Once you have both, you can switch at any time and lose nothing.
- Both counts keep growing, whichever role is active.
- There are 10 levels, at 1, 10, 30, 75, 150, 300, 500, 750, 1,000 and 1,500.
- Mistakes don't count: eating a poisonous mushroom or brewing plain soup adds nothing.
- **Witch perk:** potions brewed as a witch last 10% longer for each level, up to 6 minutes at level 10. The time is set when the potion is brewed and stays with it when it's given away.
- **Forager perk:** foragers sense mushrooms 10% farther for each level, up to twice as far at level 10.
- Only the active role's perk works.
- The active role and its level show above the player's head, such as "Witch 3".

## Poison and potions

- Poison lowers all three stats, by 10 points for a common mushroom and up to 50 for a mythic one. A second poisoning keeps the worse of the two.
- A potion raises one stat for 3 minutes, or longer when a witch brewed it. Anyone can drink it.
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
- [ ] Server: spawning, announcements, picking, saving, merchant, cauldron, shop, giving potions, switching roles
- [ ] Screen: announcement, basket with signs, action buttons, stats, poison and roles
- [ ] Map and mushroom models in Studio
- [ ] Playtest with two players, for the potion cure

## Place

- Place ID: not published
- Big Basket pass ID: not created

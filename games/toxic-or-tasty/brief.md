# Toxic or Tasty

- **Pitch:** A rare mushroom just grew. Everyone runs. Then someone has to decide if it's safe to eat, or plant it at home and see who wakes up.
- **Players do this over and over:** hear the announcement, find the mushroom, read its signs, then eat it, plant it, sell it or brew it.
- **Reason to come back:** a garden that fills up, far zones to open, permanent stats, better equipment and potions other players want.
- **The goal:** become Keeper of the Forest, the last rank, by finishing every achievement.
- **First five minutes:** plant the first mushroom, watch it wake up, buy a new bed with its coins, learn one warning sign and make the first choice.
- **For sale:** the Big Basket pass (5 more slots for good, suggested 99 Robux), three market potions (+30 to one stat for 5 minutes, suggested 15 Robux each) and ride wheel spins (suggested 39 Robux each).
- **Leave out for now:** pets, weather, more maps, more passes.

## The choice

| Action | Mushroom was valuable                  | Mushroom was poisonous              |
| ------ | -------------------------------------- | ----------------------------------- |
| Eat    | Permanent points in one stat           | Poisoned: every stat drops          |
| Plant  | A Capling that earns coins in your garden | A Stinker: takes up a bed, earns nothing |
| Sell   | Coins                                  | Nothing: the merchant throws it out |
| Brew   | Nothing: it boils down to plain soup   | One potion with a fight stat        |

The mushroom is used up either way, so no action is a free test. Eating works anywhere, planting and brewing in your own garden, and selling near the merchant. Brewing also needs a cauldron.

## The careful pull

- Picking starts a short timing game: a marker slides along a bar, and you stop it with E, X on a gamepad, or a tap.
- Stopping it in the yellow zone is a careful pull. It gives one true clue about one of the mushroom's signs, such as "Watch out for mushrooms with dark gills".
- A miss still gets you the mushroom, just no clue. Rarer ones have a faster marker and a smaller zone.
- Clues colour the signs in the basket and are listed on the Signs page until the warnings change.
- Nobody else can pick the mushroom during a pull. Walking away puts it back.

## First steps

- A new player starts in their garden and sees only a line with a pointer: "Pick it!", "Plant it!", "Wait...", "Step on the coins!", "Step here!". The item bar, small map and announcements stay hidden until then.
- The first mushroom is never poisonous, needs no careful pull and wakes up in 10 seconds with 25 coins. That pays for the first new bed.
- After that the whole screen shows up, and the guide covers reading the signs and deciding with the next mushroom. All of it can be skipped.
- Until the guide is done, poison is never worse than 10 points.

## The garden

- Every player gets one of 8 gardens around camp, with 4 beds. The server size is 8 in `default.project.json`. A ninth player can still play, but has no garden.
- A planted mushroom sprouts, then wakes up. A good one is a Capling that hops, looks at you and earns coins. A poisonous one is a Stinker. Nothing about a sprout tells which it will be.
- Coins wait in the basket at the front. Stepping on it collects them. It stops filling after 15 minutes of income.
- Sprouts keep growing while the player is away. Coins don't.

| Rarity    | Coins a minute | Sprouts in |
| --------- | -------------- | ---------- |
| Common    | 2              | 30 sec     |
| Uncommon  | 4              | 1 min      |
| Rare      | 10             | 2 min      |
| Epic      | 25             | 4 min      |
| Legendary | 80             | 7 min      |
| Mythic    | 300            | 10 min     |

- Standing on a pad for a moment buys the next step. A green pad means there are enough coins.

| Pad            | Steps                                                         | Prices                                        |
| -------------- | ------------------------------------------------------------- | --------------------------------------------- |
| New bed        | 8 more beds, 12 in total                                      | 25, 75, 200, 500, 1,200, 3,000, 8,000, 20,000 |
| Faster sprouts | 20%, 40%, then 60% less time                                  | 100, 800, 6,000                               |
| Decoration     | fence, flowers, lanterns, giant mushrooms, crystals. Only looks | 60, 150, 400, 1,500, 5,000                    |

- "Take out" on a grown one starts a fight for it (see Fights). Visitors can water sprouts and start the music box. They can't brew, use your pads, take coins, plant or take anyone out.
- Players wake up in their garden after dying.

## Playing together

| Together          | What happens                                                                                     |
| ----------------- | ------------------------------------------------------------------------------------------------ |
| Water a sprout    | It wakes up sooner. Everyone can do it once for each sprout, in any garden                       |
| Help a neighbor   | The visitor gets two minutes of what it will earn. The owner sees who helped                     |
| Start a dance     | Anyone presses the Music Box. For 18 seconds every Capling dances, and players in the garden join in |
| Trade potions     | Sell or give them. Only another player's potion cures poison                                     |
| Race              | Everyone who can go there hears where a mushroom grew                                            |

A visitor gets the same coins for a poisonous sprout, so helping never gives it away.

## The shop

| Shelf          | Item         | What it does                          | Prices             |
| -------------- | ------------ | ------------------------------------- | ------------------ |
| For the forest | Basket       | 3, 5, 8, then 12 slots                | 60, 600, 3,000     |
| For the forest | Gloves       | Yellow zone 25%, 50%, then 80% wider  | 200, 1,500, 8,000  |
| For the forest | Boots        | 2, 4, then 6 faster                   | 150, 900, 4,500    |
| For the forest | Lens         | Marks 1, then 2 warning signs         | 400, 12,000        |
| For gardens    | Cauldron     | Brews poisonous mushrooms, only for its owner | 150        |
| For gardens    | Watering Can | 10%, 20%, 35%, then 50% less to wait. The first is free | 100, 900, 5,000 |
| For gardens    | Music Box    | Makes the garden dance                | 500                |

Each item shows what it does now and what the next level gives. Prices are in `src/shared/Equipment.luau`.

- Numbers are in `src/shared/Garden.luau` and `Rarities.luau`, places in `Plot.luau`, and the look in `src/server/Gardens.luau`.
- To try upgrades in Studio, run this in the client's command bar while playing: `game.ReplicatedStorage.Remotes.Act:FireServer("testCoins")`. It also sets every stat to 50.

## The basket

- Carried mushrooms are saved with the player and come back in any server. They keep their signs and stay good or poisonous.
- Leaving in the middle of a brew gives the mushroom back.
- Every server has its own warnings, so a mushroom from before teaches nothing about today's. A lens still marks its signs.

## Telling them apart

- Every mushroom has four signs: cap, spots, gills and smell. Each has three looks.
- Three of those looks are warnings. **Two or more warnings means poisonous.** One warning is still safe.
- The warnings change every 15 minutes, for the whole server. A wiki can't solve it, but players who share what they learned can.
- A lens marks one or more warnings for you.
- About 4 in 10 mushrooms are poisonous, at every rarity.

The server never sends "poisonous" to a player's device, because a cheater could read it there.

## The 200 kinds

- 20 colours times 10 patterns, each with its own name, such as "Ember Crown" or "Frost Lantern". The list is in `src/shared/Kinds.luau`.
- A kind sets the rarity, the stat you gain by eating it and the stat its potion raises. Those two are always different.
- **A kind never tells you if a mushroom is poisonous.** Only the four signs do.
- The notebook adds a kind when you pick it. Eating a good one shows its eating stat, brewing a poisonous one shows its potion, so you need both to see both.
- Basket and notebook pictures are small 3D views of the real model, so nothing has to be uploaded.

## Achievements

- 42 of them, listed in `src/shared/Awards.luau` with what they need and the coins they pay once. They cover picking, eating, brewing, trading, rides, portals and the quiz.
- Six ranks, from Newcomer to Keeper of the Forest, depend on how many are finished. The rank shows above the player's head.
- Progress is worked out from the save where it can be, so old saves get what they already earned. The rest is counted from now on in `tallies`.
- Every one can be reached without Robux.

## Stats

Speed, jump and nose (how far away you can sense a mushroom). Each goes from 0 to 100.

Everyone senses mushrooms within 40 studs, plus 1 stud for each nose point. Poison can cut that to 10 studs, never to nothing.

## Fights

- Grown mushrooms like their bed. Taking one out starts a fight, one on one, in your own garden. Picking in the forest never does.
- **Win:** the mushroom goes in your basket, to eat, sell, brew or plant again. **Lose:** it stays in its bed and keeps earning. Nothing is lost.
- Bonk it with E, X on a gamepad, or the big button. It leans back before each stomp and a red ring shows where it lands: step out in time and it misses.
- Running more than 40 studs away or taking longer than 90 seconds counts as losing.
- A Stinker is still poisonous after a fight, so it always brews a potion. That makes a wrong guess useful.

| Rarity    | Health | Stomp | Rest between stomps |
| --------- | ------ | ----- | ------------------- |
| Common    | 20     | 5     | 2 sec               |
| Uncommon  | 45     | 9     | 1.9 sec             |
| Rare      | 90     | 14    | 1.8 sec             |
| Epic      | 170    | 20    | 1.6 sec             |
| Legendary | 320    | 28    | 1.5 sec             |
| Mythic    | 600    | 38    | 1.3 sec             |
| Secret    | 900    | 45    | 1.2 sec             |

**Only potions raise the fight stats**, for good, up to 100 each:

| Stat    | At 0          | At 100                   |
| ------- | ------------- | ------------------------ |
| Attack  | 10 for a bonk | 60 for a bonk            |
| Defense | full stomps   | two thirds of a stomp less |
| Health  | 100           | 300                      |

- Someone without potions beats a Rare without dodging, but not a Legendary.
- The numbers are in `src/shared/Fight.luau`. For strong stats in Studio: `game.ReplicatedStorage.Remotes.Act:FireServer("testFight")`.

## Far zones

Seven zones are closed behind a hedge. Opening one takes a stat first, then coins once. It stays open for good, also when the stat drops, and the stat isn't used up.

| Zone            | Stat      | Coins  |
| --------------- | --------- | ------ |
| Giant Grove     | 5 jump    | 300    |
| Lily Lake       | 8 speed   | 800    |
| Heather Moor    | 12 nose   | 2,000  |
| Cloudcap Climb  | 18 jump   | 5,000  |
| Crystal Caves   | 25 speed  | 12,000 |
| Root Cellar     | 32 nose   | 25,000 |
| Redwood Heights | 40 jump   | 60,000 |

- Thimble Dell, Old Mill, Foggy Marsh, Owl Hill and Stone Arch are always open.
- Only permanent points count. A potion doesn't help and poison doesn't hurt.
- The hedge is only on the screen of players who haven't opened it. The server puts anyone who gets past it back outside, and refuses their picks.
- The next gate is always shown under the coins, and closed zones say so on the map.
- The list is in `src/shared/Zones.luau`. `tests/Zones.test.luau` checks that every mushroom of a zone is behind its hedge.

## The secret mushroom

- The Moonlit Whisper grows 8 minutes after a server starts, then every 20 to 35 minutes, and stays for 10. It grows only in zones that someone on the server can enter.
- A big banner tells everyone that it's hiding, but never where. It is small, has no light and no smell, and its prompt shows no name.
- It is always good: 25,000 coins at the merchant, +40 nose, or a Capling that earns 600 a minute.
- Everyone hears who found it, or that nobody did.
- To try it in Studio: `game.ReplicatedStorage.Remotes.Act:FireServer("testSecret")`.

## Controls and items

Basket, Potions, Rides, Quiz and Book are items in a bar at the bottom. The book has the mushrooms, signs and awards. Choosing one puts it in the hand, where others can see it, and opens its page. Closing the page puts it away.

| Action            | Keyboard                        | Phone                  | Controller            |
| ----------------- | ------------------------------- | ---------------------- | --------------------- |
| Choose an item    | 1 to 5, or click it             | Tap it                 | not yet               |
| Open the full map | M, or click the small map        | Tap the small map      | not yet               |
| Pick, spin, buy   | E                               | Tap the prompt         | X                     |
| Steer a ride      | WASD                            | Thumbstick             | Left stick            |
| Broom up and down | Space and Left Shift            | Up and Down buttons    | A and B               |

- Coins, income, stats and the next gate are always on the left side. "Go home" under them takes you to your garden, every 15 seconds at most.
- The camera zooms out to 40 studs at most (`CameraMaxZoomDistance` in `default.project.json`).
- Basket, Potions, Rides and the book have a search box and filters (`src/client/FindBar.luau`). Search looks at names, rarities and stats. An effect that isn't known yet can't be searched, so it gives nothing away.
- A broom stops a little above the ground, hills included. The rider holds the front end of the handle while it moves.
- Roblox's mouse lock also uses Left Shift, so it is turned off in `default.project.json`.
- `src/client/Riders.luau` moves a ride and its rider with the same numbers, so they can't drift apart.

## Map screen

- A small map in the top right corner follows the player. North is up, and the red arrow shows where they face.
- The full map shows camp, the trails and all 12 zones, each marked as on the ground, up high or underground.
- Inside a portal the small map is hidden, because those worlds aren't on it.
- **It never shows mushrooms or portals.** Finding them is the game.
- It is drawn from `src/shared/Atlas.luau`, because the forest streams in and a player's device doesn't have all of it. When a zone or trail moves in Studio, change it there too.
- Portal worlds aren't on it.

## Rides

- Brooms fly, with a capped speed and height. Boars are faster, stay on the ground and smell mushrooms farther away.
- Every ride comes from the Ride Wheel in the middle of camp. A spin wins a chest, and the chest opens with one ride.

| Chest   | Chance  | Rides inside | Extra stats while riding                    | Coins for a repeat |
| ------- | ------- | ------------ | ------------------------------------------- | ------------------ |
| Wooden  | 60%     | 4            | none                                        | 100                |
| Mossy   | 25%     | 5            | none                                        | 250                |
| Silver  | 10.9%   | 6            | +1 basket                                   | 800                |
| Golden  | 3.5%    | 7            | +2 basket, +10% coins                       | 3,000              |
| Crystal | 0.55%   | 8            | +3 basket, +20% coins, 15% weaker poison    | 15,000             |
| Starlit | 0.0499% | 9            | +4 basket, +30% coins, 30% weaker poison    | 100,000            |
| Mythic  | 0.0001% | 10           | +5 basket, +40% coins, 45% weaker poison    | 1,000,000          |

- Every ride also has a rarity and its own chance inside its chest. Speed, and height or smell, grow with each chest.
- A ride that isn't won yet shows only its silhouette, rarity and exact chance. Its name and colours appear when it is won.
- **Spinning** works like opening a case: a strip of chests slides past a marker, then a strip of the rides inside. The passing cards are drawn with the real odds, so the strip never fakes a near miss.
- You can only spin at the wheel. Everyone can spin at once, and the wheel in camp shows the first player's spin. The prize is saved before anything moves, so leaving halfway loses nothing.
- A spin is free for passing the daily quiz, or costs Robux.
- Chests, names, colours and odds are in `src/shared/Chests.luau`, stats in `src/shared/Rides.luau`, and shapes in `src/shared/RideParts.luau`. A test checks that the real odds match the ones on screen.
- **Rules from Roblox:** the odds are shown above the buy button. Players in countries that ban paid random items can't buy spins, but still get free ones.

## Market potions

Ready-made potions for Robux in the shop. They have no brewer, so they can't cure poison, and they can't be sold or given away. That keeps other players' potions worth buying.

## Leaderboards

A stand behind the spawn shows the top 8 gardens (coins a minute), brewers (potions brewed) and collectors (kinds found). It updates every 90 seconds.

## Cloudcap Climb

Four giant mushrooms, each taller than the last, with a course of smaller caps between them. Mushrooms grow on all four, so every one is worth reaching. Jump the caps, fly, or mix both.

| Landing | Height   | Jump stat that is enough | Brooms that reach it                       |
| ------- | -------- | ------------------------ | ------------------------------------------ |
| 1       | 25 studs | 0                        | all                                        |
| 2       | 46 studs | 25                       | Silver chest and up                        |
| 3       | 66 studs | 50                       | Gilded Gale (Golden), Crystal chest and up |
| 4       | 90 studs | 80                       | the three highest Mythic ones              |

- A jump potion counts. Falling never hurts, but the climb starts again from below.
- A broom stops at its height limit, also when caps are under it.
- `tests/Climb.test.luau` reads the real map and checks every jump and every broom height. Run it after moving a cap.
- Caps must stay 3 studs thick. Roblox lets characters climb over the edge of thinner ones.

## Holiday portals

- On the days in `src/shared/Holidays.luau`, a portal opens 10 minutes after the server starts, then every 30 minutes.
- The worlds are far outside the forest and only load for the player inside, mushrooms included. Nobody can see them from the top of Cloudcap Climb, and no portal opens near it.
- Everyone hears that something strange has opened, but not where. It never glows, and it looks like something ordinary: a tree with a small door that matches the trees around it, an old well, a hollow log, a burrow, or a crack in a cave wall.
- One player can step through. They get 10 minutes alone in one of three worlds, with about 20 mushrooms growing and 12 more basket slots. An old well next to the start takes them back sooner.
- Portals nobody finds stay, up to 10 at once. They disappear when the holiday ends.

## Daily mushroom quiz

- Every day at 12:00 UTC (8 PM in Manila, 7 or 8 AM in New York), on every server at once. The doors open 5 minutes before, with a message then and one minute before the start.
- Anyone can join with the Quiz item, also after it started. Questions they missed count as wrong. Players can hide the quiz and come back.
- 20 questions, 15 seconds each, with four answers. A question closes early once everyone has answered. Then the right answer and a fun fact show for 5 seconds.
- **10 of the 20 right is a pass**, and everyone who passes gets a free spin on the ride wheel.
- Most right answers also wins 500 coins, with at least a pass. On a tie, everyone in first place gets the whole prize, so a slow connection never costs a win.
- Everyone else gets 10 coins for each right answer. Never Robux.
- One prize per player per UTC day, saved in the profile, so changing servers can't pay twice. Winners are per server. Leaving before the end gives nothing.
- 8 questions are about photos and 12 are text. Each day takes the next ones in the bank, so none comes back the next day. Until a photo has an ID, its question describes the mushroom instead.
- The questions are in `src/server/QuizBank.luau` and their sources in `docs/quiz-sources.md`.
- To try it in Studio, run this in the client's command bar while playing: `game.ReplicatedStorage.Remotes.Act:FireServer("testQuiz")`. It opens the doors for 15 seconds.

## Brewing

Brewing plays a row of timing bars, like the careful pull. Each hit in the yellow zone makes the potion stronger: half the normal strength without a hit, one and a half times with all of them.

| Rarity    | Bars | Crossing | Adds for good |
| --------- | ---- | -------- | ------------- |
| Common    | 2    | 1.5 sec  | +1 to +3      |
| Uncommon  | 3    | 1.4 sec  | +2 to +5      |
| Rare      | 4    | 1.25 sec | +2 to +6      |
| Epic      | 5    | 1.1 sec  | +3 to +9      |
| Legendary | 6    | 1 sec    | +4 to +12     |
| Mythic    | 7    | 0.9 sec  | +5 to +15     |
| Secret    | 8    | 0.8 sec  | +5 to +15     |

- Every rarity always has the same bars, so players can learn them. They are in `src/shared/Brew.luau`.
- The mushroom goes in when the first bar starts. Whether it was poisonous only shows at the end, also for soup.
- A bar that isn't stopped within 6 seconds is a miss.

## Poison and potions

- Poison lowers all three stats, by 10 points for a common mushroom and up to 50 for a mythic one.
- **A second poisonous mushroom while poisoned kills you.** You wake up healthy in your garden, which also ends a portal trip, but a tenth of each stat is gone for good, and at least 1 point of any stat you have. Good mushrooms raise the stats again.
- The basket warns about it in red. In the tutorial it can't happen: the worse of the two poisons stays instead.
- The brewer sees which mushroom a potion came from. Nobody else does, so a recipe is theirs to share. Potions from before this have no recipe.
- A brewed potion adds to attack, defense or health for good. Anyone can drink it.
- Market potions are different: they raise speed, jump or nose for 5 minutes, one at a time. Fight stats are never sold for Robux.
- A potion also weakens poison, **only when another player brewed it**.
- Poison wears off by itself after 10 minutes of playing. Without this, someone alone on a server would stay poisoned.

## Looks

A cozy storybook: soft rounded shapes, warm afternoon light, waving grass.

- **One rule for new assets:** everything that is built is a smooth shape from `Designs.luau`. Only the ground and the cave stone have a texture. No photo materials such as Cobblestone, Fabric or WoodPlanks.
- **Models are made from numbers.** `src/shared/Shapes.luau` spins, puffs and bends outlines into 3D shapes, and `src/shared/Designs.luau` lists each design: trees, mushroom caps, the cauldron, awnings and so on. Change a number there to change the shape everywhere. A test keeps each one under 3,000 triangles.
- When a server starts, it builds each design once and sends it to every player. Nothing is uploaded.
- `src/server/Scenery.luau` then dresses the simple map: real terrain with low hills, water, new trees, lanterns. The map in Studio still looks simple, because this happens when the game runs.
- **Published games need "Allow Mesh / Image APIs"** in Experience Settings, under Security. Without it the game still works, with the old simple shapes.

- **Panels, buttons and messages match the camp:** plank boards, mossy cards, wood-grain buttons and a small mushroom on the corner. `src/shared/Paint.luau` paints them from numbers and `Ui.skin` lays them on. They need the same setting as the models. Without it they are plain colours.
- The "press E" prompts are wooden signs too (`src/client/Prompts.luau`). It restyles every `ProximityPrompt`, so new ones need nothing extra.

## Animations

- Eating closes the basket. The character lifts that same mushroom, takes three bites, and holds their stomach if it was poisonous (`src/client/Meals.luau`).
- Characters bend to pull, cheer, munch, drink, stir and hold their stomach (`src/client/Poses.luau`). They move the joints directly, so they fit every avatar and need no uploads.
- Mushrooms pop out of the ground, trees sway, the windmill turns, boars trot, and butterflies and pollen drift past (`src/client/Motion.luau`).

## Sounds

They are listed in `src/client/Sounds.luau`: Roblox's own tick sound played as short tunes, and clips from Pro Sound Effects, the library Roblox gives creators for free. Other uploads are avoided because they may belong to someone else.

`audio/dance.py` makes `caplings-dance.mp3`, the tune of the Music Box, with my own melody. Until it is uploaded and its ID is in `src/client/Sounds.luau`, the tick sound plays the same melody.

`audio/jingle.py` makes `a-or-b-jingle.mp3` (22 seconds, with voices) and `quiz-loop.mp3` (16 seconds, music only). The words and the tune are original, so no permission is needed. Change them at the top of the file and run it again.

## Selling potions

- Set a price in coins on any potion you carry, from 1 to 100,000.
- Other players within 9 studs press E on you to see what's for sale, and can buy while within 14 studs.
- The server checks the distance, the coins, the price the buyer saw and the room in their bag.
- You can also give a potion away for free.

## Safe for Roblox's rules

Roblox bans recreational drugs and showing people intoxicated. So: only made-up mushrooms grow in the game. The quiz is the one place with real species. It asks about names, looks, habitats and fun facts, never whether one can be eaten, and always shows "Never pick or eat a wild mushroom". Species linked to drugs, such as the fly agaric, are left out. Poison means slow, low jumps and a green "Poisoned" tag. No wobbling screen, bright swirling colours or dizziness, and never the words "shroom", "trip" or "high". Potions are fantasy drinks, never alcohol or medicine.

## Map

The forest is 1,560 studs across. Crossing it takes about 1 minute 40 seconds on foot and 30 to 50 seconds on a ride.

- **Near camp:** Thimble Dell, Old Mill, Foggy Marsh, Owl Hill, Stone Arch. New players find mushrooms here within seconds.
- **Farther out:** Cloudcap Climb, Giant Grove, Heather Moor, Lily Lake, Redwood Heights, Crystal Caves, Root Cellar.
- **In trees:** shelves on the giant trees hold mushrooms. In Giant Grove the shelves up to 20 studs can be climbed by jumping. Higher ones, and all of Redwood Heights, need a broom, and the top ones a broom from a better chest.
- **Underground:** Crystal Caves and Root Cellar are caves 44 studs down, reached by a ramp. `src/server/Scenery.luau` carves their walls from terrain when the game starts, and leaves room around every mushroom and portal spot. Crystal Caves has glowing crystals and stone teeth; Root Cellar has twisted roots, barrels, jars and lanterns.
- Up to 30 mushrooms grow at once, a new one every 10 seconds. Each stays for 5 minutes. With few zones open it is 4 for each zone.
- **They only grow in zones that someone on the server can enter**, and only players who can enter hear about them. A zone has 3 waiting when its gate opens.

Everything goes in `Workspace.Map`:

```
Camp/          Spawn, Merchant, Shop, Leaderboards
Ground/  Landmarks/  Trees/  FarTrees/  Undergrowth/  FarUndergrowth/
Gardens/       Plot1 to Plot8, flat parts that mark each garden, turned toward camp
PortalSpots/   small parts where a portal can open
Worlds/        the three portal worlds, copied for each trip
Zones/
  <Zone>/
    Spots/     small parts where a mushroom can grow
```

A spot's `Place` attribute is `tree`, `high` or `cave`; without one it's open ground. An announcement names the rarity, the zone and whether to look up or down, never the exact spot. The map streams in around each player, so phones don't load all of it.

## To do

- [x] Rules and tests
- [x] Server, screens, map and 200 mushroom models
- [x] Playtest alone, on a computer and a phone screen
- [x] Gardens, and a first minute without reading
- [x] No more roles: gates to far zones, a cauldron at home, spins for passing the quiz and a secret mushroom
- [x] Fights to take grown mushrooms out, and potions with fight stats
- [x] Playtest every system alone (2026-12-26), and give every asset the storybook look
- [x] Save the basket
- [x] Heather on Heather Moor
- [ ] Watch real players fight, and adjust `Fight.luau`
- [ ] Answer the maturity questions again: fights are mild cartoon violence
- [ ] Watch how long the first gate takes real players, and adjust `Zones.luau`
- [x] Set the server size to 8 in the project
- [ ] After the next publish, check that the live game says 8 too
- [ ] Playtest gardens with two players: nobody can use another player's beds
- [ ] Watch a few young players try the first minute
- [ ] After those playtests: giant mushrooms to carry home, guardians and the pollen puff
- [ ] Later: golden, tiny and huge Caplings, coins while away, a richest garden board
- [ ] Playtest with two players: giving, selling and the potion cure
- [ ] Playtest saving, which needs a published place: leave and rejoin another server right away, and check that nothing is lost
- [x] Leaderboards, market potions, rides, the Ride Wheel with chests, and holiday portals
- [ ] Playtest real purchases, which need a published place and product IDs
- [x] Sounds, the careful pull and the guide for new players
- [x] Storybook models, terrain, light and animations
- [ ] Turn on "Allow Mesh / Image APIs" after publishing
- [ ] Try it on a cheap phone: the new look is heavier
- [x] A daily mushroom quiz for everyone
- [x] Quiz photos in `photos/`, with their sources in `photos/credits.md`
- [x] Upload the photos to Roblox and put their IDs in `src/server/QuizBank.luau`
- [ ] Playtest the quiz with two or more players: ties, second place and someone leaving
- [x] Wood and moss textures for panels and buttons
- [x] An original "A or B" jingle and a loop for the quiz, in `audio/`
- [x] More to buy in the shop, watering for friends and the Music Box
- [ ] Playtest watering and dancing with two players
- [ ] Upload `caplings-dance.mp3` and set `DANCE` in `src/client/Sounds.luau`
- [ ] Upload the quiz jingle and loop to Roblox and put their IDs in `src/client/Sounds.luau`
- [ ] Listen to every sound and adjust the volumes
- [ ] Night and weather that change the puzzle, and a creature that steals from baskets

## Place

- Title on Roblox: Toxic or Tasty: Mushroom Garden
- Place ID: not published
- Big Basket pass ID: not created (goes in `src/shared/Passes.luau`)
- Product IDs: not created (go in `src/shared/Products.luau`)

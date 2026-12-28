# Don't Wake the Mushroom

The title on Roblox, chosen on 2026-12-28. The folder keeps its first name, `spore-run`. The game started as a copy of Toxic or Tasty and keeps its mushrooms, quiz, rides and saving.

- **Pitch:** Run down one long path, grab a mushroom from under its keeper's nose and carry it home. Plant it in a pot and see who walks out.
- **Players do this over and over:** pick, outrun the keeper, plant, wait, collect coins, buy faster boots, go one section farther.
- **Reason to come back:** the garden earns for 8 hours while the player is away, and pots keep growing.
- **First five minutes:** pick the first mushroom (no keeper, never toxic), plant it, watch it leave its pot after 10 seconds, collect 25 coins, buy a new pot.
- **For sale:** speed potion (+6 speed for 5 minutes), ride wheel spins, Big Basket pass. Their IDs are in `Passes.luau` and `Products.luau`.
- **Leave out for now:** stealing from other players, a training machine for speed, trails, rebirths, server-wide bosses.

## The path

Home is at one end: 8 gardens, the shop, the merchant, the wheel and the leaderboards. The path is one straight line of 8 sections, each 150 studs long.

| Section       | Debuff        | What it does                                  | Speed |
| ------------- | ------------- | --------------------------------------------- | ----- |
| Dewy Meadow   | Sticky        | 12% slower                                     | 18    |
| Gluebell Bog  | Stuck in mud  | 30% slower                                    | 23    |
| Haze Hollow   | Hazy          | Fog hides everything past 48 studs, 18% slower | 30    |
| Shiver Dell   | Chilled       | Slower every second, up to 45% after 3                | 39    |
| Gusty Gap     | Windy         | Gusts push away from home, 18% slower         | 50    |
| Topsy Glade   | Dizzy         | Left and right swap now and then, 18% slower  | 63    |
| Cinder Field  | Scorched      | No jumping, 35% slower                        | 71    |
| Moon Deep     | Moonsick      | Almost dark, 35% slower                       | 80    |

- The speed is on the sign over each section. It is just enough to outrun the keeper there. A new player has 18. The best boots give 63, enough for Topsy Glade. The last two need a good ride or a speed potion on top.
- Farther sections grow rarer mushrooms, but any section can have a lucky one.
- A Leaf Charm, a brewed potion and the best rides make every debuff weaker. Together they multiply, so no debuff ever disappears completely.
- Numbers are in `src/shared/Path.luau`. The signs read them from there.

## Keepers

- Each section has one, asleep at the far end. Picking a mushroom wakes it after 1.2 seconds, and it chases all the way to the yellow line at home. Then it hurries back.
- It feels a debuff as much as the player it is after, so the speed on its own sign is enough all the way, and nothing less.
- More than 30 studs behind, it sprints at twice its speed, or faster than the player if that is more. Close by it runs at its own speed again.
- Caught: everything picked on this trip is gone. Only the secret mushroom gets away, and hides in a new place.
- A mushroom is only safe after the yellow line at home. Dying or leaving the game before that loses it, and "Go home" doesn't work while carrying one.

## Pots and the yard

- A planted mushroom needs its time in a pot. Then it walks out into the yard and the pot is empty again. When the yard is full, it waits in its pot.
- **Tasty:** earns coins every second. **Toxic:** a Stinker that earns nothing. Take it out and brew it.
- The four signs (cap, spots, gills, smell) still tell careful players before planting. Two or more warnings mean toxic. They change every 15 minutes.

| Rarity    | Coins a second | Time in the pot | Merchant pays |
| --------- | -------------- | --------------- | ------------- |
| Common    | 1              | 30 sec          | 20            |
| Uncommon  | 3              | 1 min           | 75            |
| Rare      | 10             | 2.5 min         | 300           |
| Epic      | 40             | 6 min           | 1,500         |
| Legendary | 180            | 15 min          | 8,000         |
| Mythic    | 900            | 40 min          | 45,000        |
| Secret    | 3,000          | 1 hour          | 200,000       |

- Coins wait at the garden's gate until the owner steps on them, up to 8 hours of income.
- 3 pots and room for 6 at the start, up to 9 pots and room for 24. The fenced yard gets bigger with every upgrade.
- Every pad shows how far it goes, such as "Pots 3/9", and says MAX at the end. The Pots window has the same numbers.
- Each garden has a toadstool house, a gate and pots in its own cap colour. Decoration adds a fence, flowers, lamps, giant toadstools and crystals.
- Watering takes a part off the time that is left. In a neighbor's garden the can is a quarter as strong.
- Pressing E in the yard opens a list of who walks there. Pick one to take it out.
- Standing on a pad for 0.6 seconds buys it. Someone who stays gets the next step 1.4 seconds later.

## The screen

| Place         | What is there                                     |
| ------------- | ------------------------------------------------- |
| Left          | Shop, Index, Stats, Go home                              |
| Bottom left   | Speed, coins, coins a second (top left on a phone) |
| Right         | Pots with their timers, Awards, Wheel             |
| Bottom right  | Spore Rain, quiz and running potions (top on a phone) |
| Bottom middle | Basket, Potions, Rides (keys 1 to 3)              |
| Top           | Section and its debuff, RUN!                      |

The places follow Steal an Egg. The colours, icons, names and art are ours.

## Events

- **Spore Rain:** every 8 minutes for a minute, mushrooms grow as if two sections farther. The same moment on every server.
- **Secret mushroom:** hides somewhere past Haze Hollow, never in the first three sections, and is always tasty. Everyone hears that it grew, but not where.
- **Rare news:** everyone hears which section a Legendary or Mythic mushroom grew in, in one line at most every 30 seconds.

## Secret worlds

- A portal opens at every full hour (UTC), hidden as a well, a log or a burrow. Everyone hears that it opened, but never where. It can be in any section. At most 3 exist at once, and one that nobody finds stays.
- Behind each one is a new valley, 600 studs across, for one player: Snow Glade, Ember Hollow or Moon Garden.
- 10 tasty mushrooms hide there: 6 Legendary, 3 Mythic and 1 Secret. None of them shines.
- A player can take as many as still fit in the basket. With a full basket, nobody gets in.
- 5 minutes. A full basket, or home early with some, and they are kept. Too late, or leaving the game, and all are lost.
- A boss sleeps for 10 seconds, then hunts the player. It starts at half their speed on foot and ends at 1.2 times. When it catches them, what they found is gone, it sleeps for 10 seconds more, and they can go on.
- Everyone hears who went in and how it ended.
- Numbers are in `src/shared/Hunt.luau`, `Portal.luau` and `World.luau`.

## Fights

- Three bonks make a combo with a toadstool mallet: over the head, a sweep and a spin. They all hurt the same.
- A mushroom stomps, headbutts or spins. The orange disc fills the red ring, and then it hits everyone inside.
- Brewed potions raise attack, defense and health for good, up to 100. The Stats and Potions pages show them. Standing still, Legendary needs about 8 of each, Mythic 26 and Secret 39.
- The joint angles are in `src/shared/Moves.luau`, the mushroom's in `src/shared/FoeMoves.luau`.

## The four extras

Each has a switch in `src/shared/Extras.luau`. Set one to `false` and build again: its buttons, its place in the world and its achievements are gone.

| Switch    | What it is                                                              |
| --------- | ----------------------------------------------------------------------- |
| `quiz`    | Daily quiz at 12:00 UTC. Every right answer is a wheel spin, so keep `rides` with it |
| `rides`   | Rides from the wheel, 6% to 25% faster than walking. One chest is worth two rarities. Keepers still reach them |
| `portals` | Hidden doors to secret worlds, one every hour                           |
| `fights`  | Taking a grown mushroom out is a fight. Without it, it just comes along |

The quiz photos and the music are the ones in `games/toxic-or-tasty`.

## Trying things in Studio

Run these in the client's command bar while playing, after `local A = game.ReplicatedStorage.Remotes.Act`:

| Command                                 | What it does               |
| --------------------------------------- | -------------------------- |
| `A:FireServer("testCoins")`             | 10 million coins           |
| `A:FireServer("testPortal", "log", 30)` | A portal right now. The number is its time in seconds, 300 without it |
| `A:FireServer("testQuiz")`              | The quiz, in 15 seconds    |
| `A:FireServer("testFight")`             | Strong fight stats         |
| `A:FireServer("testSecret")`            | The secret mushroom        |
| `A:FireServer("testYard")`              | One of each rarity, in the free pots |

## Tester mode

- The accounts in `src/server/Testers.luau` get a Tester panel in the real game: coins, spins, all rides, fight stats, a Speed Potion, the Big Basket, a portal and a quiz right away, all free.
- The server checks the list for every press, and never sends it to a player's device.
- Testers are left off the leaderboards. A save that took something is marked, so it stays off after the list is empty.
- The list is empty since the public version of 2026-12-28. Add an account to test something new, and empty it again before publishing.

## Home

- Forest and mountains surround home and the path, each section in its own style. Invisible walls keep players out of them. The land is written by `src/server/Mountains.luau` from the numbers in `src/shared/Land.luau`.
- Pip runs the shop and Old Morel the merchant's stall. They look at whoever comes close and say something.
- The Music Box plays a ukulele tune for 29 seconds. Players near that garden hear it, each on their own device. Pressing the box again turns it off.
- The board next to the leaderboards thanks the playtesters. The names are in `Testers.CREDITS`, which stays when the list of testers is emptied.
- Spins go one, 5 or 10 at a time, at normal or double speed. Only the player who spins sees the wheel turn and the chest open.
- Every achievement has a Roblox badge: see [store/badges.md](store/badges.md).

## Before publishing

- Place ID: 83135250384503. Published on 2026-12-28, open to players of 16 and older.
- Turn on **Allow Mesh / Image APIs** in Experience Settings > Security, or players see blocks instead of models.
- Turn on **Enable Studio Access to API Services** to test saving.
- Upload what is in `store/`: the steps, texts and images are in [store/store.md](store/store.md).
